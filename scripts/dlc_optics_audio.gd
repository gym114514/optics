class_name DlcOpticsAudio
extends Node
## Pure procedural AudioStreamWAV synthesizer for optical lab SFX + 32-bar multi-theme soundtracks.
## Zero external audio assets required; works identically on Windows, macOS, and Web.

const SAMPLE_RATE := 22050
const AMBIENT_SAMPLE_RATE := 8000 # Nyquist 4000 Hz, crisp above 2700-3100 Hz LP polish
const MIX_SAMPLE_RATE := 16000 # True stereo showcase sample rate (Nyquist 8000 Hz)
const BAR_SEC := 2.0 # 32 bars * 2.0s = 64.0s seamless 4-section (A -> B -> C -> A') composition
const AMBIENT_BARS := 32
const POOL_SIZE := 6
const CROSSFADE_SEC := 1.2

var clips: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var ambient_a: AudioStreamPlayer = null
var ambient_b: AudioStreamPlayer = null
var ambient_player: AudioStreamPlayer = null # Points to currently active ambient player (backwards compat)
var music_tracks: Dictionary = {}
var custom_tracks: Array[Dictionary] = []
var custom_stream_cache: Dictionary = {}
var music_mode := "custom_seq" # "custom_seq", "file:<name>", "procedural_mix", "builtin_auto", "off"
var custom_seq_idx := 0
var active_stream_id := ""
var active_is_custom := false
var current_theme := "hub"
var _active_is_a := true
var _fade_a := 1.0
var _fade_b := 0.0
var _crossfade_tween: Tween = null
var next_player := 0
var volume_linear := 0.75
var ambient_linear := 0.45
var muted := false
var _is_headless := false


func _ready() -> void:
	_is_headless = DisplayServer.get_name().to_lower().contains("headless")
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	ambient_a = AudioStreamPlayer.new()
	ambient_b = AudioStreamPlayer.new()
	add_child(ambient_a)
	add_child(ambient_b)
	ambient_a.finished.connect(_on_ambient_finished.bind(ambient_a))
	ambient_b.finished.connect(_on_ambient_finished.bind(ambient_b))
	ambient_player = ambient_a
	_build_all_clips()
	rescan_custom_music()
	if custom_tracks.is_empty():
		music_mode = "builtin_auto"
		music_tracks["hub"] = _synth_music_theme("hub")
		current_theme = "hub"
		_crossfade_to_stream("builtin:hub", music_tracks["hub"], false, true)
	else:
		music_mode = "custom_seq"
		custom_seq_idx = 0
		_play_custom_index(0, false, true)


func rescan_custom_music() -> Array[Dictionary]:
	custom_tracks.clear()
	var dirs: Array[String] = []
	var res_dir := ProjectSettings.globalize_path("res://music")
	if not res_dir.is_empty():
		dirs.append(res_dir)
	var exe_dir := OS.get_executable_path().get_base_dir().path_join("music")
	if not exe_dir.is_empty() and exe_dir != res_dir:
		dirs.append(exe_dir)

	var seen: Dictionary = {}
	for dpath in dirs:
		if not DirAccess.dir_exists_absolute(dpath):
			continue
		var dir := DirAccess.open(dpath)
		if dir == null:
			continue
		dir.list_dir_begin()
		var fname := dir.get_next()
		while not fname.is_empty():
			if not dir.current_is_dir() and not fname.begins_with("."):
				var ext := fname.get_extension().to_lower()
				if ext in ["ogg", "mp3", "wav"] and not seen.has(fname.to_lower()):
					seen[fname.to_lower()] = true
					custom_tracks.append({
						"id": "file:" + fname,
						"filename": fname,
						"title": _pretty_track_title(fname),
						"path": dpath.path_join(fname),
						"ext": ext,
					})
			fname = dir.get_next()
		dir.list_dir_end()

	custom_tracks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["filename"]).naturalnocasecmp_to(String(b["filename"])) < 0
	)
	return get_music_choices()


func _pretty_track_title(fname: String) -> String:
	var base := fname.get_basename()
	base = base.replace("_", " ").replace("-", " ").strip_edges()
	return base if not base.is_empty() else fname


func get_music_choices() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not custom_tracks.is_empty():
		out.append({
			"id": "custom_seq",
			"title": "顺序循环全部自选曲目 (%d 首)" % custom_tracks.size(),
		})
		for ct in custom_tracks:
			out.append({
				"id": String(ct["id"]),
				"title": "♪ " + String(ct["title"]),
			})
	out.append({
		"id": "procedural_mix",
		"title": "♪ 纯程序化混音 · Prism Resonance",
	})
	out.append({
		"id": "builtin_auto",
		"title": "内置章节自适应配乐 (随关卡切换)",
	})
	out.append({
		"id": "off",
		"title": "关闭背景音乐",
	})
	return out


func get_music_mode() -> String:
	return music_mode


func get_current_track_label() -> String:
	if music_mode == "off":
		return "已关闭"
	if music_mode == "procedural_mix":
		return "纯程序化混音 · Prism Resonance"
	if music_mode == "builtin_auto":
		var names := {
			"hub": "中央大厅",
			"basic": "基础光学",
			"workshop": "自由工坊",
			"polarization": "偏振磁光",
			"wave": "波动干涉",
		}
		return "内置配乐 · %s" % String(names.get(current_theme, "中央大厅"))
	if music_mode == "custom_seq":
		if custom_tracks.is_empty():
			return "内置配乐"
		var idx := clampi(custom_seq_idx, 0, custom_tracks.size() - 1)
		return "顺序循环 · %s" % String(custom_tracks[idx]["title"])
	for ct in custom_tracks:
		if String(ct["id"]) == music_mode:
			return String(ct["title"])
	return "默认配乐"


func set_music_mode(mode_id: String) -> void:
	var target := mode_id
	if target.is_empty():
		target = "custom_seq" if not custom_tracks.is_empty() else "builtin_auto"

	if target == "off":
		music_mode = "off"
		active_stream_id = "off"
		_fade_out_ambient()
		return

	if target == "procedural_mix":
		music_mode = "procedural_mix"
		_play_procedural_mix()
		return

	if target == "builtin_auto":
		music_mode = "builtin_auto"
		_play_builtin_theme(current_theme)
		return

	if target == "custom_seq":
		if custom_tracks.is_empty():
			music_mode = "builtin_auto"
			_play_builtin_theme(current_theme)
			return
		music_mode = "custom_seq"
		custom_seq_idx = clampi(custom_seq_idx, 0, custom_tracks.size() - 1)
		_play_custom_index(custom_seq_idx, false, false)
		return

	if target.begins_with("file:"):
		for i in custom_tracks.size():
			if String(custom_tracks[i]["id"]) == target:
				music_mode = target
				custom_seq_idx = i
				_play_custom_index(i, true, false)
				return
		set_music_mode("custom_seq" if not custom_tracks.is_empty() else "builtin_auto")
		return

	set_music_mode("custom_seq" if not custom_tracks.is_empty() else "builtin_auto")


func cycle_music_mode(delta: int = 1) -> String:
	var choices := get_music_choices()
	if choices.is_empty():
		return music_mode
	var idx := 0
	for i in choices.size():
		if String(choices[i]["id"]) == music_mode:
			idx = i
			break
	var next_idx := posmod(idx + delta, choices.size())
	var next_id := String(choices[next_idx]["id"])
	set_music_mode(next_id)
	return music_mode


func set_music_theme(theme_name: String) -> void:
	var target := theme_name if theme_name in ["hub", "basic", "workshop", "polarization", "wave"] else "hub"
	current_theme = target
	if music_mode != "builtin_auto":
		return
	_play_builtin_theme(target)


func _play_builtin_theme(theme_name: String) -> void:
	var target := theme_name if theme_name in ["hub", "basic", "workshop", "polarization", "wave"] else "hub"
	var sid := "builtin:" + target
	if sid == active_stream_id:
		return
	if not music_tracks.has(target):
		music_tracks[target] = _synth_music_theme(target)
	_crossfade_to_stream(sid, music_tracks[target], false, false)


func _play_procedural_mix() -> void:
	var sid := "builtin:procedural_mix"
	if sid == active_stream_id and ambient_player != null and ambient_player.playing:
		return
	if not music_tracks.has("procedural_mix"):
		music_tracks["procedural_mix"] = _synth_procedural_mix()
	_crossfade_to_stream(sid, music_tracks["procedural_mix"], false, false)


func _play_custom_index(idx: int, single_loop: bool, immediate: bool) -> void:
	if custom_tracks.is_empty():
		return
	var ci := posmod(idx, custom_tracks.size())
	var entry: Dictionary = custom_tracks[ci]
	var sid := String(entry["id"]) + (":loop" if single_loop else ":seq")
	var stream := _load_custom_stream(entry, single_loop)
	if stream == null:
		return
	if sid == active_stream_id and ambient_player != null and ambient_player.playing:
		return
	_crossfade_to_stream(sid, stream, true, immediate)


func _load_custom_stream(entry: Dictionary, should_loop: bool) -> AudioStream:
	var path := String(entry["path"])
	var ext := String(entry["ext"])
	var stream: AudioStream = custom_stream_cache.get(path, null)
	if stream == null:
		if ext == "ogg":
			stream = AudioStreamOggVorbis.load_from_file(path)
		elif ext == "mp3":
			stream = AudioStreamMP3.load_from_file(path)
		elif ext == "wav":
			stream = AudioStreamWAV.load_from_file(path)
		if stream != null:
			custom_stream_cache[path] = stream
	if stream == null:
		return null
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = should_loop
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = should_loop
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if should_loop else AudioStreamWAV.LOOP_DISABLED
	return stream


func _on_ambient_finished(player_node: AudioStreamPlayer) -> void:
	if player_node != ambient_player:
		return
	if music_mode == "custom_seq" and not custom_tracks.is_empty():
		custom_seq_idx = (custom_seq_idx + 1) % custom_tracks.size()
		_play_custom_index(custom_seq_idx, false, false)


func _fade_out_ambient() -> void:
	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()
	if not is_inside_tree() or _is_headless:
		_fade_a = 0.0
		_fade_b = 0.0
		_apply_volume()
		if ambient_a != null and ambient_a.playing:
			ambient_a.stop()
		if ambient_b != null and ambient_b.playing:
			ambient_b.stop()
		return
	var start_a := _fade_a
	var start_b := _fade_b
	_crossfade_tween = create_tween()
	_crossfade_tween.tween_method(
		func(t: float) -> void:
			var w := 0.5 - 0.5 * cos(t * PI)
			_fade_a = lerpf(start_a, 0.0, w)
			_fade_b = lerpf(start_b, 0.0, w)
			_apply_volume(),
		0.0,
		1.0,
		0.6
	)
	_crossfade_tween.tween_callback(func() -> void:
		if ambient_a != null and ambient_a.playing:
			ambient_a.stop()
		if ambient_b != null and ambient_b.playing:
			ambient_b.stop()
	)


func _crossfade_to_stream(sid: String, stream: AudioStream, is_custom: bool, immediate: bool) -> void:
	active_stream_id = sid
	active_is_custom = is_custom

	var incoming := ambient_a if immediate else (ambient_b if _active_is_a else ambient_a)
	var outgoing := ambient_b if immediate else (ambient_a if _active_is_a else ambient_b)
	if incoming == null:
		return
	_active_is_a = (incoming == ambient_a)
	ambient_player = incoming

	incoming.stream = stream
	if not _is_headless and incoming.is_inside_tree():
		incoming.play()

	if _crossfade_tween != null and _crossfade_tween.is_valid():
		_crossfade_tween.kill()

	var end_a := 1.0 if _active_is_a else 0.0
	var end_b := 0.0 if _active_is_a else 1.0

	if immediate or not is_inside_tree() or _is_headless:
		_fade_a = end_a
		_fade_b = end_b
		_apply_volume()
		if outgoing != null and outgoing.playing:
			outgoing.stop()
		return

	var start_a := _fade_a
	var start_b := _fade_b
	_crossfade_tween = create_tween()
	_crossfade_tween.tween_method(
		func(t: float) -> void:
			var w := 0.5 - 0.5 * cos(t * PI)
			_fade_a = lerpf(start_a, end_a, w)
			_fade_b = lerpf(start_b, end_b, w)
			_apply_volume(),
		0.0,
		1.0,
		CROSSFADE_SEC
	)
	_crossfade_tween.tween_callback(func() -> void:
		if outgoing != ambient_player and outgoing.playing:
			outgoing.stop()
	)


func set_volume(vol: float) -> void:
	volume_linear = clampf(vol, 0.0, 1.0)
	_apply_volume()


func set_ambient_volume(vol: float) -> void:
	ambient_linear = clampf(vol, 0.0, 1.0)
	_apply_volume()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	_apply_volume()


func _apply_volume() -> void:
	var db := -80.0 if (muted or volume_linear <= 0.005) else linear_to_db(volume_linear * 0.75)
	for p in players:
		p.volume_db = db
	var amb_eff := ambient_linear * volume_linear
	var bgm_scale := 0.26
	if ambient_a != null:
		var eff_a := amb_eff * sqrt(maxf(0.0, _fade_a))
		ambient_a.volume_db = -80.0 if (muted or eff_a <= 0.005) else linear_to_db(eff_a * bgm_scale)
	if ambient_b != null:
		var eff_b := amb_eff * sqrt(maxf(0.0, _fade_b))
		ambient_b.volume_db = -80.0 if (muted or eff_b <= 0.005) else linear_to_db(eff_b * bgm_scale)


func play(clip_name: String, pitch_jitter := 0.04) -> void:
	if muted or volume_linear <= 0.005 or not clips.has(clip_name):
		return
	var p := players[next_player]
	next_player = (next_player + 1) % POOL_SIZE
	p.stream = clips[clip_name]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	p.play()


func _build_all_clips() -> void:
	clips["rotate"] = _synth_rotate()
	clips["switch"] = _synth_switch()
	clips["faraday"] = _synth_faraday()
	clips["pickup"] = _synth_pickup()
	clips["drop"] = _synth_drop()
	clips["stow"] = _synth_stow()
	clips["lock"] = _synth_lock()
	clips["solved"] = _synth_solved()
	clips["ui"] = _synth_ui()
	clips["step"] = _synth_step()
	clips["door"] = _synth_door()


func _make_wav(samples: PackedByteArray, looping := false, mix_rate := SAMPLE_RATE, stereo := false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = stereo
	wav.data = samples
	if looping:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size() / (4 if stereo else 2)
	return wav


func _float_to_pcm16(fbuf: PackedFloat32Array, gain := 1.0, looping := false, mix_rate := SAMPLE_RATE) -> AudioStreamWAV:
	var n := fbuf.size()
	var buf := PackedByteArray()
	buf.resize(n * 2)
	for i in n:
		var v := fbuf[i] * gain
		if v > 0.85 or v < -0.85:
			v = tanh(v)
		var s := clampi(int(v * 32767.0), -32768, 32767)
		var j := i * 2
		buf[j] = s & 0xFF
		buf[j + 1] = (s >> 8) & 0xFF
	return _make_wav(buf, looping, mix_rate)


# ==============================================================================
# 32-BAR (64.0s) CRISP PLUCKED / BELL / PIANO SOUNDTRACKS (ZERO SLEEPY DRONE!)
# Form: Section A (Bars 0-7) -> B (8-15) -> C Climax (16-23) -> A' Return (24-31)
# ==============================================================================

func _add_plucked_note(fbuf: PackedFloat32Array, n: int, start_idx: int, dur_sec: float, freq: float, amp: float, sample_rate: int, atk_sec := 0.008, h2_ratio := 2.0, h3_ratio := 3.005, decay_mult := 1.0) -> void:
	# Clean articulated plucked/struck acoustic voice (felt piano, harp, marimba, celesta, crystal).
	# Decays naturally to silence with crisp attack — zero cello/violin drone!
	var sr := float(sample_rate)
	var len_samples := int(dur_sec * sr)
	var atk_samples := maxi(1, int(atk_sec * sr))
	var inv_atk := 1.0 / float(atk_samples)

	var w1 := TAU * freq / sr
	var c1 := 2.0 * cos(w1)
	var s1_0 := 0.0
	var s1_1 := sin(w1)

	var w2 := TAU * (freq * h2_ratio) / sr
	var c2 := 2.0 * cos(w2)
	var s2_0 := 0.0
	var s2_1 := sin(w2)

	var w3 := TAU * (freq * h3_ratio) / sr
	var c3 := 2.0 * cos(w3)
	var s3_0 := 0.0
	var s3_1 := sin(w3)

	var d1 := exp(-4.2 * decay_mult / float(len_samples))
	var d2 := exp(-8.0 * decay_mult / float(len_samples))
	var d3 := exp(-13.0 * decay_mult / float(len_samples))
	var e1 := 1.0
	var e2 := 1.0
	var e3 := 1.0
	var idx := start_idx

	for k in len_samples:
		var v1 := c1 * s1_1 - s1_0; s1_0 = s1_1; s1_1 = v1
		var v2 := c2 * s2_1 - s2_0; s2_0 = s2_1; s2_1 = v2
		var v3 := c3 * s3_1 - s3_0; s3_0 = s3_1; s3_1 = v3
		var atk := 1.0 if k >= atk_samples else (float(k) * inv_atk)
		fbuf[idx] += (v1 * 0.68 * e1 + v2 * 0.23 * e2 + v3 * 0.09 * e3) * atk * amp
		e1 *= d1
		e2 *= d2
		e3 *= d3
		idx += 1
		if idx >= n:
			idx = 0


func _add_rolled_chord(fbuf: PackedFloat32Array, n: int, bar_start_sec: float, freqs: Array, note_dur: float, amp: float, roll_step_sec: float, atk_sec := 0.008, h2_ratio := 2.0, h3_ratio := 3.0, decay_mult := 1.0) -> void:
	# Gently rolls a chord like a felt piano / harp strum (clean percussive attack + natural decay)
	var sr := AMBIENT_SAMPLE_RATE
	for i in freqs.size():
		var t_sec := bar_start_sec + float(i) * roll_step_sec
		var wgt := 1.0 if i == 0 else (0.86 if i == 1 else 0.74)
		_add_plucked_note(fbuf, n, int(t_sec * sr) % n, note_dur, freqs[i], amp * wgt, sr, atk_sec, h2_ratio, h3_ratio, decay_mult)


func _finalize_ambient_loop(fbuf: PackedFloat32Array, cutoff_hz: float, gain: float) -> AudioStreamWAV:
	# Combined pre-warmed 1-pole low-pass polish (exact periodic boundary) + soft-clipped PCM16 encode
	var sr := AMBIENT_SAMPLE_RATE
	var n := fbuf.size()
	var alpha := 1.0 - exp(-TAU * cutoff_hz / float(sr))
	var lp := 0.0
	var prewarm := mini(256, n)
	for i in range(n - prewarm, n):
		lp += alpha * (fbuf[i] - lp)

	var buf := PackedByteArray()
	buf.resize(n * 2)
	for i in n:
		lp += alpha * (fbuf[i] - lp)
		var v := lp * gain
		if v > 0.85 or v < -0.85:
			v = tanh(v)
		var s := clampi(int(v * 32767.0), -32768, 32767)
		var j := i * 2
		buf[j] = s & 0xFF
		buf[j + 1] = (s >> 8) & 0xFF

	return _make_wav(buf, true, sr)


func _synth_music_theme(theme_name: String) -> AudioStreamWAV:
	match theme_name:
		"basic":
			return _synth_theme_basic()
		"workshop":
			return _synth_theme_workshop()
		"polarization":
			return _synth_theme_polarization()
		"wave":
			return _synth_theme_wave()
		_:
			return _synth_theme_hub()


func _synth_studio_chapter_mix(cfg: Dictionary) -> AudioStreamWAV:
	# Shared Prism-Resonance-grade 16-bar True Stereo 16 kHz Multi-Stem Studio Engine:
	# 5 Stems (Analog Bass, Wide Stereo Rhodes, Voice-Led Karplus-Strong Plucks, Beat-Locked
	# Legato FM Lead, Micro-Percussion) -> Circular Ping-Pong Delay -> Stereo Reverb -> Master Bus
	var sr := MIX_SAMPLE_RATE
	var bars := 16
	var bpm: float = float(cfg["bpm"])
	var bar_sec: float = 240.0 / bpm
	var step16: float = bar_sec / 16.0
	var beat_sec: float = bar_sec * 0.25
	var n := int(round(float(bars) * bar_sec * float(sr)))

	var dry_l := PackedFloat32Array(); dry_l.resize(n)
	var dry_r := PackedFloat32Array(); dry_r.resize(n)
	var dly_l := PackedFloat32Array(); dly_l.resize(n)
	var dly_r := PackedFloat32Array(); dly_r.resize(n)
	var rev_l := PackedFloat32Array(); rev_l.resize(n)
	var rev_r := PackedFloat32Array(); rev_r.resize(n)

	var prog: Array = cfg["prog"]
	var bass_roots: Dictionary = cfg["bass_roots"]
	var pad_voicings: Dictionary = cfg["pad_voicings"]
	var arp_scales: Dictionary = cfg["arp_scales"]
	var arp_steps: Array = cfg["arp_steps"]
	var arp_pans: Array = cfg["arp_pans"]
	var perc_style: String = String(cfg["perc_style"])
	var lead_style: String = String(cfg.get("lead_style", "flute"))
	var bass_style: String = String(cfg.get("bass_style", "groove"))
	var bass_lvl: float = float(cfg.get("bass_level", 1.0))
	var pad_lvl: float = float(cfg.get("pad_level", 1.0))
	var arp_lvl: float = float(cfg.get("arp_level", 1.0))
	var low_bridge: bool = bool(cfg.get("low_bridge", false))

	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg["seed"])

	for b in bars:
		var cname: String = String(prog[b])
		var next_cname: String = String(prog[(b + 1) % bars])
		var t_bar := float(b) * bar_sec
		var is_b := b >= 8
		var dyn := 1.10 if is_b else 1.0

		# --- STEM 1: Chapter-Tailored Sub & Analog Bass (Center-panned, dry) ---
		var root: float = float(bass_roots[cname])
		var next_root: float = float(bass_roots[next_cname])
		match bass_style:
			"sustained": # Hub: warm acoustic cello-like sustained root + walking low bridge
				_mix_add_analog_bass(dry_l, dry_r, n, int(t_bar * sr) % n, beat_sec * 2.8, root, 0.24 * dyn * bass_lvl, sr)
				if low_bridge:
					var walk_f: float = (root + next_root) * 0.5 if absf(next_root - root) > 8.0 else root * 1.5
					_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + beat_sec * 3.0) * sr) % n, beat_sec * 0.95, walk_f, 0.19 * dyn * bass_lvl, sr)
			"pumping8": # Polarization: dark sci-fi synthwave pumping 8th-note bassline
				for p8 in 8:
					var f8: float = root * (2.0 if (p8 == 7 and b % 2 == 1) else 1.0)
					var a8: float = (0.24 if (p8 % 2 == 0) else 0.16) * dyn * bass_lvl
					_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + float(p8) * (beat_sec * 0.5)) * sr) % n, beat_sec * 0.44, f8, a8, sr)
			"octave": # Workshop: snappy staccato clockwork octave bass
				_mix_add_analog_bass(dry_l, dry_r, n, int(t_bar * sr) % n, step16 * 3.2, root, 0.25 * dyn * bass_lvl, sr)
				_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + beat_sec * 1.0) * sr) % n, step16 * 2.4, root * 2.0, 0.17 * dyn * bass_lvl, sr)
				_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + beat_sec * 2.0) * sr) % n, step16 * 3.2, root, 0.23 * dyn * bass_lvl, sr)
				_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + beat_sec * 3.0) * sr) % n, step16 * 2.4, root * (1.5 if b % 2 == 1 else 2.0), 0.18 * dyn * bass_lvl, sr)
			"swell": # Wave: deep liquid sub-bass anchor
				_mix_add_analog_bass(dry_l, dry_r, n, int(t_bar * sr) % n, beat_sec * 3.5, root, 0.26 * dyn * bass_lvl, sr)
				if b % 2 == 1:
					_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + beat_sec * 3.0) * sr) % n, beat_sec * 0.9, root * 1.5, 0.16 * dyn * bass_lvl, sr)
			_: # "groove" (Basic): upbeat bouncy bassline
				_mix_add_analog_bass(dry_l, dry_r, n, int(t_bar * sr) % n, beat_sec * 1.35, root, 0.25 * dyn * bass_lvl, sr)
				_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + step16 * 6.0) * sr) % n, step16 * 2.6, root * 1.5, 0.17 * dyn * bass_lvl, sr)
				_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + beat_sec * 2.0) * sr) % n, beat_sec * 1.25, root, 0.22 * dyn * bass_lvl, sr)
				_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + step16 * 14.0) * sr) % n, step16 * 1.9, root * 2.0, 0.15 * dyn * bass_lvl, sr)

		# --- STEM 2: Wide Stereo Rhodes / Glass Pad ---
		var chord: Array = pad_voicings[cname]
		var roll_s: float = 0.042 if (perc_style == "none" or perc_style == "drift") else 0.022
		for ci in chord.size():
			var c_freq: float = float(chord[ci])
			var c_start := int((t_bar + float(ci) * roll_s) * sr) % n
			var c_wgt := 1.0 if ci == 0 else (0.86 if ci == 1 else 0.76)
			_mix_add_stereo_rhodes_note(dry_l, dry_r, rev_l, rev_r, n, c_start, bar_sec * 0.96, c_freq, 0.088 * c_wgt * dyn * pad_lvl, 0.38, sr)
		if is_b and perc_style != "noir":
			var s_start := int((t_bar + beat_sec * 2.0) * sr) % n
			_mix_add_stereo_rhodes_note(dry_l, dry_r, rev_l, rev_r, n, s_start, beat_sec * 1.8, float(chord[2]), 0.046 * pad_lvl, 0.44, sr)
			_mix_add_stereo_rhodes_note(dry_l, dry_r, rev_l, rev_r, n, (s_start + 520) % n, beat_sec * 1.7, float(chord[3]), 0.040 * pad_lvl, 0.44, sr)

		# --- STEM 3: Voice-Led Stereo Karplus-Strong Arpeggio Bed ---
		var ascale: Array = arp_scales[cname]
		var shift := (1 if is_b else 0) + (b % 2)
		var arp_dur := 0.36 if perc_style == "clockwork" else (0.68 if perc_style == "drift" else 0.50)
		for si in arp_steps.size():
			var step_sec := float(arp_steps[si]) * step16
			var note_f: float = float(ascale[(si + shift) % ascale.size()])
			var pan: float = float(arp_pans[si % arp_pans.size()])
			var freq_tame := clampf(380.0 / note_f, 0.74, 1.08)
			var vel := (0.095 if si % 2 == 0 else 0.075) * dyn * freq_tame * arp_lvl
			_mix_add_ks_pluck(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + step_sec) * sr) % n, arp_dur, note_f, vel, pan, 0.42, 0.30, sr, rng)

		# --- STEM 5: Chapter-Tailored Micro-Percussion Groove ---
		match perc_style:
			"none": # Hub: Pure acoustic sanctuary — NO drum kit!
				pass
			"bright": # Basic: Crisp upbeat 114 BPM four-on-the-floor optical lab groove
				for bk in 4:
					_mix_add_kick(dry_l, dry_r, n, int((t_bar + float(bk) * beat_sec) * sr) % n, (0.24 if bk % 2 == 0 else 0.16) * dyn, sr)
				_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + beat_sec * 1.0) * sr) % n, 0.16 * dyn, -0.24, sr, rng)
				_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + beat_sec * 3.0) * sr) % n, 0.17 * dyn, -0.20, sr, rng)
				for h_i in 8:
					var h_sec := float(h_i) * (beat_sec * 0.5)
					var h_amp := (0.072 if (h_i % 2 == 1) else 0.032) * (1.15 if is_b else 0.95)
					_mix_add_hat(dry_l, dry_r, rev_l, rev_r, n, int((t_bar + h_sec) * sr) % n, 0.044, h_amp, 0.28, sr, rng)
			"clockwork": # Workshop: Fast 124 BPM playful clockwork double-rim & 16th hi-hats
				_mix_add_kick(dry_l, dry_r, n, int(t_bar * sr) % n, 0.24 * dyn, sr)
				_mix_add_kick(dry_l, dry_r, n, int((t_bar + step16 * 6.0) * sr) % n, 0.16 * dyn, sr)
				_mix_add_kick(dry_l, dry_r, n, int((t_bar + step16 * 10.0) * sr) % n, 0.20 * dyn, sr)
				_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + beat_sec * 1.0) * sr) % n, 0.16 * dyn, -0.32, sr, rng)
				_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + beat_sec * 3.0) * sr) % n, 0.17 * dyn, -0.26, sr, rng)
				_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + step16 * 14.0) * sr) % n, 0.12 * dyn, 0.34, sr, rng)
				for h_i in 16:
					var h_sec := float(h_i) * step16
					var h_amp := (0.064 if (h_i % 4 == 2) else 0.026) * (1.12 if is_b else 0.92)
					_mix_add_hat(dry_l, dry_r, rev_l, rev_r, n, int((t_bar + h_sec) * sr) % n, 0.028, h_amp, -0.20 if (h_i % 2 == 0) else 0.26, sr, rng)
			"noir": # Polarization: Heavy half-time 84 BPM sci-fi synthwave (Beat 1 Kick, Beat 3 Echo Rim)
				_mix_add_kick(dry_l, dry_r, n, int(t_bar * sr) % n, 0.29 * dyn, sr)
				_mix_add_kick(dry_l, dry_r, n, int((t_bar + step16 * 11.0) * sr) % n, 0.18 * dyn, sr)
				_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + beat_sec * 2.0) * sr) % n, 0.20 * dyn, 0.00, sr, rng)
				for h_i in 8:
					var h_sec := float(h_i) * (beat_sec * 0.5)
					var h_amp := (0.048 if (h_i % 2 == 1) else 0.022) * (1.15 if is_b else 0.85)
					_mix_add_hat(dry_l, dry_r, rev_l, rev_r, n, int((t_bar + h_sec) * sr) % n, 0.062, h_amp, 0.22, sr, rng)
			_: # "drift" (Wave): Minimal deep heartbeat kick + ethereal floating rim
				_mix_add_kick(dry_l, dry_r, n, int(t_bar * sr) % n, 0.20 * dyn, sr)
				if is_b:
					_mix_add_kick(dry_l, dry_r, n, int((t_bar + beat_sec * 2.5) * sr) % n, 0.14, sr)
				_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + beat_sec * 2.0) * sr) % n, 0.11 * dyn, -0.26, sr, rng)

	# --- STEM 4: Chapter-Specific Lead Instrument (Flute / Marimba / Bell / Analog Saw) ---
	var lead_notes: Array = cfg["lead_notes"]
	var prev_f: float = float(cfg["wrap_lead_freq"])
	for ln in lead_notes:
		var l_start := int(float(ln[0]) * bar_sec * float(sr)) % n
		var l_freq: float = float(ln[1])
		var from_f: float = prev_f if bool(ln[5]) else l_freq
		match lead_style:
			"marimba":
				_mix_add_mallet_lead(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, l_start, float(ln[2]), l_freq, float(ln[3]), float(ln[4]), 0.44, 0.38, sr, 3.98, 2.8)
			"bell":
				_mix_add_mallet_lead(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, l_start, float(ln[2]), l_freq, float(ln[3]), float(ln[4]), 0.50, 0.42, sr, 3.005, 1.9)
			"saw":
				_mix_add_synth_saw_lead(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, l_start, float(ln[2]), l_freq, from_f, float(ln[3]), float(ln[4]), 0.52, 0.46, sr)
			_: # "flute"
				_mix_add_fm_lead_note(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, l_start, float(ln[2]), l_freq, from_f, float(ln[3]), float(ln[4]), 0.42, 0.48, sr)
		prev_f = l_freq

	# --- FX BUS 1: Tempo-Synced Circular Stereo Ping-Pong Delay (Dotted 8th = 3/16 bar) ---
	var dly_samples := int(round(bar_sec * (3.0 / 16.0) * float(sr)))
	_mix_apply_pingpong_delay(dry_l, dry_r, dly_l, dly_r, n, dly_samples, float(cfg.get("dly_fb", 0.42)), float(cfg.get("dly_wet", 0.55)))

	# --- FX BUS 2: Circular Algorithmic Stereo Reverb (3-Comb + Allpass) ---
	_mix_apply_stereo_reverb(dry_l, dry_r, rev_l, rev_r, n, float(cfg.get("rev_wet", 0.38)))

	# --- MASTER BUS: DC-Block HPF + Analog Soft-Clip + Peak Normalize (0.82) ---
	return _mix_master_stereo(dry_l, dry_r, n, sr, 0.82)


func _mix_add_mallet_lead(out_l: PackedFloat32Array, out_r: PackedFloat32Array, dly_l: PackedFloat32Array, dly_r: PackedFloat32Array, rev_l: PackedFloat32Array, rev_r: PackedFloat32Array, n: int, start_idx: int, dur_sec: float, freq: float, amp: float, pan: float, dly_send: float, rev_send: float, sr: int, overtone_ratio: float, decay_rate: float) -> void:
	# Crisp acoustic wooden marimba (overtone=3.98) or glass clockwork bell (overtone=3.005)
	var len_s := int(dur_sec * float(sr))
	var atk_s := maxi(1, int(0.006 * float(sr)))
	var inv_atk := 1.0 / float(atk_s)
	var f_sr := float(sr)
	var angle := (clampf(pan, -1.0, 1.0) + 1.0) * (PI * 0.25)
	var gl := cos(angle) * amp
	var gr := sin(angle) * amp

	var w1 := TAU * freq / f_sr
	var c1 := 2.0 * cos(w1)
	var s10 := 0.0; var s11 := sin(w1)
	var w2 := TAU * (freq * 2.0) / f_sr
	var c2 := 2.0 * cos(w2)
	var s20 := 0.0; var s21 := sin(w2)
	var w3 := TAU * (freq * overtone_ratio) / f_sr
	var c3 := 2.0 * cos(w3)
	var s30 := 0.0; var s31 := sin(w3)

	var d1 := exp(-decay_rate / f_sr)
	var d2 := exp(-(decay_rate * 2.4) / f_sr)
	var d3 := exp(-(decay_rate * 5.5) / f_sr)
	var e1 := 1.0; var e2 := 1.0; var e3 := 1.0
	var idx := start_idx
	for k in len_s:
		var v1 := c1 * s11 - s10; s10 = s11; s11 = v1
		var v2 := c2 * s21 - s20; s20 = s21; s21 = v2
		var v3 := c3 * s31 - s30; s30 = s31; s31 = v3
		var atk := 1.0 if k >= atk_s else (float(k) * inv_atk)
		var s := (v1 * 0.68 * e1 + v2 * 0.20 * e2 + v3 * 0.14 * e3) * atk
		var sl := s * gl
		var s_r := s * gr
		out_l[idx] += sl
		out_r[idx] += s_r
		dly_l[idx] += sl * dly_send
		dly_r[idx] += s_r * dly_send
		rev_l[idx] += sl * rev_send
		rev_r[idx] += s_r * rev_send
		e1 *= d1; e2 *= d2; e3 *= d3
		idx += 1
		if idx >= n:
			idx = 0


func _mix_add_synth_saw_lead(out_l: PackedFloat32Array, out_r: PackedFloat32Array, dly_l: PackedFloat32Array, dly_r: PackedFloat32Array, rev_l: PackedFloat32Array, rev_r: PackedFloat32Array, n: int, start_idx: int, dur_sec: float, freq: float, from_freq: float, amp: float, pan: float, dly_send: float, rev_send: float, sr: int) -> void:
	# Warm detuned analog synthwave lead (band-limited additive saw + resonant sweep LP + vibrato)
	var len_s := int(dur_sec * float(sr))
	var atk_s := maxi(1, int(0.032 * float(sr)))
	var rel_s := maxi(1, int(0.140 * float(sr)))
	var inv_sr := 1.0 / float(sr)
	var angle := (clampf(pan, -1.0, 1.0) + 1.0) * (PI * 0.25)
	var gl := cos(angle) * amp
	var gr := sin(angle) * amp

	var ph1 := 0.0
	var ph2 := 0.0
	var ph_v := 0.0
	var lp := 0.0
	var idx := start_idx
	for k in len_s:
		var sec := float(k) * inv_sr
		ph_v += TAU * 5.0 * inv_sr
		var vib := clampf((sec - 0.15) / 0.25, 0.0, 1.0) * sin(ph_v)
		var f_inst := (freq + (from_freq - freq) * exp(-sec * 42.0)) * (1.0 + 0.0045 * vib)
		ph1 += TAU * (f_inst * 0.997) * inv_sr
		ph2 += TAU * (f_inst * 1.003) * inv_sr
		# Warm 4-harmonic detuned saw stack
		var raw := (sin(ph1) + sin(ph2)) * 0.42 + (sin(ph1 * 2.0) + sin(ph2 * 2.0)) * 0.20 + (sin(ph1 * 3.0) + sin(ph2 * 3.0)) * 0.10 + (sin(ph1 * 4.0) + sin(ph2 * 4.0)) * 0.05
		var cut := 900.0 + 1700.0 * exp(-sec * 3.5)
		var alpha := 1.0 - exp(-TAU * cut * inv_sr)
		lp += alpha * (raw - lp)
		var env := exp(-sec * 0.45)
		if k < atk_s:
			env *= 0.5 - 0.5 * cos((float(k) / float(atk_s)) * PI)
		elif k > len_s - rel_s:
			env *= 0.5 - 0.5 * cos((float(len_s - k) / float(rel_s)) * PI)
		var s := tanh(lp * 1.15) * env
		var sl := s * gl
		var s_r := s * gr
		out_l[idx] += sl
		out_r[idx] += s_r
		dly_l[idx] += sl * dly_send
		dly_r[idx] += s_r * dly_send
		rev_l[idx] += sl * rev_send
		rev_r[idx] += s_r * rev_send
		idx += 1
		if idx >= n:
			idx = 0


func _synth_theme_hub() -> AudioStreamWAV:
	# Hub (中央光学大厅): 78 BPM Drumless Acoustic Felt-Piano & Harp Sanctuary in C Major (49.2s)
	return _synth_studio_chapter_mix({
		"bpm": 78.0,
		"seed": 100101,
		"perc_style": "none",
		"lead_style": "flute",
		"bass_style": "sustained",
		"low_bridge": true,
		"bass_level": 1.10,
		"pad_level": 1.18,
		"arp_level": 0.92,
		"dly_fb": 0.36,
		"dly_wet": 0.44,
		"rev_wet": 0.48,
		"prog": [
			"Cmaj9", "Am9", "Fmaj7", "G6sus4",
			"Cmaj9", "Am9", "Dm9", "G6",
			"Fmaj7", "G6", "Em7", "Am9",
			"Dm9", "Fmaj7", "Cmaj9", "G6sus4",
		],
		"bass_roots": {
			"Cmaj9": 65.41, "Am9": 55.00, "Fmaj7": 43.65, "G6sus4": 49.00,
			"Em7": 82.41, "Dm9": 73.42, "G6": 49.00,
		},
		"pad_voicings": {
			"Cmaj9":  [130.81, 196.00, 246.94, 293.66],
			"Am9":    [110.00, 196.00, 246.94, 329.63],
			"Fmaj7":  [174.61, 220.00, 261.63, 329.63],
			"G6sus4": [196.00, 261.63, 293.66, 329.63],
			"Em7":    [164.81, 196.00, 246.94, 293.66],
			"Dm9":    [146.83, 220.00, 261.63, 329.63],
			"G6":     [196.00, 246.94, 293.66, 329.63],
		},
		"arp_scales": {
			"Cmaj9":  [261.63, 293.66, 329.63, 392.00, 440.00, 329.63],
			"Am9":    [220.00, 261.63, 293.66, 329.63, 392.00, 293.66],
			"Fmaj7":  [220.00, 261.63, 293.66, 329.63, 392.00, 329.63],
			"G6sus4": [246.94, 261.63, 293.66, 329.63, 392.00, 293.66],
			"Em7":    [246.94, 293.66, 329.63, 392.00, 440.00, 329.63],
			"Dm9":    [220.00, 261.63, 293.66, 329.63, 392.00, 293.66],
			"G6":     [246.94, 293.66, 329.63, 392.00, 440.00, 329.63],
		},
		"arp_steps": [0, 4, 8, 12],
		"arp_pans": [-0.55, 0.55, -0.35, 0.35],
		"wrap_lead_freq": 293.66,
		"lead_notes": [
			# Spacious, slow breathing sanctuary lines (half-note & whole-note poise + low bridge)
			[0.00, 329.63, 1.80, 0.114, -0.10, false], # E4
			[0.50, 392.00, 1.75, 0.116,  0.04, true],  # G4
			[1.00, 329.63, 1.80, 0.112,  0.08, true],  # E4
			[1.50, 246.94, 1.75, 0.118, -0.04, true],  # B3 (warm low bridge)
			[2.00, 329.63, 1.60, 0.118,  0.06, true],  # E4
			[2.50, 440.00, 1.25, 0.120,  0.12, true],  # A4 (peak 1)
			[2.75, 493.88, 1.10, 0.116,  0.10, true],  # B4 (answering syllable)
			[3.00, 392.00, 1.75, 0.114,  0.00, true],  # G4
			[3.50, 293.66, 1.70, 0.116, -0.06, true],  # D4 (low cadence)

			[4.00, 329.63, 1.75, 0.118, -0.08, true],  # E4
			[4.50, 493.88, 1.65, 0.122,  0.06, true],  # B4
			[5.00, 523.25, 1.75, 0.124,  0.10, true],  # C5
			[5.50, 587.33, 1.65, 0.124,  0.14, true],  # D5
			[6.00, 659.25, 1.25, 0.124,  0.14, true],  # E5 (peak 1)
			[6.25, 698.46, 1.15, 0.120,  0.10, true],  # F5 (answering syllable)
			[6.50, 659.25, 1.65, 0.118,  0.04, true],  # E5
			[7.00, 523.25, 1.75, 0.116, -0.04, true],  # C5
			[7.50, 392.00, 1.65, 0.116, -0.06, true],  # G4

			[8.00, 523.25, 1.75, 0.124,  0.06, true],  # C5
			[8.50, 659.25, 1.65, 0.126,  0.12, true],  # E5
			[9.00, 783.99, 1.25, 0.122,  0.14, true],  # G5 (peak 1)
			[9.25, 659.25, 1.25, 0.122,  0.08, true],  # E5 (answering syllable)
			[9.50, 587.33, 1.65, 0.120,  0.02, true],  # D5
			[10.00, 493.88, 1.75, 0.120, -0.06, true], # B4
			[10.50, 587.33, 1.65, 0.124,  0.04, true], # D5
			[11.00, 659.25, 1.25, 0.126,  0.10, true], # E5 (climax 1)
			[11.25, 783.99, 1.25, 0.122,  0.14, true], # G5 (climax 2)
			[11.50, 659.25, 1.65, 0.122,  0.08, true], # E5

			[12.00, 587.33, 1.75, 0.120,  0.00, true], # D5
			[12.50, 523.25, 1.65, 0.118, -0.06, true], # C5
			[13.00, 440.00, 1.75, 0.116, -0.08, true], # A4
			[13.50, 392.00, 1.65, 0.114, -0.02, true], # G4
			[14.00, 440.00, 1.25, 0.116,  0.06, true], # A4 (tail peak 1)
			[14.25, 523.25, 1.25, 0.114,  0.04, true], # C5 (answering syllable)
			[14.50, 392.00, 1.65, 0.112, -0.02, true], # G4
			[15.00, 329.63, 1.65, 0.112, -0.06, true], # E4
			[15.50, 293.66, 1.70, 0.114, -0.08, true], # D4 -> E4
		],
	})


func _synth_theme_basic() -> AudioStreamWAV:
	# Basic (几何与色散 01-16): 114 BPM Upbeat Wooden Marimba Lab in D Major (33.7s)
	return _synth_studio_chapter_mix({
		"bpm": 114.0,
		"seed": 200202,
		"perc_style": "bright",
		"lead_style": "marimba",
		"bass_style": "groove",
		"bass_level": 1.0,
		"pad_level": 0.90,
		"arp_level": 1.04,
		"dly_fb": 0.38,
		"dly_wet": 0.52,
		"rev_wet": 0.32,
		"prog": [
			"Dmaj9", "Bm7", "Gmaj7", "A6",
			"Dmaj9", "F#m7", "Em9", "A6sus4",
			"Gmaj7", "A6", "F#m7", "Bm7",
			"Em9", "Gmaj7", "Dmaj9", "A6",
		],
		"bass_roots": {
			"Dmaj9": 73.42, "Bm7": 61.74, "Gmaj7": 49.00, "A6": 55.00,
			"F#m7": 92.50, "Em9": 82.41, "A6sus4": 55.00,
		},
		"pad_voicings": {
			"Dmaj9":  [146.83, 220.00, 277.18, 329.63],
			"Bm7":    [123.47, 185.00, 220.00, 293.66],
			"Gmaj7":  [196.00, 246.94, 293.66, 369.99],
			"A6":     [220.00, 277.18, 329.63, 369.99],
			"F#m7":   [185.00, 220.00, 277.18, 329.63],
			"Em9":    [164.81, 246.94, 293.66, 369.99],
			"A6sus4": [220.00, 293.66, 329.63, 369.99],
		},
		"arp_scales": {
			"Dmaj9":  [293.66, 329.63, 369.99, 440.00, 493.88, 369.99],
			"Bm7":    [246.94, 293.66, 329.63, 369.99, 440.00, 369.99],
			"Gmaj7":  [246.94, 293.66, 329.63, 369.99, 440.00, 329.63],
			"A6":     [277.18, 329.63, 369.99, 440.00, 493.88, 369.99],
			"F#m7":   [277.18, 329.63, 369.99, 440.00, 493.88, 329.63],
			"Em9":    [246.94, 293.66, 329.63, 369.99, 440.00, 369.99],
			"A6sus4": [293.66, 329.63, 369.99, 440.00, 493.88, 369.99],
		},
		"arp_steps": [0, 3, 6, 10, 12, 14],
		"arp_pans": [-0.60, 0.60, -0.40, 0.40, -0.50, 0.50],
		"wrap_lead_freq": 329.63,
		"lead_notes": [
			# Playful bouncy wooden marimba phrases (syncopated 8ths + beat-locked double-syllable peaks)
			[0.00, 587.33, 0.55, 0.145, -0.14, false], # D5
			[0.375, 493.88, 0.50, 0.130, 0.08, false], # B4
			[0.50, 440.00, 0.62, 0.140, -0.06, false], # A4
			[0.875, 369.99, 0.52, 0.132, 0.10, false], # F#4
			[1.25, 440.00, 0.55, 0.138, -0.10, false], # A4
			[1.50, 493.88, 0.62, 0.142,  0.12, false], # B4
			[2.00, 587.33, 0.58, 0.148, -0.08, false], # D5 (peak 1)
			[2.25, 659.25, 0.55, 0.142,  0.14, false], # E5 (answering syllable)
			[2.50, 587.33, 0.55, 0.138, -0.06, false], # D5
			[2.75, 493.88, 0.55, 0.134,  0.08, false], # B4
			[3.00, 440.00, 0.65, 0.136,  0.00, false], # A4
			[3.50, 554.37, 0.58, 0.134,  0.10, false], # C#5

			[4.00, 587.33, 0.55, 0.145, -0.12, false], # D5
			[4.25, 659.25, 0.52, 0.142,  0.12, false], # E5
			[4.50, 739.99, 0.60, 0.148, -0.06, false], # F#5
			[5.00, 659.25, 0.55, 0.140,  0.10, false], # E5
			[5.375, 587.33, 0.52, 0.136, -0.08, false],# D5
			[5.75, 739.99, 0.58, 0.146,  0.14, false], # F#5 (peak 1)
			[6.00, 783.99, 0.58, 0.142, -0.10, false], # G5 (answering syllable)
			[6.25, 739.99, 0.55, 0.140,  0.10, false], # F#5
			[6.50, 659.25, 0.55, 0.138, -0.06, false], # E5
			[7.00, 554.37, 0.62, 0.138,  0.04, false], # C#5
			[7.50, 587.33, 0.55, 0.136, -0.06, false], # D5
			[7.75, 659.25, 0.55, 0.140,  0.08, false], # E5

			[8.00, 739.99, 0.58, 0.150, -0.12, false], # F#5
			[8.375, 659.25, 0.52, 0.140, 0.10, false], # E5
			[8.75, 739.99, 0.55, 0.146, -0.08, false], # F#5
			[9.00, 783.99, 0.58, 0.146,  0.14, false], # G5 (peak 1)
			[9.25, 739.99, 0.55, 0.142, -0.10, false], # F#5 (answering syllable)
			[9.50, 659.25, 0.58, 0.140,  0.08, false], # E5
			[10.00, 587.33, 0.58, 0.142, -0.06, false],# D5
			[10.375, 659.25, 0.52, 0.138, 0.10, false],# E5
			[10.75, 739.99, 0.55, 0.146, -0.08, false],# F#5
			[11.00, 783.99, 0.58, 0.146,  0.14, false],# G5 (climax 1)
			[11.25, 739.99, 0.55, 0.142, -0.10, false],# F#5
			[11.50, 783.99, 0.55, 0.144,  0.10, false],# G5 (climax 2)
			[11.75, 739.99, 0.55, 0.140, -0.06, false],# F#5

			[12.00, 659.25, 0.58, 0.142,  0.08, false],# E5
			[12.50, 587.33, 0.58, 0.140, -0.08, false],# D5
			[13.00, 493.88, 0.58, 0.138,  0.06, false],# B4
			[13.375, 440.00, 0.55, 0.134, -0.06, false],# A4
			[14.00, 587.33, 0.58, 0.142,  0.10, false],# D5 (tail peak 1)
			[14.25, 659.25, 0.55, 0.138, -0.10, false],# E5 (answering syllable)
			[14.50, 587.33, 0.55, 0.136,  0.06, false],# D5
			[15.00, 554.37, 0.58, 0.136, -0.06, false],# C#5
			[15.50, 493.88, 0.55, 0.132,  0.04, false],# B4
			[15.75, 440.00, 0.55, 0.132, -0.04, false],# A4
		],
	})


func _synth_theme_workshop() -> AudioStreamWAV:
	# Workshop (自由工坊 17-19, 32-35): 124 BPM Crisp Clockwork Bell & Octave-Bass Atelier in G Major (31.0s)
	return _synth_studio_chapter_mix({
		"bpm": 124.0,
		"seed": 300303,
		"perc_style": "clockwork",
		"lead_style": "bell",
		"bass_style": "octave",
		"bass_level": 1.05,
		"pad_level": 0.84,
		"arp_level": 1.12,
		"dly_fb": 0.36,
		"dly_wet": 0.48,
		"rev_wet": 0.28,
		"prog": [
			"Gmaj7", "Em9", "Cadd9", "D6",
			"Gmaj7", "Bm7", "Am9", "D6sus4",
			"Cadd9", "D6", "Bm7", "Em9",
			"Am9", "Cadd9", "Gmaj7", "D6",
		],
		"bass_roots": {
			"Gmaj7": 49.00, "Em9": 82.41, "Cadd9": 65.41, "D6": 73.42,
			"Bm7": 61.74, "Am9": 55.00, "D6sus4": 73.42,
		},
		"pad_voicings": {
			"Gmaj7":  [196.00, 246.94, 293.66, 369.99],
			"Em9":    [164.81, 246.94, 293.66, 369.99],
			"Cadd9":  [130.81, 196.00, 293.66, 329.63],
			"D6":     [146.83, 220.00, 246.94, 369.99],
			"Bm7":    [123.47, 185.00, 220.00, 293.66],
			"Am9":    [110.00, 196.00, 246.94, 329.63],
			"D6sus4": [146.83, 196.00, 246.94, 293.66],
		},
		"arp_scales": {
			"Gmaj7":  [293.66, 329.63, 369.99, 392.00, 493.88, 392.00],
			"Em9":    [246.94, 293.66, 329.63, 369.99, 392.00, 329.63],
			"Cadd9":  [261.63, 293.66, 329.63, 392.00, 440.00, 329.63],
			"D6":     [246.94, 293.66, 329.63, 369.99, 440.00, 369.99],
			"Bm7":    [246.94, 293.66, 329.63, 369.99, 440.00, 329.63],
			"Am9":    [246.94, 261.63, 293.66, 329.63, 392.00, 329.63],
			"D6sus4": [246.94, 293.66, 329.63, 392.00, 440.00, 329.63],
		},
		"arp_steps": [0, 2, 4, 6, 8, 10, 12, 14],
		"arp_pans": [-0.62, 0.62, -0.40, 0.40, -0.54, 0.54, -0.34, 0.34],
		"wrap_lead_freq": 369.99,
		"lead_notes": [
			# Witty, crisp 124 BPM clockwork bell motif (short-long dotted rhythms + sparkling calls)
			[0.00, 493.88, 0.42, 0.130, -0.18, false], # B4
			[0.125, 587.33, 0.42, 0.122, 0.18, false], # D5
			[0.375, 493.88, 0.50, 0.128, -0.10, false],# B4
			[0.75, 392.00, 0.52, 0.126,  0.10, false], # G4
			[1.00, 493.88, 0.44, 0.128, -0.14, false], # B4
			[1.25, 440.00, 0.44, 0.124,  0.14, false], # A4
			[1.50, 392.00, 0.55, 0.126,  0.00, false], # G4
			[2.00, 523.25, 0.48, 0.134, -0.16, false], # C5 (peak 1)
			[2.25, 587.33, 0.48, 0.130,  0.16, false], # D5 (answering syllable)
			[2.50, 523.25, 0.46, 0.126, -0.08, false], # C5
			[3.00, 440.00, 0.48, 0.126,  0.08, false], # A4
			[3.375, 493.88, 0.44, 0.122, -0.12, false],# B4
			[3.625, 587.33, 0.48, 0.126,  0.12, false],# D5

			[4.00, 659.25, 0.46, 0.134, -0.16, false], # E5
			[4.125, 587.33, 0.42, 0.124, 0.16, false], # D5
			[4.375, 493.88, 0.48, 0.128, -0.10, false],# B4
			[4.75, 587.33, 0.48, 0.128,  0.10, false], # D5
			[5.00, 659.25, 0.52, 0.134, -0.12, false], # E5
			[5.50, 587.33, 0.48, 0.128,  0.12, false], # D5
			[6.00, 659.25, 0.48, 0.136, -0.14, false], # E5 (peak 1)
			[6.25, 739.99, 0.48, 0.130,  0.14, false], # F#5 (answering syllable)
			[6.50, 659.25, 0.48, 0.128, -0.08, false], # E5
			[7.00, 587.33, 0.52, 0.128,  0.08, false], # D5
			[7.50, 523.25, 0.46, 0.124, -0.10, false], # C5
			[7.75, 587.33, 0.48, 0.126,  0.10, false], # D5

			[8.00, 659.25, 0.48, 0.136, -0.16, false], # E5
			[8.25, 739.99, 0.46, 0.132,  0.16, false], # F#5
			[8.50, 659.25, 0.48, 0.130, -0.10, false], # E5
			[9.00, 739.99, 0.48, 0.134,  0.14, false], # F#5 (peak 1)
			[9.25, 783.99, 0.48, 0.128, -0.14, false], # G5 (answering syllable)
			[9.50, 739.99, 0.48, 0.128,  0.10, false], # F#5
			[10.00, 659.25, 0.50, 0.130, -0.12, false],# E5
			[10.375, 587.33, 0.44, 0.126, 0.12, false],# D5
			[10.75, 659.25, 0.48, 0.130, -0.10, false],# E5
			[11.00, 739.99, 0.48, 0.134,  0.14, false],# F#5 (climax 1)
			[11.25, 783.99, 0.48, 0.130, -0.14, false],# G5 (climax 2)
			[11.50, 739.99, 0.46, 0.128,  0.10, false],# F#5
			[11.75, 783.99, 0.48, 0.128, -0.10, false],# G5

			[12.00, 659.25, 0.50, 0.130,  0.12, false],# E5
			[12.50, 587.33, 0.50, 0.128, -0.12, false],# D5
			[13.00, 523.25, 0.48, 0.126,  0.10, false],# C5
			[13.375, 493.88, 0.46, 0.124, -0.10, false],# B4
			[14.00, 587.33, 0.48, 0.130,  0.12, false],# D5 (tail peak 1)
			[14.25, 659.25, 0.48, 0.126, -0.12, false],# E5 (answering syllable)
			[14.50, 587.33, 0.48, 0.124,  0.08, false],# D5
			[15.00, 493.88, 0.48, 0.124, -0.08, false],# B4
			[15.375, 440.00, 0.44, 0.120,  0.06, false],# A4
			[15.75, 392.00, 0.48, 0.122, -0.06, false],# G4
		],
	})


func _synth_theme_polarization() -> AudioStreamWAV:
	# Polarization (偏振与磁光 20-31): 84 BPM Dark Sci-Fi Synthwave Noir in F# Minor (45.7s)
	return _synth_studio_chapter_mix({
		"bpm": 84.0,
		"seed": 400404,
		"perc_style": "noir",
		"lead_style": "saw",
		"bass_style": "pumping8",
		"bass_level": 1.15,
		"pad_level": 0.92,
		"arp_level": 0.72,
		"dly_fb": 0.48,
		"dly_wet": 0.62,
		"rev_wet": 0.46,
		"prog": [
			"F#m9", "Dmaj7", "Aadd9", "E6",
			"F#m9", "C#m7", "Bm9", "E6sus4",
			"Dmaj7", "E6", "C#m7", "F#m9",
			"Bm9", "Dmaj7", "Aadd9", "E6",
		],
		"bass_roots": {
			"F#m9": 46.25, "Dmaj7": 73.42, "Aadd9": 55.00, "E6": 41.20,
			"C#m7": 69.30, "Bm9": 61.74, "E6sus4": 82.41,
		},
		"pad_voicings": {
			"F#m9":   [185.00, 220.00, 277.18, 329.63],
			"Dmaj7":  [146.83, 220.00, 277.18, 369.99],
			"Aadd9":  [110.00, 220.00, 277.18, 329.63],
			"E6":     [164.81, 246.94, 277.18, 329.63],
			"C#m7":   [138.59, 207.65, 246.94, 329.63],
			"Bm9":    [123.47, 185.00, 220.00, 277.18],
			"E6sus4": [164.81, 220.00, 277.18, 329.63],
		},
		"arp_scales": {
			"F#m9":   [220.00, 277.18, 329.63, 369.99],
			"Dmaj7":  [220.00, 277.18, 293.66, 369.99],
			"Aadd9":  [220.00, 277.18, 329.63, 415.30],
			"E6":     [246.94, 277.18, 329.63, 415.30],
			"C#m7":   [207.65, 246.94, 329.63, 369.99],
			"Bm9":    [220.00, 246.94, 293.66, 369.99],
			"E6sus4": [220.00, 246.94, 329.63, 369.99],
		},
		"arp_steps": [0, 6, 10, 14],
		"arp_pans": [-0.66, 0.66, -0.48, 0.48],
		"wrap_lead_freq": 329.63,
		"lead_notes": [
			# Dramatic, slow cinematic analog-saw synthwave lead (long sustained brooding notes)
			[0.00, 369.99, 1.95, 0.130, -0.12, false], # F#4
			[0.75, 329.63, 0.95, 0.120,  0.00, true],  # E4
			[1.00, 277.18, 2.05, 0.128,  0.10, true],  # C#4
			[2.00, 440.00, 1.45, 0.134, -0.10, true],  # A4 (peak 1)
			[2.50, 493.88, 1.35, 0.130,  0.10, true],  # B4 (answering syllable)
			[3.00, 415.30, 1.90, 0.128,  0.00, true],  # G#4
			[3.75, 369.99, 0.95, 0.122, -0.08, true],  # F#4

			[4.00, 440.00, 1.85, 0.134, -0.12, true],  # A4
			[4.75, 493.88, 0.95, 0.128,  0.00, true],  # B4
			[5.00, 554.37, 1.85, 0.138,  0.12, true],  # C#5
			[5.75, 659.25, 0.95, 0.138,  0.14, true],  # E5 (peak 1)
			[6.00, 739.99, 1.40, 0.134,  0.10, true],  # F#5 (answering syllable)
			[6.50, 659.25, 1.40, 0.132,  0.00, true],  # E5
			[7.00, 554.37, 1.85, 0.130, -0.08, true],  # C#5
			[7.75, 493.88, 0.95, 0.126,  0.00, true],  # B4

			[8.00, 587.33, 1.85, 0.138,  0.10, true],  # D5
			[8.75, 659.25, 0.95, 0.138,  0.14, true],  # E5
			[9.00, 739.99, 1.45, 0.136,  0.14, true],  # F#5 (peak 1)
			[9.50, 659.25, 1.45, 0.134,  0.06, true],  # E5 (answering syllable)
			[10.00, 554.37, 1.85, 0.132, -0.08, true], # C#5
			[10.75, 659.25, 0.95, 0.134,  0.06, true], # E5
			[11.00, 739.99, 1.40, 0.138,  0.12, true], # F#5 (climax 1)
			[11.50, 830.61, 1.40, 0.130,  0.14, true], # G#5 (climax 2)

			[12.00, 739.99, 1.85, 0.134,  0.04, true], # F#5
			[12.75, 659.25, 0.95, 0.130, -0.04, true], # E5
			[13.00, 587.33, 1.85, 0.130, -0.10, true], # D5
			[14.00, 554.37, 1.40, 0.130,  0.06, true], # C#5 (tail peak 1)
			[14.50, 587.33, 1.40, 0.128,  0.08, true], # D5 (answering syllable)
			[15.00, 493.88, 1.45, 0.124, -0.04, true], # B4
			[15.50, 415.30, 0.95, 0.120, -0.08, true], # G#4
			[15.75, 329.63, 0.95, 0.118, -0.10, true], # E4 -> F#4
		],
	})


func _synth_theme_wave() -> AudioStreamWAV:
	# Wave (波动干涉 36-42): 90 BPM Ethereal Liquid Harp & Cathedral Flute Finale in E Minor (42.7s)
	return _synth_studio_chapter_mix({
		"bpm": 90.0,
		"seed": 500505,
		"perc_style": "drift",
		"lead_style": "flute",
		"bass_style": "swell",
		"low_bridge": true,
		"bass_level": 1.08,
		"pad_level": 1.12,
		"arp_level": 1.16,
		"dly_fb": 0.50,
		"dly_wet": 0.65,
		"rev_wet": 0.54,
		"prog": [
			"Em9", "Cmaj7#11", "Gmaj9", "Bm7",
			"Am9", "Em9", "Cmaj7#11", "D6",
			"Cmaj7#11", "D6", "Bm7", "Em9",
			"Am9", "Cmaj7#11", "Gmaj9", "Bm7",
		],
		"bass_roots": {
			"Em9": 82.41, "Cmaj7#11": 65.41, "Gmaj9": 49.00,
			"Bm7": 61.74, "Am9": 55.00, "D6": 73.42,
		},
		"pad_voicings": {
			"Em9":      [164.81, 246.94, 293.66, 369.99],
			"Cmaj7#11": [130.81, 196.00, 246.94, 369.99],
			"Gmaj9":    [196.00, 246.94, 369.99, 440.00],
			"Bm7":      [123.47, 185.00, 220.00, 293.66],
			"Am9":      [110.00, 196.00, 246.94, 329.63],
			"D6":       [146.83, 220.00, 246.94, 369.99],
		},
		"arp_scales": {
			"Em9":      [246.94, 293.66, 329.63, 369.99, 392.00, 493.88, 392.00, 329.63],
			"Cmaj7#11": [246.94, 261.63, 293.66, 329.63, 369.99, 493.88, 369.99, 329.63],
			"Gmaj9":    [246.94, 293.66, 369.99, 392.00, 440.00, 493.88, 440.00, 369.99],
			"Bm7":      [246.94, 293.66, 329.63, 369.99, 440.00, 493.88, 369.99, 329.63],
			"Am9":      [246.94, 261.63, 293.66, 329.63, 392.00, 440.00, 392.00, 329.63],
			"D6":       [246.94, 293.66, 329.63, 369.99, 440.00, 493.88, 440.00, 369.99],
		},
		"arp_steps": [0, 2, 4, 6, 8, 10, 12, 14],
		"arp_pans": [-0.72, -0.42, -0.14, 0.14, 0.42, 0.72, 0.36, -0.36],
		"wrap_lead_freq": 369.99,
		"lead_notes": [
			# Sweeping, liquid wave-interference flute arcs floating above cascading stereo harp waves
			[0.00, 493.88, 1.95, 0.120, -0.14, false], # B4
			[0.75, 440.00, 0.95, 0.114,  0.00, true],  # A4
			[1.00, 369.99, 1.95, 0.118,  0.12, true],  # F#4
			[1.75, 392.00, 0.95, 0.116,  0.06, true],  # G4
			[2.00, 493.88, 1.35, 0.122, -0.10, true],  # B4 (wave peak 1)
			[2.50, 587.33, 1.35, 0.120,  0.14, true],  # D5 (answering crest)
			[3.00, 493.88, 1.95, 0.118,  0.02, true],  # B4

			[4.00, 523.25, 1.95, 0.124, -0.12, true],  # C5
			[4.75, 493.88, 0.95, 0.120, -0.02, true],  # B4
			[5.00, 587.33, 1.95, 0.126,  0.10, true],  # D5
			[5.75, 659.25, 0.95, 0.128,  0.14, true],  # E5 (wave peak 1)
			[6.00, 739.99, 1.35, 0.126,  0.14, true],  # F#5 (answering crest)
			[6.50, 659.25, 1.35, 0.122,  0.04, true],  # E5
			[7.00, 587.33, 1.95, 0.120, -0.08, true],  # D5

			[8.00, 659.25, 1.95, 0.128,  0.10, true],  # E5
			[8.75, 739.99, 0.95, 0.128,  0.16, true],  # F#5
			[9.00, 783.99, 1.35, 0.126,  0.16, true],  # G5 (climax crest 1)
			[9.50, 739.99, 1.35, 0.126,  0.08, true],  # F#5 (answering crest)
			[10.00, 659.25, 1.95, 0.124, -0.08, true], # E5
			[10.75, 739.99, 0.95, 0.126,  0.08, true], # F#5
			[11.00, 783.99, 1.35, 0.126,  0.14, true], # G5 (finale peak 1)
			[11.50, 739.99, 1.35, 0.124,  0.10, true], # F#5 (answering crest)

			[12.00, 659.25, 1.95, 0.124, -0.04, true], # E5
			[13.00, 587.33, 1.95, 0.120, -0.10, true], # D5
			[14.00, 523.25, 1.35, 0.120,  0.06, true], # C5 (tail peak 1)
			[14.50, 587.33, 1.35, 0.118,  0.08, true], # D5 (answering crest)
			[15.00, 493.88, 1.35, 0.116, -0.04, true], # B4
			[15.50, 369.99, 1.35, 0.114, -0.10, true], # F#4 -> B4
		],
	})


# ==============================================================================
# STUDIO-MIXED PURE PROCEDURAL STEREO SHOWCASE ("Prism Resonance")
# 16-Bar (38.4s @ 100 BPM) True Stereo 16 kHz Multi-Stem + Ping-Pong + Reverb
# ==============================================================================

func _synth_procedural_mix() -> AudioStreamWAV:
	var sr := MIX_SAMPLE_RATE
	var bars := 16
	var bar_sec := 2.4 # 100 BPM: beat = 0.6s, 16th = 0.15s, 16 bars = 38.4s
	var n := int(float(bars) * bar_sec * float(sr))

	var dry_l := PackedFloat32Array()
	var dry_r := PackedFloat32Array()
	var dly_l := PackedFloat32Array()
	var dly_r := PackedFloat32Array()
	var rev_l := PackedFloat32Array()
	var rev_r := PackedFloat32Array()
	dry_l.resize(n)
	dry_r.resize(n)
	dly_l.resize(n)
	dly_r.resize(n)
	rev_l.resize(n)
	rev_r.resize(n)

	# Jazz-Sci-Fi D Dorian / D Minor Progression (A1 -> A2 -> B1 -> B2 turnaround)
	var prog: Array[String] = [
		"Dm9", "Bbmaj7#11", "Gm9", "C6/9",
		"Dm9", "Bbmaj7#11", "Gm9", "A7alt",
		"Bbmaj7#11", "C6/9", "Dm9", "Fmaj9",
		"Gm9", "Bbmaj7#11", "C6/9", "A7alt",
	]
	var bass_roots: Dictionary = {
		"Dm9": 73.42,       # D2
		"Bbmaj7#11": 58.27, # Bb1
		"Gm9": 49.00,       # G1
		"C6/9": 65.41,      # C2
		"A7alt": 55.00,     # A1
		"Fmaj9": 87.31,     # F2
	}
	var pad_voicings: Dictionary = {
		"Dm9":       [146.83, 220.00, 261.63, 329.63], # D3, A3, C4, E4
		"Bbmaj7#11": [116.54, 220.00, 261.63, 329.63], # Bb2, A3, C4, E4
		"Gm9":       [196.00, 233.08, 349.23, 440.00], # G3, Bb3, F4, A4
		"C6/9":      [130.81, 164.81, 220.00, 293.66], # C3, E3, A3, D4
		"A7alt":     [110.00, 196.00, 261.63, 349.23], # A2, G3, C4(#9), F4(b13)
		"Fmaj9":     [174.61, 261.63, 329.63, 392.00], # F3, C4, E4, G4
	}
	var arp_scales: Dictionary = {
		"Dm9":       [261.63, 293.66, 329.63, 349.23, 440.00, 349.23], # C4, D4, E4, F4, A4, F4
		"Bbmaj7#11": [233.08, 261.63, 293.66, 329.63, 440.00, 329.63], # Bb3, C4, D4, E4, A4, E4
		"Gm9":       [233.08, 293.66, 349.23, 392.00, 440.00, 349.23], # Bb3, D4, F4, G4, A4, F4
		"C6/9":      [261.63, 293.66, 329.63, 392.00, 440.00, 329.63], # C4, D4, E4, G4, A4, E4
		"A7alt":     [220.00, 261.63, 329.63, 349.23, 392.00, 329.63], # A3, C4, E4, F4, G4, E4
		"Fmaj9":     [261.63, 293.66, 329.63, 392.00, 440.00, 349.23], # C4, D4, E4, G4, A4, F4
	}

	var rng := RandomNumberGenerator.new()
	rng.seed = 20260719
	var arp_steps: Array[int] = [0, 3, 6, 8, 10, 14]
	var arp_pans: Array[float] = [-0.58, 0.58, -0.38, 0.38, -0.48, 0.48]

	for b in bars:
		var cname: String = prog[b]
		var t_bar := float(b) * bar_sec
		var is_b := b >= 8
		var dyn := 1.10 if is_b else 1.0

		# --- STEM 1: Sub & Warm Analog Bass (Center-panned, dry) ---
		var root: float = bass_roots[cname]
		_mix_add_analog_bass(dry_l, dry_r, n, int(t_bar * sr) % n, 0.96, root, 0.27 * dyn, sr)
		_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + 1.05) * sr) % n, 0.42, root, 0.17 * dyn, sr)
		_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + 1.50) * sr) % n, 0.72, root * (1.5 if (b % 4 == 3) else 1.0), 0.22 * dyn, sr)
		if b % 2 == 1:
			_mix_add_analog_bass(dry_l, dry_r, n, int((t_bar + 2.10) * sr) % n, 0.28, root * 2.0, 0.14 * dyn, sr)

		# --- STEM 2: Wide Stereo Pad / Rhodes Chords ---
		var chord: Array = pad_voicings[cname]
		for ci in chord.size():
			var c_freq: float = chord[ci]
			var c_start := int((t_bar + float(ci) * 0.036) * sr) % n
			var c_wgt := 1.0 if ci == 0 else (0.86 if ci == 1 else 0.76)
			_mix_add_stereo_rhodes_note(dry_l, dry_r, rev_l, rev_r, n, c_start, 2.34, c_freq, 0.088 * c_wgt * dyn, 0.34, sr)
		if is_b:
			# Warm mid-register inner-voice cushion on beat 3.5 (no abrupt high octave jump)
			var s_start := int((t_bar + 1.50) * sr) % n
			_mix_add_stereo_rhodes_note(dry_l, dry_r, rev_l, rev_r, n, s_start, 0.98, float(chord[2]), 0.048, 0.40, sr)
			_mix_add_stereo_rhodes_note(dry_l, dry_r, rev_l, rev_r, n, (s_start + 560) % n, 0.94, float(chord[3]), 0.042, 0.40, sr)

		# --- STEM 3: Syncopated Stereo Karplus-Strong Arpeggio (Smooth Voice-Led Bed) ---
		var ascale: Array = arp_scales[cname]
		var shift := (1 if is_b else 0) + (b % 2)
		for si in arp_steps.size():
			var step_sec := float(arp_steps[si]) * 0.15
			var note_f: float = ascale[(si + shift) % ascale.size()]
			var pan: float = arp_pans[si]
			var freq_tame := clampf(380.0 / note_f, 0.74, 1.08)
			var vel := (0.098 if si % 2 == 0 else 0.078) * dyn * freq_tame
			_mix_add_ks_pluck(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + step_sec) * sr) % n, 0.56, note_f, vel, pan, 0.40, 0.28, sr, rng)

		# --- STEM 5: Subtle Micro-Percussion Groove ---
		# Soft filtered kick pulse
		_mix_add_kick(dry_l, dry_r, n, int(t_bar * sr) % n, 0.24 * dyn, sr)
		_mix_add_kick(dry_l, dry_r, n, int((t_bar + 1.05) * sr) % n, 0.15 * dyn, sr)
		_mix_add_kick(dry_l, dry_r, n, int((t_bar + 1.50) * sr) % n, 0.20 * dyn, sr)
		if is_b:
			_mix_add_kick(dry_l, dry_r, n, int((t_bar + 0.60) * sr) % n, 0.13, sr)

		# Woody rim-click / optical tick on beats 2 & 4
		_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + 0.60) * sr) % n, 0.14 * dyn, -0.24, sr, rng)
		_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + 1.80) * sr) % n, 0.15 * dyn, -0.20, sr, rng)
		if b % 4 == 3:
			_mix_add_rim(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, int((t_bar + 2.10) * sr) % n, 0.09, 0.22, sr, rng)

		# Delicate brushed hi-hat 8th/16th groove
		for h_i in 8:
			var h_sec := float(h_i) * 0.30 + (0.014 if (h_i % 2 == 1) else 0.0)
			var h_amp := (0.068 if (h_i % 2 == 1) else 0.036) * (1.15 if is_b else 0.92)
			var h_dur := 0.055 if (h_i % 2 == 1) else 0.032
			_mix_add_hat(dry_l, dry_r, rev_l, rev_r, n, int((t_bar + h_sec) * sr) % n, h_dur, h_amp, 0.26, sr, rng)

	# --- STEM 4: Beat-Locked Legato Glass-Flute / Analog FM Lead (4 Connected Phrases) ---
	# Quantized cleanly to 4/4 beat grid (.00=Beat1 Kick, .25=Beat2 Rim, .50=Beat3, .75=Beat4 Rim)
	# Format: [bar_pos, freq_hz, dur_sec, amp, pan, legato_glide]
	var lead_notes: Array = [
		# Phrase 1 (Bars 0-3): Warm mid-register singing theme; high peak locked to Bar 2 Beats 1-2-3-4
		[0.00, 349.23, 0.78, 0.114, -0.10, false], # Beat 1 (Kick): F4
		[0.25, 329.63, 0.78, 0.108, -0.06, true],  # Beat 2 (Rim):  E4
		[0.50, 293.66, 1.32, 0.116, -0.02, true],  # Beat 3:        D4
		[1.00, 329.63, 0.78, 0.108,  0.04, true],  # Beat 1 (Kick): E4
		[1.25, 349.23, 0.78, 0.114,  0.08, true],  # Beat 2 (Rim):  F4
		[1.50, 392.00, 1.08, 0.118,  0.12, true],  # Beat 3:        G4
		[2.00, 440.00, 0.78, 0.124,  0.14, true],  # Beat 1 (Kick): A4 (high peak 1)
		[2.25, 466.16, 0.78, 0.120,  0.12, true],  # Beat 2 (Rim):  Bb4 (locked answering syllable)
		[2.50, 440.00, 0.78, 0.118,  0.08, true],  # Beat 3:        A4
		[2.75, 392.00, 0.78, 0.114,  0.04, true],  # Beat 4 (Rim):  G4
		[3.00, 349.23, 1.08, 0.112,  0.00, true],  # Beat 1 (Kick): F4
		[3.50, 329.63, 0.78, 0.108, -0.06, true],  # Beat 3:        E4
		[3.75, 392.00, 0.78, 0.114, -0.08, true],  # Beat 4 (Rim):  G4 (pickup into Phrase 2)

		# Phrase 2 (Bars 4-7): Rising lyrical line; high E5->F5->E5 locked onto Bar 5.75 - 6.25
		[4.00, 440.00, 1.08, 0.126, -0.10, true],  # Beat 1 (Kick): A4
		[4.50, 392.00, 0.78, 0.116, -0.06, true],  # Beat 3:        G4
		[4.75, 440.00, 0.78, 0.122, -0.02, true],  # Beat 4 (Rim):  A4
		[5.00, 523.25, 1.08, 0.128,  0.05, true],  # Beat 1 (Kick): C5
		[5.50, 587.33, 0.78, 0.128,  0.10, true],  # Beat 3:        D5
		[5.75, 659.25, 0.78, 0.130,  0.14, true],  # Beat 4 (Rim):  E5 (high peak 1)
		[6.00, 698.46, 0.78, 0.128,  0.14, true],  # Beat 1 (Kick): F5 (locked answering syllable)
		[6.25, 659.25, 0.78, 0.124,  0.10, true],  # Beat 2 (Rim):  E5
		[6.50, 587.33, 0.78, 0.122,  0.04, true],  # Beat 3:        D5
		[6.75, 523.25, 0.78, 0.118, -0.02, true],  # Beat 4 (Rim):  C5
		[7.00, 440.00, 1.08, 0.118, -0.08, true],  # Beat 1 (Kick): A4
		[7.50, 493.88, 0.78, 0.118, -0.02, true],  # Beat 3:        B4 (Dorian lift)
		[7.75, 523.25, 0.78, 0.124,  0.06, true],  # Beat 4 (Rim):  C5 (pickup into Phrase 3)

		# Phrase 3 (Bars 8-11): Soaring climax; every high syllable locks dead-on Kick & Rim
		[8.00, 587.33, 1.08, 0.132,  0.10, true],  # Beat 1 (Kick): D5
		[8.50, 659.25, 0.78, 0.132,  0.14, true],  # Beat 3:        E5
		[8.75, 698.46, 0.78, 0.132,  0.16, true],  # Beat 4 (Rim):  F5
		[9.00, 783.99, 0.78, 0.130,  0.16, true],  # Beat 1 (Kick): G5 (locked high arch)
		[9.25, 698.46, 0.78, 0.126,  0.10, true],  # Beat 2 (Rim):  F5 (answering syllable)
		[9.50, 659.25, 0.78, 0.124,  0.04, true],  # Beat 3:        E5
		[9.75, 587.33, 0.78, 0.124, -0.02, true],  # Beat 4 (Rim):  D5
		[10.00, 523.25, 1.08, 0.124, -0.06, true], # Beat 1 (Kick): C5
		[10.50, 587.33, 0.78, 0.126,  0.00, true], # Beat 3:        D5
		[10.75, 659.25, 0.78, 0.130,  0.06, true], # Beat 4 (Rim):  E5
		[11.00, 698.46, 0.78, 0.132,  0.10, true], # Beat 1 (Kick): F5 (climax climb)
		[11.25, 783.99, 0.78, 0.130,  0.14, true], # Beat 2 (Rim):  G5 (climax peak 1)
		[11.50, 698.46, 0.78, 0.126,  0.12, true], # Beat 3:        F5 (connecting turn)
		[11.75, 783.99, 0.78, 0.126,  0.10, true], # Beat 4 (Rim):  G5 (climax peak 2)

		# Phrase 4 (Bars 12-15): Beat-locked descent resolving cleanly into Bar 0 Beat 1 (F4)
		[12.00, 698.46, 0.78, 0.126,  0.04, true], # Beat 1 (Kick): F5 (climax release)
		[12.25, 659.25, 0.78, 0.124,  0.00, true], # Beat 2 (Rim):  E5
		[12.50, 587.33, 1.08, 0.124, -0.06, true], # Beat 3:        D5
		[13.00, 523.25, 0.78, 0.120, -0.10, true], # Beat 1 (Kick): C5
		[13.25, 466.16, 0.78, 0.118, -0.12, true], # Beat 2 (Rim):  Bb4
		[13.50, 440.00, 0.78, 0.118, -0.06, true], # Beat 3:        A4
		[13.75, 392.00, 0.78, 0.114,  0.00, true], # Beat 4 (Rim):  G4
		[14.00, 440.00, 0.78, 0.118,  0.04, true], # Beat 1 (Kick): A4
		[14.25, 523.25, 0.78, 0.122,  0.08, true], # Beat 2 (Rim):  C5 (tail peak 1)
		[14.50, 587.33, 0.78, 0.120,  0.08, true], # Beat 3:        D5 (answering syllable)
		[14.75, 523.25, 0.78, 0.118,  0.04, true], # Beat 4 (Rim):  C5
		[15.00, 440.00, 0.78, 0.116, -0.02, true], # Beat 1 (Kick): A4
		[15.25, 392.00, 0.78, 0.112, -0.06, true], # Beat 2 (Rim):  G4
		[15.50, 349.23, 0.78, 0.110, -0.08, true], # Beat 3:        F4
		[15.75, 329.63, 0.78, 0.108, -0.10, true], # Beat 4 (Rim):  E4 (resolves onto Bar 0 Beat 1 F4)
	]
	var prev_lead_f: float = 329.63 # Wraps smoothly from final E4 into Bar 0 F4
	for ln in lead_notes:
		var l_start := int(float(ln[0]) * bar_sec * float(sr)) % n
		var l_freq: float = float(ln[1])
		var from_f: float = prev_lead_f if bool(ln[5]) else l_freq
		_mix_add_fm_lead_note(dry_l, dry_r, dly_l, dly_r, rev_l, rev_r, n, l_start, float(ln[2]), l_freq, from_f, float(ln[3]), float(ln[4]), 0.42, 0.44, sr)
		prev_lead_f = l_freq

	# --- FX BUS 1: Circular Stereo Ping-Pong Delay (Dotted 8th = 0.45s) ---
	_mix_apply_pingpong_delay(dry_l, dry_r, dly_l, dly_r, n, int(0.45 * float(sr)), 0.42, 0.58)

	# --- FX BUS 2: Circular Algorithmic Stereo Reverb (3-Comb + Allpass) ---
	_mix_apply_stereo_reverb(dry_l, dry_r, rev_l, rev_r, n, 0.38)

	# --- MASTER BUS: DC-Block HPF + Analog Soft-Clip + Peak Normalize (0.82) ---
	return _mix_master_stereo(dry_l, dry_r, n, sr, 0.82)


func _mix_add_analog_bass(out_l: PackedFloat32Array, out_r: PackedFloat32Array, n: int, start_idx: int, dur_sec: float, freq: float, amp: float, sr: int) -> void:
	var len_s := int(dur_sec * float(sr))
	var atk_s := maxi(1, int(0.010 * float(sr)))
	var rel_s := maxi(1, int(0.036 * float(sr)))
	var inv_sr := 1.0 / float(sr)
	var ph := 0.0
	var idx := start_idx
	for k in len_s:
		var sec := float(k) * inv_sr
		var f_inst := freq * (1.0 + 0.035 * exp(-sec * 45.0))
		ph += TAU * f_inst * inv_sr
		var filt := 0.22 + 0.78 * exp(-sec * 5.2)
		var raw := sin(ph) * 0.64 + sin(ph * 2.0) * 0.24 * filt + sin(ph * 3.0) * 0.12 * filt * filt
		var env := 1.0
		if k < atk_s:
			env = float(k) / float(atk_s)
		elif k > len_s - rel_s:
			env = float(len_s - k) / float(rel_s)
		var v := tanh(raw * 1.45) * 0.78 * env * amp
		out_l[idx] += v
		out_r[idx] += v
		idx += 1
		if idx >= n:
			idx = 0


func _mix_add_stereo_rhodes_note(out_l: PackedFloat32Array, out_r: PackedFloat32Array, rev_l: PackedFloat32Array, rev_r: PackedFloat32Array, n: int, start_idx: int, dur_sec: float, freq: float, amp: float, rev_send: float, sr: int) -> void:
	var len_s := int(dur_sec * float(sr))
	var atk_s := maxi(1, int(0.014 * float(sr)))
	var inv_atk := 1.0 / float(atk_s)
	var f_sr := float(sr)

	# Slightly detuned L/R fundamental recursive oscillators for lush chorus spread
	var wl := TAU * (freq - 0.55) / f_sr
	var cl := 2.0 * cos(wl)
	var sl0 := 0.0
	var sl1 := sin(wl)

	var wr := TAU * (freq + 0.55) / f_sr
	var cr := 2.0 * cos(wr)
	var sr0 := 0.0
	var sr1 := sin(wr)

	# Warm 2nd harmonic & glassy Rhodes tine 3rd harmonic
	var w2 := TAU * (freq * 2.0) / f_sr
	var c2 := 2.0 * cos(w2)
	var s20 := 0.0
	var s21 := sin(w2)

	var w3 := TAU * (freq * 3.004) / f_sr
	var c3 := 2.0 * cos(w3)
	var s30 := 0.0
	var s31 := sin(w3)

	# Gentle 1.25 Hz stereo tremolo LFO
	var wt := TAU * 1.25 / f_sr
	var ct := 2.0 * cos(wt)
	var st0 := 0.0
	var st1 := sin(wt)

	var d_body := exp(-2.4 / float(len_s))
	var d_h2 := exp(-5.2 / float(len_s))
	var d_tine := exp(-15.0 / float(len_s))
	var eb := 1.0
	var e2 := 1.0
	var e3 := 1.0
	var idx := start_idx

	for k in len_s:
		var vl := cl * sl1 - sl0; sl0 = sl1; sl1 = vl
		var vr := cr * sr1 - sr0; sr0 = sr1; sr1 = vr
		var v2 := c2 * s21 - s20; s20 = s21; s21 = v2
		var v3 := c3 * s31 - s30; s30 = s31; s31 = v3
		var vt := ct * st1 - st0; st0 = st1; st1 = vt

		var atk := 1.0 if k >= atk_s else (float(k) * inv_atk)
		var common := (v2 * 0.20 * e2 + v3 * 0.14 * e3)
		var sig_l := (vl * 0.68 * eb + common) * atk * amp * (0.90 + 0.10 * vt)
		var sig_r := (vr * 0.68 * eb + common) * atk * amp * (0.90 - 0.10 * vt)
		out_l[idx] += sig_l
		out_r[idx] += sig_r
		rev_l[idx] += sig_l * rev_send
		rev_r[idx] += sig_r * rev_send

		eb *= d_body
		e2 *= d_h2
		e3 *= d_tine
		idx += 1
		if idx >= n:
			idx = 0


func _mix_add_ks_pluck(out_l: PackedFloat32Array, out_r: PackedFloat32Array, dly_l: PackedFloat32Array, dly_r: PackedFloat32Array, rev_l: PackedFloat32Array, rev_r: PackedFloat32Array, n: int, start_idx: int, dur_sec: float, freq: float, amp: float, pan: float, dly_send: float, rev_send: float, sr: int, rng: RandomNumberGenerator) -> void:
	# Silky, warm Karplus-Strong plucked harp bed (softened excitation & warmer damping)
	var dlen := clampi(int(round(float(sr) / freq)), 8, 1024)
	var line := PackedFloat32Array()
	line.resize(dlen)
	var lp := 0.0
	for i in dlen:
		lp += 0.24 * (rng.randf_range(-1.0, 1.0) - lp)
		line[i] = lp * 0.50 + sin(TAU * float(i) / float(dlen)) * 0.50

	var angle := (clampf(pan, -1.0, 1.0) + 1.0) * (PI * 0.25)
	var gl := cos(angle) * amp
	var gr := sin(angle) * amp
	var len_s := int(dur_sec * float(sr))
	var atk_s := maxi(1, int(0.012 * float(sr)))
	var rel_s := maxi(1, int(0.055 * float(sr)))
	var inv_atk := 1.0 / float(atk_s)
	var damp := 0.991
	var p := 0
	var p_prev := dlen - 1
	var idx := start_idx

	for k in len_s:
		var y := (0.38 * line[p] + 0.62 * line[p_prev]) * damp
		line[p] = y
		p_prev = p
		p += 1
		if p >= dlen:
			p = 0
		var env := 1.0
		if k < atk_s:
			env = float(k) * inv_atk
		elif k > len_s - rel_s:
			env = float(len_s - k) / float(rel_s)
		var s := y * env
		var sl := s * gl
		var s_r := s * gr
		out_l[idx] += sl
		out_r[idx] += s_r
		dly_l[idx] += sl * dly_send
		dly_r[idx] += s_r * dly_send
		rev_l[idx] += sl * rev_send
		rev_r[idx] += s_r * rev_send
		idx += 1
		if idx >= n:
			idx = 0


func _mix_add_fm_lead_note(out_l: PackedFloat32Array, out_r: PackedFloat32Array, dly_l: PackedFloat32Array, dly_r: PackedFloat32Array, rev_l: PackedFloat32Array, rev_r: PackedFloat32Array, n: int, start_idx: int, dur_sec: float, freq: float, from_freq: float, amp: float, pan: float, dly_send: float, rev_send: float, sr: int) -> void:
	# Silky beat-locked legato glass-flute / warm analog FM lead with crisp portamento & warm LP
	var len_s := int(dur_sec * float(sr))
	var atk_s := maxi(1, int(0.026 * float(sr)))
	var rel_s := maxi(1, int(0.155 * float(sr)))
	var inv_sr := 1.0 / float(sr)
	var angle := (clampf(pan, -1.0, 1.0) + 1.0) * (PI * 0.25)
	var gl := cos(angle) * amp
	var gr := sin(angle) * amp
	var lp_alpha := 1.0 - exp(-TAU * 2100.0 * inv_sr)
	var lp := 0.0

	var ph_c := 0.0
	var ph_m := 0.0
	var ph_v := 0.0
	var idx := start_idx
	for k in len_s:
		var sec := float(k) * inv_sr
		ph_v += TAU * 4.8 * inv_sr
		var vib_env := clampf((sec - 0.16) / 0.24, 0.0, 1.0)
		var glide := exp(-sec * 48.0)
		var f_base := freq + (from_freq - freq) * glide
		var f_inst := f_base * (1.0 + 0.0038 * vib_env * sin(ph_v))
		ph_c += TAU * f_inst * inv_sr
		ph_m += TAU * (f_inst * 2.0) * inv_sr

		# Warm mellow FM index (0.75 -> 0.12) + gentle 1-pole LP roll-off
		var mod_idx := 0.12 + 0.63 * exp(-sec * 4.5)
		var raw := sin(ph_c + mod_idx * sin(ph_m))
		lp += lp_alpha * (raw - lp)

		var env := exp(-sec * 0.72)
		if k < atk_s:
			var a_t := float(k) / float(atk_s)
			env *= 0.5 - 0.5 * cos(a_t * PI)
		elif k > len_s - rel_s:
			var r_t := float(len_s - k) / float(rel_s)
			env *= 0.5 - 0.5 * cos(r_t * PI)

		var s := lp * env
		var sl := s * gl
		var s_r := s * gr
		out_l[idx] += sl
		out_r[idx] += s_r
		dly_l[idx] += sl * dly_send
		dly_r[idx] += s_r * dly_send
		rev_l[idx] += sl * rev_send
		rev_r[idx] += s_r * rev_send
		idx += 1
		if idx >= n:
			idx = 0


func _mix_add_kick(out_l: PackedFloat32Array, out_r: PackedFloat32Array, n: int, start_idx: int, amp: float, sr: int) -> void:
	var len_s := int(0.16 * float(sr))
	var inv_sr := 1.0 / float(sr)
	var ph := 0.0
	var idx := start_idx
	for k in len_s:
		var sec := float(k) * inv_sr
		var f := 50.0 + 95.0 * exp(-sec * 38.0)
		ph += TAU * f * inv_sr
		var env := exp(-sec * 18.0) * minf(1.0, float(k) / 8.0)
		var v := tanh(sin(ph) * 1.25) * env * amp
		out_l[idx] += v
		out_r[idx] += v
		idx += 1
		if idx >= n:
			idx = 0


func _mix_add_hat(out_l: PackedFloat32Array, out_r: PackedFloat32Array, rev_l: PackedFloat32Array, rev_r: PackedFloat32Array, n: int, start_idx: int, dur_sec: float, amp: float, pan: float, sr: int, rng: RandomNumberGenerator) -> void:
	var len_s := int(dur_sec * float(sr))
	var inv_sr := 1.0 / float(sr)
	var angle := (clampf(pan, -1.0, 1.0) + 1.0) * (PI * 0.25)
	var gl := cos(angle) * amp
	var gr := sin(angle) * amp
	var hp1 := 0.0
	var hp2 := 0.0
	var prev1 := 0.0
	var prev2 := 0.0
	var idx := start_idx
	for k in len_s:
		var sec := float(k) * inv_sr
		var raw := rng.randf_range(-1.0, 1.0)
		hp1 = 0.78 * (hp1 + raw - prev1)
		prev1 = raw
		hp2 = 0.78 * (hp2 + hp1 - prev2)
		prev2 = hp1
		var env := exp(-sec * (3.8 / dur_sec)) * minf(1.0, float(k) / 6.0)
		var s := hp2 * env
		var sl := s * gl
		var s_r := s * gr
		out_l[idx] += sl
		out_r[idx] += s_r
		rev_l[idx] += sl * 0.14
		rev_r[idx] += s_r * 0.14
		idx += 1
		if idx >= n:
			idx = 0


func _mix_add_rim(out_l: PackedFloat32Array, out_r: PackedFloat32Array, dly_l: PackedFloat32Array, dly_r: PackedFloat32Array, rev_l: PackedFloat32Array, rev_r: PackedFloat32Array, n: int, start_idx: int, amp: float, pan: float, sr: int, rng: RandomNumberGenerator) -> void:
	var len_s := int(0.045 * float(sr))
	var inv_sr := 1.0 / float(sr)
	var angle := (clampf(pan, -1.0, 1.0) + 1.0) * (PI * 0.25)
	var gl := cos(angle) * amp
	var gr := sin(angle) * amp
	var n_lp := 0.0
	var n_hp := 0.0
	var prev_n := 0.0
	var ph := 0.0
	var idx := start_idx
	for k in len_s:
		var sec := float(k) * inv_sr
		var raw := rng.randf_range(-1.0, 1.0)
		n_lp += 0.55 * (raw - n_lp)
		n_hp = 0.72 * (n_hp + n_lp - prev_n)
		prev_n = n_lp
		ph += TAU * 940.0 * inv_sr
		var click := n_hp * exp(-sec * 240.0) * 0.65
		var wood := (sin(ph) * 0.72 + sin(ph * 1.92) * 0.28) * exp(-sec * 115.0) * 0.55
		var s := (click + wood) * minf(1.0, float(k) / 4.0)
		var sl := s * gl
		var s_r := s * gr
		out_l[idx] += sl
		out_r[idx] += s_r
		dly_l[idx] += sl * 0.28
		dly_r[idx] += s_r * 0.28
		rev_l[idx] += sl * 0.24
		rev_r[idx] += s_r * 0.24
		idx += 1
		if idx >= n:
			idx = 0


func _mix_apply_pingpong_delay(out_l: PackedFloat32Array, out_r: PackedFloat32Array, in_l: PackedFloat32Array, in_r: PackedFloat32Array, n: int, dlen: int, feedback: float, wet_gain: float) -> void:
	# Seamless circular stereo ping-pong delay with warm analog LP damping in feedback
	var buf_l := PackedFloat32Array()
	var buf_r := PackedFloat32Array()
	buf_l.resize(dlen)
	buf_r.resize(dlen)
	var lp_l := 0.0
	var lp_r := 0.0
	var alpha := 0.52
	var ptr := 0

	# Pre-warm delay memory using the final 1.5 bars so sample 0 wraps seamlessly
	var prewarm := mini(dlen * 5, n)
	for i in range(n - prewarm, n):
		var dl := buf_l[ptr]
		var dr := buf_r[ptr]
		lp_l += alpha * (dl - lp_l)
		lp_r += alpha * (dr - lp_r)
		buf_l[ptr] = in_l[i] + lp_r * feedback
		buf_r[ptr] = in_r[i] + lp_l * feedback
		ptr += 1
		if ptr >= dlen:
			ptr = 0

	for i in n:
		var dl := buf_l[ptr]
		var dr := buf_r[ptr]
		lp_l += alpha * (dl - lp_l)
		lp_r += alpha * (dr - lp_r)
		buf_l[ptr] = in_l[i] + lp_r * feedback
		buf_r[ptr] = in_r[i] + lp_l * feedback
		out_l[i] += lp_l * wet_gain
		out_r[i] += lp_r * wet_gain
		ptr += 1
		if ptr >= dlen:
			ptr = 0


func _mix_apply_stereo_reverb(out_l: PackedFloat32Array, out_r: PackedFloat32Array, in_l: PackedFloat32Array, in_r: PackedFloat32Array, n: int, wet_gain: float) -> void:
	# Seamless circular stereo Schroeder reverb: 3 prime-length damped combs + 1 allpass per channel
	var l1_len := 557; var l2_len := 673; var l3_len := 809; var la_len := 197
	var r1_len := 571; var r2_len := 691; var r3_len := 827; var ra_len := 211

	var cl1 := PackedFloat32Array(); cl1.resize(l1_len)
	var cl2 := PackedFloat32Array(); cl2.resize(l2_len)
	var cl3 := PackedFloat32Array(); cl3.resize(l3_len)
	var al := PackedFloat32Array();  al.resize(la_len)

	var cr1 := PackedFloat32Array(); cr1.resize(r1_len)
	var cr2 := PackedFloat32Array(); cr2.resize(r2_len)
	var cr3 := PackedFloat32Array(); cr3.resize(r3_len)
	var ar := PackedFloat32Array();  ar.resize(ra_len)

	var pl1 := 0; var pl2 := 0; var pl3 := 0; var pla := 0
	var pr1 := 0; var pr2 := 0; var pr3 := 0; var pra := 0
	var fl1 := 0.0; var fl2 := 0.0; var fl3 := 0.0
	var fr1 := 0.0; var fr2 := 0.0; var fr3 := 0.0
	var fb := 0.78
	var damp := 0.36
	var inv_damp := 1.0 - damp
	var ap_g := 0.50

	# Pre-warm reverb tail over the last 1.6s so loop seam is 100% continuous
	var prewarm := mini(25600, n)
	for i in range(n - prewarm, n):
		var xl := in_l[i]
		var xr := in_r[i]

		var yl1 := cl1[pl1]; fl1 = yl1 * inv_damp + fl1 * damp; cl1[pl1] = xl + fl1 * fb
		var yl2 := cl2[pl2]; fl2 = yl2 * inv_damp + fl2 * damp; cl2[pl2] = xl + fl2 * fb
		var yl3 := cl3[pl3]; fl3 = yl3 * inv_damp + fl3 * damp; cl3[pl3] = xl + fl3 * fb
		var sl := (yl1 + yl2 + yl3) * 0.3333
		var ap_bl := al[pla]
		al[pla] = sl + ap_bl * ap_g

		var yr1 := cr1[pr1]; fr1 = yr1 * inv_damp + fr1 * damp; cr1[pr1] = xr + fr1 * fb
		var yr2 := cr2[pr2]; fr2 = yr2 * inv_damp + fr2 * damp; cr2[pr2] = xr + fr2 * fb
		var yr3 := cr3[pr3]; fr3 = yr3 * inv_damp + fr3 * damp; cr3[pr3] = xr + fr3 * fb
		var sr_v := (yr1 + yr2 + yr3) * 0.3333
		var ap_br := ar[pra]
		ar[pra] = sr_v + ap_br * ap_g

		pl1 += 1; if pl1 >= l1_len: pl1 = 0
		pl2 += 1; if pl2 >= l2_len: pl2 = 0
		pl3 += 1; if pl3 >= l3_len: pl3 = 0
		pla += 1; if pla >= la_len: pla = 0
		pr1 += 1; if pr1 >= r1_len: pr1 = 0
		pr2 += 1; if pr2 >= r2_len: pr2 = 0
		pr3 += 1; if pr3 >= r3_len: pr3 = 0
		pra += 1; if pra >= ra_len: pra = 0

	for i in n:
		var xl := in_l[i]
		var xr := in_r[i]

		var yl1 := cl1[pl1]; fl1 = yl1 * inv_damp + fl1 * damp; cl1[pl1] = xl + fl1 * fb
		var yl2 := cl2[pl2]; fl2 = yl2 * inv_damp + fl2 * damp; cl2[pl2] = xl + fl2 * fb
		var yl3 := cl3[pl3]; fl3 = yl3 * inv_damp + fl3 * damp; cl3[pl3] = xl + fl3 * fb
		var sl := (yl1 + yl2 + yl3) * 0.3333
		var ap_bl := al[pla]
		var wet_l := ap_bl - sl * ap_g
		al[pla] = sl + ap_bl * ap_g

		var yr1 := cr1[pr1]; fr1 = yr1 * inv_damp + fr1 * damp; cr1[pr1] = xr + fr1 * fb
		var yr2 := cr2[pr2]; fr2 = yr2 * inv_damp + fr2 * damp; cr2[pr2] = xr + fr2 * fb
		var yr3 := cr3[pr3]; fr3 = yr3 * inv_damp + fr3 * damp; cr3[pr3] = xr + fr3 * fb
		var sr_v := (yr1 + yr2 + yr3) * 0.3333
		var ap_br := ar[pra]
		var wet_r := ap_br - sr_v * ap_g
		ar[pra] = sr_v + ap_br * ap_g

		out_l[i] += wet_l * wet_gain
		out_r[i] += wet_r * wet_gain

		pl1 += 1; if pl1 >= l1_len: pl1 = 0
		pl2 += 1; if pl2 >= l2_len: pl2 = 0
		pl3 += 1; if pl3 >= l3_len: pl3 = 0
		pla += 1; if pla >= la_len: pla = 0
		pr1 += 1; if pr1 >= r1_len: pr1 = 0
		pr2 += 1; if pr2 >= r2_len: pr2 = 0
		pr3 += 1; if pr3 >= r3_len: pr3 = 0
		pra += 1; if pra >= ra_len: pra = 0


func _mix_master_stereo(buf_l: PackedFloat32Array, buf_r: PackedFloat32Array, n: int, sr: int, target_peak: float) -> AudioStreamWAV:
	# Master Bus: pre-warmed DC-blocker HPF -> warm tanh saturation -> peak normalize -> stereo PCM16
	var r := 0.996
	var prev_xl := 0.0; var prev_yl := 0.0
	var prev_xr := 0.0; var prev_yr := 0.0
	var prewarm := mini(1024, n)
	for i in range(n - prewarm, n):
		var xl := buf_l[i]
		var yl := xl - prev_xl + r * prev_yl
		prev_xl = xl; prev_yl = yl
		var xr := buf_r[i]
		var yr := xr - prev_xr + r * prev_yr
		prev_xr = xr; prev_yr = yr

	var peak := 0.0001
	for i in n:
		var xl := buf_l[i]
		var yl := xl - prev_xl + r * prev_yl
		prev_xl = xl; prev_yl = yl
		var sl := tanh(yl * 1.18)
		buf_l[i] = sl

		var xr := buf_r[i]
		var yr := xr - prev_xr + r * prev_yr
		prev_xr = xr; prev_yr = yr
		var sr_v := tanh(yr * 1.18)
		buf_r[i] = sr_v

		var a_l := absf(sl)
		var a_r := absf(sr_v)
		if a_l > peak:
			peak = a_l
		if a_r > peak:
			peak = a_r

	var norm := target_peak / peak
	var pcm := PackedByteArray()
	pcm.resize(n * 4)
	for i in n:
		var il := clampi(int(buf_l[i] * norm * 32767.0), -32768, 32767)
		var ir := clampi(int(buf_r[i] * norm * 32767.0), -32768, 32767)
		var j := i * 4
		pcm[j] = il & 0xFF
		pcm[j + 1] = (il >> 8) & 0xFF
		pcm[j + 2] = ir & 0xFF
		pcm[j + 3] = (ir >> 8) & 0xFF
	return _make_wav(pcm, true, sr, true)


# ==============================================================================
# TACTILE PHYSICAL SFX SYNTHESIZERS (11 CLIPS)
# ==============================================================================

func _synth_rotate() -> AudioStreamWAV:
	# Precision optical mount mechanical detent click: crisp pawl transient + metallic ping + body thump
	var dur := 0.058
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 104729
	var sr := float(SAMPLE_RATE)
	var p_body := 0.0
	var p_ping := 0.0
	var n_lp := 0.0
	var n_hp := 0.0
	var prev_n := 0.0
	for i in n:
		var t := float(i) / float(n)
		var sec := float(i) / sr
		var raw := rng.randf_range(-1.0, 1.0)
		n_lp += 0.55 * (raw - n_lp)
		n_hp = 0.72 * (n_hp + n_lp - prev_n)
		prev_n = n_lp
		var snap_env := exp(-sec * 360.0) * minf(1.0, float(i) / 6.0)

		var f_ping := lerpf(1540.0, 690.0, t)
		p_ping += TAU * f_ping / sr
		var ping_env := pow(1.0 - t, 3.6) * minf(1.0, float(i) / 10.0)
		var ping := (sin(p_ping) * 0.68 + sin(p_ping * 2.35) * 0.32) * ping_env

		var f_body := lerpf(240.0, 105.0, t)
		p_body += TAU * f_body / sr
		var body := sin(p_body) * exp(-sec * 75.0) * 0.42

		fbuf[i] = (n_hp * snap_env * 0.65 + ping * 0.52 + body * 0.45) * 0.70
	return _float_to_pcm16(fbuf)


func _synth_switch() -> AudioStreamWAV:
	# Tactile laboratory relay toggle: crisp contact snap followed 14ms later by clean latched dual-tone
	var dur := 0.088
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 209311
	var sr := float(SAMPLE_RATE)
	var p1 := 0.0
	var p2 := 0.0
	var n_lp := 0.0
	var prev_n := 0.0
	var n_hp := 0.0
	for i in n:
		var sec := float(i) / sr
		var raw := rng.randf_range(-1.0, 1.0)
		n_lp += 0.62 * (raw - n_lp)
		n_hp = 0.75 * (n_hp + n_lp - prev_n)
		prev_n = n_lp
		var click_env := exp(-sec * 420.0) * minf(1.0, float(i) / 5.0)
		var v := n_hp * click_env * 0.52 + sin(TAU * 2350.0 * sec) * exp(-sec * 260.0) * 0.22

		var local := sec - 0.014
		if local >= 0.0:
			var lt := clampf(local / (dur - 0.014), 0.0, 1.0)
			var env := pow(1.0 - lt, 2.5) * minf(1.0, local / 0.004)
			p1 += TAU * 880.0 / sr
			p2 += TAU * 1760.0 / sr
			v += (sin(p1) * (0.72 - 0.35 * lt) + sin(p2) * (0.28 + 0.35 * lt) + sin(p2 * 1.5) * 0.12 * (1.0 - lt)) * env * 0.58
		fbuf[i] = v * 0.78
	return _float_to_pcm16(fbuf)


func _synth_faraday() -> AudioStreamWAV:
	# Warm electromagnetic coil activation: resonant low hum swell + harmonic saturation + high field shimmer
	var dur := 0.24
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 314159
	var sr := float(SAMPLE_RATE)
	var p_coil := 0.0
	var p_shimmer := 0.0
	var air_lp := 0.0
	for i in n:
		var t := float(i) / float(n)
		var env := sin(t * PI) * pow(1.0 - t * 0.38, 1.15)
		var f_coil := lerpf(118.0, 236.0, pow(t, 0.85))
		p_coil += TAU * f_coil / sr
		var coil := sin(p_coil) * 0.56 + sin(p_coil * 2.0) * 0.28 + sin(p_coil * 3.0) * 0.16
		var f_shim := lerpf(708.0, 1062.0, t)
		p_shimmer += TAU * f_shim / sr
		var shimmer := sin(p_shimmer) * 0.16 * sin(t * PI)
		air_lp += 0.18 * (rng.randf_range(-1.0, 1.0) - air_lp)
		fbuf[i] = (coil * 0.74 + shimmer + air_lp * 0.15) * env * 0.74
	return _float_to_pcm16(fbuf)


func _synth_pickup() -> AudioStreamWAV:
	# Lifting an optical prism housing: soft grip brush + upward resonant lift + delicate glass ping
	var dur := 0.105
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 419283
	var sr := float(SAMPLE_RATE)
	var p_body := 0.0
	var p_glass := 0.0
	var n_lp := 0.0
	for i in n:
		var t := float(i) / float(n)
		var sec := float(i) / sr
		n_lp += 0.26 * (rng.randf_range(-1.0, 1.0) - n_lp)
		var brush := n_lp * exp(-sec * 95.0) * minf(1.0, float(i) / 14.0) * 0.36

		var f_body := lerpf(185.0, 365.0, pow(t, 0.75))
		p_body += TAU * f_body / sr
		var body_env := sin(t * PI) * pow(1.0 - t * 0.45, 1.2)
		var body := (sin(p_body) * 0.78 + sin(p_body * 2.0) * 0.22) * body_env * 0.62

		p_glass += TAU * 1240.0 / sr
		var glass := sin(p_glass) * exp(-sec * 42.0) * minf(1.0, float(i) / 20.0) * 0.18

		fbuf[i] = (brush + body + glass) * 0.76
	return _float_to_pcm16(fbuf)


func _synth_drop() -> AudioStreamWAV:
	# Setting optical mount onto plinth: weighted surface thud + micro-settle tick + faint glass chassis ring
	var dur := 0.12
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 528491
	var sr := float(SAMPLE_RATE)
	var p_thud := 0.0
	var p_ring := 0.0
	var n_lp := 0.0
	for i in n:
		var t := float(i) / float(n)
		var sec := float(i) / sr
		n_lp += 0.22 * (rng.randf_range(-1.0, 1.0) - n_lp)
		var impact := n_lp * exp(-sec * 120.0) * minf(1.0, float(i) / 8.0) * 0.55

		var f_thud := lerpf(210.0, 72.0, pow(t, 0.55))
		p_thud += TAU * f_thud / sr
		var thud := sin(p_thud) * exp(-sec * 36.0) * minf(1.0, float(i) / 10.0) * 0.64

		p_ring += TAU * 760.0 / sr
		var ring := sin(p_ring) * exp(-sec * 52.0) * 0.14

		var settle := 0.0
		var s_loc := sec - 0.024
		if s_loc >= 0.0:
			settle = sin(TAU * 420.0 * s_loc) * exp(-s_loc * 180.0) * 0.18

		fbuf[i] = (impact + thud + ring + settle) * 0.68
	return _float_to_pcm16(fbuf)


func _synth_stow() -> AudioStreamWAV:
	# Magnetic holster stow: smooth downward zip + air whoosh + soft magnetic latch tick
	var dur := 0.115
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 617283
	var sr := float(SAMPLE_RATE)
	var phase := 0.0
	var n_lp := 0.0
	for i in n:
		var t := float(i) / float(n)
		var sec := float(i) / sr
		var f := lerpf(720.0, 265.0, pow(t, 0.8))
		phase += TAU * f / sr
		var env := sin(t * PI) * pow(1.0 - t * 0.4, 1.1)
		var tone := (sin(phase) * 0.72 + sin(phase * 1.5) * 0.28) * env * 0.52

		n_lp += 0.30 * (rng.randf_range(-1.0, 1.0) - n_lp)
		var whoosh := n_lp * sin(t * PI) * 0.22

		var latch := 0.0
		var l_loc := sec - 0.078
		if l_loc >= 0.0:
			latch = sin(TAU * 1320.0 * l_loc) * exp(-l_loc * 140.0) * 0.24

		fbuf[i] = (tone + whoosh + latch) * 0.72
	return _float_to_pcm16(fbuf)


func _synth_lock() -> AudioStreamWAV:
	# Optical receiver lock-on: crystalline harmonic shimmer chord (A5 + E6 + A6 + E7) with detuned bloom
	var dur := 0.44
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var sr := float(SAMPLE_RATE)
	var partials: Array = [
		[880.0, 1.8, 0.38, 6.2, 0.0],
		[1318.5, -2.2, 0.30, 6.8, 0.012],
		[1760.0, 2.6, 0.20, 8.2, 0.024],
		[2637.0, -3.1, 0.12, 11.5, 0.036],
	]
	for p in partials:
		var freq: float = p[0]
		var det: float = p[1]
		var wgt: float = p[2]
		var dec: float = p[3]
		var d_idx := int(float(p[4]) * sr)
		var w1 := TAU * freq / sr
		var c1 := 2.0 * cos(w1)
		var s1_0 := 0.0
		var s1_1 := sin(w1)
		var w2 := TAU * (freq + det) / sr
		var c2 := 2.0 * cos(w2)
		var s2_0 := 0.0
		var s2_1 := sin(w2)
		var step_dec := exp(-dec / sr)
		var e := 1.0
		for i in range(d_idx, n):
			var v1 := c1 * s1_1 - s1_0; s1_0 = s1_1; s1_1 = v1
			var v2 := c2 * s2_1 - s2_0; s2_0 = s2_1; s2_1 = v2
			var atk := minf(1.0, float(i - d_idx) / 36.0)
			fbuf[i] += (v1 * 0.58 + v2 * 0.42) * e * atk * wgt
			e *= step_dec
	return _float_to_pcm16(fbuf, 0.64)


func _synth_solved() -> AudioStreamWAV:
	# Chamber solved fanfare: shimmering crystalline Cmaj9 celesta arpeggio
	var dur := 1.18
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var sr := float(SAMPLE_RATE)

	var arp_freqs: Array[float] = [523.25, 659.25, 783.99, 987.77, 1046.50, 1318.51]
	var step_sec := 0.088
	for k in arp_freqs.size():
		var start_idx := int(float(k) * step_sec * sr)
		var rem_dur := maxf(0.28, dur - float(k) * step_sec)
		var amp := 0.28 if k == arp_freqs.size() - 1 else 0.22
		_add_plucked_note(fbuf, n, start_idx, rem_dur, arp_freqs[k], amp, SAMPLE_RATE, 0.008, 2.0, 3.005, 0.95)

	return _float_to_pcm16(fbuf, 0.85)


func _synth_ui() -> AudioStreamWAV:
	# Refined glass/ceramic interface tap: crisp 3ms transient + pure harmonic ping
	var dur := 0.036
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 739104
	var sr := float(SAMPLE_RATE)
	var phase := 0.0
	var n_lp := 0.0
	for i in n:
		var t := float(i) / float(n)
		var sec := float(i) / sr
		n_lp += 0.55 * (rng.randf_range(-1.0, 1.0) - n_lp)
		var tick := n_lp * exp(-sec * 520.0) * 0.26
		var freq := lerpf(1240.0, 1020.0, t)
		phase += TAU * freq / sr
		var env := pow(1.0 - t, 3.4) * minf(1.0, float(i) / 10.0)
		var tone := (sin(phase) * 0.78 + sin(phase * 2.0) * 0.22) * env * 0.48
		fbuf[i] = (tick + tone) * 0.72
	return _float_to_pcm16(fbuf)


func _synth_step() -> AudioStreamWAV:
	# Subtle cleanroom soft-sole footstep: faint muffled brush + gentle damped cushion (unobtrusive)
	var dur := 0.058
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 847291
	var sr := float(SAMPLE_RATE)
	var p_thump := 0.0
	var n_lp := 0.0
	var n_lp2 := 0.0
	var atk_s := 180.0 # ~8ms soft cosine rise — zero ear-grabbing click
	for i in n:
		var t := float(i) / float(n)
		var sec := float(i) / sr
		var atk := 1.0 if float(i) >= atk_s else (0.5 - 0.5 * cos((float(i) / atk_s) * PI))
		var tail := 1.0 - t * t

		n_lp += 0.14 * (rng.randf_range(-1.0, 1.0) - n_lp)
		n_lp2 += 0.18 * (n_lp - n_lp2)
		var scuff := n_lp2 * exp(-sec * 72.0) * 0.58

		var f_thump := lerpf(92.0, 48.0, pow(t, 0.6))
		p_thump += TAU * f_thump / sr
		var thump := sin(p_thump) * exp(-sec * 62.0) * 0.34
		fbuf[i] = (scuff + thump) * atk * tail * 0.18
	return _float_to_pcm16(fbuf)


func _synth_door() -> AudioStreamWAV:
	# Heavy pressurized lab sliding door: pneumatic hiss + servo rail rumble + soft end latch
	var dur := 0.85
	var n := int(dur * SAMPLE_RATE)
	var fbuf := PackedFloat32Array()
	fbuf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 958312
	var sr := float(SAMPLE_RATE)
	var p_servo := 0.0
	var n_lp := 0.0
	var n_hp := 0.0
	var prev_n := 0.0
	for i in n:
		var t := float(i) / float(n)
		var sec := float(i) / sr

		var raw := rng.randf_range(-1.0, 1.0)
		n_lp += 0.34 * (raw - n_lp)
		n_hp = 0.80 * (n_hp + n_lp - prev_n)
		prev_n = n_lp
		var hiss_env := exp(-sec * 6.5) * minf(1.0, sec / 0.025)
		var slide_env := sin(t * PI) * 0.45
		var noise := n_hp * (hiss_env * 0.34 + slide_env * 0.18) + n_lp * slide_env * 0.14

		var f_servo := lerpf(76.0, 134.0, sin(t * PI * 0.85))
		p_servo += TAU * f_servo / sr
		var servo_env := sin(t * PI) * pow(1.0 - t * 0.35, 1.1)
		var servo := (sin(p_servo) * 0.58 + sin(p_servo * 2.0) * 0.27 + sin(p_servo * 3.0) * 0.15) * servo_env * 0.52

		var latch := 0.0
		var l_loc := sec - 0.71
		if l_loc >= 0.0:
			var f_l := lerpf(155.0, 62.0, minf(1.0, l_loc / 0.08))
			latch = sin(TAU * f_l * l_loc) * exp(-l_loc * 34.0) * 0.40

		fbuf[i] = (noise + servo + latch) * 0.78
	return _float_to_pcm16(fbuf)
