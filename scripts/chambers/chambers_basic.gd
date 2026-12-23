extends RefCounted
## Chapters 1-2: Reflection, Color Filters, Dichroic Splitters & Prisms (01-16).

static func build_01(c: Node3D) -> void:
	c._build_room_shell(10.0, 10.0, 3.8, 3.0, "01")
	c._place_player(Vector3(0.0, 0.05, 3.8), 0.0)

	c._add_bench(Vector3(0.0, 0.0, -1.0), Vector3(1.5, 0.96, 1.5))
	c._add_emitter(Vector3(-4.65, c.OPTIC_Y, -1.0), Vector3.RIGHT)
	c._add_turntable_mirror("m1", Vector3(0.0, c.OPTIC_Y, -1.0), 255.0, 15.0)
	c._add_receiver("r1", Vector3(0.0, c.OPTIC_Y, -4.78), 0.0)


static func build_02(c: Node3D) -> void:
	c._build_room_shell(12.0, 12.0, 3.8, 0.0, "02")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)

	c._add_baffle(Vector3(-3.6, 1.85, -3.1), Vector3(3.4, 3.7, 0.55))
	c._add_baffle(Vector3(3.6, 1.85, 3.2), Vector3(1.1, 3.7, 1.1))

	c._add_bench(Vector3(-3.6, 0.0, 0.0), Vector3(1.4, 0.96, 1.4))
	c._add_bench(Vector3(3.6, 0.0, 0.0), Vector3(1.4, 0.96, 1.4))
	c._add_bench(Vector3(-3.6, 0.0, 3.0), Vector3(1.1, 0.96, 1.1))

	c._add_emitter(Vector3(-3.6, c.OPTIC_Y, 2.75), Vector3.FORWARD)
	c._add_turntable_mirror("m1", Vector3(-3.6, c.OPTIC_Y, 0.0), 15.0, 15.0)
	c._add_turntable_mirror("m2", Vector3(3.6, c.OPTIC_Y, 0.0), 255.0, 15.0)
	c._add_receiver("r1", Vector3(3.6, c.OPTIC_Y, -5.78), 0.0)


static func build_03(c: Node3D) -> void:
	c._build_room_shell(14.0, 12.0, 3.8, 4.4, "03")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)

	c._add_baffle(Vector3(-1.96, 1.85, -2.2), Vector3(5.28, 3.7, 0.42))
	c._add_baffle(Vector3(4.16, 1.85, -2.2), Vector3(5.68, 3.7, 0.42))
	c._add_baffle(Vector3(1.0, 2.75, -2.2), Vector3(0.64, 1.9, 0.42))
	c._add_baffle(Vector3(1.0, 0.40, -2.2), Vector3(0.64, 0.8, 0.42))
	c._add_slit_frame(Vector3(1.0, c.OPTIC_Y, -2.2))

	c._add_optical_rail(Vector3(0.0, 0.0, 1.5), 9.2, Vector3.RIGHT)
	c._add_emitter(Vector3(-5.25, c.OPTIC_Y, 1.5), Vector3.RIGHT)
	c._add_rail_mirror("slide1", Vector3(0.0, c.OPTIC_Y, 1.5), Vector3.RIGHT, -3.0, 4.0, 1.0, -2.0, 225.0)

	c._add_bench(Vector3(1.0, 0.0, -4.4), Vector3(1.4, 0.96, 1.4))
	c._add_turntable_mirror("m2", Vector3(1.0, c.OPTIC_Y, -4.4), 285.0, 15.0)
	c._add_receiver("r1", Vector3(-6.78, c.OPTIC_Y, -4.4), 90.0)


static func build_04(c: Node3D) -> void:
	c._build_room_shell(12.0, 12.0, 3.8, 3.6, "04")
	c._place_player(Vector3(-2.6, 0.05, 4.7), -15.0)

	c._add_bench(Vector3(-4.5, 0.0, 2.0), Vector3(1.1, 0.96, 1.1))
	c._add_emitter(Vector3(-4.2, c.OPTIC_Y, 2.0), Vector3.RIGHT)

	c._add_bench(Vector3(0.0, 0.0, 2.0), Vector3(1.4, 0.96, 1.4))
	c._add_turntable_mirror("m1", Vector3(0.0, c.OPTIC_Y, 2.0), 255.0, 15.0)

	c._add_bench(Vector3(1.6, 0.0, 2.2), Vector3(1.0, 0.96, 0.9))
	c._add_receiver("r1", Vector3(1.6, c.OPTIC_Y, 2.05), 180.0)

	c._add_optical_rail(Vector3(0.4, 0.0, -4.2), 6.2, Vector3.RIGHT)
	c._add_corner_reflector("corner1", Vector3(0.0, c.OPTIC_Y, -4.2), Vector3.RIGHT, -1.6, 2.4, 0.4, 2.0)


static func build_05(c: Node3D) -> void:
	c._build_room_shell(12.0, 12.0, 3.8, 2.8, "05")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)

	# West Emitter shooting +X
	c._add_emitter(Vector3(-5.65, c.OPTIC_Y, -1.0), Vector3.RIGHT)
	# Central optical bench holding a rotatable 50/50 Beam Splitter
	# Initial 255 deg -> solution 225 deg: transmits +X to East Receiver AND reflects -Z to North Receiver!
	c._add_bench(Vector3(-2.0, 0.0, -1.0), Vector3(1.5, 0.96, 1.5))
	c._add_turntable_splitter("s1", Vector3(-2.0, c.OPTIC_Y, -1.0), 255.0, 15.0)

	# Receiver 1 on East wall (straight transmitted path) facing -X (yaw -90)
	c._add_receiver("r1", Vector3(5.78, c.OPTIC_Y, -1.0), -90.0)
	# Receiver 2 on North wall (reflected -Z path) facing +Z (yaw 0)
	c._add_receiver("r2", Vector3(-2.0, c.OPTIC_Y, -5.78), 0.0)


static func build_06(c: Node3D) -> void:
	c._build_room_shell(14.0, 12.0, 3.8, 4.4, "06")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)

	# Slotted partition wall at Z = -2.4 with narrow optical slit at X = -1.0
	# West doorway X = -7.0..-4.8, Left slab -4.8..-1.32, Slit -1.32..-0.68, Right slab -0.68..+7.0
	c._add_baffle(Vector3(-3.06, 1.85, -2.4), Vector3(3.48, 3.7, 0.42))
	c._add_baffle(Vector3(3.16, 1.85, -2.4), Vector3(7.68, 3.7, 0.42))
	c._add_baffle(Vector3(-1.0, 2.75, -2.4), Vector3(0.64, 1.9, 0.42))
	c._add_baffle(Vector3(-1.0, 0.40, -2.4), Vector3(0.64, 0.8, 0.42))
	c._add_slit_frame(Vector3(-1.0, c.OPTIC_Y, -2.4))

	# Giant 10m optical rail along Z = +1.0
	c._add_optical_rail(Vector3(-0.5, 0.0, 1.0), 9.6, Vector3.RIGHT)
	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.0), Vector3.RIGHT)

	# Sliding 45-deg Beam Splitter on rail: slides X in [-3.0, +2.0], step 1.0, initial -3.0 -> solution -1.0!
	# At X = -1.0: reflects -Z through slit to r1, transmits +X to s2!
	c._add_rail_splitter("s1", Vector3(0.0, c.OPTIC_Y, 1.0), Vector3.RIGHT, -3.0, 2.0, 1.0, -3.0, 225.0)
	c._add_receiver("r1", Vector3(-1.0, c.OPTIC_Y, -5.78), 0.0)

	# Second Turntable Beam Splitter at (3.0, 1.2, 1.0): initial 255 deg -> solution 315 deg (-45 deg)
	# Transmits +X to East Receiver r2 AND reflects +Z to Mirror m1!
	c._add_bench(Vector3(3.0, 0.0, 1.0), Vector3(1.4, 0.96, 1.4))
	c._add_turntable_splitter("s2", Vector3(3.0, c.OPTIC_Y, 1.0), 255.0, 15.0)
	c._add_receiver("r2", Vector3(6.78, c.OPTIC_Y, 1.0), -90.0)

	# Turntable Mirror at (3.0, 1.2, 4.2): initial 270 deg -> solution 225 deg (+Z -> -X to West Receiver r3!)
	c._add_bench(Vector3(3.0, 0.0, 4.2), Vector3(1.4, 0.96, 1.4))
	c._add_turntable_mirror("m1", Vector3(3.0, c.OPTIC_Y, 4.2), 270.0, 15.0)
	c._add_receiver("r3", Vector3(-6.78, c.OPTIC_Y, 4.2), 90.0)


static func build_07(c: Node3D) -> void:
	c._build_room_shell(12.0, 12.0, 3.8, 3.2, "07")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-5.65, c.OPTIC_Y, -1.0), Vector3.RIGHT)

	# Central 50/50 Beam Splitter: initial 255 -> solution 225 (transmits +X, reflects -Z)
	c._add_bench(Vector3(-1.5, 0.0, -1.0), Vector3(1.4, 0.96, 1.4))
	c._add_turntable_splitter("s1", Vector3(-1.5, c.OPTIC_Y, -1.0), 255.0, 15.0)

	# East branch: Interactive Filter Slot -> Red Receiver
	c._add_bench(Vector3(2.0, 0.0, -1.0), Vector3(1.1, 0.96, 1.1))
	c._add_filter_slot("f1", Vector3(2.0, c.OPTIC_Y, -1.0), 90.0, "clear", true)
	c._add_receiver("r1", Vector3(5.78, c.OPTIC_Y, -1.0), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))

	# North branch: Interactive Filter Slot -> Blue Receiver
	c._add_bench(Vector3(-1.5, 0.0, -3.4), Vector3(1.1, 0.96, 1.1))
	c._add_filter_slot("f2", Vector3(-1.5, c.OPTIC_Y, -3.4), 0.0, "clear", true)
	c._add_receiver("r2", Vector3(-1.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))


static func build_08(c: Node3D) -> void:
	c._build_room_shell(14.0, 12.0, 3.8, 4.4, "08")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.0), Vector3.RIGHT)

	# Pre-splitter Interactive Filter Slot starts with RED loaded! (solution: "clear")
	c._add_bench(Vector3(-3.8, 0.0, 1.0), Vector3(1.1, 0.96, 1.1))
	c._add_filter_slot("f_pre", Vector3(-3.8, c.OPTIC_Y, 1.0), 90.0, "red", true)

	# Splitter s1 at (-0.5, 1.2, 1.0): initial 255 -> solution 225
	c._add_bench(Vector3(-0.5, 0.0, 1.0), Vector3(1.4, 0.96, 1.4))
	c._add_turntable_splitter("s1", Vector3(-0.5, c.OPTIC_Y, 1.0), 255.0, 15.0)

	# East branch: Fixed (bolted) Green Filter -> Green Receiver!
	c._add_bench(Vector3(3.0, 0.0, 1.0), Vector3(1.1, 0.96, 1.1))
	c._add_filter_slot("f_fixed_g", Vector3(3.0, c.OPTIC_Y, 1.0), 90.0, "green", false)
	c._add_receiver("r1", Vector3(6.78, c.OPTIC_Y, 1.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))

	# North branch: Interactive Filter Slot (solution: "red") -> Red Receiver!
	c._add_bench(Vector3(-0.5, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_filter_slot("f_north", Vector3(-0.5, c.OPTIC_Y, -2.5), 0.0, "clear", true)
	c._add_receiver("r2", Vector3(-0.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))


static func build_09(c: Node3D) -> void:
	c._build_room_shell(14.0, 12.0, 3.8, 4.4, "09")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)

	# South-West Emitter shooting White along -Z
	c._add_bench(Vector3(-4.5, 0.0, 2.8), Vector3(1.1, 0.96, 1.1))
	c._add_emitter(Vector3(-4.5, c.OPTIC_Y, 2.55), Vector3.FORWARD)

	# Splitter s1 at (-4.5, 1.2, -0.5): initial 15 -> solution 45 (transmits -Z, reflects +X)
	c._add_bench(Vector3(-4.5, 0.0, -0.5), Vector3(1.3, 0.96, 1.3))
	c._add_turntable_splitter("s1", Vector3(-4.5, c.OPTIC_Y, -0.5), 15.0, 15.0)

	# Path A (-Z -> +X): Filter f1 + Mirror m1
	c._add_bench(Vector3(-4.5, 0.0, -2.5), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f1", Vector3(-4.5, c.OPTIC_Y, -2.5), 0.0, "clear", true)
	c._add_bench(Vector3(-4.5, 0.0, -4.5), Vector3(1.3, 0.96, 1.3))
	c._add_turntable_mirror("m1", Vector3(-4.5, c.OPTIC_Y, -4.5), 15.0, 15.0)

	# Path B (+X -> -Z): Filter f2 + Mirror m2
	c._add_bench(Vector3(-1.5, 0.0, -0.5), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f2", Vector3(-1.5, c.OPTIC_Y, -0.5), 90.0, "clear", true)
	c._add_bench(Vector3(1.5, 0.0, -0.5), Vector3(1.3, 0.96, 1.3))
	c._add_turntable_mirror("m2", Vector3(1.5, c.OPTIC_Y, -0.5), 255.0, 15.0)

	# Recombiner Splitter s2 at (1.5, 1.2, -4.5): initial 255 -> solution 225 (merges Path A + Path B toward -Z!)
	c._add_bench(Vector3(1.5, 0.0, -4.5), Vector3(1.3, 0.96, 1.3))
	c._add_turntable_splitter("s2", Vector3(1.5, c.OPTIC_Y, -4.5), 255.0, 15.0)

	# Yellow Receiver on North wall (requires R + G = (1, 1, 0)!)
	c._add_receiver("r1", Vector3(1.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 0.0))


static func build_10(c: Node3D) -> void:
	c._build_room_shell(14.0, 12.0, 3.8, 4.4, "11")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 0.5), Vector3.RIGHT)

	# Swappable Dichroic 1: starts as 50/50 ("all"), solution: 225 deg + "green"
	c._add_bench(Vector3(-2.0, 0.0, 0.5), Vector3(1.4, 0.96, 1.4))
	c._add_dichroic_splitter("d1", Vector3(-2.0, c.OPTIC_Y, 0.5), 255.0, 15.0, "all", true)
	c._add_receiver("r1", Vector3(-2.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))

	# Swappable Dichroic 2: starts as 50/50 ("all"), solution: 315 deg + "red"
	c._add_bench(Vector3(2.5, 0.0, 0.5), Vector3(1.4, 0.96, 1.4))
	c._add_dichroic_splitter("d2", Vector3(2.5, c.OPTIC_Y, 0.5), 255.0, 15.0, "all", true)
	c._add_receiver("r2", Vector3(2.5, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))
	c._add_receiver("r3", Vector3(6.78, c.OPTIC_Y, 0.5), -90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))


static func build_11(c: Node3D) -> void:
	c._build_room_shell(14.0, 12.0, 3.8, 4.5, "12")
	c._place_player(Vector3(0.0, 0.05, 4.7), 0.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.5), Vector3.RIGHT)

	# d1 starts as DECOY "red"! Must be switched to "all" (50/50) at 225 deg
	c._add_bench(Vector3(-2.5, 0.0, 1.5), Vector3(1.3, 0.96, 1.3))
	c._add_dichroic_splitter("d1", Vector3(-2.5, c.OPTIC_Y, 1.5), 255.0, 15.0, "red", true)

	# North branch: d2 at (-2.5, 1.2, -2.5) -> solution: 315 deg + "red" (transmits Cyan North, reflects Red West)
	c._add_bench(Vector3(-2.5, 0.0, -2.5), Vector3(1.3, 0.96, 1.3))
	c._add_dichroic_splitter("d2", Vector3(-2.5, c.OPTIC_Y, -2.5), 255.0, 15.0, "all", true)
	c._add_receiver("r1", Vector3(-2.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 1.0)) # Cyan
	c._add_receiver("r4", Vector3(-6.78, c.OPTIC_Y, -2.5), 90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0)) # Red

	# East branch: d3 at (2.0, 1.2, 1.5) -> solution: 315 deg + "green" (transmits Magenta East, reflects Green South)
	c._add_bench(Vector3(2.0, 0.0, 1.5), Vector3(1.3, 0.96, 1.3))
	c._add_dichroic_splitter("d3", Vector3(2.0, c.OPTIC_Y, 1.5), 255.0, 15.0, "all", true)
	c._add_receiver("r2", Vector3(6.78, c.OPTIC_Y, 1.5), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 1.0)) # Magenta

	# South-East Mirror m1 at (2.0, 1.2, 4.2) -> solution: 225 deg (+Z -> -X to Green Receiver r3!)
	c._add_bench(Vector3(2.0, 0.0, 4.2), Vector3(1.3, 0.96, 1.3))
	c._add_turntable_mirror("m1", Vector3(2.0, c.OPTIC_Y, 4.2), 270.0, 15.0)
	c._add_receiver("r3", Vector3(-6.78, c.OPTIC_Y, 4.2), 90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0)) # Green


static func build_12(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, 5.5, "13")
	c._place_player(Vector3(-5.0, 0.05, 4.7), -15.0)

	# Partition baffle at Z = -1.6 spanning X = -2.6..+1.5 with narrow slit at X = -1.4 (-1.72..-1.08)
	c._add_baffle(Vector3(-2.16, 1.85, -1.6), Vector3(0.88, 3.7, 0.42))
	c._add_baffle(Vector3(0.21, 1.85, -1.6), Vector3(2.58, 3.7, 0.42))
	c._add_baffle(Vector3(-1.4, 2.75, -1.6), Vector3(0.64, 1.9, 0.42))
	c._add_baffle(Vector3(-1.4, 0.40, -1.6), Vector3(0.64, 0.8, 0.42))
	c._add_slit_frame(Vector3(-1.4, c.OPTIC_Y, -1.6))

	c._add_emitter(Vector3(-7.2, c.OPTIC_Y, 2.0), Vector3.RIGHT)

	# d1 at (-3.0, 1.2, 2.0): starts "all", solution: 225 deg + "blue" (Blue North, Yellow East!)
	c._add_bench(Vector3(-3.0, 0.0, 2.0), Vector3(1.3, 0.96, 1.3))
	c._add_dichroic_splitter("d1", Vector3(-3.0, c.OPTIC_Y, 2.0), 255.0, 15.0, "all", true)

	# North sliding 90-deg Corner Reflector: vx in [-3.0, -0.6], step 0.4, initial -3.0 -> solution -2.2!
	c._add_optical_rail(Vector3(-1.8, 0.0, -4.6), 4.6, Vector3.RIGHT)
	c._add_corner_reflector("corner1", Vector3(0.0, c.OPTIC_Y, -4.6), Vector3.RIGHT, -3.0, -0.6, 0.4, -3.0)

	# Fixed Blue Filter + South Blue Receiver r1 on return path X = -1.4
	c._add_bench(Vector3(-1.4, 0.0, 0.2), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_fixed_b", Vector3(-1.4, c.OPTIC_Y, 0.2), 0.0, "blue", false)
	c._add_receiver("r1", Vector3(-1.4, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))

	# d2 at (2.5, 1.2, 2.0): receives Yellow -> solution: 225 deg + "red" (Red North to r2, Green East to r3!)
	c._add_bench(Vector3(2.5, 0.0, 2.0), Vector3(1.3, 0.96, 1.3))
	c._add_dichroic_splitter("d2", Vector3(2.5, c.OPTIC_Y, 2.0), 255.0, 15.0, "all", true)
	c._add_receiver("r2", Vector3(2.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))
	c._add_receiver("r3", Vector3(7.78, c.OPTIC_Y, 2.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))


static func build_13(c: Node3D) -> void:
	c._build_room_shell(14.0, 12.0, 3.8, -4.5, "15")
	c._place_player(Vector3(-3.5, 0.05, 4.7), -15.0)

	c._add_emitter(Vector3(-6.2, c.OPTIC_Y, 1.5), Vector3.RIGHT)

	# Prism at (-3.5, 1.2, 1.5): initial offset +15, flip -1 -> solution offset 0, flip +1
	c._add_bench(Vector3(-3.5, 0.0, 1.5), Vector3(1.3, 0.96, 1.3))
	c._add_prism("p1", Vector3(-3.5, c.OPTIC_Y, 1.5), 15.0, -1.0)

	# Green (+30°) flies straight to East wall Z = -4.42 -> Green Receiver r1!
	c._add_receiver("r1", Vector3(6.78, c.OPTIC_Y, -4.42), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))

	# Blue (+45°) hits Mirror m_blue at (-2.02, 1.2, 0.02): initial 30 -> solution 0 deg -> bounces SE to r2!
	c._add_bench(Vector3(-2.02, 0.0, 0.02), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_blue", Vector3(-2.02, c.OPTIC_Y, 0.02), 30.0, 15.0)

	# Red (+15°) hits Mirror m_red at (5.50, 1.2, -0.91): initial 285 -> solution 315 deg -> bounces SSW to r2!
	c._add_bench(Vector3(5.50, 0.0, -0.91), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_red", Vector3(5.50, c.OPTIC_Y, -0.91), 285.0, 15.0)

	# South Magenta Receiver r2 at (3.71, 1.2, 5.78) — Red + Blue converge here into Magenta!
	c._add_receiver("r2", Vector3(3.71, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 1.0))


static func build_14(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, 0.5, "17")
	c._place_player(Vector3(-4.5, 0.05, 4.7), 0.0)

	# Baffle blocking direct North wall above d1 so Red must bounce West via m_north
	c._add_baffle(Vector3(-4.5, 1.85, -4.9), Vector3(2.4, 3.7, 0.45))

	c._add_emitter(Vector3(-7.2, c.OPTIC_Y, 2.0), Vector3.RIGHT)

	# Swappable Dichroic d1 at (-4.5, 1.2, 2.0): starts "all" (50/50), solution: 225 deg + "red" (Red North, Cyan East!)
	c._add_bench(Vector3(-4.5, 0.0, 2.0), Vector3(1.3, 0.96, 1.3))
	c._add_dichroic_splitter("d1", Vector3(-4.5, c.OPTIC_Y, 2.0), 255.0, 15.0, "all", true)

	# North-West Mirror m_north at (-4.5, 1.2, -2.8): initial 285 -> solution 315 (-Z -> -X to West Red Receiver r1!)
	c._add_bench(Vector3(-4.5, 0.0, -2.8), Vector3(1.2, 0.96, 1.2))
	c._add_turntable_mirror("m_north", Vector3(-4.5, c.OPTIC_Y, -2.8), 285.0, 15.0)
	c._add_receiver("r1", Vector3(-7.78, c.OPTIC_Y, -2.8), 90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))

	# Prism p1 at (-1.5, 1.2, 2.0): starts flipped south, solution: offset = 0, flip = +1!
	c._add_bench(Vector3(-1.5, 0.0, 2.0), Vector3(1.3, 0.96, 1.3))
	c._add_prism("p1", Vector3(-1.5, c.OPTIC_Y, 2.0), 15.0, -1.0)

	# Blue (+45°) from (-1.5, 2.0) hits North wall at X = +6.25 -> Blue Receiver r2!
	c._add_receiver("r2", Vector3(6.25, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))

	# Green (+30°) from (-1.5, 2.0) hits Mirror m_green at (3.5, 1.2, -0.89): initial 300 -> solution 330 (+Z South to r3!)
	c._add_bench(Vector3(3.5, 0.0, -0.89), Vector3(1.2, 0.96, 1.2))
	c._add_turntable_mirror("m_green", Vector3(3.5, c.OPTIC_Y, -0.89), 300.0, 15.0)
	c._add_receiver("r3", Vector3(3.5, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))


static func build_15(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, -5.5, "16")
	c._place_player(Vector3(-5.0, 0.05, 4.7), -15.0)

	# Vertical partition wall at X = +1.5 with South walkway (Z > +2.8) and TWO narrow slits:
	# Slit 1 (Green): Z in [-3.30, -2.62] (center -2.96)
	# Slit 2 (Red):   Z in [-1.01, -0.33] (center -0.67)
	c._add_baffle(Vector3(1.5, 1.85, -4.65), Vector3(0.42, 3.7, 2.70))  # Z = -6.00 .. -3.30
	c._add_baffle(Vector3(1.5, 1.85, -1.815), Vector3(0.42, 3.7, 1.61)) # Z = -2.62 .. -1.01
	c._add_baffle(Vector3(1.5, 1.85, 1.235), Vector3(0.42, 3.7, 3.13))  # Z = -0.33 .. +2.80
	for sz in [-2.96, -0.67]:
		c._add_baffle(Vector3(1.5, 2.75, sz), Vector3(0.42, 1.9, 0.68))
		c._add_baffle(Vector3(1.5, 0.40, sz), Vector3(0.42, 0.8, 0.68))
		c._box(c.chamber_root, Vector3(1.5, c.OPTIC_Y, sz - 0.36), Vector3(0.48, 1.0, 0.05), c.mat_brass, false)
		c._box(c.chamber_root, Vector3(1.5, c.OPTIC_Y, sz + 0.36), Vector3(0.48, 1.0, 0.05), c.mat_brass, false)
		c._box(c.chamber_root, Vector3(1.5, c.OPTIC_Y + 0.52, sz), Vector3(0.48, 0.05, 0.78), c.mat_brass, false)
		c._box(c.chamber_root, Vector3(1.5, c.OPTIC_Y - 0.52, sz), Vector3(0.48, 0.05, 0.78), c.mat_brass, false)

	c._add_emitter(Vector3(-7.2, c.OPTIC_Y, 2.5), Vector3.RIGHT)

	# 1) Prism p1: starts flipped south at offset -15 -> solution offset +15, flip +1
	c._add_bench(Vector3(-4.0, 0.0, 2.5), Vector3(1.3, 0.96, 1.3))
	c._add_prism("p1", Vector3(-4.0, c.OPTIC_Y, 2.5), -15.0, -1.0)

	# 2) Blue (+60°) hits Mirror m_blue at (+0.45, 1.2, -5.06): initial 270 -> solution 300 (-X West to r1!)
	c._add_bench(Vector3(0.45, 0.0, -5.06), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_blue", Vector3(0.45, c.OPTIC_Y, -5.06), 270.0, 15.0)
	c._add_receiver("r1", Vector3(-7.78, c.OPTIC_Y, -5.06), 90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))

	# 3) Green (+45°) threads Slit 1 to Swappable Splitter s_green at (2.60, 1.2, -4.06):
	#    starts DECOY "red" (blocks Green reflection!) at 30 deg -> solution 0 deg + "all" (50/50)
	c._add_bench(Vector3(2.60, 0.0, -4.06), Vector3(1.1, 0.96, 1.1))
	c._add_dichroic_splitter("s_green", Vector3(2.60, c.OPTIC_Y, -4.06), 30.0, 15.0, "red", true)
	c._add_receiver("r3", Vector3(4.29, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))

	# 4) Reflected SE Green hits Mirror m_se at (7.40, 1.2, +0.74): initial 240 -> solution 270 (SW to r2!)
	c._add_bench(Vector3(7.40, 0.0, 0.74), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_se", Vector3(7.40, c.OPTIC_Y, 0.74), 240.0, 15.0)

	# 5) Red (+30°) threads Slit 2 to Mirror m_red at (2.40, 1.2, -1.19): initial 300 -> solution 330 (+Z South to r2!)
	c._add_bench(Vector3(2.40, 0.0, -1.19), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_red", Vector3(2.40, c.OPTIC_Y, -1.19), 300.0, 15.0)

	# South Yellow Receiver r2 at (2.40, 1.2, 5.78): Red (from m_red) + Green (from m_se) merge into Yellow!
	c._add_receiver("r2", Vector3(2.40, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 0.0))


static func build_16(c: Node3D) -> void:
	c._build_room_shell(18.0, 14.0, 4.0, -6.8, "18")
	c._place_player(Vector3(-5.5, 0.05, 5.8), -15.0)

	# Emitter on West wall shooting White along +X at Z = +2.0
	c._add_emitter(Vector3(-8.6, c.OPTIC_Y, 2.0), Vector3.RIGHT)

	# 1) Pre-filter f_pre: starts DECOY "red" -> must be "clear"
	c._add_bench(Vector3(-6.2, 0.0, 2.0), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_pre", Vector3(-6.2, c.OPTIC_Y, 2.0), 90.0, "red", true)

	# 2) Swappable Dichroic d1 at (-4.0, 1.2, 2.0): starts DECOY "green" at 255 -> solution 225 + "all" (50/50 White)
	c._add_bench(Vector3(-4.0, 0.0, 2.0), Vector3(1.2, 0.96, 1.2))
	c._add_dichroic_splitter("d1", Vector3(-4.0, c.OPTIC_Y, 2.0), 255.0, 15.0, "green", true)

	# 3) Swappable Dichroic d2 at (-4.0, 1.2, -2.5): starts "all" at 255 -> solution 315 + "red" (Cyan North -> r1, Red West -> m_nw)
	c._add_bench(Vector3(-4.0, 0.0, -2.5), Vector3(1.2, 0.96, 1.2))
	c._add_dichroic_splitter("d2", Vector3(-4.0, c.OPTIC_Y, -2.5), 255.0, 15.0, "all", true)
	c._add_receiver("r1", Vector3(-4.0, c.OPTIC_Y, -6.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 1.0)) # NW Cyan

	# 4) Mirror m_nw at (-7.2, 1.2, -2.5): initial 75 -> solution 45 (-X -> +Z South)
	c._add_bench(Vector3(-7.2, 0.0, -2.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_nw", Vector3(-7.2, c.OPTIC_Y, -2.5), 75.0, 15.0)

	# 5) Mirror m_sw at (-7.2, 1.2, 4.5): initial 105 -> solution 135 (+Z -> +X East)
	c._add_bench(Vector3(-7.2, 0.0, 4.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_sw", Vector3(-7.2, c.OPTIC_Y, 4.5), 105.0, 15.0)

	# 6) Filter slot f_south at (-2.5, 1.2, 4.5): starts DECOY "blue" (blocks Red!) -> solution "clear" or "red"
	c._add_bench(Vector3(-2.5, 0.0, 4.5), Vector3(1.0, 0.96, 1.0))
	c._add_filter_slot("f_south", Vector3(-2.5, c.OPTIC_Y, 4.5), 90.0, "blue", true)

	# 7) Mirror m_s_red at (+1.5, 1.2, 4.5): initial 285 -> solution 315 (+X -> +Z South to Magenta Receiver r3!)
	c._add_bench(Vector3(1.5, 0.0, 4.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_s_red", Vector3(1.5, c.OPTIC_Y, 4.5), 285.0, 15.0)

	# 8) Dispersive Prism p1 at (-1.0, 1.2, 2.0): starts flipped South at -15 -> solution offset 0, flip +1
	c._add_bench(Vector3(-1.0, 0.0, 2.0), Vector3(1.3, 0.96, 1.3))
	c._add_prism("p1", Vector3(-1.0, c.OPTIC_Y, 2.0), -15.0, -1.0)

	# 9) Swappable Splitter s_blue at (+1.5, 1.2, -0.52): starts DECOY "blue" at 30 -> solution 0 + "all" (50/50 Blue!)
	#    Transmits NE Blue to r2, reflects SE Blue to m_blue_se!
	c._add_bench(Vector3(1.5, 0.0, -0.52), Vector3(1.1, 0.96, 1.1))
	c._add_dichroic_splitter("s_blue", Vector3(1.5, c.OPTIC_Y, -0.52), 30.0, 15.0, "blue", true)
	c._add_receiver("r2", Vector3(7.76, c.OPTIC_Y, -6.78), 0.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0)) # NE Blue

	# 10) Mirror m_blue_se at (+5.15, 1.2, 3.13): initial 240 -> solution 270 (SE -> SW onto South Magenta Receiver r3!)
	c._add_bench(Vector3(5.15, 0.0, 3.13), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_blue_se", Vector3(5.15, c.OPTIC_Y, 3.13), 240.0, 15.0)
	c._add_receiver("r3", Vector3(1.5, c.OPTIC_Y, 6.78), 180.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 1.0)) # South Magenta

	# 11) Mirror m_green at (+4.0, 1.2, -0.93): initial 300 -> solution 330 (+30° Green -> +Z straight South!)
	c._add_bench(Vector3(4.0, 0.0, -0.93), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_green", Vector3(4.0, c.OPTIC_Y, -0.93), 300.0, 15.0)

	# 12) Swappable Dichroic s_yel at (+4.0, 1.2, 2.0): starts DECOY "blue" at 165 -> solution 135 + "green" (or "all")
	#     Bounces South Green straight East to East Yellow Receiver r4!
	c._add_bench(Vector3(4.0, 0.0, 2.0), Vector3(1.1, 0.96, 1.1))
	c._add_dichroic_splitter("s_yel", Vector3(4.0, c.OPTIC_Y, 2.0), 165.0, 15.0, "blue", true)

	# 13) Mirror m_red_e at (+6.66, 1.2, -0.09): initial 315 -> solution 345 (+15° Red -> SE onto East Yellow Receiver r4!)
	c._add_bench(Vector3(6.66, 0.0, -0.09), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_red_e", Vector3(6.66, c.OPTIC_Y, -0.09), 315.0, 15.0)
	c._add_receiver("r4", Vector3(8.78, c.OPTIC_Y, 2.0), -90.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 0.0)) # East Yellow


