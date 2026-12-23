extends RefCounted
## Sector Ω: Dedicated 2-Player Co-op Chambers (Glass-Partition Wing Coordination!)
## - Transparent glass walls block players (collision_layer = 4) while laser beams pass 100% cleanly through (layer 1)!

const COOP_TITLES: Array[String] = [
	"Ω-01 · 双翼协同折光 (隔窗接力)",
	"Ω-02 · 隔窗偏振合束 (双翼偏振)",
	"Ω-03 · 双人同步干涉仪 (南北双臂协同)",
	"Ω-04 · 隔窗折返乒乓 (往返三穿玻璃)",
	"Ω-05 · 双翼分光棱镜库 (红绿蓝三色分拣)",
	"Ω-06 · 双翼滑轨穿越 (隔窗窄缝对齐)",
	"Ω-07 · 法拉第单向回廊 (双翼非互易返射)",
	"Ω-08 · 方解石双折射握手 (o光e光分拣)",
	"Ω-09 · 欧米茄圣殿 Ⅰ · 双翼便携偏振合束",
	"Ω-10 · 隔窗霓虹合色 (蓝绿品红四靶)",
	"Ω-11 · 隔窗马吕斯搭桥 (正交偏振破壁)",
	"Ω-12 · 南北迈克尔逊协作 (λ/4 往返干涉)",
	"Ω-13 · 双翼量子擦除器 (南北路径擦除)",
	"Ω-14 · 双翼便携彩虹工坊 (三色无损合白)",
	"Ω-15 · 欧米茄终极相干圣殿 (隔离 × 干涉总决战)",
	"Ω-16 · 双翼便携磁光工坊 (便携法拉第 × 偏振四靶)",
	"Ω-17 · 双翼便携双折射工坊 (便携方解石 × 南北四靶)",
]


static func get_glass_axis(coop_idx: int) -> String:
	# "z" = horizontal glass wall along Z = 0 (North P1 / South P2)
	# "x" = vertical glass wall along X = 0 (West P1 / East P2)
	if coop_idx in [2, 5, 11, 12, 16]:
		return "z"
	return "x"


static func get_music_theme(coop_idx: int) -> String:
	match coop_idx:
		0, 3, 4, 5, 9:
			return "basic"
		1, 6, 7, 10:
			return "polarization"
		8, 13, 15, 16:
			return "workshop"
		_:
			return "wave"


static func _add_glass_partition(c: Node3D, pos: Vector3, size: Vector3) -> void:
	# Blocks players (layer 4) while letting laser beams (mask 1) pass straight through!
	if is_instance_valid(c.player):
		c.player.collision_mask = c.player.collision_mask | 4
	var root := StaticBody3D.new()
	root.position = pos
	root.collision_layer = 4
	root.collision_mask = 0
	c.chamber_root.add_child(root)
	c.coop_glass_wall = root

	var gmat := StandardMaterial3D.new()
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	gmat.render_priority = 1
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gmat.albedo_color = Color(0.55, 0.88, 1.0, 0.12)
	gmat.roughness = 0.06
	gmat.metallic = 0.18
	gmat.emission_enabled = true
	gmat.emission = Color(0.25, 0.72, 0.92)
	gmat.emission_energy_multiplier = 0.20

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = gmat
	root.add_child(mi)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	root.add_child(col)

	# Sleek brass top & bottom glass partition mullions
	c._box(root, Vector3(0, -size.y * 0.5 + 0.05, 0), Vector3(size.x + 0.04, 0.10, size.z + 0.04), c.mat_brass, false)
	c._box(root, Vector3(0, size.y * 0.5 - 0.05, 0), Vector3(size.x + 0.04, 0.10, size.z + 0.04), c.mat_brass, false)


static func get_spawn_for_peer(coop_idx: int, is_p2: bool) -> Dictionary:
	if get_glass_axis(coop_idx) == "z":
		return {"pos": Vector3(0.0, 0.05, 4.6 if is_p2 else -4.6), "yaw": 0.0 if is_p2 else 180.0}
	return {"pos": Vector3(4.5 if is_p2 else -4.5, 0.05, 4.6), "yaw": 15.0 if is_p2 else -15.0}


static func get_solution_data(coop_idx: int) -> Dictionary:
	match coop_idx:
		0:
			return {"m_p1_a": 225.0, "m_p1_b": 45.0, "s_p2": 225.0}
		1:
			return {"hwp_p1": 22.5, "f_p2_n": "red", "f_p2_s": "green"}
		2:
			return {"hwp_p2": 45.0, "phase_p1": true}
		3:
			return {"m_p2_a": 225.0, "m_p2_b": 315.0, "m_p1_a": 135.0, "s_p1": 45.0, "f_p2": "blue"}
		4:
			return {"d_p1": {"angle": 225.0, "coat": "red"}, "m_p1_r": 45.0, "d_p2": {"angle": 225.0, "coat": "green"}}
		5:
			return {"rm_p2": 0.0, "rm_p1": 0.0, "f_p1": "green"}
		6:
			return {"far_p1": true, "s_p2": 270.0, "hwp_p2": 22.5}
		7:
			return {"hwp_p1": 22.5, "cal_p1": 1.0, "f_p2_o": "blue", "m_p2_e": 225.0, "f_p2_e": "red"}
		8:
			return {
				"p1_hwp": {"pos": Vector3(-4.2, 1.2, 2.5), "angle": 90.0, "axis": 22.5},
				"p1_pbs": {"pos": Vector3(-2.0, 1.2, 2.5), "angle": 225.0},
				"p1_dich": {"pos": Vector3(-2.0, 1.2, 0.0), "angle": 135.0, "coat": "red"},
				"p2_dich": {"pos": Vector3(3.5, 1.2, 2.5), "angle": 225.0, "coat": "red"},
				"p2_pbs": {"pos": Vector3(3.5, 1.2, -2.5), "angle": 225.0},
			}
		9:
			return {
				"d_p1_a": {"angle": 225.0, "coat": "blue"},
				"s_p1_b": 45.0,
				"d_p2_a": {"angle": 225.0, "coat": "red"},
				"s_p2_mix": 225.0,
			}
		10:
			return {
				"s_p1": 225.0,
				"m_p1": 45.0,
				"pol_p1_bridge": {"axis": 45.0, "enabled": true},
				"f_p2_n": "red",
				"hwp_p2": 45.0,
			}
		11:
			return {
				"s_m": 225.0,
				"m_p1_n": 0.0,
				"m_p2_e": 270.0,
				"qphase_p2": true,
			}
		12:
			return {
				"m1_p1": 45.0,
				"phase_p1": false,
				"pol_erase_p1": {"axis": 45.0, "enabled": true},
				"hwp_p2": 0.0,
				"m2_p2": 225.0,
			}
		13:
			return {
				"p1_d1": {"pos": Vector3(-4.0, 1.2, 0.0), "angle": 45.0, "coat": "green"},
				"p1_d2": {"pos": Vector3(-2.0, 1.2, 0.0), "angle": 135.0, "coat": "blue"},
				"p2_s1": {"pos": Vector3(2.5, 1.2, 0.0), "angle": 225.0},
				"p2_d1": {"pos": Vector3(5.0, 1.2, 0.0), "angle": 135.0, "coat": "red"},
			}
		14:
			return {
				"faraday_p1": true,
				"s_p2_iso": 135.0,
				"m_p2_back": 270.0,
				"m_n1": 45.0,
				"phase_p1": true,
				"hwp_p2_n": 0.0,
				"m_n2": 225.0,
			}
		15:
			return {
				"p1_pbs": {"pos": Vector3(-4.0, 1.2, 2.0), "angle": 315.0},
				"p1_far": {"pos": Vector3(-2.0, 1.2, 2.0), "angle": 90.0, "enabled": true},
				"p1_dich": {"pos": Vector3(-4.0, 1.2, -1.5), "angle": 135.0, "coat": "blue"},
				"p2_s1": {"pos": Vector3(2.5, 1.2, 2.0), "angle": 270.0},
				"p2_hwp": {"pos": Vector3(4.5, 1.2, 2.0), "angle": 90.0, "axis": 22.5},
				"p2_d1": {"pos": Vector3(6.0, 1.2, 2.0), "angle": 225.0, "coat": "red"},
			}
		_:
			return {
				"p2_hwp": {"pos": Vector3(-4.4, 1.2, 2.5), "angle": 90.0, "axis": 22.5},
				"p2_cal": {"pos": Vector3(-2.2, 1.2, 2.5), "angle": 90.0, "flip": 1.0},
				"p2_m1": {"pos": Vector3(0.0, 1.2, 2.5), "angle": 225.0},
				"p2_m2": {"pos": Vector3(4.0, 1.2, 1.55), "angle": 225.0},
				"p1_d1": {"pos": Vector3(0.0, 1.2, -3.0), "angle": 135.0, "coat": "red"},
				"p1_d2": {"pos": Vector3(4.0, 1.2, -3.0), "angle": 45.0, "coat": "green"},
			}


static func build_coop(c: Node3D, coop_idx: int, is_p2: bool) -> void:
	match coop_idx:
		0: build_coop_01(c, is_p2)
		1: build_coop_02(c, is_p2)
		2: build_coop_03(c, is_p2)
		3: build_coop_04(c, is_p2)
		4: build_coop_05(c, is_p2)
		5: build_coop_06(c, is_p2)
		6: build_coop_07(c, is_p2)
		7: build_coop_08(c, is_p2)
		8: build_coop_09(c, is_p2)
		9: build_coop_10(c, is_p2)
		10: build_coop_11(c, is_p2)
		11: build_coop_12(c, is_p2)
		12: build_coop_13(c, is_p2)
		13: build_coop_14(c, is_p2)
		14: build_coop_15(c, is_p2)
		15: build_coop_16(c, is_p2)
		_: build_coop_17(c, is_p2)


static func build_coop_01(c: Node3D, is_p2: bool) -> void:
	# [Ω-01] Dual-Wing Relay: Glass wall along X=0 divides P1 (West) & P2 (East)!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω1", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(0, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1): Emitter -> m_p1_a (225°) -> m_p1_b (45° across glass wall!)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 1.5), Vector3.RIGHT)
	c._add_bench(Vector3(-4.5, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p1_a", Vector3(-4.5, c.OPTIC_Y, 1.5), 180.0, 15.0)
	c._add_bench(Vector3(-4.5, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p1_b", Vector3(-4.5, c.OPTIC_Y, -2.5), 0.0, 15.0)

	# East Wing (P2): Splitter s_p2 (225°) splits to North & East targets!
	c._add_bench(Vector3(3.5, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_p2", Vector3(3.5, c.OPTIC_Y, -2.5), 180.0, 15.0)
	c._add_receiver("r_north", Vector3(3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0)
	c._add_receiver("r_east", Vector3(7.78, c.OPTIC_Y, -2.5), -90.0, "any", 0.0, 10.0)


static func build_coop_02(c: Node3D, is_p2: bool) -> void:
	# [Ω-02] Glass-Wall Polarization Relay: P1 splits 90° H (North) & 0° V (South); P2 filters Red/Green & losslessly merges Yellow!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω2", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(1, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-6.0, 0.0, 0.0), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-6.0, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-4.4, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_p1", Vector3(-4.4, c.OPTIC_Y, 0.0), 90.0, 0.0)
	c._add_bench(Vector3(-2.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_p1", Vector3(-2.5, c.OPTIC_Y, 0.0), 225.0)
	c._add_bench(Vector3(-2.5, 0.0, -3.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p1_n", Vector3(-2.5, c.OPTIC_Y, -3.0), 45.0, 15.0)
	c.controls.erase("m_p1_n")

	# East Wing (P2)
	c._add_bench(Vector3(2.0, 0.0, -3.0), Vector3(0.95, 0.96, 0.95))
	c._add_filter_slot("f_p2_n", Vector3(2.0, c.OPTIC_Y, -3.0), 90.0, "clear", true)
	c._add_bench(Vector3(4.5, 0.0, -3.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p2_n", Vector3(4.5, c.OPTIC_Y, -3.0), 315.0, 15.0)
	c.controls.erase("m_p2_n")

	c._add_bench(Vector3(2.0, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_filter_slot("f_p2_s", Vector3(2.0, c.OPTIC_Y, 0.0), 90.0, "clear", true)
	c._add_bench(Vector3(4.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_merge", Vector3(4.5, c.OPTIC_Y, 0.0), 135.0)

	c._add_receiver("r_east_yel", Vector3(7.78, c.OPTIC_Y, 0.0), -90.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 0.0), 0.45)


static func build_coop_03(c: Node3D, is_p2: bool) -> void:
	# [Ω-03] Co-op Synchronized MZI: Horizontal glass wall along Z=0 divides North Wing (P1) & South Wing (P2)!
	# P1 controls Upper Arm Phase Shifter; P2 controls Lower Arm HWP -> must coordinate to lock DARK East & light High-Energy North!
	c.coherent_mode = true
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω3", INF, -5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(15.8, 3.8, 0.12))
	var sp := get_spawn_for_peer(2, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# South Wing (P2): Emitter + s1 + Lower Arm HWP + m2
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 2.0), Vector3.RIGHT)
	c._add_bench(Vector3(-5.8, 0.0, 2.0), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-5.8, c.OPTIC_Y, 2.0), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-4.0, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s1", Vector3(-4.0, c.OPTIC_Y, 2.0), 225.0, 15.0)
	c.controls.erase("s1")

	c._add_bench(Vector3(-0.5, 0.0, 2.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_p2", Vector3(-0.5, c.OPTIC_Y, 2.0), 90.0, 0.0)
	c._add_bench(Vector3(3.5, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m2", Vector3(3.5, c.OPTIC_Y, 2.0), 225.0, 15.0)
	c.controls.erase("m2")

	# North Wing (P1): m1 + locked 45° HWP + phase_p1 + recombiner s2 + targets!
	c._add_bench(Vector3(-4.0, 0.0, -2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m1", Vector3(-4.0, c.OPTIC_Y, -2.0), 45.0, 15.0)
	c.controls.erase("m1")
	c._add_bench(Vector3(-1.5, 0.0, -2.0), Vector3(0.9, 0.96, 0.9))
	c._add_hwp("hwp_mark", Vector3(-1.5, c.OPTIC_Y, -2.0), 90.0, 45.0)
	c.controls.erase("hwp_mark")
	c._add_bench(Vector3(1.0, 0.0, -2.0), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase_p1", Vector3(1.0, c.OPTIC_Y, -2.0), 90.0, false, 180.0)
	c._add_bench(Vector3(3.5, 0.0, -2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s2", Vector3(3.5, c.OPTIC_Y, -2.0), 225.0, 15.0)
	c.controls.erase("s2")

	c._add_receiver("r_north_high", Vector3(3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.45)
	c._add_receiver("r_dark_e", Vector3(7.78, c.OPTIC_Y, -2.0), -90.0, "dark", 0.0, 10.0)


static func build_coop_04(c: Node3D, is_p2: bool) -> void:
	# [Ω-04] Glass Ping-Pong: Beam crosses X=0 glass wall THREE times (P1 -> P2 -> P1 -> P2)!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω4", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(3, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Emitter shoots East straight across glass to P2!
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 3.5), Vector3.RIGHT)

	# East Wing (P2): m_p2_a (225°) -> North to m_p2_b (315°) -> West BACK across glass!
	c._add_bench(Vector3(4.0, 0.0, 3.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p2_a", Vector3(4.0, c.OPTIC_Y, 3.5), 180.0, 15.0)
	c._add_bench(Vector3(4.0, 0.0, 0.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p2_b", Vector3(4.0, c.OPTIC_Y, 0.5), 270.0, 15.0)

	# West Wing (P1): m_p1_a (135°) -> North to s_p1 (45°) -> North target + East 3rd crossing!
	c._add_bench(Vector3(-4.0, 0.0, 0.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p1_a", Vector3(-4.0, c.OPTIC_Y, 0.5), 90.0, 15.0)
	c._add_bench(Vector3(-4.0, 0.0, -3.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_p1", Vector3(-4.0, c.OPTIC_Y, -3.0), 0.0, 15.0)
	c._add_receiver("r_north_p1", Vector3(-4.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0)

	# East Wing (P2): Blue filter -> East Blue target!
	c._add_bench(Vector3(2.5, 0.0, -3.0), Vector3(0.95, 0.96, 0.95))
	c._add_filter_slot("f_p2", Vector3(2.5, c.OPTIC_Y, -3.0), 90.0, "clear", true)
	c._add_receiver("r_east_blu", Vector3(7.78, c.OPTIC_Y, -3.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))


static func build_coop_05(c: Node3D, is_p2: bool) -> void:
	# [Ω-05] Dichroic RGB Cascade: P1 peels Red & routes North-East; P2 splits remaining Cyan into Green (North) & Blue (East)!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω5", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(4, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1): White Emitter -> Dichroic d_p1 (225°, coat="red") -> Red North to m_p1_r (45°) -> East across glass!
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 2.5), Vector3.RIGHT)
	c._add_bench(Vector3(-3.5, 0.0, 2.5), Vector3(1.0, 0.96, 1.0))
	c._add_dichroic_splitter("d_p1", Vector3(-3.5, c.OPTIC_Y, 2.5), 180.0, 15.0, "all", true)
	c._add_bench(Vector3(-3.5, 0.0, -3.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p1_r", Vector3(-3.5, c.OPTIC_Y, -3.0), 0.0, 15.0)

	# East Wing (P2): Cyan arrives at d_p2 (225°, coat="green") -> Green North, Blue East!
	c._add_bench(Vector3(3.5, 0.0, 2.5), Vector3(1.0, 0.96, 1.0))
	c._add_dichroic_splitter("d_p2", Vector3(3.5, c.OPTIC_Y, 2.5), 180.0, 15.0, "all", true)

	c._add_receiver("r_east_red", Vector3(7.78, c.OPTIC_Y, -3.0), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))
	c._add_receiver("r_north_grn", Vector3(3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))
	c._add_receiver("r_east_blu", Vector3(7.78, c.OPTIC_Y, 2.5), -90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))


static func build_coop_06(c: Node3D, is_p2: bool) -> void:
	# [Ω-06] Dual-Wing Rail Alignment: Horizontal glass along Z=0 (North P1 / South P2) with narrow central aperture at X=0!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω6", INF, -5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(15.8, 3.8, 0.12))
	var sp := get_spawn_for_peer(5, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# Twin concrete baffles along Z=0 leaving a crisp 1.6m glass aperture centered at X=0!
	c._add_baffle(Vector3(-4.4, 1.9, 0.0), Vector3(7.2, 3.8, 0.55))
	c._add_baffle(Vector3(4.4, 1.9, 0.0), Vector3(7.2, 3.8, 0.55))

	# South Wing (P2): Emitter -> X-axis Optical Rail + Rail Mirror rm_p2 (slide to offset 0.0 -> x=0.0!)
	c._add_optical_rail(Vector3(0.0, 0.0, 3.0), 7.2, Vector3.RIGHT)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 3.0), Vector3.RIGHT)
	c._add_rail_mirror("rm_p2", Vector3(0.0, c.OPTIC_Y, 3.0), Vector3.RIGHT, -3.0, 3.0, 1.0, -2.0, 225.0)

	# North Wing (P1): Z-axis Optical Rail + Rail Mirror rm_p1 (slide to offset 0.0 -> z=-3.0!) -> Green Filter -> East Green Target!
	c._add_optical_rail(Vector3(0.0, 0.0, -3.0), 5.2, Vector3.BACK)
	c._add_rail_mirror("rm_p1", Vector3(0.0, c.OPTIC_Y, -3.0), Vector3.BACK, -2.0, 2.0, 1.0, 1.0, 45.0)
	c._add_baffle(Vector3(3.8, 1.9, -1.8), Vector3(0.75, 3.8, 0.75))
	c._add_bench(Vector3(4.2, 0.0, -3.0), Vector3(0.95, 0.96, 0.95))
	c._add_filter_slot("f_p1", Vector3(4.2, c.OPTIC_Y, -3.0), 90.0, "clear", true)
	c._add_receiver("r_east_grn", Vector3(7.78, c.OPTIC_Y, -3.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))


static func build_coop_07(c: Node3D, is_p2: bool) -> void:
	# [Ω-07] Faraday Non-Reciprocal Corridor:
	# P1 turns ON Faraday (+45°). P2 aligns retro-splitter s_p2 (270°) to bounce 50% back through Faraday (+45° -> 90° H -> P1 PBS -> North)
	# while tuning hwp_p2 (22.5°) to restore the transmitted 45° beam back to 0° V for P2's East target!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω7", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(6, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-6.0, 0.0, 0.0), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-6.0, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-4.0, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_p1", Vector3(-4.0, c.OPTIC_Y, 0.0), 315.0)
	c._add_bench(Vector3(-1.8, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_faraday("far_p1", Vector3(-1.8, c.OPTIC_Y, 0.0), 90.0, false)
	c._add_receiver("r_north_p1", Vector3(-4.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.0, 90.0)

	# East Wing (P2)
	c._add_bench(Vector3(2.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_p2", Vector3(2.5, c.OPTIC_Y, 0.0), 225.0, 15.0)
	c._add_bench(Vector3(5.0, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_p2", Vector3(5.0, c.OPTIC_Y, 0.0), 90.0, 0.0)
	c._add_receiver("r_east_p2", Vector3(7.78, c.OPTIC_Y, 0.0), -90.0, "any", 0.0, 10.0, Vector3.ZERO, 0.0, 0.0)


static func build_coop_08(c: Node3D, is_p2: bool) -> void:
	# [Ω-08] Calcite Birefringent Handshake:
	# P1 sets HWP (22.5°) + Calcite (North +1.0) to send parallel 0° V (z=0.0) & 90° H (z=-0.95) beams across glass!
	# P2 filters o-ray Blue (East) & reflects e-ray North through Red filter (North)!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω8", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(7, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-6.0, 0.0, 0.0), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-6.0, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-4.4, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_p1", Vector3(-4.4, c.OPTIC_Y, 0.0), 90.0, 0.0)
	c._add_bench(Vector3(-2.0, 0.0, 0.0), Vector3(1.4, 0.96, 1.8))
	c._add_calcite("cal_p1", Vector3(-2.2, c.OPTIC_Y, 0.0), 90.0, -1.0)

	# East Wing (P2): o-ray on Z=0.0, e-ray on Z=-0.95!
	c._add_bench(Vector3(3.0, 0.0, 0.0), Vector3(0.82, 0.96, 0.72))
	c._add_filter_slot("f_p2_o", Vector3(3.0, c.OPTIC_Y, 0.0), 90.0, "clear", true)
	c._add_receiver("r_east_o", Vector3(7.78, c.OPTIC_Y, 0.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0), 0.0, 0.0)

	c._add_bench(Vector3(3.0, 0.0, -0.95), Vector3(0.75, 0.96, 0.72))
	c._add_turntable_mirror("m_p2_e", Vector3(3.0, c.OPTIC_Y, -0.95), 180.0, 15.0)
	c._add_bench(Vector3(3.0, 0.0, -3.4), Vector3(0.95, 0.96, 0.95))
	c._add_filter_slot("f_p2_e", Vector3(3.0, c.OPTIC_Y, -3.4), 0.0, "clear", true)
	c._add_receiver("r_north_e", Vector3(3.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.0, 90.0)


static func build_coop_09(c: Node3D, is_p2: bool) -> void:
	# [Ω-09] Sector Ω Grand Finale — 3-Target Dual-Wing Portable Polarization & Color Sanctum!
	# P1 (West): places portable HWP (22.5°) + PBS (225°) + Dichroic (135°, Red) -> sends Red 90° H to West Red target,
	#            Cyan 90° H via fixed top mirror across glass (z=-2.5), and White 0° V across glass (z=+2.5)!
	# P2 (East): places portable Dichroic (225°, Red) at (3.5, 2.5) -> Cyan 0° V hits East Cyan target, Red 0° V goes North
	#            to portable PBS (225°) at (3.5, -2.5) which losslessly merges Red 0° V + Cyan 90° H into High-Energy White (North)!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω9", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(8, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 2.5), Vector3.RIGHT)
	c._add_bench(Vector3(-6.0, 0.0, 2.5), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-6.0, c.OPTIC_Y, 2.5), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-2.0, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p1_top", Vector3(-2.0, c.OPTIC_Y, -2.5), 45.0, 15.0)
	c.controls.erase("m_p1_top")

	c._add_portable_stand("p1_hwp", "hwp", Vector3(-5.6, c.OPTIC_Y, -3.8), 90.0)
	c._add_portable_stand("p1_pbs", "pbs", Vector3(-3.8, c.OPTIC_Y, -3.8), 180.0)
	c._add_portable_stand("p1_dich", "dichroic", Vector3(-5.6, c.OPTIC_Y, -1.6), 180.0)
	c._add_receiver("r_west_red", Vector3(-7.78, c.OPTIC_Y, 0.0), 90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.0, 90.0)

	# East Wing (P2)
	c._add_portable_stand("p2_dich", "dichroic", Vector3(5.2, c.OPTIC_Y, 4.0), 180.0)
	c._add_portable_stand("p2_pbs", "pbs", Vector3(5.2, c.OPTIC_Y, -4.0), 180.0)
	c._add_receiver("r_east_cyan", Vector3(7.78, c.OPTIC_Y, 2.5), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 1.0), 0.0, 0.0)
	c._add_receiver("r_north_white", Vector3(3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 1.0), 0.45)


static func build_coop_10(c: Node3D, is_p2: bool) -> void:
	# [Ω-10] Neon Color Synthesis across Glass: P1 peels Blue (North target + East relay) & passes Yellow;
	# P2 peels Red from Yellow (Green hits East) and mixes Red + P1's Blue into dual Magenta targets!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω10", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(9, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 2.0), Vector3.RIGHT)
	c._add_bench(Vector3(-4.0, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_dichroic_splitter("d_p1_a", Vector3(-4.0, c.OPTIC_Y, 2.0), 180.0, 15.0, "all", true)
	c._add_bench(Vector3(-4.0, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_p1_b", Vector3(-4.0, c.OPTIC_Y, -2.5), 0.0, 15.0)
	c._add_receiver("r_north_blu", Vector3(-4.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))

	# East Wing (P2)
	c._add_bench(Vector3(3.5, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_dichroic_splitter("d_p2_a", Vector3(3.5, c.OPTIC_Y, 2.0), 180.0, 15.0, "all", true)
	c._add_bench(Vector3(3.5, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_p2_mix", Vector3(3.5, c.OPTIC_Y, -2.5), 180.0, 15.0)
	c._add_receiver("r_east_grn", Vector3(7.78, c.OPTIC_Y, 2.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))
	c._add_receiver("r_north_mag", Vector3(3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 1.0))
	c._add_receiver("r_east_mag", Vector3(7.78, c.OPTIC_Y, -2.5), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 1.0))


static func build_coop_11(c: Node3D, is_p2: bool) -> void:
	# [Ω-11] Glass-Wall Malus Bridge: P1 inserts 45° Polarizer bridge so 0° V passes P2's locked 90° H gate!
	# Meanwhile lower 0° V branch goes to P2's HWP (45° -> 90° H) + PBS (135°) to light South 90° H target!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω11", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(10, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 2.0), Vector3.RIGHT)
	c._add_bench(Vector3(-6.0, 0.0, 2.0), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-6.0, c.OPTIC_Y, 2.0), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-4.0, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_p1", Vector3(-4.0, c.OPTIC_Y, 2.0), 180.0, 15.0)
	c._add_bench(Vector3(-4.0, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p1", Vector3(-4.0, c.OPTIC_Y, -2.5), 0.0, 15.0)
	c._add_bench(Vector3(-1.5, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_p1_bridge", Vector3(-1.5, c.OPTIC_Y, -2.5), 90.0, 0.0, false, true, true)

	# East Wing (P2)
	c._add_bench(Vector3(2.0, 0.0, -2.5), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_gate_90", Vector3(2.0, c.OPTIC_Y, -2.5), 90.0, 90.0, true, false, false)
	c._add_bench(Vector3(4.5, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_filter_slot("f_p2_n", Vector3(4.5, c.OPTIC_Y, -2.5), 90.0, "clear", true)
	c._add_receiver("r_east_red_90", Vector3(7.78, c.OPTIC_Y, -2.5), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.0, 90.0)

	c._add_bench(Vector3(2.5, 0.0, 2.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_p2", Vector3(2.5, c.OPTIC_Y, 2.0), 90.0, 0.0)
	c._add_bench(Vector3(5.0, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_p2", Vector3(5.0, c.OPTIC_Y, 2.0), 135.0)
	c._add_receiver("r_south_90", Vector3(5.0, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.0, 90.0)


static func build_coop_12(c: Node3D, is_p2: bool) -> void:
	# [Ω-12] North/South Co-op Michelson Interferometer: Horizontal glass along Z=0!
	# Equal 3.5m arms: East arm in South Wing (P2) with λ/4 plate; North arm pokes across glass into North Wing (P1)!
	c.coherent_mode = true
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω12", INF, -5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(15.8, 3.8, 0.12))
	var sp := get_spawn_for_peer(11, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# South Wing (P2): Emitter + s_in tap + Central Splitter s_m + East Arm (3.5m) + South Dark Target
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 1.5), Vector3.RIGHT)
	c._add_bench(Vector3(-4.0, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_in", Vector3(-4.0, c.OPTIC_Y, 1.5), 135.0, 15.0)
	c.controls.erase("s_in")

	c._add_bench(Vector3(0.0, 0.0, 1.5), Vector3(1.05, 0.96, 1.05))
	c._add_turntable_splitter("s_m", Vector3(0.0, c.OPTIC_Y, 1.5), 180.0, 15.0)
	c._add_bench(Vector3(1.8, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("qphase_p2", Vector3(1.8, c.OPTIC_Y, 1.5), 90.0, false, 90.0)
	c._add_bench(Vector3(3.5, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p2_e", Vector3(3.5, c.OPTIC_Y, 1.5), 240.0, 15.0)
	c._add_receiver("r_dark_s", Vector3(0.0, c.OPTIC_Y, 5.78), 180.0, "dark", 0.0, 10.0)

	# North Wing (P1): North Arm (3.5m: z=1.5 -> z=-2.0) + Decoy λ/2 + Return High-Energy Target!
	c._add_bench(Vector3(0.0, 0.0, -0.8), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase_half_p1", Vector3(0.0, c.OPTIC_Y, -0.8), 0.0, false, 180.0)
	c._add_bench(Vector3(0.0, 0.0, -2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_p1_n", Vector3(0.0, c.OPTIC_Y, -2.0), 30.0, 15.0)
	c._add_receiver("r_nw_high", Vector3(-4.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.20)


static func build_coop_13(c: Node3D, is_p2: bool) -> void:
	# [Ω-13] Dual-Wing Quantum Eraser: Horizontal glass along Z=0 (North P1 / South P2)!
	c.coherent_mode = true
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω13", INF, -5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(15.8, 3.8, 0.12))
	var sp := get_spawn_for_peer(12, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# South Wing (P2): Emitter + locked s1 + Lower Arm hwp_p2 (22.5° -> 0°) + m2_p2 (180° -> 225°)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 2.0), Vector3.RIGHT)
	c._add_bench(Vector3(-5.8, 0.0, 2.0), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-5.8, c.OPTIC_Y, 2.0), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-4.0, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s1", Vector3(-4.0, c.OPTIC_Y, 2.0), 225.0, 15.0)
	c.controls.erase("s1")
	c._add_bench(Vector3(-1.0, 0.0, 2.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_p2", Vector3(-1.0, c.OPTIC_Y, 2.0), 90.0, 22.5)
	c._add_bench(Vector3(2.5, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m2_p2", Vector3(2.5, c.OPTIC_Y, 2.0), 180.0, 15.0)

	# North Wing (P1): m1_p1 + locked 45° marker + phase_p1 + locked s2 + pol_erase_p1 + Dark & Bright targets!
	c._add_bench(Vector3(-4.0, 0.0, -2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m1_p1", Vector3(-4.0, c.OPTIC_Y, -2.0), 0.0, 15.0)
	c._add_bench(Vector3(-1.5, 0.0, -2.0), Vector3(0.9, 0.96, 0.9))
	c._add_hwp("hwp_mark", Vector3(-1.5, c.OPTIC_Y, -2.0), 90.0, 45.0)
	c.controls.erase("hwp_mark")
	c._add_bench(Vector3(0.5, 0.0, -2.0), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase_p1", Vector3(0.5, c.OPTIC_Y, -2.0), 90.0, true, 180.0)
	c._add_bench(Vector3(2.5, 0.0, -2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s2", Vector3(2.5, c.OPTIC_Y, -2.0), 225.0, 15.0)
	c.controls.erase("s2")
	c._add_bench(Vector3(2.5, 0.0, -4.0), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_erase_p1", Vector3(2.5, c.OPTIC_Y, -4.0), 0.0, 0.0, false, true, true)
	c._add_receiver("r_dark_n", Vector3(2.5, c.OPTIC_Y, -5.78), 0.0, "dark", 0.0, 10.0)
	c._add_receiver("r_east_p1", Vector3(7.78, c.OPTIC_Y, -2.0), -90.0, "any", 0.0, 10.0)


static func build_coop_14(c: Node3D, is_p2: bool) -> void:
	# [Ω-14] Dual-Wing Portable Rainbow Workshop:
	# P1 merges 3 primary lasers (Red + Green + Blue) losslessly into High-Energy Pure White via 2 portable Dichroics!
	# P2 catches Pure White across glass and uses portable Splitter + Dichroic to light White(>=0.45), Red & Cyan targets!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω14", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(13, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1): Red (West -> East), Green (South -> North), Blue (North -> South)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 0.0), Vector3.RIGHT, 0.018, 0.0, Vector3(1.0, 0.0, 0.0))
	c._add_emitter(Vector3(-4.0, c.OPTIC_Y, 5.4), Vector3.FORWARD, 0.018, 0.0, Vector3(0.0, 1.0, 0.0))
	c._add_emitter(Vector3(-2.0, c.OPTIC_Y, -5.4), Vector3.BACK, 0.018, 0.0, Vector3(0.0, 0.0, 1.0))
	c._add_portable_stand("p1_d1", "dichroic", Vector3(-5.8, c.OPTIC_Y, -3.2), 180.0)
	c._add_portable_stand("p1_d2", "dichroic", Vector3(-5.8, c.OPTIC_Y, 3.2), 180.0)

	# East Wing (P2): Portable Splitter + Portable Dichroic -> 3 targets!
	c._add_portable_stand("p2_s1", "splitter", Vector3(4.5, c.OPTIC_Y, 3.6), 180.0)
	c._add_portable_stand("p2_d1", "dichroic", Vector3(4.5, c.OPTIC_Y, -3.6), 180.0)
	c._add_receiver("r_north_white", Vector3(2.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 1.0), 0.45)
	c._add_receiver("r_south_red", Vector3(5.0, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))
	c._add_receiver("r_east_cyan", Vector3(7.78, c.OPTIC_Y, 0.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 1.0))


static func build_coop_15(c: Node3D, is_p2: bool) -> void:
	# [Ω-15] Sector Ω Ultimate Coherent Sanctum — Dual-Corridor Co-op Finale!
	# South Corridor (z=3.0): Cross-Glass Optical Isolator (P1 Faraday + PBS, P2 Splitter + Retro-Mirror -> 0% Back-Reflection Dark Lock + 90° Dump + 45° South!)
	# North Corridor (z=-1..-4): Cross-Glass Coherent MZI (P1 Upper Arm Mirror + Phase, P2 Lower Arm HWP + Mirror -> High-Energy North + Dark East!)
	c.coherent_mode = true
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω15", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(14, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# --- SOUTH CORRIDOR: Cross-Glass Optical Isolator ---
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 3.0), Vector3.RIGHT)
	c._add_bench(Vector3(-6.2, 0.0, 3.0), Vector3(0.85, 0.96, 0.85))
	c._add_polarizer("pol_in_s", Vector3(-6.2, c.OPTIC_Y, 3.0), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-5.0, 0.0, 3.0), Vector3(0.9, 0.96, 0.9))
	c._add_turntable_splitter("s_tap", Vector3(-5.0, c.OPTIC_Y, 3.0), 225.0, 15.0)
	c.controls.erase("s_tap")
	c._add_receiver("r_dark_back", Vector3(-5.0, c.OPTIC_Y, 5.78), 180.0, "dark", 0.0, 10.0)
	c._add_bench(Vector3(-3.5, 0.0, 3.0), Vector3(0.95, 0.96, 0.95))
	c._add_pbs("pbs_iso", Vector3(-3.5, c.OPTIC_Y, 3.0), 225.0)
	c._add_receiver("r_iso_dump", Vector3(-3.5, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.05, 90.0)
	c._add_bench(Vector3(-1.5, 0.0, 3.0), Vector3(0.95, 0.96, 0.95))
	c._add_faraday("faraday_p1", Vector3(-1.5, c.OPTIC_Y, 3.0), 90.0, false)

	c._add_bench(Vector3(2.5, 0.0, 3.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_splitter("s_p2_iso", Vector3(2.5, c.OPTIC_Y, 3.0), 180.0, 15.0)
	c._add_receiver("r_south_45", Vector3(2.5, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.10, 45.0)
	c._add_bench(Vector3(5.5, 0.0, 3.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_p2_back", Vector3(5.5, c.OPTIC_Y, 3.0), 240.0, 15.0)

	# --- NORTH CORRIDOR: Cross-Glass Coherent MZI ---
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, -1.0), Vector3.RIGHT)
	c._add_bench(Vector3(-6.0, 0.0, -1.0), Vector3(0.85, 0.96, 0.85))
	c._add_polarizer("pol_in_n", Vector3(-6.0, c.OPTIC_Y, -1.0), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-4.0, 0.0, -1.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_splitter("s_n1", Vector3(-4.0, c.OPTIC_Y, -1.0), 225.0, 15.0)
	c.controls.erase("s_n1")
	c._add_bench(Vector3(-4.0, 0.0, -4.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_n1", Vector3(-4.0, c.OPTIC_Y, -4.0), 0.0, 15.0)
	c._add_bench(Vector3(-1.5, 0.0, -4.0), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase_p1", Vector3(-1.5, c.OPTIC_Y, -4.0), 90.0, false, 180.0)

	c._add_bench(Vector3(1.5, 0.0, -1.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_p2_n", Vector3(1.5, c.OPTIC_Y, -1.0), 90.0, 45.0)
	c._add_bench(Vector3(4.0, 0.0, -1.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_n2", Vector3(4.0, c.OPTIC_Y, -1.0), 180.0, 15.0)
	c._add_bench(Vector3(4.0, 0.0, -4.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_splitter("s_n2", Vector3(4.0, c.OPTIC_Y, -4.0), 225.0, 15.0)
	c.controls.erase("s_n2")
	c._add_receiver("r_north_high", Vector3(4.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.45)
	c._add_receiver("r_east_dark", Vector3(7.78, c.OPTIC_Y, -4.0), -90.0, "dark", 0.0, 10.0)


static func build_coop_16(c: Node3D, is_p2: bool) -> void:
	# [Ω-16] Dual-Wing Portable Magneto-Optics Workshop:
	# P1 (West) places portable PBS (315°) + portable Faraday (+45° ON) + portable Dichroic (135°, Blue) to catch the 90° H return beam -> Blue West + Yellow North!
	# P2 (East) places portable Retro-Splitter (270°) + portable HWP (22.5° -> 0° V) + portable Dichroic (225°, Red) -> Red North + Cyan East!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω16", 5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(0.12, 3.8, 11.8))
	var sp := get_spawn_for_peer(15, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# West Wing (P1)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 2.0), Vector3.RIGHT)
	c._add_bench(Vector3(-6.0, 0.0, 2.0), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-6.0, c.OPTIC_Y, 2.0), 90.0, 0.0, true, false, false)

	c._add_portable_stand("p1_pbs", "pbs", Vector3(-5.4, c.OPTIC_Y, -3.8), 180.0)
	c._add_portable_stand("p1_far", "faraday", Vector3(-3.2, c.OPTIC_Y, -3.8), 90.0)
	c._add_portable_stand("p1_dich", "dichroic", Vector3(-5.4, c.OPTIC_Y, -1.6), 180.0)
	c._add_receiver("r_p1_west_blu", Vector3(-7.78, c.OPTIC_Y, -1.5), 90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0), 0.0, 90.0)
	c._add_receiver("r_p1_north_yel", Vector3(-4.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 0.0), 0.0, 90.0)

	# East Wing (P2)
	c._add_portable_stand("p2_s1", "splitter", Vector3(5.4, c.OPTIC_Y, -3.8), 180.0)
	c._add_portable_stand("p2_hwp", "hwp", Vector3(3.2, c.OPTIC_Y, -3.8), 90.0)
	c._add_portable_stand("p2_d1", "dichroic", Vector3(5.4, c.OPTIC_Y, -1.6), 180.0)
	c._add_receiver("r_p2_north_red", Vector3(6.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.20, 0.0)
	c._add_receiver("r_p2_east_cyan", Vector3(7.78, c.OPTIC_Y, 2.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 1.0), 0.20, 0.0)


static func build_coop_17(c: Node3D, is_p2: bool) -> void:
	# [Ω-17] North/South Dual-Wing Portable Birefringence Workshop:
	# Horizontal glass along Z=0 (North P1 / South P2).
	# P2 (South) places portable HWP (22.5°) + portable Calcite (flip=+1) + 2 portable Mirrors to send 0° V (x=0) & 90° H (x=4) across glass past concrete pillar!
	# P1 (North) places 2 portable Dichroics to sort 0° V -> Red West + Cyan North, and 90° H -> Green East + Magenta North!
	c.coherent_mode = false
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "Ω17", INF, -5.5)
	_add_glass_partition(c, Vector3(0.0, 1.9, 0.0), Vector3(15.8, 3.8, 0.12))
	var sp := get_spawn_for_peer(16, is_p2)
	c._place_player(sp["pos"], float(sp["yaw"]))

	# South Wing (P2)
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 2.5), Vector3.RIGHT)
	c._add_bench(Vector3(-6.0, 0.0, 2.5), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-6.0, c.OPTIC_Y, 2.5), 90.0, 0.0, true, false, false)
	c._add_baffle(Vector3(2.0, 1.9, 2.5), Vector3(0.65, 3.8, 0.65))

	c._add_portable_stand("p2_hwp", "hwp", Vector3(-5.2, c.OPTIC_Y, 4.6), 90.0)
	c._add_portable_stand("p2_cal", "calcite", Vector3(-2.6, c.OPTIC_Y, 4.6), 90.0)
	c._add_portable_stand("p2_m1", "mirror", Vector3(2.2, c.OPTIC_Y, 4.6), 180.0)
	c._add_portable_stand("p2_m2", "mirror", Vector3(5.2, c.OPTIC_Y, 4.6), 180.0)

	# North Wing (P1)
	c._add_portable_stand("p1_d1", "dichroic", Vector3(-4.5, c.OPTIC_Y, -3.5), 180.0)
	c._add_portable_stand("p1_d2", "dichroic", Vector3(5.5, c.OPTIC_Y, -3.5), 180.0)
	c._add_receiver("r_p1_west_red", Vector3(-7.78, c.OPTIC_Y, -3.0), 90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.0, 0.0)
	c._add_receiver("r_p1_north_cyan", Vector3(0.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 1.0), 0.0, 0.0)
	c._add_receiver("r_p1_east_grn", Vector3(7.78, c.OPTIC_Y, -3.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0), 0.0, 90.0)
	c._add_receiver("r_p1_north_mag", Vector3(4.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 1.0), 0.0, 90.0)
