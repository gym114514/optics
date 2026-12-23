class_name DlcOpticsCoop
extends Node
## 2-Player LAN / Localhost Co-op Manager using Godot 4 ENetMultiplayerPeer.
## Syncs partner 3D avatar (20Hz), room/chamber transitions, optical control edits, and ping beacons.

signal status_changed(is_active: bool, is_host: bool, status_text: String)

const DEFAULT_PORT := 24567
const SYNC_INTERVAL := 0.05 # 20 Hz avatar transform updates
const SKIN_CATALOG: Array[Dictionary] = [
	{"id": "amber", "label": "琥珀首席 (暖金)"},
	{"id": "cyan", "label": "青光观测员 (激光青)"},
	{"id": "crimson", "label": "红宝石相干者 (绯红)"},
	{"id": "emerald", "label": "翡翠偏振师 (翠绿)"},
	{"id": "prism", "label": "棱镜虹光 (动态七彩)"},
	{"id": "puppy", "label": "🐶 小狗研究员 (摇尾护目镜)"},
	{"id": "kitty", "label": "🐱 猫猫研究员 (猫耳眼镜)"},
]

var chamber: Node3D = null
var peer: ENetMultiplayerPeer = null
var is_coop_active := false
var is_host := false
var remote_peer_id := 0
var _sync_timer := 0.0
var _suppress_sync := false

var local_skin := "amber"
var remote_skin := "cyan"
var _prism_hue := 0.0

var remote_avatar: Node3D = null
var remote_room_key := ""
var remote_held_id := ""
var _remote_held_target_pos := Vector3.ZERO
var _remote_held_target_rot := 0.0
var _remote_held_has_pose := false
var _remote_visual_root: Node3D = null
var _remote_body_mesh: MeshInstance3D = null
var _remote_shoulder_mesh: MeshInstance3D = null
var _remote_visor_mesh: MeshInstance3D = null
var _remote_puppy_rig: Dictionary = {}
var _remote_puppy_anim: Dictionary = {}
var _remote_kitty_rig: Dictionary = {}
var _remote_kitty_anim: Dictionary = {}
var _tail_phase := 0.0
var _remote_ring_mesh: MeshInstance3D = null
var _remote_tag_lbl: Label3D = null
var _remote_emote_lbl: Label3D = null
var _remote_body_mat: StandardMaterial3D = null
var _remote_visor_mat: StandardMaterial3D = null
var _remote_target_pos := Vector3.ZERO
var _remote_target_yaw := 0.0
var _remote_crouched := false
var _remote_crouch_blend := 0.0
var _remote_carry_mesh: MeshInstance3D = null
var _remote_emote_kind := ""
var _remote_emote_timer := 0.0
var _remote_emote_bubble_timer := 0.0
var _local_highfive_ms := -10000
var _remote_highfive_ms := -10000
var _ping_node: Node3D = null
var _ping_timer := 0.0


func setup(parent_chamber: Node3D) -> void:
	chamber = parent_chamber
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func get_local_lan_ip() -> String:
	for addr in IP.get_local_addresses():
		if addr.begins_with("192.168.") or addr.begins_with("10.") or addr.begins_with("172."):
			return addr
	return "127.0.0.1"


func host_game(port: int = DEFAULT_PORT) -> String:
	if OS.has_feature("web"):
		return "Web 试玩版暂不支持局域网 UDP 联机（浏览器限制），可直接单人体验下方 17 间 SECTOR Ω 关卡，或下载桌面版联机！"
	disconnect_coop()
	peer = ENetMultiplayerPeer.new()
	# Explicit IPv4 wildcard bind avoids Windows IPv6 dual-stack ERR_CANT_CREATE (code 20)!
	peer.set_bind_ip("0.0.0.0")
	var err := peer.create_server(port, 2)
	var bind_note := ""
	if err != OK:
		peer = ENetMultiplayerPeer.new()
		peer.set_bind_ip("127.0.0.1")
		err = peer.create_server(port, 2)
		bind_note = "（仅本机回环模式）"
	if err != OK:
		peer = null
		status_changed.emit(false, false, "创建房间失败（错误码 %d，端口 %d 可能被占用）" % [err, port])
		return "创建房间失败（错误码 %d）" % err
	multiplayer.multiplayer_peer = peer
	is_coop_active = true
	is_host = true
	var ip_str := get_local_lan_ip()
	var msg := "已创建双人房间%s！局域网 IP：%s:%d（同机双开填 127.0.0.1）" % [bind_note, ip_str, port]
	status_changed.emit(true, true, msg)
	return msg


func join_game(ip: String = "127.0.0.1", port: int = DEFAULT_PORT) -> String:
	if OS.has_feature("web"):
		return "Web 试玩版暂不支持局域网 UDP 联机（浏览器限制），可直接单人体验下方 17 间 SECTOR Ω 关卡，或下载桌面版联机！"
	disconnect_coop()
	var clean_ip := ip.strip_edges()
	var target_port := port
	if clean_ip.contains(":"):
		var sp := clean_ip.rsplit(":", false, 1)
		if sp.size() == 2 and sp[1].is_valid_int():
			clean_ip = sp[0].strip_edges()
			target_port = int(sp[1])
	if clean_ip.is_empty() or clean_ip.to_lower() == "localhost":
		clean_ip = "127.0.0.1"
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(clean_ip, target_port)
	if err != OK:
		peer = null
		status_changed.emit(false, false, "连接 %s:%d 失败（错误码 %d）" % [clean_ip, target_port, err])
		return "连接失败（错误码 %d）" % err
	multiplayer.multiplayer_peer = peer
	is_coop_active = true
	is_host = false
	var msg := "正在连接搭档房间 %s:%d ..." % [clean_ip, target_port]
	status_changed.emit(true, false, msg)
	return msg


func disconnect_coop() -> void:
	if peer != null:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = null
	is_coop_active = false
	is_host = false
	remote_peer_id = 0
	remote_room_key = ""
	remote_held_id = ""
	_remote_held_has_pose = false
	if chamber != null and chamber.get("coop_hub_records") != null:
		(chamber.coop_hub_records as Dictionary).clear()
	_despawn_remote_avatar()
	status_changed.emit(false, false, "单人模式（未联机）")


func _process(delta: float) -> void:
	if _ping_timer > 0.0 and is_instance_valid(_ping_node):
		_ping_timer -= delta
		_ping_node.rotation.y += delta * 2.4
		if _ping_timer <= 0.0:
			_ping_node.hide()

	if not is_coop_active or remote_peer_id == 0 or chamber == null:
		return

	var local_rk: String = chamber.get_current_room_key() if chamber.has_method("get_current_room_key") else ""
	var same_room: bool = (remote_room_key.is_empty() or remote_room_key == local_rk)

	if is_instance_valid(remote_avatar):
		remote_avatar.visible = same_room
		if same_room:
			var prev_rpos := remote_avatar.global_position
			remote_avatar.global_position = remote_avatar.global_position.lerp(_remote_target_pos, clampf(delta * 14.0, 0.0, 1.0))
			var remote_spd := Vector2(remote_avatar.global_position.x - prev_rpos.x, remote_avatar.global_position.z - prev_rpos.z).length() / maxf(delta, 0.001)
			remote_avatar.rotation.y = lerp_angle(remote_avatar.rotation.y, _remote_target_yaw, clampf(delta * 14.0, 0.0, 1.0))
			_remote_crouch_blend = lerpf(_remote_crouch_blend, 1.0 if _remote_crouched else 0.0, clampf(delta * 13.0, 0.0, 1.0))
			if remote_skin == "prism" and _remote_visor_mat != null:
				_prism_hue = fposmod(_prism_hue + delta * 0.28, 1.0)
				var rc := Color.from_hsv(_prism_hue, 0.72, 1.0)
				_remote_visor_mat.albedo_color = rc
				_remote_visor_mat.emission = rc
			if is_instance_valid(_remote_body_mesh):
				_remote_body_mesh.scale.y = lerpf(1.0, 0.66, _remote_crouch_blend)
				_remote_body_mesh.position.y = lerpf(0.88, 0.57, _remote_crouch_blend)
			if is_instance_valid(_remote_shoulder_mesh):
				_remote_shoulder_mesh.position.y = lerpf(1.18, 0.78, _remote_crouch_blend)
				_remote_shoulder_mesh.rotation.x = lerpf(0.0, -0.18, _remote_crouch_blend)
			if is_instance_valid(_remote_visor_mesh):
				_remote_visor_mesh.position.y = lerpf(1.44, 0.98, _remote_crouch_blend)
				_remote_visor_mesh.position.z = lerpf(-0.22, -0.27, _remote_crouch_blend)
			if is_instance_valid(_remote_ring_mesh):
				var rs := lerpf(1.0, 1.18, _remote_crouch_blend)
				_remote_ring_mesh.scale = Vector3(rs, 1.0, rs)
			if not _remote_puppy_rig.is_empty():
				animate_puppy_rig(_remote_puppy_rig, _remote_puppy_anim, delta, _remote_crouch_blend, remote_spd, _remote_emote_kind, _remote_emote_timer, 0.0)
			if not _remote_kitty_rig.is_empty():
				animate_puppy_rig(_remote_kitty_rig, _remote_kitty_anim, delta, _remote_crouch_blend, remote_spd, _remote_emote_kind, _remote_emote_timer, 0.0)
			if is_instance_valid(_remote_tag_lbl):
				_remote_tag_lbl.position.y = lerpf(1.98, 1.54, _remote_crouch_blend)
			if is_instance_valid(_remote_visual_root):
				if _remote_emote_timer > 0.0:
					_remote_emote_timer = maxf(0.0, _remote_emote_timer - delta)
					var t := 1.35 - _remote_emote_timer
					if _remote_emote_kind == "wave":
						_remote_visual_root.rotation.z = sin(t * 14.0) * 0.22
						_remote_visual_root.position.y = 0.0
						_remote_visual_root.rotation.y = 0.0
					elif _remote_emote_kind == "celebrate":
						_remote_visual_root.position.y = absf(sin(t * 7.5)) * 0.38
						_remote_visual_root.rotation.y = t * TAU * 1.4
						_remote_visual_root.rotation.z = 0.0
					elif _remote_emote_kind == "think":
						_remote_visual_root.rotation.z = 0.24 * sin(minf(t * 4.0, PI * 0.5))
						_remote_visual_root.position.y = 0.0
						_remote_visual_root.rotation.y = 0.0
					else:
						_remote_visual_root.position.y = absf(sin(t * 9.0)) * 0.20
						_remote_visual_root.rotation.z = 0.0
						_remote_visual_root.rotation.y = 0.0
				else:
					_remote_visual_root.position.y = lerpf(_remote_visual_root.position.y, 0.0, clampf(delta * 14.0, 0.0, 1.0))
					_remote_visual_root.rotation.z = lerpf(_remote_visual_root.rotation.z, 0.0, clampf(delta * 14.0, 0.0, 1.0))
					_remote_visual_root.rotation.y = lerpf(_remote_visual_root.rotation.y, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			if _remote_emote_bubble_timer > 0.0 and is_instance_valid(_remote_emote_lbl):
				_remote_emote_bubble_timer -= delta
				_remote_emote_lbl.position.y = lerpf(2.35, 1.92, _remote_crouch_blend) + (2.6 - _remote_emote_bubble_timer) * 0.06
				if _remote_emote_bubble_timer <= 0.0:
					_remote_emote_lbl.hide()

	# Smoothly glide the optic currently carried/dragged by our remote partner in real time!
	if same_room and _remote_held_has_pose and not remote_held_id.is_empty() and chamber.controls.has(remote_held_id):
		var hctrl: Dictionary = chamber.controls[remote_held_id]
		var hnode: Node3D = hctrl.get("node")
		if is_instance_valid(hnode):
			var next_p := hnode.position.lerp(_remote_held_target_pos, clampf(delta * 18.0, 0.0, 1.0))
			var next_ry := rad_to_deg(lerp_angle(deg_to_rad(hnode.rotation_degrees.y), deg_to_rad(_remote_held_target_rot), clampf(delta * 18.0, 0.0, 1.0)))
			if hnode.position.distance_squared_to(next_p) > 0.000001 or absf(hnode.rotation_degrees.y - next_ry) > 0.01:
				hnode.position = next_p
				hnode.rotation_degrees.y = next_ry
				if hctrl.has("angle"):
					hctrl["angle"] = fposmod(next_ry, 360.0)
				chamber.trace_dirty = true

	_sync_timer += delta
	if _sync_timer >= SYNC_INTERVAL:
		_sync_timer = 0.0
		var p: Node3D = chamber.player
		if is_instance_valid(p):
			var held_cid := String(chamber.carried_id)
			if held_cid.is_empty():
				held_cid = String(chamber.top_drag_id)
			var carrying := not held_cid.is_empty()
			var is_cr := bool(p.get("crouched"))
			rpc_update_avatar.rpc_id(remote_peer_id, p.global_position, p.rotation.y, carrying, is_cr, local_rk)
			if carrying and chamber.controls.has(held_cid):
				var hn: Node3D = chamber.controls[held_cid].get("node")
				if is_instance_valid(hn):
					rpc_update_carried.rpc_id(remote_peer_id, held_cid, hn.position, hn.rotation_degrees.y, local_rk)


func broadcast_room(mode: String, idx: int, extra_code := "") -> void:
	if not is_coop_active or remote_peer_id == 0 or _suppress_sync:
		return
	rpc_load_room.rpc_id(remote_peer_id, mode, idx, extra_code)


func broadcast_control(cid: String, ctrl_snap: Dictionary) -> void:
	if not is_coop_active or remote_peer_id == 0 or _suppress_sync:
		return
	rpc_sync_control.rpc_id(remote_peer_id, cid, ctrl_snap)


func broadcast_full_state(snap: Dictionary) -> void:
	if not is_coop_active or remote_peer_id == 0 or _suppress_sync:
		return
	rpc_sync_full_state.rpc_id(remote_peer_id, snap)


func broadcast_held(cid: String) -> void:
	if not is_coop_active or remote_peer_id == 0 or _suppress_sync:
		return
	rpc_set_held.rpc_id(remote_peer_id, cid)


func broadcast_hub_toy(station_id: String) -> void:
	if not is_coop_active or remote_peer_id == 0 or _suppress_sync:
		return
	rpc_hub_toy.rpc_id(remote_peer_id, station_id)


func send_ping(world_pos: Vector3) -> void:
	_show_ping_at(world_pos)
	if is_coop_active and remote_peer_id != 0:
		rpc_show_ping.rpc_id(remote_peer_id, world_pos)


func set_local_skin(skin_id: String) -> void:
	local_skin = skin_id
	if chamber != null and is_instance_valid(chamber.player) and chamber.player.has_method("apply_skin"):
		chamber.player.apply_skin(skin_id)
	if is_coop_active and remote_peer_id != 0:
		rpc_set_skin.rpc_id(remote_peer_id, skin_id)


func send_emote(emote_id: String) -> void:
	if chamber == null or not is_instance_valid(chamber.player):
		return
	var p: Node3D = chamber.player
	if p.has_method("play_emote"):
		p.play_emote(emote_id)
	var pos: Vector3 = p.global_position
	var em_meta := _emote_info(emote_id)
	if emote_id == "celebrate" or emote_id == "highfive":
		_spawn_resonance_ring(pos + Vector3(0.0, 1.05, 0.0), em_meta["color"])
	if chamber.audio != null:
		chamber.audio.play("lock" if emote_id != "celebrate" else "solved", 0.04)
	if emote_id == "highfive":
		_local_highfive_ms = Time.get_ticks_msec()
		if _local_highfive_ms - _remote_highfive_ms <= 3200:
			_trigger_mutual_resonance(pos)
		elif chamber.ui != null:
			chamber.ui.show_solved_banner("💖 你发起了隔窗共振击掌！（搭档 3 秒内按 [J] 即可触发双人光学共振）")
	elif chamber.ui != null:
		chamber.ui.show_solved_banner(String(em_meta["self_msg"]))
	if is_coop_active and remote_peer_id != 0:
		rpc_play_emote.rpc_id(remote_peer_id, emote_id, pos)


func _emote_info(emote_id: String) -> Dictionary:
	match emote_id:
		"wave":
			return {"bubble": "👋 你好！", "self_msg": "👋 你向搭档挥手打招呼！", "remote_msg": "👋 搭档向你挥手打招呼！", "color": Color("#5ce6ff")}
		"celebrate":
			return {"bubble": "✨ 太棒了！", "self_msg": "✨ 你为搭档点赞庆祝！", "remote_msg": "✨ 搭档为你点赞庆祝！", "color": Color("#ffcf4a")}
		"think":
			return {"bubble": "❓ 怎么调？", "self_msg": "❓ 你发出了思考求助信号！", "remote_msg": "❓ 搭档在思考：这里怎么调？", "color": Color("#b49cff")}
		_:
			return {"bubble": "💖 击掌共振！", "self_msg": "💖 你发起了隔窗共振击掌！", "remote_msg": "💖 搭档发起隔窗击掌！按 [J] 呼应共振！", "color": Color("#ff6ea8")}


func _trigger_mutual_resonance(center: Vector3) -> void:
	_local_highfive_ms = -10000
	_remote_highfive_ms = -10000
	var mid := center
	if is_instance_valid(remote_avatar):
		mid = center.lerp(remote_avatar.global_position, 0.5)
	_spawn_resonance_ring(mid + Vector3(0.0, 1.15, 0.0), Color("#ffcf4a"), 2.4)
	_spawn_resonance_ring(mid + Vector3(0.0, 1.15, 0.0), Color("#5ce6ff"), 1.7)
	if chamber != null and chamber.audio != null:
		chamber.audio.play("solved", 0.0)
	if chamber != null and chamber.ui != null:
		chamber.ui.show_solved_banner("★ 双人光学共振成功！隔窗默契拉满！")


func _spawn_resonance_ring(pos: Vector3, col: Color, max_scale: float = 1.45) -> void:
	if chamber == null:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.25
	tm.outer_radius = 0.34
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.4
	ring.material_override = mat
	ring.position = pos
	ring.scale = Vector3(0.25, 0.25, 0.25)
	chamber.add_child(ring)
	var tw := chamber.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_scale, max_scale, max_scale), 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(mat, "emission_energy_multiplier", 0.0, 0.72)
	tw.chain().tween_callback(ring.queue_free)


func _on_peer_connected(id: int) -> void:
	remote_peer_id = id
	_spawn_remote_avatar()
	rpc_set_skin.rpc_id(id, local_skin)
	var msg := "★ 双人联机已建立！搭档（ID %d）已加入光学实验室" % id
	status_changed.emit(true, is_host, msg)
	if chamber != null and chamber.ui != null:
		chamber.ui.show_solved_banner(msg)
	if is_host and chamber != null:
		# Push current room + full optical state to joining partner!
		chamber.call_deferred("_coop_push_current_room")


func _on_peer_disconnected(id: int) -> void:
	if id == remote_peer_id:
		remote_peer_id = 0
		_despawn_remote_avatar()
		var msg := "搭档已断开连接（等待重新加入...）" if is_host else "与房主断开连接"
		status_changed.emit(is_coop_active, is_host, msg)
		if chamber != null and chamber.ui != null:
			chamber.ui.show_solved_banner(msg)


func _on_connected_to_server() -> void:
	remote_peer_id = 1
	_spawn_remote_avatar()
	rpc_set_skin.rpc_id(1, local_skin)
	status_changed.emit(true, false, "★ 已成功连接房主！正在同步实验室...")


func _on_connection_failed() -> void:
	disconnect_coop()
	status_changed.emit(false, false, "连接超时或失败，请检查房主 IP 与端口")


func _on_server_disconnected() -> void:
	disconnect_coop()
	if chamber != null and chamber.ui != null:
		chamber.ui.show_solved_banner("房主已关闭双人房间")


@rpc("any_peer", "unreliable_ordered")
func rpc_update_avatar(pos: Vector3, yaw_rad: float, carrying: bool, crouched: bool = false, rkey: String = "") -> void:
	_remote_target_pos = pos
	_remote_target_yaw = yaw_rad
	_remote_crouched = crouched
	if not rkey.is_empty():
		remote_room_key = rkey
	if not is_instance_valid(remote_avatar):
		_spawn_remote_avatar()
		if is_instance_valid(remote_avatar):
			remote_avatar.global_position = pos
			remote_avatar.rotation.y = yaw_rad
	if is_instance_valid(_remote_carry_mesh):
		_remote_carry_mesh.visible = carrying


@rpc("any_peer", "unreliable_ordered")
func rpc_update_carried(cid: String, pos: Vector3, rot_y: float, rkey: String) -> void:
	if chamber == null:
		return
	var local_rk: String = chamber.get_current_room_key() if chamber.has_method("get_current_room_key") else ""
	if not rkey.is_empty() and rkey != local_rk:
		return
	remote_held_id = cid
	_remote_held_target_pos = pos
	_remote_held_target_rot = rot_y
	_remote_held_has_pose = true


@rpc("any_peer", "call_remote", "reliable")
func rpc_set_held(cid: String) -> void:
	remote_held_id = cid
	if cid.is_empty():
		_remote_held_has_pose = false
	elif chamber != null and chamber.controls.has(cid):
		var hn: Node3D = chamber.controls[cid].get("node")
		if is_instance_valid(hn):
			_remote_held_target_pos = hn.position
			_remote_held_target_rot = hn.rotation_degrees.y
			_remote_held_has_pose = true


@rpc("any_peer", "call_remote", "reliable")
func rpc_hub_toy(station_id: String) -> void:
	if chamber == null:
		return
	_suppress_sync = true
	chamber._coop_apply_hub_toy(station_id)
	_suppress_sync = false


@rpc("any_peer", "call_remote", "reliable")
func rpc_set_skin(skin_id: String) -> void:
	remote_skin = skin_id
	_apply_remote_skin(skin_id)


@rpc("any_peer", "call_remote", "reliable")
func rpc_play_emote(emote_id: String, world_pos: Vector3) -> void:
	_remote_emote_kind = emote_id
	_remote_emote_timer = 1.35
	var em_meta := _emote_info(emote_id)
	if is_instance_valid(_remote_emote_lbl):
		_remote_emote_lbl.text = String(em_meta["bubble"])
		_remote_emote_lbl.modulate = em_meta["color"]
		_remote_emote_lbl.show()
		_remote_emote_bubble_timer = 2.6
	if emote_id == "celebrate" or emote_id == "highfive":
		_spawn_resonance_ring(world_pos + Vector3(0.0, 1.05, 0.0), em_meta["color"])
	if chamber != null and chamber.audio != null:
		chamber.audio.play("lock" if emote_id != "celebrate" else "solved", 0.04)
	if emote_id == "highfive":
		_remote_highfive_ms = Time.get_ticks_msec()
		if _remote_highfive_ms - _local_highfive_ms <= 3200:
			_trigger_mutual_resonance(world_pos)
			return
	if chamber != null and chamber.ui != null:
		chamber.ui.show_solved_banner(String(em_meta["remote_msg"]))


@rpc("any_peer", "call_remote", "reliable")
func rpc_load_room(mode: String, idx: int, extra_code: String) -> void:
	if chamber == null:
		return
	_suppress_sync = true
	chamber._coop_apply_remote_room(mode, idx, extra_code)
	_suppress_sync = false


@rpc("any_peer", "call_remote", "reliable")
func rpc_sync_control(cid: String, ctrl_snap: Dictionary) -> void:
	if chamber == null:
		return
	_suppress_sync = true
	chamber._coop_apply_remote_control(cid, ctrl_snap)
	_suppress_sync = false


@rpc("any_peer", "call_remote", "reliable")
func rpc_sync_full_state(snap: Dictionary) -> void:
	if chamber == null:
		return
	_suppress_sync = true
	chamber._restore_controls_state(snap)
	_suppress_sync = false


@rpc("any_peer", "call_remote", "reliable")
func rpc_show_ping(world_pos: Vector3) -> void:
	_show_ping_at(world_pos)
	if chamber != null and chamber.audio != null:
		chamber.audio.play("lock", 0.04)
	if chamber != null and chamber.ui != null:
		chamber.ui.show_solved_banner("📍 搭档标记了一处光学位置！")


static func build_puppy_rig(parent: Node3D, visual_layers: int = 1, head_layers: int = -1) -> Dictionary:
	# Detailed 3D Optics Lab Shiba/Corgi Puppy Researcher:
	# - Multi-tone fur, fluffy cheek tufts, Shiba eyebrows, blinking dual-sparkle eyes, cute smile + bobbing pink tongue
	# - Articulated twitching ears, detailed brass/cyan laser safety goggles
	# - Tailored white lab coat with lapels, brass buttons, chest pocket + glowing laser pen + ID badge, red collar + gold bell
	# - Articulated arms & legs (walking stride, waving, celebrating, thinking, high-five) + fluffy curly wagging tail!
	var hl: int = visual_layers if head_layers < 0 else head_layers
	var proot := Node3D.new()
	proot.name = "PuppyResearcherRig"
	proot.visible = false
	parent.add_child(proot)

	var fur_mat := StandardMaterial3D.new()
	fur_mat.albedo_color = Color("#e8a24e")
	fur_mat.roughness = 0.76
	var fur_dark_mat := StandardMaterial3D.new()
	fur_dark_mat.albedo_color = Color("#c97e32")
	fur_dark_mat.roughness = 0.78
	var cream_mat := StandardMaterial3D.new()
	cream_mat.albedo_color = Color("#fff5e4")
	cream_mat.roughness = 0.70
	var coat_mat := StandardMaterial3D.new()
	coat_mat.albedo_color = Color("#f4f7f9")
	coat_mat.roughness = 0.48
	var lapel_mat := StandardMaterial3D.new()
	lapel_mat.albedo_color = Color("#e2eaee")
	lapel_mat.roughness = 0.54
	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = Color("#203840")
	shirt_mat.roughness = 0.62
	var pink_mat := StandardMaterial3D.new()
	pink_mat.albedo_color = Color("#ff9cb4")
	pink_mat.roughness = 0.62
	var tongue_mat := StandardMaterial3D.new()
	tongue_mat.albedo_color = Color("#ff6f8c")
	tongue_mat.roughness = 0.35
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#18151d")
	dark_mat.roughness = 0.18
	var collar_mat := StandardMaterial3D.new()
	collar_mat.albedo_color = Color("#e64754")
	collar_mat.roughness = 0.38
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#ffd15c")
	gold_mat.metallic = 0.80
	gold_mat.roughness = 0.22
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#ffb833")
	gold_mat.emission_energy_multiplier = 0.40
	var goggle_mat := StandardMaterial3D.new()
	goggle_mat.albedo_color = Color("#5ce6ff")
	goggle_mat.roughness = 0.12
	goggle_mat.emission_enabled = true
	goggle_mat.emission = Color("#46e4ff")
	goggle_mat.emission_energy_multiplier = 1.65
	var badge_mat := StandardMaterial3D.new()
	badge_mat.albedo_color = Color("#5ce6ff")
	badge_mat.emission_enabled = true
	badge_mat.emission = Color("#5ce6ff")
	badge_mat.emission_energy_multiplier = 0.75
	var sparkle_mat := StandardMaterial3D.new()
	sparkle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sparkle_mat.albedo_color = Color("#ffffff")

	var make_sph := func(r: float) -> SphereMesh:
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		return sm

	var make_box := func(sz: Vector3) -> BoxMesh:
		var bm := BoxMesh.new()
		bm.size = sz
		return bm

	var make_cyl := func(rt: float, rb: float, h: float) -> CylinderMesh:
		var cm := CylinderMesh.new()
		cm.top_radius = rt
		cm.bottom_radius = rb
		cm.height = h
		return cm

	var add_m := func(p: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE, layer_override := -1) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot_deg
		mi.scale = scl
		mi.layers = visual_layers if layer_override < 0 else layer_override
		p.add_child(mi)
		return mi

	# --- 1. TAILORED LAB-COAT TORSO & ACCESSORIES ---
	var body_node := Node3D.new()
	body_node.position = Vector3(0.0, 0.80, 0.0)
	proot.add_child(body_node)

	# White lab-coat upper torso + gently flared coat skirt
	var torso_m := CapsuleMesh.new()
	torso_m.radius = 0.255
	torso_m.height = 0.76
	add_m.call(body_node, torso_m, coat_mat, Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3(1.02, 1.0, 0.92))
	add_m.call(body_node, make_cyl.call(0.245, 0.295, 0.34), coat_mat, Vector3(0.0, -0.22, 0.0), Vector3.ZERO, Vector3(1.02, 1.0, 0.92))
	# Dark teal lab turtleneck + fluffy cream chest fur peek
	add_m.call(body_node, make_sph.call(0.185), shirt_mat, Vector3(0.0, 0.08, -0.11), Vector3.ZERO, Vector3(0.92, 1.25, 0.65))
	add_m.call(body_node, make_sph.call(0.145), cream_mat, Vector3(0.0, 0.24, -0.145), Vector3.ZERO, Vector3(0.95, 0.85, 0.62))
	# Tailored V-neck coat lapels (left & right)
	add_m.call(body_node, make_box.call(Vector3(0.075, 0.26, 0.032)), lapel_mat, Vector3(-0.105, 0.18, -0.215), Vector3(-10.0, 14.0, -18.0))
	add_m.call(body_node, make_box.call(Vector3(0.075, 0.26, 0.032)), lapel_mat, Vector3(0.105, 0.18, -0.215), Vector3(-10.0, -14.0, 18.0))
	# 3 tiny brass coat buttons down front placket
	var btn_m: CylinderMesh = make_cyl.call(0.018, 0.018, 0.014)
	for bi in range(3):
		add_m.call(body_node, btn_m, gold_mat, Vector3(0.025, 0.02 - float(bi) * 0.11, -0.245), Vector3(90.0, 0.0, 0.0))
	# Chest pocket + glowing cyan laser pointer pen + Optics Lab ID badge!
	add_m.call(body_node, make_box.call(Vector3(0.10, 0.095, 0.018)), lapel_mat, Vector3(-0.135, 0.04, -0.232), Vector3(0.0, 18.0, 0.0))
	add_m.call(body_node, make_cyl.call(0.009, 0.009, 0.095), goggle_mat, Vector3(-0.120, 0.088, -0.236), Vector3(0.0, 0.0, -8.0))
	add_m.call(body_node, make_box.call(Vector3(0.085, 0.062, 0.014)), dark_mat, Vector3(0.145, 0.06, -0.228), Vector3(0.0, -18.0, 0.0))
	add_m.call(body_node, make_box.call(Vector3(0.065, 0.038, 0.016)), badge_mat, Vector3(0.145, 0.058, -0.232), Vector3(0.0, -18.0, 0.0))

	# Red collar + bobbing gold bell!
	var col_m := TorusMesh.new()
	col_m.inner_radius = 0.175
	col_m.outer_radius = 0.228
	add_m.call(body_node, col_m, collar_mat, Vector3(0.0, 0.34, 0.0))
	var bell_pivot := Node3D.new()
	bell_pivot.position = Vector3(0.0, 0.31, -0.225)
	body_node.add_child(bell_pivot)
	add_m.call(bell_pivot, make_sph.call(0.046), gold_mat, Vector3(0.0, -0.028, -0.01))
	add_m.call(bell_pivot, make_box.call(Vector3(0.056, 0.012, 0.012)), dark_mat, Vector3(0.0, -0.048, -0.048))

	# --- 2. ARTICULATED LAB-COAT ARMS & PAWS (left = -X, right = +X) ---
	var arm_l_pivot := Node3D.new()
	arm_l_pivot.position = Vector3(-0.265, 0.22, -0.01)
	body_node.add_child(arm_l_pivot)
	var arm_r_pivot := Node3D.new()
	arm_r_pivot.position = Vector3(0.265, 0.22, -0.01)
	body_node.add_child(arm_r_pivot)

	var sleeve_m := CapsuleMesh.new()
	sleeve_m.radius = 0.072
	sleeve_m.height = 0.32
	var paw_m: SphereMesh = make_sph.call(0.072)
	var pad_m: SphereMesh = make_sph.call(0.028)
	for ap in [arm_l_pivot, arm_r_pivot]:
		add_m.call(ap, sleeve_m, coat_mat, Vector3(0.0, -0.14, 0.0))
		add_m.call(ap, make_cyl.call(0.075, 0.078, 0.032), lapel_mat, Vector3(0.0, -0.25, 0.0))
		add_m.call(ap, paw_m, cream_mat, Vector3(0.0, -0.31, -0.01), Vector3.ZERO, Vector3(0.95, 0.92, 1.05))
		add_m.call(ap, pad_m, pink_mat, Vector3(0.0, -0.33, -0.055), Vector3.ZERO, Vector3(1.0, 0.85, 0.45))

	# --- 3. ARTICULATED STUBBY LEGS & CREAM PAW FEET ---
	var leg_l_pivot := Node3D.new()
	leg_l_pivot.position = Vector3(-0.13, 0.36, 0.0)
	proot.add_child(leg_l_pivot)
	var leg_r_pivot := Node3D.new()
	leg_r_pivot.position = Vector3(0.13, 0.36, 0.0)
	proot.add_child(leg_r_pivot)

	var leg_m := CapsuleMesh.new()
	leg_m.radius = 0.082
	leg_m.height = 0.30
	var foot_m: SphereMesh = make_sph.call(0.082)
	for lp in [leg_l_pivot, leg_r_pivot]:
		add_m.call(lp, leg_m, fur_mat, Vector3(0.0, -0.15, 0.0))
		add_m.call(lp, foot_m, cream_mat, Vector3(0.0, -0.29, -0.045), Vector3.ZERO, Vector3(1.0, 0.66, 1.28))

	# --- 4. EXPRESSIVE SHIBA/CORGI HEAD, BLINKING EYES, EARS & LASER GOGGLES ---
	var head_node := Node3D.new()
	head_node.position = Vector3(0.0, 1.38, 0.0)
	proot.add_child(head_node)

	# Caramel cranium + fluffy cream side cheek tufts (classic Shiba/Corgi face!)
	add_m.call(head_node, make_sph.call(0.285), fur_mat, Vector3(0.0, 0.01, 0.0), Vector3.ZERO, Vector3(1.06, 0.96, 1.0))
	add_m.call(head_node, make_sph.call(0.165), cream_mat, Vector3(-0.175, -0.075, -0.115), Vector3.ZERO, Vector3(1.05, 0.82, 0.92))
	add_m.call(head_node, make_sph.call(0.165), cream_mat, Vector3(0.175, -0.075, -0.115), Vector3.ZERO, Vector3(1.05, 0.82, 0.92))
	# Cute cream Shiba eyebrows!
	var brow_m: SphereMesh = make_sph.call(0.036)
	add_m.call(head_node, brow_m, cream_mat, Vector3(-0.105, 0.125, -0.245), Vector3.ZERO, Vector3(1.25, 0.72, 0.55))
	add_m.call(head_node, brow_m, cream_mat, Vector3(0.105, 0.125, -0.245), Vector3.ZERO, Vector3(1.25, 0.72, 0.55))
	# Plump cream muzzle + shiny dark button nose + cute smile + bobbing pink tongue!
	add_m.call(head_node, make_sph.call(0.135), cream_mat, Vector3(0.0, -0.068, -0.235), Vector3.ZERO, Vector3(1.18, 0.78, 0.94))
	add_m.call(head_node, make_sph.call(0.046), dark_mat, Vector3(0.0, -0.025, -0.348), Vector3.ZERO, Vector3(1.25, 0.82, 0.75))
	add_m.call(head_node, make_sph.call(0.012), sparkle_mat, Vector3(-0.014, -0.012, -0.382))
	add_m.call(head_node, make_box.call(Vector3(0.055, 0.012, 0.012)), dark_mat, Vector3(-0.026, -0.088, -0.348), Vector3(0.0, 0.0, -16.0))
	add_m.call(head_node, make_box.call(Vector3(0.055, 0.012, 0.012)), dark_mat, Vector3(0.026, -0.088, -0.348), Vector3(0.0, 0.0, 16.0))
	var tongue_node := Node3D.new()
	tongue_node.position = Vector3(0.0, -0.105, -0.335)
	head_node.add_child(tongue_node)
	add_m.call(tongue_node, make_sph.call(0.036), tongue_mat, Vector3(0.0, -0.018, -0.012), Vector3(18.0, 0.0, 0.0), Vector3(0.95, 1.15, 0.45))

	# Blinking dark eyes with dual white anime sparkles!
	var eye_l_node := Node3D.new()
	eye_l_node.position = Vector3(-0.112, 0.048, -0.252)
	head_node.add_child(eye_l_node)
	var eye_r_node := Node3D.new()
	eye_r_node.position = Vector3(0.112, 0.048, -0.252)
	head_node.add_child(eye_r_node)
	var eye_m: SphereMesh = make_sph.call(0.046)
	var spk_big: SphereMesh = make_sph.call(0.016)
	var spk_sml: SphereMesh = make_sph.call(0.008)
	for en in [eye_l_node, eye_r_node]:
		add_m.call(en, eye_m, dark_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.96, 1.08, 0.85))
		add_m.call(en, spk_big, sparkle_mat, Vector3(-0.014, 0.018, -0.036))
		add_m.call(en, spk_sml, sparkle_mat, Vector3(0.014, -0.014, -0.038))
	# Rosy cheeks
	var cheek_m: SphereMesh = make_sph.call(0.048)
	add_m.call(head_node, cheek_m, pink_mat, Vector3(-0.195, -0.042, -0.232), Vector3.ZERO, Vector3(1.18, 0.65, 0.42))
	add_m.call(head_node, cheek_m, pink_mat, Vector3(0.195, -0.042, -0.232), Vector3.ZERO, Vector3(1.18, 0.65, 0.42))

	# Articulated perky Shiba/Corgi ears with pink inner ears & cream ear tufts!
	var ear_l_pivot := Node3D.new()
	ear_l_pivot.position = Vector3(-0.175, 0.21, -0.01)
	head_node.add_child(ear_l_pivot)
	var ear_r_pivot := Node3D.new()
	ear_r_pivot.position = Vector3(0.175, 0.21, -0.01)
	head_node.add_child(ear_r_pivot)

	var ear_outer := PrismMesh.new()
	ear_outer.size = Vector3(0.175, 0.255, 0.095)
	var ear_inner := PrismMesh.new()
	ear_inner.size = Vector3(0.105, 0.165, 0.040)
	var ear_tuft: SphereMesh = make_sph.call(0.042)
	add_m.call(ear_l_pivot, ear_outer, fur_mat, Vector3(0.0, 0.115, 0.0))
	add_m.call(ear_l_pivot, ear_inner, pink_mat, Vector3(0.0, 0.105, -0.042))
	add_m.call(ear_l_pivot, ear_tuft, cream_mat, Vector3(0.035, 0.035, -0.042), Vector3.ZERO, Vector3(0.85, 0.65, 0.55))
	add_m.call(ear_r_pivot, ear_outer, fur_mat, Vector3(0.0, 0.115, 0.0))
	add_m.call(ear_r_pivot, ear_inner, pink_mat, Vector3(0.0, 0.105, -0.042))
	add_m.call(ear_r_pivot, ear_tuft, cream_mat, Vector3(-0.035, 0.035, -0.042), Vector3.ZERO, Vector3(0.85, 0.65, 0.55))

	# Detailed Laser Safety Goggles perched on forehead (strap + brass rims + dark cups + glowing cyan lenses!)
	var strap_m := TorusMesh.new()
	strap_m.inner_radius = 0.268
	strap_m.outer_radius = 0.298
	add_m.call(head_node, strap_m, dark_mat, Vector3(0.0, 0.148, 0.005), Vector3(14.0, 0.0, 0.0))
	var rim_m: CylinderMesh = make_cyl.call(0.088, 0.088, 0.048)
	var brass_rim: CylinderMesh = make_cyl.call(0.092, 0.092, 0.016)
	var lens_m: CylinderMesh = make_cyl.call(0.072, 0.072, 0.052)
	for gx in [-0.098, 0.098]:
		add_m.call(head_node, rim_m, dark_mat, Vector3(gx, 0.182, -0.242), Vector3(76.0, 0.0, 0.0))
		add_m.call(head_node, brass_rim, gold_mat, Vector3(gx, 0.186, -0.260), Vector3(76.0, 0.0, 0.0))
		add_m.call(head_node, lens_m, goggle_mat, Vector3(gx, 0.184, -0.246), Vector3(76.0, 0.0, 0.0))
	add_m.call(head_node, make_box.call(Vector3(0.048, 0.022, 0.022)), gold_mat, Vector3(0.0, 0.185, -0.258))

	# --- 5. FLUFFY CURLY SHIBA WAG-TAIL ---
	var tail_pivot := Node3D.new()
	tail_pivot.position = Vector3(0.0, 0.56, 0.22)
	proot.add_child(tail_pivot)
	var tail_base := CapsuleMesh.new()
	tail_base.radius = 0.068
	tail_base.height = 0.28
	add_m.call(tail_pivot, tail_base, fur_mat, Vector3(0.0, 0.055, 0.062), Vector3(48.0, 0.0, 0.0))
	add_m.call(tail_pivot, make_sph.call(0.088), fur_dark_mat, Vector3(0.0, 0.135, 0.145), Vector3.ZERO, Vector3(0.95, 1.05, 1.10))
	add_m.call(tail_pivot, make_sph.call(0.082), cream_mat, Vector3(0.0, 0.215, 0.175), Vector3.ZERO, Vector3(0.92, 1.08, 0.96))

	if hl != visual_layers:
		for ch in head_node.find_children("*", "MeshInstance3D", true, false):
			(ch as MeshInstance3D).layers = hl

	return {
		"root": proot,
		"body": body_node,
		"head": head_node,
		"tail": tail_pivot,
		"arm_l": arm_l_pivot,
		"arm_r": arm_r_pivot,
		"leg_l": leg_l_pivot,
		"leg_r": leg_r_pivot,
		"ear_l": ear_l_pivot,
		"ear_r": ear_r_pivot,
		"eye_l": eye_l_node,
		"eye_r": eye_r_node,
		"tongue": tongue_node,
		"bell": bell_pivot,
	}


static func animate_puppy_rig(rig: Dictionary, anim: Dictionary, delta: float, crouch_blend: float, move_speed: float, emote_kind: String, emote_timer: float, look_pitch: float = 0.0) -> void:
	if rig.is_empty():
		return
	var proot: Node3D = rig.get("root")
	if not is_instance_valid(proot) or not proot.visible:
		return

	var t_now: float = float(anim.get("time", 0.0)) + delta
	anim["time"] = t_now
	var move_blend: float = lerpf(float(anim.get("move_blend", 0.0)), clampf(move_speed / 2.6, 0.0, 1.0), clampf(delta * 10.0, 0.0, 1.0))
	anim["move_blend"] = move_blend
	var walk_phase: float = float(anim.get("walk_phase", 0.0)) + delta * (7.5 + move_blend * 4.5) * move_blend
	anim["walk_phase"] = walk_phase
	var wag_spd: float = 15.5 if (crouch_blend > 0.35 or emote_timer > 0.0) else (10.5 if move_blend > 0.15 else 6.4)
	var tail_phase: float = float(anim.get("tail_phase", 0.0)) + delta * wag_spd
	anim["tail_phase"] = tail_phase

	# Natural periodic blinking (~every 3.2s)
	var blink_cd: float = float(anim.get("blink_cd", 2.2)) - delta
	var blink_t: float = float(anim.get("blink_t", 0.0))
	if blink_cd <= 0.0:
		blink_cd = 2.6 + fposmod(t_now * 1.73, 1.8)
		blink_t = 0.15
	if blink_t > 0.0:
		blink_t = maxf(0.0, blink_t - delta)
	anim["blink_cd"] = blink_cd
	anim["blink_t"] = blink_t
	var eye_sy: float = 1.0
	if blink_t > 0.0:
		var bp := sin((blink_t / 0.15) * PI)
		eye_sy = lerpf(1.0, 0.10, bp)

	# Adorable occasional ear twitch
	var twitch_cd: float = float(anim.get("twitch_cd", 3.1)) - delta
	var twitch_t: float = float(anim.get("twitch_t", 0.0))
	var twitch_side: int = int(anim.get("twitch_side", 1))
	if twitch_cd <= 0.0:
		twitch_cd = 2.8 + fposmod(t_now * 2.31, 2.6)
		twitch_t = 0.24
		twitch_side = -twitch_side
	if twitch_t > 0.0:
		twitch_t = maxf(0.0, twitch_t - delta)
	anim["twitch_cd"] = twitch_cd
	anim["twitch_t"] = twitch_t
	anim["twitch_side"] = twitch_side
	var twitch_ang: float = sin((twitch_t / 0.24) * PI * 2.0) * 0.22 if twitch_t > 0.0 else 0.0

	var breath: float = sin(t_now * 2.7) * 0.014
	var walk_bob: float = absf(sin(walk_phase)) * 0.042 * move_blend
	var walk_waddle: float = sin(walk_phase) * 0.055 * move_blend
	var et: float = maxf(0.0, 1.35 - emote_timer)

	# Body & breathing / crouch / walk bounce
	var pbody: Node3D = rig.get("body")
	if is_instance_valid(pbody):
		pbody.scale.y = lerpf(1.0, 0.74, crouch_blend)
		pbody.position.y = lerpf(0.80, 0.54, crouch_blend) + breath + walk_bob
		pbody.rotation.z = lerpf(pbody.rotation.z, walk_waddle, clampf(delta * 14.0, 0.0, 1.0))

	# Head tracking pitch + cute emote tilts
	var phead: Node3D = rig.get("head")
	if is_instance_valid(phead):
		phead.position.y = lerpf(1.38, 0.94, crouch_blend) + breath * 1.2 + walk_bob * 1.15
		var target_hx := clampf(look_pitch * 0.42, -0.32, 0.34) - crouch_blend * 0.14
		var target_hz := -walk_waddle * 0.65
		if emote_timer > 0.0:
			if emote_kind == "think":
				target_hz = 0.26
				target_hx += 0.10
			elif emote_kind == "wave":
				target_hz = sin(et * 10.0) * 0.14
			elif emote_kind == "celebrate":
				target_hx += 0.16
		phead.rotation.x = lerpf(phead.rotation.x, target_hx, clampf(delta * 12.0, 0.0, 1.0))
		phead.rotation.z = lerpf(phead.rotation.z, target_hz, clampf(delta * 12.0, 0.0, 1.0))

	# Blinking eyes
	var eye_l: Node3D = rig.get("eye_l")
	var eye_r: Node3D = rig.get("eye_r")
	if is_instance_valid(eye_l):
		eye_l.scale.y = eye_sy
	if is_instance_valid(eye_r):
		eye_r.scale.y = eye_sy

	# Happy panting/bobbing tongue
	var ptongue: Node3D = rig.get("tongue")
	if is_instance_valid(ptongue):
		var happy: float = 1.0 if (emote_timer > 0.0 or crouch_blend > 0.35 or move_blend > 0.2) else 0.35
		ptongue.scale.y = lerpf(0.72, 1.12, 0.5 + 0.5 * sin(t_now * (10.0 if happy > 0.5 else 4.2))) * (0.75 + 0.35 * happy)

	# Articulated ears (perk, droop on crouch/think, random twitch, bounce on walk/celebrate)
	var ear_l: Node3D = rig.get("ear_l")
	var ear_r: Node3D = rig.get("ear_r")
	var droop: float = crouch_blend * 0.28 + (0.22 if (emote_timer > 0.0 and emote_kind == "think") else 0.0)
	var ear_bounce: float = sin(walk_phase * 2.0) * 0.08 * move_blend + (absf(sin(et * 12.0)) * 0.16 if (emote_timer > 0.0 and emote_kind == "celebrate") else 0.0)
	if is_instance_valid(ear_l):
		var tl := 0.32 + droop + ear_bounce + (twitch_ang if twitch_side < 0 else 0.0)
		ear_l.rotation.z = lerpf(ear_l.rotation.z, tl, clampf(delta * 16.0, 0.0, 1.0))
		ear_l.rotation.x = lerpf(ear_l.rotation.x, 0.10 - droop * 0.4, clampf(delta * 12.0, 0.0, 1.0))
	if is_instance_valid(ear_r):
		var tr := -0.32 - droop - ear_bounce - (twitch_ang if twitch_side > 0 else 0.0)
		ear_r.rotation.z = lerpf(ear_r.rotation.z, tr, clampf(delta * 16.0, 0.0, 1.0))
		ear_r.rotation.x = lerpf(ear_r.rotation.x, 0.10 - droop * 0.4, clampf(delta * 12.0, 0.0, 1.0))

	# Articulated arms (natural swing when walking + expressive poses for every emote!)
	var arm_l: Node3D = rig.get("arm_l")
	var arm_r: Node3D = rig.get("arm_r")
	var al_x := -sin(walk_phase) * 0.62 * move_blend
	var ar_x := sin(walk_phase) * 0.62 * move_blend
	var al_z := -0.16 - absf(breath) * 2.0
	var ar_z := 0.16 + absf(breath) * 2.0
	if emote_timer > 0.0:
		if emote_kind == "wave":
			ar_z = 2.35 + sin(et * 16.0) * 0.38
			ar_x = 0.25
			al_z = -0.22
		elif emote_kind == "celebrate":
			al_z = -2.45 - sin(et * 14.0) * 0.22
			ar_z = 2.45 + sin(et * 14.0) * 0.22
			al_x = 0.20
			ar_x = 0.20
		elif emote_kind == "think":
			ar_x = 1.45
			ar_z = -0.45
			al_z = -0.18
		elif emote_kind == "highfive":
			al_x = 1.55
			ar_x = 1.55
			al_z = -0.12
			ar_z = 0.12
	if is_instance_valid(arm_l):
		arm_l.rotation.x = lerpf(arm_l.rotation.x, al_x, clampf(delta * 14.0, 0.0, 1.0))
		arm_l.rotation.z = lerpf(arm_l.rotation.z, al_z, clampf(delta * 14.0, 0.0, 1.0))
	if is_instance_valid(arm_r):
		arm_r.rotation.x = lerpf(arm_r.rotation.x, ar_x, clampf(delta * 14.0, 0.0, 1.0))
		arm_r.rotation.z = lerpf(arm_r.rotation.z, ar_z, clampf(delta * 14.0, 0.0, 1.0))

	# Articulated stubby legs (lively walking waddle!)
	var leg_l: Node3D = rig.get("leg_l")
	var leg_r: Node3D = rig.get("leg_r")
	var leg_y := lerpf(0.40, 0.28, crouch_blend)
	if is_instance_valid(leg_l):
		leg_l.position.y = leg_y
		leg_l.rotation.x = lerpf(leg_l.rotation.x, sin(walk_phase) * 0.58 * move_blend, clampf(delta * 14.0, 0.0, 1.0))
	if is_instance_valid(leg_r):
		leg_r.position.y = leg_y
		leg_r.rotation.x = lerpf(leg_r.rotation.x, -sin(walk_phase) * 0.58 * move_blend, clampf(delta * 14.0, 0.0, 1.0))

	# Collar gold bell gentle swing
	var pbell: Node3D = rig.get("bell")
	if is_instance_valid(pbell):
		pbell.rotation.z = sin(walk_phase) * 0.28 * move_blend + sin(t_now * 4.0) * 0.05

	# Wagging fluffy tail (dog) or graceful S-curve swaying tail (cat)!
	var ptail: Node3D = rig.get("tail")
	var ptip: Node3D = rig.get("tail_tip")
	if is_instance_valid(ptail):
		ptail.position.y = lerpf(0.58, 0.40, crouch_blend) + walk_bob * 0.6
		if is_instance_valid(ptip):
			var sway_f: float = 0.62 if (emote_timer <= 0.0 and crouch_blend <= 0.35) else 0.92
			ptail.rotation.y = sin(tail_phase * sway_f) * 0.46
			ptail.rotation.x = 0.14 + sin(tail_phase * sway_f * 0.7) * 0.10
			ptip.rotation.y = sin(tail_phase * sway_f - 0.95) * 0.48
			ptip.rotation.z = sin(tail_phase * sway_f - 0.5) * 0.18
		else:
			ptail.rotation.y = sin(tail_phase) * (0.68 if (emote_timer > 0.0 or crouch_blend > 0.35) else 0.52)
			ptail.rotation.x = 0.08 + absf(sin(tail_phase)) * 0.14


static func build_kitty_rig(parent: Node3D, visual_layers: int = 1, head_layers: int = -1) -> Dictionary:
	# Detailed 3D Optics Lab Ragdoll/Silver-White Cat Researcher:
	# - Pearl-white fur with soft lavender-silver ears & forehead markings, 6 whiskers, blinking emerald-lit dual-sparkle eyes, pink :3 smile
	# - Round gold-rimmed scholar glasses, tailored white lab coat with lilac lapels, glowing pink laser pen + ID badge, sky-blue bow-tie collar
	# - Articulated arms/legs with pink toe-beans & sleek S-curved swaying cat tail!
	var hl: int = visual_layers if head_layers < 0 else head_layers
	var kroot := Node3D.new()
	kroot.name = "KittyResearcherRig"
	kroot.visible = false
	parent.add_child(kroot)

	var fur_mat := StandardMaterial3D.new()
	fur_mat.albedo_color = Color("#f7f3ef")
	fur_mat.roughness = 0.72
	var silver_mat := StandardMaterial3D.new()
	silver_mat.albedo_color = Color("#9ea9c6")
	silver_mat.roughness = 0.74
	var coat_mat := StandardMaterial3D.new()
	coat_mat.albedo_color = Color("#f5f7fb")
	coat_mat.roughness = 0.46
	var lapel_mat := StandardMaterial3D.new()
	lapel_mat.albedo_color = Color("#e3e1f2")
	lapel_mat.roughness = 0.52
	var shirt_mat := StandardMaterial3D.new()
	shirt_mat.albedo_color = Color("#342848")
	shirt_mat.roughness = 0.60
	var pink_mat := StandardMaterial3D.new()
	pink_mat.albedo_color = Color("#ff98b8")
	pink_mat.roughness = 0.58
	var nose_mat := StandardMaterial3D.new()
	nose_mat.albedo_color = Color("#ff7aa4")
	nose_mat.roughness = 0.32
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#1b1724")
	dark_mat.roughness = 0.16
	var iris_mat := StandardMaterial3D.new()
	iris_mat.albedo_color = Color("#58e6c8")
	iris_mat.emission_enabled = true
	iris_mat.emission = Color("#46e0c2")
	iris_mat.emission_energy_multiplier = 0.55
	var ribbon_mat := StandardMaterial3D.new()
	ribbon_mat.albedo_color = Color("#6a9bff")
	ribbon_mat.roughness = 0.36
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#ffd56b")
	gold_mat.metallic = 0.82
	gold_mat.roughness = 0.20
	var laser_mat := StandardMaterial3D.new()
	laser_mat.albedo_color = Color("#ff70c8")
	laser_mat.emission_enabled = true
	laser_mat.emission = Color("#ff66c4")
	laser_mat.emission_energy_multiplier = 1.60
	var lens_mat := StandardMaterial3D.new()
	lens_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens_mat.albedo_color = Color(0.72, 0.94, 1.0, 0.26)
	lens_mat.roughness = 0.08
	lens_mat.metallic = 0.20
	var sparkle_mat := StandardMaterial3D.new()
	sparkle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sparkle_mat.albedo_color = Color("#ffffff")

	var make_sph := func(r: float) -> SphereMesh:
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		return sm

	var make_box := func(sz: Vector3) -> BoxMesh:
		var bm := BoxMesh.new()
		bm.size = sz
		return bm

	var make_cyl := func(rt: float, rb: float, h: float) -> CylinderMesh:
		var cm := CylinderMesh.new()
		cm.top_radius = rt
		cm.bottom_radius = rb
		cm.height = h
		return cm

	var add_m := func(p: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot_deg
		mi.scale = scl
		mi.layers = visual_layers
		p.add_child(mi)
		return mi

	# --- 1. TAILORED LAB-COAT TORSO & SKY-BLUE BOW-TIE COLLAR ---
	var body_node := Node3D.new()
	body_node.position = Vector3(0.0, 0.72, 0.0)
	kroot.add_child(body_node)

	var torso_m := CapsuleMesh.new()
	torso_m.radius = 0.242
	torso_m.height = 0.76
	add_m.call(body_node, torso_m, coat_mat, Vector3(0.0, 0.04, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.90))
	add_m.call(body_node, make_cyl.call(0.235, 0.295, 0.35), coat_mat, Vector3(0.0, -0.22, 0.0), Vector3.ZERO, Vector3(1.0, 1.0, 0.90))
	add_m.call(body_node, make_sph.call(0.175), shirt_mat, Vector3(0.0, 0.08, -0.108), Vector3.ZERO, Vector3(0.92, 1.24, 0.64))
	add_m.call(body_node, make_sph.call(0.138), fur_mat, Vector3(0.0, 0.24, -0.140), Vector3.ZERO, Vector3(0.95, 0.85, 0.60))
	# Lilac-tinted V-neck lapels + 3 pearl-gold buttons
	add_m.call(body_node, make_box.call(Vector3(0.072, 0.26, 0.030)), lapel_mat, Vector3(-0.100, 0.18, -0.205), Vector3(-10.0, 14.0, -18.0))
	add_m.call(body_node, make_box.call(Vector3(0.072, 0.26, 0.030)), lapel_mat, Vector3(0.100, 0.18, -0.205), Vector3(-10.0, -14.0, 18.0))
	var btn_m: CylinderMesh = make_cyl.call(0.017, 0.017, 0.014)
	for bi in range(3):
		add_m.call(body_node, btn_m, gold_mat, Vector3(0.024, 0.02 - float(bi) * 0.11, -0.235), Vector3(90.0, 0.0, 0.0))
	# Chest pocket + glowing pink laser pen + ID badge
	add_m.call(body_node, make_box.call(Vector3(0.095, 0.092, 0.018)), lapel_mat, Vector3(-0.130, 0.04, -0.222), Vector3(0.0, 18.0, 0.0))
	add_m.call(body_node, make_cyl.call(0.009, 0.009, 0.095), laser_mat, Vector3(-0.115, 0.088, -0.226), Vector3(0.0, 0.0, -8.0))
	add_m.call(body_node, make_box.call(Vector3(0.082, 0.060, 0.014)), dark_mat, Vector3(0.138, 0.06, -0.218), Vector3(0.0, -18.0, 0.0))
	add_m.call(body_node, make_box.call(Vector3(0.062, 0.036, 0.016)), laser_mat, Vector3(0.138, 0.058, -0.222), Vector3(0.0, -18.0, 0.0))

	# Sky-blue collar + cute 3D ribbon bow-tie!
	var col_m := TorusMesh.new()
	col_m.inner_radius = 0.168
	col_m.outer_radius = 0.216
	add_m.call(body_node, col_m, ribbon_mat, Vector3(0.0, 0.34, 0.0))
	var bow_pivot := Node3D.new()
	bow_pivot.position = Vector3(0.0, 0.32, -0.215)
	body_node.add_child(bow_pivot)
	var wing_m := PrismMesh.new()
	wing_m.size = Vector3(0.078, 0.095, 0.032)
	add_m.call(bow_pivot, wing_m, ribbon_mat, Vector3(-0.046, 0.0, -0.01), Vector3(0.0, 0.0, -90.0))
	add_m.call(bow_pivot, wing_m, ribbon_mat, Vector3(0.046, 0.0, -0.01), Vector3(0.0, 0.0, 90.0))
	add_m.call(bow_pivot, make_sph.call(0.026), gold_mat, Vector3(0.0, 0.0, -0.02))

	# --- 2. ARTICULATED LAB-COAT ARMS & WHITE KITTEN PAWS ---
	var arm_l_pivot := Node3D.new()
	arm_l_pivot.position = Vector3(-0.252, 0.22, -0.01)
	body_node.add_child(arm_l_pivot)
	var arm_r_pivot := Node3D.new()
	arm_r_pivot.position = Vector3(0.252, 0.22, -0.01)
	body_node.add_child(arm_r_pivot)

	var sleeve_m := CapsuleMesh.new()
	sleeve_m.radius = 0.068
	sleeve_m.height = 0.32
	var paw_m: SphereMesh = make_sph.call(0.068)
	var pad_m: SphereMesh = make_sph.call(0.026)
	for ap in [arm_l_pivot, arm_r_pivot]:
		add_m.call(ap, sleeve_m, coat_mat, Vector3(0.0, -0.14, 0.0))
		add_m.call(ap, make_cyl.call(0.071, 0.074, 0.030), lapel_mat, Vector3(0.0, -0.25, 0.0))
		add_m.call(ap, paw_m, fur_mat, Vector3(0.0, -0.31, -0.01), Vector3.ZERO, Vector3(0.92, 0.92, 1.02))
		add_m.call(ap, pad_m, pink_mat, Vector3(0.0, -0.33, -0.052), Vector3.ZERO, Vector3(1.0, 0.85, 0.45))

	# --- 3. ARTICULATED LEGS & KITTEN PAW FEET ---
	var leg_l_pivot := Node3D.new()
	leg_l_pivot.position = Vector3(-0.125, 0.36, 0.0)
	kroot.add_child(leg_l_pivot)
	var leg_r_pivot := Node3D.new()
	leg_r_pivot.position = Vector3(0.125, 0.36, 0.0)
	kroot.add_child(leg_r_pivot)

	var leg_m := CapsuleMesh.new()
	leg_m.radius = 0.076
	leg_m.height = 0.30
	var foot_m: SphereMesh = make_sph.call(0.076)
	for lp in [leg_l_pivot, leg_r_pivot]:
		add_m.call(lp, leg_m, silver_mat, Vector3(0.0, -0.15, 0.0))
		add_m.call(lp, foot_m, fur_mat, Vector3(0.0, -0.29, -0.042), Vector3.ZERO, Vector3(0.96, 0.66, 1.24))

	# --- 4. ADORABLE CAT HEAD, WHISKERS, BLINKING EYES, EARS & SCHOLAR GLASSES ---
	var head_node := Node3D.new()
	head_node.position = Vector3(0.0, 1.24, 0.0)
	kroot.add_child(head_node)

	# Sleek wide kitten cranium + soft side cheeks + forehead lavender-silver markings
	add_m.call(head_node, make_sph.call(0.280), fur_mat, Vector3(0.0, 0.01, 0.0), Vector3.ZERO, Vector3(1.10, 0.92, 0.96))
	add_m.call(head_node, make_sph.call(0.145), fur_mat, Vector3(-0.185, -0.068, -0.095), Vector3.ZERO, Vector3(1.08, 0.80, 0.88))
	add_m.call(head_node, make_sph.call(0.145), fur_mat, Vector3(0.185, -0.068, -0.095), Vector3.ZERO, Vector3(1.08, 0.80, 0.88))
	# Cute forehead tabby/ragdoll silver stripes!
	for fi in [-1, 0, 1]:
		add_m.call(head_node, make_box.call(Vector3(0.022, 0.095, 0.018)), silver_mat, Vector3(float(fi) * 0.052, 0.185, -0.205), Vector3(-24.0, 0.0, float(fi) * -10.0))
	# Tiny cute pink cat muzzle + triangle nose + ":3" cat smile!
	add_m.call(head_node, make_sph.call(0.062), fur_mat, Vector3(-0.045, -0.062, -0.258), Vector3.ZERO, Vector3(1.05, 0.80, 0.72))
	add_m.call(head_node, make_sph.call(0.062), fur_mat, Vector3(0.045, -0.062, -0.258), Vector3.ZERO, Vector3(1.05, 0.80, 0.72))
	var nose_p := PrismMesh.new()
	nose_p.size = Vector3(0.054, 0.040, 0.032)
	add_m.call(head_node, nose_p, nose_mat, Vector3(0.0, -0.022, -0.288), Vector3(0.0, 0.0, 180.0))
	add_m.call(head_node, make_box.call(Vector3(0.044, 0.011, 0.012)), dark_mat, Vector3(-0.024, -0.068, -0.292), Vector3(0.0, 0.0, -20.0))
	add_m.call(head_node, make_box.call(Vector3(0.044, 0.011, 0.012)), dark_mat, Vector3(0.024, -0.068, -0.292), Vector3(0.0, 0.0, 20.0))
	# 6 delicate cat whiskers (3 per cheek)!
	var wh_m: BoxMesh = make_box.call(Vector3(0.145, 0.008, 0.008))
	for sx in [-1.0, 1.0]:
		add_m.call(head_node, wh_m, silver_mat, Vector3(sx * 0.255, -0.025, -0.205), Vector3(0.0, sx * -16.0, sx * 10.0))
		add_m.call(head_node, wh_m, silver_mat, Vector3(sx * 0.262, -0.055, -0.202), Vector3(0.0, sx * -14.0, 0.0))
		add_m.call(head_node, wh_m, silver_mat, Vector3(sx * 0.252, -0.085, -0.200), Vector3(0.0, sx * -16.0, sx * -10.0))

	# Big expressive blinking cat eyes with emerald iris glow + dual white sparkles!
	var eye_l_node := Node3D.new()
	eye_l_node.position = Vector3(-0.115, 0.044, -0.242)
	head_node.add_child(eye_l_node)
	var eye_r_node := Node3D.new()
	eye_r_node.position = Vector3(0.115, 0.044, -0.242)
	head_node.add_child(eye_r_node)
	var eye_m: SphereMesh = make_sph.call(0.050)
	var iris_m: SphereMesh = make_sph.call(0.036)
	var spk_big: SphereMesh = make_sph.call(0.017)
	var spk_sml: SphereMesh = make_sph.call(0.008)
	for en in [eye_l_node, eye_r_node]:
		add_m.call(en, eye_m, dark_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.98, 1.12, 0.80))
		add_m.call(en, iris_m, iris_mat, Vector3(0.0, -0.014, -0.018), Vector3.ZERO, Vector3(0.95, 0.82, 0.72))
		add_m.call(en, spk_big, sparkle_mat, Vector3(-0.015, 0.020, -0.038))
		add_m.call(en, spk_sml, sparkle_mat, Vector3(0.015, -0.015, -0.040))
	# Rosy cheeks
	var cheek_m: SphereMesh = make_sph.call(0.048)
	add_m.call(head_node, cheek_m, pink_mat, Vector3(-0.195, -0.042, -0.222), Vector3.ZERO, Vector3(1.18, 0.62, 0.40))
	add_m.call(head_node, cheek_m, pink_mat, Vector3(0.195, -0.042, -0.222), Vector3.ZERO, Vector3(1.18, 0.62, 0.40))

	# Tall sleek articulated cat ears (lavender-silver outer + pink inner + white ear-tuft)!
	var ear_l_pivot := Node3D.new()
	ear_l_pivot.position = Vector3(-0.185, 0.20, -0.01)
	head_node.add_child(ear_l_pivot)
	var ear_r_pivot := Node3D.new()
	ear_r_pivot.position = Vector3(0.185, 0.20, -0.01)
	head_node.add_child(ear_r_pivot)

	var ear_outer := PrismMesh.new()
	ear_outer.size = Vector3(0.165, 0.285, 0.088)
	var ear_inner := PrismMesh.new()
	ear_inner.size = Vector3(0.098, 0.185, 0.038)
	var ear_tuft: SphereMesh = make_sph.call(0.038)
	add_m.call(ear_l_pivot, ear_outer, silver_mat, Vector3(0.0, 0.13, 0.0))
	add_m.call(ear_l_pivot, ear_inner, pink_mat, Vector3(0.0, 0.115, -0.040))
	add_m.call(ear_l_pivot, ear_tuft, fur_mat, Vector3(0.034, 0.035, -0.040), Vector3.ZERO, Vector3(0.85, 0.65, 0.55))
	add_m.call(ear_r_pivot, ear_outer, silver_mat, Vector3(0.0, 0.13, 0.0))
	add_m.call(ear_r_pivot, ear_inner, pink_mat, Vector3(0.0, 0.115, -0.040))
	add_m.call(ear_r_pivot, ear_tuft, fur_mat, Vector3(-0.034, 0.035, -0.040), Vector3.ZERO, Vector3(0.85, 0.65, 0.55))

	# Round Gold-Rimmed Scholar Glasses (delicate optical lenses + bridge + side temples)!
	var frame_m := TorusMesh.new()
	frame_m.inner_radius = 0.072
	frame_m.outer_radius = 0.084
	var glens_m: CylinderMesh = make_cyl.call(0.072, 0.072, 0.008)
	for gx in [-0.115, 0.115]:
		add_m.call(head_node, frame_m, gold_mat, Vector3(gx, 0.042, -0.292), Vector3(90.0, 0.0, 0.0))
		add_m.call(head_node, glens_m, lens_mat, Vector3(gx, 0.042, -0.292), Vector3(90.0, 0.0, 0.0))
	add_m.call(head_node, make_box.call(Vector3(0.072, 0.012, 0.012)), gold_mat, Vector3(0.0, 0.048, -0.292))
	add_m.call(head_node, make_box.call(Vector3(0.012, 0.012, 0.24)), gold_mat, Vector3(-0.205, 0.052, -0.175), Vector3(0.0, -14.0, 0.0))
	add_m.call(head_node, make_box.call(Vector3(0.012, 0.012, 0.24)), gold_mat, Vector3(0.205, 0.052, -0.175), Vector3(0.0, 14.0, 0.0))

	# --- 5. SLEEK MULTI-SEGMENT S-CURVED SWAYING CAT TAIL ---
	var tail_pivot := Node3D.new()
	tail_pivot.position = Vector3(0.0, 0.56, 0.21)
	kroot.add_child(tail_pivot)
	var tseg1 := CapsuleMesh.new()
	tseg1.radius = 0.036
	tseg1.height = 0.30
	add_m.call(tail_pivot, tseg1, fur_mat, Vector3(0.0, 0.064, 0.095), Vector3(56.0, 0.0, 0.0))
	var tail_tip := Node3D.new()
	tail_tip.position = Vector3(0.0, 0.127, 0.189)
	tail_pivot.add_child(tail_tip)
	var tseg2 := CapsuleMesh.new()
	tseg2.radius = 0.034
	tseg2.height = 0.30
	add_m.call(tail_tip, tseg2, silver_mat, Vector3(0.0, 0.110, 0.036), Vector3(18.0, 0.0, 0.0))
	add_m.call(tail_tip, make_sph.call(0.038), fur_mat, Vector3(0.0, 0.221, 0.072))

	if hl != visual_layers:
		for ch in head_node.find_children("*", "MeshInstance3D", true, false):
			(ch as MeshInstance3D).layers = hl

	return {
		"root": kroot,
		"body": body_node,
		"head": head_node,
		"tail": tail_pivot,
		"tail_tip": tail_tip,
		"arm_l": arm_l_pivot,
		"arm_r": arm_r_pivot,
		"leg_l": leg_l_pivot,
		"leg_r": leg_r_pivot,
		"ear_l": ear_l_pivot,
		"ear_r": ear_r_pivot,
		"eye_l": eye_l_node,
		"eye_r": eye_r_node,
		"bell": bow_pivot,
	}


func _apply_remote_skin(skin_id: String) -> void:
	if _remote_body_mat == null or _remote_visor_mat == null:
		return
	var is_puppy := (skin_id == "puppy")
	var is_kitty := (skin_id == "kitty")
	var is_animal := is_puppy or is_kitty
	if is_instance_valid(_remote_body_mesh):
		_remote_body_mesh.visible = not is_animal
	if is_instance_valid(_remote_shoulder_mesh):
		_remote_shoulder_mesh.visible = not is_animal
	if is_instance_valid(_remote_visor_mesh):
		_remote_visor_mesh.visible = not is_animal
	if not _remote_puppy_rig.is_empty():
		var proot: Node3D = _remote_puppy_rig.get("root")
		if is_instance_valid(proot):
			proot.visible = is_puppy
	if not _remote_kitty_rig.is_empty():
		var kroot: Node3D = _remote_kitty_rig.get("root")
		if is_instance_valid(kroot):
			kroot.visible = is_kitty
	var palette := {
		"amber": [Color("#25292e"), Color("#f3c376")],
		"cyan": [Color("#183238"), Color("#5ce6ff")],
		"crimson": [Color("#361b22"), Color("#ff5b73")],
		"emerald": [Color("#193426"), Color("#5df2a8")],
		"prism": [Color("#2b3342"), Color("#7be0ff")],
		"puppy": [Color("#e8a85c"), Color("#ffd15c")],
		"kitty": [Color("#e8e4f4"), Color("#ff8fd4")],
	}
	var cols: Array = palette.get(skin_id, palette["cyan"])
	_remote_body_mat.albedo_color = cols[0]
	_remote_body_mat.metallic = 0.72 if skin_id == "prism" else 0.55
	_remote_visor_mat.albedo_color = cols[1]
	_remote_visor_mat.emission = cols[1]
	if is_instance_valid(_remote_tag_lbl):
		_remote_tag_lbl.modulate = cols[1]
		if is_puppy:
			_remote_tag_lbl.text = "🐶 P2 · 小狗研究员" if is_host else "🐶 P1 · 小狗研究员"
		elif is_kitty:
			_remote_tag_lbl.text = "🐱 P2 · 猫猫研究员" if is_host else "🐱 P1 · 猫猫研究员"
		else:
			_remote_tag_lbl.text = "P2 · 光学搭档" if is_host else "P1 · 房主搭档"


func _spawn_remote_avatar() -> void:
	if chamber == null:
		return
	if is_instance_valid(remote_avatar):
		return
	var av := Node3D.new()
	av.name = "CoopPartnerAvatar"
	chamber.add_child(av)

	_remote_visual_root = Node3D.new()
	av.add_child(_remote_visual_root)

	# Stylized sci-fi optics lab partner body + glowing visor
	_remote_body_mat = StandardMaterial3D.new()
	_remote_body_mat.albedo_color = Color("#1e3438")
	_remote_body_mat.roughness = 0.42
	_remote_body_mat.metallic = 0.55
	_remote_body_mesh = MeshInstance3D.new()
	var caps := CapsuleMesh.new()
	caps.radius = 0.28
	caps.height = 1.48
	_remote_body_mesh.mesh = caps
	_remote_body_mesh.material_override = _remote_body_mat
	_remote_body_mesh.position = Vector3(0.0, 0.88, 0.0)
	_remote_visual_root.add_child(_remote_body_mesh)

	_remote_visor_mat = StandardMaterial3D.new()
	_remote_visor_mat.albedo_color = Color("#5ce6ff")
	_remote_visor_mat.emission_enabled = true
	_remote_visor_mat.emission = Color("#5ce6ff")
	_remote_visor_mat.emission_energy_multiplier = 1.85
	_remote_visor_mesh = MeshInstance3D.new()
	var vbox := BoxMesh.new()
	vbox.size = Vector3(0.36, 0.14, 0.16)
	_remote_visor_mesh.mesh = vbox
	_remote_visor_mesh.material_override = _remote_visor_mat
	_remote_visor_mesh.position = Vector3(0.0, 1.44, -0.22)
	_remote_visual_root.add_child(_remote_visor_mesh)

	# Shoulder rig + glowing floor halo so partner is unmistakable through glass & in top-down view
	_remote_shoulder_mesh = MeshInstance3D.new()
	var sh_box := BoxMesh.new()
	sh_box.size = Vector3(0.68, 0.22, 0.30)
	_remote_shoulder_mesh.mesh = sh_box
	_remote_shoulder_mesh.material_override = _remote_body_mat
	_remote_shoulder_mesh.position = Vector3(0.0, 1.18, 0.0)
	_remote_visual_root.add_child(_remote_shoulder_mesh)
	_remote_puppy_rig = build_puppy_rig(_remote_visual_root, 1)
	_remote_kitty_rig = build_kitty_rig(_remote_visual_root, 1)

	_remote_ring_mesh = MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.34
	rt.outer_radius = 0.42
	_remote_ring_mesh.mesh = rt
	_remote_ring_mesh.material_override = _remote_visor_mat
	_remote_ring_mesh.position = Vector3(0.0, 0.03, 0.0)
	av.add_child(_remote_ring_mesh)

	# Carrying indicator cube in front of hands
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("#ffcf4a")
	cmat.emission_enabled = true
	cmat.emission = Color("#ffcf4a")
	cmat.emission_energy_multiplier = 1.3
	_remote_carry_mesh = MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(0.24, 0.24, 0.24)
	_remote_carry_mesh.mesh = cbox
	_remote_carry_mesh.material_override = cmat
	_remote_carry_mesh.position = Vector3(0.0, 1.15, -0.58)
	_remote_carry_mesh.visible = false
	_remote_visual_root.add_child(_remote_carry_mesh)

	_remote_tag_lbl = Label3D.new()
	_remote_tag_lbl.text = "P2 · 光学搭档" if is_host else "P1 · 房主搭档"
	_remote_tag_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_remote_tag_lbl.font_size = 38
	_remote_tag_lbl.pixel_size = 0.0032
	_remote_tag_lbl.modulate = Color("#5ce6ff")
	_remote_tag_lbl.outline_size = 6
	_remote_tag_lbl.outline_modulate = Color("#081414")
	_remote_tag_lbl.position = Vector3(0.0, 1.98, 0.0)
	av.add_child(_remote_tag_lbl)

	_remote_emote_lbl = Label3D.new()
	_remote_emote_lbl.text = ""
	_remote_emote_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_remote_emote_lbl.font_size = 46
	_remote_emote_lbl.pixel_size = 0.0036
	_remote_emote_lbl.outline_size = 8
	_remote_emote_lbl.outline_modulate = Color("#081414")
	_remote_emote_lbl.position = Vector3(0.0, 2.35, 0.0)
	_remote_emote_lbl.hide()
	av.add_child(_remote_emote_lbl)

	remote_avatar = av
	_apply_remote_skin(remote_skin)


func _despawn_remote_avatar() -> void:
	if is_instance_valid(remote_avatar):
		remote_avatar.queue_free()
	remote_avatar = null
	_remote_visual_root = null
	_remote_body_mesh = null
	_remote_shoulder_mesh = null
	_remote_visor_mesh = null
	_remote_puppy_rig = {}
	_remote_kitty_rig = {}
	_remote_ring_mesh = null
	_remote_tag_lbl = null
	_remote_emote_lbl = null
	_remote_carry_mesh = null


func _show_ping_at(world_pos: Vector3) -> void:
	if chamber == null:
		return
	if not is_instance_valid(_ping_node):
		_ping_node = Node3D.new()
		_ping_node.name = "CoopPingBeacon"
		chamber.add_child(_ping_node)
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color("#ffcf4a")
		pmat.emission_enabled = true
		pmat.emission = Color("#ffcf4a")
		pmat.emission_energy_multiplier = 2.0
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.22
		tm.outer_radius = 0.28
		ring.mesh = tm
		ring.material_override = pmat
		_ping_node.add_child(ring)
		var spire := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.015
		cm.bottom_radius = 0.045
		cm.height = 1.6
		spire.mesh = cm
		spire.material_override = pmat
		spire.position = Vector3(0.0, 0.8, 0.0)
		_ping_node.add_child(spire)
	_ping_node.global_position = Vector3(world_pos.x, 0.12, world_pos.z)
	_ping_node.show()
	_ping_timer = 4.5
