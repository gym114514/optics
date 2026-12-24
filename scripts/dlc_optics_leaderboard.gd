extends Node
## Global Minimal-Component Solution Leaderboard + BiliToy Cloud Storage Client
## Supports:
## 1) Official Bilibili Toy (bilitoy) Web JS SDK (`window.toy` via `window.__opticsToyBridge`)
##    - Boards 1..5:
##      * board 1: Overall 7-Workshop Minimalist Master Board (score = cleared_ws * 1000 + (1000 - total_used))
##      * board 2: 19 · 自由圣殿 (ws_geo_03_free_sanctum) -> score = 1000 - used
##      * board 3: 32 · 高能合束腔 (ws_pol_01_high_merge)  -> score = 1000 - used
##      * board 4: 33 · 磁光雷达站 (ws_pol_02_magneto_radar) -> score = 1000 - used
##      * board 5: 35 · 偏振自由圣殿 (ws_pol_04_pol_free_sanctum) -> score = 1000 - used
##    - Cloud Storage: `toy.getCloudStorage()` / `toy.setCloudStorage(items)` (each value <= 1024 bytes)
## 2) Universal HTTPS REST JSON API (Cloudflare Worker / Supabase / self-hosted, works on Web & Desktop)
## 3) Local persistent cache + personal best fallback (works offline immediately)

signal leaderboard_updated(chamber_id: String, board: Dictionary)
signal submit_finished(chamber_id: String, ok: bool, message: String)
signal cloud_storage_loaded(items: Dictionary)

const WORKSHOP_INDICES: Array[int] = [16, 17, 18, 31, 32, 33, 34]
const BILITOY_BOARD_MAP := {
	"__overall__": 1,
	"ws_geo_03_free_sanctum": 2,
	"ws_pol_01_high_merge": 3,
	"ws_pol_02_magneto_radar": 4,
	"ws_pol_04_pol_free_sanctum": 5,
}
const CACHE_PATH := "user://optics_leaderboard_cache.json"
const PROFILE_PATH := "user://optics_leaderboard_profile.json"
const DEFAULT_API_URL := ""
const SUBMIT_COOLDOWN_MS := 2500
const CLOUD_SAVE_COOLDOWN_MS := 2500

var player_id: String = ""
var player_name: String = ""
var api_url: String = DEFAULT_API_URL
var cache: Dictionary = {} # chamber_id -> { "world_best": int, "total_players": int, "top": Array, "fetched_at": int }

var _last_submit_ms: int = 0
var _last_cloud_save_ms: int = 0
var _pending_cloud_items: Dictionary = {}
var _poll_accum: float = 0.0
var _active_fetch_reqs: Dictionary = {} # chamber_id -> HTTPRequest
var _active_submit_req: HTTPRequest = null
var _pending_board_meta: Dictionary = {} # cid -> { "local_best": int, "local_code": String, "par": int }


func _ready() -> void:
	_load_profile()
	_load_cache()


func _process(delta: float) -> void:
	if not OS.has_feature("web"):
		return
	if not _pending_cloud_items.is_empty():
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_cloud_save_ms >= CLOUD_SAVE_COOLDOWN_MS:
			var items := _pending_cloud_items.duplicate()
			_pending_cloud_items.clear()
			_flush_cloud_save(items)
	_poll_accum += delta
	if _poll_accum < 0.30:
		return
	_poll_accum = 0.0
	if not has_bilitoy_sdk():
		return
	var raw = JavaScriptBridge.eval("window.__opticsToyBridge ? window.__opticsToyBridge.poll() : ''", true)
	if not (raw is String) or raw.is_empty():
		return
	var events = JSON.parse_string(raw)
	if not (events is Array):
		return
	for ev in events:
		if ev is Dictionary:
			_handle_bilitoy_event(ev)


func _handle_bilitoy_event(ev: Dictionary) -> void:
	var t := String(ev.get("t", ""))
	if t == "cloud_loaded":
		if bool(ev.get("ok", false)) and ev.get("data") is Dictionary:
			cloud_storage_loaded.emit(ev["data"])
	elif t == "score_submitted":
		var cid := String(ev.get("cid", ""))
		if bool(ev.get("ok", false)):
			if cid != "__overall__":
				submit_finished.emit(cid, true, "★ 已上传至 BiliToy 官方全服排行榜！")
		else:
			var err := String(ev.get("err", ""))
			if cid != "__overall__" and not err.contains("not_logged_in"):
				submit_finished.emit(cid, false, "已保存本地纪录（BiliToy 榜单暂未写入：%s）" % err)
	elif t == "board_loaded":
		var cid := String(ev.get("cid", ""))
		var board_num := int(ev.get("board", 1))
		var meta: Dictionary = _pending_board_meta.get(cid, {})
		var local_best := int(meta.get("local_best", 0))
		var local_code := String(meta.get("local_code", ""))
		var par := int(meta.get("par", 0))
		if bool(ev.get("ok", false)):
			var raw_list: Array = ev.get("list", []) if ev.get("list") is Array else []
			var parsed_top: Array = []
			for item in raw_list:
				if not (item is Dictionary):
					continue
				var sc := int(item.get("score", 0))
				var note := String(item.get("scoreNote", ""))
				var nick := String(item.get("nickname", "B站研究员"))
				var used_val := maxi(1, 1000 - sc) if board_num >= 2 else sc
				var extracted_code := ""
				var code_pos := note.find("OPTICS_")
				if code_pos >= 0:
					extracted_code = note.substr(code_pos).strip_edges()
				parsed_top.append({
					"player_id": "bili_%d_%s" % [int(item.get("rank", 0)), nick],
					"name": nick,
					"used": used_val,
					"note": note,
					"code": extracted_code,
					"rank": int(item.get("rank", 0)),
				})
			var wb := par
			if parsed_top.size() > 0 and board_num >= 2:
				wb = mini(wb, int(parsed_top[0].get("used", par)))
			var mine: Dictionary = ev.get("mine", {}) if ev.get("mine") is Dictionary else {}
			var self_rank := int(mine.get("rank", 0)) if bool(mine.get("ranked", false)) else 0
			cache[cid] = {
				"world_best": wb,
				"total_players": int(ev.get("total", parsed_top.size())),
				"self_rank": self_rank,
				"top": parsed_top,
				"fetched_at": int(Time.get_unix_time_from_system()),
			}
			_save_cache()
		leaderboard_updated.emit(cid, get_merged_board(cid, local_best, local_code, par))


func _load_profile() -> void:
	if FileAccess.file_exists(PROFILE_PATH):
		var f := FileAccess.open(PROFILE_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				player_id = String(parsed.get("player_id", ""))
				player_name = String(parsed.get("player_name", ""))
				var saved_url := String(parsed.get("api_url", "")).strip_edges()
				if not saved_url.is_empty():
					api_url = saved_url
	if player_id.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		player_id = "op_%08x%08x" % [rng.randi(), rng.randi()]
	if player_name.is_empty():
		var suffix := player_id.right(4).to_upper()
		player_name = "光学研究员_%s" % suffix
	_save_profile()


func _save_profile() -> void:
	var f := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"player_id": player_id,
			"player_name": player_name,
			"api_url": api_url,
		}))


func set_player_name(new_name: String) -> void:
	var cleaned := new_name.strip_edges().substr(0, 18)
	if cleaned.is_empty():
		return
	player_name = cleaned
	_save_profile()


func set_api_url(new_url: String) -> void:
	var cleaned := new_url.strip_edges().trim_suffix("/")
	api_url = cleaned
	_save_profile()


func _load_cache() -> void:
	if not FileAccess.file_exists(CACHE_PATH):
		return
	var f := FileAccess.open(CACHE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		cache = parsed


func _save_cache() -> void:
	var f := FileAccess.open(CACHE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(cache))


func has_bilitoy_sdk() -> bool:
	if not OS.has_feature("web"):
		return false
	if not Engine.has_singleton("JavaScriptBridge"):
		return false
	var res = JavaScriptBridge.eval("typeof window !== 'undefined' && window.__opticsToyBridge && window.__opticsToyBridge.isReady()", true)
	return bool(res)


func get_backend_mode_label() -> String:
	if has_bilitoy_sdk():
		return "🌐 BiliToy 官方全服排行榜 + 云存档已连接（19/32/33/35 独立榜 + 7工坊总榜）"
	if not api_url.is_empty():
		return "🌐 云端全服榜单已连接"
	return "📦 本地纪录模式（上传 BiliToy 后自动启用官方全服榜与云存档，或填写自建 API）"


func request_cloud_load() -> void:
	if not has_bilitoy_sdk():
		return
	JavaScriptBridge.eval("window.__opticsToyBridge.loadCloud()", true)


func request_cloud_save(items: Dictionary) -> void:
	if not has_bilitoy_sdk() or items.is_empty():
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_cloud_save_ms < CLOUD_SAVE_COOLDOWN_MS:
		_pending_cloud_items = items.duplicate()
		return
	_flush_cloud_save(items)


func _flush_cloud_save(items: Dictionary) -> void:
	if not has_bilitoy_sdk():
		return
	_last_cloud_save_ms = Time.get_ticks_msec()
	var json_str := JSON.stringify(items)
	var js := "window.__opticsToyBridge.saveCloud(%s)" % JSON.stringify(json_str)
	JavaScriptBridge.eval(js, true)


func submit_overall_workshop_score(cleared_ws: int, total_used: int, masters: int) -> void:
	if cleared_ws <= 0 or not has_bilitoy_sdk():
		return
	var score := cleared_ws * 1000 + maxi(0, 1000 - total_used)
	var note := "通关 %d/7 工坊 · 共用 %d 件 (极简大师 %d 枚)" % [cleared_ws, total_used, masters]
	var js := "window.__opticsToyBridge.submitScore(1, %d, %s, '__overall__')" % [score, JSON.stringify(note)]
	JavaScriptBridge.eval(js, true)


func get_world_best(chamber_id: String, local_best: int, par: int) -> int:
	var best := 999
	if local_best > 0:
		best = mini(best, local_best)
	var entry: Dictionary = cache.get(chamber_id, {})
	if entry.has("world_best") and int(entry["world_best"]) > 0:
		best = mini(best, int(entry["world_best"]))
	var top: Array = entry.get("top", [])
	for row in top:
		if row is Dictionary and int(row.get("used", 999)) > 0:
			best = mini(best, int(row["used"]))
	if best == 999:
		return par
	return best


func get_merged_board(chamber_id: String, local_best: int, local_code: String, par: int) -> Dictionary:
	var raw: Dictionary = cache.get(chamber_id, {})
	var merged: Array = []
	var seen_self := false
	for row in raw.get("top", []):
		if not (row is Dictionary):
			continue
		var r: Dictionary = row.duplicate()
		if String(r.get("player_id", "")) == player_id:
			seen_self = true
			if local_best > 0 and local_best < int(r.get("used", 999)):
				r["used"] = local_best
				r["code"] = local_code
				r["name"] = player_name
			r["is_self"] = true
		merged.append(r)
	if not seen_self and local_best > 0 and not has_bilitoy_sdk():
		merged.append({
			"player_id": player_id,
			"name": player_name,
			"used": local_best,
			"code": local_code,
			"ts": int(Time.get_unix_time_from_system()),
			"is_self": true,
		})
	merged.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ua := int(a.get("used", 999))
		var ub := int(b.get("used", 999))
		if ua != ub:
			return ua < ub
		return int(a.get("rank", 9999)) < int(b.get("rank", 9999))
	)
	var wb := par
	if merged.size() > 0:
		wb = mini(wb, int(merged[0].get("used", par)))
	if raw.has("world_best") and int(raw["world_best"]) > 0:
		wb = mini(wb, int(raw["world_best"]))
	var self_rank := int(raw.get("self_rank", 0))
	if self_rank <= 0:
		for i in merged.size():
			if bool(merged[i].get("is_self", false)) or String(merged[i].get("player_id", "")) == player_id:
				self_rank = i + 1
				break
	var total_p := maxi(merged.size(), int(raw.get("total_players", merged.size())))
	return {
		"chamber_id": chamber_id,
		"par": par,
		"world_best": wb,
		"total_players": total_p,
		"self_rank": self_rank,
		"top": merged,
		"online": has_bilitoy_sdk() or (not api_url.is_empty()),
	}


func fetch_board(chamber_id: String, local_best: int = 0, local_code: String = "", par: int = 0) -> void:
	# 1) Official BiliToy JS SDK (`toy.getRankInfo` / `toy.getRankList` + `toy.getMyRank`)
	if has_bilitoy_sdk() and BILITOY_BOARD_MAP.has(chamber_id):
		var bnum: int = int(BILITOY_BOARD_MAP[chamber_id])
		_pending_board_meta[chamber_id] = {"local_best": local_best, "local_code": local_code, "par": par}
		var js := "window.__opticsToyBridge.fetchBoard(%d, %s, 25)" % [bnum, JSON.stringify(chamber_id)]
		JavaScriptBridge.eval(js, true)
		return

	# 2) Universal REST JSON API
	if not api_url.is_empty():
		if _active_fetch_reqs.has(chamber_id) and is_instance_valid(_active_fetch_reqs[chamber_id]):
			return
		var req := HTTPRequest.new()
		req.timeout = 8.0
		add_child(req)
		_active_fetch_reqs[chamber_id] = req
		req.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			_active_fetch_reqs.erase(chamber_id)
			req.queue_free()
			if result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300:
				var parsed = JSON.parse_string(body.get_string_from_utf8())
				if parsed is Dictionary:
					cache[chamber_id] = {
						"world_best": int(parsed.get("world_best", par)),
						"total_players": int(parsed.get("total_players", 0)),
						"top": parsed.get("top", []),
						"fetched_at": int(Time.get_unix_time_from_system()),
					}
					_save_cache()
			leaderboard_updated.emit(chamber_id, get_merged_board(chamber_id, local_best, local_code, par))
		)
		var url := "%s/v1/leaderboard?chamber_id=%s&limit=25" % [api_url, chamber_id.uri_encode()]
		var err := req.request(url, ["Accept: application/json"], HTTPClient.METHOD_GET)
		if err != OK:
			_active_fetch_reqs.erase(chamber_id)
			req.queue_free()
			leaderboard_updated.emit(chamber_id, get_merged_board(chamber_id, local_best, local_code, par))
		return

	# 3) Local cache fallback
	leaderboard_updated.emit(chamber_id, get_merged_board(chamber_id, local_best, local_code, par))


func submit_record(chamber_id: String, used: int, par: int, share_code: String) -> void:
	if used <= 0:
		return
	var entry: Dictionary = cache.get(chamber_id, {"world_best": par, "total_players": 0, "top": []})
	var top: Array = entry.get("top", []).duplicate()
	var updated := false
	for i in top.size():
		if top[i] is Dictionary and String(top[i].get("player_id", "")) == player_id:
			if used <= int(top[i].get("used", 999)):
				top[i]["used"] = used
				top[i]["code"] = share_code
				top[i]["name"] = player_name
				top[i]["ts"] = int(Time.get_unix_time_from_system())
			updated = true
			break
	if not updated:
		top.append({
			"player_id": player_id,
			"name": player_name,
			"used": used,
			"code": share_code,
			"ts": int(Time.get_unix_time_from_system()),
		})
	entry["top"] = top
	entry["world_best"] = mini(int(entry.get("world_best", par)), used)
	entry["total_players"] = maxi(int(entry.get("total_players", 0)), top.size())
	cache[chamber_id] = entry
	_save_cache()

	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_submit_ms < SUBMIT_COOLDOWN_MS:
		submit_finished.emit(chamber_id, true, "已记录本地最佳（云端防刷冷却中）")
		return
	_last_submit_ms = now_ms

	# 1) Official BiliToy JS SDK (`toy.submitScore`: higher score is better -> 1000 - used)
	if has_bilitoy_sdk():
		if BILITOY_BOARD_MAP.has(chamber_id):
			var bnum: int = int(BILITOY_BOARD_MAP[chamber_id])
			var score_int := maxi(1, 1000 - used)
			var note := "仅用 %d 件" % used
			if not share_code.is_empty() and (note.length() + share_code.length() + 3) <= 198:
				note = "%s | %s" % [note, share_code]
			var js := "window.__opticsToyBridge.submitScore(%d, %d, %s, %s)" % [bnum, score_int, JSON.stringify(note), JSON.stringify(chamber_id)]
			JavaScriptBridge.eval(js, true)
		else:
			submit_finished.emit(chamber_id, true, "已记录本地最佳并同步至 BiliToy 7工坊总榜（%d 件）" % used)
		return

	# 2) Universal REST JSON API
	if not api_url.is_empty():
		if is_instance_valid(_active_submit_req):
			_active_submit_req.queue_free()
		_active_submit_req = HTTPRequest.new()
		_active_submit_req.timeout = 8.0
		add_child(_active_submit_req)
		var req := _active_submit_req
		req.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
			req.queue_free()
			if result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300:
				var parsed = JSON.parse_string(body.get_string_from_utf8())
				if parsed is Dictionary and parsed.has("top"):
					cache[chamber_id] = {
						"world_best": int(parsed.get("world_best", used)),
						"total_players": int(parsed.get("total_players", 0)),
						"top": parsed.get("top", []),
						"fetched_at": int(Time.get_unix_time_from_system()),
					}
					_save_cache()
				submit_finished.emit(chamber_id, true, "★ 已上传全服排行榜（%d 件）" % used)
				leaderboard_updated.emit(chamber_id, get_merged_board(chamber_id, used, share_code, par))
			else:
				submit_finished.emit(chamber_id, false, "已保存本地最佳（全服上传暂未连通）")
		)
		var payload := JSON.stringify({
			"chamber_id": chamber_id,
			"player_id": player_id,
			"name": player_name,
			"used": used,
			"par": par,
			"code": share_code,
		})
		var err := req.request(
			"%s/v1/submit" % api_url,
			["Content-Type: application/json", "Accept: application/json"],
			HTTPClient.METHOD_POST,
			payload
		)
		if err != OK:
			req.queue_free()
			submit_finished.emit(chamber_id, false, "已保存本地最佳（网络请求未发送）")
		return

	submit_finished.emit(chamber_id, true, "已记录本地最佳（%d 件）" % used)
