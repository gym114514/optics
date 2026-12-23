extends RefCounted
## Unified Chamber Catalog: titles, builders, solutions, guides, and principle notes.

const Basic = preload("res://scripts/chambers/chambers_basic.gd")
const Polarization = preload("res://scripts/chambers/chambers_polarization.gd")
const Workshop = preload("res://scripts/chambers/chambers_workshop.gd")
const Wave = preload("res://scripts/chambers/chambers_wave.gd")
const OPTIC_Y := 1.20

const CHAMBER_TITLES: Array[String] = [
	# Act I: Geometric & Spectral Optics (01-16)
	"01 · 折光初阶",
	"02 · 绕障潜望",
	"03 · 滑轨准直",
	"04 · 角锥回波",
	"05 · 一分为二 (分光镜)",
	"06 · 双轨分束 (分光镜)",
	"07 · 滤色分流 (滤光片)",
	"08 · 减色陷阱 (滤片阻断)",
	"09 · 加色合光 (红+绿=黄)",
	"10 · 二向色分光 (可换膜)",
	"11 · 四色分流阵 (高阶 Ⅰ)",
	"12 · 交叉色域 (高阶 Ⅱ)",
	"13 · 色散三棱镜 (分光与合色)",
	"14 · 双色色散 (青光分解)",
	"15 · 狭缝合黄 (三棱镜进阶)",
	"16 · 光学圣殿 (13元件终极战)",
	# Act I Free Workshop: Geometric & Spectral Construction (17-19)
	"[工坊] 17 · 双源校准台 (几何工坊 Ⅰ)",
	"[工坊] 18 · 分光质谱仪 (几何工坊 Ⅱ)",
	"[工坊] 19 · 自由圣殿 (三源光谱合束)",
	# Act II: Polarization & Magneto-Optics (20-31)
	"20 · 偏振初阶 (正交与对齐)",
	"21 · 三片偏振奇观 (马吕斯定律)",
	"22 · 偏振分光棱镜 (PBS 级联)",
	"23 · 偏振合黄 (PBS 无损合束)",
	"24 · 无损翻转 (半波片 λ/2 初阶)",
	"25 · 波片导流 (半波片 + PBS 进阶)",
	"26 · 量子光殿 (半波片+偏振+三棱镜 · 超难)",
	"27 · 单向磁光 (法拉第旋转器教学)",
	"28 · 磁光环形器 (法拉第 + 半波片进阶)",
	"29 · 双折射绕障 (方解石晶体教学)",
	"30 · 磁光回波 (法拉第 + 方解石进阶)",
	"31 · 偏振圣殿 (偏振系列终极战)",
	# Act II Free Workshop: Polarization & Magneto-Optics Construction (32-35)
	"[偏振工坊] 32 · 高能合束腔 (偏振工坊 Ⅰ)",
	"[偏振工坊] 33 · 磁光雷达站 (偏振工坊 Ⅱ)",
	"[偏振工坊] 34 · 双折射错轨分拣 (偏振工坊 Ⅲ)",
	"[偏振工坊] 35 · 偏振自由圣殿 (全能偏振工程台)",
	# Act III: Wave Optics & Coherent Interference (36-47)
	"[波动] 36 · 干涉初阶 (马赫-曾德尔干涉仪)",
	"[波动] 37 · 正交破干涉 (弗雷涅尔-阿拉戈)",
	"[波动] 38 · 量子擦除器 (暗纹锁定)",
	"[波动] 39 · 级联干涉阵 (双级相位路由)",
	"[波动] 40 · 磁光干涉仪 (法拉第相位恢复)",
	"[波动] 41 · 单双程法拉第 (互易与非互易对决)",
	"[波动] 42 · 波动圣殿 (交叉干涉 × 单双程法拉第)",
	"[波动] 43 · 迈克尔逊干涉仪 (λ/4 往返相位叠加)",
	"[波动] 44 · 光学隔离器 (单向防回波保护)",
	"[波动] 45 · 双色独立干涉 (红相长 × 蓝相消)",
	"[波动] 46 · 迈克尔逊磁光擦除 (往返法拉第 × 擦除)",
	"[波动] 47 · 量子干涉圣殿 (迈克尔逊 × 光隔离终极战)",
	"[波动] 48 · 终极相干圣殿 (双色等臂 × 迈克尔逊 × 光隔离)",
]

## Stable unique string IDs for every chamber — never changes even if display order changes!
const CHAMBER_IDS: Array[String] = [
	# Act I (01-16)
	"geo_01_bounce", "geo_02_periscope", "geo_03_rail", "geo_04_corner",
	"geo_05_split", "geo_06_dual_rail", "geo_07_filter_split", "geo_08_subtractive_trap",
	"geo_09_add_yellow", "geo_10_dichroic", "geo_11_quad_color", "geo_12_cross_gamut",
	"geo_13_prism_mix", "geo_14_cyan_prism", "geo_15_slit_yellow", "geo_16_sanctum",
	# Act I Workshops (17-19)
	"ws_geo_01_dual_cal", "ws_geo_02_spectro", "ws_geo_03_free_sanctum",
	# Act II (20-31)
	"pol_01_ortho", "pol_02_malus_three", "pol_03_pbs_cascade", "pol_04_pbs_yellow",
	"pol_05_hwp_flip", "pol_06_hwp_pbs", "pol_07_quantum_hall", "pol_08_faraday_intro",
	"pol_09_circulator", "pol_10_calcite_bypass", "pol_11_magneto_echo", "pol_12_pol_sanctum",
	# Act II Workshops (32-35)
	"ws_pol_01_high_merge", "ws_pol_02_magneto_radar", "ws_pol_03_biref_sort", "ws_pol_04_pol_free_sanctum",
	# Act III (36-48)
	"wave_01_mzi_intro", "wave_02_ortho_break", "wave_03_quantum_eraser", "wave_04_cascade_mzi",
	"wave_05_magneto_mzi", "wave_06_single_double_faraday", "wave_07_wave_sanctum",
	"wave_08_michelson", "wave_09_isolator", "wave_10_dual_color_mzi",
	"wave_11_michelson_eraser", "wave_12_quantum_interf_sanctum", "wave_13_ultimate_sanctum",
]


static func get_chamber_id(index: int) -> String:
	if index >= 0 and index < CHAMBER_IDS.size():
		return CHAMBER_IDS[index]
	return "chamber_%d" % index


static func find_chamber_index(chamber_id: String) -> int:
	var idx := CHAMBER_IDS.find(chamber_id)
	if idx >= 0:
		return idx
	if chamber_id.is_valid_int():
		var legacy_i := int(chamber_id)
		if legacy_i >= 0 and legacy_i < CHAMBER_TITLES.size():
			return legacy_i
	return -1

static func get_builder(index: int) -> Callable:
	var builders: Array[Callable] = [
		# 01-16
		Basic.build_01, Basic.build_02, Basic.build_03, Basic.build_04, Basic.build_05, Basic.build_06,
		Basic.build_07, Basic.build_08, Basic.build_09, Basic.build_10, Basic.build_11, Basic.build_12,
		Basic.build_13, Basic.build_14, Basic.build_15, Basic.build_16,
		# 17-19 (Geometric/Spectral Workshops)
		Workshop.build_29, Workshop.build_31, Workshop.build_33,
		# 20-31 (Polarization & Magneto-Optics)
		Polarization.build_17, Polarization.build_18, Polarization.build_19, Polarization.build_20,
		Polarization.build_21, Polarization.build_22, Polarization.build_23, Polarization.build_24,
		Polarization.build_25, Polarization.build_26, Polarization.build_27, Polarization.build_28,
		# 32-35 (Polarization Workshops)
		Workshop.build_30, Workshop.build_32, Workshop.build_pol_34, Workshop.build_pol_35,
		# 36-48 (Wave Optics — 13 Strictly Equal-Arm Chambers!)
		Wave.build_34, Wave.build_35, Wave.build_36,
		Wave.build_37, Wave.build_38, Wave.build_39, Wave.build_40,
		Wave.build_43, Wave.build_44, Wave.build_45, Wave.build_46, Wave.build_47, Wave.build_48,
	]
	if index >= 0 and index < builders.size():
		return builders[index]
	return Basic.build_01


static func get_solution_data(index: int) -> Dictionary:
	var all_solutions: Array[Dictionary] = [
		# 01-16: Basic
		{"m1": 225.0},
		{"m1": 45.0, "m2": 225.0},
		{"slide1": 1.0, "m2": 315.0},
		{"m1": 225.0, "corner1": 0.8},
		{"s1": 225.0},
		{"s1": -1.0, "s2": 315.0, "m1": 225.0},
		{"s1": 225.0, "f1": "red", "f2": "blue"},
		{"f_pre": "clear", "s1": 225.0, "f_north": "red"},
		{"s1": 45.0, "m1": 45.0, "m2": 225.0, "s2": 225.0, "f1": "red", "f2": "green"},
		{"d1": {"angle": 225.0, "coat": "green"}, "d2": {"angle": 315.0, "coat": "red"}},
		{"d1": {"angle": 225.0, "coat": "all"}, "d2": {"angle": 315.0, "coat": "red"}, "d3": {"angle": 315.0, "coat": "green"}, "m1": 225.0},
		{"d1": {"angle": 225.0, "coat": "blue"}, "corner1": -2.2, "d2": {"angle": 225.0, "coat": "red"}},
		{"p1": {"offset": 0.0, "flip": 1.0}, "m_blue": 0.0, "m_red": 315.0},
		{"d1": {"angle": 225.0, "coat": "red"}, "m_north": 315.0, "p1": {"offset": 0.0, "flip": 1.0}, "m_green": 330.0},
		{"p1": {"offset": 15.0, "flip": 1.0}, "m_blue": 300.0, "s_green": {"angle": 0.0, "coat": "all"}, "m_se": 270.0, "m_red": 330.0},
		{
			"f_pre": "clear",
			"d1": {"angle": 225.0, "coat": "all"},
			"d2": {"angle": 315.0, "coat": "red"},
			"m_nw": 45.0,
			"m_sw": 135.0,
			"f_south": "clear",
			"m_s_red": 315.0,
			"p1": {"offset": 0.0, "flip": 1.0},
			"s_blue": {"angle": 0.0, "coat": "all"},
			"m_blue_se": 270.0,
			"m_green": 330.0,
			"s_yel": {"angle": 135.0, "coat": "green"},
			"m_red_e": 345.0,
		},
		# 17-19: Geometric & Spectral Free Workshops
		{
			"fm1": {"pos": Vector3(-3.5, OPTIC_Y, 3.2), "angle": 225.0},
			"fs1": {"pos": Vector3(-3.5, OPTIC_Y, 0.0), "angle": 225.0},
			"fm2": {"pos": Vector3(6.2, OPTIC_Y, 0.0), "angle": 315.0},
		},
		{
			"fp1": {"pos": Vector3(-5.0, OPTIC_Y, 0.0), "offset": -30.0, "flip": 1.0},
			"fm1": {"pos": Vector3(3.0, OPTIC_Y, -2.14), "angle": 7.5},
			"fm2": {"pos": Vector3(2.8, OPTIC_Y, 2.14), "angle": 172.5},
		},
		{
			"fs1": {"pos": Vector3(-2.2, OPTIC_Y, -3.5), "angle": 225.0},
			"fs2": {"pos": Vector3(-0.2, OPTIC_Y, 3.5), "angle": 315.0},
			"fs3": {"pos": Vector3(-1.8, OPTIC_Y, 0.0), "angle": 225.0},
			"fs4": {"pos": Vector3(-0.2, OPTIC_Y, 0.0), "angle": 315.0},
			"fd1": {"pos": Vector3(1.5, OPTIC_Y, -3.5), "angle": 315.0, "coat": "all"},
			"fd2": {"pos": Vector3(3.5, OPTIC_Y, 3.5), "angle": 225.0, "coat": "all"},
			"fd3": {"pos": Vector3(3.5, OPTIC_Y, 2.5), "angle": 225.0, "coat": "blue"},
			"fd4": {"pos": Vector3(2.5, OPTIC_Y, 2.5), "angle": 135.0, "coat": "green"},
			"fd5": {"pos": Vector3(4.5, OPTIC_Y, -3.5), "angle": 45.0, "coat": "blue"},
			"fm1": {"pos": Vector3(1.5, OPTIC_Y, 2.5), "angle": 135.0},
			"fm2": {"pos": Vector3(4.5, OPTIC_Y, 3.5), "angle": 225.0},
			"fm3": {"pos": Vector3(2.5, OPTIC_Y, 0.0), "angle": 315.0},
		},
		# 20-31: Polarization & Magneto-Optics
		{"pol_rot": {"axis": 90.0, "enabled": true}},
		{"pol_mid": {"axis": 45.0, "enabled": true}},
		{"pol1": {"axis": 45.0, "enabled": true}, "f_north": "blue", "pol_e": {"axis": 45.0, "enabled": true}},
		{
			"pol1": {"axis": 45.0, "enabled": true},
			"f_n": "red",
			"m_n": 45.0,
			"pol_n": {"axis": 45.0, "enabled": true},
			"pol_e": {"axis": 45.0, "enabled": true},
			"f_mid": "green",
		},
		{"hwp1": 45.0},
		{"hwp_n": 45.0, "hwp_e": 22.5, "hwp_s": 45.0},
		{
			"pol_entry": {"axis": 45.0, "enabled": true},
			"hwp_nw": 45.0,
			"corner1": -3.6,
			"d_sw": {"angle": 225.0, "coat": "red"},
			"hwp_e": 45.0,
			"p1": {"offset": 0.0, "flip": 1.0},
			"m_blue": 0.0,
			"m_green": 330.0,
			"hwp_g": 45.0,
			"m_red": 315.0,
		},
		{"faraday1": true, "m_end": 270.0},
		{"hwp_in": 22.5, "faraday1": true, "m_end": 270.0, "f_south": "red", "hwp_n": 45.0},
		{"hwp1": 45.0, "calcite1": 1.0},
		{"calcite1": 1.0, "faraday1": true, "m_end": 270.0, "m_ret": 45.0, "hwp_ret": 22.5},
		{
			"pol_in": {"axis": 45.0, "enabled": false},
			"hwp_n": 45.0,
			"hwp_e": 22.5,
			"calcite1": 1.0,
			"m_top1": 225.0,
			"m_top2": 45.0,
			"faraday1": true,
			"hwp_ne": 45.0,
			"m_end": 270.0,
			"m_ret": 45.0,
			"hwp_s": 22.5,
		},
		# 32-35: Polarization Free Workshops
		{
			"fm1": {"pos": Vector3(-2.5, OPTIC_Y, 2.5), "angle": 225.0},
			"fm2": {"pos": Vector3(-2.5, OPTIC_Y, 0.0), "angle": 45.0},
			"fm3": {"pos": Vector3(0.5, OPTIC_Y, -2.5), "angle": 315.0},
			"fm4": {"pos": Vector3(0.5, OPTIC_Y, 3.5), "angle": 135.0},
			"fm5": {"pos": Vector3(3.5, OPTIC_Y, 3.5), "angle": 225.0},
		},
		{
			"fpbs1": {"pos": Vector3(-3.0, OPTIC_Y, 0.0), "angle": 225.0},
			"fhwp1": {"pos": Vector3(-3.0, OPTIC_Y, -2.5), "angle": 0.0, "axis": 45.0},
			"fm1": {"pos": Vector3(-3.0, OPTIC_Y, 3.5), "angle": 135.0},
			"fm2": {"pos": Vector3(1.5, OPTIC_Y, 3.5), "angle": 315.0},
		},
		{
			"fm2": {"pos": Vector3(-4.5, OPTIC_Y, -2.5), "angle": 315.0},
			"fm3": {"pos": Vector3(-4.5, OPTIC_Y, 0.0), "angle": 135.0},
			"fhwp1": {"pos": Vector3(-4.5, OPTIC_Y, 2.5), "angle": 90.0, "axis": 45.0},
			"fm1": {"pos": Vector3(-2.2, OPTIC_Y, 2.5), "angle": 225.0},
			"fpbs1": {"pos": Vector3(-2.2, OPTIC_Y, 0.0), "angle": 225.0},
		},
		{
			"fpbs1": {"pos": Vector3(2.5, OPTIC_Y, -3.5), "angle": 225.0},
			"fd1": {"pos": Vector3(2.5, OPTIC_Y, -1.5), "angle": 45.0, "coat": "red"},
			"fm1": {"pos": Vector3(-2.5, OPTIC_Y, -1.5), "angle": 135.0},
			"fd2": {"pos": Vector3(2.5, OPTIC_Y, 1.5), "angle": 45.0, "coat": "blue"},
			"fpbs3": {"pos": Vector3(-1.5, OPTIC_Y, 1.5), "angle": 225.0},
			"fpbs2": {"pos": Vector3(2.5, OPTIC_Y, 3.5), "angle": 135.0},
			"fd3": {"pos": Vector3(-4.5, OPTIC_Y, 0.0), "angle": 225.0, "coat": "red"},
			"fm2": {"pos": Vector3(0.5, OPTIC_Y, 0.0), "angle": 315.0},
			"fm3": {"pos": Vector3(0.5, OPTIC_Y, 3.5), "angle": 135.0},
			"fm4": {"pos": Vector3(-4.0, OPTIC_Y, 3.5), "angle": 225.0},
			"fm5": {"pos": Vector3(-4.0, OPTIC_Y, -0.5), "angle": 45.0},
			"fm6": {"pos": Vector3(-1.5, OPTIC_Y, -0.5), "angle": 315.0},
		},
		# 36-42: Wave Optics
		{"phase1": true},
		{"hwp1": 45.0},
		{"m1": 45.0, "m2": 225.0, "phase1": false, "pol_erase": {"axis": 45.0, "enabled": true}},
		{"phase1": false, "hwp2": 0.0, "phase2": true},
		{"m1": 45.0, "m2": 225.0, "hwp_u": 22.5, "faraday1": true, "phase1": false},
		{"hwp_trap": 0.0, "faraday1": true, "s_mid": 225.0, "m_end": 270.0},
		{
			"pol_in": {"axis": 45.0, "enabled": false},
			"m_in1": 135.0,
			"m_in2": 225.0,
			"hwp_u": 45.0,
			"phase_u": true,
			"pol_bridge": {"axis": 45.0, "enabled": true},
			"hwp_trap": 0.0,
			"faraday_e": true,
			"m_end": 270.0,
		},
		# 43-47: Expanded Wave Optics
		{"s_m": 225.0, "m_n": 0.0, "m_e": 270.0, "qphase_e": true},
		{"hwp_decoy": 0.0, "faraday_iso": true, "s_mid": 225.0, "m_back": 270.0},
		{"d_split": {"angle": 225.0, "coat": "red"}, "d_merge": {"angle": 135.0, "coat": "red"}, "m_lo3": 225.0, "phase_red": true, "phase_blue": false},
		{"faraday_e": true, "qphase_n": true, "pol_erase": {"axis": 45.0, "enabled": true}},
		{
			"phase_u": false,
			"pol_erase": {"axis": 45.0, "enabled": true},
			"hwp_trap": 0.0,
			"faraday_iso": true,
			"qphase_m": true,
		},
		# 48: Ultimate Coherent Sanctum
		{
			"hwp_lo": 45.0,
			"phase_red": true,
			"phase_blue": false,
			"hwp_trap": 0.0,
			"faraday_iso": true,
			"qphase_m": true,
		},
	]
	if index >= 0 and index < all_solutions.size():
		return all_solutions[index]
	return {}


static func get_solution_text(index: int) -> String:
	var guides: Array[String] = [
		# 01-16
		"将中央转镜顺时针旋转 2 格（至 225°），把西侧入射光折向正北命中接收屏。",
		"西侧转镜调至 45° 将光折向东侧绕过挡墙；东侧转镜调至 225° 折向正北命中接收屏。",
		"先沿 10 米滑轨将 45° 滑座反射镜右移 3 格（对准黄铜狭缝），再进入北隔间将转镜调至 315° 射向西墙接收屏。",
		"先将南侧转镜调至 225° 把光射向北侧；再将北侧 90° 角锥反射器左移 3 格，使平行回波正好落入南侧接收屏。",
		"将中央 50/50 分光镜调至 225°：透射光直击东墙接收屏，反射光同时折向北墙接收屏。",
		"1) 滑轨分光镜右移 2 格对准狭缝点亮北靶；\n2) 东侧分光镜调至 315° 透射点亮东靶、反射向南；\n3) 东南转镜调至 225° 横贯全室点亮西靶。",
		"1) 中央分光镜调至 225°；\n2) 东路滤片槽换入「红滤片」；\n3) 北路滤片槽换入「蓝滤片」。",
		"1) 先把入口滤片槽撤为「空槽」，让完整白光通过分光镜；\n2) 分光镜调至 225°（东路白光穿过固定绿滤片点亮绿靶）；\n3) 北路滤片槽换入「红滤片」点亮红靶。",
		"1) 西南分光镜调至 45° 将白光拆成两路；\n2) 两条支路的滤片槽分别插「红滤片」与「绿滤片」（顺序可互换）；\n3) 两面转镜分别调至 45° 与 225°；\n4) 东北分光镜调至 225° 将红绿两束合束射向北墙合成黄光。",
		"1) 西侧分光镜：调至 225° + 按 F 切为「反绿透品红」（绿向北、品红向东）；\n2) 东侧分光镜：调至 315° + 按 F 切为「反红透青」（从品红中反红向南、透蓝向东）。",
		"1) 识破陷阱：入口 d1 按 F 切回「50/50 全波段」并调至 225°；\n2) 北侧 d2 调至 315° +「反红透青」（透青向北、反红向西）；\n3) 东侧 d3 调至 315° +「反绿透品红」（透品红向东、反绿向南）；\n4) 东南转镜调至 225° 将绿光射向西墙。",
		"1) 西侧 d1 调至 225° + 按 F 切为「反蓝透黄」（剥离蓝光向北、黄光向东）；\n2) 北侧 90° 角锥右移 2 格，让蓝光回波穿过狭缝与固定蓝滤片命中南靶；\n3) 东侧 d2 调至 225° +「反红透青」，把黄光拆成纯红向北、纯绿向东。",
		"1) 对准三棱镜按 F 翻转为「向北偏折」，再调偏角至 0°（绿光直击东靶）；\n2) 北侧蓝光转镜调至 0° 将蓝光折向东南；\n3) 东侧红光转镜调至 315° 将红光折向南偏西，与蓝光在南墙合成品红。",
		"1) 西侧分光镜调至 225° + 按 F 切为「反红透青」（剥离红光向北、透射青光向东）；\n2) 西北转镜调至 315° 把红光射向西墙红靶；\n3) 三棱镜按 F 翻转为「向北偏折」并调至 0°——青光只含绿、蓝两种成分，因此只会折射出两条光（蓝光直击北靶）；\n4) 东侧绿光转镜调至 330° 射向南墙绿靶。",
		"1) 三棱镜按 F 翻转为「向北偏折」并按 E 调至 +15° 偏角（绿穿北缝、红穿南缝）；\n2) 墙西蓝光转镜调至 300° 射向西墙蓝靶；\n3) 东隔间北侧分光镜按 F 切为「50/50 全波段」并调至 0°（透绿向北、反绿向东南）；\n4) 东南转镜调至 270°、红光转镜调至 330°，红绿汇合于南墙黄靶。",
		"【主干】入口滤片撤为「空槽」；d1 切为「50/50 全波段」并调至 225°。\n【西北—正南】d2 切为「反红透青」调至 315°（透青击北靶、反红向西）→ 西北转镜 45° → 西南转镜 135° → 南路滤片撤为「空槽」→ 南红转镜 315° 射向品红靶。\n【东区三棱镜】棱镜翻转为「向北偏折」调至 0°：\n· 蓝路：s_blue 切为「50/50 全波段」调至 0°（透蓝击东北靶、反蓝向东南）→ 东南转镜 270° 汇入品红靶；\n· 绿+红合黄：绿转镜 330° → s_yel 切为「反绿透品红」调至 135° 射东黄靶；东红转镜 345° 汇入东黄靶。",
		# 17-19: Geometric/Spectral Workshops
		"【双源校准台 · 跨缝合束与分流】\n工程目标：将红、蓝两束工业激光共轴合束穿过中墙唯一狭缝，同时在西区北墙取样校准品红靶，在东区经固定红膜二向色镜分离后绕柱点亮蓝靶！\n参考摆法：fm1 放 (-3.5, 3.2) 调 225° 把蓝光折向正北 → fs1 放 (-3.5, 0.0) 调 225°（红蓝同时合束向北击中品红靶、同时共轴向东穿缝！）→ 东区固定二向色镜自动将红光送北靶、蓝光直穿 → fm2 放 (6.2, 0.0) 调 315° 把蓝光绕过立柱送入南墙蓝靶！",
		"【分光质谱仪 · 自由三棱镜准直】\n工程目标：东墙三道窄准直通道只接受水平正东入射的纯蓝/绿/红光。\n优美解法（仅需 3 个支架！）：把便携三棱镜 fp1 放在 (-5.0, 0) 并调偏角至 -30°（让绿光 0° 笔直射穿中央通道！），再用 fm1、fm2 分别在北、南两侧将 ±15° 蓝/红光掰成水平正东射入对应通道（也可用二向色镜自由发挥其他解法）！",
		"【自由圣殿 · 三源光谱合束站】\n工程目标：利用西墙红/绿/蓝三台独立激光器，同时点亮北黄靶、南青靶、东北品红靶，以及东侧准直腔内的超高能白光核心（R+G+B 且光强 ≥0.70）！\n提示：善用便携二向色镜做反向无损合束，自由规划你的光学工作台拓扑（可一键演示查看其中一种参考搭法）！",
		# 20-31: Polarization & Magneto-Optics
		"入口固定偏振片为 90° 横栅栏（↔），右侧偏振片初始为 0° 竖栅栏（↕），两者正交互相挡死。对准右侧偏振片按 E 旋转至 90° 横栅栏与入口对齐，光束即可全亮通过！",
		"入口 0° 竖偏振与出口 90° 横偏振正交把光完全挡死。对准中间的偏振片环按 F 开启，再按 E 旋转至 45° 斜栅栏——被挡死的光会神奇地重新透射点亮东靶！",
		"1) 入口偏振片 pol1 旋至 45°，第一块 PBS 将横偏振反射向北、竖偏振透射向东；\n2) 北路滤片槽插「蓝滤片」点亮北墙蓝靶；\n3) 东路透射出的是纯 0° 竖偏振，无法被第二块 PBS 分流——将东路中间偏振片 pol_e 旋至 45° 重新斜化，第二块 PBS 即可把光同时分向东红靶与南绿靶。",
		"【无损偏振合束原理】\n1) 入口 pol1 旋至 45°，pbs1 将横偏振反射向北、竖偏振透射向东；\n2) 北路：滤片槽插「红滤片」→ 西北转镜 45° 折向东 → 对准北侧偏振环按 F 开启并旋至 45° 穿过固定 0° 竖偏振门，0° 竖红光将 100% 透射穿过东北 pbs2 命中东黄靶；\n3) 东路：pol_e 旋至 45° 让东南 pbs3 分流——直通东路穿过固定蓝滤片点亮蓝靶，反射向北的 90° 横偏振经中路「绿滤片」进入东北 pbs2 后 100% 反射向东，与红光无损合成黄光！",
		"东墙为双金条「高能接收屏」，普通偏振搭桥损失过多光强无法点亮。将中央半波片 λ/2 旋转 2 格至快轴 45°（把 0° 竖偏振 100% 无损翻转为 90° 横偏振），满光强穿过出口横偏振门即可点亮高能靶！",
		"1) 北路高能靶：入口 pbs1 反射出 90° 横偏振，将北路半波片 hwp_n 旋至 45° 无损翻转为 0° 竖偏振，满光强穿过固定 0° 门点亮北墙高能靶；\n2) 东路分流：将东路半波片 hwp_e 旋至 22.5°（把 0° 竖偏振无损转为 45° 斜偏振），使第二块 pbs2 将光 50/50 分流至东红靶与南路；\n3) 南路过门：将南路半波片 hwp_s 旋至 45°（90°→0°），穿过南侧固定 0° 门与蓝滤片点亮南墙蓝靶。",
		"【入口】pol_entry 旋至 45°，由 pbs1 将横偏振送向西北、竖偏振送向东区。\n【西北—西南（高能青靶）】西北半波片 hwp_nw 旋至 45°（无损把 90° 翻为 0° 穿过固定 0° 门）→ 滑动北侧 90° 角锥至 x=-3.6 穿缝南下 → 西南 d_sw 调至 225° +「反红透青」（红光射西红靶、满光强青光点亮南墙高能青靶）。\n【东区三棱镜】东路半波片 hwp_e 旋至 45° 穿过固定 90° 门进入三棱镜（翻转为「向北偏折」、偏角 0°）：\n· 蓝光经 m_blue（0°）折向东蓝靶；\n· 绿光经 m_green（330°）直射正南 → 半波片 hwp_g 旋至 45°（90°→0°）穿过固定 0° 门落入南黄靶；\n· 红光经 m_red（315°）折向南偏西，与绿光合成黄光！",
		"1) 将东侧末端反射镜 m_end 旋转至 270°（正对西侧），使光束原路反射回来；\n2) 对准紫铜线圈「法拉第旋转器」按 E 或 F 通电开启 +45° 磁场：去程 0°→45°、回程再叠加 +45° 变成 90° 横偏振，回到 PBS 时自动 90° 拐向南墙点亮接收屏！",
		"1) 入口半波片 hwp_in 旋至 22.5°（把 0° 竖偏振转成 45° 斜偏振），pbs1 将 90° 横偏振送往北路、0° 竖偏振送往东路；\n2) 北路：半波片 hwp_n 旋至 45°（90°→0°）穿过固定 0° 门点亮北靶；\n3) 东路磁光回传：末端转镜 m_end 调至 270° 原路反弹 + 通电开启法拉第旋转器（去程 +45°、回程再 +45°=90°）→ 回到 pbs1 时 90° 横偏振自动拐向正南 → 南路滤片槽插「红滤片」点亮南墙红靶！",
		"1) 将半波片 hwp1 旋至 45°，把 0° 竖偏振 100% 无损翻转为 90° 横偏振（e 光）；\n2) 对准方解石晶体按 E 或 F 翻转为「向北偏移」，整束 e 光将在晶体内平行侧移 0.95m 绕过实心立柱，满光强命中东墙高能接收屏！",
		"【法拉第 + 方解石往返错轨奇观】\n1) 0° 竖偏振去程直穿方解石 calcite1（设为「向北偏移」）；\n2) 开启法拉第旋转器 faraday1 并将末端镜 m_end 调至 270° 原路反弹——回程叠加为 90° 横偏振后，再次进入方解石会自动向南侧移 0.95m 走出独立回波轨！\n3) 回波经转镜 m_ret（45°）折向正南 → 半波片 hwp_ret（22.5°）斜化 → PBS 分流为正南 0° 竖光与正西 90° 横光，穿过双门同时点亮两靶！",
		"【偏振圣殿 · 纯偏振双陷阱终极战】\n1) 破除陷阱一：对准入口偏振片 pol_in 按 F 关闭（若保持 45° 开启会损耗 50% 光强，导致西北高能靶 r1 光强不足而卡在 3/4！）——非偏振白光直入 pbs1 可无损 50/50 分流；\n2) 西北高能靶 r1：hwp_n 旋至 45°（90°→0°）无损穿过固定 0° 门点亮 r1；\n3) 破除陷阱二（东北高能靶 r2 无损合束）：将东路半波片 hwp_e 旋至 22.5° 并把方解石 calcite1 设为「向北偏移」：\n  · 北侧偏折轨（90° H）：经 m_top1（225°）→ m_top2（45°）射入 pbs3 并 100% 反射进 r2；\n  · 主轨直穿（0° V）：开启 faraday1（+45°）→ pbs2 反射的 90° H 经 hwp_ne（45°）翻为 0° V 后 100% 透射穿过 pbs3，两路正交光无损合束点亮高能靶 r2！\n4) 磁光回波双门分流：m_end 调至 270° 反弹 0° 竖光，回穿 faraday1 变为 45° 斜光，其 90° 分量在 calcite1 内向南侧移出轨 → m_ret（45°）折南 → hwp_s（22.5°）斜化 → pbs4 分流穿过南、西双门点亮 r3、r4！",
		# 32-35: Polarization Free Workshops
		"【高能合束腔 · 偏振无损能量回收】\n工程目标：东墙超高能核心靶需要 ≥0.90 光强，单束激光（0.50）或用 50/50 分光镜（fs_trap 是陷阱！）强行合束都能量不足！必须利用固定偏振合束器 pbs_core（西面进 0° 竖光、南面进 90° 横光）实现 100% 无损合束（0.50+0.50=1.00）！\n参考摆法：把南路 0° 竖光用 fm1/fm2 折向正东射入 pbs_core 西面；把北路 90° 横光跨过中庭经 fm3/fm4/fm5 从正南射入 pbs_core 南面，两束正交光无损汇合点燃超高能核心！",
		"【磁光雷达站 · 单口往返收发分离】\n工程目标：东侧深腔内置固定法拉第旋转器 + 末端镜，会将射入的 0° 竖光原路弹回为 90° 横偏振回波！南墙高能回波靶需 ≥0.45 光强且只放行 90° 横光。\n参考摆法：把便携 PBS fpbs1 放到 (-3.0, 0) 调 225°——一镜两用！去程把非偏振光 50/50 拆出北路（经便携半波片 fhwp1 设为 45° 过 0° 门点亮北参考靶）与东路雷达波；东路回波变为 90° 横偏振返回 fpbs1 后自动 100% 反射向南，经 fm1/fm2 导入南墙高能回波靶！",
		"【双折射错轨分拣 · 偏振无损复用穿缝】\n工程目标：西墙红、蓝激光初始均为 0° 竖偏振（各 0.50），必须全部穿过中墙唯一狭缝进入固定「向北偏移」方解石晶体，分别以 ≥0.45 满光强点亮东墙正中红靶（直通 o 光）与北偏 0.95m 蓝靶（侧移 e 光）！\n参考摆法：用便携半波片 fhwp1（45°）把蓝光无损翻转为 90° 横偏振，再把便携 PBS fpbs1 放 (-2.2, 0.0) 调 225°，将 0° 红光（西面透射）与 90° 蓝光（南面反射）100% 无损共轴合束穿缝——进入方解石后红蓝自动分道扬镳！",
		"【偏振自由圣殿 · 开阔大厅三源全能工程台（12件参考解）】\n全场无任何便携半波片与 50/50 分光镜！西墙三台激光器初始全为 0° 竖偏振（白光 0.50、黄光 0.50、蓝光 0.50），东北角「固定法拉第回波台」是全场唯一能将 0° 竖光无损转为 90° 横光的引擎！\n1) 整束白光磁光转化：让 0° 白光穿过 fpbs1 射入东北法拉第回波台，反弹成 90° 横偏振白光回到 fpbs1 后 100% 拐向正南；\n2) 三原色无损拆解：沿途经 fd1（反红透青）拆出 90° 红光送北墙 90° 偏振红靶 r_red_90（0.50），再经 fd2（反蓝透绿）拆出 90° 蓝光（向西）与 90° 绿光（向南）；\n3) 黄光拆解与双核无损合束：用 fd3（反红透绿）把 0° 黄光拆成 0° 红光（直击北墙 0° 偏振红靶 r_red_0，0.50）与 0° 绿光；最后用 fpbs2 无损合束 0°+90° 绿光（1.00 ≥ 0.90）击穿东侧绿核，用 fpbs3 无损合束 0°+90° 蓝光（1.00 ≥ 0.90）击穿南侧蓝核！",
		# 36-42: Wave Optics
		"【马赫-曾德尔干涉仪】\n对准北臂中央的蓝色「相位延迟片 phase1」按 E 或 F 切换至 180°（π 反相）：东出口立刻发生相消干涉彻底熄灭（1+1=0），全部 100% 能量瞬间涌向北出口相长叠加，点亮北墙高能靶！",
		"【弗雷涅尔-阿拉戈定律】\n两臂偏振相同时无论怎么切相位都只能亮 1/2。将北臂半波片 hwp1 旋至 45°（把北臂翻为 90° 横偏振，与南臂 0° 竖偏振正交）——正交偏振光无法干涉，相消效应瞬间瓦解，北、东双靶同时 50%/50% 点亮！",
		"【量子擦除器 · LIGO 暗纹锁定】\n先将上臂镜 m1 调至 45°、下臂镜 m2 调至 225° 闭合马赫-曾德尔干涉环路；北臂固定半波片标记了路径信息（90° H vs 0° V），导致北口暗纹靶被 50% 杂光干扰无法锁定。\n1) 对准北口前的偏振片 pol_erase 按 F 开启并旋至 45°（擦除路径信息，恢复干涉！）；\n2) 将相位延迟片 phase1 切回 0°（同相），北口立刻发生 100% 相消干涉陷入彻底黑暗，暗纹靶变绿锁定，同时东靶保持点亮！",
		"【双级级联干涉阵】\n1) 第一级干涉仪：将 phase1 切回 0°，熄灭北墙暗纹靶 r_dark_n 并将 100% 能量送入第二级；\n2) 第二级干涉仪：先将北臂半波片 hwp2 归零至 0°（消除正交偏振、恢复相干干涉），再将南臂 phase2 切至 180°（π 反相）——东口暗纹靶 r_dark_e 彻底消光锁定，100% 能量全涌向南墙高能靶 r_high！",
		"【法拉第磁光干涉仪】\n1) 先调准上下臂折光镜（m1 = 45°、m2 = 225°）闭合干涉仪；\n2) 下臂固定半波片(45°)已把光转为 90° H，上臂必须将半波片 hwp_u 旋至 22.5°（0°→45°）并开启法拉第旋转器 faraday1（+45°→90° H），使两臂偏振重合恢复 100% 相干！\n3) 将下臂 phase1 切回 0°，北墙暗纹靶彻底消光锁定，东墙高能靶满光强（0.50）点亮！",
		"【单双程法拉第 · 一器两用】\n陷阱：入口半波片 hwp_trap 初始为 22.5°，它虽能把去程 0° 转成 45° 点亮北墙 45° 高能靶，但半波片具有互易性——反射回程会抵消回 0° 竖光，导致西南 90° 靶彻底无光！\n破局：1) 将 hwp_trap 归零至 0° 并开启法拉第旋转器 faraday1（+45°）；2) 将 s_mid 调至 225°、末端镜 m_end 调至 270°——去程单次经过（0°→45°）满光强穿过北侧 45° 门点亮北靶（0.25）；回程再次经过法拉第叠加成 90° 横偏振（45°→90°），在 pbs1 处 100% 拐向正南点亮西南高能靶（0.125）！",
		"【波动圣殿 · 2×2 交叉干涉 × 马吕斯搭桥 × 单双程法拉第】\n全室融汇全部偏振与波动核心原理（共 5 靶：2 暗纹 + 3 高能，仅 9 个核心可调件）：\n1) 破除入口陷阱：按 F 关闭 pol_in（防止 50% 能量折损），让 0° 竖光与 90° 横光（经 m_in1=135°、m_in2=225°）共同进入中央 2×2 共享干涉仪；\n2) 双臂相干与交叉交换：上臂 hwp_u 调至 45°（匹配下臂固定 45° 半波片恢复 100% 相干）+ 开启 phase_u=180°（π 反相交叉路由）——北暗纹 r_n_dark 与中北暗纹 r_mid_dark 同时 0.00 消光锁定！\n3) 西走廊马吕斯定律三偏振搭桥：pbs_n 反射向西的 90° 横光被固定 0° 门彻底挡死——按 F 开启 pol_bridge 并旋至 45°（90°→45°→0°，I = 0.50×cos²45°×cos²45° = 0.125），破壁点亮西高能靶 r_nw_high！\n4) 东腔单双程法拉第收官：破除互易陷阱将 hwp_trap 归零至 0°，开启 faraday_e（+45°）并将末端镜 m_end 调至 270°——去程单次经过（0°→45°）点亮东北 45° 高能靶（0.25）；回程叠加为 90° 横偏振（45°→90°）回到 pbs_e 拐向正南点亮南墙 90° 高能靶（0.125）！",
		# 43-47: Expanded Wave Optics
		"【迈克尔逊干涉仪 · 双臂校准 × λ/4 往返相位叠加】\n1) 先校准迈克尔逊核心腔体：中央分光镜 s_m = 225°、北臂返射镜 m_n = 0°、东臂返射镜 m_e = 270°，让两束等臂回波重新汇合；\n2) 避开北臂 λ/2（往返 360°=0°）陷阱，开启东臂琥珀色 λ/4 相移片 qphase_e（单程 +90° → 往返正好 +180° π 反相！），南口暗纹靶 r_dark_s 瞬间消光锁定，100% 回波折向西北点亮高能靶 r_nw_high！",
		"【光学隔离器 · 单向防回波保护】\n1) 调准下游分束镜 s_mid = 225°（分一路向北）与末端返射镜 m_back = 270°（将强光原路打回激光腔）；\n2) 将互易陷阱半波片 hwp_decoy 归零至 0°，开启非互易法拉第旋转器 faraday_iso（+45°）：去程 45° 点亮北墙 45° 靶；回程再叠加 +45° 变成 90° H，被 pbs_iso 100% 拐向南墙 90° 吸收靶 r_iso_dump，彻底保护激光腔零回波！",
		"【双色独立干涉 · 红相长 × 蓝相消】\n1) 上臂双色拆合：将入口二向色镜 d_split 切红膜转至 225°（反红向北、透蓝向东），再将合束二向色镜 d_merge 切红膜转至 135° 重新合回上臂；同时将下臂折光镜 m_lo3 调至 225° 闭合 16.0m 等臂干涉环路；\n2) 开启红路相移片 phase_red（180°）、关闭蓝路相移片 phase_blue（0°）——同一块 50/50 分光镜同时实现红北蓝东 100% 无损分流！",
		"【迈克尔逊磁光擦除】\n1) 开启东臂法拉第旋转器 faraday_e（往返 +90°），使两臂回波正交破除干涉，先点亮西北回波靶 r_nw；\n2) 开启北臂 λ/4 相移片 qphase_n（往返 +180°），再按 F 开启南口偏振片 pol_erase 并旋至 45° 擦除路径信息——南口重现 100% 相消黑暗，暗纹靶 r_dark_s 锁定成功！",
		"【量子干涉圣殿 · 双翼终极战】\n· 北翼（量子擦除干涉仪）：将 phase_u 切回 0°，开启北口 pol_erase 并旋至 45°，熄灭 r_dark_u 并点亮 r_east_u；\n· 南翼（光学隔离器 × 迈克尔逊）：将 hwp_trap 归零至 0°，开启 faraday_iso（+45°），并开启东臂 λ/4 相移片 qphase_m（往返 +180°）——南口 r_dark_m 与回波警报 r_dark_back 双双 0.00 锁定，90° 回波全数倾泻入 r_iso_dump！",
		"【终极相干圣殿 · 严格等臂全机制总决战（6 靶：3 暗纹 + 3 偏振高能）】\n· 北翼（14.5m 三路等臂双色偏振干涉仪）：上臂固定 45° 半波片将红蓝双光转为 90° 横偏振！必须先将下臂 hwp_lo 旋至 45° 恢复两臂 100% 相干并彻底熄灭东侧 0° 暗纹靶 r_east_dark；再开启 phase_red（180°）并关闭 phase_blue（0°），让 90° 纯红光直击北靶 r_north_red_90、90° 纯蓝光经 pbs_e 拐入东北靶 r_ne_blue_90！\n· 南翼（光学隔离器 × 2.5m 等臂迈克尔逊）：识破北臂 180° 往返抵消陷阱与 hwp_trap 互易陷阱（将 hwp_trap 归零），开启 faraday_iso（+45°）与东臂 λ/4 相移片 qphase_m（往返 +180°）——南口 r_dark_m 与回波警报 r_dark_back 同时 0.00 锁定，90° 回波全数倾泻入 r_iso_dump！",
	]
	if index >= 0 and index < guides.size():
		return guides[index]
	return ""


static func get_principle_note(index: int) -> String:
	if index == 9:
		return "【原理说明 · 二向色分光镜 (Dichroic Splitter)】\n按颜色无损分流：按 F 切换滤膜（反红透青 / 反绿透品红 / 反蓝透黄 / 50/50 全波段），按 E/Q 旋转角度。"
	elif index == 12:
		return "【原理说明 · 色散三棱镜 (Dispersive Prism)】\n白光穿过三棱镜会按波长展开为红（偏折最小 15°）、绿（30°）、蓝（偏折最大 45°）。按 F 翻转偏折方向，按 E/Q 微调偏角！"
	elif (index >= 16 and index <= 18) or (index >= 31 and index <= 34):
		return "【自由工坊 · 可搬运 + 无级旋转 + 极简挑战】\n· 左键 / G：拿起或放下便携三脚架（搬运时实时追踪光路！）\n· 长按 E / Q（或右键 / 滚轮）：自由无级旋转（+Shift 5 倍精调）\n· F：翻转三棱镜 / 换二向色膜 / 调半波片与偏振轴 / 切换相移片 0°↔180°\n· X：放弃/收起当前便携元件挑战更少件数（Esc 可复制/导入分享码！）"
	elif index == 21:
		return "【原理说明 · 偏振分光棱镜 (PBS)】\n0° 竖偏振直穿透射，90° 横偏振 90° 反射；45° 斜偏振会被 50/50 拆成正交两路！注意透射出的纯 0° 竖光需再次斜化才能被下一块 PBS 分流。"
	elif index == 26:
		return "【原理说明 · 法拉第旋转器 (非互易磁光效应)】\n普通半波片是可逆的：光原路往返会互相抵消（0°→45°→0°）。\n法拉第旋转器在磁场下具有单向非互易性：去程转 +45°，反射回程再同向叠加 +45°（0°→45°→90°），让回波在 PBS 处自动拐入侧路！"
	elif index == 28:
		return "【原理说明 · 方解石双折射晶体 (Calcite)】\n0° 竖偏振（寻常光 o 光）直穿晶体；90° 横偏振（非常光 e 光）在晶体内横向侧移 0.95m 后平行射出。按 E/F 翻转偏移方向，配合半波片即可遥控整束光平行绕障！"
	elif index == 35:
		return "【波动光学 Ⅰ · 马赫-曾德尔干涉仪 (MZI)】\n光具有相位（波峰/波谷）：两束光汇合时，同相叠加变 100% 极亮，反相叠加直接互相抵消成 0% 黑暗！按 E/F 切换北臂相位延迟片（0° ↔ 180° π 反相），感受用相位直接切换整束光路的魔力！"
	elif index == 36:
		return "【波动光学 Ⅱ · 正交偏振不干涉 (弗雷涅尔-阿拉戈定律)】\n同偏振的两臂必定发生 100%/0% 干涉，永远只能亮一侧靶！若让两臂偏振互相垂直（0° 竖 vs 90° 横），干涉现象会彻底消失，能量恢复 50%/50% 同时点亮双靶！"
	elif index == 37:
		return "【波动光学 Ⅲ · 量子擦除器 (Quantum Eraser)】\n北墙深紫环为「暗纹消光靶」：只有彻底无光（0% 相消干涉）才会变绿锁定！北臂固定半波片破坏了干涉，需在出口处插入 45° 斜偏振片擦除路径差异，再配合相位片让北口重现彻底黑暗！"
	elif index == 42:
		return "【波动光学 Ⅳ · 迈克尔逊干涉仪与 λ/4 相移片】\n光束在迈克尔逊臂中往返穿过元件两次：普通 180° (λ/2) 相移片往返叠加为 360°=0° 会自我抵消；唯有琥珀色 λ/4 (90°) 相移片往返叠加成 180° π 反相，才能翻转明暗出口！"
	elif index == 43:
		return "【波动光学 Ⅴ · 光学隔离器 (Optical Isolator)】\n结合 PBS 与非互易法拉第旋转器（去程 +45°、回程再 +45°=90°），让反射回波自动拐入侧向吸收靶，彻底隔绝回波倒灌入激光源保护暗纹传感器！"
	return ""
