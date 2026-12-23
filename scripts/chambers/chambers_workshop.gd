extends RefCounted
## Free Workshop Engineering Chambers:
## Act I Geometric/Spectral Workshops: build_29 (17), build_31 (18), build_33 (19)
## Act II Polarization/Magneto-Optics Workshops: build_30 (32), build_32 (33), build_pol_34 (34), build_pol_35 (35)

static func build_29(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, -5.8, "17")
	c._place_player(Vector3(-5.2, 0.05, 4.6), -15.0)

	# Central heavy shielding wall at X = 0.0 with ONE narrow slit at Z = 0.0 and L-shaped darkroom light-trap walkway!
	c._add_baffle(Vector3(0.0, 1.85, -3.17), Vector3(0.42, 3.7, 5.66)) # Z = -6.0 .. -0.34
	c._add_baffle(Vector3(0.0, 1.85, 2.07), Vector3(0.42, 3.7, 3.46))  # Z = +0.34 .. +3.80
	c._add_baffle(Vector3(0.0, 2.75, 0.0), Vector3(0.42, 1.9, 0.68))
	c._add_baffle(Vector3(0.0, 0.40, 0.0), Vector3(0.42, 0.8, 0.68))
	c._box(c.chamber_root, Vector3(0.0, c.OPTIC_Y, -0.36), Vector3(0.478, 0.99, 0.05), c.mat_brass, false)
	c._box(c.chamber_root, Vector3(0.0, c.OPTIC_Y, 0.36), Vector3(0.478, 0.99, 0.05), c.mat_brass, false)
	c._box(c.chamber_root, Vector3(0.0, c.OPTIC_Y + 0.52, 0.0), Vector3(0.48, 0.05, 0.78), c.mat_brass, false)
	c._box(c.chamber_root, Vector3(0.0, c.OPTIC_Y - 0.52, 0.0), Vector3(0.48, 0.05, 0.78), c.mat_brass, false)
	# Darkroom light-trap baffle behind South walkway (player walks right around it; lasers cannot sneak through!)
	c._add_baffle(Vector3(1.5, 1.85, 4.7), Vector3(0.42, 3.7, 2.6))

	# Dual Industrial Lasers in West Bay: Red along Z=0.0, Blue along Z=+3.2
	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, 0.0), Vector3.RIGHT, 0.018, 0.0, Vector3(1.0, 0.0, 0.0))
	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, 3.2), Vector3.RIGHT, 0.018, 0.0, Vector3(0.0, 0.0, 1.0))

	# West Calibration Port: Magenta (R+B) on North-West wall!
	c._add_receiver("r_mag", Vector3(-3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 1.0))

	# East Bay Fixed Infrastructure: Locked Red-Dichroic d_east (225°, reflects Red North -> r_red, transmits Blue East!)
	c._add_bench(Vector3(3.5, 0.0, 0.0), Vector3(1.2, 0.96, 1.2))
	c._add_dichroic_splitter("d_east", Vector3(3.5, c.OPTIC_Y, 0.0), 225.0, 15.0, "red", false)
	c.controls.erase("d_east") # Fully fixed infrastructure!
	c._add_receiver("r_red", Vector3(3.5, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))

	# East Bay Pillar + South-East Blue Port (forces free mirror routing around the pillar!)
	c._add_baffle(Vector3(4.5, 1.85, 2.8), Vector3(1.4, 3.7, 1.4))
	c._add_receiver("r_blue", Vector3(6.2, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))

	# Strictly Limited Portable Toolkit: ONLY 1 Splitter + 2 Mirrors!
	c._add_portable_stand("fs1", "splitter", Vector3(-6.2, c.OPTIC_Y, -3.5), 240.0)
	c._add_portable_stand("fm1", "mirror", Vector3(-4.8, c.OPTIC_Y, -3.5), 200.0)
	c._add_portable_stand("fm2", "mirror", Vector3(-3.4, c.OPTIC_Y, -3.5), 300.0)


static func build_30(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, -5.8, "32")
	c._place_player(Vector3(-5.8, 0.05, 4.6), -20.0)

	# Dual White Lasers with FIXED orthogonal polarizers (swapped sides relative to pbs_core!)
	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, -2.5), Vector3.RIGHT)
	c._add_bench(Vector3(-5.8, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_n", Vector3(-5.8, c.OPTIC_Y, -2.5), 90.0, 90.0, true, false, false)

	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, 2.5), Vector3.RIGHT)
	c._add_bench(Vector3(-5.8, 0.0, 2.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_s", Vector3(-5.8, c.OPTIC_Y, 2.5), 90.0, 0.0, true, false, false)

	# Fixed Central Combiner PBS (225°: West 0° V transmits East; South 90° H reflects East!)
	c._add_bench(Vector3(3.5, 0.0, 0.0), Vector3(1.1, 0.96, 1.1))
	c._add_pbs("pbs_core", Vector3(3.5, c.OPTIC_Y, 0.0), 225.0)

	# Super High-Energy Reactor Core Receiver (min_intensity = 1.15 -> impossible with 1 beam or 50/50 splitter!)
	c._add_receiver("r_core", Vector3(7.78, c.OPTIC_Y, 0.0), -90.0, "any", 0.0, 10.0, Vector3.ZERO, 0.90)

	# Sealed Reactor Collimator Housing around pbs_core & r_core!
	# Prevents diagonal bypassing of pbs_core: ONLY strictly aligned West (0° V) & South (90° H) ports enter pbs_core,
	# and ONLY a narrow 0.44m central tunnel reaches r_core!
	# 1) Narrow East Core Tunnel (X = 4.25 .. 7.80, channel Z in [-0.22, +0.22])
	c._add_baffle(Vector3(6.02, 1.85, -3.11), Vector3(3.55, 3.7, 5.78)) # North solid bulkhead Z = -6.0 .. -0.22
	c._add_baffle(Vector3(6.02, 1.85, 3.11), Vector3(3.55, 3.7, 5.78))  # South solid bulkhead Z = +0.22 .. +6.0
	# 2) North & West/South Collimator Cheeks sealing pbs_core (only West Z in [-0.26,+0.26] & South X in [3.24,3.76] open!)
	c._add_baffle(Vector3(3.50, 1.85, -3.35), Vector3(1.50, 3.7, 5.30)) # Seals North side of pbs_core (Z = -6.0 .. -0.70)
	c._add_baffle(Vector3(2.55, 1.85, -1.25), Vector3(0.40, 3.7, 1.98)) # NW cheek (Z = -2.24 .. -0.26)
	c._add_baffle(Vector3(2.55, 1.85, 0.88), Vector3(0.40, 3.7, 1.24))  # SW cheek (Z = +0.26 .. +1.50)
	c._add_baffle(Vector3(2.90, 1.85, 1.30), Vector3(0.68, 3.7, 0.40))  # South-West port collar (X = 2.56 .. 3.24)
	c._add_baffle(Vector3(4.02, 1.85, 1.30), Vector3(0.52, 3.7, 0.40))  # South-East port collar (X = 3.76 .. 4.28)

	# Portable Toolkit: 5 Portable Mirrors + 1 Decoy 50/50 Splitter (energy-loss trap!)
	c._add_portable_stand("fm1", "mirror", Vector3(-4.2, c.OPTIC_Y, 4.4), 210.0)
	c._add_portable_stand("fm2", "mirror", Vector3(-2.8, c.OPTIC_Y, 4.4), 30.0)
	c._add_portable_stand("fm3", "mirror", Vector3(-1.4, c.OPTIC_Y, 4.4), 300.0)
	c._add_portable_stand("fm4", "mirror", Vector3(0.0, c.OPTIC_Y, 4.4), 30.0)
	c._add_portable_stand("fm5", "mirror", Vector3(1.4, c.OPTIC_Y, 4.4), 210.0)
	c._add_portable_stand("fs_trap", "splitter", Vector3(-4.2, c.OPTIC_Y, -4.4), 225.0)


static func build_31(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, -5.8, "18")
	c._place_player(Vector3(-5.8, 0.05, 4.6), -15.0)

	# White Laser on West wall
	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, 0.0), Vector3.RIGHT)

	# East Spectrometer Bulkhead (X = 4.6..7.8) with 3 narrow 0.50m horizontal tunnels at Z = -2.14, 0.0, +2.14!
	# Solid blocks separating the 3 channels:
	c._add_baffle(Vector3(6.2, 1.85, -4.20), Vector3(3.2, 3.7, 3.60)) # Z = -6.00 .. -2.40
	c._add_baffle(Vector3(6.2, 1.85, -1.07), Vector3(3.2, 3.7, 1.62)) # Z = -1.88 .. -0.26
	c._add_baffle(Vector3(6.2, 1.85, 1.07), Vector3(3.2, 3.7, 1.62))  # Z = +0.26 .. +1.88
	c._add_baffle(Vector3(6.2, 1.85, 4.20), Vector3(3.2, 3.7, 3.60))  # Z = +2.40 .. +6.00

	c._add_receiver("r_blue", Vector3(7.78, c.OPTIC_Y, -2.14), -90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0))
	c._add_receiver("r_green", Vector3(7.78, c.OPTIC_Y, 0.0), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0))
	c._add_receiver("r_red", Vector3(7.78, c.OPTIC_Y, 2.14), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0))

	# Portable Toolkit: 1 Free Prism + 3 Free Mirrors + 1 Free Dichroic (multiple creative solutions!)
	c._add_portable_stand("fp1", "prism", Vector3(-6.0, c.OPTIC_Y, -3.8), 0.0)
	c._add_portable_stand("fm1", "mirror", Vector3(-4.5, c.OPTIC_Y, -3.8), 75.0)
	c._add_portable_stand("fm2", "mirror", Vector3(-3.0, c.OPTIC_Y, -3.8), 105.0)
	c._add_portable_stand("fm3", "mirror", Vector3(-1.5, c.OPTIC_Y, -3.8), 225.0)
	c._add_portable_stand("fd1", "dichroic", Vector3(-4.5, c.OPTIC_Y, 3.8), 225.0)


static func build_32(c: Node3D) -> void:
	c._build_room_shell(16.0, 12.0, 3.8, -5.8, "33")
	c._place_player(Vector3(-5.8, 0.05, 4.6), -15.0)

	# Unpolarized High-Power White Laser (I = 1.0)
	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, 0.0), Vector3.RIGHT)

	# East Shielded LIDAR Target Tube (X = 3.2..7.8, channel Z in [-0.30, +0.30])
	c._add_baffle(Vector3(5.5, 1.85, -3.15), Vector3(4.6, 3.7, 5.70))
	c._add_baffle(Vector3(5.5, 1.85, 3.15), Vector3(4.6, 3.7, 5.70))
	c._add_bench(Vector3(4.4, 0.0, 0.0), Vector3(0.9, 0.96, 0.8))
	c._add_faraday("faraday_fix", Vector3(4.4, c.OPTIC_Y, 0.0), 90.0, true)
	c.controls.erase("faraday_fix")
	c._add_bench(Vector3(7.3, 0.0, 0.0), Vector3(0.9, 0.96, 0.8))
	c._add_turntable_mirror("m_target", Vector3(7.3, c.OPTIC_Y, 0.0), 270.0, 15.0)
	c.controls.erase("m_target")

	# North Reference Polarized Receiver (0° V integrated polarizer face — anti-bypass!)
	c._add_receiver("r_ref", Vector3(-3.0, c.OPTIC_Y, -5.78), 0.0, "any", 0.0, 10.0, Vector3.ZERO, 0.0, 0.0)

	# South High-Energy Echo Polarized Receiver (min_int = 0.45, 90° H integrated polarizer face!)
	c._add_receiver("r_echo", Vector3(1.5, c.OPTIC_Y, 5.78), 180.0, "any", 0.0, 10.0, Vector3.ZERO, 0.45, 90.0)

	# Portable Toolkit: 1 Portable PBS + 1 Portable HWP + 2 Portable Mirrors
	c._add_portable_stand("fpbs1", "pbs", Vector3(-5.8, c.OPTIC_Y, -3.5), 225.0)
	c._add_portable_stand("fhwp1", "hwp", Vector3(-4.3, c.OPTIC_Y, -3.5), 0.0)
	c._add_portable_stand("fm1", "mirror", Vector3(-5.8, c.OPTIC_Y, 3.0), 135.0)
	c._add_portable_stand("fm2", "mirror", Vector3(-4.3, c.OPTIC_Y, 3.0), 315.0)


static func build_33(c: Node3D) -> void:
	c._build_room_shell(18.0, 14.0, 4.0, -7.0, "19")
	c._place_player(Vector3(-6.5, 0.05, 5.6), -15.0)

	# 3 Independent Colored Lasers on West Wall
	c._add_emitter(Vector3(-8.6, c.OPTIC_Y, -3.5), Vector3.RIGHT, 0.018, 0.0, Vector3(1.0, 0.0, 0.0))
	c._add_emitter(Vector3(-8.6, c.OPTIC_Y, 0.0), Vector3.RIGHT, 0.018, 0.0, Vector3(0.0, 1.0, 0.0))
	c._add_emitter(Vector3(-8.6, c.OPTIC_Y, 3.5), Vector3.RIGHT, 0.018, 0.0, Vector3(0.0, 0.0, 1.0))

	# 3 Secondary-Color Calibration Ports
	c._add_receiver("r_yel", Vector3(-2.0, c.OPTIC_Y, -6.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 0.0))
	c._add_receiver("r_cya", Vector3(-0.2, c.OPTIC_Y, 6.78), 180.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 1.0))
	c._add_receiver("r_mag", Vector3(8.78, c.OPTIC_Y, -3.5), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 1.0))

	# East Collimated High-Energy White Synthesis Core (X = 5.8..8.8, channel Z in [2.22, 2.78], min_int = 0.85!)
	c._add_baffle(Vector3(7.3, 1.85, 0.45), Vector3(3.0, 3.7, 3.54)) # Z = -1.32 .. +2.22
	c._add_baffle(Vector3(7.3, 1.85, 4.89), Vector3(3.0, 3.7, 4.22)) # Z = +2.78 .. +7.00
	c._add_receiver("r_white", Vector3(8.78, c.OPTIC_Y, 2.5), -90.0, "any", 0.0, 10.0, Vector3(1.0, 1.0, 1.0), 0.70)

	# Full Open-Ended Portable Optical Toolkit (4 Splitters + 5 Dichroics + 3 Mirrors)
	c._add_portable_stand("fs1", "splitter", Vector3(-6.8, c.OPTIC_Y, -5.5), 225.0)
	c._add_portable_stand("fs2", "splitter", Vector3(-5.4, c.OPTIC_Y, -5.5), 315.0)
	c._add_portable_stand("fs3", "splitter", Vector3(-4.0, c.OPTIC_Y, -5.5), 225.0)
	c._add_portable_stand("fs4", "splitter", Vector3(-2.6, c.OPTIC_Y, -5.5), 315.0)

	c._add_portable_stand("fd1", "dichroic", Vector3(-6.8, c.OPTIC_Y, 5.5), 315.0)
	c._add_portable_stand("fd2", "dichroic", Vector3(-5.4, c.OPTIC_Y, 5.5), 225.0)
	c._add_portable_stand("fd3", "dichroic", Vector3(-4.0, c.OPTIC_Y, 5.5), 225.0)
	c._add_portable_stand("fd4", "dichroic", Vector3(-2.6, c.OPTIC_Y, 5.5), 135.0)
	c._add_portable_stand("fd5", "dichroic", Vector3(1.8, c.OPTIC_Y, 5.5), 45.0)

	c._add_portable_stand("fm1", "mirror", Vector3(3.2, c.OPTIC_Y, 5.5), 135.0)
	c._add_portable_stand("fm2", "mirror", Vector3(4.6, c.OPTIC_Y, 5.5), 225.0)
	c._add_portable_stand("fm3", "mirror", Vector3(6.0, c.OPTIC_Y, -5.5), 315.0)


static func build_pol_34(c: Node3D) -> void:
	# [Chamber 34] Birefringent Track Sorter (Polarization Workshop III) — 16m x 12m
	# Both West lasers are 0° V polarized (Red 0.50 + Blue 0.50).
	# Central wall has ONE narrow slit leading into a FIXED North-shifting Calcite crystal!
	# East wall has two collimated high-energy ports separated by 0.95m:
	#   r_red (Z=0.0, straight o-ray 0° V, >=0.45) & r_blue (Z=-0.95, shifted e-ray 90° H, >=0.45).
	# Solution: Flip Blue 0° V -> 90° H with portable HWP, then coaxially merge Red (0° V) + Blue (90° H)
	# losslessly via portable PBS into the slit; Calcite automatically un-merges them by polarization!
	c._build_room_shell(16.0, 12.0, 3.8, -5.8, "34")
	c._place_player(Vector3(-5.8, 0.05, 4.6), -15.0)

	# Dual 0° V Polarized Lasers on West Wall
	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, -2.5), Vector3.RIGHT, 0.018, 0.0, Vector3(1.0, 0.0, 0.0))
	c._add_bench(Vector3(-6.2, 0.0, -2.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_r", Vector3(-6.2, c.OPTIC_Y, -2.5), 90.0, 0.0, true, false, false)

	c._add_emitter(Vector3(-7.6, c.OPTIC_Y, 2.5), Vector3.RIGHT, 0.018, 0.0, Vector3(0.0, 0.0, 1.0))
	c._add_bench(Vector3(-6.2, 0.0, 2.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_b", Vector3(-6.2, c.OPTIC_Y, 2.5), 90.0, 0.0, true, false, false)

	# Central Heavy Shielding Wall at X = 0.0 with ONE narrow slit at Z = 0.0 + Darkroom light-trap walkway
	c._add_baffle(Vector3(0.0, 1.85, -3.17), Vector3(0.42, 3.7, 5.66))
	c._add_baffle(Vector3(0.0, 1.85, 2.07), Vector3(0.42, 3.7, 3.46))
	c._add_baffle(Vector3(0.0, 2.75, 0.0), Vector3(0.42, 1.9, 0.68))
	c._add_baffle(Vector3(0.0, 0.40, 0.0), Vector3(0.42, 0.8, 0.68))
	c._box(c.chamber_root, Vector3(0.0, c.OPTIC_Y, -0.36), Vector3(0.478, 0.99, 0.05), c.mat_brass, false)
	c._box(c.chamber_root, Vector3(0.0, c.OPTIC_Y, 0.36), Vector3(0.478, 0.99, 0.05), c.mat_brass, false)
	c._box(c.chamber_root, Vector3(0.0, c.OPTIC_Y + 0.52, 0.0), Vector3(0.48, 0.05, 0.78), c.mat_brass, false)
	c._box(c.chamber_root, Vector3(0.0, c.OPTIC_Y - 0.52, 0.0), Vector3(0.48, 0.05, 0.78), c.mat_brass, false)
	c._add_baffle(Vector3(1.5, 1.85, 4.7), Vector3(0.42, 3.7, 2.6))

	# Fixed Calcite Crystal right behind the slit: 0° V goes straight (Z=0.0), 90° H shifts North (Z=-0.95)!
	c._add_bench(Vector3(1.4, 0.0, 0.0), Vector3(1.5, 0.96, 1.8))
	c._add_calcite("calcite_mid", Vector3(1.0, c.OPTIC_Y, 0.0), 90.0, 1.0)
	c.controls.erase("calcite_mid")

	# East Collimator Divider & Outer Cheeks isolating the two parallel 0.95m tracks
	c._add_baffle(Vector3(5.6, 1.85, -0.475), Vector3(2.8, 3.7, 0.24))
	c._add_baffle(Vector3(5.6, 1.85, -3.65), Vector3(2.8, 3.7, 4.70))
	c._add_baffle(Vector3(5.6, 1.85, 3.16), Vector3(2.8, 3.7, 5.68))

	# Dual High-Energy Receivers (requires lossless PBS combining — 50/50 splitter fails!)
	c._add_receiver("r_red", Vector3(7.78, c.OPTIC_Y, 0.0), -90.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.45)
	c._add_receiver("r_blue", Vector3(7.78, c.OPTIC_Y, -0.95), -90.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0), 0.45)

	# Portable Toolkit: 1 PBS + 1 HWP + 3 Mirrors
	c._add_portable_stand("fpbs1", "pbs", Vector3(-6.2, c.OPTIC_Y, -4.6), 225.0)
	c._add_portable_stand("fhwp1", "hwp", Vector3(-4.8, c.OPTIC_Y, -4.6), 90.0)
	c._add_portable_stand("fm1", "mirror", Vector3(-3.4, c.OPTIC_Y, -4.6), 225.0)
	c._add_portable_stand("fm2", "mirror", Vector3(-2.0, c.OPTIC_Y, -4.6), 315.0)
	c._add_portable_stand("fm3", "mirror", Vector3(-3.4, c.OPTIC_Y, 4.6), 45.0)


static func build_pol_35(c: Node3D) -> void:
	# [Chamber 35] Polarization Free Sanctum (Polarization Workshop IV) — 18m x 14m Open Hall!
	# ZERO interior partition walls! ZERO portable HWP! ZERO 50/50 splitters!
	# All 3 West lasers are pure 0° V (White 0.50, Yellow 0.50, Blue 0.50).
	# The NE Fixed Faraday Retro-Cavity (open bench!) is the ONLY way to convert 0° V -> 90° H!
	# 4 High-Energy Targets (Reference Solution = 12 pieces: 3 PBS + 3 Dichroics + 6 Mirrors):
	#   1) r_red_0 (North, 0° V Polarized Receiver, Red >= 0.45) — from Yellow laser!
	#   2) r_red_90 (North, 90° H Polarized Receiver, Red >= 0.45) — from Faraday 90° H White!
	#   3) r_green_super (East Collimated Core, Green >= 0.90) — lossless PBS merge of 90° H Green + 0° V Green = 1.00!
	#   4) r_blue_super (South Collimated Core, Blue >= 0.90) — lossless PBS merge of 90° H Blue + 0° V Blue = 1.00!
	c._build_room_shell(18.0, 14.0, 4.0, -7.0, "35")
	c._place_player(Vector3(-6.5, 0.05, 5.4), -15.0)

	# 3 Independent 0° V Polarized Lasers on West Wall (White, Yellow, Blue — all 0.50!)
	c._add_emitter(Vector3(-8.6, c.OPTIC_Y, -3.5), Vector3.RIGHT)
	c._add_bench(Vector3(-7.2, 0.0, -3.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_w", Vector3(-7.2, c.OPTIC_Y, -3.5), 90.0, 0.0, true, false, false)

	c._add_emitter(Vector3(-8.6, c.OPTIC_Y, 0.0), Vector3.RIGHT, 0.018, 0.0, Vector3(1.0, 1.0, 0.0))
	c._add_bench(Vector3(-7.2, 0.0, 0.0), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_y", Vector3(-7.2, c.OPTIC_Y, 0.0), 90.0, 0.0, true, false, false)

	c._add_emitter(Vector3(-8.6, c.OPTIC_Y, 3.5), Vector3.RIGHT, 0.018, 0.0, Vector3(0.0, 0.0, 1.0))
	c._add_bench(Vector3(-7.2, 0.0, 3.5), Vector3(0.95, 0.96, 0.95))
	c._add_polarizer("pol_b", Vector3(-7.2, c.OPTIC_Y, 3.5), 90.0, 0.0, true, false, false)

	# NE Open-Bench Fixed Faraday Retro-Station (Z = -3.5 — zero walls!)
	c._add_bench(Vector3(5.6, 0.0, -3.5), Vector3(1.1, 0.96, 1.1))
	c._add_faraday("faraday_cav", Vector3(5.6, c.OPTIC_Y, -3.5), 90.0, true)
	c.controls.erase("faraday_cav")
	c._add_bench(Vector3(7.8, 0.0, -3.5), Vector3(1.1, 0.96, 1.1))
	c._add_turntable_mirror("m_cav", Vector3(7.8, c.OPTIC_Y, -3.5), 270.0, 15.0)
	c.controls.erase("m_cav")

	# North Native Polarized Red Receivers (anti-bypass integrated polarizer faces!)
	c._add_receiver("r_red_0", Vector3(-4.5, c.OPTIC_Y, -6.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.45, 0.0)
	c._add_receiver("r_red_90", Vector3(-2.5, c.OPTIC_Y, -6.78), 0.0, "any", 0.0, 10.0, Vector3(1.0, 0.0, 0.0), 0.45, 90.0)

	# East Collimated Super-Green Core (Z = +3.5, slim edge collar, >= 0.90!)
	c._add_baffle(Vector3(7.5, 1.85, 2.55), Vector3(2.6, 3.7, 1.34))
	c._add_baffle(Vector3(7.5, 1.85, 4.45), Vector3(2.6, 3.7, 1.34))
	c._add_receiver("r_green_super", Vector3(8.78, c.OPTIC_Y, 3.5), -90.0, "any", 0.0, 10.0, Vector3(0.0, 1.0, 0.0), 0.90)

	# South Collimated Super-Blue Core (X = -1.5, slim edge collar, >= 0.90!)
	c._add_baffle(Vector3(-2.45, 1.85, 5.8), Vector3(1.34, 3.7, 2.4))
	c._add_baffle(Vector3(-0.55, 1.85, 5.8), Vector3(1.34, 3.7, 2.4))
	c._add_receiver("r_blue_super", Vector3(-1.5, c.OPTIC_Y, 6.78), 180.0, "any", 0.0, 10.0, Vector3(0.0, 0.0, 1.0), 0.90)

	# Portable Toolkit (ZERO HWP, ZERO Splitter!): 3 PBS + 3 Dichroics + 6 Mirrors (12 pieces!)
	c._add_portable_stand("fpbs1", "pbs", Vector3(-7.2, c.OPTIC_Y, -5.6), 225.0)
	c._add_portable_stand("fpbs2", "pbs", Vector3(-6.0, c.OPTIC_Y, -5.6), 135.0)
	c._add_portable_stand("fpbs3", "pbs", Vector3(0.0, c.OPTIC_Y, -5.6), 225.0)
	c._add_portable_stand("fd1", "dichroic", Vector3(1.2, c.OPTIC_Y, -5.6), 45.0)
	c._add_portable_stand("fd2", "dichroic", Vector3(2.4, c.OPTIC_Y, -5.6), 45.0)
	c._add_portable_stand("fd3", "dichroic", Vector3(3.6, c.OPTIC_Y, -5.6), 225.0)
	c._add_portable_stand("fm1", "mirror", Vector3(4.8, c.OPTIC_Y, -5.6), 315.0)
	c._add_portable_stand("fm2", "mirror", Vector3(6.0, c.OPTIC_Y, -5.6), 315.0)
	c._add_portable_stand("fm3", "mirror", Vector3(-7.2, c.OPTIC_Y, 5.6), 135.0)
	c._add_portable_stand("fm4", "mirror", Vector3(-5.8, c.OPTIC_Y, 5.6), 225.0)
	c._add_portable_stand("fm5", "mirror", Vector3(2.0, c.OPTIC_Y, 5.6), 45.0)
	c._add_portable_stand("fm6", "mirror", Vector3(3.4, c.OPTIC_Y, 5.6), 315.0)


