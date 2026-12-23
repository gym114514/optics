extends Node
## Global Minimal-Component Solution Leaderboard Client
## Supports:
## 1) Bilibili Toy (bilitoy) Web JS SDK bridge (when running inside Bilitoy container)
## 2) Universal HTTPS REST JSON API (Cloudflare Worker / Supabase / self-hosted, works on Web & Desktop)
## 3) Local persistent cache + personal best fallback (works offline immediately)

signal leaderboard_updated(chamber_id: String, board: Dictionary)
signal submit_finished(chamber_id: String, ok: bool, message: String)

const WORKSHOP_INDICES: Array[int] = [16, 17, 18, 31, 32, 33, 34]
const CACHE_PATH := "user://optics_leaderboard_cache.json"
const PROFILE_PATH := "user://optics_leaderboard_profile.json"
## Set your deployed Cloudflare Worker / REST endpoint here before release (e.g. "https://optics-lb.yourname.workers.dev")
const DEFAULT_API_URL := ""
const SUBMIT_COOLDOWN_MS := 2500

var player_id: String = ""
var player_name: String = ""
var api_url: String = DEFAULT_API_URL
var cache: Dictionary = {} # chamber_id -> { "world_best": int, "total_players": int, "top": Array, "fetched_at": int }

var _last_submit_ms: int = 0
var _active_fetch_reqs: Dictionary = {} # chamber_id -> HTTPRequest
var _active_submit_req: HTTPRequest = null


func _ready() -> void:
	_load_profile()
	_load_cache()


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
	var res = JavaScriptBridge.eval("typeof window !== 'undefined' && (typeof window.biliToyLeaderboard !== 'undefined' || typeof window.biliToy !== 'undefined')", true)
	return bool(res)


func get_backend_mode_label() -> String:
	if has_bilitoy_sdk():
		return "🌐 Bilitoy 全服榜单已连接"
	if not api_url.is_empty():
		return "🌐 云端全服榜单已连接"
	return "📦 本地纪录模式（可配置全服云端 API 或接入 Bilitoy SDK）"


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
	if not seen_self and local_best > 0:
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
		return int(a.get("ts", 0)) < int(b.get("ts", 0))
	)
	var wb := par
	if merged.size() > 0:
		wb = mini(wb, int(merged[0].get("used", par)))
	if raw.has("world_best") and int(raw["world_best"]) > 0:
		wb = mini(wb, int(raw["world_best"]))
	var self_rank := 0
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
	# 1) Bilitoy Web JS SDK hook (if present)
	if has_bilitoy_sdk():
		var js := "(function(){ try { if (window.biliToyLeaderboard && window.biliToyLeaderboard.getCached) { return JSON.stringify(window.biliToyLeaderboard.getCached('%s') || {}); } } catch(e) {} return ''; })()" % chamber_id
		var raw_str = JavaScriptBridge.eval(js, true)
		if raw_str is String and not raw_str.is_empty():
			var parsed = JSON.parse_string(raw_str)
			if parsed is Dictionary and parsed.has("top"):
				cache[chamber_id] = parsed
				_save_cache()
				leaderboard_updated.emit(chamber_id, get_merged_board(chamber_id, local_best, local_code, par))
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
	# Always update local cache immediately so UI reflects the new best right away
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

	# Throttle remote writes (respects Bilitoy 50 QPS & avoids spam)
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_submit_ms < SUBMIT_COOLDOWN_MS:
		submit_finished.emit(chamber_id, true, "已记录本地最佳（云端防刷冷却中）")
		return
	_last_submit_ms = now_ms

	# 1) Bilitoy JS SDK hook (encodes fewer-is-better as Float32: 1000 - used)
	if has_bilitoy_sdk():
		var score_f32 := float(maxi(1, 1000 - used))
		var safe_name := player_name.replace("'", "")
		var js := "(function(){ try { if (window.biliToyLeaderboard && window.biliToyLeaderboard.submit) { window.biliToyLeaderboard.submit('%s', %s, '%s', '%s'); return true; } } catch(e) {} return false; })()" % [chamber_id, str(score_f32), safe_name, share_code.replace("'", "")]
		JavaScriptBridge.eval(js, true)
		submit_finished.emit(chamber_id, true, "已同步至 Bilitoy 全服榜单（%d 件）" % used)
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
