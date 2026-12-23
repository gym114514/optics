extends SceneTree
## Headless Text-Native Optics CLI (纯文本无损观测 / 盲玩 / 防逃课验题引擎)
## Usage:
##   Godot_console --headless --path optics_dlc_prototype --script res://tools/optics_text_cli.gd -- --id <chamber_id> [--actions "cmd1;cmd2"] [--audit] [--json]
##   Godot_console --headless --path optics_dlc_prototype --script res://tools/optics_text_cli.gd -- --code "OPTICS_MAP_v1:..." [--actions "..."] [--audit]

func _init() -> void:
	call_deferred("_run")


func _parse_args() -> Dictionary:
	var raw := OS.get_cmdline_user_args()
	var opts := {
		"id": "",
		"code": "",
		"file": "",
		"actions": "",
		"out": "",
		"list": "",
		"help": false,
		"verify_all": false,
		"verify_custom": false,
		"export_code": false,
		"decode": false,
		"audit": false,
		"json": false,
	}
	var i := 0
	while i < raw.size():
		var a := raw[i]
		if a == "--help" or a == "-h":
			opts["help"] = true
			i += 1
		elif a == "--list":
			if i + 1 < raw.size() and not raw[i + 1].begins_with("-"):
				opts["list"] = raw[i + 1].to_lower()
				i += 2
			else:
				opts["list"] = "all"
				i += 1
		elif a == "--verify-all":
			opts["verify_all"] = true
			i += 1
		elif a == "--verify-custom":
			opts["verify_custom"] = true
			i += 1
		elif a == "--export-code":
			opts["export_code"] = true
			i += 1
		elif a == "--decode":
			opts["decode"] = true
			i += 1
		elif a == "--id" and i + 1 < raw.size():
			opts["id"] = raw[i + 1]
			i += 2
		elif a == "--code" and i + 1 < raw.size():
			opts["code"] = raw[i + 1]
			i += 2
		elif a == "--file" and i + 1 < raw.size():
			opts["file"] = raw[i + 1]
			i += 2
		elif a == "--actions" and i + 1 < raw.size():
			opts["actions"] = raw[i + 1]
			i += 2
		elif a == "--out" and i + 1 < raw.size():
			opts["out"] = raw[i + 1]
			i += 2
		elif a == "--audit":
			opts["audit"] = true
			i += 1
		elif a == "--json":
			opts["json"] = true
			i += 1
		else:
			i += 1
	return opts


func _trace(inst: Node) -> Variant:
	var rays: Array[DlcOpticsSolver.RayPacket] = []
	for em in inst.emitters:
		var origin_node: Node3D = em["origin_node"]
		var dir: Vector3 = em["dir"]
		if bool(em.get("dynamic", false)):
			dir = origin_node.global_transform.basis.z.normalized()
		rays.append(DlcOpticsSolver.RayPacket.new(
			origin_node.global_position,
			dir,
			em.get("spectrum", Vector3.ONE),
			1.0,
			0,
			float(em.get("radius", 0.018)),
			float(em.get("divergence", 0.0))
		))
	var excl: Array[RID] = [inst.player.get_rid()]
	return DlcOpticsSolver.trace(inst.get_world_3d().direct_space_state, rays, inst.surfaces, excl, inst.coherent_mode)


func _load_target(inst: Node, opts: Dictionary) -> Dictionary:
	var info := {"kind": "unknown", "label": "", "index": -1}
	var code := String(opts["code"])
	var fpath := String(opts["file"])
	if not fpath.is_empty():
		var resolved := fpath
		if not FileAccess.file_exists(resolved):
			var try_res := ProjectSettings.globalize_path("res://").path_join(fpath)
			if FileAccess.file_exists(try_res):
				resolved = try_res
		if FileAccess.file_exists(resolved):
			code = FileAccess.open(resolved, FileAccess.READ).get_as_text().strip_edges()
			if code.begins_with("{"):
				var res_lv: Dictionary = inst.load_local_level_json(resolved, true)
				return {"kind": "custom_json", "label": "%s [%s]" % [inst.sandbox_level_title, inst.sandbox_level_id], "index": -1, "msg": String(res_lv.get("msg", ""))}
	if not code.is_empty():
		if code.begins_with("OPTICS_MAP_v1:"):
			var msg: String = inst.import_sandbox_map_code(code)
			return {"kind": "sandbox", "label": "Sandbox Custom Map (%s)" % msg, "index": -1}
		elif code.begins_with("OPTICS1:"):
			var msg: String = inst.import_share_code(code)
			return {"kind": "share_solution", "label": "%s (%s)" % [inst.CHAMBER_TITLES[inst.current_chamber], msg], "index": inst.current_chamber}
		else:
			return {"kind": "unknown", "label": "无效分享码格式（需以 OPTICS1: 或 OPTICS_MAP_v1: 开头）", "index": -1}

	var cid := String(opts["id"])
	if cid.is_empty():
		cid = "geo_01_bounce"
	if cid == "sandbox" or cid == "sandbox_empty":
		inst._load_sandbox(false)
		return {"kind": "sandbox", "label": "Sandbox Lab (Blank)", "index": -1}
	if cid == "sandbox_starter":
		inst._load_sandbox(true)
		return {"kind": "sandbox", "label": "Sandbox Lab (Starter)", "index": -1}
	if cid.begins_with("coop_"):
		var cidx := clampi(int(cid.substr(5)) - 1, 0, inst.CoopChambers.COOP_TITLES.size() - 1)
		inst._load_coop_chamber(cidx)
		return {"kind": "coop", "label": inst.CoopChambers.COOP_TITLES[cidx], "index": cidx}
	for ti in range(inst.TestChambers.get_count()):
		var tm: Dictionary = inst.TestChambers.get_test_info(ti)
		if String(tm["id"]) == cid:
			inst._load_test_chamber(ti)
			return {"kind": "test", "label": String(tm["title"]), "index": ti}
	var idx: int = inst.Catalog.find_chamber_index(cid)
	if idx >= 0:
		inst._load_chamber(idx)
		return {"kind": "campaign", "label": inst.CHAMBER_TITLES[idx], "index": idx}
	inst._load_chamber(0)
	return {"kind": "campaign", "label": inst.CHAMBER_TITLES[0], "index": 0}


func _apply_actions(inst: Node, actions_str: String, log_lines: Array[String]) -> void:
	if actions_str.strip_edges().is_empty():
		return
	var cmds := actions_str.split(";", false)
	for raw_cmd in cmds:
		var parts := raw_cmd.strip_edges().split(" ", false)
		if parts.is_empty():
			continue
		var op := parts[0].to_lower()
		if op == "solve":
			if inst.test_chamber_mode:
				_apply_dict_solution(inst, inst.TestChambers.get_solution_data(inst.current_test_chamber))
			elif not inst.sandbox_mode and not inst.coop_chamber_mode:
				inst._apply_current_solution()
			log_lines.append("[ACT] solve -> applied reference solution")
		elif op == "step" and parts.size() >= 3:
			var id := parts[1]
			var d := int(parts[2])
			inst._adjust_control(id, d)
			# Snap tween immediately in headless CLI!
			if inst.controls.has(id):
				var c: Dictionary = inst.controls[id]
				var tw: Tween = c.get("tween")
				if tw != null and tw.is_running():
					tw.kill()
				if c["type"] == "turntable":
					(c["node"] as Node3D).rotation_degrees.y = float(c["angle"])
				elif c["type"] == "rail":
					(c["node"] as Node3D).position = (c["origin"] as Vector3) + (c["axis"] as Vector3) * float(c["offset"])
			log_lines.append("[ACT] step %s %+d" % [id, d])
		elif op == "room" and parts.size() >= 3 and inst.sandbox_mode:
			inst._on_sandbox_room_changed("room_w", float(parts[1]))
			inst._on_sandbox_room_changed("room_d", float(parts[2]))
			if parts.size() >= 4:
				inst._on_sandbox_room_changed("door_x", float(parts[3]))
			log_lines.append("[ACT] room %.1fm x %.1fm door_x=%.1f" % [inst.sandbox_room_w, inst.sandbox_room_d, inst.sandbox_door_x])
		elif op == "coherent" and parts.size() >= 2:
			inst.coherent_mode = (parts[1].to_lower() == "true" or parts[1] == "1")
			log_lines.append("[ACT] coherent=%s" % str(inst.coherent_mode))
		elif op == "spawn" and parts.size() >= 4 and inst.sandbox_mode:
			var kind := parts[1]
			var sx := float(parts[2])
			var sz := float(parts[3])
			var sa := float(parts[4]) if (parts.size() >= 5 and parts[4].is_valid_float()) else 0.0
			var extra: Dictionary = {}
			var start_kv := 5 if (parts.size() >= 5 and parts[4].is_valid_float()) else 4
			for pi in range(start_kv, parts.size()):
				var kv := parts[pi].split("=", false, 1)
				if kv.size() == 2:
					var k := kv[0]
					var v := kv[1]
					if v.to_lower() == "true" or v.to_lower() == "false":
						extra[k] = (v.to_lower() == "true")
					elif v.is_valid_float():
						extra[k] = float(v)
					else:
						extra[k] = v
			var new_id: String = inst._sandbox_spawn(kind, Vector3(sx, inst.OPTIC_Y, sz), sa, extra, true)
			log_lines.append("[ACT] spawn %s -> %s @ (%.2f, %.2f) a=%.1f" % [kind, new_id, sx, sz, sa])
		elif op == "delete" and parts.size() >= 2 and inst.sandbox_mode:
			inst._on_sandbox_delete(parts[1])
			log_lines.append("[ACT] delete %s" % parts[1])
		elif op == "set" and parts.size() >= 3:
			var id := parts[1]
			var kv := parts[2].split("=", false, 1)
			if kv.size() == 2 and inst.controls.has(id):
				var prop := kv[0]
				var vstr := kv[1]
				if inst.sandbox_mode and prop in ["lock_mode", "color_key", "rec_mode", "req_pol", "min_i", "wall_mount", "snap_wall", "wall_w", "wall_h", "wall_d", "shift_deg"]:
					var pval: Variant = vstr
					if vstr.to_lower() == "true" or vstr.to_lower() == "false":
						pval = (vstr.to_lower() == "true")
					elif vstr.is_valid_float():
						pval = float(vstr)
					inst._on_sandbox_prop_changed(id, prop, pval)
				else:
					var entry: Dictionary = {}
					if prop == "angle":
						entry = {"angle": float(vstr), "rot_y": float(vstr)}
					elif prop in ["axis", "offset", "flip"]:
						entry[prop] = float(vstr)
					elif prop == "enabled":
						entry["enabled"] = (vstr.to_lower() == "true" or vstr == "1")
					else:
						entry[prop] = vstr
					inst._coop_apply_remote_control(id, entry)
				log_lines.append("[ACT] set %s %s=%s" % [id, prop, vstr])
		elif op == "move" and parts.size() >= 4:
			var id := parts[1]
			var tx := float(parts[2])
			var tz := float(parts[3])
			if inst.controls.has(id):
				var node: Node3D = inst.controls[id]["node"]
				var resolved: Vector3 = inst._resolve_portable_drag_pos(node.position, Vector3(tx, inst.OPTIC_Y, tz))
				node.position = resolved
				log_lines.append("[ACT] move %s -> (%.2f, %.2f)" % [id, resolved.x, resolved.z])
		elif op == "place_on_ray" and parts.size() >= 4:
			var id := parts[1]
			var ridx := int(parts[2])
			var dist := float(parts[3])
			var res = _trace(inst)
			if inst.controls.has(id) and ridx >= 0 and ridx < res.segments.size():
				var seg = res.segments[ridx]
				var dir: Vector3 = (seg.end - seg.start).normalized()
				var target: Vector3 = (seg.start as Vector3) + dir * dist
				var node: Node3D = inst.controls[id]["node"]
				var resolved: Vector3 = inst._resolve_portable_drag_pos(node.position, Vector3(target.x, inst.OPTIC_Y, target.z))
				node.position = resolved
				log_lines.append("[ACT] place_on_ray %s seg#%d @ %.2fm -> (%.2f, %.2f)" % [id, ridx, dist, resolved.x, resolved.z])
		elif (op == "stow" or op == "unstow") and parts.size() >= 2:
			var id := parts[1]
			if inst.controls.has(id):
				if op == "stow":
					inst._stow_portable(id)
				else:
					inst._coop_apply_remote_control(id, {"stowed": false})
				log_lines.append("[ACT] %s %s" % [op, id])


func _apply_dict_solution(inst: Node, sol: Dictionary) -> void:
	for cid in sol.keys():
		if not inst.controls.has(cid):
			continue
		var ctrl: Dictionary = inst.controls[cid]
		var val: Variant = sol[cid]
		var snap: Dictionary = {}
		match String(ctrl.get("type", "")):
			"turntable":
				if val is Dictionary:
					snap = val
					if snap.has("angle"):
						snap["rot_y"] = float(snap["angle"])
				else:
					snap = {"angle": float(val), "rot_y": float(val)}
			"filter":
				snap = {"key": str(val)}
			"prism":
				var pd: Dictionary = val
				snap = {"offset": float(pd["offset"]), "flip": float(pd["flip"])}
			"hwp", "polarizer":
				snap = {"axis": float(val)}
			"faraday", "phase_plate":
				snap = {"enabled": bool(val)}
		inst._coop_apply_remote_control(str(cid), snap)


func _render_ascii(inst: Node, res: Variant) -> String:
	var hw: float = maxf(4.0, inst.room_half_w)
	var hd: float = maxf(4.0, inst.room_half_d)
	var cell := 0.5
	var cols := int(round((hw * 2.0) / cell)) + 2
	var rows := int(round((hd * 2.0) / cell)) + 2
	var grid: Array = []
	for r in range(rows):
		var line: PackedStringArray = []
		for c in range(cols):
			if r == 0 or r == rows - 1 or c == 0 or c == cols - 1:
				line.append("#")
			else:
				line.append(".")
		grid.append(line)

	var to_rc := func(p: Vector3) -> Vector2i:
		var cc := clampi(int(round((p.x + hw) / cell)) + 1, 1, cols - 2)
		var rr := clampi(int(round((p.z + hd) / cell)) + 1, 1, rows - 2)
		return Vector2i(cc, rr)

	# Exit door on north wall
	if is_instance_valid(inst.exit_door):
		var dc := clampi(int(round((inst.exit_door.position.x + hw) / cell)) + 1, 1, cols - 2)
		grid[0][dc] = "D"

	# Draw laser beam segments first
	for seg in res.segments:
		var a: Vector3 = seg.start
		var b: Vector3 = seg.end
		var dist := a.distance_to(b)
		var steps := maxi(1, int(ceil(dist / 0.25)))
		var dvec := (b - a).normalized()
		var ch := "-"
		if absf(dvec.z) > 0.85:
			ch = "|"
		elif absf(dvec.x) > 0.85:
			ch = "-"
		elif (dvec.x * dvec.z) > 0.0:
			ch = "\\"
		else:
			ch = "/"
		for si in range(steps + 1):
			var pt := a.lerp(b, float(si) / float(steps))
			var rc: Vector2i = to_rc.call(pt)
			var cur: String = grid[rc.y][rc.x]
			if cur == ".":
				grid[rc.y][rc.x] = ch
			elif cur != ch and cur in ["-", "|", "/", "\\"]:
				grid[rc.y][rc.x] = "+"

	# Overlay emitters, optics, receivers
	for em in inst.emitters:
		var rc: Vector2i = to_rc.call((em["origin_node"] as Node3D).global_position)
		grid[rc.y][rc.x] = "E"
	for s in inst.surfaces:
		if s.node == null or not is_instance_valid(s.node) or not s.node.visible:
			continue
		var rc: Vector2i = to_rc.call(s.node.global_position)
		var sym := "O"
		var is_dichroic: bool = (s.kind == "dichroic") or (inst.controls.has(s.id) and (inst.controls[s.id].has("coat") or bool(inst.controls[s.id].get("swappable", false))))
		if is_dichroic:
			sym = "X"
		else:
			match s.kind:
				"mirror": sym = "M"
				"splitter": sym = "S"
				"pbs": sym = "P"
				"hwp": sym = "H"
				"polarizer": sym = "L"
				"faraday": sym = "F"
				"filter": sym = "K"
				"prism": sym = "^"
				"calcite": sym = "C"
				"phase_plate": sym = "Q"
				"receiver":
					var hit_info: Dictionary = res.hit_receivers.get(s.id, {})
					sym = "*" if bool(hit_info.get("satisfied", false)) else "R"
		grid[rc.y][rc.x] = sym

	var out_lines: PackedStringArray = []
	for r in range(rows):
		out_lines.append("".join(grid[r]))
	return "\n".join(out_lines)


func _dist_point_to_seg_xz(p: Vector3, a: Vector3, b: Vector3) -> Dictionary:
	var pa := Vector2(p.x - a.x, p.z - a.z)
	var ba := Vector2(b.x - a.x, b.z - a.z)
	var len2 := ba.length_squared()
	var t := clampf(pa.dot(ba) / maxf(0.00001, len2), 0.0, 1.0)
	var closest := Vector2(a.x, a.z) + ba * t
	var diff := Vector2(p.x, p.z) - closest
	return {"dist": diff.length(), "dx": diff.x, "dz": diff.y}


func _build_state_dict(inst: Node, target_info: Dictionary, res: Variant) -> Dictionary:
	var ctrl_list: Array = []
	for cid in inst.controls.keys():
		var c: Dictionary = inst.controls[cid]
		var n: Node3D = c.get("node")
		var item := {
			"id": cid,
			"type": String(c.get("type", "")),
			"free": bool(c.get("free", false)),
			"stowed": bool(c.get("stowed", false)),
			"x": snappedf(n.global_position.x, 0.01) if is_instance_valid(n) else 0.0,
			"z": snappedf(n.global_position.z, 0.01) if is_instance_valid(n) else 0.0,
			"rot_y": snappedf(n.rotation_degrees.y, 0.1) if is_instance_valid(n) else 0.0,
		}
		for k in ["angle", "offset", "axis", "coat", "key", "enabled", "flip", "shift_deg", "lock_mode"]:
			if c.has(k):
				item[k] = c[k]
		if c.has("coat") or bool(c.get("swappable", false)):
			var cur_coat := String(c.get("coat", "all"))
			item["is_dichroic"] = true
			item["swappable_coat"] = bool(c.get("swappable", false))
			item["effective_role"] = "splitter_50_50" if cur_coat == "all" else ("dichroic_reflect_%s" % cur_coat)
		ctrl_list.append(item)

	var seg_list: Array = []
	for i in range(res.segments.size()):
		var seg = res.segments[i]
		seg_list.append({
			"idx": i,
			"start": [snappedf(seg.start.x, 0.01), snappedf(seg.start.z, 0.01)],
			"end": [snappedf(seg.end.x, 0.01), snappedf(seg.end.z, 0.01)],
			"spec": [snappedf(seg.spectrum.x, 0.01), snappedf(seg.spectrum.y, 0.01), snappedf(seg.spectrum.z, 0.01)],
			"I": snappedf(seg.intensity, 0.01),
		})

	var rec_surfs: Dictionary = {}
	for surf in inst.surfaces:
		if surf.kind == "receiver":
			rec_surfs[surf.id] = surf
	var rec_list: Array = []
	var lit_count := 0
	for rid in inst.receivers.keys():
		if not rec_surfs.has(rid):
			continue
		var s: DlcOpticsSolver.OpticalSurface = rec_surfs[rid]
		var hit: Dictionary = res.hit_receivers.get(rid, {})
		var sat := bool(hit.get("satisfied", false))
		if sat:
			lit_count += 1
		var best_miss := 999.0
		var best_seg := -1
		for si in range(res.segments.size()):
			var seg = res.segments[si]
			var dm := _dist_point_to_seg_xz(s.node.global_position, seg.start, seg.end)
			if float(dm["dist"]) < best_miss:
				best_miss = float(dm["dist"])
				best_seg = si
		rec_list.append({
			"id": rid,
			"x": snappedf(s.node.global_position.x, 0.01),
			"z": snappedf(s.node.global_position.z, 0.01),
			"mode": s.receiver_mode,
			"req_spec": [snappedf(s.required_spectrum.x, 0.01), snappedf(s.required_spectrum.y, 0.01), snappedf(s.required_spectrum.z, 0.01)],
			"req_pol": s.required_pol,
			"min_i": s.min_intensity,
			"satisfied": sat,
			"hit_I": snappedf(float(hit.get("intensity", 0.0)), 0.02),
			"nearest_seg": best_seg,
			"miss_m": snappedf(best_miss, 0.02),
		})

	return {
		"chamber": target_info["label"],
		"room_w": inst.room_half_w * 2.0,
		"room_d": inst.room_half_d * 2.0,
		"coherent": inst.coherent_mode,
		"solved": (not rec_list.is_empty() and lit_count == rec_list.size()),
		"lit": "%d/%d" % [lit_count, rec_list.size()],
		"controls": ctrl_list,
		"receivers": rec_list,
		"segments": seg_list,
	}


func _run_audit(inst: Node, target_info: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var has_free := false
	for c in inst.controls.values():
		if bool(c.get("free", false)):
			has_free = true
			break

	if has_free:
		# Free Workshop Audit: Stow-Each-Element Necessity Check!
		lines.append("[AUDIT] Free Workshop Mode detected -> running Stow-Each-Element Necessity Test:")
		if target_info["kind"] == "campaign":
			inst._apply_current_solution()
			var base_res = _trace(inst)
			var req: int = inst.receivers.size()
			var base_lit := 0
			for rid in inst.receivers.keys():
				if bool(base_res.hit_receivers.get(rid, {}).get("satisfied", false)):
					base_lit += 1
			lines.append("  Reference solution: %d/%d receivers satisfied" % [base_lit, req])
			var ref_snap: Dictionary = inst._capture_controls_state()
			var redundant: Array[String] = []
			for cid in inst.controls.keys():
				if not bool(inst.controls[cid].get("free", false)):
					continue
				inst._stow_portable(cid)
				var r2 = _trace(inst)
				var l2 := 0
				for rid in inst.receivers.keys():
					if bool(r2.hit_receivers.get(rid, {}).get("satisfied", false)):
						l2 += 1
				inst._restore_controls_state(ref_snap)
				if l2 == req:
					redundant.append(cid)
			if redundant.is_empty():
				lines.append("  NECESSITY_OK: Every portable stand is strictly needed (0 redundant).")
			else:
				lines.append("  WARNING: Possibly redundant stands (can stow & still solve): %s" % ", ".join(redundant))
		else:
			lines.append("  (Custom sandbox map: provide --actions to test specific solutions.)")
		return lines

	# Fixed Chamber Audit: Bounded Exact State-Space Sweep!
	var cids: Array[String] = []
	var domains: Array = []
	var total_states := 1
	for cid in inst.controls.keys():
		var c: Dictionary = inst.controls[cid]
		var dom: Array = []
		match String(c.get("type", "")):
			"faraday", "phase_plate":
				dom = [{"enabled": false}, {"enabled": true}]
			"filter":
				dom = [{"key": "clear"}, {"key": "red"}, {"key": "green"}, {"key": "blue"}]
			"hwp":
				dom = [{"axis": 0.0}, {"axis": 22.5}, {"axis": 45.0}, {"axis": 67.5}]
			"polarizer":
				dom = [{"axis": 0.0}, {"axis": 45.0}, {"axis": 90.0}, {"axis": 135.0}]
			"calcite":
				dom = [{"flip": 1.0}, {"flip": -1.0}]
			"turntable":
				# Key 45-deg optical angles for fast sweep
				dom = [{"angle": 0.0, "rot_y": 0.0}, {"angle": 45.0, "rot_y": 45.0}, {"angle": 90.0, "rot_y": 90.0}, {"angle": 135.0, "rot_y": 135.0}, {"angle": 180.0, "rot_y": 180.0}, {"angle": 225.0, "rot_y": 225.0}, {"angle": 270.0, "rot_y": 270.0}, {"angle": 315.0, "rot_y": 315.0}]
			_:
				continue
		if total_states * dom.size() > 512:
			lines.append("[AUDIT] State space > 512 (%d controls) -> skipping exhaustive sweep." % inst.controls.size())
			return lines
		total_states *= dom.size()
		cids.append(cid)
		domains.append(dom)

	var saved: Dictionary = inst._capture_controls_state()
	var winning: Array[String] = []
	var req: int = inst.receivers.size()
	for sidx in range(total_states):
		var tmp := sidx
		var desc: Array[String] = []
		for ci in range(cids.size()):
			var dom: Array = domains[ci]
			var pick: Dictionary = dom[tmp % dom.size()]
			tmp = int(tmp / dom.size())
			inst._coop_apply_remote_control(cids[ci], pick)
			desc.append("%s=%s" % [cids[ci], JSON.stringify(pick)])
		var r = _trace(inst)
		var lit := 0
		for rid in inst.receivers.keys():
			if bool(r.hit_receivers.get(rid, {}).get("satisfied", false)):
				lit += 1
		if req > 0 and lit == req:
			winning.append(" | ".join(desc))
	inst._restore_controls_state(saved)
	lines.append("[AUDIT] Swept %d states across %d controls -> found %d winning state(s):" % [total_states, cids.size(), winning.size()])
	for wi in range(mini(winning.size(), 8)):
		lines.append("  SOL#%d: %s" % [wi + 1, winning[wi]])
	return lines


func _emit_output(text: String, out_path: String) -> void:
	if not out_path.is_empty():
		var wf := FileAccess.open(out_path, FileAccess.WRITE)
		if wf != null:
			wf.store_string(text)
	print(text)


func _build_help_text() -> String:
	return """=== 光路实验室 · Optics Text CLI 帮助 ===
用法: ... --script res://tools/optics_text_cli.gd -- [选项]

常用查询与批处理:
  --help, -h                  显示本帮助信息
  --list [all|campaign|test|coop]  列举所有关卡永久 ID 与标题
  --verify-all                一键回归验证全部关卡 (48 战役 + 6 测试 + 3 双人)

单关观测、盲玩与审计:
  --id <关卡ID>               加载指定关卡 (如 geo_01_bounce, test_b2_faraday_win, coop_1, sandbox)
  --code "<分享码>"           自动识别并导入工坊解法码 (OPTICS1:) 或沙盒关卡码 (OPTICS_MAP_v1:)
  --file <路径>               从文件读取 OPTICS1: 或 OPTICS_MAP_v1: 分享码
  --decode                    直接解码并读取 --code / --file 中的原始 JSON 结构（不跑场景）
  --actions "<cmd1;cmd2>"     执行操作链 (step/set/move/place_on_ray/stow/unstow/solve/room/coherent/spawn/delete)
  --audit                     执行防逃课与解空间/必要性审计
  --export-code               导出当前状态的分享码（沙盒输出 OPTICS_MAP_v1:，工坊/战役输出 OPTICS1:）
  --json                      以纯 JSON 格式输出结果
  --out <路径>                同时将输出结果写入指定文件"""


func _handle_list(inst: Node, filter: String, as_json: bool) -> String:
	var rows: Array[Dictionary] = []
	if filter == "all" or filter == "campaign":
		for i in range(inst.CHAMBER_TITLES.size()):
			rows.append({"category": "campaign", "index": i + 1, "id": inst.Catalog.get_chamber_id(i), "title": inst.CHAMBER_TITLES[i]})
	if filter == "all" or filter == "test":
		for ti in range(inst.TestChambers.get_count()):
			var tm: Dictionary = inst.TestChambers.get_test_info(ti)
			rows.append({"category": "test", "index": ti + 1, "id": String(tm["id"]), "title": String(tm["title"])})
	if filter == "all" or filter == "coop":
		for ci in range(inst.CoopChambers.COOP_TITLES.size()):
			rows.append({"category": "coop", "index": ci + 1, "id": "coop_%d" % (ci + 1), "title": inst.CoopChambers.COOP_TITLES[ci]})
	if as_json:
		return JSON.stringify({"filter": filter, "total": rows.size(), "chambers": rows}, "  ")
	var lines: PackedStringArray = ["=== OPTICS LAB CHAMBERS (%s, total=%d) ===" % [filter, rows.size()]]
	for r in rows:
		lines.append("  [%-8s %02d] %-30s | %s" % [r["category"], r["index"], r["id"], r["title"]])
	return "\n".join(lines)


func _run() -> void:
	var opts := _parse_args()
	var out_path := String(opts["out"])
	if bool(opts["help"]):
		_emit_output(_build_help_text(), out_path)
		quit()
		return

	if bool(opts["decode"]):
		var raw_code := String(opts["code"])
		var fpath := String(opts["file"])
		if not fpath.is_empty() and FileAccess.file_exists(fpath):
			raw_code = FileAccess.open(fpath, FileAccess.READ).get_as_text().strip_edges()
		raw_code = raw_code.strip_edges()
		var prefix := ""
		var b64 := ""
		if raw_code.begins_with("OPTICS_MAP_v1:"):
			prefix = "OPTICS_MAP_v1"
			b64 = raw_code.substr(14)
		elif raw_code.begins_with("OPTICS1:"):
			prefix = "OPTICS1"
			b64 = raw_code.substr(8)
		if prefix.is_empty():
			_emit_output("{\"error\": \"无效分享码（需以 OPTICS1: 或 OPTICS_MAP_v1: 开头）\"}", out_path)
		else:
			var json_str := Marshalls.base64_to_utf8(b64)
			var parsed = JSON.parse_string(json_str)
			if parsed is Dictionary:
				var out_obj := {"format": prefix, "payload": parsed}
				_emit_output(JSON.stringify(out_obj, "  "), out_path)
			else:
				_emit_output("{\"error\": \"Base64 解码后的 JSON 格式损坏\"}", out_path)
		quit()
		return

	var scene: PackedScene = load("res://scenes/main.tscn")
	var inst: Node = scene.instantiate()
	root.add_child(inst)
	await process_frame
	await physics_frame

	if not String(opts["list"]).is_empty():
		_emit_output(_handle_list(inst, String(opts["list"]), bool(opts["json"])), out_path)
		quit()
		return

	if bool(opts["verify_all"]):
		var summary_lines: PackedStringArray = ["=== VERIFY ALL CHAMBERS ==="]
		var results: Array[Dictionary] = []
		var pass_c := 0
		for i in range(inst.CHAMBER_TITLES.size()):
			inst._load_chamber(i)
			await physics_frame
			await physics_frame
			var req: int = inst.receivers.size()
			var r0 = _trace(inst)
			var l0 := 0
			for rid in inst.receivers.keys():
				if bool(r0.hit_receivers.get(rid, {}).get("satisfied", false)):
					l0 += 1
			inst._apply_current_solution()
			await physics_frame
			await physics_frame
			var r1 = _trace(inst)
			var l1 := 0
			for rid in inst.receivers.keys():
				if bool(r1.hit_receivers.get(rid, {}).get("satisfied", false)):
					l1 += 1
			var ok := (l0 < req and l1 == req)
			if ok:
				pass_c += 1
			else:
				summary_lines.append("  FAIL [campaign] %s (init=%d/%d sol=%d/%d)" % [inst.Catalog.get_chamber_id(i), l0, req, l1, req])
			results.append({"id": inst.Catalog.get_chamber_id(i), "category": "campaign", "ok": ok})
		var pass_t := 0
		for ti in range(inst.TestChambers.get_count()):
			inst._load_test_chamber(ti)
			await physics_frame
			await physics_frame
			var req: int = inst.receivers.size()
			var r0 = _trace(inst)
			var l0 := 0
			for rid in inst.receivers.keys():
				if bool(r0.hit_receivers.get(rid, {}).get("satisfied", false)):
					l0 += 1
			_apply_dict_solution(inst, inst.TestChambers.get_solution_data(ti))
			await physics_frame
			await physics_frame
			var r1 = _trace(inst)
			var l1 := 0
			for rid in inst.receivers.keys():
				if bool(r1.hit_receivers.get(rid, {}).get("satisfied", false)):
					l1 += 1
			var tm: Dictionary = inst.TestChambers.get_test_info(ti)
			var ok := (l0 < req and l1 == req)
			if ok:
				pass_t += 1
			else:
				summary_lines.append("  FAIL [test] %s (init=%d/%d sol=%d/%d)" % [String(tm["id"]), l0, req, l1, req])
			results.append({"id": String(tm["id"]), "category": "test", "ok": ok})
		summary_lines.append("CAMPAIGN: %d/%d PASSED | TEST: %d/%d PASSED" % [pass_c, inst.CHAMBER_TITLES.size(), pass_t, inst.TestChambers.get_count()])
		var vout := JSON.stringify({"campaign_passed": pass_c, "campaign_total": inst.CHAMBER_TITLES.size(), "test_passed": pass_t, "test_total": inst.TestChambers.get_count(), "results": results}, "  ") if bool(opts["json"]) else "\n".join(summary_lines)
		_emit_output(vout, out_path)
		quit()
		return

	if bool(opts["verify_custom"]):
		var clevels: Array[Dictionary] = inst.list_local_custom_levels()
		var pass_k := 0
		var c_lines: PackedStringArray = ["=== OPTICS LAB CUSTOM LEVELS VERIFY (%d files) ===" % clevels.size()]
		var c_res: Array = []
		for lv in clevels:
			var fpath := String(lv["path"])
			var lid := String(lv["id"])
			inst.load_local_level_json(fpath, true)
			await physics_frame
			await physics_frame
			var r0 = _trace(inst)
			var req: int = inst.receivers.size()
			var l0 := 0
			for rid in inst.receivers.keys():
				if bool(r0.hit_receivers.get(rid, {}).get("satisfied", false)):
					l0 += 1
			inst._apply_current_solution()
			await physics_frame
			await physics_frame
			var r1 = _trace(inst)
			var l1 := 0
			for rid in inst.receivers.keys():
				if bool(r1.hit_receivers.get(rid, {}).get("satisfied", false)):
					l1 += 1
			var ok := (req > 0 and l0 < req and l1 == req)
			if ok:
				pass_k += 1
				c_lines.append("  [PASS] %s (%s) init=%d/%d -> sol=%d/%d" % [lid, String(lv["title"]), l0, req, l1, req])
			else:
				c_lines.append("  [FAIL] %s (%s) init=%d/%d -> sol=%d/%d" % [lid, String(lv["title"]), l0, req, l1, req])
			c_res.append({"id": lid, "title": String(lv["title"]), "ok": ok, "init_lit": l0, "sol_lit": l1, "total": req})
		c_lines.append("CUSTOM_LEVELS: %d/%d PASSED" % [pass_k, clevels.size()])
		var cout := JSON.stringify({"passed": pass_k, "total": clevels.size(), "results": c_res}, "  ") if bool(opts["json"]) else "\n".join(c_lines)
		_emit_output(cout, out_path)
		quit()
		return

	var target_info := _load_target(inst, opts)
	await physics_frame
	await physics_frame

	var act_log: Array[String] = []
	_apply_actions(inst, String(opts["actions"]), act_log)
	await physics_frame
	await physics_frame

	var res = _trace(inst)
	var state := _build_state_dict(inst, target_info, res)
	var ascii_map := _render_ascii(inst, res)

	var exported_code := ""
	if bool(opts["export_code"]):
		if inst.sandbox_mode:
			exported_code = inst.export_sandbox_map_code()
		else:
			exported_code = inst.export_share_code()

	var out_text := ""
	if bool(opts["json"]):
		state["ascii"] = ascii_map
		state["actions"] = act_log
		if not exported_code.is_empty():
			state["export_code"] = exported_code
		if bool(opts["audit"]):
			state["audit"] = _run_audit(inst, target_info)
		out_text = JSON.stringify(state, "  ")
	else:
		var lines: PackedStringArray = []
		lines.append("=== OPTICS TEXT CLI :: %s (%.0fm x %.0fm, coherent=%s) ===" % [state["chamber"], state["room_w"], state["room_d"], str(state["coherent"])])
		lines.append("STATUS: %s (%s)" % ["SOLVED" if state["solved"] else "UNSOLVED", state["lit"]])
		for l in act_log:
			lines.append(l)
		lines.append("\n--- 2D ASCII BLUEPRINT (0.5m/cell: #=Wall D=Door E=Emit R=Rec *=Lit M=Mir S=Split X=Dichroic P=PBS H=HWP L=Pol F=Far K=Filter ^=Prism C=Calcite Q=Phase O=Other) ---")
		lines.append(ascii_map)
		lines.append("\n--- CONTROLS (%d) ---" % (state["controls"] as Array).size())
		for c in state["controls"]:
			lines.append("  %s [%s] @ (%.2f, %.2f) rot=%.1f free=%s | %s" % [c["id"], c["type"], c["x"], c["z"], c["rot_y"], str(c["free"]), JSON.stringify(c)])
		lines.append("\n--- RECEIVERS (%d) ---" % (state["receivers"] as Array).size())
		for r in state["receivers"]:
			lines.append("  %s @ (%.2f, %.2f) mode=%s sat=%s hit_I=%.2f (min=%.2f pol=%.0f) nearest_ray=#%d (miss=%.2fm)" % [
				r["id"], r["x"], r["z"], r["mode"], str(r["satisfied"]), r["hit_I"], r["min_i"], r["req_pol"], r["nearest_seg"], r["miss_m"]
			])
		lines.append("\n--- RAY SEGMENTS (%d) ---" % (state["segments"] as Array).size())
		for sg in state["segments"]:
			lines.append("  #%d: (%.2f, %.2f) -> (%.2f, %.2f)  I=%.2f  RGB=%s" % [sg["idx"], sg["start"][0], sg["start"][1], sg["end"][0], sg["end"][1], sg["I"], str(sg["spec"])])
		if not exported_code.is_empty():
			lines.append("\nEXPORT_CODE: %s" % exported_code)
		if bool(opts["audit"]):
			lines.append("")
			for al in _run_audit(inst, target_info):
				lines.append(al)
		out_text = "\n".join(lines)

	_emit_output(out_text, out_path)
	quit()
