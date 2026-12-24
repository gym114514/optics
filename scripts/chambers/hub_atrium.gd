extends RefCounted
## Central 3D Walkable Optics Lab Atrium (Hub)
## - Each Chapter Gate is a chamber-style sliding airlock door with its dedicated Receiver mounted right beside it!
## - Portal 0 (Act I: 01-16) is always open; walking into any open door enters that chapter's 1st chamber!
## - Completing each chapter spawns new portable optical stands in the Atrium so you can freely build
##   optical paths to light the next Chapter Gate's receiver and physically open the door!

const CHAPTER_META := [
	{"idx": 0, "first": 0, "finale": 15, "code": "ACT I", "title": "几何与色散光学", "range": "01 – 16", "pos": Vector3(-7.2, 0.0, -10.85), "yaw": 0.0, "col": Color("#5ce6ff"), "lock_hint": "初始开放", "indices": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]},
	{"idx": 1, "first": 19, "finale": 30, "code": "ACT II", "title": "偏振与磁光晶体", "range": "20 – 31", "pos": Vector3(0.0, 0.0, -10.85), "yaw": 0.0, "col": Color("#b278ff"), "lock_hint": "通关第 16 关解锁便携反射镜与三棱镜，将纯蓝光射入本门旁蓝靶即可开启", "indices": [19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30]},
	{"idx": 2, "first": 35, "finale": 47, "code": "ACT III", "title": "波动光学与干涉", "range": "36 – 48", "pos": Vector3(7.2, 0.0, -10.85), "yaw": 0.0, "col": Color("#66f5b0"), "lock_hint": "通关第 31 关解锁便携半波片与 PBS，将 90° 横偏振红光射入本门旁偏振红靶即可开启", "indices": [35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47]},
	{"idx": 3, "first": 16, "finale": 34, "code": "WORKSHOP", "title": "自由工坊合集", "range": "7 间工坊", "pos": Vector3(11.85, 0.0, -2.2), "yaw": -90.0, "col": Color("#ffcb6b"), "lock_hint": "通关第 16 关获得便携反射镜，将中央白光折入本门旁接收屏即可开启全部自由工坊", "indices": [16, 17, 18, 31, 32, 33, 34]},
]


static func build_hub(c: Node3D) -> void:
	var w := 24.0
	var d := 22.0
	var h := 5.6
	var hw := w * 0.5
	var hd := d * 0.5
	var wall_t := 0.35

	c.room_half_w = hw
	c.room_half_d = hd
	c.coherent_mode = false
	c.hub_portal_doors.clear()
	c.hub_portal_lamps.clear()
	c.hub_portal_veils.clear()
	c.hub_aurora_mats.clear()
	c.hub_mood_idx = 0
	c.hub_mood_label = null
	c.hub_chime_mats.clear()
	c.hub_chime_nodes.clear()
	c.hub_chime_seq.clear()
	c.hub_duck_node = null
	c.hub_duck_tween = null
	c.hub_stats_label = null
	c.hub_mirror_vp = null
	c.hub_mirror_cam = null
	c.hub_mirror_label = null

	# Floor & Ceiling
	c._box(c.chamber_root, Vector3(0, -0.15, 0), Vector3(w + 0.6, 0.3, d + 0.6), c.mat_floor, true)
	c.ceiling_mesh = Node3D.new()
	c.ceiling_mesh.name = "CeilingGroup"
	c.chamber_root.add_child(c.ceiling_mesh)
	c._box(c.ceiling_mesh, Vector3(0, h + 0.15, 0), Vector3(w + 0.6, 0.3, d + 0.6), c.mat_ceiling, true)
	if c.top_down_mode:
		c.ceiling_mesh.hide()

	# Perimeter walls
	c._box(c.chamber_root, Vector3(0, h * 0.5, -hd - wall_t * 0.5), Vector3(w + 0.6, h, wall_t), c.mat_wall, true)
	c._box(c.chamber_root, Vector3(0, h * 0.5, hd + wall_t * 0.5), Vector3(w + 0.6, h, wall_t), c.mat_wall, true)
	c._box(c.chamber_root, Vector3(-hw - wall_t * 0.5, h * 0.5, 0), Vector3(wall_t, h, d + 0.6), c.mat_wall, true)
	c._box(c.chamber_root, Vector3(hw + wall_t * 0.5, h * 0.5, 0), Vector3(wall_t, h, d + 0.6), c.mat_wall, true)

	# Corner pilasters
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			c._box(c.chamber_root, Vector3(sx * (hw - 0.35), h * 0.5, sz * (hd - 0.35)), Vector3(0.7, h, 0.7), c.mat_enamel, true)
			c._box(c.chamber_root, Vector3(sx * (hw - 0.35), 0.12, sz * (hd - 0.35)), Vector3(0.82, 0.24, 0.82), c.mat_brass, false)

	# Overhead lighting (9 visual lamp fixtures, 4 optimized OmniLight3D nodes for fast GL Compatibility shading)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(0.92, 0.98, 1.0)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(0.84, 0.94, 0.98)
	lamp_mat.emission_energy_multiplier = 1.4
	for lz in [-5.8, 0.0, 5.8]:
		for lx in [-6.5, 0.0, 6.5]:
			c._box(c.ceiling_mesh, Vector3(lx, h - 0.05, lz), Vector3(1.8, 0.08, 0.32), c.mat_iron, false)
			c._box(c.ceiling_mesh, Vector3(lx, h - 0.095, lz), Vector3(1.6, 0.02, 0.20), lamp_mat, false)
	for lz in [-5.2, 5.2]:
		for lx in [-6.0, 6.0]:
			var l := OmniLight3D.new()
			l.position = Vector3(lx, h - 0.55, lz)
			l.light_color = Color(0.86, 0.94, 0.97)
			l.light_energy = 1.38
			l.omni_range = 14.0
			c.chamber_root.add_child(l)

	# Chapter progression checks
	var act1_done: bool = c.is_chamber_completed_by_id("geo_16_sanctum")
	var ws1_done: bool = c.is_chamber_completed_by_id("ws_geo_03_free_sanctum")
	var act2_done: bool = c.is_chamber_completed_by_id("pol_12_pol_sanctum")
	var ws2_done: bool = c.is_chamber_completed_by_id("ws_pol_04_pol_free_sanctum")
	var act3_done: bool = c.is_chamber_completed_by_id("wave_07_wave_sanctum") or c.is_chamber_completed_by_id("wave_13_ultimate_sanctum")
	var cleared_acts := int(act1_done) + int(ws1_done) + int(act2_done) + int(ws2_done) + int(act3_done)
	if act3_done:
		c.hub_aurora_active = true

	# Upper perimeter cornice strips (evolve with progress -> Rainbow Aurora on full clear!)
	var cornice_col := Color("#46e0ff").lerp(Color("#f0ca78"), clampf(float(cleared_acts) / 4.0, 0.0, 1.0))
	for side_cfg in [
		[Vector3(0, h - 0.32, -hd + 0.06), Vector3(w - 1.6, 0.07, 0.06)],
		[Vector3(0, h - 0.32, hd - 0.06), Vector3(w - 1.6, 0.07, 0.06)],
		[Vector3(-hw + 0.06, h - 0.32, 0), Vector3(0.06, 0.07, d - 1.6)],
		[Vector3(hw - 0.06, h - 0.32, 0), Vector3(0.06, 0.07, d - 1.6)],
	]:
		var amat := StandardMaterial3D.new()
		amat.albedo_color = cornice_col
		amat.emission_enabled = true
		amat.emission = cornice_col
		amat.emission_energy_multiplier = 0.85 + 0.18 * float(cleared_acts)
		c._box(c.chamber_root, side_cfg[0], side_cfg[1], amat, false)
		c.hub_aurora_mats.append(amat)

	# Grand Atrium Banner
	var banner := Label3D.new()
	banner.text = "OPTICS LAB  ·  中央光学大厅  [已进化 %d / 5 篇章]" % cleared_acts
	banner.font_size = 86
	banner.pixel_size = 0.0048
	banner.modulate = Color("#f0ca78")
	banner.outline_size = 8
	banner.outline_modulate = Color("#081414")
	banner.position = Vector3(0.0, 4.60, -hd + 0.08)
	c.chamber_root.add_child(banner)

	# --- 4 ICONIC CHAPTER AIRLOCK GATES + DOOR-SIDE DEDICATED RECEIVERS! ---
	var unlocked_map: Dictionary = c.get_active_records().get("hub_unlocked", {})
	for meta in CHAPTER_META:
		var ci: int = int(meta["idx"])
		var idxs: Array = meta["indices"]
		var done := 0
		var tot := idxs.size()
		for k in idxs:
			if c.is_chamber_completed(int(k)):
				done += 1
		var is_open := (ci == 0) or bool(unlocked_map.get(str(ci), false)) or (done > 0)
		var finale_done: bool = c.is_chamber_completed(int(meta["finale"]))
		_build_chapter_portal(c, meta, done, tot, is_open, finale_done)

	# Door-Side Receivers mounted cleanly beside Doors 1, 2, and 3 (generous 2m+ clearance!)
	# Door 1 (偏振磁光 at x=0.0, z=-10.85) -> Blue Receiver beside it at (2.25, -10.68)
	c._add_receiver("hub_lock_1", Vector3(2.25, c.OPTIC_Y, -10.68), 0.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))
	# Door 2 (波动干涉 at x=+7.2, z=-10.85) -> Red 90° H Polarized Receiver beside it at (9.55, -10.68)
	c._add_receiver("hub_lock_2", Vector3(9.55, c.OPTIC_Y, -10.68), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.0, 90.0)
	# Door 3 (自由工坊合集 at x=+11.85, z=-2.2) -> Any White/Color Receiver beside its North pier at (11.68, -4.6)
	c._add_receiver("hub_lock_3", Vector3(11.68, c.OPTIC_Y, -4.6), -90.0, "any", 0.0, 10.0)

	# --- CENTRAL ATRIUM 0° V WHITE LASER SOURCE ---
	c._add_emitter(Vector3(-5.8, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-4.4, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("hub_pol_in", Vector3(-4.4, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)

	# --- PROGRESSIVE PORTABLE ELEMENT SUPPLY BAY (New stands spawn as you clear each chapter!) ---
	var unlocked_stands := 0
	if act1_done:
		# Act I cleared -> 2 Portable Mirrors + Portable Prism (unlocks Workshop Gate & Act II Gate!)
		c._add_portable_stand("h_fm1", "mirror", Vector3(-3.0, c.OPTIC_Y, 3.8), 225.0)
		c._add_portable_stand("h_fm2", "mirror", Vector3(-1.5, c.OPTIC_Y, 3.8), 45.0)
		c._add_portable_stand("h_fp1", "prism", Vector3(0.0, c.OPTIC_Y, 3.8), 0.0)
		unlocked_stands += 3
	if ws1_done:
		# Workshop I cleared -> 3rd Mirror + Dichroic
		c._add_portable_stand("h_fm3", "mirror", Vector3(1.5, c.OPTIC_Y, 3.8), 225.0)
		unlocked_stands += 1
	if act2_done:
		# Act II cleared -> Portable HWP + Portable PBS (unlocks Act III Gate!)
		c._add_portable_stand("h_fhwp1", "hwp", Vector3(3.0, c.OPTIC_Y, 3.8), 0.0)
		c._add_portable_stand("h_fpbs1", "pbs", Vector3(4.5, c.OPTIC_Y, 3.8), 225.0)
		unlocked_stands += 2
	if ws2_done:
		# Workshop II cleared -> Portable Dichroic + Fixed Faraday Station
		c._add_portable_stand("h_fd1", "dichroic", Vector3(6.0, c.OPTIC_Y, 3.8), 225.0)
		c._add_bench(Vector3(8.2, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
		c._add_faraday("hub_faraday", Vector3(8.2, c.OPTIC_Y, 0.0), 90.0, true)
		unlocked_stands += 1

	var bay_lbl := Label3D.new()
	if unlocked_stands == 0:
		bay_lbl.text = "【大厅补给区】走入西北侧「Ⅰ 几何与色散光学」大门，通关圣殿后此处将解锁便携光学元件！"
	else:
		bay_lbl.text = "【大厅补给区 · 已解锁 %d 件自由元件】搬运并摆放元件点亮各章节大门旁的接收屏，即可解除封印！" % unlocked_stands
	bay_lbl.font_size = 32
	bay_lbl.pixel_size = 0.0031
	bay_lbl.modulate = Color("#93dfb6")
	bay_lbl.outline_size = 5
	bay_lbl.outline_modulate = Color("#081414")
	bay_lbl.position = Vector3(1.2, 2.25, 5.2)
	c.chamber_root.add_child(bay_lbl)

	# --- TROPHY GALLERY, CO-OP WING TEASER, & MAXWELL PLAQUE ---
	_build_trophy_gallery(c, Vector3(-hw + 0.55, 0.0, -2.0))
	_build_coop_wing_teaser(c, Vector3(hw - 0.15, 0.0, 5.2))
	_build_maxwell_plaque(c, Vector3(-hw + 0.08, 2.05, 5.2))

	# --- SOUTH LOUNGE INTERACTIVE TOYS & PROPS (Z in [9.8, 10.7], clear of spawn & laser paths) ---
	_build_mood_lamp_console(c, Vector3(-5.5, 0.0, 10.1))
	_build_optical_chimes(c, Vector3(0.0, 0.0, 10.2))
	_build_vanity_mirror(c, Vector3(2.75, 0.0, 10.68))
	_build_engineer_duck_desk(c, Vector3(5.5, 0.0, 10.1))
	_build_holo_stats_terminal(c, Vector3(-9.6, 0.0, 9.8), c.get_completed_campaign_count(), unlocked_stands)
	_build_sandbox_terminal(c, Vector3(9.6, 0.0, 9.8))

	# Spawn player near South-Center facing the central laser, supply bay & 5 chapter doors!
	c._place_player(Vector3(0.0, 0.05, 8.2), 0.0)


static func _make_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


static func _make_glow(col: Color, energy: float, rough: float = 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = 0.15
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m


static func _add_rot_box(parent: Node3D, pos: Vector3, sz: Vector3, rot_deg: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, pos: Vector3, rad: float, height: float, rot_deg: Vector3, mat: Material, segs: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_torus(parent: Node3D, pos: Vector3, inner_r: float, outer_r: float, rot_deg: Vector3, mat: Material, segs: int = 32) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = segs
	tm.ring_segments = 16
	mi.mesh = tm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _build_chapter_portal(c: Node3D, meta: Dictionary, done: int, total: int, is_open: bool, finale_done: bool) -> void:
	var root := Node3D.new()
	root.position = meta["pos"]
	root.rotation_degrees.y = float(meta["yaw"])
	c.chamber_root.add_child(root)

	var ci: int = int(meta["idx"])
	var col: Color = meta["col"]
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = c.SOLVED_GREEN if is_open else c.IDLE_AMBER
	glow_mat.emission_enabled = true
	glow_mat.emission = c.SOLVED_GREEN if is_open else c.IDLE_AMBER
	glow_mat.emission_energy_multiplier = 1.45 if is_open else 0.95
	c.hub_portal_lamps[ci] = glow_mat

	var veil_mat := StandardMaterial3D.new()
	veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veil_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	veil_mat.albedo_color = Color(col.r, col.g, col.b, 0.20)
	veil_mat.emission_enabled = true
	veil_mat.emission = col
	veil_mat.emission_energy_multiplier = 0.60

	# Unified architectural palette matching dark charcoal + brushed-brass room walls
	var mat_slate: StandardMaterial3D = _make_mat(Color(0.11, 0.13, 0.145), 0.56, 0.32)
	var mat_obsidian: StandardMaterial3D = _make_mat(Color(0.045, 0.055, 0.062), 0.42, 0.55)
	var mat_door_leaf: StandardMaterial3D = _make_mat(Color(0.145, 0.165, 0.178), 0.48, 0.42)
	var mat_brass: Material = c.mat_brass

	# 1. Deep Monolithic Portal Frame (0.40m deep, Z in [-0.18, +0.22], solidly anchored to wall)
	c._box(root, Vector3(-1.20, 1.44, 0.02), Vector3(0.36, 2.88, 0.40), mat_slate, true)
	c._box(root, Vector3(1.20, 1.44, 0.02), Vector3(0.36, 2.88, 0.40), mat_slate, true)
	# Crisp brushed-brass inner doorway reveal lining the 2.02m x 2.86m opening
	c._box(root, Vector3(-1.015, 1.44, 0.03), Vector3(0.022, 2.88, 0.39), mat_brass, false)
	c._box(root, Vector3(1.015, 1.44, 0.03), Vector3(0.022, 2.88, 0.39), mat_brass, false)
	c._box(root, Vector3(0.0, 2.875, 0.03), Vector3(2.05, 0.024, 0.39), mat_brass, false)
	# Brushed-brass architectural plinth bases + recessed floor threshold slot (door retracts downward!)
	c._box(root, Vector3(-1.20, 0.06, 0.03), Vector3(0.40, 0.12, 0.43), mat_obsidian, false)
	c._box(root, Vector3(1.20, 0.06, 0.03), Vector3(0.40, 0.12, 0.43), mat_obsidian, false)
	c._box(root, Vector3(-1.20, 0.128, 0.035), Vector3(0.41, 0.018, 0.44), mat_brass, false)
	c._box(root, Vector3(1.20, 0.128, 0.035), Vector3(0.41, 0.018, 0.44), mat_brass, false)
	c._box(root, Vector3(0.0, 0.012, 0.04), Vector3(2.04, 0.024, 0.38), mat_obsidian, false)
	c._box(root, Vector3(0.0, 0.026, 0.215), Vector3(2.06, 0.014, 0.036), mat_brass, false)

	# 2. Monolithic Upper Entablature (Y in [2.88, 3.88], solid against wall, clean signage surface)
	c._box(root, Vector3(0.0, 3.38, 0.02), Vector3(2.80, 1.00, 0.40), mat_slate, true)
	c._box(root, Vector3(0.0, 2.895, 0.228), Vector3(2.84, 0.022, 0.024), mat_brass, false)
	c._box(root, Vector3(0.0, 3.875, 0.228), Vector3(2.84, 0.026, 0.028), mat_brass, false)
	# Recessed status light bar cleanly set above the doorway (Amber locked -> Emerald open)
	c._box(root, Vector3(0.0, 3.01, 0.222), Vector3(0.92, 0.10, 0.022), mat_obsidian, false)
	c._box(root, Vector3(0.0, 3.01, 0.234), Vector3(0.84, 0.056, 0.018), glow_mat, false)

	if finale_done:
		var crown_mat: StandardMaterial3D = _make_glow(col, 1.35)
		c._box(root, Vector3(0.0, 3.905, 0.226), Vector3(1.40, 0.028, 0.032), crown_mat, false)

	# 3. Deep Obsidian Portal Backdrop + Translucent Energy Veil
	c._box(root, Vector3(0.0, 1.44, -0.12), Vector3(2.00, 2.84, 0.04), mat_obsidian, false)
	var veil: MeshInstance3D = c._box(root, Vector3(0.0, 1.44, 0.01), Vector3(2.00, 2.84, 0.024), veil_mat, false)
	veil.visible = is_open
	c.hub_portal_veils[ci] = veil

	# 4. Recessed Physical Airlock Door Leaf (retracts smoothly DOWN into floor slot when open!)
	var door_body := StaticBody3D.new()
	door_body.position = Vector3(0.0, -1.52 if is_open else 1.44, 0.01)
	door_body.visible = not is_open
	root.add_child(door_body)
	var dmesh := MeshInstance3D.new()
	var dbox := BoxMesh.new()
	dbox.size = Vector3(2.02, 2.86, 0.14)
	dmesh.mesh = dbox
	dmesh.material_override = mat_door_leaf
	door_body.add_child(dmesh)
	var dcol := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(2.02, 2.86, 0.14)
	dcol.shape = dshape
	door_body.add_child(dcol)
	# Subtle top/bottom brass reveal strips on every door leaf
	c._box(door_body, Vector3(0.0, 1.36, 0.074), Vector3(1.94, 0.022, 0.012), mat_brass, false)
	c._box(door_body, Vector3(0.0, -1.36, 0.074), Vector3(1.94, 0.022, 0.012), mat_brass, false)

	c.hub_portal_doors[ci] = {
		"node": door_body,
		"open": is_open,
		"col": col,
		"first": int(meta["first"]),
		"title": String(meta["title"]),
		"lock_hint": String(meta["lock_hint"]),
	}

	# 5. Bespoke High-Craft Architectural Signatures (4 Iconic Doors: Prism / Polarizer / Finale / Workshop Gantry!)
	match ci:
		0:
			_decorate_gate_prism(c, root, door_body, mat_slate, mat_obsidian)
		1:
			_decorate_gate_polarizer(c, root, door_body, mat_slate, mat_obsidian)
		2:
			_decorate_gate_finale(c, root, door_body, mat_slate, mat_obsidian)
		3:
			_decorate_gate_gantry(c, root, door_body, mat_slate, mat_obsidian)

	# 6. Walk-in Area3D Trigger
	var walk_trig := Area3D.new()
	walk_trig.position = Vector3(0.0, 1.2, 0.18)
	walk_trig.collision_layer = 0
	walk_trig.collision_mask = 1
	var wcol := CollisionShape3D.new()
	var wshape := BoxShape3D.new()
	wshape.size = Vector3(1.85, 2.2, 0.72)
	wcol.shape = wshape
	walk_trig.add_child(wcol)
	walk_trig.body_entered.connect(func(body: Node) -> void:
		c._on_hub_portal_entered(body, ci)
	)
	root.add_child(walk_trig)

	# 7. Crisp Signage on the Clean Entablature Face (generous spacing, zero occlusion)
	var l1 := Label3D.new()
	l1.text = "%s  (%s)" % [String(meta["code"]), String(meta["range"])]
	l1.font_size = 34
	l1.pixel_size = 0.0030
	l1.modulate = col if is_open else Color("#ffaa55")
	l1.outline_size = 5
	l1.outline_modulate = Color("#081414")
	l1.position = Vector3(0.0, 3.64, 0.242)
	root.add_child(l1)

	var l2 := Label3D.new()
	var st_tag := " ✓" if done >= total else ("" if is_open else " 🔒")
	l2.text = "%s  [%d/%d]%s" % [String(meta["title"]), done, total, st_tag]
	l2.font_size = 40
	l2.pixel_size = 0.0032
	l2.modulate = Color("#eeeede")
	l2.outline_size = 5
	l2.outline_modulate = Color("#081414")
	l2.position = Vector3(0.0, 3.30, 0.242)
	root.add_child(l2)

	var prompt := "【%s】直接走入进入首关  |  按 [E / 左键] 打开本篇选关" % String(meta["title"]) if is_open else (
		"【%s · 门锁关闭】按 [E / 左键] 查看开启方式" % String(meta["title"])
	)
	var inter: Node3D = c._make_interactable(root, "hub_ch_%d" % ci, prompt, Vector3(2.2, 2.8, 0.65))
	inter.position = Vector3(0.0, 1.45, 0.35)


static func _decorate_gate_prism(c: Node3D, root: Node3D, door_body: Node3D, mat_slate: Material, mat_obsidian: Material) -> void:
	# Gate 0 (Cyan #5ce6ff) — Prism Monolith Gate: recessed spectral bar cornice + hairline cyan piers
	var mat_brass: Material = c.mat_brass
	var mat_cyan: StandardMaterial3D = _make_glow(Color("#5ce6ff"), 1.15)
	var mat_r: StandardMaterial3D = _make_glow(Color(1.0, 0.30, 0.26), 1.20)
	var mat_g: StandardMaterial3D = _make_glow(Color(0.30, 1.0, 0.50), 1.20)
	var mat_b: StandardMaterial3D = _make_glow(Color(0.32, 0.68, 1.0), 1.20)

	# Pier recessed vertical light channels framed in brushed brass
	for s in [-1.0, 1.0]:
		c._box(root, Vector3(s * 1.22, 1.50, 0.222), Vector3(0.075, 2.52, 0.016), mat_obsidian, false)
		c._box(root, Vector3(s * 1.22, 1.50, 0.232), Vector3(0.016, 2.40, 0.012), mat_cyan, false)
		c._box(root, Vector3(s * 1.38, 1.50, 0.16), Vector3(0.022, 2.74, 0.14), mat_brass, false)

	# Solid stepped architectural cornice with flush 3-band R/G/B spectral inlay
	c._box(root, Vector3(0.0, 4.02, 0.03), Vector3(2.44, 0.26, 0.36), mat_slate, false)
	c._box(root, Vector3(0.0, 4.16, 0.04), Vector3(2.50, 0.024, 0.38), mat_brass, false)
	c._box(root, Vector3(0.0, 4.02, 0.214), Vector3(1.66, 0.11, 0.022), mat_obsidian, false)
	c._box(root, Vector3(-0.50, 4.02, 0.228), Vector3(0.48, 0.036, 0.014), mat_r, false)
	c._box(root, Vector3(0.00, 4.02, 0.228), Vector3(0.48, 0.036, 0.014), mat_g, false)
	c._box(root, Vector3(0.50, 4.02, 0.228), Vector3(0.48, 0.036, 0.014), mat_b, false)

	# Door leaf: minimalist recessed center reveal + geometric refraction brass chevron
	c._box(door_body, Vector3(0.0, 0.0, 0.074), Vector3(0.05, 2.66, 0.012), mat_obsidian, false)
	c._box(door_body, Vector3(0.0, 0.0, 0.082), Vector3(0.012, 2.10, 0.010), mat_cyan, false)
	for s in [-1.0, 1.0]:
		_add_rot_box(door_body, Vector3(s * 0.42, 0.18, 0.078), Vector3(0.86, 0.026, 0.014), Vector3(0.0, 0.0, s * -28.0), mat_brass)
		_add_rot_box(door_body, Vector3(s * 0.42, -0.26, 0.078), Vector3(0.86, 0.026, 0.014), Vector3(0.0, 0.0, s * -28.0), mat_brass)


static func _decorate_gate_gantry(c: Node3D, root: Node3D, door_body: Node3D, mat_slate: Material, mat_obsidian: Material) -> void:
	# Gate 1 (Gold #ffcb6b) — Precision Optical Bench Gate: machined brass guide rods + vernier brow
	var mat_brass: Material = c.mat_brass
	var mat_gold: StandardMaterial3D = _make_glow(Color("#ffcb6b"), 1.15)

	# Machined vertical brass guide rods inlaid cleanly inside pier grooves + calibration index blocks
	for s in [-1.0, 1.0]:
		c._box(root, Vector3(s * 1.22, 1.50, 0.218), Vector3(0.09, 2.60, 0.020), mat_obsidian, false)
		_add_cyl(root, Vector3(s * 1.22, 1.50, 0.228), 0.018, 2.52, Vector3.ZERO, mat_brass, 14)
		for py in [0.65, 1.50, 2.35]:
			c._box(root, Vector3(s * 1.22, py, 0.232), Vector3(0.11, 0.042, 0.026), mat_brass, false)
			c._box(root, Vector3(s * 1.22, py, 0.246), Vector3(0.06, 0.014, 0.010), mat_gold, false)

	# Cantilevered brass cornice beam with clean evenly spaced vernier calibration ticks
	c._box(root, Vector3(0.0, 4.00, 0.04), Vector3(2.92, 0.22, 0.42), mat_slate, false)
	c._box(root, Vector3(0.0, 4.12, 0.05), Vector3(2.96, 0.028, 0.44), mat_brass, false)
	c._box(root, Vector3(0.0, 4.00, 0.254), Vector3(2.20, 0.08, 0.016), mat_obsidian, false)
	for i in 11:
		var tx: float = -0.90 + float(i) * 0.18
		var th: float = 0.056 if (i % 2 == 0) else 0.032
		c._box(root, Vector3(tx, 4.00, 0.264), Vector3(0.016, th, 0.012), mat_gold if i == 5 else mat_brass, false)

	# Door leaf: crisp horizontal architectural panel seams + brass-trimmed inspection channels
	for ry in [-0.72, 0.0, 0.72]:
		c._box(door_body, Vector3(0.0, ry, 0.075), Vector3(1.90, 0.044, 0.014), mat_obsidian, false)
		c._box(door_body, Vector3(0.0, ry, 0.084), Vector3(1.80, 0.014, 0.010), mat_gold if ry == 0.0 else mat_brass, false)


static func _decorate_gate_polarizer(c: Node3D, root: Node3D, door_body: Node3D, mat_slate: Material, mat_obsidian: Material) -> void:
	# Gate 2 (Violet #b77bff) — Polarization Louver Vault: orthogonal 0°/90° architectural louvers + brass ring boss
	var mat_brass: Material = c.mat_brass
	var mat_violet: StandardMaterial3D = _make_glow(Color("#b77bff"), 1.20)

	# Deep pier recesses with razor-thin architectural louvers (Left pier ↕ vertical, Right pier ↔ horizontal)
	for s in [-1.0, 1.0]:
		c._box(root, Vector3(s * 1.21, 1.50, 0.218), Vector3(0.18, 2.46, 0.020), mat_obsidian, false)
		c._box(root, Vector3(s * 1.115, 1.50, 0.228), Vector3(0.016, 2.48, 0.016), mat_brass, false)
		c._box(root, Vector3(s * 1.305, 1.50, 0.228), Vector3(0.016, 2.48, 0.016), mat_brass, false)
	for lx in [-1.26, -1.21, -1.16]:
		c._box(root, Vector3(lx, 1.50, 0.232), Vector3(0.012, 2.34, 0.014), mat_violet, false)
	for i in 10:
		var ly: float = 0.42 + float(i) * 0.24
		c._box(root, Vector3(1.21, ly, 0.232), Vector3(0.145, 0.014, 0.014), mat_violet, false)

	# Solid stepped obsidian-and-brass vault lintel with flush circular brass polarizer boss
	c._box(root, Vector3(0.0, 4.08, 0.03), Vector3(2.36, 0.38, 0.36), mat_slate, false)
	c._box(root, Vector3(0.0, 4.28, 0.04), Vector3(2.42, 0.024, 0.38), mat_brass, false)
	_add_cyl(root, Vector3(0.0, 4.08, 0.212), 0.165, 0.024, Vector3(90.0, 0.0, 0.0), mat_obsidian, 28)
	_add_torus(root, Vector3(0.0, 4.08, 0.226), 0.135, 0.165, Vector3(90.0, 0.0, 0.0), mat_brass, 32)
	for gx in [-0.06, 0.0, 0.06]:
		c._box(root, Vector3(gx, 4.08, 0.228), Vector3(0.012, 0.22, 0.012), mat_violet, false)

	# Door leaf: minimalist 45° diagonal PBS brass-and-violet architectural split seam
	_add_rot_box(door_body, Vector3(0.0, 0.0, 0.075), Vector3(0.046, 2.94, 0.014), Vector3(0.0, 0.0, 34.0), mat_brass)
	_add_rot_box(door_body, Vector3(0.0, 0.0, 0.084), Vector3(0.014, 2.90, 0.010), Vector3(0.0, 0.0, 34.0), mat_violet)


static func _decorate_gate_birefringent(c: Node3D, root: Node3D, door_body: Node3D, mat_slate: Material, mat_obsidian: Material) -> void:
	# Gate 3 (Magenta #ff78b8) — Twin-Beam Calcite Gate: offset double hairlines + asymmetric twin-tier cornice
	var mat_brass: Material = c.mat_brass
	var mat_magenta: StandardMaterial3D = _make_glow(Color("#ff78b8"), 1.20)
	var mat_oray: StandardMaterial3D = _make_glow(Color(0.95, 0.88, 1.0), 0.95)

	# Twin parallel offset light hairlines (o-ray & e-ray) recessed into dark pier channels
	for s in [-1.0, 1.0]:
		c._box(root, Vector3(s * 1.22, 1.50, 0.218), Vector3(0.16, 2.52, 0.018), mat_obsidian, false)
		c._box(root, Vector3(s * 1.17, 1.50, 0.230), Vector3(0.014, 2.40, 0.012), mat_oray, false)
		c._box(root, Vector3(s * 1.27, 1.50, 0.230), Vector3(0.016, 2.40, 0.012), mat_magenta, false)

	# Asymmetric twin-tier cantilevered architectural cornice (subtle birefringent offset)
	c._box(root, Vector3(-0.14, 3.98, 0.03), Vector3(2.48, 0.16, 0.36), mat_slate, false)
	c._box(root, Vector3(-0.14, 4.065, 0.218), Vector3(2.50, 0.018, 0.022), mat_oray, false)
	c._box(root, Vector3(0.14, 4.14, 0.05), Vector3(2.48, 0.14, 0.40), mat_slate, false)
	c._box(root, Vector3(0.14, 4.215, 0.256), Vector3(2.52, 0.022, 0.024), mat_brass, false)
	c._box(root, Vector3(0.14, 4.14, 0.254), Vector3(1.60, 0.022, 0.014), mat_magenta, false)

	# Door leaf: twin offset vertical recessed brass channels + subtle magenta hairline
	c._box(door_body, Vector3(-0.16, 0.0, 0.075), Vector3(0.036, 2.66, 0.012), mat_obsidian, false)
	c._box(door_body, Vector3(0.16, 0.0, 0.075), Vector3(0.036, 2.66, 0.012), mat_obsidian, false)
	c._box(door_body, Vector3(-0.16, 0.0, 0.083), Vector3(0.012, 2.40, 0.010), mat_oray, false)
	c._box(door_body, Vector3(0.16, 0.0, 0.083), Vector3(0.014, 2.40, 0.010), mat_magenta, false)
	c._box(door_body, Vector3(0.0, 0.0, 0.078), Vector3(0.38, 0.026, 0.014), mat_brass, false)


static func _decorate_gate_finale(c: Node3D, root: Node3D, door_body: Node3D, mat_slate: Material, mat_obsidian: Material) -> void:
	# Gate 4 (Mint #66f5b0) — Grand Interferometer Sanctum: stepped pilasters + interference fringe slits + smooth torus crown
	var mat_brass: Material = c.mat_brass
	var mat_mint: StandardMaterial3D = _make_glow(Color("#66f5b0"), 1.25)

	# Monumental outer stepped pilasters + graduated interference fringe slits
	for s in [-1.0, 1.0]:
		c._box(root, Vector3(s * 1.43, 1.94, 0.00), Vector3(0.12, 3.88, 0.34), mat_slate, false)
		c._box(root, Vector3(s * 1.495, 1.94, 0.01), Vector3(0.022, 3.88, 0.36), mat_brass, false)
		c._box(root, Vector3(s * 1.21, 1.50, 0.218), Vector3(0.18, 2.52, 0.018), mat_obsidian, false)
		for i in 9:
			var fy: float = 0.42 + float(i) * 0.27
			var dist_mid: float = absf(float(i) - 4.0) / 4.0
			var fw: float = lerpf(0.15, 0.06, dist_mid)
			c._box(root, Vector3(s * 1.21, fy, 0.232), Vector3(fw, 0.022, 0.014), mat_mint if (i % 2 == 0) else mat_brass, false)

	# Monumental double-tiered architectural crown + smooth 32-segment interference torus emblem
	c._box(root, Vector3(0.0, 4.08, 0.03), Vector3(2.88, 0.38, 0.38), mat_slate, false)
	c._box(root, Vector3(0.0, 4.28, 0.04), Vector3(2.96, 0.028, 0.42), mat_brass, false)
	_add_cyl(root, Vector3(0.0, 4.08, 0.222), 0.17, 0.024, Vector3(90.0, 0.0, 0.0), mat_obsidian, 32)
	_add_torus(root, Vector3(0.0, 4.08, 0.236), 0.145, 0.172, Vector3(90.0, 0.0, 0.0), mat_brass, 32)
	_add_torus(root, Vector3(0.0, 4.08, 0.238), 0.088, 0.106, Vector3(90.0, 0.0, 0.0), mat_mint, 32)
	_add_cyl(root, Vector3(0.0, 4.08, 0.240), 0.036, 0.018, Vector3(90.0, 0.0, 0.0), mat_mint, 20)

	# Door leaf: minimalist engraved brushed-brass Mach-Zehnder diamond interferometer frame
	var arm_len := 1.00
	var arm_dx := 0.32
	var arm_dy := 0.40
	var arm_angle := 51.3
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var rot_z: float = sx * sy * -arm_angle
			_add_rot_box(door_body, Vector3(sx * arm_dx, sy * arm_dy, 0.076), Vector3(arm_len, 0.036, 0.014), Vector3(0.0, 0.0, rot_z), mat_brass)
			_add_rot_box(door_body, Vector3(sx * arm_dx, sy * arm_dy, 0.084), Vector3(arm_len * 0.92, 0.012, 0.010), Vector3(0.0, 0.0, rot_z), mat_mint)
	_add_rot_box(door_body, Vector3(0.0, 0.0, 0.078), Vector3(0.18, 0.18, 0.016), Vector3(0.0, 0.0, 45.0), mat_obsidian)
	_add_rot_box(door_body, Vector3(0.0, 0.0, 0.086), Vector3(0.09, 0.09, 0.012), Vector3(0.0, 0.0, 45.0), mat_mint)


static func _build_trophy_gallery(c: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = 90.0
	c.chamber_root.add_child(root)

	c._box(root, Vector3(0, 0.45, 0), Vector3(5.6, 0.90, 0.72), c.mat_iron, true)
	c._box(root, Vector3(0, 0.92, 0), Vector3(5.7, 0.06, 0.78), c.mat_brass, false)

	var hdr := Label3D.new()
	hdr.text = "★ 自由工坊 · 极简大师奖杯展柜"
	hdr.font_size = 46
	hdr.pixel_size = 0.0034
	hdr.modulate = Color("#f0ca78")
	hdr.outline_size = 6
	hdr.outline_modulate = Color("#081414")
	hdr.position = Vector3(0.0, 2.45, -0.35)
	root.add_child(hdr)

	var ws_indices := [16, 17, 18, 31, 32, 33, 34]
	var ws_labels := ["17 校准台", "18 质谱仪", "19 自由圣殿", "32 合束腔", "33 雷达站", "34 方解石", "35 偏振圣殿"]
	for i in ws_indices.size():
		var widx: int = ws_indices[i]
		var rec: Dictionary = c.get_chamber_record(widx)
		var has_rec := rec.has("best_used")
		var best_u := int(rec.get("best_used", 0))
		var par_u: int = c.Catalog.get_solution_data(widx).size()
		var is_master := has_rec and best_u < par_u
		var x_off := (float(i) - 3.0) * 0.76

		var tmat := StandardMaterial3D.new()
		var tcol := Color("#46e0ff") if is_master else (Color("#f0ca78") if has_rec else Color("#334442"))
		tmat.albedo_color = tcol
		tmat.emission_enabled = has_rec
		tmat.emission = tcol
		tmat.emission_energy_multiplier = 1.45 if is_master else 0.95

		var pillar := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = 0.08
		pc.bottom_radius = 0.11
		pc.height = 0.56 if is_master else (0.40 if has_rec else 0.18)
		pillar.mesh = pc
		pillar.material_override = tmat
		pillar.position = Vector3(x_off, 0.95 + pc.height * 0.5, 0.0)
		root.add_child(pillar)

		var lbl := Label3D.new()
		var rec_line := ("★%d/%d件" % [best_u, par_u]) if has_rec else ("参考%d件" % par_u)
		lbl.text = "%s\n%s" % [ws_labels[i], rec_line]
		lbl.font_size = 24
		lbl.pixel_size = 0.0026
		lbl.modulate = tcol if has_rec else Color("#8aa09a")
		lbl.outline_size = 4
		lbl.outline_modulate = Color("#081414")
		lbl.position = Vector3(x_off, 1.78, 0.0)
		root.add_child(lbl)

	var inter: Node3D = c._make_interactable(root, "hub_trophy", "查看【全服极简解法排行榜 & 荣誉展柜】  [E / 左键]", Vector3(5.6, 1.9, 1.1))
	inter.position = Vector3(0.0, 1.2, 0.15)


static func _build_coop_wing_teaser(c: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = -90.0
	c.chamber_root.add_child(root)

	var warn_mat := StandardMaterial3D.new()
	warn_mat.albedo_color = Color("#5ce6ff")
	warn_mat.emission_enabled = true
	warn_mat.emission = Color("#5ce6ff")
	warn_mat.emission_energy_multiplier = 1.55

	c._box(root, Vector3(0.0, 1.5, 0.0), Vector3(2.8, 3.0, 0.22), c.mat_door, true)
	c._box(root, Vector3(-1.48, 1.5, 0.06), Vector3(0.22, 3.1, 0.30), c.mat_iron, true)
	c._box(root, Vector3(1.48, 1.5, 0.06), Vector3(0.22, 3.1, 0.30), c.mat_iron, true)
	c._box(root, Vector3(0.0, 3.14, 0.06), Vector3(3.18, 0.28, 0.34), c.mat_iron, true)
	c._box(root, Vector3(0.0, 3.14, 0.24), Vector3(1.8, 0.08, 0.05), warn_mat, false)

	var l1 := Label3D.new()
	l1.text = "SECTOR Ω  ·  双人协同测试翼 (CO-OP WING)"
	l1.font_size = 42
	l1.pixel_size = 0.0032
	l1.modulate = Color("#5ce6ff")
	l1.outline_size = 6
	l1.outline_modulate = Color("#081414")
	l1.position = Vector3(0.0, 3.60, 0.16)
	root.add_child(l1)

	var l2 := Label3D.new()
	l2.text = "[ ★ 局域网双人联机已开放 · 含 %d 间隔窗协同测试室 ★ ]" % c.CoopChambers.COOP_TITLES.size()
	l2.font_size = 34
	l2.pixel_size = 0.0030
	l2.modulate = Color("#93dfb6")
	l2.outline_size = 5
	l2.outline_modulate = Color("#081414")
	l2.position = Vector3(0.0, 2.25, 0.15)
	root.add_child(l2)

	var inter: Node3D = c._make_interactable(root, "hub_coop", "【SECTOR Ω 双人联机大厅】  [E / 左键] 创建 / 加入双人房间或进入双人测试室", Vector3(2.8, 2.8, 0.9))
	inter.position = Vector3(0.0, 1.4, 0.35)


static func _build_maxwell_plaque(c: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = 90.0
	c.chamber_root.add_child(root)

	c._box(root, Vector3(0, 0, -0.04), Vector3(3.4, 1.75, 0.08), c.mat_iron, false)
	c._box(root, Vector3(0, 0, 0.01), Vector3(3.2, 1.56, 0.03), c.mat_baffle, false)

	var eq := Label3D.new()
	eq.text = "FUNDAMENTAL LAWS OF OPTICS\n\nI = I₀ cos²θ   (Malus's Law)\n∇×E = -∂B/∂t   (Maxwell-Faraday)\nΔφ = 2π·ΔL / λ   (Coherent Phase)\nβ = V · B · L   (Faraday Rotation)"
	eq.font_size = 32
	eq.pixel_size = 0.0030
	eq.modulate = Color("#93dfb6")
	eq.outline_size = 4
	eq.outline_modulate = Color("#081414")
	eq.position = Vector3(0.0, 0.0, 0.04)
	root.add_child(eq)

	var inter: Node3D = c._make_interactable(root, "hub_maxwell", "阅读【光学定律铭牌】  [E / 左键] 触发实验室彩蛋笔记", Vector3(3.2, 1.6, 0.6))
	inter.position = Vector3(0.0, 0.0, 0.25)


static func _build_mood_lamp_console(c: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "HubMoodLampConsole"
	root.position = pos
	root.rotation_degrees.y = 180.0
	c.chamber_root.add_child(root)

	# Sleek laboratory control pedestal
	c._box(root, Vector3(0.0, 0.07, 0.0), Vector3(1.26, 0.14, 0.72), c.mat_iron, true)
	c._box(root, Vector3(0.0, 0.16, 0.0), Vector3(1.30, 0.04, 0.76), c.mat_brass, false)
	c._box(root, Vector3(0.0, 0.57, 0.0), Vector3(1.10, 0.80, 0.56), c.mat_enamel, true)
	c._box(root, Vector3(0.0, 1.00, 0.0), Vector3(1.16, 0.06, 0.62), c.mat_iron, false)
	c._box(root, Vector3(0.0, 1.04, 0.02), Vector3(1.02, 0.03, 0.48), c.mat_baffle, false)

	# 3 glowing RGB crystal buttons
	var btn_cols: Array[Color] = [Color("#ff5268"), Color("#46ff96"), Color("#46d8ff")]
	for i in range(3):
		var bx: float = (float(i) - 1.0) * 0.28
		var bezel := MeshInstance3D.new()
		var bcyl := CylinderMesh.new()
		bcyl.top_radius = 0.075
		bcyl.bottom_radius = 0.085
		bcyl.height = 0.035
		bezel.mesh = bcyl
		bezel.material_override = c.mat_brass
		bezel.position = Vector3(bx, 1.06, 0.10)
		root.add_child(bezel)

		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = btn_cols[i]
		bmat.emission_enabled = true
		bmat.emission = btn_cols[i]
		bmat.emission_energy_multiplier = 1.65
		var btn := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.052
		cm.bottom_radius = 0.062
		cm.height = 0.065
		cm.radial_segments = 6
		btn.mesh = cm
		btn.material_override = bmat
		btn.position = Vector3(bx, 1.095, 0.10)
		root.add_child(btn)

	# Brass halo cradle + glowing preview orb (synced with hub_aurora_mats!)
	var cradle := MeshInstance3D.new()
	var cr_cyl := CylinderMesh.new()
	cr_cyl.top_radius = 0.05
	cr_cyl.bottom_radius = 0.08
	cr_cyl.height = 0.16
	cradle.mesh = cr_cyl
	cradle.material_override = c.mat_brass
	cradle.position = Vector3(0.0, 1.12, -0.10)
	root.add_child(cradle)

	var halo := MeshInstance3D.new()
	var htorus := TorusMesh.new()
	htorus.inner_radius = 0.19
	htorus.outer_radius = 0.215
	halo.mesh = htorus
	halo.material_override = c.mat_brass
	halo.position = Vector3(0.0, 1.38, -0.10)
	halo.rotation_degrees.x = 72.0
	root.add_child(halo)

	var orb_col := Color("#46e0ff")
	if c.hub_aurora_mats.size() > 0:
		orb_col = c.hub_aurora_mats[0].albedo_color
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = orb_col
	orb_mat.roughness = 0.12
	orb_mat.emission_enabled = true
	orb_mat.emission = orb_col
	orb_mat.emission_energy_multiplier = 1.45
	c.hub_aurora_mats.append(orb_mat)

	var orb := MeshInstance3D.new()
	var osphere := SphereMesh.new()
	osphere.radius = 0.15
	osphere.height = 0.30
	orb.mesh = osphere
	orb.material_override = orb_mat
	orb.position = Vector3(0.0, 1.38, -0.10)
	root.add_child(orb)

	var hdr := Label3D.new()
	hdr.text = "RGB 氛围灯调色台"
	hdr.font_size = 36
	hdr.pixel_size = 0.0030
	hdr.modulate = Color("#f0ca78")
	hdr.outline_size = 5
	hdr.outline_modulate = Color("#081414")
	hdr.position = Vector3(0.0, 1.88, -0.05)
	root.add_child(hdr)

	var st_lbl := Label3D.new()
	st_lbl.text = "当前模式：极光循环" if c.hub_aurora_active else "当前模式：冷青洁净室"
	st_lbl.font_size = 26
	st_lbl.pixel_size = 0.0028
	st_lbl.modulate = Color("#8ef2ff")
	st_lbl.outline_size = 4
	st_lbl.outline_modulate = Color("#081414")
	st_lbl.position = Vector3(0.0, 1.72, -0.05)
	root.add_child(st_lbl)
	c.hub_mood_label = st_lbl

	var inter: Node3D = c._make_interactable(root, "hub_mood_lamp", "【RGB 氛围灯调色台】  [E / 左键] 切换大厅氛围灯光", Vector3(1.32, 1.70, 0.90))
	inter.position = Vector3(0.0, 0.92, 0.08)


static func _build_optical_chimes(c: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "HubOpticalChimes"
	root.position = pos
	root.rotation_degrees.y = 180.0
	c.chamber_root.add_child(root)

	# Precision optical resonance bench
	c._box(root, Vector3(0.0, 0.42, 0.0), Vector3(1.92, 0.84, 0.60), c.mat_iron, true)
	c._box(root, Vector3(0.0, 0.86, 0.0), Vector3(1.98, 0.05, 0.66), c.mat_brass, false)
	c._box(root, Vector3(0.0, 0.90, 0.0), Vector3(1.82, 0.03, 0.50), c.mat_baffle, false)

	var hdr := Label3D.new()
	hdr.text = "♪ 微型光学琴键  ·  石英谐振音叉台"
	hdr.font_size = 36
	hdr.pixel_size = 0.0030
	hdr.modulate = Color("#93dfb6")
	hdr.outline_size = 5
	hdr.outline_modulate = Color("#081414")
	hdr.position = Vector3(0.0, 1.88, -0.06)
	root.add_child(hdr)

	var note_names: Array[String] = ["C5", "E5", "G5", "C6"]
	var note_cols: Array[Color] = [Color("#5ce6ff"), Color("#52ffa8"), Color("#ffd15c"), Color("#ff6ec7")]
	var note_heights: Array[float] = [0.58, 0.50, 0.43, 0.36]

	for i in range(4):
		var x_off: float = (float(i) - 1.5) * 0.42
		var h_cry: float = note_heights[i]
		var col: Color = note_cols[i]

		# Brass socket
		var sock := MeshInstance3D.new()
		var scyl := CylinderMesh.new()
		scyl.top_radius = 0.095
		scyl.bottom_radius = 0.115
		scyl.height = 0.06
		sock.mesh = scyl
		sock.material_override = c.mat_brass
		sock.position = Vector3(x_off, 0.94, 0.0)
		root.add_child(sock)

		# Glowing hexagonal quartz tuning pillar
		var holder := Node3D.new()
		holder.position = Vector3(x_off, 0.97, 0.0)
		root.add_child(holder)

		var qmat := StandardMaterial3D.new()
		qmat.albedo_color = col
		qmat.roughness = 0.12
		qmat.metallic = 0.10
		qmat.emission_enabled = true
		qmat.emission = col
		qmat.emission_energy_multiplier = 1.15

		var crystal := MeshInstance3D.new()
		var qcyl := CylinderMesh.new()
		qcyl.top_radius = 0.062
		qcyl.bottom_radius = 0.072
		qcyl.height = h_cry
		qcyl.radial_segments = 6
		crystal.mesh = qcyl
		crystal.material_override = qmat
		crystal.position = Vector3(0.0, h_cry * 0.5, 0.0)
		holder.add_child(crystal)

		c.hub_chime_mats.append(qmat)
		c.hub_chime_nodes.append(holder)

		var nlbl := Label3D.new()
		nlbl.text = note_names[i]
		nlbl.font_size = 28
		nlbl.pixel_size = 0.0028
		nlbl.modulate = col
		nlbl.outline_size = 4
		nlbl.outline_modulate = Color("#081414")
		nlbl.position = Vector3(x_off, 0.98 + h_cry + 0.12, 0.05)
		root.add_child(nlbl)

		var inter: Node3D = c._make_interactable(
			root,
			"hub_chime_%d" % i,
			"【光学石英音叉 · %s】  [E / 左键] 敲击共鸣" % note_names[i],
			Vector3(0.34, 0.88, 0.48)
		)
		inter.position = Vector3(x_off, 1.28, 0.04)


static func _build_engineer_duck_desk(c: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "HubEngineerDuckDesk"
	root.position = pos
	root.rotation_degrees.y = 180.0
	c.chamber_root.add_child(root)

	# Cozy lab desk (tabletop + 4 legs + brass trim)
	c._box(root, Vector3(0.0, 0.78, 0.0), Vector3(1.56, 0.08, 0.74), c.mat_enamel, true)
	c._box(root, Vector3(0.0, 0.73, 0.0), Vector3(1.60, 0.03, 0.78), c.mat_brass, false)
	for lx in [-0.68, 0.68]:
		for lz in [-0.28, 0.28]:
			c._box(root, Vector3(lx, 0.37, lz), Vector3(0.08, 0.74, 0.08), c.mat_iron, true)
	# Solid under-desk blocker so player does not walk through desk
	c._box(root, Vector3(0.0, 0.42, -0.18), Vector3(1.32, 0.56, 0.06), c.mat_baffle, true)

	# --- Steaming Ceramic Coffee Mug (left side of desk) ---
	var mug_mat := StandardMaterial3D.new()
	mug_mat.albedo_color = Color("#f2eee4")
	mug_mat.roughness = 0.25
	var coffee_mat := StandardMaterial3D.new()
	coffee_mat.albedo_color = Color("#2e180c")
	coffee_mat.roughness = 0.15
	var steam_mat := StandardMaterial3D.new()
	steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.32)
	steam_mat.emission_enabled = true
	steam_mat.emission = Color(0.90, 0.96, 1.0)
	steam_mat.emission_energy_multiplier = 0.35

	var mug := MeshInstance3D.new()
	var mcyl := CylinderMesh.new()
	mcyl.top_radius = 0.062
	mcyl.bottom_radius = 0.056
	mcyl.height = 0.14
	mug.mesh = mcyl
	mug.material_override = mug_mat
	mug.position = Vector3(-0.46, 0.89, 0.08)
	root.add_child(mug)

	var brew := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.054
	bcyl.bottom_radius = 0.054
	bcyl.height = 0.01
	brew.mesh = bcyl
	brew.material_override = coffee_mat
	brew.position = Vector3(-0.46, 0.958, 0.08)
	root.add_child(brew)
	c._box(root, Vector3(-0.535, 0.89, 0.08), Vector3(0.036, 0.075, 0.022), mug_mat, false)

	for si in range(2):
		var puff := MeshInstance3D.new()
		var ps := SphereMesh.new()
		ps.radius = 0.032 + float(si) * 0.010
		ps.height = ps.radius * 2.0
		puff.mesh = ps
		puff.material_override = steam_mat
		puff.position = Vector3(-0.46 + float(si) * 0.02, 1.04 + float(si) * 0.085, 0.08)
		root.add_child(puff)

	# --- Lab Clipboard (right side of desk) ---
	var clip_root := Node3D.new()
	clip_root.position = Vector3(0.46, 0.83, 0.08)
	clip_root.rotation_degrees.y = -18.0
	root.add_child(clip_root)
	var paper_mat := StandardMaterial3D.new()
	paper_mat.albedo_color = Color("#eef2eb")
	paper_mat.roughness = 0.75
	c._box(clip_root, Vector3(0.0, 0.0, 0.0), Vector3(0.28, 0.018, 0.36), c.mat_iron, false)
	c._box(clip_root, Vector3(0.0, 0.012, 0.01), Vector3(0.23, 0.008, 0.30), paper_mat, false)
	c._box(clip_root, Vector3(0.0, 0.022, -0.145), Vector3(0.11, 0.018, 0.038), c.mat_brass, false)

	# --- Procedural 3D Rubber Duck wearing Mini Laser-Safety Goggles! ---
	var duck := Node3D.new()
	duck.name = "DebugRubberDuck"
	duck.position = Vector3(0.0, 0.82, 0.02)
	root.add_child(duck)
	c.hub_duck_node = duck

	var duck_mat := StandardMaterial3D.new()
	duck_mat.albedo_color = Color("#ffd830")
	duck_mat.roughness = 0.28
	var beak_mat := StandardMaterial3D.new()
	beak_mat.albedo_color = Color("#ff7a18")
	beak_mat.roughness = 0.32
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color("#121418")
	eye_mat.roughness = 0.12
	var goggle_lens_mat := StandardMaterial3D.new()
	goggle_lens_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	goggle_lens_mat.albedo_color = Color(0.18, 0.96, 0.78, 0.78)
	goggle_lens_mat.emission_enabled = true
	goggle_lens_mat.emission = Color("#36ffd0")
	goggle_lens_mat.emission_energy_multiplier = 1.25

	# Plump duck body
	var body := MeshInstance3D.new()
	var bsph := SphereMesh.new()
	bsph.radius = 0.125
	bsph.height = 0.25
	body.mesh = bsph
	body.scale = Vector3(1.0, 0.82, 1.22)
	body.material_override = duck_mat
	body.position = Vector3(0.0, 0.10, -0.02)
	duck.add_child(body)

	# Tail tuft & side wings
	var tail := MeshInstance3D.new()
	var tbox := BoxMesh.new()
	tbox.size = Vector3(0.06, 0.06, 0.09)
	tail.mesh = tbox
	tail.material_override = duck_mat
	tail.position = Vector3(0.0, 0.145, -0.15)
	tail.rotation_degrees.x = 32.0
	duck.add_child(tail)

	for sx in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var wsph := SphereMesh.new()
		wsph.radius = 0.055
		wsph.height = 0.11
		wing.mesh = wsph
		wing.scale = Vector3(0.45, 0.75, 1.35)
		wing.material_override = duck_mat
		wing.position = Vector3(sx * 0.118, 0.115, -0.02)
		duck.add_child(wing)

	# Round duck head
	var head := MeshInstance3D.new()
	var hsph := SphereMesh.new()
	hsph.radius = 0.092
	hsph.height = 0.184
	head.mesh = hsph
	head.material_override = duck_mat
	head.position = Vector3(0.0, 0.245, 0.065)
	duck.add_child(head)

	# Orange beak
	var beak := MeshInstance3D.new()
	var bksph := SphereMesh.new()
	bksph.radius = 0.044
	bksph.height = 0.088
	beak.mesh = bksph
	beak.scale = Vector3(1.15, 0.48, 1.35)
	beak.material_override = beak_mat
	beak.position = Vector3(0.0, 0.232, 0.155)
	duck.add_child(beak)

	# Tiny black eyes
	for sx in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var esph := SphereMesh.new()
		esph.radius = 0.014
		esph.height = 0.028
		eye.mesh = esph
		eye.material_override = eye_mat
		eye.position = Vector3(sx * 0.042, 0.272, 0.140)
		duck.add_child(eye)

	# Mini Laser-Safety Goggles perched on head!
	var strap := MeshInstance3D.new()
	var storus := TorusMesh.new()
	storus.inner_radius = 0.084
	storus.outer_radius = 0.096
	strap.mesh = storus
	strap.material_override = c.mat_iron
	strap.position = Vector3(0.0, 0.275, 0.065)
	strap.rotation_degrees.x = -12.0
	duck.add_child(strap)

	for sx in [-1.0, 1.0]:
		c._box(duck, Vector3(sx * 0.042, 0.278, 0.155), Vector3(0.046, 0.036, 0.018), c.mat_iron, false)
		c._box(duck, Vector3(sx * 0.042, 0.278, 0.163), Vector3(0.036, 0.026, 0.010), goggle_lens_mat, false)
	c._box(duck, Vector3(0.0, 0.278, 0.156), Vector3(0.022, 0.012, 0.014), c.mat_iron, false)

	var hdr := Label3D.new()
	hdr.text = "首席工程师的咖啡桌  ·  光路调试小黄鸭"
	hdr.font_size = 34
	hdr.pixel_size = 0.0029
	hdr.modulate = Color("#ffd866")
	hdr.outline_size = 5
	hdr.outline_modulate = Color("#081414")
	hdr.position = Vector3(0.0, 1.66, -0.05)
	root.add_child(hdr)

	var inter: Node3D = c._make_interactable(root, "hub_duck", "【光路调试小黄鸭】  [E / 左键] 捏一下小黄鸭听取光学调试忠告", Vector3(1.52, 1.38, 0.88))
	inter.position = Vector3(0.0, 0.96, 0.06)


static func _build_holo_stats_terminal(c: Node3D, pos: Vector3, cleared_cnt: int, unlocked_tools: int) -> void:
	var root := Node3D.new()
	root.name = "HubHoloStatsTerminal"
	root.position = pos
	root.rotation_degrees.y = 155.0
	c.chamber_root.add_child(root)

	# Heavy cylindrical base + glowing cyan ring
	var base := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.38
	bcyl.bottom_radius = 0.44
	bcyl.height = 0.14
	base.mesh = bcyl
	base.material_override = c.mat_iron
	base.position = Vector3(0.0, 0.07, 0.0)
	root.add_child(base)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("#46e0ff")
	ring_mat.emission_enabled = true
	ring_mat.emission = Color("#46e0ff")
	ring_mat.emission_energy_multiplier = 1.4
	var ring := MeshInstance3D.new()
	var rtorus := TorusMesh.new()
	rtorus.inner_radius = 0.39
	rtorus.outer_radius = 0.42
	ring.mesh = rtorus
	ring.material_override = ring_mat
	ring.position = Vector3(0.0, 0.14, 0.0)
	root.add_child(ring)

	# Stanchion pillars + solid body
	c._box(root, Vector3(0.0, 0.56, -0.06), Vector3(0.46, 0.84, 0.24), c.mat_enamel, true)
	c._box(root, Vector3(-0.58, 1.42, -0.04), Vector3(0.08, 1.12, 0.10), c.mat_iron, false)
	c._box(root, Vector3(0.58, 1.42, -0.04), Vector3(0.08, 1.12, 0.10), c.mat_iron, false)
	c._box(root, Vector3(0.0, 1.98, -0.04), Vector3(1.26, 0.08, 0.12), c.mat_brass, false)
	c._box(root, Vector3(0.0, 0.98, -0.04), Vector3(1.26, 0.08, 0.12), c.mat_brass, false)

	# Translucent holographic display glass
	var holo_mat := StandardMaterial3D.new()
	holo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	holo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	holo_mat.albedo_color = Color(0.16, 0.82, 0.96, 0.20)
	holo_mat.emission_enabled = true
	holo_mat.emission = Color("#34d8ff")
	holo_mat.emission_energy_multiplier = 0.72
	c._box(root, Vector3(0.0, 1.48, -0.02), Vector3(1.12, 0.90, 0.03), holo_mat, false)

	var hdr := Label3D.new()
	hdr.text = "HOLO-LOG  ·  全息光速计数器"
	hdr.font_size = 34
	hdr.pixel_size = 0.0029
	hdr.modulate = Color("#5ce6ff")
	hdr.outline_size = 5
	hdr.outline_modulate = Color("#081414")
	hdr.position = Vector3(0.0, 2.20, 0.04)
	root.add_child(hdr)

	var st := Label3D.new()
	st.text = "实验室访客实时档案\n\n已通关测试室：%d / %d\n大厅便携元件：%d / 7\nc = 299,792,458 m/s" % [cleared_cnt, c.CHAMBER_TITLES.size(), unlocked_tools]
	st.font_size = 28
	st.pixel_size = 0.0027
	st.modulate = Color("#d8fbff")
	st.outline_size = 4
	st.outline_modulate = Color("#061820")
	st.position = Vector3(0.0, 1.48, 0.03)
	root.add_child(st)
	c.hub_stats_label = st

	var inter: Node3D = c._make_interactable(root, "hub_stats", "【全息光速计数器 / 访客日志】  [E / 左键] 切换实时统计与光速冷知识", Vector3(1.32, 2.15, 0.85))
	inter.position = Vector3(0.0, 1.25, 0.14)


static func _build_sandbox_terminal(c: Node3D, pos: Vector3) -> void:
	# South-East Sandbox Lab Entry Terminal (enter Free Optical Sandbox / Custom Level Editor!)
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = 148.0
	c.chamber_root.add_child(root)

	c._box(root, Vector3(0.0, 0.48, 0.0), Vector3(0.86, 0.96, 0.56), c.mat_iron, true)
	c._box(root, Vector3(0.0, 0.98, 0.0), Vector3(0.92, 0.04, 0.62), c.mat_brass, false)
	var screen_mat: StandardMaterial3D = _make_glow(Color("#ffcb6b"), 1.15)
	c._box(root, Vector3(0.0, 1.48, -0.06), Vector3(0.94, 0.66, 0.06), c.mat_iron, false)
	c._box(root, Vector3(0.0, 1.48, -0.02), Vector3(0.86, 0.58, 0.03), screen_mat, false)

	var lbl := Label3D.new()
	lbl.text = "SANDBOX LAB\n自由光学沙盒\n自定义关卡编辑器"
	lbl.font_size = 34
	lbl.pixel_size = 0.0031
	lbl.modulate = Color("#0c1816")
	lbl.outline_size = 2
	lbl.outline_modulate = Color("#ffe599")
	lbl.position = Vector3(0.0, 1.48, 0.02)
	root.add_child(lbl)

	var inter: Node3D = c._make_interactable(root, "hub_sandbox", "自由光学沙盒终端  [E / 左键] 进入自由沙盒与自定义关卡编辑器", Vector3(1.1, 2.0, 0.85))
	inter.position = Vector3(0.0, 1.1, 0.2)


static func _build_vanity_mirror(c: Node3D, pos: Vector3) -> void:
	# Full-Length Real-Time Planar Vanity Mirror (reflects Layer 1 Hub + Layer 2 Local Player Body + Co-op Partner!)
	var root := Node3D.new()
	root.name = "HubVanityMirror"
	root.position = pos
	root.rotation_degrees.y = 180.0
	c.chamber_root.add_child(root)

	var mirror_w := 1.80
	var mirror_h := 2.36
	var mirror_cy := 1.32
	var glass_z := 0.06
	c.hub_mirror_center = Vector3(pos.x, mirror_cy, pos.z - glass_z)
	c.hub_mirror_size = Vector2(mirror_w, mirror_h)

	var mat_slate: StandardMaterial3D = _make_mat(Color(0.11, 0.13, 0.145), 0.52, 0.36)
	var mat_bulb: StandardMaterial3D = _make_glow(Color("#fff2cc"), 1.65, 0.18)
	var mat_strip: StandardMaterial3D = _make_glow(Color("#c8f4ff"), 0.85, 0.22)

	# Heavy floor plinth & monolithic backing chassis
	c._box(root, Vector3(0.0, 0.06, 0.04), Vector3(2.14, 0.12, 0.28), c.mat_iron, true)
	c._box(root, Vector3(0.0, 0.125, 0.04), Vector3(2.16, 0.02, 0.30), c.mat_brass, false)
	c._box(root, Vector3(0.0, mirror_cy, -0.01), Vector3(2.02, 2.56, 0.12), mat_slate, true)

	# Brushed-brass perimeter mirror frame
	c._box(root, Vector3(-0.95, mirror_cy, 0.06), Vector3(0.10, 2.48, 0.08), c.mat_brass, false)
	c._box(root, Vector3(0.95, mirror_cy, 0.06), Vector3(0.10, 2.48, 0.08), c.mat_brass, false)
	c._box(root, Vector3(0.0, 2.55, 0.06), Vector3(2.04, 0.12, 0.10), c.mat_brass, false)
	c._box(root, Vector3(0.0, 0.13, 0.06), Vector3(2.04, 0.08, 0.10), c.mat_brass, false)

	# Subtle side accent light strips + 7 warm Hollywood/Lab vanity bulbs across the top cornice
	c._box(root, Vector3(-0.905, mirror_cy, 0.095), Vector3(0.016, 2.34, 0.014), mat_strip, false)
	c._box(root, Vector3(0.905, mirror_cy, 0.095), Vector3(0.016, 2.34, 0.014), mat_strip, false)
	for bi in range(7):
		var bx := lerpf(-0.78, 0.78, float(bi) / 6.0)
		var bulb := MeshInstance3D.new()
		var bs := SphereMesh.new()
		bs.radius = 0.036
		bs.height = 0.072
		bulb.mesh = bs
		bulb.material_override = mat_bulb
		bulb.position = Vector3(bx, 2.55, 0.115)
		root.add_child(bulb)

	# Warm front vanity fill light so researcher face, lab coat, and puppy ears look bright in reflection
	var vlight := OmniLight3D.new()
	vlight.position = Vector3(0.0, 2.25, 1.05)
	vlight.light_color = Color("#fff4df")
	vlight.light_energy = 0.90
	vlight.omni_range = 4.6
	root.add_child(vlight)

	# Real-Time Planar Reflection SubViewport + Off-Axis Frustum Camera (High-Res 1536x2016 + 4x MSAA)
	var vp := SubViewport.new()
	vp.name = "HubMirrorViewport"
	vp.size = Vector2i(1536, 2016)
	vp.scaling_3d_scale = 1.0
	vp.msaa_3d = Viewport.MSAA_4X
	vp.use_debanding = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.own_world_3d = false
	root.add_child(vp)

	var mcam := Camera3D.new()
	mcam.name = "HubMirrorCamera"
	mcam.cull_mask = 11 # Layer 1 (Hub world & Co-op partner) + Layer 2 (Local body) + Layer 8 (Local head); excludes Layer 4 (mirror quad)
	mcam.current = true
	vp.add_child(mcam)
	c.hub_mirror_vp = vp
	c.hub_mirror_cam = mcam

	# Silvered Optical Mirror Surface Quad (Layer 4, horizontally flipped UV for true mirror reflection!)
	var glass := MeshInstance3D.new()
	glass.name = "HubMirrorGlass"
	var qm := QuadMesh.new()
	qm.size = Vector2(mirror_w, mirror_h)
	glass.mesh = qm
	glass.position = Vector3(0.0, mirror_cy, glass_z)
	glass.layers = 4
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	gmat.albedo_texture = vp.get_texture()
	gmat.albedo_color = Color(0.97, 0.99, 1.0)
	gmat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	gmat.uv1_offset = Vector3(1.0, 0.0, 0.0)
	glass.material_override = gmat
	root.add_child(glass)

	# Signage & Live Outfit Indicator
	var hdr := Label3D.new()
	hdr.text = "OPTICAL VANITY MIRROR  ·  大厅光学全身镜"
	hdr.font_size = 34
	hdr.pixel_size = 0.0029
	hdr.modulate = Color("#f6cf7a")
	hdr.outline_size = 5
	hdr.outline_modulate = Color("#081414")
	hdr.position = Vector3(0.0, 2.92, 0.08)
	root.add_child(hdr)

	var sub := Label3D.new()
	sub.font_size = 26
	sub.pixel_size = 0.0027
	sub.modulate = Color("#d2f7ff")
	sub.outline_size = 4
	sub.outline_modulate = Color("#081414")
	sub.position = Vector3(0.0, 2.71, 0.08)
	root.add_child(sub)
	c.hub_mirror_label = sub
	c._refresh_hub_mirror_label()

	# Interactive Try-On Trigger
	var inter: Node3D = c._make_interactable(root, "hub_mirror", "【大厅光学全身镜】  [E / 左键] 试穿切换研究员造型（含 🐶 小狗 / 🐱 猫猫研究员）", Vector3(1.96, 2.50, 0.45))
	inter.position = Vector3(0.0, 1.32, 0.24)
