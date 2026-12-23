extends RefCounted
## Test Chambers Category (测试关卡类 — accessible ONLY via Settings menu!).
## Holds draft / candidate easy chambers with stable string IDs for direct playtesting & tuning.

const TEST_CHAMBERS: Array[Dictionary] = [
	{"id": "test_a1_split_fold", "title": "[测试 A1] 分束双折 (几何分光热身)", "theme": "geometric"},
	{"id": "test_a2_dual_cyan", "title": "[测试 A2] 双源合青 (绿+蓝=青)", "theme": "geometric"},
	{"id": "test_a3_prism_intro", "title": "[测试 A3] 棱镜初散 (三色入门)", "theme": "geometric"},
	{"id": "test_b1_hwp_pbs", "title": "[测试 B1] 波片分流门 (HWP+PBS初阶)", "theme": "polarization"},
	{"id": "test_b2_faraday_win", "title": "[测试 B2] 磁光单向窗 (法拉第初阶)", "theme": "polarization"},
	{"id": "test_b3_rel_phase", "title": "[测试 B3] 相对相位锁 (等臂MZI暗纹初阶)", "theme": "wave"},
]


static func get_count() -> int:
	return TEST_CHAMBERS.size()


static func get_test_info(idx: int) -> Dictionary:
	return TEST_CHAMBERS[clampi(idx, 0, TEST_CHAMBERS.size() - 1)]


static func get_solution_data(idx: int) -> Dictionary:
	match idx:
		0: return {"s1": 225.0, "m1": 315.0, "m2": 225.0}
		1: return {"f_west": "green", "f_south": "blue", "s1": 225.0}
		2: return {"p1": {"offset": 0.0, "flip": 1.0}, "m_blue": 270.0}
		3: return {"hwp_in": 22.5, "hwp_n": 45.0}
		4: return {"faraday1": true, "pol_mid": 45.0}
		5: return {"phase_low": true}
		_: return {}


static func build_test(c: Node3D, idx: int) -> void:
	match idx:
		0: build_a1(c)
		1: build_a2(c)
		2: build_a3(c)
		3: build_b1(c)
		4: build_b2(c)
		5: build_b3(c)
		_: build_a1(c)


static func build_a1(c: Node3D) -> void:
	c.coherent_mode = false
	c._build_room_shell(12.0, 12.0, 3.8, -2.0, "T1")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)
	c._add_emitter(Vector3(-5.65, c.OPTIC_Y, 1.0), Vector3.RIGHT)
	c._add_bench(Vector3(-2.0, 0.0, 1.0), Vector3(1.2, 0.96, 1.2))
	c._add_turntable_splitter("s1", Vector3(-2.0, c.OPTIC_Y, 1.0), 255.0, 15.0)
	c._add_bench(Vector3(-2.0, 0.0, -3.0), Vector3(1.2, 0.96, 1.2))
	c._add_turntable_mirror("m1", Vector3(-2.0, c.OPTIC_Y, -3.0), 285.0, 15.0)
	c._add_bench(Vector3(3.0, 0.0, 1.0), Vector3(1.2, 0.96, 1.2))
	c._add_turntable_mirror("m2", Vector3(3.0, c.OPTIC_Y, 1.0), 255.0, 15.0)
	c._add_receiver("r1", Vector3(-5.78, c.OPTIC_Y, -3.0), 90.0, "any", 0.0, 10.0)
	c._add_receiver("r2", Vector3(3.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0)


static func build_a2(c: Node3D) -> void:
	c.coherent_mode = false
	c._build_room_shell(12.0, 12.0, 3.8, 3.2, "T2")
	c._place_player(Vector3(-2.5, 0.05, 4.7), -20.0)
	c._add_emitter(Vector3(-5.65, c.OPTIC_Y, -1.5), Vector3.RIGHT)
	c._add_bench(Vector3(0.0, 0.0, 2.8), Vector3(1.1, 0.96, 1.1))
	c._add_emitter(Vector3(0.0, c.OPTIC_Y, 2.55), Vector3.FORWARD)
	c._add_bench(Vector3(-3.0, 0.0, -1.5), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_west", Vector3(-3.0, c.OPTIC_Y, -1.5), 90.0, "clear", true)
	c._add_bench(Vector3(0.0, 0.0, 0.6), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_south", Vector3(0.0, c.OPTIC_Y, 0.6), 0.0, "clear", true)
	c._add_bench(Vector3(0.0, 0.0, -1.5), Vector3(1.2, 0.96, 1.2))
	c._add_turntable_splitter("s1", Vector3(0.0, c.OPTIC_Y, -1.5), 255.0, 15.0)
	c._add_receiver("r1", Vector3(0.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 1.0))


static func build_a3(c: Node3D) -> void:
	c.coherent_mode = false
	c._build_room_shell(14.0, 12.0, 3.8, 3.5, "T3")
	c._place_player(Vector3(-3.5, 0.05, 4.7), -15.0)
	c._add_emitter(Vector3(-6.65, c.OPTIC_Y, 2.0), Vector3.RIGHT)
	c._add_bench(Vector3(-3.5, 0.0, 2.0), Vector3(1.2, 0.96, 1.2))
	c._add_prism("p1", Vector3(-3.5, c.OPTIC_Y, 2.0), 15.0, -1.0)
	c._add_bench(Vector3(0.50, 0.0, -1.91), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_blue", Vector3(0.50, c.OPTIC_Y, -1.91), 240.0, 15.0)
	c._add_receiver("r_red", Vector3(6.78, c.OPTIC_Y, -0.75), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))
	c._add_receiver("r_green", Vector3(6.78, c.OPTIC_Y, -3.90), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))
	c._add_receiver("r_blue", Vector3(-3.42, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))


static func build_b1(c: Node3D) -> void:
	c.coherent_mode = false
	c._build_room_shell(12.0, 10.0, 3.8, 3.5, "T4")
	c._place_player(Vector3(-2.5, 0.05, 3.6), -15.0)
	c._add_emitter(Vector3(-5.2, c.OPTIC_Y, 0.5), Vector3.RIGHT)
	c._add_bench(Vector3(-3.6, 0.0, 0.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_in", Vector3(-3.6, c.OPTIC_Y, 0.5), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-2.0, 0.0, 0.5), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_in", Vector3(-2.0, c.OPTIC_Y, 0.5), 90.0, 0.0)
	c._add_bench(Vector3(0.0, 0.0, 0.5), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs1", Vector3(0.0, c.OPTIC_Y, 0.5), 225.0)
	c._add_bench(Vector3(0.0, 0.0, -1.5), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_n", Vector3(0.0, c.OPTIC_Y, -1.5), 0.0, 0.0)
	c._add_bench(Vector3(0.0, 0.0, -3.2), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("gate_n", Vector3(0.0, c.OPTIC_Y, -3.2), 0.0, 0.0, true, false, false)
	c._add_receiver("r_east", Vector3(5.78, c.OPTIC_Y, 0.5), -90.0, "any", 0.0, 10.0, Vector3.ZERO, 0.20, 0.0)
	c._add_receiver("r_north", Vector3(0.0, c.OPTIC_Y, -4.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.20, 0.0)


static func build_b2(c: Node3D) -> void:
	c.coherent_mode = false
	c._build_room_shell(14.0, 10.0, 3.8, 4.2, "T5")
	c._place_player(Vector3(0.5, 0.05, 3.6), 0.0)
	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, -0.5), Vector3.RIGHT)
	c._add_bench(Vector3(-4.4, 0.0, -0.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_in", Vector3(-4.4, c.OPTIC_Y, -0.5), 90.0, 0.0, true, false, false)
	c._add_bench(Vector3(-2.2, 0.0, -0.5), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs1", Vector3(-2.2, c.OPTIC_Y, -0.5), 225.0)
	c._add_bench(Vector3(0.4, 0.0, -0.5), Vector3(0.95, 0.96, 0.95))
	c._add_faraday("faraday1", Vector3(0.4, c.OPTIC_Y, -0.5), 90.0, false)
	c._add_bench(Vector3(2.6, 0.0, -0.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_mid", Vector3(2.6, c.OPTIC_Y, -0.5), 90.0, 0.0, true, true, false)
	c._add_bench(Vector3(5.0, 0.0, -0.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_end", Vector3(5.0, c.OPTIC_Y, -0.5), 270.0, 15.0)
	c.controls.erase("m_end")
	c._add_receiver("r_south", Vector3(-2.2, c.OPTIC_Y, 4.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.45, 90.0)


static func build_b3(c: Node3D) -> void:
	c.coherent_mode = true
	c._build_room_shell(14.0, 12.0, 3.8, -4.5, "T6")
	c._place_player(Vector3(-1.5, 0.05, 4.7), 0.0)
	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.5), Vector3.RIGHT)
	c._add_bench(Vector3(-3.0, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s1", Vector3(-3.0, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s1")
	c._add_bench(Vector3(-3.0, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m1", Vector3(-3.0, c.OPTIC_Y, -2.5), 45.0, 15.0)
	c.controls.erase("m1")
	c._add_bench(Vector3(-0.2, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase_fixed", Vector3(-0.2, c.OPTIC_Y, -2.5), 90.0, true, 180.0)
	c.controls.erase("phase_fixed")
	c._add_bench(Vector3(-0.2, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase_low", Vector3(-0.2, c.OPTIC_Y, 1.5), 90.0, false, 180.0)
	c._add_bench(Vector3(2.5, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m2", Vector3(2.5, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("m2")
	c._add_bench(Vector3(2.5, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s2", Vector3(2.5, c.OPTIC_Y, -2.5), 225.0, 15.0)
	c.controls.erase("s2")
	c._add_receiver("r_dark_n", Vector3(2.5, c.OPTIC_Y, -5.78), 0.0, "dark", 0.0, 10.0)
	c._add_receiver("r_east_high", Vector3(6.78, c.OPTIC_Y, -2.5), -90.0, "any", 0.0, 10.0, Vector3.ZERO, 0.90)
