extends RefCounted
## Chapter 5: Wave Optics — Mach-Zehnder Interferometer, Fresnel-Arago Law & Quantum Eraser (34-36).


static func build_34(c: Node3D) -> void:
	# [Wave 34] Mach-Zehnder Interferometer (14m x 12m)
	# Initially phase1=0° -> East 100%, North 0% (destructive darkness!).
	# Flip phase1 to 180° (pi) -> East vanishes (0%), North blazes to 100% and ignites High-Energy r_north!
	c.coherent_mode = true
	c._build_room_shell(14.0, 12.0, 3.8, -4.5, "36")
	c._place_player(Vector3(-1.5, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.5), Vector3.RIGHT)

	# Splitter s1 at (-3.0, 1.5), fixed 225°: splits into Upper Arm (-Z) and Lower Arm (+X)
	c._add_bench(Vector3(-3.0, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_splitter("s1", Vector3(-3.0, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s1")

	# Upper Arm: Mirror m1 (-3.0, -2.5, 45° -> East) + Interactive Phase Shifter phase1 (0.0, -2.5)
	c._add_bench(Vector3(-3.0, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m1", Vector3(-3.0, c.OPTIC_Y, -2.5), 45.0, 15.0)
	c.controls.erase("m1")
	c._add_bench(Vector3(-0.2, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_phase_plate("phase1", Vector3(-0.2, c.OPTIC_Y, -2.5), 90.0, false)

	# Lower Arm: Mirror m2 (2.5, 1.5, 225° -> North)
	c._add_bench(Vector3(2.5, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m2", Vector3(2.5, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("m2")

	# Recombiner Splitter s2 at (2.5, -2.5), fixed 225°:
	# East output = constructive when phase1=0°; North output = constructive when phase1=180°!
	c._add_bench(Vector3(2.5, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_splitter("s2", Vector3(2.5, c.OPTIC_Y, -2.5), 225.0, 15.0)
	c.controls.erase("s2")

	# High-Energy North Receiver (requires constructive 100% power >= 0.72!)
	c._add_receiver("r_north", Vector3(2.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.90)


static func build_35(c: Node3D) -> void:
	# [Wave 35] Fresnel-Arago Law — Orthogonal Polarizations Do Not Interfere! (14m x 12m)
	# Both r_north and r_east must light up simultaneously!
	# Flipping phase1 only toggles 100%/0% <-> 0%/100% (always 1/2!).
	# Rotating hwp1 in Upper Arm to 45° makes arms orthogonal (90° H vs 0° V) -> breaks interference -> 50%/50% -> 2/2!
	c.coherent_mode = true
	c._build_room_shell(14.0, 12.0, 3.8, -4.5, "37")
	c._place_player(Vector3(-1.5, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.5), Vector3.RIGHT)
	c._add_bench(Vector3(-4.8, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_in", Vector3(-4.8, c.OPTIC_Y, 1.5), 90.0, 0.0, true, false, false)

	c._add_bench(Vector3(-3.0, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_splitter("s1", Vector3(-3.0, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s1")

	# Upper Arm: m1 -> Interactive HWP (0° -> 45°) + Interactive Phase Plate (decoy/experiment!)
	c._add_bench(Vector3(-3.0, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m1", Vector3(-3.0, c.OPTIC_Y, -2.5), 45.0, 15.0)
	c.controls.erase("m1")
	c._add_bench(Vector3(-1.0, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp1", Vector3(-1.0, c.OPTIC_Y, -2.5), 90.0, 0.0)
	c._add_bench(Vector3(0.6, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase1", Vector3(0.6, c.OPTIC_Y, -2.5), 90.0, false)

	# Lower Arm: m2
	c._add_bench(Vector3(2.5, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m2", Vector3(2.5, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("m2")

	# Recombiner s2 -> BOTH North r_north and East r_east must be lit!
	c._add_bench(Vector3(2.5, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_splitter("s2", Vector3(2.5, c.OPTIC_Y, -2.5), 225.0, 15.0)
	c.controls.erase("s2")

	c._add_receiver("r_north", Vector3(2.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0)
	c._add_receiver("r_east", Vector3(6.78, c.OPTIC_Y, -2.5), -90.0, "any", 0.0, 10.0)


static func build_36(c: Node3D) -> void:
	# [Wave 36] Quantum Eraser — Restore Destructive Interference to Lock a Dark-Fringe Null Sensor! (14m x 12m)
	# Upper Arm has a LOCKED HWP (45° -> 90° H), Lower Arm is 0° V -> interference destroyed (both ports 50%!).
	# North port has a DARK-FRINGE NULL SENSOR (r_dark: must receive ZERO light!), East port has r_east (must be lit!).
	# Solution: Turn ON pol_erase (45° diagonal) in front of r_dark to erase which-path info -> restores destructive 0% cancellation!
	c.coherent_mode = true
	c._build_room_shell(14.0, 12.0, 3.8, -4.5, "38")
	c._place_player(Vector3(-1.5, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.5), Vector3.RIGHT)
	c._add_bench(Vector3(-4.8, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_in", Vector3(-4.8, c.OPTIC_Y, 1.5), 90.0, 0.0, true, false, false)

	c._add_bench(Vector3(-3.0, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_splitter("s1", Vector3(-3.0, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s1")

	# Upper Arm: interactive m1 (starts 0° -> 45°) -> LOCKED HWP (45° marks path as 90° H!) + Interactive Phase Shifter phase1 (starts ON 180°!)
	c._add_bench(Vector3(-3.0, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m1", Vector3(-3.0, c.OPTIC_Y, -2.5), 0.0, 15.0)
	c._add_bench(Vector3(-1.0, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_mark", Vector3(-1.0, c.OPTIC_Y, -2.5), 90.0, 45.0)
	c.controls.erase("hwp_mark")
	c._add_bench(Vector3(0.6, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase1", Vector3(0.6, c.OPTIC_Y, -2.5), 90.0, true)

	# Lower Arm: interactive m2 (starts 180° -> 225°)
	c._add_bench(Vector3(2.5, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m2", Vector3(2.5, c.OPTIC_Y, 1.5), 180.0, 15.0)

	# Recombiner s2
	c._add_bench(Vector3(2.5, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_splitter("s2", Vector3(2.5, c.OPTIC_Y, -2.5), 225.0, 15.0)
	c.controls.erase("s2")

	# North Port: Quantum Eraser Polarizer pol_erase (starts OFF!) -> DARK-FRINGE NULL SENSOR r_dark!
	c._add_bench(Vector3(2.5, 0.0, -4.2), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_erase", Vector3(2.5, c.OPTIC_Y, -4.2), 0.0, 0.0, false, true, true)
	c._add_receiver("r_dark", Vector3(2.5, c.OPTIC_Y, -5.78), 0.0, "dark", 0.0, 10.0)

	# East Port: Normal Bright Receiver r_east (must stay lit!)
	c._add_receiver("r_east", Vector3(6.78, c.OPTIC_Y, -2.5), -90.0, "any", 0.0, 10.0)


static func build_37(c: Node3D) -> void:
	# [Wave 37] Cascaded Dual Mach-Zehnder Interferometer (16m x 12m)
	# MZI #1 feeds MZI #2! Must extinguish r_dark_n (phase1=0°), restore MZI #2 coherence (hwp2=0°),
	# and steer 100% power South to r_high (>=0.90) while extinguishing r_dark_e (phase2=180°)!
	c.coherent_mode = true
	c._build_room_shell(16.0, 12.0, 3.8, -5.8, "39")
	c._place_player(Vector3(-5.0, 0.05, 4.7), -15.0)

	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, 1.5), Vector3.RIGHT)

	# --- MZI #1 (Equal 7.5m arms: 3.5m + 4.0m) ---
	c._add_bench(Vector3(-6.0, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s1", Vector3(-6.0, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s1")

	c._add_bench(Vector3(-6.0, 0.0, -2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m1", Vector3(-6.0, c.OPTIC_Y, -2.0), 45.0, 15.0)
	c.controls.erase("m1")
	# phase1 starts ON (180° -> sends 100% North into r_dark_n!). Must turn OFF (0°)!
	c._add_bench(Vector3(-4.0, 0.0, -2.0), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase1", Vector3(-4.0, c.OPTIC_Y, -2.0), 90.0, true)

	c._add_bench(Vector3(-2.0, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m2", Vector3(-2.0, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("m2")

	c._add_bench(Vector3(-2.0, 0.0, -2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s2", Vector3(-2.0, c.OPTIC_Y, -2.0), 225.0, 15.0)
	c.controls.erase("s2")

	# MZI #1 North Port: Dark-Fringe Null Sensor r_dark_n!
	c._add_receiver("r_dark_n", Vector3(-2.0, c.OPTIC_Y, -5.78), 0.0, "dark", 0.0, 10.0)

	# --- MZI #2 (Equal 7.0m arms: 3.5m + 3.5m, polarized 0° V at entry) ---
	c._add_bench(Vector3(-0.2, 0.0, -2.0), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_mid", Vector3(-0.2, c.OPTIC_Y, -2.0), 90.0, 0.0, true, false, false)

	c._add_bench(Vector3(1.5, 0.0, -2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s3", Vector3(1.5, c.OPTIC_Y, -2.0), 315.0, 15.0)
	c.controls.erase("s3")

	# East/Top arm of MZI #2: hwp2 (starts 45° DECOY breaking interference -> must reset to 0°!) + m4
	c._add_bench(Vector3(3.2, 0.0, -2.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp2", Vector3(3.2, c.OPTIC_Y, -2.0), 90.0, 45.0)
	c._add_bench(Vector3(5.0, 0.0, -2.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m4", Vector3(5.0, c.OPTIC_Y, -2.0), 315.0, 15.0)
	c.controls.erase("m4")

	# South/Bottom arm of MZI #2: m3 + phase2 (starts 0° -> must flip to 180°!)
	c._add_bench(Vector3(1.5, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m3", Vector3(1.5, c.OPTIC_Y, 1.5), 135.0, 15.0)
	c.controls.erase("m3")
	c._add_bench(Vector3(3.2, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase2", Vector3(3.2, c.OPTIC_Y, 1.5), 90.0, false)

	c._add_bench(Vector3(5.0, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s4", Vector3(5.0, c.OPTIC_Y, 1.5), 315.0, 15.0)
	c.controls.erase("s4")

	# MZI #2 South Port: High-Energy Receiver r_high (pol_mid halves 1.0 -> 0.50, constructive = 0.50 >= 0.45!)
	c._add_receiver("r_high", Vector3(5.0, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.45)
	# MZI #2 East Port: Dark-Fringe Null Sensor r_dark_e!
	c._add_receiver("r_dark_e", Vector3(7.78, c.OPTIC_Y, 1.5), -90.0, "dark", 0.0, 10.0)


static func build_38(c: Node3D) -> void:
	# [Wave 38] Magneto-Optical Interferometer — Align Polarization with Faraday to Restore Interference! (14m x 12m)
	# Upper Arm: LOCKED HWP(22.5° -> 45°) + Interactive Faraday (OFF -> +45° = 90° H!)
	# Lower Arm: LOCKED HWP(45° -> 90° H) + Interactive Phase Plate (starts 180° -> 0°!)
	c.coherent_mode = true
	c._build_room_shell(14.0, 12.0, 3.8, -4.5, "40")
	c._place_player(Vector3(-1.5, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.5), Vector3.RIGHT)
	c._add_bench(Vector3(-4.8, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_in", Vector3(-4.8, c.OPTIC_Y, 1.5), 90.0, 0.0, true, false, false)

	c._add_bench(Vector3(-3.0, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_splitter("s1", Vector3(-3.0, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s1")

	# Upper Arm: interactive m1 (0°->45°) -> interactive HWP hwp_u (0°->22.5° = 45°) -> Interactive Faraday (OFF->ON +45° = 90° H!)
	c._add_bench(Vector3(-3.0, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m1", Vector3(-3.0, c.OPTIC_Y, -2.5), 0.0, 15.0)
	c._add_bench(Vector3(-1.2, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_u", Vector3(-1.2, c.OPTIC_Y, -2.5), 90.0, 0.0)
	c._add_bench(Vector3(0.6, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_faraday("faraday1", Vector3(0.6, c.OPTIC_Y, -2.5), 90.0, false)

	# Lower Arm: LOCKED HWP(45° -> 90° H) + Interactive Phase Plate (starts 180° -> 0°) + interactive m2 (180°->225°)
	c._add_bench(Vector3(-1.2, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_l", Vector3(-1.2, c.OPTIC_Y, 1.5), 90.0, 45.0)
	c.controls.erase("hwp_l")
	c._add_bench(Vector3(0.6, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase1", Vector3(0.6, c.OPTIC_Y, 1.5), 90.0, true)
	c._add_bench(Vector3(2.5, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m2", Vector3(2.5, c.OPTIC_Y, 1.5), 180.0, 15.0)

	c._add_bench(Vector3(2.5, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_splitter("s2", Vector3(2.5, c.OPTIC_Y, -2.5), 225.0, 15.0)
	c.controls.erase("s2")

	# North: Dark-Fringe Null Sensor r_dark; East: High-Energy Receiver r_high (>= 0.45)!
	c._add_receiver("r_dark", Vector3(2.5, c.OPTIC_Y, -5.78), 0.0, "dark", 0.0, 10.0)
	c._add_receiver("r_high", Vector3(6.78, c.OPTIC_Y, -2.5), -90.0, "any", 0.0, 10.0, Vector3.ZERO, 0.45)


static func build_39(c: Node3D) -> void:
	# [Chamber 39] Dual-Role Faraday — Single-Pass (+45°) AND Round-Trip (+90°) Simultaneously! (16m x 12m)
	# Trap: Using hwp_trap (22.5°) lights North 45° High-Energy target (single pass),
	#       but cancels back to 0° V on return -> South-West 90° H target stays DARK!
	# Solution: Keep hwp_trap=0°, turn ON faraday1 (+45°), set s_mid=225°, m_end=270°:
	#   - Single-pass (+45°): 0° V -> 45° -> reflects North off s_mid -> 100% passes gate_45 -> r_north (0.25 >= 0.22)!
	#   - Round-trip (+90°): 45° bounces off m_end -> back through faraday1 -> 90° H -> reflects South off pbs1 -> r_sw (0.125 >= 0.11)!
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "41")
	c._place_player(Vector3(-1.0, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-6.2, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_in", Vector3(-6.2, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)

	# pbs1 (225°): transmits forward 0° V East; reflects returning 90° H South!
	c._add_bench(Vector3(-4.4, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_pbs("pbs1", Vector3(-4.4, c.OPTIC_Y, 0.0), 225.0)

	# Reciprocal HWP decoy (starts 22.5°! Lights r_north on single pass, but cancels on return -> must reset to 0°!)
	c._add_bench(Vector3(-2.6, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_trap", Vector3(-2.6, c.OPTIC_Y, 0.0), 90.0, 22.5)

	# Non-Reciprocal Faraday Rotator (starts OFF -> must turn ON +45°!)
	c._add_bench(Vector3(-0.8, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_faraday("faraday1", Vector3(-0.8, c.OPTIC_Y, 0.0), 90.0, false)

	# 50/50 Splitter s_mid (starts 255° -> 225°): reflects single-pass 45° North, transmits 45° East to m_end!
	c._add_bench(Vector3(1.8, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_splitter("s_mid", Vector3(1.8, c.OPTIC_Y, 0.0), 255.0, 15.0)

	# North Branch (Single-Pass +45° verification!): Fixed 45° Gate -> High-Energy r_north (>= 0.22)
	c._add_bench(Vector3(1.8, 0.0, -3.2), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("gate_45", Vector3(1.8, c.OPTIC_Y, -3.2), 0.0, 45.0, true, false, false)
	c._add_receiver("r_north", Vector3(1.8, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.22)

	# End Mirror m_end (starts 240° -> 270°): bounces 45° straight back West through s_mid & faraday1!
	c._add_bench(Vector3(5.6, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_end", Vector3(5.6, c.OPTIC_Y, 0.0), 240.0, 15.0)

	# South-West Branch (Round-Trip +90° verification!): Fixed 90° H Gate -> High-Energy r_sw (>= 0.11)
	c._add_bench(Vector3(-4.4, 0.0, 3.2), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("gate_90", Vector3(-4.4, c.OPTIC_Y, 3.2), 0.0, 90.0, true, false, false)
	c._add_receiver("r_sw", Vector3(-4.4, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.11)


static func build_40(c: Node3D) -> void:
	# [Wave 40] Wave Optics Sanctum — 2x2 Crossbar MZI + Dual-Role Single/Round-Trip Faraday! (20m x 14m)
	# Fuses EVERY Wave Optics & Magneto-Optics principle into ONE unified, zero-bloat architecture:
	# - Trap 1: pol_in starts ON at 45° (loses 50% power -> all 3 high-energy targets fail!)
	# - Shared 2x2 MZI: Both 0° V (West) and 90° H (South via m_in1/m_in2) share ONE interferometer!
	# - Coupled Coherence: Lower Arm has LOCKED HWP(45°); Upper Arm hwp_u must match 45° (0°<->90°)!
	# - Crossbar Swap: phase_u = 180° swaps outputs so 90° H exits North (-> r_nw_high 0.50, r_n_dark 0.00)
	#   and pure 0° V exits East (-> r_mid_dark 0.00, 0° V enters the Faraday cavity)!
	# - Trap 2 & Dual-Role Faraday: hwp_trap starts at 22.5° (decoy lights r_ne_high on single pass,
	#   cancels to 0° V on return -> r_s_high = 0.00!). Zero hwp_trap (0°), turn faraday_e ON (+45°),
	#   align m_end = 270° -> single-pass 45° lights r_ne_high (0.25) AND round-trip 90° H reflects South
	#   off pbs_e to light r_s_high (0.125)!
	c.coherent_mode = true
	c._build_room_shell(20.0, 14.0, 4.0, -8.2, "42")
	c._place_player(Vector3(-5.0, 0.05, 5.6), -15.0)

	c._add_emitter(Vector3(-9.5, c.OPTIC_Y, 1.5), Vector3.RIGHT)

	# Trap 1: Entry polarizer starts ON at 45° -> must turn OFF (F) for lossless 1.0 split at pbs1!
	c._add_bench(Vector3(-8.1, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_in", Vector3(-8.1, c.OPTIC_Y, 1.5), 90.0, 45.0, true, true, true)
	c._add_bench(Vector3(-6.5, 0.0, 1.5), Vector3(1.1, 0.96, 1.1))
	c._add_pbs("pbs1", Vector3(-6.5, c.OPTIC_Y, 1.5), 315.0)

	# South Feed Routing: brings 90° H into s1's South port!
	c._add_bench(Vector3(-6.5, 0.0, 4.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_in1", Vector3(-6.5, c.OPTIC_Y, 4.5), 105.0, 15.0)
	c._add_bench(Vector3(-4.0, 0.0, 4.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_in2", Vector3(-4.0, c.OPTIC_Y, 4.5), 195.0, 15.0)

	# --- CENTRAL SHARED 2x2 CROSSBAR MZI (Equal 8.0m arms: 4.0m + 4.0m) ---
	c._add_bench(Vector3(-4.0, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s1", Vector3(-4.0, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s1")

	# Upper Arm: m1 -> Interactive hwp_u (0° -> 45°) -> Interactive phase_u (0° -> 180°) -> s2
	c._add_bench(Vector3(-4.0, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m1", Vector3(-4.0, c.OPTIC_Y, -2.5), 45.0, 15.0)
	c.controls.erase("m1")
	c._add_bench(Vector3(-2.3, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_u", Vector3(-2.3, c.OPTIC_Y, -2.5), 90.0, 0.0)
	c._add_bench(Vector3(-0.9, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase_u", Vector3(-0.9, c.OPTIC_Y, -2.5), 90.0, false)

	# Lower Arm: LOCKED HWP(45°) -> m2 -> s2
	c._add_bench(Vector3(-2.0, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_hwp("hwp_l", Vector3(-2.0, c.OPTIC_Y, 1.5), 90.0, 45.0)
	c.controls.erase("hwp_l")
	c._add_bench(Vector3(0.0, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m2", Vector3(0.0, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("m2")

	c._add_bench(Vector3(0.0, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s2", Vector3(0.0, c.OPTIC_Y, -2.5), 225.0, 15.0)
	c.controls.erase("s2")

	# North Output of s2: pbs_n (315°) -> North r_n_dark (DARK, 0° V=0) & West Malus 3-Polarizer Bridge!
	# West corridor: 90° H (0.50) -> Interactive pol_bridge (OFF -> ON 45°) -> Fixed 0° V gate -> r_nw_high (>=0.11, ideal 0.125)!
	c._add_bench(Vector3(0.0, 0.0, -4.6), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_n", Vector3(0.0, c.OPTIC_Y, -4.6), 315.0)
	c._add_receiver("r_n_dark", Vector3(0.0, c.OPTIC_Y, -6.78), 0.0, "dark", 0.0, 10.0)
	c._add_bench(Vector3(-3.8, 0.0, -4.6), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_bridge", Vector3(-3.8, c.OPTIC_Y, -4.6), 90.0, 0.0, false, true, true)
	c._add_bench(Vector3(-7.2, 0.0, -4.6), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("gate_nw_0", Vector3(-7.2, c.OPTIC_Y, -4.6), 90.0, 0.0, true, false, false)
	c._add_receiver("r_nw_high", Vector3(-9.78, c.OPTIC_Y, -4.6), 90.0, "any", 0.0, 10.0, Vector3.ZERO, 0.11)

	# East Output of s2: 4-Port PBS Separator + Single/Round-Trip Faraday Cavity!
	c._add_bench(Vector3(2.4, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_e", Vector3(2.4, c.OPTIC_Y, -2.5), 225.0)
	c._add_receiver("r_mid_dark", Vector3(2.4, c.OPTIC_Y, -6.78), 0.0, "dark", 0.0, 10.0)

	# South Port of pbs_e: receives round-trip 90° H echo!
	c._add_bench(Vector3(2.4, 0.0, 2.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("gate_90", Vector3(2.4, c.OPTIC_Y, 2.5), 0.0, 90.0, true, false, false)
	c._add_receiver("r_s_high", Vector3(2.4, c.OPTIC_Y, 6.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.11)

	# East Cavity: Reciprocal Trap hwp_trap (22.5° -> 0°) + Dual-Role faraday_e (OFF -> ON) + s_mid + m_end
	c._add_bench(Vector3(3.9, 0.0, -2.5), Vector3(0.9, 0.96, 0.9))
	c._add_hwp("hwp_trap", Vector3(3.9, c.OPTIC_Y, -2.5), 90.0, 22.5)
	c._add_bench(Vector3(5.3, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_faraday("faraday_e", Vector3(5.3, c.OPTIC_Y, -2.5), 90.0, false)
	c._add_bench(Vector3(6.9, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_mid", Vector3(6.9, c.OPTIC_Y, -2.5), 225.0, 15.0)
	c.controls.erase("s_mid")
	c._add_bench(Vector3(8.6, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_end", Vector3(8.6, c.OPTIC_Y, -2.5), 240.0, 15.0)

	# North Single-Pass 45° Gate + High-Energy Target (>= 0.22, ideal 0.25)
	c._add_bench(Vector3(6.9, 0.0, -4.7), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("gate_45", Vector3(6.9, c.OPTIC_Y, -4.7), 0.0, 45.0, true, false, false)
	c._add_receiver("r_ne_high", Vector3(6.9, c.OPTIC_Y, -6.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.22)


static func build_43(c: Node3D) -> void:
	# [Wave 43] Michelson Interferometer — Round-Trip Phase Doubling (λ/4 = 90° -> 180° round-trip vs λ/2 = 180° -> 360°=0°!)
	c.coherent_mode = true
	c._build_room_shell(14.0, 12.0, 3.8, -5.0, "43")
	c._place_player(Vector3(-4.5, 0.05, 4.6), -20.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 0.0), Vector3.RIGHT)

	# Input extraction splitter s_in (-3.5, 0.0, 135°): passes 50% East to Michelson, taps West return North to r_nw_high!
	c._add_bench(Vector3(-3.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_in", Vector3(-3.5, c.OPTIC_Y, 0.0), 135.0, 15.0)
	c.controls.erase("s_in")
	c._add_receiver("r_nw_high", Vector3(-3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.20)

	# Michelson central beam splitter s_m (0.0, 0.0, starts 180° -> 225°) with equal 3.5m North & East arms
	c._add_bench(Vector3(0.0, 0.0, 0.0), Vector3(1.05, 0.96, 1.05))
	c._add_turntable_splitter("s_m", Vector3(0.0, c.OPTIC_Y, 0.0), 180.0, 15.0)

	# North Arm (3.5m): Teaching decoy 180° (λ/2) phase plate (round-trip = 360° = 0°!) + interactive mirror m_n (30° -> 0°)
	c._add_bench(Vector3(0.0, 0.0, -1.8), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase_half", Vector3(0.0, c.OPTIC_Y, -1.8), 0.0, false, 180.0)
	c._add_bench(Vector3(0.0, 0.0, -3.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_n", Vector3(0.0, c.OPTIC_Y, -3.5), 30.0, 15.0)

	# East Arm (3.5m): Quarter-wave 90° (λ/4) phase plate (round-trip = 180° -> flips fringes!) + interactive mirror m_e (240° -> 270°)
	c._add_bench(Vector3(1.8, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("qphase_e", Vector3(1.8, c.OPTIC_Y, 0.0), 90.0, false, 90.0)
	c._add_bench(Vector3(3.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_e", Vector3(3.5, c.OPTIC_Y, 0.0), 240.0, 15.0)

	# South Port: DARK-FRINGE NULL SENSOR r_dark_s (initially 100% lit -> must vanish to 0%!)
	c._add_receiver("r_dark_s", Vector3(0.0, c.OPTIC_Y, 5.78), 180.0, "dark", 0.0, 10.0)


static func build_44(c: Node3D) -> void:
	# [Wave 44] Optical Isolator — One-Way Back-Reflection Protection (Faraday + PBS vs Reciprocal HWP Trap!)
	c.coherent_mode = true
	c._build_room_shell(16.0, 12.0, 3.8, -6.0, "44")
	c._place_player(Vector3(-6.2, 0.05, 4.6), -20.0)

	c._add_emitter(Vector3(-7.2, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-6.1, 0.0, 0.0), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-6.1, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)

	# Back-reflection monitor tap s_tap (-5.0, 0.0, 135°) -> guards r_dark_back!
	c._add_bench(Vector3(-5.0, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_splitter("s_tap", Vector3(-5.0, c.OPTIC_Y, 0.0), 135.0, 15.0)
	c.controls.erase("s_tap")
	c._add_receiver("r_dark_back", Vector3(-5.0, c.OPTIC_Y, -5.78), 0.0, "dark", 0.0, 10.0)

	# Isolator PBS (-3.5, 0.0, 225°): passes 0° V forward, dumps returning 90° H South into r_iso_dump!
	c._add_bench(Vector3(-3.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_iso", Vector3(-3.5, c.OPTIC_Y, 0.0), 225.0)
	c._add_receiver("r_iso_dump", Vector3(-3.5, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.05, 90.0)

	# Reciprocal trap hwp_decoy (starts 22.5° -> must set 0°) + Non-reciprocal faraday_iso (starts OFF -> must turn ON!)
	c._add_bench(Vector3(-2.0, 0.0, 0.0), Vector3(0.9, 0.96, 0.9))
	c._add_hwp("hwp_decoy", Vector3(-2.0, c.OPTIC_Y, 0.0), 90.0, 22.5)
	c._add_bench(Vector3(-0.6, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_faraday("faraday_iso", Vector3(-0.6, c.OPTIC_Y, 0.0), 90.0, false)

	# Downstream splitter s_mid (1.5, 0.0, starts 180° -> 225°): North branch -> 45° Polarized Receiver; East -> retro mirror m_back (240° -> 270°)!
	c._add_bench(Vector3(1.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_mid", Vector3(1.5, c.OPTIC_Y, 0.0), 180.0, 15.0)
	c._add_receiver("r_north_pol", Vector3(1.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.10, 45.0)

	c._add_bench(Vector3(4.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_back", Vector3(4.5, c.OPTIC_Y, 0.0), 240.0, 15.0)


static func build_45(c: Node3D) -> void:
	# [Wave 45] Dual-Color Coherent Multiplexer — Red Constructive North & Blue Constructive East out of SAME Splitter!
	# All 3 optical paths (Upper Red, Upper Blue, Lower Magenta) are matched to EXACTLY 16.0m!
	c.coherent_mode = true
	c._build_room_shell(16.0, 12.0, 3.8, -6.0, "45")
	c._place_player(Vector3(-5.8, 0.05, 4.7), -20.0)

	# Coaxial Red (1,0,0) + Blue (0,0,1) independent coherent lasers entering the same MZI!
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 1.5), Vector3.RIGHT, 0.018, 0.0, Vector3(1.0, 0.0, 0.0))
	c._add_emitter(Vector3(-7.4, c.OPTIC_Y, 1.5), Vector3.RIGHT, 0.018, 0.0, Vector3(0.0, 0.0, 1.0))

	# Entry 50/50 Splitter s1 (-4.5, 1.5, 225°)
	c._add_bench(Vector3(-4.5, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s1", Vector3(-4.5, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s1")

	# --- UPPER ARM (total 16.0m for both Red & Blue) ---
	c._add_bench(Vector3(-4.5, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_up", Vector3(-4.5, c.OPTIC_Y, -2.5), 45.0, 15.0)
	c.controls.erase("m_up")

	# Interactive Dichroic d_split (-2.5, -2.5, starts 180° "all" -> 225° coat="red"): reflects Red North (-4.5), transmits Blue East
	c._add_bench(Vector3(-2.5, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_dichroic_splitter("d_split", Vector3(-2.5, c.OPTIC_Y, -2.5), 180.0, 15.0, "all", true)

	# Red Sub-Detour (z = -4.5): m_r1 (45° N->E) -> phase_red (OFF -> ON 180°) -> m_r2 (315° E->S) -> d_merge (225° S->E)
	c._add_bench(Vector3(-2.5, 0.0, -4.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_r1", Vector3(-2.5, c.OPTIC_Y, -4.5), 45.0, 15.0)
	c.controls.erase("m_r1")
	c._add_bench(Vector3(-0.5, 0.0, -4.5), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("phase_red", Vector3(-0.5, c.OPTIC_Y, -4.5), 90.0, false, 180.0)
	c._add_bench(Vector3(1.5, 0.0, -4.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_r2", Vector3(1.5, c.OPTIC_Y, -4.5), 315.0, 15.0)
	c.controls.erase("m_r2")

	# Blue Sub-Detour (z = -0.5): m_b1 (315° E->S) -> m_b2 (135° S->E) -> phase_blue (ON -> OFF) -> m_b3 (225° E->N) -> m_b4 (45° N->E)
	c._add_bench(Vector3(-1.5, 0.0, -2.5), Vector3(0.85, 0.96, 0.85))
	c._add_turntable_mirror("m_b1", Vector3(-1.5, c.OPTIC_Y, -2.5), 315.0, 15.0)
	c.controls.erase("m_b1")
	c._add_bench(Vector3(-1.5, 0.0, -0.5), Vector3(0.85, 0.96, 0.85))
	c._add_turntable_mirror("m_b2", Vector3(-1.5, c.OPTIC_Y, -0.5), 135.0, 15.0)
	c.controls.erase("m_b2")
	c._add_bench(Vector3(-0.5, 0.0, -0.5), Vector3(0.85, 0.96, 0.85))
	c._add_phase_plate("phase_blue", Vector3(-0.5, c.OPTIC_Y, -0.5), 90.0, true, 180.0)
	c._add_bench(Vector3(0.5, 0.0, -0.5), Vector3(0.85, 0.96, 0.85))
	c._add_turntable_mirror("m_b3", Vector3(0.5, c.OPTIC_Y, -0.5), 225.0, 15.0)
	c.controls.erase("m_b3")
	c._add_bench(Vector3(0.5, 0.0, -2.5), Vector3(0.85, 0.96, 0.85))
	c._add_turntable_mirror("m_b4", Vector3(0.5, c.OPTIC_Y, -2.5), 45.0, 15.0)
	c.controls.erase("m_b4")

	# Recombine Red & Blue into Upper Arm via interactive d_merge (1.5, -2.5, starts 90° "all" -> 135° coat="red"!)
	c._add_bench(Vector3(1.5, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_dichroic_splitter("d_merge", Vector3(1.5, c.OPTIC_Y, -2.5), 90.0, 15.0, "all", true)

	# --- LOWER ARM (matched 16.0m: 2 + 2 + 6 + 6 = 16.0m) ---
	c._add_bench(Vector3(-2.5, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_lo1", Vector3(-2.5, c.OPTIC_Y, 1.5), 315.0, 15.0)
	c.controls.erase("m_lo1")
	c._add_bench(Vector3(-2.5, 0.0, 3.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_lo2", Vector3(-2.5, c.OPTIC_Y, 3.5), 135.0, 15.0)
	c.controls.erase("m_lo2")
	c._add_bench(Vector3(3.5, 0.0, 3.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_lo3", Vector3(3.5, c.OPTIC_Y, 3.5), 180.0, 15.0)

	# Recombiner 50/50 Splitter s2 (3.5, -2.5, 225°)
	c._add_bench(Vector3(3.5, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s2", Vector3(3.5, c.OPTIC_Y, -2.5), 225.0, 15.0)
	c.controls.erase("s2")

	# North requires Pure Red (Blue must cancel!), East requires Pure Blue (Red must cancel!)
	c._add_receiver("r_north_red", Vector3(3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.70)
	c._add_receiver("r_east_blue", Vector3(7.78, c.OPTIC_Y, -2.5), -90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0), 0.70)


static func build_46(c: Node3D) -> void:
	# [Wave 46] Michelson Faraday Quantum Eraser — Round-Trip Faraday breaks interference -> 45° Polarizer + λ/4 restores Dark Lock!
	c.coherent_mode = true
	c._build_room_shell(14.0, 12.0, 3.8, -5.0, "46")
	c._place_player(Vector3(-4.8, 0.05, 4.6), -20.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 0.0), Vector3.RIGHT)
	c._add_bench(Vector3(-5.0, 0.0, 0.0), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-5.0, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)

	c._add_bench(Vector3(-3.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_in", Vector3(-3.5, c.OPTIC_Y, 0.0), 135.0, 15.0)
	c.controls.erase("s_in")
	c._add_receiver("r_nw", Vector3(-3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.05)

	# Michelson splitter s_m (0, 0, 225°)
	c._add_bench(Vector3(0.0, 0.0, 0.0), Vector3(1.05, 0.96, 1.05))
	c._add_turntable_splitter("s_m", Vector3(0.0, c.OPTIC_Y, 0.0), 225.0, 15.0)
	c.controls.erase("s_m")

	# North Arm (3.5m): Quarter-wave 90° phase plate qphase_n (starts OFF -> ON for 180° round-trip!) + mirror m_n
	c._add_bench(Vector3(0.0, 0.0, -1.8), Vector3(0.95, 0.96, 0.95))
	c._add_phase_plate("qphase_n", Vector3(0.0, c.OPTIC_Y, -1.8), 0.0, false, 90.0)
	c._add_bench(Vector3(0.0, 0.0, -3.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_n", Vector3(0.0, c.OPTIC_Y, -3.5), 0.0, 15.0)
	c.controls.erase("m_n")

	# East Arm (3.5m): Faraday rotator faraday_e (starts OFF -> ON for +90° round-trip orthogonalization!) + mirror m_e
	c._add_bench(Vector3(1.8, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_faraday("faraday_e", Vector3(1.8, c.OPTIC_Y, 0.0), 90.0, false)
	c._add_bench(Vector3(3.5, 0.0, 0.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_mirror("m_e", Vector3(3.5, c.OPTIC_Y, 0.0), 270.0, 15.0)
	c.controls.erase("m_e")

	# South Port: Removable Quantum Eraser Polarizer pol_erase (starts OFF -> ON 45°) -> DARK-FRINGE r_dark_s!
	c._add_bench(Vector3(0.0, 0.0, 3.2), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_erase", Vector3(0.0, c.OPTIC_Y, 3.2), 0.0, 0.0, false, true, true)
	c._add_receiver("r_dark_s", Vector3(0.0, c.OPTIC_Y, 5.78), 180.0, "dark", 0.0, 10.0)


static func build_47(c: Node3D) -> void:
	# [Wave 47] Quantum Interference Sanctum — Dual-Wing Finale:
	# Upper Wing: Quantum Eraser MZI (r_dark_u + r_east_u)
	# Lower Wing: Optical Isolator + Michelson Round-Trip Interferometer (r_dark_back + r_dark_m + r_iso_dump)
	c.coherent_mode = true
	c._build_room_shell(18.0, 14.0, 4.0, -7.0, "47")
	c._place_player(Vector3(-7.0, 0.05, 5.6), -20.0)

	c._add_emitter(Vector3(-8.4, c.OPTIC_Y, 1.5), Vector3.RIGHT)
	c._add_bench(Vector3(-7.2, 0.0, 1.5), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-7.2, c.OPTIC_Y, 1.5), 90.0, 0.0, true, false, false)

	# Master splitter s_main (-5.8, 1.5, 225°): splits into Upper Quantum Eraser Wing (-Z) & Lower Isolator-Michelson Wing (+X)
	c._add_bench(Vector3(-5.8, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_main", Vector3(-5.8, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s_main")

	# === UPPER WING: Quantum Eraser MZI (z in [-5.0, -2.0]) ===
	c._add_bench(Vector3(-5.8, 0.0, -2.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_u0", Vector3(-5.8, c.OPTIC_Y, -2.0), 45.0, 15.0)
	c.controls.erase("m_u0")
	c._add_bench(Vector3(-3.5, 0.0, -2.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_splitter("s_u1", Vector3(-3.5, c.OPTIC_Y, -2.0), 225.0, 15.0)
	c.controls.erase("s_u1")
	c._add_bench(Vector3(-3.5, 0.0, -5.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_u1", Vector3(-3.5, c.OPTIC_Y, -5.0), 45.0, 15.0)
	c.controls.erase("m_u1")
	# Locked 45° HWP marks Upper Arm -> 90° H! Interactive phase_u (starts ON 180° -> must turn OFF 0°!)
	c._add_bench(Vector3(-1.5, 0.0, -5.0), Vector3(0.9, 0.96, 0.9))
	c._add_hwp("hwp_mark", Vector3(-1.5, c.OPTIC_Y, -5.0), 90.0, 45.0)
	c.controls.erase("hwp_mark")
	c._add_bench(Vector3(0.5, 0.0, -5.0), Vector3(0.9, 0.96, 0.9))
	c._add_phase_plate("phase_u", Vector3(0.5, c.OPTIC_Y, -5.0), 90.0, true, 180.0)
	c._add_bench(Vector3(2.5, 0.0, -2.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_u2", Vector3(2.5, c.OPTIC_Y, -2.0), 225.0, 15.0)
	c.controls.erase("m_u2")
	c._add_bench(Vector3(2.5, 0.0, -5.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_splitter("s_u2", Vector3(2.5, c.OPTIC_Y, -5.0), 225.0, 15.0)
	c.controls.erase("s_u2")
	# North Port of Upper Wing: Quantum Eraser pol_erase (starts OFF -> ON 45°) -> DARK r_dark_u!
	c._add_bench(Vector3(2.5, 0.0, -6.0), Vector3(0.85, 0.96, 0.85))
	c._add_polarizer("pol_erase", Vector3(2.5, c.OPTIC_Y, -6.0), 0.0, 0.0, false, true, true)
	c._add_receiver("r_dark_u", Vector3(2.5, c.OPTIC_Y, -6.78), 0.0, "dark", 0.0, 10.0)
	c._add_receiver("r_east_u", Vector3(8.78, c.OPTIC_Y, -5.0), -90.0, "any", 0.0, 10.0, Vector3.ZERO, 0.10)

	# === LOWER WING: Optical Isolator + Michelson Round-Trip Interferometer ===
	# s_tap (-3.8, 1.5, 225°) taps any leaked West back-reflection South to r_dark_back!
	c._add_bench(Vector3(-3.8, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_splitter("s_tap", Vector3(-3.8, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s_tap")
	c._add_receiver("r_dark_back", Vector3(-3.8, c.OPTIC_Y, 6.78), 180.0, "dark", 0.0, 10.0)

	# Isolator PBS (-2.0, 1.5, 225°): dumps returning 90° H South into r_iso_dump!
	c._add_bench(Vector3(-2.0, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_iso", Vector3(-2.0, c.OPTIC_Y, 1.5), 225.0)
	c._add_receiver("r_iso_dump", Vector3(-2.0, c.OPTIC_Y, 6.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.10, 90.0)

	# Reciprocal trap hwp_trap (starts 22.5° -> 0°) + Non-reciprocal faraday_iso (starts OFF -> ON!)
	c._add_bench(Vector3(-0.4, 0.0, 1.5), Vector3(0.9, 0.96, 0.9))
	c._add_hwp("hwp_trap", Vector3(-0.4, c.OPTIC_Y, 1.5), 90.0, 22.5)
	c._add_bench(Vector3(1.2, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_faraday("faraday_iso", Vector3(1.2, c.OPTIC_Y, 1.5), 90.0, false)

	# Michelson splitter s_m (3.5, 1.5, 225°) with equal 3.0m North & East arms!
	c._add_bench(Vector3(3.5, 0.0, 1.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_m", Vector3(3.5, c.OPTIC_Y, 1.5), 225.0, 15.0)
	c.controls.erase("s_m")
	c._add_bench(Vector3(3.5, 0.0, -1.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_mn", Vector3(3.5, c.OPTIC_Y, -1.5), 0.0, 15.0)
	c.controls.erase("m_mn")
	# East Michelson Arm: λ/4 phase plate qphase_m (starts OFF -> ON 90° = 180° round-trip -> extinguishes r_dark_m & blasts West to r_iso_dump!)
	c._add_bench(Vector3(5.0, 0.0, 1.5), Vector3(0.9, 0.96, 0.9))
	c._add_phase_plate("qphase_m", Vector3(5.0, c.OPTIC_Y, 1.5), 90.0, false, 90.0)
	c._add_bench(Vector3(6.5, 0.0, 1.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_me", Vector3(6.5, c.OPTIC_Y, 1.5), 270.0, 15.0)
	c.controls.erase("m_me")

	# Michelson South Port: DARK r_dark_m (initially 100% lit -> vanishes when qphase_m=ON!)
	c._add_receiver("r_dark_m", Vector3(3.5, c.OPTIC_Y, 6.78), 180.0, "dark", 0.0, 10.0)


static func build_48(c: Node3D) -> void:
	# [Wave 48] Ultimate Coherent Sanctum (20m x 16m) — 100% Equal-Arm Grand Finale!
	# Wing A (North): 14.5m Triple-Matched Dual-Color MZI + Polarization Coherence Lock (r_north_red_90 + r_ne_blue_90 + r_east_dark)
	# Wing B (South): Optical Isolator + 2.5m Equal-Arm Michelson Round-Trip Interferometer (r_dark_back + r_iso_dump + r_dark_m)
	c.coherent_mode = true
	c._build_room_shell(20.0, 16.0, 4.2, -7.5, "48")
	c._place_player(Vector3(-7.6, 0.05, 6.4), -20.0)

	# Coaxial Red (1,0,0) + Blue (0,0,1) independent coherent lasers -> fixed 0° V polarizer
	c._add_emitter(Vector3(-9.4, c.OPTIC_Y, 3.5), Vector3.RIGHT, 0.018, 0.0, Vector3(1.0, 0.0, 0.0))
	c._add_emitter(Vector3(-9.4, c.OPTIC_Y, 3.5), Vector3.RIGHT, 0.018, 0.0, Vector3(0.0, 0.0, 1.0))
	c._add_bench(Vector3(-8.0, 0.0, 3.5), Vector3(0.9, 0.96, 0.9))
	c._add_polarizer("pol_in", Vector3(-8.0, c.OPTIC_Y, 3.5), 90.0, 0.0, true, false, false)

	# Master entry splitter s_main (-6.2, 3.5, 225°): North -> Wing A, East -> Wing B
	c._add_bench(Vector3(-6.2, 0.0, 3.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_main", Vector3(-6.2, c.OPTIC_Y, 3.5), 225.0, 15.0)
	c.controls.erase("s_main")

	# === WING A: Triple-Matched 14.5m Dual-Color Coherent MZI + PBS 90° Filter ===
	c._add_bench(Vector3(-6.2, 0.0, -1.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_u0", Vector3(-6.2, c.OPTIC_Y, -1.0), 45.0, 15.0)
	c.controls.erase("m_u0")
	c._add_bench(Vector3(-4.5, 0.0, -1.0), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_u1", Vector3(-4.5, c.OPTIC_Y, -1.0), 225.0, 15.0)
	c.controls.erase("s_u1")

	# Wing A Upper Arm (14.5m): m_u1 (-4.5, -3.5) -> d_split (-2.5, -3.5, red) -> Red/Blue detours -> d_merge (1.5, -3.5) -> locked hwp_mark (45°) -> s_u2 (3.5, -3.5)
	c._add_bench(Vector3(-4.5, 0.0, -3.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_u1", Vector3(-4.5, c.OPTIC_Y, -3.5), 45.0, 15.0)
	c.controls.erase("m_u1")
	c._add_bench(Vector3(-2.5, 0.0, -3.5), Vector3(0.95, 0.96, 0.95))
	c._add_dichroic_splitter("d_split", Vector3(-2.5, c.OPTIC_Y, -3.5), 225.0, 15.0, "red", false)
	c.controls.erase("d_split")

	# Red Sub-Detour (z = -5.5): m_r1 -> phase_red (OFF -> ON 180°) -> m_r2
	c._add_bench(Vector3(-2.5, 0.0, -5.5), Vector3(0.9, 0.96, 0.9))
	c._add_turntable_mirror("m_r1", Vector3(-2.5, c.OPTIC_Y, -5.5), 45.0, 15.0)
	c.controls.erase("m_r1")
	c._add_bench(Vector3(-0.5, 0.0, -5.5), Vector3(0.9, 0.96, 0.9))
	c._add_phase_plate("phase_red", Vector3(-0.5, c.OPTIC_Y, -5.5), 90.0, false, 180.0)
	c._add_bench(Vector3(1.5, 0.0, -5.5), Vector3(0.9, 0.96, 0.9))
	c._add_turntable_mirror("m_r2", Vector3(1.5, c.OPTIC_Y, -5.5), 315.0, 15.0)
	c.controls.erase("m_r2")

	# Blue Sub-Detour (z = -1.5): m_b1 -> m_b2 -> phase_blue (ON -> OFF 0°) -> m_b3 -> m_b4
	c._add_bench(Vector3(-1.5, 0.0, -3.5), Vector3(0.82, 0.96, 0.82))
	c._add_turntable_mirror("m_b1", Vector3(-1.5, c.OPTIC_Y, -3.5), 315.0, 15.0)
	c.controls.erase("m_b1")
	c._add_bench(Vector3(-1.5, 0.0, -1.5), Vector3(0.82, 0.96, 0.82))
	c._add_turntable_mirror("m_b2", Vector3(-1.5, c.OPTIC_Y, -1.5), 135.0, 15.0)
	c.controls.erase("m_b2")
	c._add_bench(Vector3(-0.5, 0.0, -1.5), Vector3(0.82, 0.96, 0.82))
	c._add_phase_plate("phase_blue", Vector3(-0.5, c.OPTIC_Y, -1.5), 90.0, true, 180.0)
	c._add_bench(Vector3(0.5, 0.0, -1.5), Vector3(0.82, 0.96, 0.82))
	c._add_turntable_mirror("m_b3", Vector3(0.5, c.OPTIC_Y, -1.5), 225.0, 15.0)
	c.controls.erase("m_b3")
	c._add_bench(Vector3(0.5, 0.0, -3.5), Vector3(0.82, 0.96, 0.82))
	c._add_turntable_mirror("m_b4", Vector3(0.5, c.OPTIC_Y, -3.5), 45.0, 15.0)
	c.controls.erase("m_b4")

	c._add_bench(Vector3(1.5, 0.0, -3.5), Vector3(0.95, 0.96, 0.95))
	c._add_dichroic_splitter("d_merge", Vector3(1.5, c.OPTIC_Y, -3.5), 135.0, 15.0, "red", false)
	c.controls.erase("d_merge")
	# Locked 45° HWP marks Upper Arm as 90° H!
	c._add_bench(Vector3(2.5, 0.0, -3.5), Vector3(0.82, 0.96, 0.82))
	c._add_hwp("hwp_mark", Vector3(2.5, c.OPTIC_Y, -3.5), 90.0, 45.0)
	c.controls.erase("hwp_mark")

	# Wing A Lower Arm (strictly matched 14.5m: 2.0 + 2.0 + 6.0 + 4.5 = 14.5m!)
	c._add_bench(Vector3(-2.5, 0.0, -1.0), Vector3(0.9, 0.96, 0.9))
	c._add_turntable_mirror("m_lo1", Vector3(-2.5, c.OPTIC_Y, -1.0), 315.0, 15.0)
	c.controls.erase("m_lo1")
	c._add_bench(Vector3(-2.5, 0.0, 1.0), Vector3(0.9, 0.96, 0.9))
	c._add_turntable_mirror("m_lo2", Vector3(-2.5, c.OPTIC_Y, 1.0), 135.0, 15.0)
	c.controls.erase("m_lo2")
	# Interactive hwp_lo (starts 0° -> must rotate to 45° to match Upper Arm 90° H!)
	c._add_bench(Vector3(0.5, 0.0, 1.0), Vector3(0.9, 0.96, 0.9))
	c._add_hwp("hwp_lo", Vector3(0.5, c.OPTIC_Y, 1.0), 90.0, 0.0)
	c._add_bench(Vector3(3.5, 0.0, 1.0), Vector3(0.9, 0.96, 0.9))
	c._add_turntable_mirror("m_lo3", Vector3(3.5, c.OPTIC_Y, 1.0), 225.0, 15.0)
	c.controls.erase("m_lo3")

	# Wing A Recombiner s_u2 (3.5, -3.5, 225°)
	c._add_bench(Vector3(3.5, 0.0, -3.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_u2", Vector3(3.5, c.OPTIC_Y, -3.5), 225.0, 15.0)
	c.controls.erase("s_u2")

	# North Output: Pure Red 90° H!
	c._add_receiver("r_north_red_90", Vector3(3.5, c.OPTIC_Y, -7.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.20, 90.0)
	# East Output -> pbs_e (6.5, -3.5, 225°): 90° H Blue reflects North to r_ne_blue_90; any leaked 0° V hits r_east_dark!
	c._add_bench(Vector3(6.5, 0.0, -3.5), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_e", Vector3(6.5, c.OPTIC_Y, -3.5), 225.0)
	c._add_receiver("r_ne_blue_90", Vector3(6.5, c.OPTIC_Y, -7.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0), 0.20, 90.0)
	c._add_receiver("r_east_dark", Vector3(9.78, c.OPTIC_Y, -3.5), -90.0, "dark", 0.0, 10.0)

	# === WING B: Optical Isolator + 2.5m Equal-Arm Michelson Round-Trip Interferometer ===
	c._add_bench(Vector3(-4.4, 0.0, 3.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_splitter("s_tap", Vector3(-4.4, c.OPTIC_Y, 3.5), 225.0, 15.0)
	c.controls.erase("s_tap")
	# Beam dump baffle blocking s_tap's unused North forward reflection from entering Wing A
	c._add_baffle(Vector3(-4.4, 1.5, 2.2), Vector3(0.7, 3.0, 0.35))
	c._add_receiver("r_dark_back", Vector3(-4.4, c.OPTIC_Y, 7.78), 180.0, "dark", 0.0, 10.0)

	c._add_bench(Vector3(-2.6, 0.0, 3.5), Vector3(1.0, 0.96, 1.0))
	c._add_pbs("pbs_iso", Vector3(-2.6, c.OPTIC_Y, 3.5), 225.0)
	c._add_receiver("r_iso_dump", Vector3(-2.6, c.OPTIC_Y, 7.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.10, 90.0)

	c._add_bench(Vector3(-1.0, 0.0, 3.5), Vector3(0.9, 0.96, 0.9))
	c._add_hwp("hwp_trap", Vector3(-1.0, c.OPTIC_Y, 3.5), 90.0, 22.5)
	c._add_bench(Vector3(0.6, 0.0, 3.5), Vector3(0.95, 0.96, 0.95))
	c._add_faraday("faraday_iso", Vector3(0.6, c.OPTIC_Y, 3.5), 90.0, false)

	# Equal 2.5m Michelson Interferometer centered at s_m (5.0, 3.5, 225°)
	c._add_bench(Vector3(5.0, 0.0, 3.5), Vector3(1.0, 0.96, 1.0))
	c._add_turntable_splitter("s_m", Vector3(5.0, c.OPTIC_Y, 3.5), 225.0, 15.0)
	c.controls.erase("s_m")
	c._add_bench(Vector3(5.0, 0.0, 2.2), Vector3(0.85, 0.96, 0.85))
	c._add_phase_plate("phase_m_decoy", Vector3(5.0, c.OPTIC_Y, 2.2), 0.0, false, 180.0)
	c._add_bench(Vector3(5.0, 0.0, 1.0), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_mn", Vector3(5.0, c.OPTIC_Y, 1.0), 0.0, 15.0)
	c.controls.erase("m_mn")

	c._add_bench(Vector3(6.2, 0.0, 3.5), Vector3(0.85, 0.96, 0.85))
	c._add_phase_plate("qphase_m", Vector3(6.2, c.OPTIC_Y, 3.5), 90.0, false, 90.0)
	c._add_bench(Vector3(7.5, 0.0, 3.5), Vector3(0.95, 0.96, 0.95))
	c._add_turntable_mirror("m_me", Vector3(7.5, c.OPTIC_Y, 3.5), 270.0, 15.0)
	c.controls.erase("m_me")

	c._add_receiver("r_dark_m", Vector3(5.0, c.OPTIC_Y, 7.78), 180.0, "dark", 0.0, 10.0)
