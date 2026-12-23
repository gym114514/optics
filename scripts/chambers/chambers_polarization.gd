extends RefCounted
## Chapter 3: Polarization, PBS, Half-Wave Plates, Faraday & Calcite (17-28).

static func build_17(c: Node3D) -> void:
	c._build_room_shell(12.0, 10.0, 3.8, 3.5, "20")
	c._place_player(Vector3(0.0, 0.05, 3.6), 0.0)

	c._add_optical_rail(Vector3(0.0, 0.0, -0.5), 7.6, Vector3.RIGHT)
	c._add_emitter(Vector3(-5.2, c.OPTIC_Y, -0.5), Vector3.RIGHT)

	# Fixed 90 deg Horizontal Polarizer
	c._add_polarizer("pol_fixed", Vector3(-1.8, c.OPTIC_Y, -0.5), 90.0, 90.0, true, false, false)
	# Interactive Rotatable Polarizer (starts orthogonal at 0 deg Vertical -> blocked!)
	c._add_polarizer("pol_rot", Vector3(1.6, c.OPTIC_Y, -0.5), 90.0, 0.0, true, true, false)

	c._add_receiver("r1", Vector3(5.78, c.OPTIC_Y, -0.5), -90.0)


static func build_18(c: Node3D) -> void:
	c._build_room_shell(12.0, 10.0, 3.8, 3.5, "21")
	c._place_player(Vector3(0.0, 0.05, 3.6), 0.0)

	c._add_optical_rail(Vector3(0.0, 0.0, -0.5), 8.2, Vector3.RIGHT)
	c._add_emitter(Vector3(-5.2, c.OPTIC_Y, -0.5), Vector3.RIGHT)

	# Fixed 0 deg Vertical Polarizer
	c._add_polarizer("pol_start", Vector3(-2.6, c.OPTIC_Y, -0.5), 90.0, 0.0, true, false, false)
	# Interactive Middle Polarizer (ring always visible! Starts OFF -> press F to turn ON, E/Q to 45 deg!)
	c._add_polarizer("pol_mid", Vector3(0.0, c.OPTIC_Y, -0.5), 90.0, 0.0, false, true, true)
	# Fixed 90 deg Horizontal Polarizer
	c._add_polarizer("pol_end", Vector3(2.6, c.OPTIC_Y, -0.5), 90.0, 90.0, true, false, false)

	c._add_receiver("r1", Vector3(5.78, c.OPTIC_Y, -0.5), -90.0)


static func build_19(c: Node3D) -> void:
	c._build_room_shell(14.0, 12.0, 3.8, 4.4, "22")
	c._place_player(Vector3(-2.0, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.0), Vector3.RIGHT)

	c._add_bench(Vector3(-3.8, 0.0, 1.0), Vector3(1.1, 0.96, 1.1))
	c._add_polarizer("pol1", Vector3(-3.8, c.OPTIC_Y, 1.0), 90.0, 0.0, true, true, false)

	c._add_bench(Vector3(-1.0, 0.0, 1.0), Vector3(1.2, 0.96, 1.2))
	c._add_pbs("pbs1", Vector3(-1.0, c.OPTIC_Y, 1.0), 225.0)
	c._add_bench(Vector3(-1.0, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_north", Vector3(-1.0, c.OPTIC_Y, -2.5), 0.0, "clear", true)
	c._add_receiver("r1", Vector3(-1.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))

	c._add_bench(Vector3(1.2, 0.0, 1.0), Vector3(1.1, 0.96, 1.1))
	c._add_polarizer("pol_e", Vector3(1.2, c.OPTIC_Y, 1.0), 90.0, 0.0, true, true, false)

	c._add_bench(Vector3(3.5, 0.0, 1.0), Vector3(1.2, 0.96, 1.2))
	c._add_pbs("pbs2", Vector3(3.5, c.OPTIC_Y, 1.0), 315.0)
	c._add_bench(Vector3(5.2, 0.0, 1.0), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_fixed_r", Vector3(5.2, c.OPTIC_Y, 1.0), 90.0, "red", false)
	c._add_receiver("r2", Vector3(6.78, c.OPTIC_Y, 1.0), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))
	c._add_bench(Vector3(3.5, 0.0, 3.4), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_fixed_g", Vector3(3.5, c.OPTIC_Y, 3.4), 0.0, "green", false)
	c._add_receiver("r3", Vector3(3.5, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))


static func build_20(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "23")
	c._place_player(Vector3(-5.0, 0.05, 4.7), -15.0)

	c._add_emitter(Vector3(-7.2, c.OPTIC_Y, 1.5), Vector3.RIGHT)

	# Entry polarizer: starts 0° -> solution 45°
	c._add_bench(Vector3(-5.0, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_polarizer("pol1", Vector3(-5.0, c.OPTIC_Y, 1.5), 90.0, 0.0, true, true, false)

	# pbs1 (225°): 90° H North, 0° V East
	c._add_bench(Vector3(-2.5, 0.0, 1.5), Vector3(1.2, 0.96, 1.2))
	c._add_pbs("pbs1", Vector3(-2.5, c.OPTIC_Y, 1.5), 225.0)

	# North branch: Filter f_n ("red") -> Mirror m_n (45°) -> pol_n (OFF -> 45°) -> Fixed 0° gate -> pbs2!
	c._add_bench(Vector3(-2.5, 0.0, -1.5), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_n", Vector3(-2.5, c.OPTIC_Y, -1.5), 0.0, "clear", true)
	c._add_bench(Vector3(-2.5, 0.0, -4.5), Vector3(1.2, 0.96, 1.2))
	c._add_turntable_mirror("m_n", Vector3(-2.5, c.OPTIC_Y, -4.5), 15.0, 15.0)
	c._add_bench(Vector3(-0.8, 0.0, -4.5), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("pol_n", Vector3(-0.8, c.OPTIC_Y, -4.5), 90.0, 0.0, false, true, true)
	c._add_bench(Vector3(1.0, 0.0, -4.5), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("gate_n", Vector3(1.0, c.OPTIC_Y, -4.5), 90.0, 0.0, true, false, false)

	# East branch: pol_e (0° -> 45°) -> pbs3 (225°): 0° V East -> Fixed Blue -> r2; 90° H North -> f_mid ("green") -> pbs2!
	c._add_bench(Vector3(0.5, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_polarizer("pol_e", Vector3(0.5, c.OPTIC_Y, 1.5), 90.0, 0.0, true, true, false)
	c._add_bench(Vector3(3.5, 0.0, 1.5), Vector3(1.2, 0.96, 1.2))
	c._add_pbs("pbs3", Vector3(3.5, c.OPTIC_Y, 1.5), 225.0)
	c._add_bench(Vector3(5.8, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_fixed_b", Vector3(5.8, c.OPTIC_Y, 1.5), 90.0, "blue", false)
	c._add_receiver("r2", Vector3(7.78, c.OPTIC_Y, 1.5), -90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))

	# Mid North Green branch into PBS Combiner pbs2 (45°: 0° V Red transmits East, 90° H Green reflects East!)
	c._add_bench(Vector3(3.5, 0.0, -1.5), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_mid", Vector3(3.5, c.OPTIC_Y, -1.5), 0.0, "clear", true)
	c._add_bench(Vector3(3.5, 0.0, -4.5), Vector3(1.2, 0.96, 1.2))
	c._add_pbs("pbs2", Vector3(3.5, c.OPTIC_Y, -4.5), 45.0)
	c._add_receiver("r1", Vector3(7.78, c.OPTIC_Y, -4.5), -90.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 0.0))


static func build_21(c: Node3D) -> void:
	c._build_room_shell(12.0, 10.0, 3.8, 3.5, "24")
	c._place_player(Vector3(0.0, 0.05, 3.6), 0.0)

	c._add_optical_rail(Vector3(0.0, 0.0, -0.5), 8.2, Vector3.RIGHT)
	c._add_emitter(Vector3(-5.2, c.OPTIC_Y, -0.5), Vector3.RIGHT)

	c._add_polarizer("pol_start", Vector3(-2.6, c.OPTIC_Y, -0.5), 90.0, 0.0, true, false, false)
	c._add_hwp("hwp1", Vector3(0.0, c.OPTIC_Y, -0.5), 90.0, 0.0)
	c._add_polarizer("pol_end", Vector3(2.6, c.OPTIC_Y, -0.5), 90.0, 90.0, true, false, false)
	c._add_receiver("r1", Vector3(5.78, c.OPTIC_Y, -0.5), -90.0, "any", 0.0, 10.0, Vector3.ZERO, 0.45)


static func build_22(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, 4.8, "25")
	c._place_player(Vector3(-2.0, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-7.2, c.OPTIC_Y, 1.0), Vector3.RIGHT)

	c._add_bench(Vector3(-4.5, 0.0, 1.0), Vector3(1.2, 0.96, 1.2))
	c._add_pbs("pbs1", Vector3(-4.5, c.OPTIC_Y, 1.0), 225.0)

	c._add_bench(Vector3(-4.5, 0.0, -1.6), Vector3(1.1, 0.96, 1.1))
	c._add_hwp("hwp_n", Vector3(-4.5, c.OPTIC_Y, -1.6), 0.0, 0.0)
	c._add_bench(Vector3(-4.5, 0.0, -3.7), Vector3(1.1, 0.96, 1.1))
	c._add_polarizer("gate_n", Vector3(-4.5, c.OPTIC_Y, -3.7), 0.0, 0.0, true, false, false)
	c._add_receiver("r1", Vector3(-4.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.45)

	c._add_bench(Vector3(-1.2, 0.0, 1.0), Vector3(1.1, 0.96, 1.1))
	c._add_hwp("hwp_e", Vector3(-1.2, c.OPTIC_Y, 1.0), 90.0, 0.0)
	c._add_bench(Vector3(2.0, 0.0, 1.0), Vector3(1.2, 0.96, 1.2))
	c._add_pbs("pbs2", Vector3(2.0, c.OPTIC_Y, 1.0), 315.0)

	c._add_bench(Vector3(5.0, 0.0, 1.0), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_fixed_r", Vector3(5.0, c.OPTIC_Y, 1.0), 90.0, "red", false)
	c._add_receiver("r2", Vector3(7.78, c.OPTIC_Y, 1.0), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))

	c._add_bench(Vector3(2.0, 0.0, 2.8), Vector3(1.0, 0.96, 1.0))
	c._add_hwp("hwp_s", Vector3(2.0, c.OPTIC_Y, 2.8), 0.0, 0.0)
	c._add_bench(Vector3(2.0, 0.0, 4.1), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("gate_s", Vector3(2.0, c.OPTIC_Y, 4.1), 0.0, 0.0, true, false, false)
	c._add_bench(Vector3(2.0, 0.0, 5.0), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_fixed_b", Vector3(2.0, c.OPTIC_Y, 5.0), 0.0, "blue", false)
	c._add_receiver("r3", Vector3(2.0, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))


static func build_23(c: Node3D) -> void:
	c._build_room_shell(18.0, 14.0, 4.0, -7.0, "26")
	c._place_player(Vector3(-6.0, 0.05, 5.8), -15.0)

	c._add_baffle(Vector3(-1.93, 1.85, -3.0), Vector3(1.86, 3.7, 0.42))
	c._add_baffle(Vector3(-3.2, 2.75, -3.0), Vector3(0.68, 1.9, 0.42))
	c._add_baffle(Vector3(-3.2, 0.40, -3.0), Vector3(0.68, 0.8, 0.42))
	c._add_slit_frame(Vector3(-3.2, c.OPTIC_Y, -3.0))

	c._add_emitter(Vector3(-8.6, c.OPTIC_Y, 2.0), Vector3.RIGHT)

	# 1) Entry Polarizer (0° -> 45°) -> PBS1 (225°: 90° H North, 0° V East)
	c._add_bench(Vector3(-6.5, 0.0, 2.0), Vector3(1.1, 0.96, 1.1))
	c._add_polarizer("pol_entry", Vector3(-6.5, c.OPTIC_Y, 2.0), 90.0, 0.0, true, true, false)
	c._add_bench(Vector3(-4.0, 0.0, 2.0), Vector3(1.2, 0.96, 1.2))
	c._add_pbs("pbs1", Vector3(-4.0, c.OPTIC_Y, 2.0), 225.0)

	# NW Branch: HWP hwp_nw (0° -> 45° flips 90° H -> 0° V losslessly!) -> Fixed 0° Gate -> Corner Reflector -> High-Energy Cyan r4!
	c._add_bench(Vector3(-4.0, 0.0, -0.3), Vector3(1.0, 0.96, 1.0))
	c._add_hwp("hwp_nw", Vector3(-4.0, c.OPTIC_Y, -0.3), 0.0, 0.0)
	c._add_bench(Vector3(-4.0, 0.0, -2.1), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("gate_nw", Vector3(-4.0, c.OPTIC_Y, -2.1), 0.0, 0.0, true, false, false)

	c._add_optical_rail(Vector3(-3.6, 0.0, -5.6), 4.0, Vector3.RIGHT)
	c._add_corner_reflector("corner1", Vector3(0.0, c.OPTIC_Y, -5.6), Vector3.RIGHT, -4.4, -2.8, 0.4, -4.4)

	c._add_bench(Vector3(-3.2, 0.0, 4.5), Vector3(1.2, 0.96, 1.2))
	c._add_dichroic_splitter("d_sw", Vector3(-3.2, c.OPTIC_Y, 4.5), 255.0, 15.0, "all", true)
	c._add_receiver("r3", Vector3(-8.78, c.OPTIC_Y, 4.5), 90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))
	c._add_receiver("r4", Vector3(-3.2, c.OPTIC_Y, 6.78), 180.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 1.0), 0.22)

	# East Branch: HWP hwp_e (0° -> 45° flips 0° V -> 90° H!) -> Fixed 90° Gate -> Prism p1!
	c._add_bench(Vector3(-2.3, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_hwp("hwp_e", Vector3(-2.3, c.OPTIC_Y, 2.0), 90.0, 0.0)
	c._add_bench(Vector3(-1.1, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("gate_e", Vector3(-1.1, c.OPTIC_Y, 2.0), 90.0, 90.0, true, false, false)

	c._add_bench(Vector3(0.5, 0.0, 2.0), Vector3(1.3, 0.96, 1.3))
	c._add_prism("p1", Vector3(0.5, c.OPTIC_Y, 2.0), -15.0, -1.0)

	# Blue -> m_blue (0°) -> East Blue r1
	c._add_bench(Vector3(4.5, 0.0, -2.02), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_blue", Vector3(4.5, c.OPTIC_Y, -2.02), 30.0, 15.0)
	c._add_receiver("r1", Vector3(8.78, c.OPTIC_Y, 2.23), -90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))

	# Green (90° H!) -> m_green (330°) -> HWP hwp_g (45° flips 90° H -> 0° V!) -> Fixed 0° Gate -> South Yellow r2!
	c._add_bench(Vector3(6.0, 0.0, -1.22), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_green", Vector3(6.0, c.OPTIC_Y, -1.22), 300.0, 15.0)
	c._add_bench(Vector3(6.0, 0.0, 2.2), Vector3(1.0, 0.96, 1.0))
	c._add_hwp("hwp_g", Vector3(6.0, c.OPTIC_Y, 2.2), 0.0, 0.0)
	c._add_bench(Vector3(6.0, 0.0, 4.2), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("gate_g", Vector3(6.0, c.OPTIC_Y, 4.2), 0.0, 0.0, true, false, false)

	# Red -> m_red (315°) -> South Yellow r2!
	c._add_bench(Vector3(7.80, 0.0, 0.01), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_red", Vector3(7.80, c.OPTIC_Y, 0.01), 285.0, 15.0)
	c._add_receiver("r2", Vector3(6.0, c.OPTIC_Y, 6.78), 180.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 0.0))


static func build_24(c: Node3D) -> void:
	c._build_room_shell(14.0, 10.0, 3.8, 4.2, "27")
	c._place_player(Vector3(-1.5, 0.05, 3.6), 0.0)

	c._add_optical_rail(Vector3(0.0, 0.0, -0.5), 10.2, Vector3.RIGHT)
	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, -0.5), Vector3.RIGHT)

	# Fixed 0° Vertical Polarizer -> PBS (225°: forward 0° V passes East; returning 90° H reflects South!)
	c._add_polarizer("pol_in", Vector3(-4.2, c.OPTIC_Y, -0.5), 90.0, 0.0, true, false, false)
	c._add_pbs("pbs1", Vector3(-1.8, c.OPTIC_Y, -0.5), 225.0)

	# Interactive Faraday Rotator (+45° non-reciprocal, starts OFF -> press E or F to energize!)
	c._add_faraday("faraday1", Vector3(1.4, c.OPTIC_Y, -0.5), 90.0, false)

	# End Mirror m_end: initial 240° -> solution 270° (bounces straight back -X through Faraday Rotator!)
	c._add_turntable_mirror("m_end", Vector3(4.8, c.OPTIC_Y, -0.5), 240.0, 15.0)

	# South Receiver r1 catches the 90° H return beam diverted South by pbs1!
	c._add_receiver("r1", Vector3(-1.8, c.OPTIC_Y, 4.78), 180.0)


static func build_25(c: Node3D) -> void:
	c._build_room_shell(14.0, 12.0, 3.8, 4.4, "28")
	c._place_player(Vector3(-4.0, 0.05, 4.7), -15.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-4.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("pol_in", Vector3(-4.5, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)

	# hwp_in (0° -> 22.5° turns 0° V into 45° diag) -> pbs1 (225°: 90° H North, 0° V East!)
	c._add_bench(Vector3(-3.0, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_hwp("hwp_in", Vector3(-3.0, c.OPTIC_Y, 0.0), 90.0, 0.0)
	c._add_bench(Vector3(-1.0, 0.0, 0.0), Vector3(1.2, 0.96, 1.2))
	c._add_pbs("pbs1", Vector3(-1.0, c.OPTIC_Y, 0.0), 225.0)

	# North branch (90° H): hwp_n (0° -> 45° flips 90° H -> 0° V) -> Fixed 0° Gate -> North Receiver r1!
	c._add_bench(Vector3(-1.0, 0.0, -2.2), Vector3(1.0, 0.96, 1.0))
	c._add_hwp("hwp_n", Vector3(-1.0, c.OPTIC_Y, -2.2), 0.0, 0.0)
	c._add_bench(Vector3(-1.0, 0.0, -4.0), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("gate_n", Vector3(-1.0, c.OPTIC_Y, -4.0), 0.0, 0.0, true, false, false)
	c._add_receiver("r1", Vector3(-1.0, c.OPTIC_Y, -5.78), 0.0)

	# East Faraday Round-Trip Branch -> bounces straight back into pbs1 -> diverts South through Red Filter to r2!
	c._add_bench(Vector3(2.0, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_faraday("faraday1", Vector3(2.0, c.OPTIC_Y, 0.0), 90.0, false)
	c._add_bench(Vector3(5.2, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_end", Vector3(5.2, c.OPTIC_Y, 0.0), 240.0, 15.0)

	# South Return Branch: Filter Slot f_south ("red") -> South Red Receiver r2!
	c._add_bench(Vector3(-1.0, 0.0, 2.8), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_south", Vector3(-1.0, c.OPTIC_Y, 2.8), 0.0, "clear", true)
	c._add_receiver("r2", Vector3(-1.0, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))


static func build_26(c: Node3D) -> void:
	c._build_room_shell(14.0, 10.0, 3.8, 4.2, "29")
	c._place_player(Vector3(-1.0, 0.05, 3.6), 0.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-4.8, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("pol_in", Vector3(-4.8, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)

	# HWP (0° -> 45° flips 0° V -> 90° H so 100% takes the e-ray walk-off path!)
	c._add_bench(Vector3(-3.2, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_hwp("hwp1", Vector3(-3.2, c.OPTIC_Y, 0.0), 90.0, 0.0)

	# Calcite Crystal at (-1.0, 1.2, 0.0): starts flipped South (-1) -> solution flip North (+1)!
	c._add_bench(Vector3(-0.6, 0.0, 0.0), Vector3(1.5, 0.96, 1.8))
	c._add_calcite("calcite1", Vector3(-1.0, c.OPTIC_Y, 0.0), 90.0, -1.0)

	# Concrete pillar directly on Z = 0 blocking the straight o-ray!
	c._add_baffle(Vector3(2.2, 1.85, 0.0), Vector3(0.68, 3.7, 0.68))

	# High-Energy Receiver on North offset parallel track Z = -0.95 (requires full e-ray power!)
	c._add_receiver("r1", Vector3(6.78, c.OPTIC_Y, -0.95), -90.0, "any", 0.0, 10.0, Vector3.ZERO, 0.45)


static func build_27(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, 4.8, "30")
	c._place_player(Vector3(-1.5, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-7.2, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-5.8, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("pol_in", Vector3(-5.8, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)

	# Calcite at (-1.2, 1.2, 0.0): forward 0° V goes straight; returning 90° H walks South to Z = +0.95!
	c._add_bench(Vector3(-0.8, 0.0, 0.0), Vector3(1.5, 0.96, 1.8))
	c._add_calcite("calcite1", Vector3(-1.2, c.OPTIC_Y, 0.0), 90.0, -1.0)

	# Faraday Rotator (+45° non-reciprocal) + End Mirror (270°)
	c._add_bench(Vector3(1.8, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_faraday("faraday1", Vector3(1.8, c.OPTIC_Y, 0.0), 90.0, false)
	c._add_bench(Vector3(5.2, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_end", Vector3(5.2, c.OPTIC_Y, 0.0), 240.0, 15.0)

	# South Return Track (Z = +0.95 going -X): Mirror m_ret (45° -> +Z) -> HWP (22.5°) -> PBS1 (225°)!
	c._add_bench(Vector3(-4.5, 0.0, 1.05), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_ret", Vector3(-4.5, c.OPTIC_Y, 0.95), 15.0, 15.0)
	c._add_bench(Vector3(-4.5, 0.0, 2.0), Vector3(1.0, 0.96, 0.8))
	c._add_hwp("hwp_ret", Vector3(-4.5, c.OPTIC_Y, 2.0), 0.0, 0.0)
	c._add_bench(Vector3(-4.5, 0.0, 3.4), Vector3(1.1, 0.96, 1.1))
	c._add_pbs("pbs1", Vector3(-4.5, c.OPTIC_Y, 3.4), 225.0)

	# South 0° V -> gate_s -> r1; West 90° H -> gate_w -> r2
	c._add_bench(Vector3(-4.5, 0.0, 4.6), Vector3(0.85, 0.96, 0.85))
	c._add_polarizer("gate_s", Vector3(-4.5, c.OPTIC_Y, 4.6), 0.0, 0.0, true, false, false)
	c._add_receiver("r1", Vector3(-4.5, c.OPTIC_Y, 5.78), 180.0)

	c._add_bench(Vector3(-6.2, 0.0, 3.4), Vector3(0.85, 0.96, 0.85))
	c._add_polarizer("gate_w", Vector3(-6.2, c.OPTIC_Y, 3.4), 90.0, 90.0, true, false, false)
	c._add_receiver("r2", Vector3(-7.78, c.OPTIC_Y, 3.4), 90.0)


static func build_28(c: Node3D) -> void:
	c._build_room_shell(18.0, 14.0, 4.0, -7.0, "31")
	c._place_player(Vector3(-0.5, 0.05, 5.6), 0.0)

	c._add_emitter(Vector3(-8.6, c.OPTIC_Y, 0.0), Vector3.RIGHT)

	# Trap 1: Entry Polarizer starts ON at 45° — must turn OFF (F) so PBS1 splits unpolarized light losslessly!
	c._add_bench(Vector3(-7.0, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_polarizer("pol_in", Vector3(-7.0, c.OPTIC_Y, 0.0), 90.0, 45.0, true, true, true)
	c._add_bench(Vector3(-5.2, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_pbs("pbs1", Vector3(-5.2, c.OPTIC_Y, 0.0), 225.0)

	# NW High-Energy Branch: hwp_n (45°) -> Fixed 0° Gate -> High-Energy Receiver r1 (min_int = 0.42)
	c._add_bench(Vector3(-5.2, 0.0, -2.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_n", Vector3(-5.2, c.OPTIC_Y, -2.0), 0.0, 0.0)
	c._add_bench(Vector3(-5.2, 0.0, -4.2), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("gate_nw", Vector3(-5.2, c.OPTIC_Y, -4.2), 0.0, 0.0, true, false, false)
	c._add_receiver("r1", Vector3(-5.2, c.OPTIC_Y, -6.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.40)

	# Trap 2: East Highway — hwp_e (0° -> 22.5°) feeds Calcite (+1) BOTH tracks:
	#   North walk-off (90° H, Z=-0.95) -> m_top1 (225°) -> m_top2 (45°) -> PBS3 (reflects North into r2!)
	#   Straight East (0° V, Z=0.0) -> Faraday (+45°) -> PBS2 (90° H North -> hwp_ne 45° -> PBS3 transmits into r2!)
	c._add_bench(Vector3(-2.6, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_e", Vector3(-2.6, c.OPTIC_Y, 0.0), 90.0, 0.0)
	c._add_bench(Vector3(-0.2, 0.0, 0.0), Vector3(1.4, 0.96, 1.8))
	c._add_calcite("calcite1", Vector3(-0.6, c.OPTIC_Y, 0.0), 90.0, -1.0)

	# North Walk-Off Bypass Track (Z=-0.95 -> Z=-3.2 -> PBS3)
	c._add_bench(Vector3(2.4, 0.0, -0.95), Vector3(0.85, 0.96, 0.85))
	c._add_turntable_mirror("m_top1", Vector3(2.4, c.OPTIC_Y, -0.95), 195.0, 15.0)
	c._add_bench(Vector3(2.4, 0.0, -3.2), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_top2", Vector3(2.4, c.OPTIC_Y, -3.2), 15.0, 15.0)

	# East Faraday + PBS2 + End Mirror
	c._add_bench(Vector3(2.4, 0.0, 0.0), Vector3(0.85, 0.96, 0.85))
	c._add_faraday("faraday1", Vector3(2.4, c.OPTIC_Y, 0.0), 90.0, false)
	c._add_bench(Vector3(4.8, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_pbs("pbs2", Vector3(4.8, c.OPTIC_Y, 0.0), 225.0)
	c._add_bench(Vector3(7.5, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_end", Vector3(7.5, c.OPTIC_Y, 0.0), 240.0, 15.0)

	# NE Lossless PBS3 Recombination Branch -> High-Energy Receiver r2 (min_int = 0.40)
	c._add_bench(Vector3(4.8, 0.0, -1.6), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_ne", Vector3(4.8, c.OPTIC_Y, -1.6), 0.0, 0.0)
	c._add_bench(Vector3(4.8, 0.0, -3.2), Vector3(1.1, 0.96, 1.1))
	c._add_pbs("pbs3", Vector3(4.8, c.OPTIC_Y, -3.2), 225.0)
	c._add_receiver("r2", Vector3(4.8, c.OPTIC_Y, -6.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.32)

	# South Return Track (Z=+0.95 from Westbound Calcite walk-off) -> m_ret -> hwp_s -> PBS4 (225°) -> r3 & r4
	c._add_bench(Vector3(-3.2, 0.0, 1.05), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_ret", Vector3(-3.2, c.OPTIC_Y, 0.95), 15.0, 15.0)
	c._add_bench(Vector3(-3.2, 0.0, 2.2), Vector3(0.95, 0.96, 0.8))
	c._add_hwp("hwp_s", Vector3(-3.2, c.OPTIC_Y, 2.2), 0.0, 0.0)
	c._add_bench(Vector3(-3.2, 0.0, 3.8), Vector3(1.1, 0.96, 1.1))
	c._add_pbs("pbs4", Vector3(-3.2, c.OPTIC_Y, 3.8), 225.0)

	# South 0° V -> Fixed 0° Gate -> r3; West 90° H -> Fixed 90° Gate -> r4
	c._add_bench(Vector3(-3.2, 0.0, 5.2), Vector3(0.85, 0.96, 0.85))
	c._add_polarizer("gate_s", Vector3(-3.2, c.OPTIC_Y, 5.2), 0.0, 0.0, true, false, false)
	c._add_receiver("r3", Vector3(-3.2, c.OPTIC_Y, 6.78), 180.0, "any", 0.0, 10.0)

	c._add_bench(Vector3(-6.2, 0.0, 3.8), Vector3(0.85, 0.96, 0.85))
	c._add_polarizer("gate_w", Vector3(-6.2, c.OPTIC_Y, 3.8), 90.0, 90.0, true, false, false)
	c._add_receiver("r4", Vector3(-8.78, c.OPTIC_Y, 3.8), 90.0, "any", 0.0, 10.0)


