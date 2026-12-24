extends Node3D
## Standalone Portal-style Optical Reflection Test Chambers (01-04).
## Zero dependency on the main game project — pure playability prototype.

const Solver = preload("res://scripts/dlc_optics_solver.gd")
const OpticsUI = preload("res://scripts/dlc_optics_ui.gd")
const OpticsAudio = preload("res://scripts/dlc_optics_audio.gd")
const OpticsCoop = preload("res://scripts/dlc_optics_coop.gd")
const OpticsLeaderboard = preload("res://scripts/dlc_optics_leaderboard.gd")
const CoopChambers = preload("res://scripts/chambers/chambers_coop.gd")
const TestChambers = preload("res://scripts/chambers/chambers_test.gd")
const Catalog = preload("res://scripts/dlc_optics_catalog.gd")
const HubAtrium = preload("res://scripts/chambers/hub_atrium.gd")

const BEAM_COLOR := Color(0.62, 0.93, 1.0)
const SOLVED_GREEN := Color(0.28, 1.0, 0.46)
const IDLE_AMBER := Color(0.95, 0.56, 0.18)
const WARN_ORANGE := Color(1.0, 0.44, 0.14)
const OPTIC_Y := 1.20
const SOLVE_HOLD_SEC := 0.45

const CHAMBER_TITLES: Array[String] = Catalog.CHAMBER_TITLES

const DICHROIC_CYCLE: Array[String] = ["all", "red", "green", "blue"]
const DICHROIC_NAMES := {
	"all": "50/50 全波段",
	"red": "反红透青",
	"green": "反绿透品红",
	"blue": "反蓝透黄",
}

const FILTER_CYCLE: Array[String] = ["clear", "red", "green", "blue"]
const FILTER_MASKS := {
	"clear": Vector3(1.0, 1.0, 1.0),
	"red": Vector3(1.0, 0.0, 0.0),
	"green": Vector3(0.0, 1.0, 0.0),
	"blue": Vector3(0.0, 0.0, 1.0),
}
const FILTER_NAMES := {
	"clear": "空槽",
	"red": "红滤片",
	"green": "绿滤片",
	"blue": "蓝滤片",
}

@onready var player: CharacterBody3D = $Player

var ui: CanvasLayer
var chamber_root: Node3D
var beam_root: Node3D

var current_chamber := 0
var chamber_solved := false
var all_receivers_satisfied := false
var solve_hold_timer := 0.0
var advancing := false
var trace_dirty := true
var retrace_frames := 0

var emitters: Array[Dictionary] = []
var surfaces: Array = []
var controls: Dictionary = {}
var info_labels: Dictionary = {}
var receivers: Dictionary = {}
var show_element_info := false
var exit_door: Node3D = null
var exit_door_open_pos := Vector3.ZERO
var exit_door_x := 0.0
var exit_lamp_mat: StandardMaterial3D = null
var extra_exit_doors: Array[Dictionary] = []
var coop_glass_wall: Node3D = null
var carried_id := ""
var coherent_mode := false
var top_down_mode := false
var top_camera: Camera3D = null
var ceiling_mesh: Node3D = null
var ambient_dust_mmi: MultiMeshInstance3D = null
var ambient_dust_data: Array[Dictionary] = []
var ambient_dust_bounds := Vector3(14.0, 3.6, 10.0)
var ambient_dust_time := 0.0
var _crosshair_tick := 0
var _dust_tick := 0
var room_half_w := 8.0
var room_half_d := 6.0
var top_drag_id := ""
var top_hover_id := ""
var top_selected_id := ""
var mobile_fine_mode := false
var top_hover_ring: MeshInstance3D = null
var last_segments: Array = []
var last_hit_receivers: Dictionary = {}
var last_hit_surfaces: Dictionary = {}
var last_used_portable := 0
var used_demo_this_run := false
var undo_stack: Array[Dictionary] = []
const MAX_UNDO_STEPS := 40
var _last_rot_undo_ms := -10000
var _last_rot_undo_id := ""
var records: Dictionary = {}
const RECORDS_PATH := "user://optics_records.json"
const SETTINGS_PATH := "user://optics_settings.json"
var audio: OpticsAudio = null
var coop: OpticsCoop = null
var leaderboard: OpticsLeaderboard = null
var coop_chamber_mode := false
var current_coop_chamber := 0
var coop_hub_records: Dictionary = {}
var settings: Dictionary = {
	"sensitivity": 1.0,
	"rot_speed": 48.0,
	"shift_mult": 0.20,
	"fov": 75.0,
	"head_bob": true,
	"volume": 0.75,
	"ambient_vol": 0.45,
	"muted": false,
	"music_track": "custom_seq",
	"fullscreen": false,
	"resolution_idx": 1,
	"render_scale_idx": 3,
	"quality": "high",
	"glow": true,
	"glow_intensity": 0.65,
	"shadows": true,
	"shadow_quality": "medium",
	"ceiling_lights": true,
	"reflections": true,
	"lite_geometry": false,
	"touch_mode": "auto",
	"msaa": 1,
	"floor_grid_tex": true,
	"wall_style": "arch",
	"baffle_style": "panel",
	"fog": true,
	"ambient_dust": true,
	"tonemap": 2,
}
var tex_wall_styles: Dictionary = {}
var tex_baffle_styles: Dictionary = {}
var tex_floor_grid: ImageTexture = null
var dado_nodes: Array[Node3D] = []
var prev_satisfied_receivers: Dictionary = {}
var initial_retrace_done := false
var hub_mode := false
var sandbox_mode := false
var sandbox_playtest := false
var custom_playtest_mode := false
var sandbox_editor_snapshot := ""
var sandbox_level_id := "custom_level_01"
var sandbox_level_title := "自定义光学测试室"
var sandbox_level_note := ""
var sandbox_level_sol_text := ""
var sandbox_level_solution: Dictionary = {}
var sandbox_level_verified := false
var sandbox_cursor_unlocked := false
var sandbox_selected_id := ""
var sandbox_seq := 0
var sandbox_room_w := 16.0
var sandbox_room_d := 12.0
var sandbox_room_h := 3.8
var sandbox_door_x := -4.5
var test_chamber_mode := false
var current_test_chamber := 0
var hub_aurora_active := false
var hub_aurora_time := 0.0
var hub_aurora_mats: Array[StandardMaterial3D] = []
var hub_portal_doors: Dictionary = {}
var hub_portal_lamps: Dictionary = {}
var hub_portal_veils: Dictionary = {}
var hub_quote_idx := 0
var hub_mood_idx := 0
var hub_mood_label: Label3D = null
var hub_chime_mats: Array[StandardMaterial3D] = []
var hub_chime_nodes: Array[Node3D] = []
var hub_chime_seq: Array[int] = []
var hub_duck_node: Node3D = null
var hub_duck_idx := 0
var hub_duck_tween: Tween = null
var hub_stats_idx := 0
var hub_stats_label: Label3D = null
var hub_mirror_vp: SubViewport = null
var hub_mirror_cam: Camera3D = null
var hub_mirror_center := Vector3.ZERO
var hub_mirror_size := Vector2(1.80, 2.36)
var hub_mirror_label: Label3D = null

var beam_pool: Array[MeshInstance3D] = []
var core_pool: Array[MeshInstance3D] = []
var spot_pool: Array[MeshInstance3D] = []

var mat_wall: StandardMaterial3D
var mat_dado: StandardMaterial3D
var mat_floor: StandardMaterial3D
var mat_ceiling: StandardMaterial3D
var mat_iron: StandardMaterial3D
var mat_brass: StandardMaterial3D
var mat_enamel: StandardMaterial3D
var mat_mirror_face: StandardMaterial3D
var mat_splitter_glass: StandardMaterial3D
var mat_convex_glass: StandardMaterial3D
var mat_concave_glass: StandardMaterial3D
var mat_prism_glass: StandardMaterial3D
var mat_glass_obs: StandardMaterial3D
var mat_door: StandardMaterial3D
var mat_baffle: StandardMaterial3D


func _ready() -> void:
	_init_materials()
	beam_root = Node3D.new()
	beam_root.name = "BeamPool"
	add_child(beam_root)
	_build_beam_pool()

	audio = OpticsAudio.new()
	add_child(audio)

	coop = OpticsCoop.new()
	add_child(coop)
	coop.setup(self)

	leaderboard = OpticsLeaderboard.new()
	add_child(leaderboard)

	ui = OpticsUI.new()
	add_child(ui)
	var par_map: Dictionary = {}
	for i in CHAMBER_TITLES.size():
		par_map[i] = Catalog.get_solution_data(i).size()
	ui.configure(player, CHAMBER_TITLES, par_map)
	ui.chamber_selected.connect(_load_chamber)
	ui.chamber_reset_requested.connect(_reset_chamber)
	ui.undo_requested.connect(_on_undo_requested)
	ui.solution_demo_requested.connect(_apply_current_solution)
	ui.element_info_toggled.connect(_on_element_info_toggled)
	ui.share_export_requested.connect(_on_share_export)
	ui.share_import_requested.connect(_on_share_import)
	ui.load_best_requested.connect(_on_load_best)
	ui.restore_stowed_requested.connect(_on_restore_stowed)
	ui.settings_changed.connect(_on_settings_changed)
	ui.music_rescan_requested.connect(_on_music_rescan)
	ui.ui_clicked.connect(func() -> void: audio.play("ui", 0.03))
	ui.title_continue_requested.connect(_on_title_continue)
	ui.title_hub_requested.connect(_on_title_hub)
	ui.hub_requested.connect(_load_hub)
	ui.sandbox_requested.connect(func() -> void: _load_sandbox(true))
	ui.sandbox_spawn_requested.connect(func(kind: String) -> void: _sandbox_spawn(kind))
	ui.sandbox_playtest_toggled.connect(_sandbox_toggle_playtest)
	ui.sandbox_coherent_toggled.connect(_sandbox_toggle_coherent)
	ui.sandbox_clear_requested.connect(func() -> void: _load_sandbox(false))
	ui.local_level_save_requested.connect(_on_local_level_save)
	ui.local_level_load_requested.connect(_on_local_level_load)
	ui.local_levels_refresh_requested.connect(_push_local_levels_to_ui)
	ui.sandbox_prop_changed.connect(_on_sandbox_prop_changed)
	ui.sandbox_duplicate_requested.connect(_on_sandbox_duplicate)
	ui.sandbox_delete_requested.connect(_on_sandbox_delete)
	ui.sandbox_cursor_toggled.connect(_on_sandbox_cursor_toggled)
	ui.sandbox_room_changed.connect(_on_sandbox_room_changed)
	ui.test_chamber_selected.connect(_load_test_chamber)
	ui.coop_host_requested.connect(func(port: int) -> void:
		var msg := coop.host_game(port)
		ui.set_coop_status(coop.is_coop_active, coop.is_host, msg, coop.get_local_lan_ip())
	)
	ui.coop_join_requested.connect(func(ip: String, port: int) -> void:
		var msg := coop.join_game(ip, port)
		ui.set_coop_status(coop.is_coop_active, coop.is_host, msg, coop.get_local_lan_ip())
	)
	ui.coop_disconnect_requested.connect(func() -> void:
		coop.disconnect_coop()
	)
	ui.coop_chamber_selected.connect(func(cidx: int) -> void:
		_load_coop_chamber(cidx)
	)
	ui.coop_skin_selected.connect(func(skin_id: String) -> void:
		settings["coop_skin"] = skin_id
		_save_settings()
		coop.set_local_skin(skin_id)
		_refresh_hub_mirror_label()
		ui.show_solved_banner("★ 已切换联机研究员皮肤并同步给搭档！")
	)
	ui.leaderboard_open_requested.connect(func() -> void: open_global_leaderboard(-1))
	ui.leaderboard_chamber_selected.connect(func(widx: int) -> void: open_global_leaderboard(widx))
	ui.leaderboard_refresh_requested.connect(func(widx: int) -> void: _fetch_leaderboard_for(widx))
	ui.leaderboard_submit_requested.connect(_on_leaderboard_manual_submit)
	ui.leaderboard_profile_changed.connect(func(pname: String, api: String) -> void:
		if leaderboard != null:
			leaderboard.set_player_name(pname)
			leaderboard.set_api_url(api)
			ui.show_solved_banner("★ 已保存全服榜单配置：%s" % leaderboard.get_backend_mode_label())
			open_global_leaderboard(ui.lb_current_idx)
	)
	ui.leaderboard_load_code_requested.connect(func(code_s: String) -> void:
		var msg := import_share_code(code_s)
		ui.show_solved_banner(msg)
	)
	ui.touch_action_pressed.connect(_on_touch_action)
	leaderboard.leaderboard_updated.connect(func(cid: String, board: Dictionary) -> void:
		if ui.leaderboard_panel.visible and Catalog.get_chamber_id(ui.lb_current_idx) == cid:
			ui.update_leaderboard_board(board)
		_update_challenge_hud()
	)
	leaderboard.submit_finished.connect(func(_cid: String, _ok: bool, msg: String) -> void:
		if not msg.is_empty():
			ui.show_solved_banner(msg)
	)
	leaderboard.cloud_storage_loaded.connect(_on_bilitoy_cloud_loaded)
	coop.status_changed.connect(func(active: bool, is_h: bool, txt: String) -> void:
		ui.set_coop_status(active, is_h, txt, coop.get_local_lan_ip())
	)
	ui.set_coop_status(false, false, "单人模式（未联机）", coop.get_local_lan_ip())
	ui.set_music_choices(audio.get_music_choices())
	_load_records()
	if leaderboard != null:
		leaderboard.request_cloud_load()
	_load_settings()
	_apply_settings()
	coop.set_local_skin(String(settings.get("coop_skin", "amber")))
	_push_progress_to_ui()

	player.station_used.connect(_on_station_forward)
	player.target_changed.connect(_on_target_changed)
	if player.has_signal("footstep"):
		player.footstep.connect(func() -> void:
			if audio != null and not top_down_mode and not ui.menu_open:
				audio.play("step", 0.09)
		)

	top_camera = Camera3D.new()
	top_camera.name = "TopDownCamera"
	top_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	top_camera.fov = 52.0
	top_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	top_camera.position = Vector3(0.0, 15.5, 0.0)
	add_child(top_camera)

	top_hover_ring = MeshInstance3D.new()
	var htorus := TorusMesh.new()
	htorus.inner_radius = 0.44
	htorus.outer_radius = 0.50
	top_hover_ring.mesh = htorus
	var hmat := StandardMaterial3D.new()
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.albedo_color = Color("#ffcf4a")
	top_hover_ring.material_override = hmat
	top_hover_ring.hide()
	add_child(top_hover_ring)

	var saved_id := String(records.get("last_chamber_id", ""))
	var start_idx := clampi(Catalog.find_chamber_index(saved_id) if not saved_id.is_empty() else 0, 0, CHAMBER_TITLES.size() - 1)
	var has_resume := (not saved_id.is_empty() and start_idx > 0) or (records.get("completed", {}) as Dictionary).size() > 0
	current_chamber = start_idx
	_load_hub()
	ui.show_title_screen(has_resume)
	_prewarm_core_shaders()


func _physics_process(delta: float) -> void:
	if top_down_mode:
		_process_top_down(delta)
	else:
		_process_portable_controls(delta)
		_crosshair_tick = (_crosshair_tick + 1) % 3
		if _crosshair_tick == 0 or trace_dirty or not carried_id.is_empty():
			_inspect_first_person_crosshair()
	if trace_dirty or retrace_frames > 0:
		_retrace()
		trace_dirty = false
		if retrace_frames > 0:
			retrace_frames -= 1
	if is_instance_valid(ambient_dust_mmi) and not ui.menu_open and not ui.title_open:
		_dust_tick = (_dust_tick + 1) % 2
		if _dust_tick == 0:
			_update_ambient_dust(delta * 2.0)
	if hub_mode:
		_update_hub_mirror()
		# Check all 3 Hub Meta-Puzzle Gate Locks (hub_lock_1..3 -> Portals 1..3)!
		for ci in range(1, 4):
			var lkey := "hub_lock_%d" % ci
			if last_hit_receivers.has(lkey) and bool(last_hit_receivers[lkey].get("satisfied", false)):
				if hub_portal_doors.has(ci) and not bool(hub_portal_doors[ci].get("open", false)):
					_unlock_hub_portal(ci)
		if all_receivers_satisfied and not hub_aurora_active:
			hub_aurora_active = true
			if audio != null:
				audio.play("solved", 0.0)
			ui.show_solved_banner("★ 大厅四锁全开！中央光学极光模式已彻底唤醒！")
		if hub_aurora_active:
			hub_aurora_time += delta
			for i in hub_aurora_mats.size():
				var c_aur := Color.from_hsv(fposmod(hub_aurora_time * 0.14 + float(i) * 0.22, 1.0), 0.78, 1.0)
				hub_aurora_mats[i].albedo_color = c_aur
				hub_aurora_mats[i].emission = c_aur
				hub_aurora_mats[i].emission_energy_multiplier = 1.55
	elif not chamber_solved:
		if (not sandbox_mode or (sandbox_playtest and not receivers.is_empty())) and (not custom_playtest_mode or not receivers.is_empty()) and all_receivers_satisfied and not _any_control_moving():
			solve_hold_timer += delta
			if solve_hold_timer >= SOLVE_HOLD_SEC:
				_unlock_chamber()
		else:
			solve_hold_timer = 0.0


func _apply_hub_mirror_quality() -> void:
	if not is_instance_valid(hub_mirror_vp):
		return
	hub_mirror_vp.positional_shadow_atlas_size = 0
	var mq := String(settings.get("mirror_quality", "medium" if OS.has_feature("web") else "high"))
	if mq == "off":
		hub_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif mq == "medium":
		hub_mirror_vp.size = Vector2i(640, 840)
		hub_mirror_vp.msaa_3d = Viewport.MSAA_DISABLED
	else:
		hub_mirror_vp.size = Vector2i(1024, 1344)
		hub_mirror_vp.msaa_3d = Viewport.MSAA_2X


func _update_hub_mirror() -> void:
	if not is_instance_valid(hub_mirror_vp) or not is_instance_valid(hub_mirror_cam) or player == null or player.camera == null:
		return
	if ui.menu_open or ui.title_open or top_down_mode or String(settings.get("mirror_quality", "medium" if OS.has_feature("web") else "high")) == "off":
		if hub_mirror_vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			hub_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	var p_cam: Vector3 = player.camera.global_position
	var d: float = hub_mirror_center.z - p_cam.z
	var to_mirror: Vector3 = (hub_mirror_center - p_cam)
	var dist: float = to_mirror.length()
	var cam_fwd: Vector3 = (-player.camera.global_transform.basis.z).normalized()
	var facing_mirror: bool = dist < 0.8 or (dist < 10.5 and cam_fwd.dot(to_mirror / maxf(dist, 0.001)) > 0.12)
	if d > 0.06 and facing_mirror:
		if hub_mirror_vp.render_target_update_mode != SubViewport.UPDATE_ALWAYS:
			hub_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var eye := Vector3(p_cam.x, p_cam.y, 2.0 * hub_mirror_center.z - p_cam.z)
		hub_mirror_cam.global_transform = Transform3D(Basis.IDENTITY, eye)
		var off := Vector2(hub_mirror_center.x - eye.x, hub_mirror_center.y - eye.y)
		hub_mirror_cam.set_frustum(hub_mirror_size.y, off, maxf(d, 0.05), 36.0)
	else:
		if hub_mirror_vp.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			hub_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _skin_display_name(skin_id: String) -> String:
	for entry in DlcOpticsCoop.SKIN_CATALOG:
		if String(entry.get("id", "")) == skin_id:
			return String(entry.get("label", skin_id))
	return skin_id


func _refresh_hub_mirror_label() -> void:
	if not is_instance_valid(hub_mirror_label):
		return
	var cur_skin: String = String(settings.get("coop_skin", "amber"))
	var sname: String = _skin_display_name(cur_skin)
	hub_mirror_label.text = "当前造型：%s  |  [E / 左键] 试穿换装  ·  [G/Y/N] 表情" % sname


func _any_control_moving() -> bool:
	if not carried_id.is_empty() or not top_drag_id.is_empty():
		return true
	for ctrl in controls.values():
		var tw: Tween = ctrl.get("tween")
		if tw != null and tw.is_running():
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if ui.menu_open:
		return
	var foc := get_viewport().gui_get_focus_owner()
	if foc is LineEdit:
		return

	# Top-down Blueprint Camera toggle (default Tab, customizable!)
	if event.is_action_pressed("topdown_toggle"):
		_set_top_down_mode(not top_down_mode)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F5 and (sandbox_mode or custom_playtest_mode):
		_sandbox_toggle_playtest()
		get_viewport().set_input_as_handled()
		return

	# Co-op Ping (T) & Emotes (Y / N / J, plus pickup/wave when not interacting with a portable stand) work in BOTH FPS & Top-Down!
	if event is InputEventKey and event.pressed and not event.echo and coop != null:
		var kc: int = event.physical_keycode
		if kc == KEY_T and (coop.is_coop_active or coop_chamber_mode):
			var ppos: Vector3
			if top_down_mode:
				ppos = _top_down_world_pos()
			else:
				var cam: Camera3D = player.camera
				ppos = player.global_position + (-cam.global_transform.basis.z) * 2.5
			ppos.y = 0.0
			coop.send_ping(ppos)
			get_viewport().set_input_as_handled()
			return
		elif kc == KEY_Y:
			coop.send_emote("celebrate")
			get_viewport().set_input_as_handled()
			return
		elif kc == KEY_N:
			coop.send_emote("think")
			get_viewport().set_input_as_handled()
			return
		elif kc == KEY_J:
			coop.send_emote("highfive")
			get_viewport().set_input_as_handled()
			return
		elif event.is_action_pressed("pickup") and (top_down_mode or (carried_id.is_empty() and (player.target == null or not controls.has(player.target.station_id) or not bool(controls[player.target.station_id].get("free", false))))):
			coop.send_emote("wave")
			get_viewport().set_input_as_handled()
			return

	if top_down_mode:
		_handle_top_down_input(event)
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	# Left click or pickup key (default G) picks up / drops portable free stands
	var toggle_carry := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		toggle_carry = true
	elif event.is_action_pressed("pickup"):
		toggle_carry = true
	if toggle_carry:
		if not carried_id.is_empty():
			_drop_portable()
			get_viewport().set_input_as_handled()
			return
		elif player.target != null and player.target.station_id.begins_with("hub_"):
			_handle_hub_interact(player.target.station_id)
			get_viewport().set_input_as_handled()
			return
		elif player.target != null and controls.has(player.target.station_id) and bool(controls[player.target.station_id].get("free", false)):
			_pickup_portable(player.target.station_id)
			get_viewport().set_input_as_handled()
			return

	# Mouse wheel fine/coarse rotation on carried or aimed portable stand
	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		var fid := _active_free_id()
		if not fid.is_empty():
			var sign_dir := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
			var smult := clampf(float(settings.get("shift_mult", 0.20)), 0.05, 0.50)
			var step_deg := 3.0 * smult if Input.is_key_pressed(KEY_SHIFT) else 3.0
			_rotate_free_control(fid, sign_dir * step_deg)
			get_viewport().set_input_as_handled()
			return

	# Mode switch key (default F) works on carried stand too (e.g. flip carried prism / swap dichroic coat)
	if event.is_action_pressed("mode_switch"):
		var fid: String = carried_id if not carried_id.is_empty() else (player.target.station_id if player.target != null else "")
		if not fid.is_empty():
			get_viewport().set_input_as_handled()
			_cycle_dichroic_coat(fid)
			return

	# T key drops a 3D Co-op Ping Beacon at crosshair/feet!
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		if coop != null and (coop.is_coop_active or coop_chamber_mode):
			var cam: Camera3D = player.camera
			var ppos: Vector3 = player.global_position + (-cam.global_transform.basis.z) * 2.5
			ppos.y = 0.0
			coop.send_ping(ppos)
			get_viewport().set_input_as_handled()
			return

	# Stow/delete key (default X) stows/retires a portable stand for minimalist fewer-element challenges!
	if event.is_action_pressed("stow_item"):
		var fid := _active_free_id()
		if not fid.is_empty():
			get_viewport().set_input_as_handled()
			_stow_portable(fid)
			return

	if player.target == null:
		return
	# Skip discrete Q/RMB click if aiming at a free-rotate stand (handled continuously in _physics_process)
	if controls.has(player.target.station_id) and bool(controls[player.target.station_id].get("free", false)):
		return
	var reverse := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		reverse = true
	elif event.is_action_pressed("rotate_ccw"):
		reverse = true
	if reverse:
		get_viewport().set_input_as_handled()
		_adjust_control(player.target.station_id, -1)


func _on_station_forward(station: SiteInteractable) -> void:
	if station.station_id.begins_with("hub_"):
		_handle_hub_interact(station.station_id)
		return
	if controls.has(station.station_id) and bool(controls[station.station_id].get("free", false)):
		return
	_adjust_control(station.station_id, 1)


func _handle_hub_interact(sid: String) -> void:
	if sid.begins_with("hub_ch_"):
		var ci := int(sid.substr(7))
		if hub_portal_doors.has(ci) and not bool(hub_portal_doors[ci].get("open", false)):
			if audio != null:
				audio.play("ui", 0.02)
			var info: Dictionary = hub_portal_doors[ci]
			ui.show_solved_banner("🔒【%s】尚未解锁：%s" % [String(info["title"]), String(info["lock_hint"])])
			return
		if audio != null:
			audio.play("ui", 0.03)
		ui.open_chapter_level_select(ci)
	elif sid == "hub_sandbox":
		if audio != null:
			audio.play("ui", 0.03)
		_load_sandbox(true)
	elif sid == "hub_coop":
		if audio != null:
			audio.play("ui", 0.03)
		ui.open_coop_panel()
	elif sid == "hub_trophy":
		if audio != null:
			audio.play("lock", 0.03)
		var master_cnt := 0
		for widx in [16, 17, 18, 31, 32, 33, 34]:
			var rec := get_chamber_record(widx)
			if rec.has("best_used") and int(rec["best_used"]) < Catalog.get_solution_data(widx).size():
				master_cnt += 1
		ui.show_solved_banner("★ 实验室档案：已通关 %d / %d 间测试室  |  自由工坊极简大师勋章：%d / 7" % [get_completed_campaign_count(), CHAMBER_TITLES.size(), master_cnt])
		open_global_leaderboard(-1)
	elif sid == "hub_maxwell":
		if audio != null:
			audio.play("ui", 0.04)
		var quotes := [
			"「要有光。」—— 麦克斯韦写下方程组的那天，光速 c = 1/√(μ₀ε₀) 自动浮现。",
			"「正交偏振光永不干涉」—— 除非你用 45° 偏振片擦除路径信息（量子擦除器）。",
			"「半波片往返会抵消，法拉第往返会叠加」—— 打破时间反演对称性的磁光奇迹。",
			"【开发者彩蛋】试试把大厅中央三棱镜翻转为向北偏折并调至 -30° 偏角，绿光直击共鸣晶屏即可唤醒极光天花板！",
		]
		ui.show_solved_banner(quotes[hub_quote_idx % quotes.size()])
		hub_quote_idx += 1
	elif sid == "hub_mood_lamp":
		if coop != null and coop.is_coop_active:
			coop.broadcast_hub_toy(sid)
		hub_mood_idx = (hub_mood_idx + 1) % 5
		var mood_names: Array[String] = ["冷青洁净室", "暖金黄昏", "量子深紫", "翠绿极光", "彩虹循环极光"]
		var mood_cols: Array[Color] = [
			Color("#46e0ff"),
			Color("#ffb852"),
			Color("#b266ff"),
			Color("#4dff9a"),
			Color("#ff66c4"),
		]
		var mood_name: String = mood_names[hub_mood_idx]
		if hub_mood_idx == 4:
			hub_aurora_active = true
		else:
			hub_aurora_active = false
			var mc: Color = mood_cols[hub_mood_idx]
			for amat in hub_aurora_mats:
				if amat != null:
					amat.albedo_color = mc
					amat.emission = mc
					amat.emission_energy_multiplier = 1.25
		if is_instance_valid(hub_mood_label):
			hub_mood_label.text = "当前模式：%s" % mood_name
			hub_mood_label.modulate = mood_cols[hub_mood_idx]
		if audio != null:
			audio.play("switch", 0.03)
		ui.show_solved_banner("✦ 大厅氛围灯已切换为【%s】模式！" % mood_name)
	elif sid.begins_with("hub_chime_"):
		if coop != null and coop.is_coop_active:
			coop.broadcast_hub_toy(sid)
		var idx: int = int(sid.substr(10))
		if idx >= 0 and idx < 4:
			var pitches: Array[float] = [1.0, 1.25, 1.5, 2.0]
			var p_scale: float = pitches[idx]
			if audio != null and not audio.muted and audio.volume_linear > 0.005 and audio.clips.has("lock") and audio.players.size() > 0:
				var pl: AudioStreamPlayer = audio.players[audio.next_player]
				audio.next_player = (audio.next_player + 1) % audio.players.size()
				pl.stream = audio.clips["lock"]
				pl.pitch_scale = p_scale
				pl.play()
			if idx < hub_chime_mats.size() and hub_chime_mats[idx] != null:
				var cmat: StandardMaterial3D = hub_chime_mats[idx]
				cmat.emission_energy_multiplier = 3.2
				var tw_c := create_tween()
				tw_c.tween_property(cmat, "emission_energy_multiplier", 1.15, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			if idx < hub_chime_nodes.size() and is_instance_valid(hub_chime_nodes[idx]):
				var cnode: Node3D = hub_chime_nodes[idx]
				cnode.scale = Vector3(1.16, 1.12, 1.16)
				var tw_s := create_tween()
				tw_s.tween_property(cnode, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			hub_chime_seq.append(idx)
			if hub_chime_seq.size() > 4:
				hub_chime_seq.pop_front()
			if hub_chime_seq.size() == 4 and hub_chime_seq[0] == 0 and hub_chime_seq[1] == 1 and hub_chime_seq[2] == 2 and hub_chime_seq[3] == 3:
				hub_chime_seq.clear()
				if audio != null:
					audio.play("solved", 0.0)
				for k in range(hub_chime_mats.size()):
					if hub_chime_mats[k] != null:
						hub_chime_mats[k].emission_energy_multiplier = 3.4
						var tw_all := create_tween()
						tw_all.tween_property(hub_chime_mats[k], "emission_energy_multiplier", 1.15, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				ui.show_solved_banner("♪ 【谐振和弦彩蛋！】C5 → E5 → G5 → C6 完美共鸣！石英音叉为你奏响大厅庆贺和弦！")
	elif sid == "hub_duck":
		if coop != null and coop.is_coop_active:
			coop.broadcast_hub_toy(sid)
		if audio != null and not audio.muted and audio.volume_linear > 0.005 and audio.clips.has("pickup") and audio.players.size() > 0:
			var pl_d: AudioStreamPlayer = audio.players[audio.next_player]
			audio.next_player = (audio.next_player + 1) % audio.players.size()
			pl_d.stream = audio.clips["pickup"]
			pl_d.pitch_scale = 2.05 + randf_range(-0.10, 0.14)
			pl_d.play()
		if is_instance_valid(hub_duck_node):
			if hub_duck_tween != null and hub_duck_tween.is_running():
				hub_duck_tween.kill()
			hub_duck_node.position.y = 0.82
			hub_duck_node.rotation_degrees.y = 0.0
			hub_duck_node.scale = Vector3(1.18, 0.82, 1.18)
			hub_duck_tween = create_tween()
			hub_duck_tween.set_parallel(true)
			hub_duck_tween.tween_property(hub_duck_node, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			hub_duck_tween.tween_property(hub_duck_node, "rotation_degrees:y", 360.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			hub_duck_tween.tween_property(hub_duck_node, "position:y", 1.10, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			hub_duck_tween.tween_property(hub_duck_node, "position:y", 0.82, 0.26).set_delay(0.16).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		var duck_jokes: Array[String] = [
			"嘎！「只要向我完整解释一遍你的光路，90% 的偏振角算错都会自己现形。」—— 小黄鸭调试法",
			"嘎！「激光又没打中接收屏？按 [Tab] 开俯视蓝图，顺便检查半波片是不是转了 45° 而不是 22.5°！」",
			"嘎！「首席工程师的咖啡已经凉了三次，但激光依然坚持以 299,792,458 m/s 拒绝加班。」",
			"嘎！「问我为什么戴激光护目镜？上次有人把三棱镜和 PBS 摆成了无限反射谐振腔！」",
			"嘎！「干涉条纹消失了？先检查两路光程差是不是差了半个波长，再检查咖啡续杯了没。」",
			"嘎！「记住：镜子不会说谎，法拉第旋光器不会回头，而小黄鸭永远站在你这边！」",
		]
		ui.show_solved_banner(duck_jokes[hub_duck_idx % duck_jokes.size()])
		hub_duck_idx += 1
	elif sid == "hub_mirror":
		var order: Array[String] = ["amber", "cyan", "crimson", "emerald", "prism", "puppy", "kitty"]
		var cur_skin: String = String(settings.get("coop_skin", "amber"))
		var idx: int = order.find(cur_skin)
		var next_skin: String = order[(idx + 1) % order.size()]
		settings["coop_skin"] = next_skin
		_save_settings()
		if coop != null:
			coop.set_local_skin(next_skin)
		elif player != null and player.has_method("apply_skin"):
			player.apply_skin(next_skin)
		_refresh_hub_mirror_label()
		if audio != null:
			audio.play("ui", 0.08 if (next_skin == "puppy" or next_skin == "kitty") else 0.03)
		var sname: String = _skin_display_name(next_skin)
		ui.show_solved_banner("🪞 试穿造型：%s  |  按 [G/Y/N] 做表情  ·  [Ctrl] 下蹲  ·  [E] 继续换装" % sname)
	elif sid == "hub_stats":
		if audio != null:
			audio.play("ui", 0.03)
		var cleared_cnt := get_completed_campaign_count()
		var unlocked_tools: int = (3 if is_chamber_completed_by_id("geo_16_sanctum") else 0) + (1 if is_chamber_completed_by_id("ws_geo_03_free_sanctum") else 0) + (2 if is_chamber_completed_by_id("pol_12_pol_sanctum") else 0) + (1 if is_chamber_completed_by_id("ws_pol_04_pol_free_sanctum") else 0)
		var open_doors: int = 0
		for dinfo in hub_portal_doors.values():
			if dinfo is Dictionary and bool(dinfo.get("open", false)):
				open_doors += 1
		var pages: Array[Dictionary] = [
			{
				"screen": "实验室访客实时档案\n\n已通关测试室：%d / %d\n大厅便携元件：%d / 7\n已开启章节门：%d / 4" % [cleared_cnt, CHAMBER_TITLES.size(), unlocked_tools, open_doors],
				"banner": "【全息访客日志】当前已通关 %d / %d 间测试室  |  大厅便携元件 %d / 7  |  章节门已开 %d / 4" % [cleared_cnt, CHAMBER_TITLES.size(), unlocked_tools, open_doors],
			},
			{
				"screen": "光速常数  c\n\n299,792,458 m/s\n绕地球赤道 ≈ 7.49 圈/秒\n飞越本大厅仅需 80 纳秒",
				"banner": "【光速冷知识 #1】真空光速 c = 299,792,458 m/s：光线横穿 24 米宽的中央大厅仅需 80 纳秒！",
			},
			{
				"screen": "量子与偏振备忘\n\n红光 λ ≈ 650 nm\n绿光 λ ≈ 532 nm\n蓝光 λ ≈ 450 nm",
				"banner": "【光速冷知识 #2】太阳光抵达地球约需 8 分 20 秒，但在光子自己的参考系里，旅程耗时为 0 秒！",
			},
			{
				"screen": "实验室安全守则\n\n严禁直视未衰减激光束\n离开前请归位便携光学元件\n或向调试小黄鸭报备",
				"banner": "【光速冷知识 #3】在水中光速会降至约 225,000 km/s；当带电粒子在水中超光速时，会发出迷人的切伦科夫蓝光！",
			},
		]
		var pg: Dictionary = pages[hub_stats_idx % pages.size()]
		hub_stats_idx += 1
		if is_instance_valid(hub_stats_label):
			hub_stats_label.text = String(pg["screen"])
		ui.show_solved_banner(String(pg["banner"]))


func _unlock_hub_portal(ci: int) -> void:
	if not hub_portal_doors.has(ci):
		return
	var info: Dictionary = hub_portal_doors[ci]
	if bool(info.get("open", false)):
		return
	info["open"] = true
	var unl: Dictionary = records.get("hub_unlocked", {})
	unl[str(ci)] = true
	records["hub_unlocked"] = unl
	_save_records()

	var door_node: Node3D = info["node"]
	if is_instance_valid(door_node):
		var tw := door_node.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_property(door_node, "position:y", -1.52, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(door_node, "visible", false, 0.0)
	if hub_portal_lamps.has(ci):
		var lmat: StandardMaterial3D = hub_portal_lamps[ci]
		lmat.albedo_color = SOLVED_GREEN
		lmat.emission = SOLVED_GREEN
		lmat.emission_energy_multiplier = 1.65
	if hub_portal_veils.has(ci) and is_instance_valid(hub_portal_veils[ci]):
		(hub_portal_veils[ci] as Node3D).show()
	if audio != null:
		audio.play("solved", 0.0)
		audio.play("door", 0.02)
	ui.show_solved_banner("★ 章节大门已开启！【%s】传送门已解除封印，直接走入即可进入首关！" % String(info["title"]))


func _on_hub_portal_entered(body: Node, ci: int) -> void:
	if not hub_mode or advancing or body != player:
		return
	if not hub_portal_doors.has(ci) or not bool(hub_portal_doors[ci].get("open", false)):
		return
	advancing = true
	var first_idx := int(hub_portal_doors[ci].get("first", 0))
	if audio != null:
		audio.play("lock", 0.02)
	call_deferred("_load_chamber", first_idx)


func _on_target_changed(station_name: String) -> void:
	if sandbox_mode and not sandbox_cursor_unlocked and player.target != null and controls.has(player.target.station_id):
		_select_sandbox_control(player.target.station_id)
		var tctrl: Dictionary = controls[player.target.station_id]
		if String(tctrl.get("type", "")) == "receiver" and tctrl.has("surface"):
			ui.set_prompt(_format_receiver_info(player.target.station_id, tctrl["surface"]) + "  |  [左键/G] 搬运 · [F] 换目标色")
			return
	if show_element_info and player.target != null and not station_name.is_empty():
		ui.set_prompt("[%s] %s" % [player.target.station_id, station_name])
	else:
		ui.set_prompt(station_name)


func _on_element_info_toggled(enabled: bool) -> void:
	show_element_info = enabled
	_refresh_element_info_labels()
	if player.target != null:
		_on_target_changed(player.target.station_name)


func _reset_chamber() -> void:
	if hub_mode:
		_load_hub()
	elif custom_playtest_mode and not sandbox_editor_snapshot.is_empty():
		_load_custom_playtest(sandbox_editor_snapshot)
	elif sandbox_mode:
		_load_sandbox(true)
	elif coop_chamber_mode:
		_load_coop_chamber(current_coop_chamber)
	elif test_chamber_mode:
		_load_test_chamber(current_test_chamber)
	else:
		_load_chamber(current_chamber)


func _load_hub() -> void:
	hub_mode = true
	sandbox_mode = false
	sandbox_playtest = false
	custom_playtest_mode = false
	coop_chamber_mode = false
	test_chamber_mode = false
	ui.set_sandbox_mode(false, false, false)
	ui.set_custom_playtest_mode(false)
	hub_aurora_active = false
	hub_aurora_time = 0.0
	chamber_solved = false
	all_receivers_satisfied = false
	solve_hold_timer = 0.0
	advancing = false
	emitters.clear()
	surfaces.clear()
	controls.clear()
	info_labels.clear()
	receivers.clear()
	exit_door = null
	exit_lamp_mat = null
	carried_id = ""
	coherent_mode = false
	top_drag_id = ""
	top_hover_id = ""
	ceiling_mesh = null
	ambient_dust_mmi = null
	ambient_dust_data.clear()
	ambient_dust_time = 0.0
	last_segments.clear()
	last_hit_receivers.clear()
	last_hit_surfaces.clear()
	prev_satisfied_receivers.clear()
	initial_retrace_done = false
	last_used_portable = 0
	used_demo_this_run = false
	undo_stack.clear()
	_last_rot_undo_id = ""
	_last_rot_undo_ms = -10000

	if is_instance_valid(chamber_root):
		remove_child(chamber_root)
		chamber_root.queue_free()
	chamber_root = Node3D.new()
	chamber_root.name = "Hub_Atrium"
	add_child(chamber_root)

	HubAtrium.build_hub(self)
	_apply_hub_mirror_quality()
	_build_ambient_dust(24.0, 22.0, 5.6)
	_build_element_info_labels()
	_apply_lite_geometry_all()
	if audio != null and audio.has_method("set_music_theme"):
		audio.set_music_theme("hub")
	ui.set_chamber(current_chamber, "中央光学大厅  ·  OPTICS LAB ATRIUM", "", "欢迎来到中央光学大厅！走到 5 座章节传送门前按 [E / 左键] 选择关卡，也可以玩中央三棱镜彩蛋或查看奖杯展柜与双人翼预告。")
	ui.set_challenge_info("", false, false)
	ui.set_prompt("")
	if not ui.title_open:
		ui.play_chamber_transition(-1)
	trace_dirty = true
	retrace_frames = 3
	if coop != null and coop.is_coop_active:
		coop.remote_held_id = ""
		coop._remote_held_has_pose = false
		coop.broadcast_room("hub", 0, _encode_coop_hub_records())


func _load_chamber(index: int) -> void:
	hub_mode = false
	sandbox_mode = false
	sandbox_playtest = false
	custom_playtest_mode = false
	coop_chamber_mode = false
	test_chamber_mode = false
	ui.set_sandbox_mode(false, false, false)
	ui.set_custom_playtest_mode(false)
	hub_aurora_active = false
	current_chamber = clampi(index, 0, CHAMBER_TITLES.size() - 1)
	chamber_solved = false
	all_receivers_satisfied = false
	solve_hold_timer = 0.0
	advancing = false
	emitters.clear()
	surfaces.clear()
	controls.clear()
	info_labels.clear()
	receivers.clear()
	exit_door = null
	exit_lamp_mat = null
	carried_id = ""
	coherent_mode = false
	top_drag_id = ""
	top_hover_id = ""
	ceiling_mesh = null
	ambient_dust_mmi = null
	ambient_dust_data.clear()
	ambient_dust_time = 0.0
	last_segments.clear()
	last_hit_receivers.clear()
	last_hit_surfaces.clear()
	prev_satisfied_receivers.clear()
	initial_retrace_done = false
	last_used_portable = 0
	used_demo_this_run = false
	undo_stack.clear()
	_last_rot_undo_id = ""
	_last_rot_undo_ms = -10000
	records["last_chamber_id"] = Catalog.get_chamber_id(current_chamber)
	records.erase("last_chamber")
	_save_records()

	if is_instance_valid(chamber_root):
		remove_child(chamber_root)
		chamber_root.queue_free()
	chamber_root = Node3D.new()
	chamber_root.name = "Chamber_%02d" % (current_chamber + 1)
	add_child(chamber_root)

	Catalog.get_builder(current_chamber).call(self)
	if audio != null and audio.has_method("set_music_theme"):
		audio.set_music_theme(_theme_for_chamber(current_chamber))

	_build_element_info_labels()
	ui.set_chamber(current_chamber, "光学测试室  %s" % CHAMBER_TITLES[current_chamber], Catalog.get_solution_text(current_chamber), Catalog.get_principle_note(current_chamber))
	if not ui.title_open:
		ui.play_chamber_transition(current_chamber)
	ui.set_prompt("")
	trace_dirty = true
	retrace_frames = 3
	if coop != null and coop.is_coop_active:
		coop.broadcast_room("chamber", current_chamber)


func _theme_for_chamber(index: int) -> String:
	if index <= 15:
		return "basic"
	if (index >= 16 and index <= 18) or (index >= 31 and index <= 34):
		return "workshop"
	if index >= 19 and index <= 30:
		return "polarization"
	return "wave"


func _build_element_info_labels() -> void:
	top_selected_id = ""
	if is_instance_valid(ui):
		ui.set_touch_next_visible(false)
	if bool(settings.get("lite_geometry", false)):
		_apply_lite_geometry_all()
	_apply_ceiling_lights_all()
	info_labels.clear()
	for cid in controls.keys():
		var ctrl: Dictionary = controls[cid]
		var node: Node3D = ctrl.get("node")
		if node == null or not is_instance_valid(node):
			continue
		var lbl := Label3D.new()
		lbl.name = "InfoTag_%s" % cid
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = false
		lbl.font_size = 34
		lbl.outline_size = 10
		lbl.pixel_size = 0.0038
		lbl.modulate = Color("#f6cf7a")
		lbl.outline_modulate = Color("#0c1816")
		lbl.position = Vector3(0.0, 0.64, 0.0)
		lbl.visible = show_element_info
		node.add_child(lbl)
		info_labels[cid] = lbl
	_refresh_element_info_labels()


func _refresh_element_info_labels() -> void:
	for cid in info_labels.keys():
		var lbl: Label3D = info_labels[cid]
		if not is_instance_valid(lbl):
			continue
		lbl.visible = show_element_info
		if show_element_info and controls.has(cid):
			lbl.text = _format_control_state(cid, controls[cid])


func _format_control_state(cid: String, ctrl: Dictionary) -> String:
	var ctype: String = String(ctrl.get("type", ""))
	match ctype:
		"turntable":
			var deg := int(round(fposmod(float(ctrl.get("angle", 0.0)), 360.0)))
			if bool(ctrl.get("swappable", false)):
				var cname := String(DICHROIC_NAMES.get(String(ctrl.get("coat", "all")), "50/50"))
				return "[%s] %d° | %s" % [cid, deg, cname]
			return "[%s] %d°" % [cid, deg]
		"rail":
			return "[%s] 位置 %.1fm" % [cid, float(ctrl.get("offset", 0.0))]
		"filter":
			var fname := String(FILTER_NAMES.get(String(ctrl.get("key", "clear")), "空槽"))
			return "[%s] %s" % [cid, fname]
		"prism":
			var off := int(round(float(ctrl.get("offset", 0.0))))
			var side := "向北" if float(ctrl.get("flip", 1.0)) > 0.0 else "向南"
			return "[%s] 偏角 %+d° | %s" % [cid, off, side]
		"polarizer":
			if not bool(ctrl.get("enabled", true)):
				return "[%s] 已关闭" % cid
			var ax := int(round(fposmod(float(ctrl.get("axis", 0.0)), 180.0)))
			return "[%s] %d°" % [cid, ax]
		"hwp":
			var ax := fposmod(float(ctrl.get("axis", 0.0)), 180.0)
			return "[%s] 快轴 %.1f°" % [cid, ax]
		"faraday":
			var st := "磁场开 (+45°)" if bool(ctrl.get("enabled", false)) else "磁场关"
			return "[%s] %s" % [cid, st]
		"calcite":
			var dir_c := "向北偏移" if float(ctrl.get("flip", 1.0)) > 0.0 else "向南偏移"
			return "[%s] e光%s" % [cid, dir_c]
		"wollaston":
			var dir_w := "0°北 / 90°南" if float(ctrl.get("flip", 1.0)) > 0.0 else "90°北 / 0°南"
			return "[%s] %s" % [cid, dir_w]
	return "[%s]" % cid
func _apply_current_solution() -> void:
	_push_undo_state()
	used_demo_this_run = true
	if not carried_id.is_empty():
		_drop_portable()
	if custom_playtest_mode:
		if not sandbox_level_solution.is_empty():
			_apply_custom_solution_dict(sandbox_level_solution)
			_refresh_element_info_labels()
			trace_dirty = true
			retrace_frames = 3
		return
	var sol := Catalog.get_solution_data(current_chamber)
	if sol.is_empty():
		return
	for cid in sol.keys():
		if not controls.has(cid):
			continue
		var val = sol[cid]
		var ctrl: Dictionary = controls[cid]
		if bool(ctrl.get("stowed", false)):
			ctrl["stowed"] = false
			ctrl["node"].show()
		var prev_tw: Tween = ctrl.get("tween")
		if prev_tw != null and prev_tw.is_running():
			prev_tw.kill()
		if val is Dictionary:
			if val.has("pos"):
				ctrl["node"].position = val["pos"]
			if ctrl["type"] == "prism":
				if val.has("offset"):
					ctrl["offset"] = float(val["offset"])
				if val.has("flip"):
					ctrl["flip"] = float(val["flip"])
				_apply_prism_visual(ctrl)
			elif ctrl["type"] == "polarizer":
				if val.has("angle"):
					ctrl["angle"] = float(val["angle"])
					ctrl["node"].rotation_degrees.y = float(val["angle"])
				if val.has("axis"):
					ctrl["axis"] = float(val["axis"])
				if val.has("enabled"):
					ctrl["enabled"] = bool(val["enabled"])
				_apply_polarizer_visual(ctrl)
			elif ctrl["type"] == "phase_plate":
				if val.has("angle"):
					ctrl["angle"] = float(val["angle"])
					ctrl["node"].rotation_degrees.y = float(val["angle"])
				if val.has("enabled"):
					ctrl["enabled"] = bool(val["enabled"])
				_apply_phase_plate_visual(ctrl)
			elif ctrl["type"] == "hwp":
				if val.has("angle"):
					ctrl["angle"] = float(val["angle"])
					ctrl["node"].rotation_degrees.y = float(val["angle"])
				if val.has("axis"):
					ctrl["axis"] = float(val["axis"])
				_apply_hwp_visual(ctrl)
			else:
				if val.has("angle"):
					ctrl["angle"] = float(val["angle"])
					ctrl["node"].rotation_degrees.y = float(val["angle"])
				if val.has("coat"):
					ctrl["coat"] = String(val["coat"])
					_apply_dichroic_visual(ctrl)
		elif ctrl["type"] == "turntable":
			ctrl["angle"] = float(val)
			ctrl["node"].rotation_degrees.y = float(val)
		elif ctrl["type"] == "rail":
			ctrl["offset"] = float(val)
			ctrl["node"].position = (ctrl["origin"] as Vector3) + (ctrl["axis"] as Vector3) * float(val)
		elif ctrl["type"] == "filter":
			ctrl["key"] = String(val)
			_apply_filter_visual(ctrl, false)
		elif ctrl["type"] == "hwp":
			ctrl["axis"] = float(val)
			_apply_hwp_visual(ctrl)
		elif ctrl["type"] == "faraday":
			ctrl["enabled"] = bool(val)
			_apply_faraday_visual(ctrl)
		elif ctrl["type"] == "phase_plate":
			ctrl["enabled"] = bool(val)
			_apply_phase_plate_visual(ctrl)
		elif ctrl["type"] == "calcite":
			ctrl["flip"] = float(val)
			_apply_calcite_visual(ctrl)
	_refresh_element_info_labels()
	_refresh_sandbox_inspector_if_selected()
	trace_dirty = true
	retrace_frames = 2


func _mark_dirty() -> void:
	trace_dirty = true


func _place_player(pos: Vector3, yaw_deg := 0.0) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.yaw_goal = deg_to_rad(yaw_deg)
	player.rotation.y = player.yaw_goal
	player.pitch_goal = -0.05
	player.camera.rotation.x = player.pitch_goal
func _add_portable_stand(id: String, kind: String, pos: Vector3, start_deg: float) -> void:
	var root := Node3D.new()
	root.name = "Portable_%s" % id
	root.position = pos
	if kind != "prism":
		root.rotation_degrees.y = start_deg
	chamber_root.add_child(root)

	# Portable tripod base (shown for "free" mode) + Real-chamber bench pedestal (shown for "fixed"/"locked"!)
	var tripod_base := Node3D.new()
	tripod_base.name = "TripodBase"
	root.add_child(tripod_base)

	var pole := MeshInstance3D.new()
	var pcyl := CylinderMesh.new()
	pcyl.top_radius = 0.038
	pcyl.bottom_radius = 0.052
	pcyl.height = 0.94
	pole.mesh = pcyl
	pole.material_override = mat_iron
	pole.position = Vector3(0, -0.71, 0)
	tripod_base.add_child(pole)

	var collar := MeshInstance3D.new()
	var ccyl := CylinderMesh.new()
	ccyl.top_radius = 0.062
	ccyl.bottom_radius = 0.056
	ccyl.height = 0.065
	collar.mesh = ccyl
	collar.material_override = mat_brass
	collar.position = Vector3(0, -0.275, 0)
	root.add_child(collar)

	var ring := MeshInstance3D.new()
	var rtorus := TorusMesh.new()
	rtorus.inner_radius = 0.25
	rtorus.outer_radius = 0.295
	ring.mesh = rtorus
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("#46e0ff")
	rmat.emission_enabled = true
	rmat.emission = Color("#46e0ff")
	rmat.emission_energy_multiplier = 0.85
	ring.material_override = rmat
	ring.position = Vector3(0, -1.175, 0)
	tripod_base.add_child(ring)

	var base_plate := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.24
	bcyl.bottom_radius = 0.27
	bcyl.height = 0.04
	base_plate.mesh = bcyl
	base_plate.material_override = mat_brass
	base_plate.position = Vector3(0, -1.17, 0)
	tripod_base.add_child(base_plate)

	var bench_base := Node3D.new()
	bench_base.name = "BenchBase"
	bench_base.visible = false
	root.add_child(bench_base)
	_box(bench_base, Vector3(0, -0.72, 0), Vector3(0.92, 0.96, 0.92), mat_iron, false)
	_box(bench_base, Vector3(0, -0.23, 0), Vector3(0.96, 0.04, 0.96), mat_brass, false)

	var label := ""
	var ctrl: Dictionary = {
		"type": "turntable",
		"free": true,
		"node": root,
		"ring_mat": rmat,
		"tripod_base": tripod_base,
		"bench_base": bench_base,
		"angle": start_deg,
		"step": 1.0,
		"tween": null,
	}

	if kind == "mirror":
		_build_mirror_visual(root, Vector2(0.36, 0.28), true)
		surfaces.append(Solver.OpticalSurface.new(id, "mirror", root, Vector2(0.36, 0.28), 0.022))
		label = "便携反射镜  [左键/G] 搬运  |  长按 [E/Q/滚轮] 自由旋转 (+Shift 精调)"
	elif kind == "splitter":
		_build_splitter_visual(root, Vector2(0.38, 0.28), true)
		surfaces.append(Solver.OpticalSurface.new(id, "splitter", root, Vector2(0.38, 0.28), 0.0))
		label = "便携分光镜  [左键/G] 搬运  |  长按 [E/Q/滚轮] 自由旋转 (+Shift 精调)"
	elif kind == "dichroic":
		var glass_mat := StandardMaterial3D.new()
		glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		glass_mat.roughness = 0.08
		glass_mat.metallic = 0.22
		glass_mat.emission_enabled = true
		_box(root, Vector3.ZERO, Vector3(0.76, 0.41, 0.018), glass_mat, false)
		_box(root, Vector3(0, 0.22, 0), Vector3(0.82, 0.03, 0.044), mat_brass, false)
		_box(root, Vector3(0, -0.22, 0), Vector3(0.82, 0.03, 0.044), mat_brass, false)
		_box(root, Vector3(-0.395, 0, 0), Vector3(0.03, 0.41, 0.042), mat_brass, false)
		_box(root, Vector3(0.395, 0, 0), Vector3(0.03, 0.41, 0.042), mat_brass, false)
		var badge_mat := StandardMaterial3D.new()
		badge_mat.emission_enabled = true
		_box(root, Vector3(0, 0.26, 0), Vector3(0.34, 0.04, 0.05), badge_mat, false)
		var surf := Solver.OpticalSurface.new(id, "splitter", root, Vector2(0.38, 0.28), 0.0)
		surfaces.append(surf)
		ctrl["surface"] = surf
		ctrl["glass_mat"] = glass_mat
		ctrl["badge_mat"] = badge_mat
		ctrl["coat"] = "all"
		ctrl["swappable"] = true
		label = "便携二向色镜  [左键/G] 搬运  |  [E/Q/滚轮] 自由旋转  |  [F] 切换滤膜"
	elif kind == "pbs":
		var gmat := StandardMaterial3D.new()
		gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gmat.albedo_color = Color(0.78, 0.94, 1.0, 0.28)
		gmat.roughness = 0.06
		gmat.metallic = 0.18
		var cube_holder := Node3D.new()
		cube_holder.rotation_degrees.y = -45.0
		root.add_child(cube_holder)
		_box(cube_holder, Vector3.ZERO, Vector3(0.56, 0.41, 0.56), gmat, false)
		_box(cube_holder, Vector3(0, 0.222, 0), Vector3(0.60, 0.026, 0.60), mat_brass, false)
		_box(cube_holder, Vector3(0, -0.222, 0), Vector3(0.60, 0.026, 0.60), mat_brass, false)
		var dmat := StandardMaterial3D.new()
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		dmat.albedo_color = Color(0.55, 0.92, 1.0, 0.52)
		dmat.emission_enabled = true
		dmat.emission = Color(0.30, 0.78, 1.0)
		dmat.emission_energy_multiplier = 0.55
		_box(root, Vector3.ZERO, Vector3(0.76, 0.39, 0.012), dmat, false)
		var surf := Solver.OpticalSurface.new(id, "pbs", root, Vector2(0.38, 0.28), 0.0)
		surf.double_sided = true
		surfaces.append(surf)
		label = "便携 PBS 立方体  [左键/G] 搬运  |  长按 [E/Q/滚轮] 自由旋转 (+Shift 精调)"
	elif kind == "hwp":
		var ring_h := MeshInstance3D.new()
		var torus_h := TorusMesh.new()
		torus_h.inner_radius = 0.195
		torus_h.outer_radius = 0.224
		ring_h.mesh = torus_h
		var rmat_h := StandardMaterial3D.new()
		rmat_h.albedo_color = Color("#8f6bd6")
		rmat_h.metallic = 0.65
		rmat_h.roughness = 0.25
		ring_h.material_override = rmat_h
		ring_h.rotation_degrees.x = 90.0
		root.add_child(ring_h)
		var disc := MeshInstance3D.new()
		var dcyl := CylinderMesh.new()
		dcyl.top_radius = 0.19
		dcyl.bottom_radius = 0.19
		dcyl.height = 0.014
		disc.mesh = dcyl
		disc.rotation_degrees.x = 90.0
		var dmat_h := StandardMaterial3D.new()
		dmat_h.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat_h.cull_mode = BaseMaterial3D.CULL_DISABLED
		dmat_h.albedo_color = Color(0.65, 0.45, 1.0, 0.28)
		dmat_h.emission_enabled = true
		dmat_h.emission = Color(0.45, 0.28, 0.90)
		dmat_h.emission_energy_multiplier = 0.35
		disc.material_override = dmat_h
		root.add_child(disc)
		var axis_pivot := Node3D.new()
		root.add_child(axis_pivot)
		var amat_h := StandardMaterial3D.new()
		amat_h.albedo_color = Color("#ffcf4a")
		amat_h.emission_enabled = true
		amat_h.emission = Color("#ffcf4a")
		amat_h.emission_energy_multiplier = 1.2
		_box(axis_pivot, Vector3.ZERO, Vector3(0.022, 0.37, 0.026), amat_h, false)
		var surf := Solver.OpticalSurface.new(id, "hwp", root, Vector2(0.32, 0.28), 0.0)
		surf.double_sided = true
		surf.pol_axis_deg = 0.0
		surfaces.append(surf)
		ctrl["type"] = "hwp"
		ctrl["wheel"] = axis_pivot
		ctrl["surface"] = surf
		ctrl["axis"] = 0.0
		label = "便携半波片 λ/2  [左键/G] 搬运  |  [E/Q/滚轮] 转向  |  [F] 调快轴 (+22.5°)"
	elif kind == "prism":
		var glass := MeshInstance3D.new()
		var pmesh := PrismMesh.new()
		pmesh.size = Vector3(0.62, 0.54, 0.41)
		glass.mesh = pmesh
		glass.rotation_degrees.x = 90.0
		glass.material_override = mat_prism_glass
		root.add_child(glass)
		for yoff in [-0.222, 0.222]:
			var cap := MeshInstance3D.new()
			var cmesh := PrismMesh.new()
			cmesh.size = Vector3(0.66, 0.58, 0.026)
			cap.mesh = cmesh
			cap.rotation_degrees.x = 90.0
			cap.material_override = mat_brass
			cap.position = Vector3(0, yoff, 0)
			root.add_child(cap)
		var surf := Solver.OpticalSurface.new(id, "prism", root, Vector2(0.34, 0.28), 0.0)
		surf.double_sided = true
		surf.prism_offset_deg = 0.0
		surf.prism_flip = -1.0
		surfaces.append(surf)
		ctrl["type"] = "prism"
		ctrl["surface"] = surf
		ctrl["offset"] = 0.0
		ctrl["flip"] = -1.0
		label = "便携三棱镜  [左键/G] 搬运  |  [E/Q/滚轮] 自由调角  |  [F] 翻转"
	elif kind == "phase_plate":
		_box(root, Vector3(-0.21, 0.0, 0), Vector3(0.04, 0.41, 0.09), mat_iron, false)
		_box(root, Vector3(0.21, 0.0, 0), Vector3(0.04, 0.41, 0.09), mat_iron, false)
		_box(root, Vector3(0.0, 0.215, 0), Vector3(0.46, 0.028, 0.11), mat_brass, false)
		var pmat_p := StandardMaterial3D.new()
		pmat_p.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat_p.cull_mode = BaseMaterial3D.CULL_DISABLED
		pmat_p.roughness = 0.05
		pmat_p.metallic = 0.20
		pmat_p.emission_enabled = true
		_box(root, Vector3.ZERO, Vector3(0.38, 0.38, 0.048), pmat_p, false)
		var top_lbl_p := Label3D.new()
		top_lbl_p.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		top_lbl_p.font_size = 38
		top_lbl_p.outline_size = 6
		top_lbl_p.pixel_size = 0.0030
		top_lbl_p.position = Vector3(0.0, 0.36, 0.0)
		root.add_child(top_lbl_p)
		var surf_p := Solver.OpticalSurface.new(id, "phase_plate", root, Vector2(0.34, 0.28), 0.0)
		surf_p.double_sided = true
		surf_p.pol_enabled = false
		surf_p.phase_shift_deg = 180.0
		surfaces.append(surf_p)
		ctrl["type"] = "phase_plate"
		ctrl["surface"] = surf_p
		ctrl["enabled"] = false
		ctrl["shift_deg"] = 180.0
		ctrl["plate_mat"] = pmat_p
		ctrl["top_lbl"] = top_lbl_p
		label = "便携相移片  [左键/G] 搬运  |  [E/Q/滚轮] 转向  |  [F] 切换 0° ↔ 180°"
	elif kind == "polarizer":
		var ring_p := MeshInstance3D.new()
		var torus_p := TorusMesh.new()
		torus_p.inner_radius = 0.195
		torus_p.outer_radius = 0.225
		ring_p.mesh = torus_p
		ring_p.material_override = mat_brass
		ring_p.rotation_degrees.x = 90.0
		root.add_child(ring_p)
		var wheel_p := Node3D.new()
		root.add_child(wheel_p)
		var fmat_p := StandardMaterial3D.new()
		fmat_p.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat_p.cull_mode = BaseMaterial3D.CULL_DISABLED
		fmat_p.albedo_color = Color(0.20, 0.34, 0.42, 0.34)
		fmat_p.roughness = 0.10
		var film_p := MeshInstance3D.new()
		var fcyl_p := CylinderMesh.new()
		fcyl_p.top_radius = 0.195
		fcyl_p.bottom_radius = 0.195
		fcyl_p.height = 0.012
		film_p.mesh = fcyl_p
		film_p.rotation_degrees.x = 90.0
		film_p.material_override = fmat_p
		wheel_p.add_child(film_p)
		var bar_mat_p := StandardMaterial3D.new()
		bar_mat_p.albedo_color = Color(0.50, 0.92, 1.0)
		bar_mat_p.emission_enabled = true
		bar_mat_p.emission = Color(0.32, 0.85, 1.0)
		bar_mat_p.emission_energy_multiplier = 0.85
		for bi in range(-2, 3):
			var bx := float(bi) * 0.068
			var bh := sqrt(maxf(0.04, 0.19 * 0.19 - bx * bx)) * 1.92
			_box(wheel_p, Vector3(bx, 0.0, 0.0), Vector3(0.014, bh, 0.022), bar_mat_p, false)
		var surf_pol := Solver.OpticalSurface.new(id, "polarizer", root, Vector2(0.32, 0.28), 0.0)
		surf_pol.double_sided = true
		surf_pol.pol_axis_deg = 0.0
		surf_pol.pol_enabled = true
		surfaces.append(surf_pol)
		ctrl["type"] = "polarizer"
		ctrl["wheel"] = wheel_p
		ctrl["surface"] = surf_pol
		ctrl["axis"] = 0.0
		ctrl["enabled"] = true
		ctrl["removable"] = false
		label = "便携偏振片  [左键/G] 搬运  |  [E/Q/滚轮] 转向  |  [F] 切偏振轴 (+45°)"
	elif kind == "faraday":
		var coil_mat := StandardMaterial3D.new()
		coil_mat.albedo_color = Color("#c87838")
		coil_mat.metallic = 0.78
		coil_mat.roughness = 0.28
		var coil := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = 0.20
		cc.bottom_radius = 0.20
		cc.height = 0.26
		coil.mesh = cc
		coil.rotation_degrees.x = 90.0
		coil.material_override = coil_mat
		root.add_child(coil)
		var core_mat := StandardMaterial3D.new()
		core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		core_mat.albedo_color = Color(0.95, 0.28, 0.42, 0.55)
		core_mat.emission_enabled = true
		core_mat.emission = Color(0.95, 0.25, 0.38)
		var core := MeshInstance3D.new()
		var kc := CylinderMesh.new()
		kc.top_radius = 0.14
		kc.bottom_radius = 0.14
		kc.height = 0.30
		core.mesh = kc
		core.rotation_degrees.x = 90.0
		core.material_override = core_mat
		root.add_child(core)
		var surf_f := Solver.OpticalSurface.new(id, "faraday", root, Vector2(0.32, 0.28), 0.0)
		surf_f.double_sided = true
		surf_f.pol_axis_deg = 45.0
		surf_f.pol_enabled = false
		surfaces.append(surf_f)
		ctrl["type"] = "faraday"
		ctrl["surface"] = surf_f
		ctrl["core_mat"] = core_mat
		ctrl["enabled"] = false
		label = "便携法拉第旋转器  [左键/G] 搬运  |  [E/Q/滚轮] 转向  |  [F] 通电开关 (+45°)"
	elif kind == "filter":
		_box(root, Vector3(-0.22, 0.0, 0), Vector3(0.04, 0.44, 0.08), mat_iron, false)
		_box(root, Vector3(0.22, 0.0, 0), Vector3(0.04, 0.44, 0.08), mat_iron, false)
		_box(root, Vector3(0.0, 0.22, 0), Vector3(0.48, 0.03, 0.09), mat_brass, false)
		_box(root, Vector3(0.0, -0.22, 0), Vector3(0.48, 0.03, 0.09), mat_brass, false)
		var fmat_s := StandardMaterial3D.new()
		fmat_s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat_s.cull_mode = BaseMaterial3D.CULL_DISABLED
		fmat_s.roughness = 0.08
		fmat_s.emission_enabled = true
		var fmesh := _box(root, Vector3.ZERO, Vector3(0.40, 0.40, 0.032), fmat_s, false)
		var surf_fl := Solver.OpticalSurface.new(id, "filter", root, Vector2(0.34, 0.28), 0.0)
		surf_fl.double_sided = true
		surfaces.append(surf_fl)
		ctrl["type"] = "filter"
		ctrl["surface"] = surf_fl
		ctrl["glass_mat"] = fmat_s
		ctrl["glass"] = fmesh
		ctrl["key"] = "clear"
		label = "便携滤光片  [左键/G] 搬运  |  [E/Q/滚轮] 转向  |  [F] 切换颜色 (透/红/绿/蓝)"
	elif kind == "calcite":
		var cbody := MeshInstance3D.new()
		var cbmesh := BoxMesh.new()
		cbmesh.size = Vector3(1.55, 0.42, 0.88)
		cbody.mesh = cbmesh
		cbody.position = Vector3(0.0, 0.0, 0.44)
		var cmat_c := StandardMaterial3D.new()
		cmat_c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat_c.cull_mode = BaseMaterial3D.CULL_DISABLED
		cmat_c.albedo_color = Color(0.84, 0.94, 1.0, 0.30)
		cmat_c.roughness = 0.05
		cmat_c.metallic = 0.20
		cmat_c.emission_enabled = true
		cmat_c.emission = Color(0.45, 0.78, 1.0)
		cmat_c.emission_energy_multiplier = 0.22
		cbody.material_override = cmat_c
		root.add_child(cbody)
		_box(root, Vector3(0.0, 0.22, 0.44), Vector3(1.58, 0.025, 0.91), mat_brass, false)
		_box(root, Vector3(0.0, -0.22, 0.44), Vector3(1.58, 0.025, 0.91), mat_brass, false)
		var arrow := Node3D.new()
		arrow.position = Vector3(-0.35, 0.26, 0.44)
		root.add_child(arrow)
		var amat_c := StandardMaterial3D.new()
		amat_c.albedo_color = Color("#5ce6ff")
		amat_c.emission_enabled = true
		amat_c.emission = Color("#5ce6ff")
		amat_c.emission_energy_multiplier = 1.4
		_box(arrow, Vector3.ZERO, Vector3(0.08, 0.04, 0.56), amat_c, false)
		var surf_cal := Solver.OpticalSurface.new(id, "calcite", root, Vector2(0.80, 0.28), 0.0)
		surf_cal.double_sided = true
		surf_cal.prism_flip = 1.0
		surfaces.append(surf_cal)
		ctrl["type"] = "calcite"
		ctrl["surface"] = surf_cal
		ctrl["arrow"] = arrow
		ctrl["flip"] = 1.0
		label = "便携方解石晶体  [左键/G] 搬运  |  [E/Q/滚轮] 转向  |  [F] 翻转偏移方向"

	var inter := _make_interactable(root, id, label, Vector3(0.84, 1.35, 0.84))
	inter.position = Vector3(0, -0.35, 0)
	ctrl["interactable"] = inter
	controls[id] = ctrl
	if kind == "prism":
		_apply_prism_visual(ctrl)
	elif kind == "dichroic":
		_apply_dichroic_visual(ctrl)
	elif kind == "hwp":
		_apply_hwp_visual(ctrl)
	elif kind == "phase_plate":
		_apply_phase_plate_visual(ctrl)
	elif kind == "polarizer":
		_apply_polarizer_visual(ctrl)
	elif kind == "faraday":
		_apply_faraday_visual(ctrl)
	elif kind == "filter":
		_apply_filter_visual(ctrl, false)
	elif kind == "calcite":
		_apply_calcite_visual(ctrl)


func _active_free_id() -> String:
	if not carried_id.is_empty() and controls.has(carried_id):
		return carried_id
	if player.target != null and controls.has(player.target.station_id):
		if bool(controls[player.target.station_id].get("free", false)):
			return player.target.station_id
	return ""


func _capture_controls_state() -> Dictionary:
	var snap: Dictionary = {}
	for cid in controls.keys():
		var ctrl: Dictionary = controls[cid]
		var entry: Dictionary = {
			"type": String(ctrl.get("type", "")),
			"stowed": bool(ctrl.get("stowed", false)),
		}
		var node: Node3D = ctrl.get("node")
		if node != null and is_instance_valid(node):
			entry["pos"] = node.position
			entry["rot_y"] = node.rotation_degrees.y
		for k in ["angle", "offset", "flip", "coat", "key", "axis", "enabled", "lock_mode", "wall_w", "wall_h", "wall_d"]:
			if ctrl.has(k):
				entry[k] = ctrl[k]
		snap[cid] = entry
	return snap


func _push_undo_state() -> void:
	if controls.is_empty():
		return
	undo_stack.append(_capture_controls_state())
	if undo_stack.size() > MAX_UNDO_STEPS:
		undo_stack.remove_at(0)


func _on_undo_requested() -> void:
	if undo_stack.is_empty():
		if audio != null:
			audio.play("ui", 0.02)
		ui.show_solved_banner("没有可撤回的操作")
		return
	if not carried_id.is_empty():
		_drop_portable()
	if not top_drag_id.is_empty():
		var drag_ctrl: Dictionary = controls.get(top_drag_id, {})
		var rmat: StandardMaterial3D = drag_ctrl.get("ring_mat")
		if rmat != null:
			rmat.albedo_color = Color("#58d8ff")
			rmat.emission = Color("#58d8ff")
			rmat.emission_energy_multiplier = 0.85
		top_drag_id = ""
	var snap: Dictionary = undo_stack.pop_back()
	_restore_controls_state(snap)
	if coop != null and coop.is_coop_active:
		coop.broadcast_full_state(_capture_controls_state())
	if audio != null:
		audio.play("ui", 0.03)
	ui.show_solved_banner("↩ 已撤回上一步操作（还可撤回 %d 步）" % undo_stack.size())


func _restore_controls_state(snap: Dictionary) -> void:
	var any_stowed := false
	for cid in snap.keys():
		if not controls.has(cid):
			continue
		var entry: Dictionary = snap[cid]
		var ctrl: Dictionary = controls[cid]
		var prev_tw: Tween = ctrl.get("tween")
		if prev_tw != null and prev_tw.is_running():
			prev_tw.kill()
		var stowed: bool = bool(entry.get("stowed", false))
		ctrl["stowed"] = stowed
		var node: Node3D = ctrl.get("node")
		if node != null and is_instance_valid(node):
			node.visible = not stowed
			if entry.has("pos"):
				node.position = entry["pos"]
			if stowed:
				node.position.y = -10.0
			elif node.position.y < 0.0:
				node.position.y = OPTIC_Y
			if entry.has("rot_y"):
				node.rotation_degrees.y = float(entry["rot_y"])
		if stowed:
			any_stowed = true
		for k in ["angle", "offset", "flip", "coat", "key", "axis", "enabled", "lock_mode", "wall_w", "wall_h", "wall_d"]:
			if entry.has(k):
				ctrl[k] = entry[k]
		var ctype: String = String(ctrl.get("type", ""))
		match ctype:
			"wall":
				_apply_sb_baffle_visual(ctrl)
			"prism":
				_apply_prism_visual(ctrl)
			"polarizer":
				_apply_polarizer_visual(ctrl)
			"hwp":
				_apply_hwp_visual(ctrl)
			"faraday":
				_apply_faraday_visual(ctrl)
			"phase_plate":
				_apply_phase_plate_visual(ctrl)
			"calcite":
				_apply_calcite_visual(ctrl)
			"filter":
				_apply_filter_visual(ctrl, false)
			"turntable":
				if node != null and is_instance_valid(node) and ctrl.has("angle"):
					node.rotation_degrees.y = float(ctrl["angle"])
				if bool(ctrl.get("swappable", false)):
					_apply_dichroic_visual(ctrl)
			"rail":
				if node != null and is_instance_valid(node) and ctrl.has("origin") and ctrl.has("axis") and ctrl.has("offset"):
					node.position = (ctrl["origin"] as Vector3) + (ctrl["axis"] as Vector3) * float(ctrl["offset"])
	ui.has_stowed_stands = any_stowed
	_last_rot_undo_id = ""
	_last_rot_undo_ms = -10000
	_refresh_element_info_labels()
	_refresh_sandbox_inspector_if_selected()
	trace_dirty = true
	retrace_frames = 2


func _is_locked_by_remote_partner(id: String) -> bool:
	if coop != null and coop.is_coop_active and not coop.remote_held_id.is_empty() and coop.remote_held_id == id:
		ui.set_prompt("🔒 搭档正在搬运或操作该元件，请稍候...")
		return true
	return false


func _pickup_portable(id: String) -> void:
	if not controls.has(id) or _is_locked_by_remote_partner(id):
		return
	_push_undo_state()
	carried_id = id
	if coop != null and coop.is_coop_active:
		coop.broadcast_held(id)
	var rmat: StandardMaterial3D = controls[id].get("ring_mat")
	if rmat != null:
		rmat.albedo_color = Color("#ffcf4a")
		rmat.emission = Color("#ffcf4a")
		rmat.emission_energy_multiplier = 1.6
	_update_carry_prompt()
	if audio != null:
		audio.play("pickup", 0.05)
	trace_dirty = true


func _update_carry_prompt() -> void:
	if carried_id.is_empty() or not controls.has(carried_id):
		return
	var name_str := _format_element_display_name(carried_id, controls[carried_id])
	ui.set_prompt("搬运中 · %s  |  [左键/G] 放下  |  [E/Q/滚轮] 旋转 (+Shift精调)  |  [F] 切换  |  [X] 收起" % name_str)


func _drop_portable() -> void:
	if carried_id.is_empty() or not controls.has(carried_id):
		carried_id = ""
		return
	var rmat: StandardMaterial3D = controls[carried_id].get("ring_mat")
	if rmat != null:
		rmat.albedo_color = Color("#46e0ff")
		rmat.emission = Color("#46e0ff")
		rmat.emission_energy_multiplier = 0.85
	var drop_id := carried_id
	carried_id = ""
	ui.set_prompt("")
	if audio != null:
		audio.play("drop", 0.05)
	_coop_broadcast_single(drop_id)
	if coop != null and coop.is_coop_active:
		coop.broadcast_held("")
	_refresh_sandbox_inspector_if_selected(drop_id)
	trace_dirty = true


func _rotate_free_control(id: String, delta_deg: float) -> void:
	if not controls.has(id) or _is_locked_by_remote_partner(id):
		return
	var now_ms := Time.get_ticks_msec()
	if id != _last_rot_undo_id or (now_ms - _last_rot_undo_ms) > 550:
		_push_undo_state()
	_last_rot_undo_id = id
	_last_rot_undo_ms = now_ms
	var ctrl: Dictionary = controls[id]
	if ctrl["type"] == "prism":
		ctrl["offset"] = clampf(float(ctrl["offset"]) + delta_deg, -45.0, 45.0)
		_apply_prism_visual(ctrl)
	else:
		ctrl["angle"] = fposmod(float(ctrl["angle"]) + delta_deg, 360.0)
		ctrl["node"].rotation_degrees.y = float(ctrl["angle"])
	trace_dirty = true
	_refresh_element_info_labels()
	_refresh_sandbox_inspector_if_selected(id)
	_coop_broadcast_single(id)
	if not carried_id.is_empty() and carried_id == id:
		_update_carry_prompt()


func _process_portable_controls(delta: float) -> void:
	if ui.menu_open or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	# Update carried stand position smoothly in front of player (clamped before walls/baffles!)
	if not carried_id.is_empty() and controls.has(carried_id):
		var ctrl: Dictionary = controls[carried_id]
		var node: Node3D = ctrl["node"]
		var fwd := -player.global_transform.basis.z
		fwd.y = 0.0
		if fwd.length_squared() < 0.001:
			fwd = Vector3.FORWARD
		fwd = fwd.normalized()
		var origin := Vector3(player.global_position.x, OPTIC_Y, player.global_position.z)
		var desired_dist := 1.85
		var query := PhysicsRayQueryParameters3D.create(origin, origin + fwd * (desired_dist + 0.55), 1, [player.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_dist: float = origin.distance_to(hit["position"] as Vector3)
			desired_dist = maxf(0.85, minf(desired_dist, hit_dist - 0.55))
		var target_pos := Vector3(origin.x + fwd.x * desired_dist, OPTIC_Y, origin.z + fwd.z * desired_dist)
		var safe_pos := _resolve_portable_drag_pos(node.position, target_pos)
		if node.position.distance_squared_to(safe_pos) > 0.00001:
			node.position = node.position.lerp(safe_pos, clampf(delta * 18.0, 0.0, 1.0))
			trace_dirty = true
			_refresh_element_info_labels()

	# Continuous smooth rotation while holding E / Q / Right Mouse Button
	var fid := _active_free_id()
	if not fid.is_empty():
		var rot_dir := 0.0
		if Input.is_action_pressed("interact"):
			rot_dir += 1.0
		if Input.is_action_pressed("rotate_ccw") or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			rot_dir -= 1.0
		if absf(rot_dir) > 0.01:
			var base_spd := clampf(float(settings.get("rot_speed", 48.0)), 18.0, 96.0)
			var smult := clampf(float(settings.get("shift_mult", 0.20)), 0.05, 0.50)
			var speed_deg := base_spd * smult if Input.is_key_pressed(KEY_SHIFT) else base_spd
			_rotate_free_control(fid, rot_dir * speed_deg * delta)
func _build_emitter_visuals(root: Node3D, pos: Vector3, beam_radius: float, emit_col: Color, with_ped_collision := true) -> Dictionary:
	# Shared 100% identical Precision Cylindrical Laser Head for BOTH real campaign chambers AND Sandbox Lab!
	var barrel_r := maxf(0.082, beam_radius + 0.025)
	var body_r := maxf(0.145, barrel_r * 1.45)

	var status_mat := StandardMaterial3D.new()
	status_mat.albedo_color = emit_col
	status_mat.emission_enabled = true
	status_mat.emission = emit_col
	status_mat.emission_energy_multiplier = 1.65

	# Main machined cylindrical housing
	var body := MeshInstance3D.new()
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = body_r * 0.94
	bcyl.bottom_radius = body_r
	bcyl.height = 0.42
	bcyl.radial_segments = 20
	body.mesh = bcyl
	body.material_override = mat_iron
	body.rotation_degrees.x = 90.0
	body.position = Vector3(0, 0, -0.14)
	root.add_child(body)

	# 3 anodized enamel radiator rings around cylinder
	for ring_z in [-0.28, -0.17, -0.06]:
		var cr := MeshInstance3D.new()
		var cc := CylinderMesh.new()
		cc.top_radius = body_r + 0.020
		cc.bottom_radius = body_r + 0.020
		cc.height = 0.036
		cc.radial_segments = 20
		cr.mesh = cc
		cr.material_override = mat_enamel
		cr.rotation_degrees.x = 90.0
		cr.position = Vector3(0, 0, ring_z)
		root.add_child(cr)

	# Sleek top & side rails + twin glowing laser-color energy strips
	_box(root, Vector3(0, body_r + 0.015, -0.13), Vector3(0.08, 0.032, 0.34), mat_brass, false)
	_box(root, Vector3(0, body_r + 0.036, -0.06), Vector3(0.05, 0.016, 0.18), status_mat, false)
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(sx * (body_r + 0.012), 0.0, -0.14), Vector3(0.022, 0.038, 0.32), status_mat, false)

	# Auto wall-mount flange or tapered cylindrical floor pedestal so emitters NEVER float!
	var near_wall := with_ped_collision and (
		absf(absf(pos.x) - room_half_w) <= 0.55
		or absf(absf(pos.z) - room_half_d) <= 0.55
	)
	if near_wall:
		var plate := MeshInstance3D.new()
		var pc := CylinderMesh.new()
		pc.top_radius = body_r + 0.11
		pc.bottom_radius = body_r + 0.13
		pc.height = 0.07
		pc.radial_segments = 16
		plate.mesh = pc
		plate.material_override = mat_iron
		plate.rotation_degrees.x = 90.0
		plate.position = Vector3(0, 0, -0.37)
		root.add_child(plate)
		var rim := MeshInstance3D.new()
		var rt := TorusMesh.new()
		rt.inner_radius = body_r + 0.085
		rt.outer_radius = body_r + 0.105
		rim.mesh = rt
		rim.material_override = mat_brass
		rim.rotation_degrees.x = 90.0
		rim.position = Vector3(0, 0, -0.335)
		root.add_child(rim)
	else:
		var ped_h := pos.y - body_r
		if ped_h > 0.1:
			var col_m := MeshInstance3D.new()
			var col_c := CylinderMesh.new()
			col_c.top_radius = 0.055
			col_c.bottom_radius = 0.075
			col_c.height = ped_h
			col_c.radial_segments = 16
			col_m.mesh = col_c
			col_m.material_override = mat_iron
			col_m.position = Vector3(0, -body_r - ped_h * 0.5, -0.14)
			root.add_child(col_m)
			var base_m := MeshInstance3D.new()
			var base_c := CylinderMesh.new()
			base_c.top_radius = 0.21
			base_c.bottom_radius = 0.24
			base_c.height = 0.075
			base_c.radial_segments = 20
			base_m.mesh = base_c
			base_m.material_override = mat_enamel
			base_m.position = Vector3(0, -pos.y + 0.038, -0.14)
			root.add_child(base_m)
			var neck := MeshInstance3D.new()
			var nc := CylinderMesh.new()
			nc.top_radius = 0.082
			nc.bottom_radius = 0.072
			nc.height = 0.055
			neck.mesh = nc
			neck.material_override = mat_brass
			neck.position = Vector3(0, -body_r - 0.02, -0.14)
			root.add_child(neck)
			if with_ped_collision:
				_box(root, Vector3(0, -body_r - ped_h * 0.5, -0.14), Vector3(0.14, ped_h, 0.14), mat_iron, true)

	# Stepped collimator barrel: brass focus ring + dark nozzle shroud + glowing muzzle ring
	var barrel := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = barrel_r
	cyl.bottom_radius = barrel_r + 0.022
	cyl.height = 0.18
	cyl.radial_segments = 20
	barrel.mesh = cyl
	barrel.material_override = mat_brass
	barrel.rotation_degrees.x = 90.0
	barrel.position = Vector3(0, 0, 0.14)
	root.add_child(barrel)

	var muzzle_ring := MeshInstance3D.new()
	var mt := TorusMesh.new()
	mt.inner_radius = barrel_r * 0.80
	mt.outer_radius = barrel_r * 1.06
	muzzle_ring.mesh = mt
	muzzle_ring.material_override = mat_iron
	muzzle_ring.rotation_degrees.x = 90.0
	muzzle_ring.position = Vector3(0, 0, 0.245)
	root.add_child(muzzle_ring)

	var lens := MeshInstance3D.new()
	var lens_mesh := CylinderMesh.new()
	lens_mesh.top_radius = maxf(0.062, beam_radius)
	lens_mesh.bottom_radius = maxf(0.062, beam_radius)
	lens_mesh.height = 0.02
	lens.mesh = lens_mesh
	var lmat := StandardMaterial3D.new()
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lmat.albedo_color = Color(emit_col.r * 1.4, emit_col.g * 1.4, emit_col.b * 1.4, 1.0)
	lens.material_override = lmat
	lens.rotation_degrees.x = 90.0
	lens.position = Vector3(0, 0, 0.25)
	root.add_child(lens)
	return {"status_mat": status_mat, "lens_mat": lmat}


func _add_emitter(pos: Vector3, dir: Vector3, beam_radius := 0.018, beam_div := 0.0, spectrum := Vector3.ONE) -> void:
	var root := Node3D.new()
	root.position = pos
	chamber_root.add_child(root)
	var target_dir := dir.normalized()
	if target_dir.is_equal_approx(Vector3.BACK):
		root.rotation_degrees.y = 0.0
	elif target_dir.is_equal_approx(Vector3.FORWARD):
		root.rotation_degrees.y = 180.0
	elif target_dir.is_equal_approx(Vector3.RIGHT):
		root.rotation_degrees.y = 90.0
	elif target_dir.is_equal_approx(Vector3.LEFT):
		root.rotation_degrees.y = -90.0
	else:
		root.look_at(pos - target_dir, Vector3.UP)

	var emit_col := Solver.spectrum_to_color(spectrum) if not spectrum.is_equal_approx(Vector3.ONE) else BEAM_COLOR
	_build_emitter_visuals(root, pos, beam_radius, emit_col, true)

	var muzzle := Node3D.new()
	muzzle.position = Vector3(0, 0, 0.275)
	root.add_child(muzzle)

	emitters.append({
		"origin_node": muzzle,
		"dir": target_dir,
		"spectrum": spectrum,
		"color": emit_col,
		"radius": beam_radius,
		"divergence": beam_div,
	})


func _add_turntable_mirror(id: String, pos: Vector3, start_deg: float, step_deg: float) -> void:
	var mount := Node3D.new()
	mount.name = "Mirror_%s" % id
	mount.position = pos
	mount.rotation_degrees.y = start_deg
	chamber_root.add_child(mount)

	_build_mirror_visual(mount, Vector2(0.36, 0.28), true)
	surfaces.append(Solver.OpticalSurface.new(id, "mirror", mount, Vector2(0.36, 0.28), 0.022))

	var inter := _make_interactable(mount, id, "旋转反射镜  [E] 顺时针 (+%d°)  /  [Q / 右键] 逆时针" % int(step_deg), Vector3(0.86, 0.85, 0.65))
	controls[id] = {
		"type": "turntable",
		"node": mount,
		"angle": start_deg,
		"step": step_deg,
		"tween": null,
		"interactable": inter,
	}


func _add_rail_mirror(id: String, rail_origin: Vector3, axis: Vector3, min_off: float, max_off: float, step: float, start_off: float, fixed_yaw: float) -> void:
	var carriage := Node3D.new()
	carriage.name = "RailMirror_%s" % id
	carriage.position = rail_origin + axis.normalized() * start_off
	chamber_root.add_child(carriage)

	_box(carriage, Vector3(0, -0.224, 0), Vector3(0.42, 0.028, 0.42), mat_brass, false)

	var mirror_head := Node3D.new()
	mirror_head.rotation_degrees.y = fixed_yaw
	carriage.add_child(mirror_head)
	_build_mirror_visual(mirror_head, Vector2(0.38, 0.28), false)

	surfaces.append(Solver.OpticalSurface.new(id, "mirror", mirror_head, Vector2(0.38, 0.28), 0.022))

	var inter := _make_interactable(carriage, id, "滑轨反射镜  [E] 右移  /  [Q / 右键] 左移", Vector3(0.88, 0.90, 0.88))
	controls[id] = {
		"type": "rail",
		"node": carriage,
		"origin": rail_origin,
		"axis": axis.normalized(),
		"min": min_off,
		"max": max_off,
		"step": step,
		"offset": start_off,
		"tween": null,
		"interactable": inter,
	}


func _add_corner_reflector(id: String, rail_origin: Vector3, axis: Vector3, min_off: float, max_off: float, step: float, start_off: float) -> void:
	var carriage := Node3D.new()
	carriage.name = "CornerReflector_%s" % id
	carriage.position = rail_origin + axis.normalized() * start_off
	chamber_root.add_child(carriage)

	_box(carriage, Vector3(0, -0.224, 0.22), Vector3(0.56, 0.028, 0.68), mat_brass, false)
	_box(carriage, Vector3(0, 0.0, -0.02), Vector3(0.08, 0.44, 0.08), mat_brass, false)

	var arm_half := 0.65
	var s := sqrt(0.5)

	var left_wing := Node3D.new()
	left_wing.position = Vector3(-arm_half * s, 0.0, arm_half * s)
	left_wing.rotation_degrees.y = 45.0
	carriage.add_child(left_wing)
	_build_mirror_visual(left_wing, Vector2(arm_half, 0.28), false)
	surfaces.append(Solver.OpticalSurface.new(id + "_L", "mirror", left_wing, Vector2(arm_half, 0.28), 0.022))

	var right_wing := Node3D.new()
	right_wing.position = Vector3(arm_half * s, 0.0, arm_half * s)
	right_wing.rotation_degrees.y = -45.0
	carriage.add_child(right_wing)
	_build_mirror_visual(right_wing, Vector2(arm_half, 0.28), false)
	surfaces.append(Solver.OpticalSurface.new(id + "_R", "mirror", right_wing, Vector2(arm_half, 0.28), 0.022))

	var inter := _make_interactable(carriage, id, "90° 直角双面反射器  [E] 右移  /  [Q / 右键] 左移", Vector3(1.9, 0.85, 1.15))
	inter.position = Vector3(0, 0, 0.42)
	controls[id] = {
		"type": "rail",
		"node": carriage,
		"origin": rail_origin,
		"axis": axis.normalized(),
		"min": min_off,
		"max": max_off,
		"step": step,
		"offset": start_off,
		"tween": null,
		"interactable": inter,
	}


func _build_mirror_visual(parent: Node3D, half: Vector2, with_turntable: bool) -> void:
	var w := half.x * 2.0
	var vis_hy := minf(half.y, 0.205)
	var h := vis_hy * 2.0
	_box(parent, Vector3(0, 0, 0.012), Vector3(w, h, 0.02), mat_mirror_face, false)
	_box(parent, Vector3(0, 0, -0.022), Vector3(w + 0.04, h + 0.04, 0.040), mat_enamel, false)
	# Non-overlapping brass rim frame (left/right bars fit cleanly between top/bottom bars)
	_box(parent, Vector3(0, vis_hy + 0.015, 0.004), Vector3(w + 0.06, 0.03, 0.045), mat_brass, false)
	_box(parent, Vector3(0, -vis_hy - 0.015, 0.004), Vector3(w + 0.06, 0.03, 0.045), mat_brass, false)
	_box(parent, Vector3(-half.x - 0.015, 0, 0.004), Vector3(0.03, h, 0.044), mat_brass, false)
	_box(parent, Vector3(half.x + 0.015, 0, 0.004), Vector3(0.03, h, 0.044), mat_brass, false)

	if with_turntable:
		var base := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.24
		cyl.bottom_radius = 0.27
		cyl.height = 0.028
		base.mesh = cyl
		base.material_override = mat_brass
		base.position = Vector3(0, -0.224, 0)
		parent.add_child(base)
		_box(parent, Vector3(0, -0.205, 0.20), Vector3(0.04, 0.018, 0.10), mat_brass, false)


func _add_turntable_splitter(id: String, pos: Vector3, start_deg: float, step_deg: float) -> void:
	var mount := Node3D.new()
	mount.name = "Splitter_%s" % id
	mount.position = pos
	mount.rotation_degrees.y = start_deg
	chamber_root.add_child(mount)

	_build_splitter_visual(mount, Vector2(0.38, 0.28), true)
	surfaces.append(Solver.OpticalSurface.new(id, "splitter", mount, Vector2(0.38, 0.28), 0.0))

	var inter := _make_interactable(mount, id, "50/50 分光镜  [E] 顺时针 (+%d°)  /  [Q / 右键] 逆时针" % int(step_deg), Vector3(0.88, 0.85, 0.65))
	controls[id] = {
		"type": "turntable",
		"node": mount,
		"angle": start_deg,
		"step": step_deg,
		"tween": null,
		"interactable": inter,
	}


func _add_dichroic_splitter(id: String, pos: Vector3, start_deg: float, step_deg: float, start_coat: String, swappable: bool) -> void:
	var mount := Node3D.new()
	mount.name = "Dichroic_%s" % id
	mount.position = pos
	mount.rotation_degrees.y = start_deg
	chamber_root.add_child(mount)

	var half := Vector2(0.38, 0.28)
	var w := half.x * 2.0
	var vis_hy := 0.205
	var h := vis_hy * 2.0
	var glass := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(w, h, 0.018)
	glass.mesh = gbox
	var gmat := StandardMaterial3D.new()
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gmat.roughness = 0.06
	gmat.metallic = 0.35
	gmat.emission_enabled = true
	glass.material_override = gmat
	mount.add_child(glass)

	# Non-overlapping open brass frame + colored top badge bar (cleanly above Y=0.96 bench top!)
	_box(mount, Vector3(0, vis_hy + 0.015, 0), Vector3(w + 0.06, 0.03, 0.042), mat_brass, false)
	_box(mount, Vector3(0, -vis_hy - 0.015, 0), Vector3(w + 0.06, 0.03, 0.042), mat_brass, false)
	_box(mount, Vector3(-half.x - 0.015, 0, 0), Vector3(0.03, h, 0.040), mat_brass, false)
	_box(mount, Vector3(half.x + 0.015, 0, 0), Vector3(0.03, h, 0.040), mat_brass, false)

	var badge_mat := StandardMaterial3D.new()
	badge_mat.emission_enabled = true
	_box(mount, Vector3(0, vis_hy + 0.048, 0), Vector3(w * 0.65, 0.032, 0.044), badge_mat, false)

	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.24
	cyl.bottom_radius = 0.27
	cyl.height = 0.026
	base.mesh = cyl
	base.material_override = mat_brass
	base.position = Vector3(0, -0.224, 0)
	mount.add_child(base)

	var surf := Solver.OpticalSurface.new(id, "splitter", mount, half, 0.0)
	surfaces.append(surf)

	var inter := _make_interactable(mount, id, "", Vector3(0.88, 0.90, 0.65))
	var ctrl := {
		"type": "turntable",
		"node": mount,
		"angle": start_deg,
		"step": step_deg,
		"tween": null,
		"interactable": inter,
		"surface": surf,
		"glass_mat": gmat,
		"badge_mat": badge_mat,
		"coat": start_coat,
		"swappable": swappable,
	}
	_apply_dichroic_visual(ctrl)
	controls[id] = ctrl


func _apply_dichroic_visual(ctrl: Dictionary) -> void:
	var coat: String = ctrl["coat"]
	var surf: DlcOpticsSolver.OpticalSurface = ctrl["surface"]
	var gmat: StandardMaterial3D = ctrl["glass_mat"]
	var bmat: StandardMaterial3D = ctrl["badge_mat"]
	if coat == "all":
		surf.kind = "splitter"
		gmat.albedo_color = Color(0.55, 0.92, 1.0, 0.36)
		gmat.emission = Color(0.25, 0.58, 0.68)
		gmat.emission_energy_multiplier = 0.28
		bmat.albedo_color = Color(0.75, 0.92, 0.96)
		bmat.emission = Color(0.65, 0.88, 0.95)
		bmat.emission_energy_multiplier = 0.55
	else:
		surf.kind = "dichroic"
		var rmask: Vector3 = FILTER_MASKS.get(coat, Vector3(1.0, 0.0, 0.0))
		surf.reflect_mask = rmask
		var rcol := Solver.spectrum_to_color(rmask)
		gmat.albedo_color = Color(rcol, 0.42)
		gmat.emission = rcol
		gmat.emission_energy_multiplier = 0.42
		bmat.albedo_color = rcol
		bmat.emission = rcol
		bmat.emission_energy_multiplier = 1.0
	var inter: SiteInteractable = ctrl["interactable"]
	var cname: String = String(DICHROIC_NAMES.get(coat, coat))
	if bool(ctrl["swappable"]):
		inter.station_name = "二向色分光镜 [%s]  [E/Q] 旋转  /  [F] 切换滤膜" % cname
	else:
		inter.station_name = "二向色分光镜 [%s]  [E] 顺时针  /  [Q / 右键] 逆时针" % cname
	if player.target == inter:
		ui.set_prompt(inter.station_name)


func _cycle_dichroic_coat(id: String) -> void:
	if not controls.has(id) or _is_locked_by_remote_partner(id):
		return
	var ctrl: Dictionary = controls[id]
	if sandbox_mode and sandbox_playtest and String(ctrl.get("lock_mode", "free")) == "locked":
		return
	_push_undo_state()
	if ctrl["type"] == "emitter":
		var cycle: Array[String] = ["white", "red", "green", "blue", "yellow", "cyan", "magenta"]
		var cur_c := String(ctrl.get("color_key", "white"))
		var idx := cycle.find(cur_c)
		ctrl["color_key"] = cycle[posmod(idx + 1, cycle.size())]
		_apply_sb_emitter_visual(ctrl)
		_refresh_element_info_labels()
		trace_dirty = true
		_coop_broadcast_single(id)
		return
	if ctrl["type"] == "receiver":
		var rcycle: Array[String] = ["any", "white", "red", "green", "blue", "yellow", "cyan", "magenta", "dark"]
		var cur_m := String(ctrl.get("rec_mode", "any"))
		var ridx := rcycle.find(cur_m)
		ctrl["rec_mode"] = rcycle[posmod(ridx + 1, rcycle.size())]
		_apply_sb_receiver_visual(ctrl)
		_refresh_element_info_labels()
		_refresh_sandbox_inspector_if_selected(id)
		trace_dirty = true
		_coop_broadcast_single(id)
		return
	if ctrl["type"] == "prism":
		ctrl["flip"] = -float(ctrl["flip"])
		_apply_prism_visual(ctrl)
		_refresh_element_info_labels()
		trace_dirty = true
		_coop_broadcast_single(id)
		return
	if ctrl["type"] == "polarizer":
		if bool(ctrl.get("free", false)):
			ctrl["axis"] = fposmod(float(ctrl["axis"]) + 45.0, 180.0)
			_apply_polarizer_visual(ctrl)
			_refresh_element_info_labels()
			trace_dirty = true
			_coop_broadcast_single(id)
		elif bool(ctrl.get("removable", false)):
			ctrl["enabled"] = not bool(ctrl["enabled"])
			_apply_polarizer_visual(ctrl)
			_refresh_element_info_labels()
			trace_dirty = true
			_coop_broadcast_single(id)
		return
	if ctrl["type"] == "hwp":
		ctrl["axis"] = fposmod(float(ctrl["axis"]) + 22.5, 180.0)
		_apply_hwp_visual(ctrl)
		_refresh_element_info_labels()
		trace_dirty = true
		_coop_broadcast_single(id)
		return
	if ctrl["type"] == "faraday":
		ctrl["enabled"] = not bool(ctrl["enabled"])
		_apply_faraday_visual(ctrl)
		_refresh_element_info_labels()
		trace_dirty = true
		_coop_broadcast_single(id)
		return
	if ctrl["type"] == "phase_plate":
		ctrl["enabled"] = not bool(ctrl["enabled"])
		_apply_phase_plate_visual(ctrl)
		_refresh_element_info_labels()
		trace_dirty = true
		_coop_broadcast_single(id)
		return
	if ctrl["type"] == "calcite":
		ctrl["flip"] = -float(ctrl["flip"])
		_apply_calcite_visual(ctrl)
		_refresh_element_info_labels()
		trace_dirty = true
		_coop_broadcast_single(id)
		return
	if not bool(ctrl.get("swappable", false)):
		return
	var idx := DICHROIC_CYCLE.find(String(ctrl["coat"]))
	if idx < 0:
		idx = 0
	ctrl["coat"] = DICHROIC_CYCLE[posmod(idx + 1, DICHROIC_CYCLE.size())]
	_apply_dichroic_visual(ctrl)
	_refresh_element_info_labels()
	_refresh_sandbox_inspector_if_selected(id)
	trace_dirty = true
	_coop_broadcast_single(id)


func _add_prism(id: String, pos: Vector3, start_offset: float, start_flip: float) -> void:
	var mount := Node3D.new()
	mount.name = "Prism_%s" % id
	mount.position = pos
	chamber_root.add_child(mount)

	# True equilateral triangular glass prism (height 0.42 sits cleanly above Y=0.96 bench top)
	var body := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.left_to_right = 0.5
	pm.size = Vector3(0.62, 0.54, 0.41)
	body.mesh = pm
	body.rotation_degrees.x = 90.0
	body.material_override = mat_prism_glass
	mount.add_child(body)

	# Top & bottom triangular brass caps cleanly separated from bench & glass
	for yoff in [-0.222, 0.222]:
		var cap := MeshInstance3D.new()
		var cm := PrismMesh.new()
		cm.left_to_right = 0.5
		cm.size = Vector3(0.65, 0.565, 0.026)
		cap.mesh = cm
		cap.rotation_degrees.x = 90.0
		cap.material_override = mat_brass
		cap.position = Vector3(0, yoff, 0)
		mount.add_child(cap)

	var surf := Solver.OpticalSurface.new(id, "prism", mount, Vector2(0.30, 0.28), 0.0)
	surf.prism_offset_deg = start_offset
	surf.prism_flip = start_flip
	surfaces.append(surf)

	var inter := _make_interactable(mount, id, "", Vector3(0.88, 0.90, 0.88))
	var ctrl := {
		"type": "prism",
		"node": mount,
		"surface": surf,
		"offset": start_offset,
		"flip": start_flip,
		"tween": null,
		"interactable": inter,
	}
	_apply_prism_visual(ctrl)
	controls[id] = ctrl


func _apply_prism_visual(ctrl: Dictionary) -> void:
	var off: float = float(ctrl["offset"])
	var flp: float = float(ctrl["flip"])
	var surf: DlcOpticsSolver.OpticalSurface = ctrl["surface"]
	surf.prism_offset_deg = off
	surf.prism_flip = flp
	var node: Node3D = ctrl["node"]
	node.rotation_degrees.y = (0.0 if flp > 0.0 else 180.0) + flp * off
	var side_text := "向北偏折" if flp > 0.0 else "向南偏折"
	var inter: SiteInteractable = ctrl["interactable"]
	inter.station_name = "色散三棱镜 [%s]  [E/Q] 调节偏角  /  [F] 翻转偏折方向" % side_text
	if player.target == inter:
		ui.set_prompt(inter.station_name)


func _add_polarizer(
	id: String,
	pos: Vector3,
	yaw_deg: float,
	start_axis: float,
	start_enabled: bool,
	interactive: bool,
	removable: bool
) -> void:
	var root := Node3D.new()
	root.name = "Polarizer_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	# Heavy slot pedestal base cleanly above Y=0.96 bench top
	_box(root, Vector3(0, -0.224, 0), Vector3(0.54, 0.026, 0.14), mat_brass, false)
	if not interactive:
		_box(root, Vector3(0, 0.255, 0), Vector3(0.46, 0.04, 0.10), mat_iron, false)

	# Outer circular brass/iron ring is ALWAYS visible (never vanishes when turned OFF!)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.195
	torus.outer_radius = 0.225
	ring.mesh = torus
	ring.material_override = mat_brass if interactive else mat_iron
	ring.rotation_degrees.x = 90.0
	root.add_child(ring)

	# Top status indicator bar (glows cyan when ON, dark when OFF)
	var status_mat := StandardMaterial3D.new()
	status_mat.emission_enabled = true
	if interactive:
		_box(root, Vector3(0, 0.255, 0), Vector3(0.24, 0.035, 0.045), status_mat, false)

	# Rotating inner grating & tinted glass (toggles ON/OFF via F while outer ring stays!)
	var wheel := Node3D.new()
	root.add_child(wheel)

	var disc := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 0.195
	dcyl.bottom_radius = 0.195
	dcyl.height = 0.014
	disc.mesh = dcyl
	disc.rotation_degrees.x = 90.0
	var pmat := StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pmat.albedo_color = Color(0.18, 0.26, 0.32, 0.44)
	pmat.roughness = 0.15
	disc.material_override = pmat
	wheel.add_child(disc)

	# 7 parallel vertical bars at axis=0° so polarization direction is crystal clear in 3D!
	for i in range(-3, 4):
		var bx := float(i) * 0.052
		var bar_h := 2.0 * sqrt(maxf(0.01, 0.188 * 0.188 - bx * bx))
		_box(wheel, Vector3(bx, 0.0, 0.0), Vector3(0.012, bar_h, 0.022), mat_brass, false)

	var surf := Solver.OpticalSurface.new(id, "polarizer", root, Vector2(0.30, 0.30), 0.0)
	surf.double_sided = true
	surf.pol_axis_deg = start_axis
	surf.pol_enabled = start_enabled
	surfaces.append(surf)

	var ctrl := {
		"type": "polarizer",
		"node": root,
		"wheel": wheel,
		"status_mat": status_mat,
		"surface": surf,
		"axis": start_axis,
		"enabled": start_enabled,
		"removable": removable,
		"tween": null,
		"interactable": null,
	}
	_apply_polarizer_visual(ctrl)

	if interactive:
		var inter := _make_interactable(root, id, "", Vector3(0.84, 0.88, 0.65))
		ctrl["interactable"] = inter
		_apply_polarizer_visual(ctrl)
		controls[id] = ctrl


func _apply_polarizer_visual(ctrl: Dictionary) -> void:
	var axis: float = fposmod(float(ctrl["axis"]), 180.0)
	var enabled: bool = bool(ctrl["enabled"])
	var surf: DlcOpticsSolver.OpticalSurface = ctrl["surface"]
	surf.pol_axis_deg = axis
	surf.pol_enabled = enabled
	var wheel: Node3D = ctrl["wheel"]
	wheel.visible = enabled
	wheel.rotation_degrees.z = -axis
	var smat: StandardMaterial3D = ctrl.get("status_mat")
	if smat != null:
		if enabled:
			smat.albedo_color = BEAM_COLOR
			smat.emission = BEAM_COLOR
			smat.emission_energy_multiplier = 1.0
		else:
			smat.albedo_color = Color(0.22, 0.25, 0.26)
			smat.emission_energy_multiplier = 0.0
	var inter: SiteInteractable = ctrl.get("interactable")
	if inter != null:
		var dir_str := "已关闭 · 透光"
		if enabled:
			if is_equal_approx(axis, 0.0):
				dir_str = "0° 竖栅栏 ↕"
			elif is_equal_approx(axis, 45.0):
				dir_str = "45° 斜栅栏 ⤢"
			elif is_equal_approx(axis, 90.0):
				dir_str = "90° 横栅栏 ↔"
			else:
				dir_str = "135° 斜栅栏 ⤡"
		if bool(ctrl.get("free", false)):
			inter.station_name = "便携偏振片 [%s]  [左键/G] 搬运  |  [E/Q/滚轮] 转向  |  [F] 切偏振轴 (+45°)" % dir_str
		elif bool(ctrl["removable"]):
			var toggle_str := "[F] 关闭偏振" if enabled else "[F] 开启偏振"
			inter.station_name = "偏振片 [%s]  [E/Q] 旋转45°  /  %s" % [dir_str, toggle_str]
		else:
			inter.station_name = "偏振片 [%s]  [E] 顺时针 (+45°)  /  [Q / 右键] 逆时针" % dir_str
		if player.target == inter:
			ui.set_prompt(inter.station_name)


func _add_pbs(id: String, pos: Vector3, yaw_deg: float) -> void:
	# Polarizing Beam Splitter Cube: glass cube + internal 45° diagonal splitting plane
	var root := Node3D.new()
	root.name = "PBS_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	# Outer crystal cube rotated 45° relative to diagonal plane (cleanly above Y=0.96 bench top!)
	var cube_holder := Node3D.new()
	cube_holder.rotation_degrees.y = -45.0
	root.add_child(cube_holder)
	_box(cube_holder, Vector3.ZERO, Vector3(0.48, 0.41, 0.48), mat_prism_glass, false)
	# Top & bottom brass square rims lifted 3mm above bench top
	_box(cube_holder, Vector3(0, 0.222, 0), Vector3(0.52, 0.026, 0.52), mat_brass, false)
	_box(cube_holder, Vector3(0, -0.222, 0), Vector3(0.52, 0.026, 0.52), mat_brass, false)
	# 4 vertical brass corner protector posts framing the rotated glass cube
	var post_cyl := CylinderMesh.new()
	post_cyl.top_radius = 0.012
	post_cyl.bottom_radius = 0.012
	post_cyl.height = 0.416
	post_cyl.radial_segments = 10
	for sx in [-0.250, 0.250]:
		for sz in [-0.250, 0.250]:
			var post := MeshInstance3D.new()
			post.mesh = post_cyl
			post.material_override = mat_brass
			post.position = Vector3(sx, 0.0, sz)
			cube_holder.add_child(post)

	# Internal 45° diagonal polarizing splitting plane (stays cleanly inside glass cube)
	var diag := MeshInstance3D.new()
	var dbox := BoxMesh.new()
	dbox.size = Vector3(0.64, 0.39, 0.012)
	diag.mesh = dbox
	var dmat := StandardMaterial3D.new()
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dmat.albedo_color = Color(0.50, 0.85, 1.0, 0.45)
	dmat.emission_enabled = true
	dmat.emission = Color(0.35, 0.72, 1.0)
	dmat.emission_energy_multiplier = 0.55
	diag.material_override = dmat
	root.add_child(diag)

	var surf := Solver.OpticalSurface.new(id, "pbs", root, Vector2(0.34, 0.28), 0.0)
	surf.double_sided = true
	surfaces.append(surf)


func _add_hwp(id: String, pos: Vector3, yaw_deg: float, start_axis: float) -> void:
	# Half-Wave Plate (lambda/2): luminous violet-gold quartz disc + bold glowing gold fast-axis bar
	var root := Node3D.new()
	root.name = "HWP_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	_box(root, Vector3(0, -0.224, 0), Vector3(0.54, 0.026, 0.14), mat_brass, false)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.195
	torus.outer_radius = 0.225
	ring.mesh = torus
	ring.material_override = mat_brass
	ring.rotation_degrees.x = 90.0
	root.add_child(ring)

	var wheel := Node3D.new()
	root.add_child(wheel)

	var disc := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 0.195
	dcyl.bottom_radius = 0.195
	dcyl.height = 0.018
	disc.mesh = dcyl
	disc.rotation_degrees.x = 90.0
	var hmat := StandardMaterial3D.new()
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	hmat.albedo_color = Color(0.68, 0.48, 0.96, 0.36)
	hmat.roughness = 0.06
	hmat.metallic = 0.25
	hmat.emission_enabled = true
	hmat.emission = Color(0.50, 0.34, 0.85)
	hmat.emission_energy_multiplier = 0.35
	disc.material_override = hmat
	wheel.add_child(disc)

	# Single bold glowing gold fast-axis bar across the crystal
	var axis_mat := StandardMaterial3D.new()
	axis_mat.albedo_color = Color("#f6cf7a")
	axis_mat.emission_enabled = true
	axis_mat.emission = Color("#f6cf7a")
	axis_mat.emission_energy_multiplier = 1.15
	_box(wheel, Vector3.ZERO, Vector3(0.028, 0.37, 0.032), axis_mat, false)

	var surf := Solver.OpticalSurface.new(id, "hwp", root, Vector2(0.30, 0.30), 0.0)
	surf.double_sided = true
	surf.pol_axis_deg = start_axis
	surfaces.append(surf)

	var inter := _make_interactable(root, id, "", Vector3(0.84, 0.88, 0.65))
	var ctrl := {
		"type": "hwp",
		"node": root,
		"wheel": wheel,
		"surface": surf,
		"axis": start_axis,
		"tween": null,
		"interactable": inter,
	}
	_apply_hwp_visual(ctrl)
	controls[id] = ctrl


func _apply_hwp_visual(ctrl: Dictionary) -> void:
	var axis: float = fposmod(float(ctrl["axis"]), 180.0)
	var surf: DlcOpticsSolver.OpticalSurface = ctrl["surface"]
	surf.pol_axis_deg = axis
	var wheel: Node3D = ctrl["wheel"]
	wheel.rotation_degrees.z = -axis
	var inter: SiteInteractable = ctrl["interactable"]
	inter.station_name = "半波片 λ/2 [快轴 %.1f° · 无损翻转]  [E] +22.5°  /  [Q / 右键] -22.5°" % axis
	if player.target == inter:
		ui.set_prompt(inter.station_name)


func _add_faraday(id: String, pos: Vector3, yaw_deg: float, start_enabled: bool) -> void:
	# Faraday Rotator: copper electromagnetic solenoid coils around glowing emerald-cyan terbium glass
	var root := Node3D.new()
	root.name = "Faraday_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	_box(root, Vector3(0, -0.224, 0), Vector3(0.64, 0.028, 0.54), mat_iron, false)

	# Central magneto-optic glass core cylinder
	var core := MeshInstance3D.new()
	var ccyl := CylinderMesh.new()
	ccyl.top_radius = 0.165
	ccyl.bottom_radius = 0.165
	ccyl.height = 0.42
	core.mesh = ccyl
	core.rotation_degrees.x = 90.0
	var cmat := StandardMaterial3D.new()
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.roughness = 0.08
	cmat.emission_enabled = true
	core.material_override = cmat
	root.add_child(core)

	# 4 heavy copper electromagnetic solenoid rings wrapped around the core (cleanly above bench!)
	var copper_mat := _std_mat(Color(0.76, 0.42, 0.22), 0.32, 0.85)
	for zoff in [-0.16, -0.055, 0.055, 0.16]:
		var coil := MeshInstance3D.new()
		var ct := TorusMesh.new()
		ct.inner_radius = 0.17
		ct.outer_radius = 0.215
		coil.mesh = ct
		coil.material_override = copper_mat
		coil.rotation_degrees.x = 90.0
		coil.position = Vector3(0, 0, zoff)
		root.add_child(coil)

	# Machined iron end-flanges + mounting foot-brackets (clear of 0.165 optical core & bench top)
	var flange_torus := TorusMesh.new()
	flange_torus.inner_radius = 0.168
	flange_torus.outer_radius = 0.224
	for fz in [-0.226, 0.226]:
		var flange := MeshInstance3D.new()
		flange.mesh = flange_torus
		flange.material_override = mat_iron
		flange.rotation_degrees.x = 90.0
		flange.position = Vector3(0.0, 0.0, fz)
		root.add_child(flange)
		for fx in [-0.215, 0.215]:
			_box(root, Vector3(fx, -0.163, fz), Vector3(0.052, 0.092, 0.034), mat_iron, false)

	# Subtle twin copper bus-bars + brass terminal lugs + feeder posts along coil flanks
	for bx in [-0.238, 0.238]:
		_box(root, Vector3(bx, -0.045, 0.0), Vector3(0.022, 0.026, 0.436), copper_mat, false)
		_box(root, Vector3(bx, -0.134, 0.0), Vector3(0.020, 0.150, 0.024), copper_mat, false)
		for lz in [-0.224, 0.224]:
			_box(root, Vector3(bx, -0.045, lz), Vector3(0.032, 0.036, 0.024), mat_brass, false)

	# Glowing status indicator ring centered on the solenoid housing
	var status_ring := MeshInstance3D.new()
	status_ring.name = "StatusRing"
	var st_torus := TorusMesh.new()
	st_torus.inner_radius = 0.216
	st_torus.outer_radius = 0.232
	status_ring.mesh = st_torus
	status_ring.rotation_degrees.x = 90.0
	var smat := StandardMaterial3D.new()
	smat.roughness = 0.20
	smat.metallic = 0.35
	smat.emission_enabled = true
	status_ring.material_override = smat
	root.add_child(status_ring)

	var surf := Solver.OpticalSurface.new(id, "faraday", root, Vector2(0.28, 0.28), 0.0)
	surf.double_sided = true
	surf.pol_axis_deg = 45.0
	surf.pol_enabled = start_enabled
	surfaces.append(surf)

	var inter := _make_interactable(root, id, "", Vector3(0.84, 0.88, 0.72))
	var ctrl := {
		"type": "faraday",
		"node": root,
		"core_mat": cmat,
		"surface": surf,
		"enabled": start_enabled,
		"tween": null,
		"interactable": inter,
	}
	_apply_faraday_visual(ctrl)
	controls[id] = ctrl


func _apply_faraday_visual(ctrl: Dictionary) -> void:
	var enabled: bool = bool(ctrl["enabled"])
	var surf: DlcOpticsSolver.OpticalSurface = ctrl["surface"]
	surf.pol_enabled = enabled
	var cmat: StandardMaterial3D = ctrl["core_mat"]
	if enabled:
		cmat.albedo_color = Color(0.28, 0.96, 0.72, 0.48)
		cmat.emission = Color(0.20, 0.95, 0.68)
		cmat.emission_energy_multiplier = 0.95
	else:
		cmat.albedo_color = Color(0.25, 0.34, 0.34, 0.32)
		cmat.emission_energy_multiplier = 0.0
	var root_node: Node3D = ctrl.get("node")
	var ring_mi := root_node.get_node_or_null("StatusRing") as MeshInstance3D if root_node != null else null
	if ring_mi != null and ring_mi.material_override is StandardMaterial3D:
		var rmat := ring_mi.material_override as StandardMaterial3D
		if enabled:
			rmat.albedo_color = Color(0.30, 1.0, 0.76)
			rmat.emission = Color(0.22, 1.0, 0.72)
			rmat.emission_energy_multiplier = 1.65
		else:
			rmat.albedo_color = Color(0.32, 0.28, 0.22)
			rmat.emission = Color(0.55, 0.36, 0.16)
			rmat.emission_energy_multiplier = 0.35
	var inter: SiteInteractable = ctrl["interactable"]
	var state_str := "磁场开启 · 往返叠加 +45°" if enabled else "磁场关闭 · 直通"
	inter.station_name = "法拉第旋转器 [%s]  [E / F] 开关磁场" % state_str
	if player.target == inter:
		_on_target_changed(inter.station_name)


func _add_phase_plate(id: String, pos: Vector3, yaw_deg: float, start_shift: bool, shift_deg: float = 180.0) -> void:
	# Sapphire-blue (180° pi) or Amber-gold (90° pi/2) Coherent Phase Shifter
	var root := Node3D.new()
	root.name = "PhasePlate_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	# Heavy brass base cleanly above bench top (Y=0.96)
	_box(root, Vector3(0, -0.224, 0), Vector3(0.46, 0.028, 0.22), mat_brass, false)
	# Twin side posts
	_box(root, Vector3(-0.21, 0.0, 0), Vector3(0.04, 0.41, 0.09), mat_iron, false)
	_box(root, Vector3(0.21, 0.0, 0), Vector3(0.04, 0.41, 0.09), mat_iron, false)
	# Precision machined brass outer caliper frame (clears iron posts, base, and 0.26x0.26 aperture)
	_box(root, Vector3(0.0, 0.218, 0.0), Vector3(0.49, 0.024, 0.068), mat_brass, false)
	_box(root, Vector3(0.0, -0.200, 0.0), Vector3(0.376, 0.018, 0.068), mat_brass, false)
	_box(root, Vector3(-0.239, 0.008, 0.0), Vector3(0.016, 0.396, 0.064), mat_brass, false)
	_box(root, Vector3(0.239, 0.008, 0.0), Vector3(0.016, 0.396, 0.064), mat_brass, false)
	# 4 corner alignment pins around the quartz waveplate
	var pin_cyl := CylinderMesh.new()
	pin_cyl.top_radius = 0.013
	pin_cyl.bottom_radius = 0.013
	pin_cyl.height = 0.096
	pin_cyl.radial_segments = 10
	for px in [-0.184, 0.184]:
		for py in [-0.184, 0.184]:
			var pin := MeshInstance3D.new()
			pin.mesh = pin_cyl
			pin.material_override = mat_brass
			pin.rotation_degrees.x = 90.0
			pin.position = Vector3(px, py, 0.0)
			root.add_child(pin)

	var pmat := StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pmat.roughness = 0.06
	pmat.metallic = 0.25
	pmat.emission_enabled = true
	_box(root, Vector3.ZERO, Vector3(0.38, 0.38, 0.036), pmat, false)

	var top_lbl := Label3D.new()
	top_lbl.text = "0°"
	top_lbl.font_size = 44
	top_lbl.pixel_size = 0.0038
	top_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	top_lbl.modulate = Color("#46d8ff")
	top_lbl.outline_size = 8
	top_lbl.outline_modulate = Color("#0c1816")
	top_lbl.position = Vector3(0, 0.30, 0)
	root.add_child(top_lbl)

	var surf := Solver.OpticalSurface.new(id, "phase_plate", root, Vector2(0.26, 0.26), 0.0)
	surf.double_sided = true
	surf.pol_enabled = start_shift
	surf.phase_shift_deg = shift_deg
	surfaces.append(surf)

	var inter := _make_interactable(root, id, "", Vector3(0.76, 0.86, 0.65))
	var ctrl := {
		"type": "phase_plate",
		"node": root,
		"plate_mat": pmat,
		"top_lbl": top_lbl,
		"surface": surf,
		"enabled": start_shift,
		"shift_deg": shift_deg,
		"tween": null,
		"interactable": inter,
	}
	_apply_phase_plate_visual(ctrl)
	controls[id] = ctrl


func _apply_phase_plate_visual(ctrl: Dictionary) -> void:
	var enabled: bool = bool(ctrl["enabled"])
	var shift_deg: float = float(ctrl.get("shift_deg", 180.0))
	var is_quarter := absf(shift_deg - 90.0) < 1.0
	var surf: DlcOpticsSolver.OpticalSurface = ctrl["surface"]
	surf.pol_enabled = enabled
	surf.phase_shift_deg = shift_deg
	var pmat: StandardMaterial3D = ctrl["plate_mat"]
	var top_lbl: Label3D = ctrl["top_lbl"]
	if enabled:
		if is_quarter:
			pmat.albedo_color = Color(1.0, 0.78, 0.28, 0.52)
			pmat.emission = Color(1.0, 0.72, 0.22)
			pmat.emission_energy_multiplier = 1.05
			top_lbl.text = "π/2 (90°)"
			top_lbl.modulate = Color("#ffcf5c")
		else:
			pmat.albedo_color = Color(0.24, 0.78, 1.0, 0.52)
			pmat.emission = Color(0.18, 0.72, 1.0)
			pmat.emission_energy_multiplier = 1.05
			top_lbl.text = "π (180°)"
			top_lbl.modulate = Color("#46e0ff")
	else:
		pmat.albedo_color = Color(0.55, 0.68, 0.75, 0.22)
		pmat.emission = Color(0.15, 0.22, 0.28)
		pmat.emission_energy_multiplier = 0.15
		top_lbl.text = "0° (λ/4)" if is_quarter else "0°"
		top_lbl.modulate = Color("#a8c2c8")
	var inter: SiteInteractable = ctrl["interactable"]
	if bool(ctrl.get("free", false)):
		inter.station_name = "便携相移片 [%s]  [左键/G] 搬运  |  [E/Q/滚轮] 转向  |  [F] 切换 0° ↔ 180°" % ("180° π反相" if enabled else "0° 同相")
	elif is_quarter:
		inter.station_name = "λ/4 相移片 [%s]  [E / F] 切换 0° ↔ 90° (往返=180°)" % ("90° π/2" if enabled else "0° 同相")
	else:
		inter.station_name = "相位延迟片 [%s]  [E / F] 切换 0° ↔ 180° (π反相)" % ("180° π反相" if enabled else "0° 同相")
	if player.target == inter:
		_on_target_changed(inter.station_name)


func _add_calcite(id: String, pos: Vector3, yaw_deg: float, start_flip: float) -> void:
	# Birefringent Calcite Crystal: clear slightly skewed crystal block spanning the walk-off aperture
	var root := Node3D.new()
	root.name = "Calcite_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	var body := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(1.55, 0.42, 0.88)
	body.mesh = bmesh
	body.position = Vector3(0.0, 0.0, 0.44)
	var cmat := StandardMaterial3D.new()
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.albedo_color = Color(0.84, 0.94, 1.0, 0.30)
	cmat.roughness = 0.05
	cmat.metallic = 0.20
	cmat.emission_enabled = true
	cmat.emission = Color(0.32, 0.56, 0.72)
	cmat.emission_energy_multiplier = 0.22
	body.material_override = cmat
	root.add_child(body)

	# Brass top/bottom frame bars lifted cleanly above bench top (Y=0.96) to prevent Z-fighting
	_box(root, Vector3(0.0, 0.226, 0.44), Vector3(1.60, 0.028, 0.92), mat_brass, false)
	_box(root, Vector3(0.0, -0.223, 0.44), Vector3(1.60, 0.028, 0.92), mat_brass, false)
	# Sleek machined brass side cradle struts + longitudinal ribs (clear of Z optical apertures)
	for cx in [-0.790, 0.790]:
		for cz in [0.005, 0.875]:
			_box(root, Vector3(cx, 0.001, cz), Vector3(0.024, 0.418, 0.036), mat_brass, false)
		for cy in [-0.145, 0.145]:
			_box(root, Vector3(cx + signf(cx) * 0.006, cy, 0.44), Vector3(0.016, 0.024, 0.83), mat_brass, false)
	# Chamfered iron end-caps + brass fastener studs on outer X flanks
	for side in [-1.0, 1.0]:
		_box(root, Vector3(side * 0.818, 0.002, 0.44), Vector3(0.028, 0.37, 0.80), mat_iron, false)
		_box(root, Vector3(side * 0.841, 0.002, 0.44), Vector3(0.016, 0.28, 0.66), mat_iron, false)
		for fy in [-0.095, 0.095]:
			for fz in [0.20, 0.68]:
				_box(root, Vector3(side * 0.854, fy, fz), Vector3(0.008, 0.024, 0.024), mat_brass, false)

	var arrow := MeshInstance3D.new()
	var amesh := BoxMesh.new()
	amesh.size = Vector3(0.55, 0.035, 0.07)
	arrow.mesh = amesh
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color("#f6cf7a")
	amat.emission_enabled = true
	amat.emission = Color("#f6cf7a")
	amat.emission_energy_multiplier = 1.0
	arrow.material_override = amat
	arrow.position = Vector3(0.0, 0.262, 0.44)
	root.add_child(arrow)

	var surf := Solver.OpticalSurface.new(id, "calcite", root, Vector2(0.45, 0.28), 0.0)
	surf.double_sided = true
	surf.prism_flip = start_flip
	surfaces.append(surf)

	var inter := _make_interactable(root, id, "", Vector3(1.65, 0.85, 1.05))
	inter.position = Vector3(0.0, 0.0, 0.44)
	var ctrl := {
		"type": "calcite",
		"node": root,
		"arrow": arrow,
		"surface": surf,
		"flip": start_flip,
		"tween": null,
		"interactable": inter,
	}
	_apply_calcite_visual(ctrl)
	controls[id] = ctrl


func _apply_calcite_visual(ctrl: Dictionary) -> void:
	var flp: float = float(ctrl["flip"])
	var surf: DlcOpticsSolver.OpticalSurface = ctrl["surface"]
	surf.prism_flip = flp
	var arrow: Node3D = ctrl["arrow"]
	arrow.position.x = -0.35 * flp
	arrow.rotation_degrees.y = -35.0 * flp
	var dir_str := "向北偏移 (e光)" if flp > 0.0 else "向南偏移 (e光)"
	var inter: SiteInteractable = ctrl["interactable"]
	inter.station_name = "方解石双折射晶体 [%s]  [E / F] 翻转偏移方向" % dir_str
	if player.target == inter:
		_on_target_changed(inter.station_name)


func _add_rail_splitter(id: String, rail_origin: Vector3, axis: Vector3, min_off: float, max_off: float, step: float, start_off: float, fixed_yaw: float) -> void:
	var carriage := Node3D.new()
	carriage.name = "RailSplitter_%s" % id
	carriage.position = rail_origin + axis.normalized() * start_off
	chamber_root.add_child(carriage)

	_box(carriage, Vector3(0, -0.224, 0), Vector3(0.42, 0.028, 0.42), mat_brass, false)

	var head := Node3D.new()
	head.rotation_degrees.y = fixed_yaw
	carriage.add_child(head)
	_build_splitter_visual(head, Vector2(0.38, 0.28), false)

	surfaces.append(Solver.OpticalSurface.new(id, "splitter", head, Vector2(0.38, 0.28), 0.0))

	var inter := _make_interactable(carriage, id, "滑轨分光镜 (50/50)  [E] 右移  /  [Q / 右键] 左移", Vector3(0.88, 0.90, 0.88))
	controls[id] = {
		"type": "rail",
		"node": carriage,
		"origin": rail_origin,
		"axis": axis.normalized(),
		"min": min_off,
		"max": max_off,
		"step": step,
		"offset": start_off,
		"tween": null,
		"interactable": inter,
	}


func _build_splitter_visual(parent: Node3D, half: Vector2, with_turntable: bool) -> void:
	var w := half.x * 2.0
	var vis_hy := minf(half.y, 0.205)
	var h := vis_hy * 2.0
	# Semi-transparent half-silvered glass plate (open both sides, no opaque backplate!)
	_box(parent, Vector3.ZERO, Vector3(w, h, 0.016), mat_splitter_glass, false)
	# Non-overlapping open brass precision frame cleanly above bench top
	_box(parent, Vector3(0, vis_hy + 0.015, 0), Vector3(w + 0.06, 0.03, 0.042), mat_brass, false)
	_box(parent, Vector3(0, -vis_hy - 0.015, 0), Vector3(w + 0.06, 0.03, 0.042), mat_brass, false)
	_box(parent, Vector3(-half.x - 0.015, 0, 0), Vector3(0.03, h, 0.040), mat_brass, false)
	_box(parent, Vector3(half.x + 0.015, 0, 0), Vector3(0.03, h, 0.040), mat_brass, false)
	# Subtle diagonal corner ticks to distinguish beam splitter from plain glass
	_box(parent, Vector3(-half.x + 0.06, vis_hy - 0.05, 0), Vector3(0.09, 0.02, 0.03), mat_brass, false)
	_box(parent, Vector3(half.x - 0.06, -vis_hy + 0.05, 0), Vector3(0.09, 0.02, 0.03), mat_brass, false)

	if with_turntable:
		var base := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.24
		cyl.bottom_radius = 0.27
		cyl.height = 0.026
		base.mesh = cyl
		base.material_override = mat_brass
		base.position = Vector3(0, -0.224, 0)
		parent.add_child(base)
func _add_filter_slot(id: String, pos: Vector3, yaw_deg: float, start_key: String, interactive: bool) -> void:
	var root := Node3D.new()
	root.name = "FilterSlot_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	# Heavy brass U-slot housing cleanly above Y=0.96 bench top (no corner overlap!)
	_box(root, Vector3(0, -0.223, 0), Vector3(0.68, 0.028, 0.14), mat_brass, false)
	_box(root, Vector3(-0.31, 0.0, 0), Vector3(0.06, 0.41, 0.11), mat_brass, false)
	_box(root, Vector3(0.31, 0.0, 0), Vector3(0.06, 0.41, 0.11), mat_brass, false)
	if not interactive:
		_box(root, Vector3(0, 0.225, 0), Vector3(0.68, 0.04, 0.12), mat_iron, false)

	var glass := MeshInstance3D.new()
	var gbox := BoxMesh.new()
	gbox.size = Vector3(0.56, 0.40, 0.022)
	glass.mesh = gbox
	var gmat := StandardMaterial3D.new()
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gmat.roughness = 0.08
	gmat.metallic = 0.12
	gmat.emission_enabled = true
	glass.material_override = gmat
	root.add_child(glass)

	var surf := Solver.OpticalSurface.new(id, "filter", root, Vector2(0.30, 0.26), 0.0)
	surf.double_sided = true
	surfaces.append(surf)

	var ctrl := {
		"type": "filter",
		"node": root,
		"glass": glass,
		"glass_mat": gmat,
		"surface": surf,
		"key": start_key,
		"tween": null,
		"interactable": null,
	}
	_apply_filter_visual(ctrl, false)

	if interactive:
		var inter := _make_interactable(root, id, _filter_prompt(start_key), Vector3(0.84, 0.85, 0.65))
		ctrl["interactable"] = inter
		controls[id] = ctrl


func _filter_prompt(key: String) -> String:
	return "滤片插槽 [%s]  [E] 换下一片  /  [Q / 右键] 换上一片" % String(FILTER_NAMES.get(key, key))


func _apply_filter_visual(ctrl: Dictionary, animate: bool) -> void:
	var key: String = ctrl["key"]
	var mask: Vector3 = FILTER_MASKS.get(key, Vector3(1.0, 1.0, 1.0))
	var surf: DlcOpticsSolver.OpticalSurface = ctrl["surface"]
	surf.filter_mask = mask
	var glass: MeshInstance3D = ctrl["glass"]
	var gmat: StandardMaterial3D = ctrl["glass_mat"]
	if key == "clear":
		glass.hide()
	else:
		var col := Solver.spectrum_to_color(mask)
		gmat.albedo_color = Color(col, 0.48)
		gmat.emission = col
		gmat.emission_energy_multiplier = 0.35
		glass.show()
		if animate:
			glass.position.y = 0.24
			var tw := create_tween()
			tw.tween_property(glass, "position:y", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			ctrl["tween"] = tw
	var inter: SiteInteractable = ctrl.get("interactable")
	if inter != null:
		inter.station_name = _filter_prompt(key)
		if player.target == inter:
			ui.set_prompt(inter.station_name)


func _build_receiver_visuals(root: Node3D, mode: String, req_spec: Vector3, min_int: float, req_pol: float) -> Dictionary:
	# Shared 100% identical Precision Photodetector visuals for BOTH real campaign chambers AND Sandbox Lab!
	_box(root, Vector3(0, 0, -0.10), Vector3(0.84, 0.54, 0.08), mat_iron, false)
	_box(root, Vector3(0, 0, -0.04), Vector3(0.74, 0.45, 0.09), mat_enamel, false)
	for bx in [-0.36, 0.36]:
		for by in [-0.21, 0.21]:
			var bolt := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.020
			bc.bottom_radius = 0.020
			bc.height = 0.03
			bolt.mesh = bc
			bolt.material_override = mat_brass
			bolt.rotation_degrees.x = 90.0
			bolt.position = Vector3(bx, by, -0.055)
			root.add_child(bolt)

	var screen_mat := StandardMaterial3D.new()
	screen_mat.albedo_color = Color(0.04, 0.07, 0.08)
	screen_mat.roughness = 0.10
	screen_mat.metallic = 0.25
	screen_mat.emission_enabled = true
	screen_mat.emission = SOLVED_GREEN
	screen_mat.emission_energy_multiplier = 0.0
	_box(root, Vector3(0, 0, 0.015), Vector3(0.60, 0.36, 0.02), screen_mat, false)

	for cx in [-0.28, 0.28]:
		for cy in [-0.16, 0.16]:
			_box(root, Vector3(cx, cy, 0.024), Vector3(0.05, 0.012, 0.010), mat_brass, false)
			_box(root, Vector3(cx + (0.020 if cx > 0.0 else -0.020), cy - (0.018 if cy > 0.0 else -0.018), 0.024), Vector3(0.012, 0.048, 0.010), mat_brass, false)

	# Colored target bezel when receiver requires a specific RGB spectrum
	if req_spec.length_squared() > 0.01:
		var req_col := Solver.spectrum_to_color(req_spec)
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = req_col
		fmat.emission_enabled = true
		fmat.emission = req_col
		fmat.emission_energy_multiplier = 1.10
		_box(root, Vector3(0, 0.205, 0.026), Vector3(0.65, 0.028, 0.024), fmat, false)
		_box(root, Vector3(0, -0.205, 0.026), Vector3(0.65, 0.028, 0.024), fmat, false)
		_box(root, Vector3(-0.312, 0, 0.026), Vector3(0.028, 0.382, 0.022), fmat, false)
		_box(root, Vector3(0.312, 0, 0.026), Vector3(0.028, 0.382, 0.022), fmat, false)

	# Twin machined gold capacitor coils for High/Mid-Energy Receivers (min_intensity > 0)
	if min_int > 0.01:
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color("#f6cf7a")
		pmat.emission_enabled = true
		pmat.emission = Color("#f6cf7a")
		pmat.emission_energy_multiplier = 1.35
		for sx in [-0.455, 0.455]:
			var coil := MeshInstance3D.new()
			var cc := CylinderMesh.new()
			cc.top_radius = 0.026
			cc.bottom_radius = 0.026
			cc.height = 0.38
			cc.radial_segments = 14
			coil.mesh = cc
			coil.material_override = pmat
			coil.position = Vector3(sx, 0.0, 0.005)
			root.add_child(coil)
			for cy_cap in [-0.21, 0.21]:
				var cap := MeshInstance3D.new()
				var cap_c := CylinderMesh.new()
				cap_c.top_radius = 0.038
				cap_c.bottom_radius = 0.038
				cap_c.height = 0.055
				cap_c.radial_segments = 14
				cap.mesh = cap_c
				cap.material_override = mat_iron
				cap.position = Vector3(sx, cy_cap, 0.005)
				root.add_child(cap)

	if mode == "focused":
		var bull := MeshInstance3D.new()
		var bt := TorusMesh.new()
		bt.inner_radius = 0.045
		bt.outer_radius = 0.062
		bull.mesh = bt
		bull.material_override = mat_brass
		bull.rotation_degrees.x = 90.0
		bull.position = Vector3(0, 0, 0.03)
		root.add_child(bull)
		_box(root, Vector3(0, 0, 0.028), Vector3(0.32, 0.012, 0.008), mat_brass, false)
		_box(root, Vector3(0, 0, 0.030), Vector3(0.012, 0.28, 0.008), mat_brass, false)
	elif mode == "wide":
		var wring := MeshInstance3D.new()
		var wt := TorusMesh.new()
		wt.inner_radius = 0.18
		wt.outer_radius = 0.22
		wring.mesh = wt
		wring.material_override = mat_brass
		wring.rotation_degrees.x = 90.0
		wring.position = Vector3(0, 0, 0.03)
		root.add_child(wring)
		var mask := MeshInstance3D.new()
		var mc := CylinderMesh.new()
		mc.top_radius = 0.12
		mc.bottom_radius = 0.12
		mc.height = 0.015
		mask.mesh = mc
		mask.material_override = mat_baffle
		mask.rotation_degrees.x = 90.0
		mask.position = Vector3(0, 0, 0.028)
		root.add_child(mask)
	elif mode == "dark":
		var dmat := StandardMaterial3D.new()
		dmat.albedo_color = Color("#9b5cff")
		dmat.emission_enabled = true
		dmat.emission = Color("#7c3aff")
		dmat.emission_energy_multiplier = 0.95
		_box(root, Vector3(0, 0.205, 0.026), Vector3(0.66, 0.036, 0.025), dmat, false)
		_box(root, Vector3(0, -0.205, 0.026), Vector3(0.66, 0.036, 0.025), dmat, false)
		_box(root, Vector3(-0.312, 0, 0.026), Vector3(0.036, 0.374, 0.023), dmat, false)
		_box(root, Vector3(0.312, 0, 0.026), Vector3(0.036, 0.374, 0.023), dmat, false)
		var dlbl := Label3D.new()
		dlbl.text = "DARK"
		dlbl.font_size = 38
		dlbl.pixel_size = 0.0032
		dlbl.modulate = Color("#c89cff")
		dlbl.outline_size = 6
		dlbl.outline_modulate = Color("#12081e")
		dlbl.position = Vector3(0, 0, 0.035)
		root.add_child(dlbl)

	# Integrated Polarizer Grating Bars when receiver requires a specific polarization
	if mode != "dark" and req_pol >= 0.0:
		var pol_holder := Node3D.new()
		pol_holder.position = Vector3(0, 0, 0.030)
		pol_holder.rotation_degrees.z = -req_pol
		root.add_child(pol_holder)
		var gmat_p := StandardMaterial3D.new()
		gmat_p.albedo_color = Color("#58d8ff")
		gmat_p.metallic = 0.72
		gmat_p.roughness = 0.22
		gmat_p.emission_enabled = true
		gmat_p.emission = Color("#2898d8")
		gmat_p.emission_energy_multiplier = 0.55
		var bar_len := 0.30 if absf(fposmod(req_pol, 180.0) - 90.0) > 20.0 else 0.50
		for k in range(-2, 3):
			_box(pol_holder, Vector3(float(k) * 0.062, 0.0, 0.0), Vector3(0.011, bar_len, 0.010), gmat_p, false)
		var plbl := Label3D.new()
		var p_sym := "↕" if absf(fposmod(req_pol, 180.0)) < 10.0 else ("↔" if absf(fposmod(req_pol, 180.0) - 90.0) < 10.0 else "⤢")
		plbl.text = "%d° %s" % [int(round(req_pol)), p_sym]
		plbl.font_size = 30
		plbl.pixel_size = 0.0028
		plbl.modulate = Color("#7ce4ff")
		plbl.outline_size = 6
		plbl.outline_modulate = Color("#08141e")
		plbl.position = Vector3(0, -0.285, 0.035)
		root.add_child(plbl)

	# Integrated sleek top visor hood + glowing status LED strip
	_box(root, Vector3(0, 0.315, -0.02), Vector3(0.64, 0.075, 0.11), mat_iron, false)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = IDLE_AMBER
	ring_mat.emission_enabled = true
	ring_mat.emission = IDLE_AMBER
	ring_mat.emission_energy_multiplier = 1.35
	_box(root, Vector3(0, 0.315, 0.042), Vector3(0.54, 0.036, 0.025), ring_mat, false)

	var light := OmniLight3D.new()
	light.position = Vector3(0, 0, 0.35)
	light.light_color = IDLE_AMBER
	light.light_energy = 0.4
	light.omni_range = 3.2
	light.visible = not (OS.has_feature("web") or bool(settings.get("lite_geometry", false)))
	root.add_child(light)
	return {"screen_mat": screen_mat, "ring_mat": ring_mat, "light": light}


func _add_receiver(id: String, pos: Vector3, yaw_deg: float, mode := "any", min_r := 0.0, max_r := 10.0, req_spec := Vector3.ZERO, min_int := 0.0, req_pol := -1.0) -> void:
	var root := Node3D.new()
	root.name = "Receiver_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	var vis := _build_receiver_visuals(root, mode, req_spec, min_int, req_pol)
	var screen_mat: StandardMaterial3D = vis["screen_mat"]
	var ring_mat: StandardMaterial3D = vis["ring_mat"]
	var light: OmniLight3D = vis["light"]

	var surf := Solver.OpticalSurface.new(id, "receiver", root, Vector2(0.30, 0.22), 0.026)
	surf.receiver_mode = mode
	surf.min_radius = min_r
	surf.max_radius = max_r
	surf.min_intensity = min_int
	surf.required_spectrum = req_spec
	surf.required_pol = req_pol
	surfaces.append(surf)
	receivers[id] = {
		"screen_mat": screen_mat,
		"ring_mat": ring_mat,
		"light": light,
		"req_spec": req_spec,
		"pos": pos,
	}


# =============================================================================
# DIRECT 3D MANIPULATION
# =============================================================================
func _adjust_control(id: String, dir_sign: int) -> void:
	if not controls.has(id) or _is_locked_by_remote_partner(id):
		return
	var ctrl: Dictionary = controls[id]
	if sandbox_mode and sandbox_playtest and String(ctrl.get("lock_mode", "free")) == "locked":
		return
	_push_undo_state()
	var prev_tween: Tween = ctrl.get("tween")
	if prev_tween != null and prev_tween.is_running():
		prev_tween.kill()

	if ctrl["type"] == "turntable":
		var step: float = float(ctrl.get("step", 15.0))
		ctrl["angle"] = fposmod(float(ctrl["angle"]) - float(dir_sign) * step, 360.0)
		var node: Node3D = ctrl["node"]
		var target_rad := deg_to_rad(float(ctrl["angle"]))
		var start_rad := node.rotation.y
		var delta_rad := wrapf(target_rad - start_rad, -PI, PI)
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			node.rotation.y = start_rad + delta_rad * t
			trace_dirty = true
		, 0.0, 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ctrl["tween"] = tw

	elif ctrl["type"] == "rail":
		var next_off := clampf(float(ctrl["offset"]) + float(dir_sign) * float(ctrl["step"]), float(ctrl["min"]), float(ctrl["max"]))
		if is_equal_approx(next_off, float(ctrl["offset"])):
			return
		ctrl["offset"] = next_off
		var node: Node3D = ctrl["node"]
		var target_pos: Vector3 = (ctrl["origin"] as Vector3) + (ctrl["axis"] as Vector3) * next_off
		var start_pos := node.position
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			node.position = start_pos.lerp(target_pos, t)
			trace_dirty = true
		, 0.0, 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ctrl["tween"] = tw

	elif ctrl["type"] == "filter":
		var idx := FILTER_CYCLE.find(String(ctrl["key"]))
		if idx < 0:
			idx = 0
		var next_idx := posmod(idx + dir_sign, FILTER_CYCLE.size())
		ctrl["key"] = FILTER_CYCLE[next_idx]
		_apply_filter_visual(ctrl, true)
		trace_dirty = true

	elif ctrl["type"] == "prism":
		var next_off := clampf(float(ctrl["offset"]) + float(dir_sign) * 15.0, -30.0, 30.0)
		if is_equal_approx(next_off, float(ctrl["offset"])):
			return
		ctrl["offset"] = next_off
		_apply_prism_visual(ctrl)
		trace_dirty = true

	elif ctrl["type"] == "polarizer":
		if not bool(ctrl["enabled"]):
			ctrl["enabled"] = true
		else:
			ctrl["axis"] = fposmod(float(ctrl["axis"]) + float(dir_sign) * 45.0, 180.0)
		_apply_polarizer_visual(ctrl)
		trace_dirty = true

	elif ctrl["type"] == "hwp":
		ctrl["axis"] = fposmod(float(ctrl["axis"]) + float(dir_sign) * 22.5, 180.0)
		_apply_hwp_visual(ctrl)
		trace_dirty = true

	elif ctrl["type"] == "faraday":
		ctrl["enabled"] = not bool(ctrl["enabled"])
		_apply_faraday_visual(ctrl)
		trace_dirty = true
		if audio != null:
			audio.play("faraday", 0.04)
	elif ctrl["type"] == "phase_plate":
		ctrl["enabled"] = not bool(ctrl["enabled"])
		_apply_phase_plate_visual(ctrl)
		trace_dirty = true
		if audio != null:
			audio.play("switch", 0.04)
	elif ctrl["type"] == "calcite":
		ctrl["flip"] = -float(ctrl["flip"])
		_apply_calcite_visual(ctrl)
		trace_dirty = true
		if audio != null:
			audio.play("switch", 0.04)
	if audio != null and ctrl["type"] in ["turntable", "rail", "filter", "prism", "polarizer", "hwp"]:
		audio.play("rotate", 0.05)
	_refresh_element_info_labels()
	_coop_broadcast_single(id)
	if not carried_id.is_empty() and carried_id == id:
		_update_carry_prompt()


# =============================================================================
# RAY TRACING & VISUAL BEAM RENDERING
# =============================================================================
func _retrace() -> void:
	for b in beam_pool:
		b.hide()
	for c in core_pool:
		c.hide()
	for s in spot_pool:
		s.hide()

	var initial_rays: Array = []
	for em in emitters:
		var origin_node: Node3D = em["origin_node"]
		if not is_instance_valid(origin_node) or not origin_node.is_visible_in_tree():
			continue
		var em_dir: Vector3 = (origin_node.global_transform.basis.z).normalized() if bool(em.get("dynamic", false)) else (em["dir"] as Vector3)
		initial_rays.append(Solver.RayPacket.new(
			origin_node.global_position,
			em_dir,
			em.get("spectrum", Vector3(1.0, 1.0, 1.0)),
			1.0,
			0,
			float(em.get("radius", 0.018)),
			float(em.get("divergence", 0.0))
		))

	var active_surfaces: Array = []
	for s in surfaces:
		if s.node != null and is_instance_valid(s.node) and s.node.is_visible_in_tree():
			active_surfaces.append(s)
	var res := Solver.trace(get_world_3d().direct_space_state, initial_rays, active_surfaces, [player.get_rid()], coherent_mode)

	for i in mini(res.segments.size(), beam_pool.size()):
		var seg := res.segments[i]
		_place_cylinder(beam_pool[i], seg.start, seg.end, seg.color, seg.intensity, seg.start_radius, seg.end_radius, seg.polarized, seg.pol_angle_deg)
		_place_cylinder(core_pool[i], seg.start, seg.end, Color.WHITE, seg.intensity, seg.start_radius * 0.40, seg.end_radius * 0.40, seg.polarized, seg.pol_angle_deg)

	for i in mini(res.impact_points.size(), spot_pool.size()):
		var pt: Dictionary = res.impact_points[i]
		var sp := spot_pool[i]
		sp.global_position = pt["pos"]
		var r: float = float(pt.get("radius", 0.032))
		var sc := clampf(r / 0.032, 0.65, 6.5)
		sp.scale = Vector3(sc, sc, sc)
		(sp.material_override as StandardMaterial3D).albedo_color = pt["color"]
		sp.show()

	var all_hit := not receivers.is_empty()
	for rid in receivers.keys():
		var hit_info: Dictionary = res.hit_receivers.get(rid, {})
		var hit := not hit_info.is_empty()
		var satisfied := hit and bool(hit_info.get("satisfied", false))
		var rinfo: Dictionary = receivers[rid]
		var smat: StandardMaterial3D = rinfo["screen_mat"]
		var rmat: StandardMaterial3D = rinfo["ring_mat"]
		var rlight: OmniLight3D = rinfo["light"]
		if satisfied:
			var glow_col: Color = hit_info.get("color", SOLVED_GREEN) if (rinfo["req_spec"] as Vector3).length_squared() > 0.01 else SOLVED_GREEN
			smat.albedo_color = glow_col.darkened(0.30)
			smat.emission = glow_col
			smat.emission_energy_multiplier = 0.95
			rmat.albedo_color = SOLVED_GREEN
			rmat.emission = SOLVED_GREEN
			rlight.light_color = glow_col
			rlight.light_energy = 1.2
		elif hit:
			# Hit by beam, but wrong color or wrong beam width
			all_hit = false
			var arr_col: Color = hit_info.get("color", WARN_ORANGE)
			smat.albedo_color = arr_col.darkened(0.45)
			smat.emission = arr_col
			smat.emission_energy_multiplier = 0.40
			rmat.albedo_color = WARN_ORANGE
			rmat.emission = WARN_ORANGE
			rlight.light_color = arr_col
			rlight.light_energy = 0.65
		else:
			all_hit = false
			smat.albedo_color = Color(0.06, 0.09, 0.10)
			smat.emission_energy_multiplier = 0.0
			rmat.albedo_color = IDLE_AMBER
			rmat.emission = IDLE_AMBER
			rlight.light_color = IDLE_AMBER
			rlight.light_energy = 0.4

	all_receivers_satisfied = all_hit
	if initial_retrace_done and audio != null:
		var newly_locked := false
		for rid in receivers.keys():
			var now_sat := bool(res.hit_receivers.get(rid, {}).get("satisfied", false))
			if now_sat and not bool(prev_satisfied_receivers.get(rid, false)):
				newly_locked = true
			prev_satisfied_receivers[rid] = now_sat
		if newly_locked and not chamber_solved:
			audio.play("lock", 0.03)
	else:
		for rid in receivers.keys():
			prev_satisfied_receivers[rid] = bool(res.hit_receivers.get(rid, {}).get("satisfied", false))
		initial_retrace_done = true
	last_segments = res.segments
	last_hit_receivers = res.hit_receivers
	last_hit_surfaces = res.hit_surfaces
	_update_challenge_hud()


func _unlock_chamber() -> void:
	chamber_solved = true
	if is_instance_valid(ui):
		ui.set_touch_next_visible(true)
	if audio != null:
		audio.play("solved", 0.0)
	if sandbox_mode or custom_playtest_mode:
		if audio != null:
			audio.play("door", 0.02)
		if exit_lamp_mat != null:
			exit_lamp_mat.albedo_color = SOLVED_GREEN
			exit_lamp_mat.emission = SOLVED_GREEN
		if is_instance_valid(exit_door):
			var stw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			stw.tween_property(exit_door, "position", exit_door_open_pos, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if custom_playtest_mode:
			sandbox_level_solution = _capture_playtest_solution()
			sandbox_level_verified = true
			ui.show_solved_banner("★ 自定义测试室通关成功！已自动记录参考最优解 · 走进气闸门或按 [F5] 返回编辑器即可导出本地 JSON")
		else:
			ui.show_solved_banner("★ 自定义关卡通关成功！出口气闸已开启 · 按 Esc 可导出分享码")
		return
	if test_chamber_mode:
		if audio != null:
			audio.play("door", 0.02)
		if exit_lamp_mat != null:
			exit_lamp_mat.albedo_color = SOLVED_GREEN
			exit_lamp_mat.emission = SOLVED_GREEN
		if is_instance_valid(exit_door):
			var ttw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			ttw.tween_property(exit_door, "position", exit_door_open_pos, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		ui.show_solved_banner("★ 测试关卡通关成功！出口气闸已开启（可继续进入下一间测试室）")
		return
	if coop_chamber_mode:
		if audio != null:
			audio.play("door", 0.02)
		if exit_lamp_mat != null:
			exit_lamp_mat.albedo_color = SOLVED_GREEN
			exit_lamp_mat.emission = SOLVED_GREEN
		if is_instance_valid(exit_door):
			var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			tw.tween_property(exit_door, "position", exit_door_open_pos, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		for ed in extra_exit_doors:
			var elamp: StandardMaterial3D = ed.get("lamp_mat")
			if elamp != null:
				elamp.albedo_color = SOLVED_GREEN
				elamp.emission = SOLVED_GREEN
			var enode: Node3D = ed.get("node")
			if is_instance_valid(enode):
				var etw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
				etw.tween_property(enode, "position", ed["open_pos"], 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		# Also retract the central glass partition into the floor so both wings reunite!
		if is_instance_valid(coop_glass_wall):
			if coop_glass_wall is StaticBody3D:
				(coop_glass_wall as StaticBody3D).collision_layer = 0
			var gtw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
			gtw.tween_property(coop_glass_wall, "position:y", -2.3, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			gtw.tween_callback(coop_glass_wall.hide)
		ui.show_solved_banner("★ 双人协同通关成功！【%s】双翼气闸大门与玻璃幕墙已全部开启！" % CoopChambers.COOP_TITLES[current_coop_chamber])
		return
	if audio != null:
		audio.play("door", 0.02)
	var comp: Dictionary = records.get("completed", {})
	var cur_cid: String = Catalog.get_chamber_id(current_chamber)
	comp[cur_cid] = true
	records["completed"] = comp
	records["last_chamber_id"] = cur_cid
	_save_records()
	_push_progress_to_ui()
	if exit_lamp_mat != null:
		exit_lamp_mat.albedo_color = SOLVED_GREEN
		exit_lamp_mat.emission = SOLVED_GREEN
	if is_instance_valid(exit_door):
		var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_property(exit_door, "position", exit_door_open_pos, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if is_instance_valid(ui):
		ui.set_touch_next_visible(true)

	var total_port := _count_portable_stands()
	if total_port > 0:
		var par := Catalog.get_solution_data(current_chamber).size()
		var used := last_used_portable
		var rec_key := cur_cid
		var prev_best: int = int(get_chamber_record(current_chamber).get("best_used", 999))
		if not used_demo_this_run and used > 0 and used <= prev_best:
			var scode := export_share_code()
			records[rec_key] = {
				"best_used": used,
				"code": scode,
			}
			_save_records()
			_update_challenge_hud()
			if leaderboard != null:
				leaderboard.submit_record(cur_cid, used, par, scode)
				_submit_bilitoy_overall_board()
		if not used_demo_this_run and used > 0 and used < par:
			ui.show_solved_banner("★ 极简大师解法！仅用 %d 件（超越参考 %d 件）· 按 Esc 可复制分享码！" % [used, par])
		else:
			ui.show_solved_banner("光路校准通过（使用 %d 件 / 参考 %d 件）· 按 Esc 可复制分享码" % [used, par])
	else:
		ui.show_solved_banner("光路校准通过 · 出口气闸已开启")


func _count_portable_stands() -> int:
	var n := 0
	for ctrl in controls.values():
		if bool(ctrl.get("free", false)):
			n += 1
	return n


func _update_challenge_hud() -> void:
	if hub_mode:
		ui.set_challenge_info("", false, false)
		return
	if coop_chamber_mode or test_chamber_mode:
		return
	if sandbox_mode:
		var mode_txt := "自由光学实验室 · 试玩模式" if sandbox_playtest else "自由光学实验室 · 编辑模式（按 Tab 俯视 / B 解锁鼠标）"
		ui.set_challenge_info(mode_txt, false, false)
		return
	var total_port := _count_portable_stands()
	var rec := get_chamber_record(current_chamber)
	var has_best := rec.has("best_used")
	var stowed_count := 0
	var used_count := 0
	for cid in controls.keys():
		var ctrl: Dictionary = controls[cid]
		if bool(ctrl.get("free", false)):
			if bool(ctrl.get("stowed", false)):
				stowed_count += 1
			elif last_hit_surfaces.has(cid):
				used_count += 1
	last_used_portable = used_count
	if total_port > 0:
		var par := Catalog.get_solution_data(current_chamber).size()
		var best_u := int(rec.get("best_used", 0)) if has_best else 0
		var best_str := ""
		if has_best:
			best_str = "  |  最佳: %d ★" % best_u
		var wb_str := ""
		if leaderboard != null:
			var cur_cid := Catalog.get_chamber_id(current_chamber)
			var wb: int = leaderboard.get_world_best(cur_cid, best_u, par)
			if wb > 0 and wb < par:
				wb_str = "  |  全服最佳: %d 👑" % wb
		var stow_str := "  |  已收起: %d" % stowed_count if stowed_count > 0 else ""
		ui.set_challenge_info("已接入光路: %d / %d  (参考 %d)%s%s%s" % [used_count, total_port, par, best_str, wb_str, stow_str], has_best, stowed_count > 0)
	else:
		ui.set_challenge_info("", has_best, false)


func open_global_leaderboard(target_idx: int = -1) -> void:
	var ws_indices: Array[int] = [16, 17, 18, 31, 32, 33, 34]
	var ws_shorts := ["17 校准台", "18 质谱仪", "19 自由圣殿", "32 合束腔", "33 雷达站", "34 方解石", "35 偏振圣殿"]
	var sel_idx := target_idx
	if not ws_indices.has(sel_idx):
		sel_idx = current_chamber if ws_indices.has(current_chamber) else ws_indices[0]
	var workshops: Array = []
	var masters := 0
	for i in ws_indices.size():
		var widx: int = ws_indices[i]
		var rec := get_chamber_record(widx)
		var best_u := int(rec.get("best_used", 0)) if rec.has("best_used") else 0
		var par_u := Catalog.get_solution_data(widx).size()
		if best_u > 0 and best_u < par_u:
			masters += 1
		workshops.append({"idx": widx, "short": ws_shorts[i], "best": best_u, "par": par_u})
	var summary := {
		"selected_idx": sel_idx,
		"cleared": get_completed_campaign_count(),
		"total": CHAMBER_TITLES.size(),
		"masters": masters,
		"workshops": workshops,
	}
	var sel_cid := Catalog.get_chamber_id(sel_idx)
	var sel_rec := get_chamber_record(sel_idx)
	var sel_best := int(sel_rec.get("best_used", 0)) if sel_rec.has("best_used") else 0
	var sel_code := String(sel_rec.get("code", ""))
	var sel_par := Catalog.get_solution_data(sel_idx).size()
	var board: Dictionary = leaderboard.get_merged_board(sel_cid, sel_best, sel_code, sel_par) if leaderboard != null else {}
	var profile := {
		"name": leaderboard.player_name if leaderboard != null else "",
		"api_url": leaderboard.api_url if leaderboard != null else "",
		"mode_label": leaderboard.get_backend_mode_label() if leaderboard != null else "",
	}
	ui.open_leaderboard_panel(summary, board, profile)
	_fetch_leaderboard_for(sel_idx)


func _fetch_leaderboard_for(widx: int) -> void:
	if leaderboard == null:
		return
	var cid := Catalog.get_chamber_id(widx)
	var rec := get_chamber_record(widx)
	var best_u := int(rec.get("best_used", 0)) if rec.has("best_used") else 0
	var code_s := String(rec.get("code", ""))
	var par_u := Catalog.get_solution_data(widx).size()
	leaderboard.fetch_board(cid, best_u, code_s, par_u)


func _on_leaderboard_manual_submit(widx: int) -> void:
	if leaderboard == null:
		return
	var rec := get_chamber_record(widx)
	if not rec.has("best_used") or int(rec.get("best_used", 0)) <= 0:
		ui.show_solved_banner("该自由工坊暂无个人最佳纪录，通关后即可上传！")
		return
	var cid := Catalog.get_chamber_id(widx)
	var best_u := int(rec.get("best_used", 0))
	var code_s := String(rec.get("code", ""))
	var par_u := Catalog.get_solution_data(widx).size()
	leaderboard.submit_record(cid, best_u, par_u, code_s)


func _stow_portable(id: String) -> void:
	if not controls.has(id) or _is_locked_by_remote_partner(id):
		return
	if sandbox_mode and not sandbox_playtest:
		_on_sandbox_delete(id)
		return
	var ctrl: Dictionary = controls[id]
	if not bool(ctrl.get("free", false)):
		return
	_push_undo_state()
	if carried_id == id:
		_drop_portable()
	var node: Node3D = ctrl["node"]
	if not ctrl.has("home_pos"):
		ctrl["home_pos"] = node.position
	ctrl["stowed"] = true
	node.position = Vector3(node.position.x, -10.0, node.position.z)
	node.hide()
	var stow_name := _format_element_display_name(id, controls[id]) if controls.has(id) else id
	ui.set_prompt("已放弃/收起 %s（按 R 重置或 Esc 菜单恢复）" % stow_name)
	if audio != null:
		audio.play("stow", 0.04)
	trace_dirty = true
	_refresh_element_info_labels()
	_coop_broadcast_single(id)
	if not carried_id.is_empty() and carried_id == id:
		_update_carry_prompt()


func _on_restore_stowed() -> void:
	for cid in controls.keys():
		var ctrl: Dictionary = controls[cid]
		if bool(ctrl.get("stowed", false)):
			ctrl["stowed"] = false
			var node: Node3D = ctrl["node"]
			node.position = ctrl.get("home_pos", Vector3(0.0, OPTIC_Y, 0.0))
			node.show()
	trace_dirty = true
	_refresh_element_info_labels()


func export_share_code() -> String:
	if sandbox_mode:
		return export_sandbox_map_code()
	var state: Dictionary = {}
	for cid in controls.keys():
		var ctrl: Dictionary = controls[cid]
		var entry: Dictionary = {}
		var node: Node3D = ctrl["node"]
		if bool(ctrl.get("free", false)):
			entry["p"] = [snappedf(node.position.x, 0.001), snappedf(node.position.z, 0.001)]
			if bool(ctrl.get("stowed", false)):
				entry["st"] = true
		if ctrl.has("angle"):
			entry["a"] = snappedf(float(ctrl["angle"]), 0.01)
		if ctrl.has("offset"):
			entry["of"] = snappedf(float(ctrl["offset"]), 0.01)
		if ctrl.has("flip"):
			entry["fl"] = float(ctrl["flip"])
		if ctrl.has("coat"):
			entry["ct"] = String(ctrl["coat"])
		if ctrl.has("key"):
			entry["k"] = String(ctrl["key"])
		if ctrl.has("axis"):
			entry["ax"] = snappedf(float(ctrl["axis"]), 0.01)
		if ctrl.has("enabled"):
			entry["en"] = bool(ctrl["enabled"])
		state[cid] = entry
	var target_id := String(TestChambers.get_test_info(current_test_chamber)["id"]) if test_chamber_mode else Catalog.get_chamber_id(current_chamber)
	var payload := {
		"v": 2,
		"id": target_id,
		"u": last_used_portable,
		"s": state,
	}
	var json_str := JSON.stringify(payload)
	return "OPTICS1:" + Marshalls.utf8_to_base64(json_str)


func import_share_code(raw_code: String) -> String:
	var code := raw_code.strip_edges()
	if code.begins_with("OPTICS_MAP_v1:"):
		return import_sandbox_map_code(code)
	if not code.begins_with("OPTICS1:"):
		return "导入失败：剪贴板中不是有效的 OPTICS1 或 OPTICS_MAP_v1 分享码。"
	var b64 := code.substr(8)
	var json_str := Marshalls.base64_to_utf8(b64)
	var parsed = JSON.parse_string(json_str)
	if not (parsed is Dictionary) or not parsed.has("s") or (not parsed.has("id") and not parsed.has("c")):
		return "导入失败：分享码格式已损坏。"
	var target_id := String(parsed.get("id", ""))
	var loaded_title := ""
	var found_test := -1
	if not target_id.is_empty():
		for ti in range(TestChambers.get_count()):
			if String(TestChambers.get_test_info(ti)["id"]) == target_id:
				found_test = ti
				break
	if found_test >= 0:
		_load_test_chamber(found_test)
		loaded_title = String(TestChambers.get_test_info(found_test)["title"])
	else:
		var target_idx := Catalog.find_chamber_index(target_id) if not target_id.is_empty() else int(parsed.get("c", -1))
		if target_idx < 0 or target_idx >= CHAMBER_TITLES.size():
			return "导入失败：找不到 ID 为 '%s' 的测试室。" % target_id
		_load_chamber(target_idx)
		loaded_title = CHAMBER_TITLES[target_idx]
	var state: Dictionary = parsed["s"]
	for cid in state.keys():
		if not controls.has(cid):
			continue
		var entry: Dictionary = state[cid]
		var ctrl: Dictionary = controls[cid]
		var node: Node3D = ctrl["node"]
		if bool(ctrl.get("free", false)):
			if not ctrl.has("home_pos"):
				ctrl["home_pos"] = node.position
			if bool(entry.get("st", false)):
				ctrl["stowed"] = true
				node.position = Vector3(node.position.x, -10.0, node.position.z)
				node.hide()
				continue
			else:
				ctrl["stowed"] = false
				node.show()
				if entry.has("p") and entry["p"] is Array and entry["p"].size() == 2:
					node.position = Vector3(float(entry["p"][0]), OPTIC_Y, float(entry["p"][1]))
		if entry.has("a"):
			ctrl["angle"] = float(entry["a"])
			node.rotation_degrees.y = float(entry["a"])
		if ctrl["type"] == "rail" and entry.has("of"):
			ctrl["offset"] = float(entry["of"])
			node.position = (ctrl["origin"] as Vector3) + (ctrl["axis"] as Vector3) * float(entry["of"])
		elif ctrl["type"] == "prism":
			if entry.has("of"):
				ctrl["offset"] = float(entry["of"])
			if entry.has("fl"):
				ctrl["flip"] = float(entry["fl"])
			_apply_prism_visual(ctrl)
		elif ctrl["type"] == "filter" and entry.has("k"):
			ctrl["key"] = String(entry["k"])
			_apply_filter_visual(ctrl, false)
		elif ctrl["type"] == "polarizer":
			if entry.has("ax"):
				ctrl["axis"] = float(entry["ax"])
			if entry.has("en"):
				ctrl["enabled"] = bool(entry["en"])
			_apply_polarizer_visual(ctrl)
		elif ctrl["type"] == "hwp":
			if entry.has("ax"):
				ctrl["axis"] = float(entry["ax"])
			_apply_hwp_visual(ctrl)
		elif ctrl["type"] == "faraday" and entry.has("en"):
			ctrl["enabled"] = bool(entry["en"])
			_apply_faraday_visual(ctrl)
		elif ctrl["type"] == "phase_plate" and entry.has("en"):
			ctrl["enabled"] = bool(entry["en"])
			_apply_phase_plate_visual(ctrl)
		elif ctrl["type"] == "calcite" and entry.has("fl"):
			ctrl["flip"] = float(entry["fl"])
			_apply_calcite_visual(ctrl)
		elif entry.has("ct"):
			ctrl["coat"] = String(entry["ct"])
			_apply_dichroic_visual(ctrl)
	_refresh_element_info_labels()
	_refresh_sandbox_inspector_if_selected()
	trace_dirty = true
	retrace_frames = 3
	var u_cnt := int(parsed.get("u", 0))
	var extra := "（使用 %d 件元件）" % u_cnt if u_cnt > 0 else ""
	return "已成功加载 %s 的分享解法%s！" % [loaded_title, extra]


func _on_share_export() -> void:
	var code := export_share_code()
	DisplayServer.clipboard_set(code)
	ui.show_share_feedback("已复制分享码到剪贴板！（长度 %d 字符，可直接发给好友粘贴导入）" % code.length())


func _on_share_import() -> void:
	var clip := DisplayServer.clipboard_get()
	var msg := import_share_code(clip)
	ui.show_share_feedback(msg)


func _on_load_best() -> void:
	var rec_key := str(current_chamber)
	if not records.has(rec_key):
		return
	var code: String = String(records[rec_key].get("code", ""))
	if not code.is_empty():
		var msg := import_share_code(code)
		ui.show_share_feedback(msg)


func get_active_records() -> Dictionary:
	if hub_mode and coop != null and coop.is_coop_active and not coop.is_host and not coop_hub_records.is_empty():
		return coop_hub_records
	return records


func is_chamber_completed_by_id(chamber_id: String) -> bool:
	var comp: Dictionary = get_active_records().get("completed", {})
	if bool(comp.get(chamber_id, false)):
		return true
	var idx := Catalog.find_chamber_index(chamber_id)
	return idx >= 0 and bool(comp.get(str(idx), false))


func is_chamber_completed(index: int) -> bool:
	return is_chamber_completed_by_id(Catalog.get_chamber_id(index))


func get_completed_campaign_count() -> int:
	var n := 0
	for i in range(CHAMBER_TITLES.size()):
		if is_chamber_completed(i):
			n += 1
	return n


func get_chamber_record(index: int) -> Dictionary:
	var cid := Catalog.get_chamber_id(index)
	if records.has(cid) and records[cid] is Dictionary:
		return records[cid]
	var leg := str(index)
	if records.has(leg) and records[leg] is Dictionary:
		return records[leg]
	return {}


func _load_records() -> void:
	if not FileAccess.file_exists(RECORDS_PATH):
		return
	var f := FileAccess.open(RECORDS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		records = parsed
		_migrate_records_to_ids()


func _migrate_records_to_ids() -> void:
	var changed := false
	var comp: Dictionary = records.get("completed", {})
	for k in comp.keys().duplicate():
		var ks := str(k)
		if ks.is_valid_int():
			var idx := int(ks)
			if idx >= 0 and idx < Catalog.CHAMBER_IDS.size():
				comp[Catalog.get_chamber_id(idx)] = bool(comp[k])
			comp.erase(k)
			changed = true
		elif not Catalog.CHAMBER_IDS.has(ks):
			comp.erase(k)
			changed = true
	records["completed"] = comp
	for k in records.keys().duplicate():
		var ks := str(k)
		if ks.is_valid_int() and records[k] is Dictionary:
			var idx := int(ks)
			if idx >= 0 and idx < Catalog.CHAMBER_IDS.size():
				var cid := Catalog.get_chamber_id(idx)
				if not records.has(cid):
					records[cid] = records[k]
				records.erase(k)
				changed = true
	if records.has("last_chamber"):
		if not records.has("last_chamber_id"):
			records["last_chamber_id"] = Catalog.get_chamber_id(int(records["last_chamber"]))
		records.erase("last_chamber")
		changed = true
	if changed:
		_save_records()


func _save_records(sync_cloud: bool = true) -> void:
	var f := FileAccess.open(RECORDS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(records))
	if sync_cloud and leaderboard != null and leaderboard.has_bilitoy_sdk():
		leaderboard.request_cloud_save(_pack_bilitoy_cloud_items())


func _pack_bilitoy_cloud_items() -> Dictionary:
	var items: Dictionary = {}
	var done_idxs: PackedStringArray = []
	for i in range(CHAMBER_TITLES.size()):
		if is_chamber_completed(i):
			done_idxs.append(str(i))
	items["optics_completed"] = ",".join(done_idxs)
	var meta := {
		"last": String(records.get("last_chamber_id", "")),
		"hub": records.get("hub_unlocked", {}),
		"v": 1,
	}
	items["optics_meta"] = JSON.stringify(meta)
	for widx in [16, 17, 18, 31, 32, 33, 34]:
		var rec := get_chamber_record(widx)
		if rec.has("best_used") and int(rec.get("best_used", 0)) > 0:
			var entry := {"u": int(rec["best_used"])}
			var code_s := String(rec.get("code", ""))
			if not code_s.is_empty() and code_s.length() <= 880:
				entry["c"] = code_s
			var js := JSON.stringify(entry)
			if js.length() <= 1000:
				items["ws_%d" % widx] = js
	return items


func _on_bilitoy_cloud_loaded(items: Dictionary) -> void:
	if items.is_empty():
		return
	var changed := false
	var comp: Dictionary = records.get("completed", {})
	var comp_str := String(items.get("optics_completed", ""))
	if not comp_str.is_empty():
		for tok in comp_str.split(",", false):
			if tok.is_valid_int():
				var idx := int(tok)
				if idx >= 0 and idx < Catalog.CHAMBER_IDS.size():
					var cid := Catalog.get_chamber_id(idx)
					if not bool(comp.get(cid, false)):
						comp[cid] = true
						changed = true
	records["completed"] = comp
	var meta_str := String(items.get("optics_meta", ""))
	if not meta_str.is_empty():
		var mp = JSON.parse_string(meta_str)
		if mp is Dictionary:
			if String(records.get("last_chamber_id", "")).is_empty() and not String(mp.get("last", "")).is_empty():
				records["last_chamber_id"] = String(mp["last"])
				changed = true
			if mp.get("hub") is Dictionary:
				var unl: Dictionary = records.get("hub_unlocked", {})
				for hk in (mp["hub"] as Dictionary).keys():
					if bool(mp["hub"][hk]) and not bool(unl.get(hk, false)):
						unl[hk] = true
						changed = true
				records["hub_unlocked"] = unl
	for widx in [16, 17, 18, 31, 32, 33, 34]:
		var ws_raw := String(items.get("ws_%d" % widx, ""))
		if ws_raw.is_empty():
			continue
		var wp = JSON.parse_string(ws_raw)
		if wp is Dictionary and int(wp.get("u", 0)) > 0:
			var cid := Catalog.get_chamber_id(widx)
			var cloud_u := int(wp["u"])
			var local_rec := get_chamber_record(widx)
			var local_u := int(local_rec.get("best_used", 999)) if local_rec.has("best_used") else 999
			if cloud_u < local_u:
				records[cid] = {
					"best_used": cloud_u,
					"code": String(wp.get("c", "")),
				}
				changed = true
	if changed:
		_save_records(false)
		_push_progress_to_ui()
		if hub_mode:
			_load_hub()
		ui.show_solved_banner("☁️ 已从 BiliToy 云存档恢复您的通关进度与极简纪录！")


func _submit_bilitoy_overall_board() -> void:
	if leaderboard == null or not leaderboard.has_bilitoy_sdk():
		return
	var cleared_ws := 0
	var total_used := 0
	var masters := 0
	for widx in [16, 17, 18, 31, 32, 33, 34]:
		var rec := get_chamber_record(widx)
		if rec.has("best_used") and int(rec.get("best_used", 0)) > 0:
			var u := int(rec["best_used"])
			cleared_ws += 1
			total_used += u
			if u < Catalog.get_solution_data(widx).size():
				masters += 1
	leaderboard.submit_overall_workshop_score(cleared_ws, total_used, masters)


func _push_progress_to_ui() -> void:
	var ui_comp: Dictionary = {}
	var ui_bests: Dictionary = {}
	for i in range(CHAMBER_TITLES.size()):
		if is_chamber_completed(i):
			ui_comp[str(i)] = true
		var rec := get_chamber_record(i)
		if rec.has("best_used"):
			ui_bests[str(i)] = int(rec["best_used"])
	ui.set_progress_data(ui_comp, ui_bests)


func _on_title_hub() -> void:
	ui.close_title_screen()
	if not hub_mode:
		_load_hub()


func _on_title_continue() -> void:
	ui.close_title_screen()
	var saved_id := String(records.get("last_chamber_id", ""))
	var idx := Catalog.find_chamber_index(saved_id) if not saved_id.is_empty() else int(records.get("last_chamber", 0))
	idx = clampi(idx, 0, CHAMBER_TITLES.size() - 1)
	_load_chamber(idx)


func _load_settings() -> void:
	if OS.has_feature("web") and not FileAccess.file_exists(SETTINGS_PATH):
		var is_mob := _is_mobile_device()
		settings["mirror_quality"] = "off" if is_mob else "medium"
		settings["msaa"] = 0 if is_mob else 1
		settings["shadows"] = false
		settings["shadow_quality"] = "off"
		settings["ceiling_lights"] = false
		settings["reflections"] = false
		settings["glow"] = false
		settings["ambient_dust"] = false
		settings["lite_geometry"] = true
		settings["render_scale_idx"] = 1 if is_mob else 3
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var pdict: Dictionary = parsed
				var pre_split: bool = not pdict.has("baffle_style")
				for k in pdict.keys():
					settings[k] = pdict[k]
				if pre_split:
					# Migrate pre-split saves so new architectural brass wall texture is active immediately
					settings["baffle_style"] = String(pdict.get("wall_style", "panel"))
					settings["wall_style"] = "arch"
					_save_settings()
				if OS.has_feature("web") and not pdict.has("ceiling_lights"):
					settings["ceiling_lights"] = false
	ui.set_settings_data(settings)


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings))


func _on_settings_changed(new_settings: Dictionary) -> void:
	for k in new_settings.keys():
		settings[k] = new_settings[k]
	_apply_settings()
	_save_settings()


func _on_music_rescan() -> void:
	if audio == null:
		return
	var choices: Array[Dictionary] = audio.rescan_custom_music()
	ui.set_music_choices(choices)
	_apply_settings()
	ui.show_solved_banner("♪ 已刷新曲库：共检测到 %d 首自定义音乐" % audio.custom_tracks.size())


func _apply_keybindings() -> void:
	var defaults: Dictionary = ui.DEFAULT_KEYBINDINGS if ui != null else {}
	var kb: Dictionary = settings.get("keybindings", {}) if settings.get("keybindings") is Dictionary else {}
	for act_raw in defaults.keys():
		var act := String(act_raw)
		var code: int = int(kb.get(act, defaults[act]))
		if not InputMap.has_action(act):
			InputMap.add_action(act)
		InputMap.action_erase_events(act)
		var ev := InputEventKey.new()
		ev.physical_keycode = code as Key
		InputMap.action_add_event(act, ev)
		# Keep Ctrl as secondary crouch key when user uses default C crouch!
		if act == "crouch" and code == KEY_C:
			var ev2 := InputEventKey.new()
			ev2.physical_keycode = KEY_CTRL
			InputMap.action_add_event(act, ev2)


func _apply_settings() -> void:
	if is_instance_valid(player):
		player.sensitivity_mult = clampf(float(settings.get("sensitivity", 1.0)), 0.3, 2.5)
		player.head_bob_enabled = bool(settings.get("head_bob", true))
		var fov_val := clampf(float(settings.get("fov", 75.0)), 60.0, 105.0)
		player.base_fov = fov_val
		if is_instance_valid(player.camera):
			player.camera.fov = fov_val
	_apply_keybindings()
	if is_instance_valid(top_camera):
		if bool(settings.get("topdown_show_player", false)):
			top_camera.cull_mask = top_camera.cull_mask | 10
		else:
			top_camera.cull_mask = top_camera.cull_mask & (~10)
	if is_instance_valid(player) and is_instance_valid(player.camera):
		if bool(settings.get("fps_hide_player", true)):
			player.camera.cull_mask = player.camera.cull_mask & (~10)
		else:
			player.camera.cull_mask = (player.camera.cull_mask | 2) & (~8)
	_apply_hub_mirror_quality()
	if audio != null:
		audio.set_volume(float(settings.get("volume", 0.75)))
		audio.set_ambient_volume(float(settings.get("ambient_vol", 0.45)))
		audio.set_muted(bool(settings.get("muted", false)))
		audio.set_music_mode(String(settings.get("music_track", "custom_seq")))
		var resolved_mode: String = audio.get_music_mode()
		if String(settings.get("music_track", "")) != resolved_mode:
			settings["music_track"] = resolved_mode
			ui.set_settings_data(settings)
	var fill_l := get_node_or_null("GlobalFillLight") as DirectionalLight3D
	var sq := String(settings.get("shadow_quality", "medium" if bool(settings.get("shadows", true)) else "off"))
	if fill_l != null:
		if sq == "off":
			fill_l.shadow_enabled = false
		elif sq == "low":
			fill_l.shadow_enabled = true
			fill_l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			fill_l.directional_shadow_max_distance = 18.0
			fill_l.shadow_blur = 1.0
			RenderingServer.directional_shadow_atlas_set_size(1024, false)
		elif sq == "medium":
			fill_l.shadow_enabled = true
			fill_l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			fill_l.directional_shadow_max_distance = 26.0
			fill_l.shadow_blur = 1.6
			RenderingServer.directional_shadow_atlas_set_size(2048, false)
		else:
			fill_l.shadow_enabled = true
			fill_l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			fill_l.directional_shadow_max_distance = 36.0
			fill_l.shadow_blur = 2.2
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
	if not DisplayServer.get_name().to_lower().contains("headless"):
		var want_fs := bool(settings.get("fullscreen", false))
		var cur_mode := DisplayServer.window_get_mode()
		if want_fs and cur_mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not want_fs:
			if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			if not OS.has_feature("web"):
				var res_list := OpticsUI.RESOLUTIONS
				var r_idx := clampi(int(settings.get("resolution_idx", 0)), 0, res_list.size() - 1)
				var target_sz: Vector2i = res_list[r_idx]
				if DisplayServer.window_get_size() != target_sz:
					DisplayServer.window_set_size(target_sz)
					var scr := DisplayServer.window_get_current_screen()
					var scr_pos := DisplayServer.screen_get_position(scr)
					var scr_sz := DisplayServer.screen_get_size(scr)
					DisplayServer.window_set_position(scr_pos + (scr_sz - target_sz) / 2)

	# Apply granular graphics settings (glow, glow_intensity, msaa, grid_tex, fog, tonemap)
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	var env := we.environment if we != null else null
	var vp := get_viewport()
	if env != null:
		env.glow_enabled = bool(settings.get("glow", true))
		env.glow_intensity = clampf(float(settings.get("glow_intensity", 0.65)), 0.2, 1.2)
		env.glow_bloom = clampf(env.glow_intensity * 0.30, 0.06, 0.35)
		env.fog_enabled = bool(settings.get("fog", true))
		var tm_idx := clampi(int(settings.get("tonemap", 2)), 0, 2)
		if tm_idx == 0:
			env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		elif tm_idx == 1:
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		else:
			env.tonemap_mode = Environment.TONE_MAPPER_ACES
	if vp != null:
		var m_idx := clampi(int(settings.get("msaa", 1)), 0, 2)
		if m_idx == 0:
			vp.msaa_3d = Viewport.MSAA_DISABLED
		elif m_idx == 1:
			vp.msaa_3d = Viewport.MSAA_2X
		else:
			vp.msaa_3d = Viewport.MSAA_4X
		var s_idx := clampi(int(settings.get("render_scale_idx", 3)), 0, OpticsUI.RENDER_SCALES.size() - 1)
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = float(OpticsUI.RENDER_SCALES[s_idx])
	var use_floor_grid := bool(settings.get("floor_grid_tex", true))
	var w_style := String(settings.get("wall_style", "arch"))
	var b_style := String(settings.get("baffle_style", "panel"))
	if mat_wall != null:
		var wtex: Texture2D = tex_wall_styles.get(w_style, null)
		mat_wall.albedo_texture = wtex
		mat_wall.albedo_color = Color.WHITE if wtex != null else Color(0.28, 0.33, 0.34)
		if w_style == "arch":
			mat_wall.uv1_world_triplanar = true
			mat_wall.uv1_scale = Vector3(0.227, 0.227, 0.227)
			mat_wall.roughness = 0.66
			mat_wall.metallic = 0.14
		else:
			mat_wall.uv1_world_triplanar = false
			mat_wall.uv1_scale = Vector3(0.5, 0.5, 0.5)
			mat_wall.roughness = 0.82
			mat_wall.metallic = 0.08
	for dn in dado_nodes:
		if is_instance_valid(dn):
			dn.visible = (w_style != "arch")
	if mat_floor != null:
		mat_floor.albedo_texture = tex_floor_grid if use_floor_grid else null
		mat_floor.albedo_color = Color.WHITE if use_floor_grid else Color(0.16, 0.20, 0.21)
	if mat_baffle != null:
		var btex: Texture2D = tex_baffle_styles.get(b_style, null)
		mat_baffle.albedo_texture = btex
		mat_baffle.albedo_color = Color.WHITE if btex != null else Color(0.11, 0.14, 0.15)
	var use_refl := bool(settings.get("reflections", true))
	for rm in [mat_wall, mat_floor, mat_ceiling, mat_baffle, mat_iron, mat_brass, mat_enamel, mat_door]:
		if rm != null:
			rm.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX if use_refl else BaseMaterial3D.SPECULAR_DISABLED
			rm.metallic_specular = 0.5 if use_refl else 0.0
	if is_instance_valid(ambient_dust_mmi):
		ambient_dust_mmi.visible = bool(settings.get("ambient_dust", true))
	_apply_touch_mode_setting()
	_apply_lite_geometry_all()
	_apply_ceiling_lights_all()


func _apply_ceiling_lights_all() -> void:
	var use_omni := bool(settings.get("ceiling_lights", not OS.has_feature("web")))
	if is_instance_valid(chamber_root):
		_set_omni_lights_in_tree(chamber_root, use_omni)
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null and we.environment != null:
		we.environment.ambient_light_energy = 0.68 if use_omni else 0.98
	var fill_l := get_node_or_null("GlobalFillLight") as DirectionalLight3D
	if fill_l != null:
		fill_l.light_energy = 0.55 if use_omni else 0.74


func _set_omni_lights_in_tree(node: Node, enabled: bool) -> void:
	if node is OmniLight3D:
		(node as OmniLight3D).visible = enabled
	for ch in node.get_children():
		_set_omni_lights_in_tree(ch, enabled)


func _is_mobile_device() -> bool:
	if OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile"):
		return true
	# Never auto-enable mobile touch overlay on Windows/macOS/Linux desktop (even on touchscreen laptops!)
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		return true
	return false


func _apply_touch_mode_setting() -> void:
	var tm := String(settings.get("touch_mode", "auto"))
	var want_touch := (tm == "on") or (tm == "auto" and _is_mobile_device())
	if is_instance_valid(player):
		player.set_touch_controls_active(want_touch)
	if is_instance_valid(ui):
		ui.set_touch_controls_enabled(want_touch)


func _apply_lite_geometry_all() -> void:
	var lite := bool(settings.get("lite_geometry", false))
	if is_instance_valid(chamber_root):
		_apply_lite_geometry_to_tree(chamber_root, lite)
	if is_instance_valid(beam_root):
		_apply_lite_geometry_to_tree(beam_root, lite)
	if is_instance_valid(player) and is_instance_valid(player.local_body_root):
		_apply_lite_geometry_to_tree(player.local_body_root, lite)
	var show_recv_lights := not (OS.has_feature("web") or lite)
	for rinfo in receivers.values():
		if rinfo is Dictionary:
			var rl = rinfo.get("light")
			if is_instance_valid(rl):
				rl.visible = show_recv_lights


func _prewarm_core_shaders() -> void:
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	var holder := Node3D.new()
	holder.name = "ShaderPrewarm"
	holder.position = Vector3(0.0, 1.2, 6.2)
	add_child(holder)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.02, 0.02)
	var mats: Array = [
		mat_wall, mat_floor, mat_ceiling, mat_baffle, mat_iron, mat_brass,
		mat_enamel, mat_mirror_face, mat_splitter_glass, mat_prism_glass,
		mat_glass_obs, mat_door,
	]
	for i in mats.size():
		if mats[i] == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		mi.material_override = mats[i]
		mi.position = Vector3((float(i) - 6.0) * 0.025, 0.0, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	get_tree().create_timer(0.25).timeout.connect(func() -> void:
		if is_instance_valid(holder):
			holder.queue_free()
	)


func _apply_lite_geometry_to_tree(node: Node, lite: bool) -> void:
	# Pure visual tessellation reduction — NEVER touches CollisionShape3D / StaticBody3D / Area3D!
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var m: Mesh = mi.mesh
		if m is SphereMesh:
			var sm := m as SphereMesh
			sm.radial_segments = 10 if lite else 28
			sm.rings = 6 if lite else 14
		elif m is TorusMesh:
			var tm := m as TorusMesh
			tm.rings = 14 if lite else 32
			tm.ring_segments = 7 if lite else 16
		elif m is CylinderMesh:
			var cm := m as CylinderMesh
			cm.radial_segments = 8 if lite else 24
			cm.rings = 1
		elif m is CapsuleMesh:
			var cap := m as CapsuleMesh
			cap.radial_segments = 10 if lite else 24
			cap.rings = 4 if lite else 8
		if lite:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		_apply_lite_geometry_to_tree(ch, lite)


func _on_touch_action(act: String) -> void:
	if ui.menu_open or ui.title_open:
		return
	if act == "topdown":
		_set_top_down_mode(not top_down_mode)
		return
	elif act == "fine":
		mobile_fine_mode = not mobile_fine_mode
		if is_instance_valid(ui):
			ui.set_touch_fine_active(mobile_fine_mode)
		return
	elif act == "next":
		if chamber_solved and not advancing and is_instance_valid(player):
			ui.set_touch_next_visible(false)
			_on_exit_airlock_entered(player)
		return
	elif act == "reset":
		_reset_chamber()
		return
	elif act == "jump":
		if is_instance_valid(player):
			player.request_mobile_jump()
		return

	var target_id := ""
	if top_down_mode:
		if not top_selected_id.is_empty() and controls.has(top_selected_id) and not bool(controls[top_selected_id].get("stowed", false)):
			target_id = top_selected_id
		elif not top_drag_id.is_empty() and controls.has(top_drag_id):
			target_id = top_drag_id
		elif not top_hover_id.is_empty() and controls.has(top_hover_id):
			target_id = top_hover_id
		if target_id.is_empty() and not controls.is_empty():
			target_id = String(controls.keys()[0])
	elif not carried_id.is_empty():
		target_id = carried_id
	elif is_instance_valid(player) and player.target != null:
		target_id = String(player.target.station_id)

	if act == "carry":
		if not carried_id.is_empty():
			_drop_portable()
		elif not target_id.is_empty() and controls.has(target_id) and bool(controls[target_id].get("free", false)):
			_pickup_portable(target_id)
		return
	if act == "stow":
		if not target_id.is_empty():
			if top_selected_id == target_id:
				top_selected_id = ""
			_stow_portable(target_id)
		return
	if act == "cycle":
		if not target_id.is_empty():
			_cycle_dichroic_coat(target_id)
		return
	if act == "interact":
		if not top_down_mode and carried_id.is_empty() and is_instance_valid(player) and player.target != null:
			var sid := String(player.target.station_id)
			if sid.begins_with("hub_"):
				_handle_hub_interact(sid)
				return
			if controls.has(sid) and bool(controls[sid].get("free", false)):
				_rotate_free_control(sid, 0.5 if mobile_fine_mode else 5.0)
				return
			player.trigger_interact()
			return
		if not target_id.is_empty() and controls.has(target_id):
			if bool(controls[target_id].get("free", false)):
				_rotate_free_control(target_id, 0.5 if mobile_fine_mode else 5.0)
			else:
				_adjust_control(target_id, 1)
		return
	if act == "reverse":
		if not target_id.is_empty() and controls.has(target_id):
			if bool(controls[target_id].get("free", false)):
				_rotate_free_control(target_id, -0.5 if mobile_fine_mode else -5.0)
			else:
				_adjust_control(target_id, -1)
		return


# =============================================================================
# TOP-DOWN BLUEPRINT CAMERA (TAB) + LIVE BEAM / RECEIVER STATUS INSPECTOR
# =============================================================================
func _set_top_down_mode(enabled: bool) -> void:
	top_down_mode = enabled
	top_drag_id = ""
	top_hover_id = ""
	if not carried_id.is_empty():
		_drop_portable()
	if is_instance_valid(ceiling_mesh):
		ceiling_mesh.visible = not enabled
	if enabled:
		top_camera.current = true
		player.set_panel_open(true)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		ui.set_top_down_hint(true)
	else:
		top_selected_id = ""
		player.camera.current = true
		player.set_panel_open(false)
		if not player.touch_controls_active:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		ui.set_top_down_hint(false)
		ui.set_prompt("")
		if is_instance_valid(top_hover_ring):
			top_hover_ring.hide()


func _top_down_world_pos() -> Vector3:
	var mpos := get_viewport().get_mouse_position()
	var ro := top_camera.project_ray_origin(mpos)
	var rd := top_camera.project_ray_normal(mpos)
	if absf(rd.y) < 0.0001:
		return Vector3(ro.x, OPTIC_Y, ro.z)
	var t := (OPTIC_Y - ro.y) / rd.y
	return ro + rd * t


func _is_control_blocked_by_glass(cid: String) -> bool:
	if not coop_chamber_mode or chamber_solved or not controls.has(cid) or not is_instance_valid(player):
		return false
	var node: Node3D = controls[cid].get("node")
	if node == null or not is_instance_valid(node):
		return false
	var ppos: Vector3 = player.global_position
	var cpos: Vector3 = node.global_position
	if CoopChambers.get_glass_axis(current_coop_chamber) == "z":
		# Horizontal glass wall along Z = 0 divides North (P1) & South (P2)
		return (ppos.z * cpos.z) < 0.0
	# Vertical glass wall along X = 0 divides West (P1) & East (P2)
	return (ppos.x * cpos.x) < 0.0


func _handle_top_down_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var cid := _find_control_near(_top_down_world_pos(), 0.72)
				if not cid.is_empty():
					if _is_control_blocked_by_glass(cid):
						ui.set_prompt("⛔ 玻璃幕墙阻挡：该元件属于搭档翼区，无法隔墙操作！")
						get_viewport().set_input_as_handled()
						return
					top_selected_id = cid
					if sandbox_mode:
						_select_sandbox_control(cid)
					if bool(controls[cid].get("free", false)):
						if _is_locked_by_remote_partner(cid):
							get_viewport().set_input_as_handled()
							return
						_push_undo_state()
						top_drag_id = cid
						if coop != null and coop.is_coop_active:
							coop.broadcast_held(cid)
						var rmat: StandardMaterial3D = controls[cid].get("ring_mat")
						if rmat != null:
							rmat.albedo_color = Color("#ffcf4a")
							rmat.emission = Color("#ffcf4a")
							rmat.emission_energy_multiplier = 1.6
					else:
						_adjust_control(cid, 1)
					get_viewport().set_input_as_handled()
			else:
				if not top_drag_id.is_empty() and controls.has(top_drag_id):
					var rmat: StandardMaterial3D = controls[top_drag_id].get("ring_mat")
					if rmat != null:
						rmat.albedo_color = Color("#46e0ff")
						rmat.emission = Color("#46e0ff")
						rmat.emission_energy_multiplier = 0.85
					_coop_broadcast_single(top_drag_id)
					if coop != null and coop.is_coop_active:
						coop.broadcast_held("")
				top_drag_id = ""
				trace_dirty = true
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			var cid := top_drag_id if not top_drag_id.is_empty() else _find_control_near(_top_down_world_pos(), 0.72)
			if not cid.is_empty() and _is_control_blocked_by_glass(cid):
				ui.set_prompt("⛔ 玻璃幕墙阻挡：该元件属于搭档翼区，无法隔墙操作！")
				get_viewport().set_input_as_handled()
				return
			if not cid.is_empty() and not bool(controls[cid].get("free", false)):
				_adjust_control(cid, -1)
				get_viewport().set_input_as_handled()
		elif event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var cid := top_drag_id if not top_drag_id.is_empty() else top_hover_id
			if not cid.is_empty() and controls.has(cid):
				if _is_control_blocked_by_glass(cid):
					ui.set_prompt("⛔ 玻璃幕墙阻挡：该元件属于搭档翼区，无法隔墙操作！")
					get_viewport().set_input_as_handled()
					return
				var sign_dir := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
				if bool(controls[cid].get("free", false)):
					var smult := clampf(float(settings.get("shift_mult", 0.20)), 0.05, 0.50)
					var step_deg := 3.0 * smult if Input.is_key_pressed(KEY_SHIFT) else 3.0
					_rotate_free_control(cid, sign_dir * step_deg)
				else:
					_adjust_control(cid, int(sign_dir))
				get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var cid := top_drag_id if not top_drag_id.is_empty() else top_hover_id
		if not cid.is_empty() and _is_control_blocked_by_glass(cid):
			ui.set_prompt("⛔ 玻璃幕墙阻挡：该元件属于搭档翼区，无法隔墙操作！")
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("mode_switch") and not cid.is_empty():
			_cycle_dichroic_coat(cid)
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("stow_item") and not cid.is_empty() and bool(controls[cid].get("free", false)):
			if top_drag_id == cid:
				top_drag_id = ""
			_stow_portable(cid)
			get_viewport().set_input_as_handled()


func _process_top_down(delta: float) -> void:
	if ui.menu_open:
		return
	var wpos := _top_down_world_pos()
	if not top_drag_id.is_empty() and controls.has(top_drag_id):
		var drag_ctrl: Dictionary = controls[top_drag_id]
		var node: Node3D = drag_ctrl["node"]
		if String(drag_ctrl.get("type", "")) == "receiver":
			var dw_w := absf(wpos.x - (-room_half_w))
			var dw_e := absf(wpos.x - room_half_w)
			var dw_n := absf(wpos.z - (-room_half_d))
			var dw_s := absf(wpos.z - room_half_d)
			var min_d := minf(minf(dw_w, dw_e), minf(dw_n, dw_s))
			var target_pos: Vector3
			if min_d <= 0.65:
				drag_ctrl["wall_mount"] = true
				if min_d == dw_n:
					target_pos = Vector3(clampf(wpos.x, -room_half_w + 0.65, room_half_w - 0.65), OPTIC_Y, -room_half_d + 0.22)
					drag_ctrl["angle"] = 0.0
				elif min_d == dw_s:
					target_pos = Vector3(clampf(wpos.x, -room_half_w + 0.65, room_half_w - 0.65), OPTIC_Y, room_half_d - 0.22)
					drag_ctrl["angle"] = 180.0
				elif min_d == dw_w:
					target_pos = Vector3(-room_half_w + 0.22, OPTIC_Y, clampf(wpos.z, -room_half_d + 0.65, room_half_d - 0.65))
					drag_ctrl["angle"] = 90.0
				else:
					target_pos = Vector3(room_half_w - 0.22, OPTIC_Y, clampf(wpos.z, -room_half_d + 0.65, room_half_d - 0.65))
					drag_ctrl["angle"] = 270.0
				node.rotation_degrees.y = float(drag_ctrl["angle"])
				_apply_sb_receiver_visual(drag_ctrl)
			else:
				var cx := clampf(wpos.x, -room_half_w + 0.55, room_half_w - 0.55)
				var cz := clampf(wpos.z, -room_half_d + 0.55, room_half_d - 0.55)
				target_pos = _resolve_portable_drag_pos(node.position, Vector3(cx, OPTIC_Y, cz))
			if node.position.distance_squared_to(target_pos) > 0.00001:
				node.position = target_pos
				trace_dirty = true
				_refresh_element_info_labels()
		else:
			var cx := clampf(wpos.x, -room_half_w + 0.55, room_half_w - 0.55)
			var cz := clampf(wpos.z, -room_half_d + 0.55, room_half_d - 0.55)
			var target_pos := _resolve_portable_drag_pos(node.position, Vector3(cx, OPTIC_Y, cz))
			if node.position.distance_squared_to(target_pos) > 0.00001:
				node.position = target_pos
				trace_dirty = true
				_refresh_element_info_labels()

	# Smooth E/Q/RMB rotation on dragged or hovered free stand
	var active_free := top_drag_id if not top_drag_id.is_empty() else top_hover_id
	if not active_free.is_empty() and controls.has(active_free) and bool(controls[active_free].get("free", false)) and not _is_control_blocked_by_glass(active_free):
		var rot_dir := 0.0
		if Input.is_action_pressed("interact"):
			rot_dir += 1.0
		if Input.is_action_pressed("rotate_ccw") or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			rot_dir -= 1.0
		if absf(rot_dir) > 0.01:
			var base_spd := clampf(float(settings.get("rot_speed", 48.0)), 18.0, 96.0)
			var smult := clampf(float(settings.get("shift_mult", 0.20)), 0.05, 0.50)
			var speed_deg := base_spd * smult if Input.is_key_pressed(KEY_SHIFT) else base_spd
			_rotate_free_control(active_free, rot_dir * speed_deg * delta)

	_inspect_top_down_hover(wpos)


func _find_control_near(wpos: Vector3, max_dist: float) -> String:
	var best_id := ""
	var best_d2 := max_dist * max_dist
	for cid in controls.keys():
		var ctrl: Dictionary = controls[cid]
		if bool(ctrl.get("stowed", false)):
			continue
		var node: Node3D = ctrl["node"]
		var p: Vector3 = node.global_position
		if String(ctrl.get("type", "")) == "wall":
			var local_p := node.to_local(wpos)
			var hw := float(ctrl.get("wall_w", 1.5)) * 0.5 + 0.25
			var hd := float(ctrl.get("wall_d", 0.32)) * 0.5 + 0.25
			if absf(local_p.x) <= hw and absf(local_p.z) <= hd:
				return cid
		var dx := wpos.x - p.x
		var dz := wpos.z - p.z
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_id = cid
	return best_id


func _inspect_top_down_hover(wpos: Vector3) -> void:
	top_hover_id = _find_control_near(wpos, 0.72)
	var active_hl := top_drag_id if not top_drag_id.is_empty() else (top_hover_id if not top_hover_id.is_empty() else top_selected_id)
	if is_instance_valid(top_hover_ring):
		if not active_hl.is_empty() and controls.has(active_hl):
			var hp: Vector3 = (controls[active_hl]["node"] as Node3D).global_position
			top_hover_ring.global_position = Vector3(hp.x, OPTIC_Y + 0.32, hp.z)
			top_hover_ring.show()
		else:
			top_hover_ring.hide()
	if not top_drag_id.is_empty():
		var name_str := _format_element_display_name(top_drag_id, controls[top_drag_id])
		ui.set_prompt("拖拽中 · %s  |  滚轮/E/Q 旋转 (+Shift精调)  |  F 切换  |  X 收起" % name_str)
		return
	if not top_hover_id.is_empty():
		var ctrl: Dictionary = controls[top_hover_id]
		var name_str := _format_element_display_name(top_hover_id, ctrl)
		if _is_control_blocked_by_glass(top_hover_id):
			ui.set_prompt("⛔ %s（搭档翼区 · 玻璃幕墙阻挡，按 [T] 可向搭档标记此位置）" % name_str)
		elif String(ctrl.get("type", "")) == "receiver" and ctrl.has("surface"):
			var rstat := _format_receiver_info(top_hover_id, ctrl["surface"])
			ui.set_prompt("%s  |  [左键选中/拖拽 · F 换目标色 · 滚轮旋转]" % rstat)
		elif bool(ctrl.get("free", false)):
			ui.set_prompt("%s  |  左键拖拽移动  |  滚轮/E/Q 旋转  |  F 切换  |  X 收起" % name_str)
		else:
			ui.set_prompt("%s  |  左键(+)/右键(-) 调节  |  F 切换" % name_str)
		return

	# Check closest receiver for live diagnostics
	var best_rid := ""
	var best_rd2 := 0.85 * 0.85
	var best_rsurf: DlcOpticsSolver.OpticalSurface = null
	var best_fsurf: DlcOpticsSolver.OpticalSurface = null
	var best_fd2 := 0.68 * 0.68
	for s in surfaces:
		if s.node == null or not is_instance_valid(s.node):
			continue
		var p: Vector3 = s.node.global_position
		var d2 := (wpos.x - p.x) * (wpos.x - p.x) + (wpos.z - p.z) * (wpos.z - p.z)
		if s.kind == "receiver":
			if d2 < best_rd2:
				best_rd2 = d2
				best_rid = s.id
				best_rsurf = s
		elif not controls.has(s.id):
			if d2 < best_fd2:
				best_fd2 = d2
				best_fsurf = s
	if best_fsurf != null and (best_rsurf == null or best_fd2 < best_rd2):
		ui.set_prompt(_format_fixed_surface_info(best_fsurf))
		return
	if best_rsurf != null:
		ui.set_prompt(_format_receiver_info(best_rid, best_rsurf))
		return

	# Check closest beam segment in XZ plane -> Live Beam Status Inspector!
	var pt2 := Vector2(wpos.x, wpos.z)
	var best_seg: DlcOpticsSolver.BeamSegment = null
	var best_bd := 0.36
	for seg_raw in last_segments:
		var seg: DlcOpticsSolver.BeamSegment = seg_raw
		var d := _dist_point_seg_2d(pt2, Vector2(seg.start.x, seg.start.z), Vector2(seg.end.x, seg.end.z))
		if d < best_bd:
			best_bd = d
			best_seg = seg
	if best_seg != null:
		ui.set_prompt(_format_beam_info(best_seg))
		return

	ui.set_prompt("【俯视蓝图视角】移动鼠标悬停在任意光束、元件或接收屏上查看实时物理状态（按 TAB 返回第一人称）")


func _format_receiver_info(rid: String, rsurf: DlcOpticsSolver.OpticalSurface) -> String:
	var info: Dictionary = last_hit_receivers.get(rid, {})
	var ok: bool = bool(info.get("satisfied", false))
	var inten: float = float(info.get("intensity", 0.0))
	var req_str := "暗纹(需无光)" if rsurf.receiver_mode == "dark" else (
		"高能(≥%.2f)" % rsurf.min_intensity if rsurf.min_intensity > 0.01 else "普通"
	)
	var col_str := _format_spectrum_name(rsurf.required_spectrum) if rsurf.required_spectrum.length_squared() > 0.01 else "任意色"
	var pol_req_str := ""
	if rsurf.required_pol >= 0.0:
		pol_req_str = " · %d°偏振" % int(round(rsurf.required_pol))
	var cur_col := _format_spectrum_name(info.get("spectrum", Vector3.ZERO)) if inten > 0.01 else "无光"
	var rtag := "偏振接收屏 [%s]" % rid if (rsurf.required_pol >= 0.0 and show_element_info) else (
		"偏振接收屏" if rsurf.required_pol >= 0.0 else ("接收屏 [%s]" % rid if show_element_info else "光学接收屏")
	)
	return "%s %s  |  当前: %s (光强 %.2f)  |  要求: %s%s · %s" % [
		rtag, "✓ 已满足" if ok else "✗ 未满足", cur_col, inten, col_str, pol_req_str, req_str
	]


func _format_beam_info(seg: DlcOpticsSolver.BeamSegment) -> String:
	var spec_name := _format_spectrum_name(seg.spectrum)
	var pol_str := _format_pol_name(seg.polarized, seg.pol_angle_deg)
	var phase_str := "  |  相位: %d°" % int(round(seg.phase_deg)) if coherent_mode else ""
	return "光束状态  颜色: %s  |  光强: %.2f  |  偏振: %s%s" % [spec_name, seg.intensity, pol_str, phase_str]


func _is_portable_pos_valid(pos: Vector3) -> bool:
	if absf(pos.x) > room_half_w - 0.55 or absf(pos.z) > room_half_d - 0.55:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.36
	cyl.height = 1.50
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cyl
	q.transform = Transform3D(Basis.IDENTITY, Vector3(pos.x, 0.92, pos.z))
	q.collision_mask = 1
	q.collide_with_bodies = true
	q.collide_with_areas = false
	if is_instance_valid(player):
		q.exclude = [player.get_rid()]
	return space.intersect_shape(q, 1).is_empty()


func _resolve_portable_drag_pos(from_pos: Vector3, desired_pos: Vector3) -> Vector3:
	var clamped := Vector3(
		clampf(desired_pos.x, -room_half_w + 0.55, room_half_w - 0.55),
		OPTIC_Y,
		clampf(desired_pos.z, -room_half_d + 0.55, room_half_d - 0.55)
	)
	var space := get_world_3d().direct_space_state
	var seg_vec := Vector3(clamped.x - from_pos.x, 0.0, clamped.z - from_pos.z)
	var seg_len := seg_vec.length()
	var blocked_along_path := false
	if space != null and seg_len > 0.02:
		var rq := PhysicsRayQueryParameters3D.create(
			Vector3(from_pos.x, OPTIC_Y, from_pos.z),
			Vector3(clamped.x, OPTIC_Y, clamped.z),
			1,
			[player.get_rid()] if is_instance_valid(player) else []
		)
		var rhit := space.intersect_ray(rq)
		if not rhit.is_empty():
			blocked_along_path = true
	if not blocked_along_path and _is_portable_pos_valid(clamped):
		return clamped
	# Smooth wall-slide fallback: try moving along X-only or Z-only!
	var try_x := Vector3(clamped.x, OPTIC_Y, from_pos.z)
	var try_z := Vector3(from_pos.x, OPTIC_Y, clamped.z)
	var x_ok := absf(clamped.x - from_pos.x) > 0.005 and _is_portable_pos_valid(try_x)
	var z_ok := absf(clamped.z - from_pos.z) > 0.005 and _is_portable_pos_valid(try_z)
	if x_ok and space != null:
		var rx := PhysicsRayQueryParameters3D.create(Vector3(from_pos.x, OPTIC_Y, from_pos.z), try_x, 1, [player.get_rid()] if is_instance_valid(player) else [])
		if not space.intersect_ray(rx).is_empty():
			x_ok = false
	if z_ok and space != null:
		var rz := PhysicsRayQueryParameters3D.create(Vector3(from_pos.x, OPTIC_Y, from_pos.z), try_z, 1, [player.get_rid()] if is_instance_valid(player) else [])
		if not space.intersect_ray(rz).is_empty():
			z_ok = false
	if x_ok and (not z_ok or absf(clamped.x - from_pos.x) >= absf(clamped.z - from_pos.z)):
		return try_x
	if z_ok:
		return try_z
	return from_pos


func _inspect_first_person_crosshair() -> void:
	if ui.menu_open or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		ui.set_crosshair_state("hidden")
		return
	if not carried_id.is_empty():
		_update_carry_prompt()
		ui.set_crosshair_state("control")
		return
	if player.target != null:
		ui.set_crosshair_state("control")
		return
	if not is_instance_valid(player) or not is_instance_valid(player.camera):
		ui.set_crosshair_state("idle")
		return
	var cam_pos: Vector3 = player.camera.global_position
	var cam_dir: Vector3 = (-player.camera.global_transform.basis.z).normalized()
	var wall_t := 22.0
	var space := get_world_3d().direct_space_state
	if space != null:
		var wq := PhysicsRayQueryParameters3D.create(cam_pos, cam_pos + cam_dir * wall_t, 1, [player.get_rid()])
		var whit := space.intersect_ray(wq)
		if not whit.is_empty():
			wall_t = cam_pos.distance_to(whit["position"] as Vector3)

	# 1) Check closest receiver or fixed optical element along crosshair ray
	var best_rid := ""
	var best_rsurf: DlcOpticsSolver.OpticalSurface = null
	var best_rd := 0.48
	var best_fsurf: DlcOpticsSolver.OpticalSurface = null
	var best_fd := 0.38
	for s in surfaces:
		if s.node == null or not is_instance_valid(s.node):
			continue
		var p: Vector3 = s.node.global_position
		var to_p: Vector3 = p - cam_pos
		var t: float = to_p.dot(cam_dir)
		if t < 0.25 or t > wall_t + 0.40:
			continue
		var perp: float = (to_p - cam_dir * t).length()
		if s.kind == "receiver":
			if perp < best_rd:
				best_rd = perp
				best_rid = s.id
				best_rsurf = s
		elif not controls.has(s.id):
			if perp < best_fd:
				best_fd = perp
				best_fsurf = s
	if best_fsurf != null and (best_rsurf == null or best_fd < best_rd):
		ui.set_prompt(_format_fixed_surface_info(best_fsurf))
		ui.set_crosshair_state("inspect")
		return
	if best_rsurf != null:
		ui.set_prompt(_format_receiver_info(best_rid, best_rsurf))
		ui.set_crosshair_state("inspect")
		return

	# 2) Check closest 3D beam segment under crosshair -> Live Beam Status Inspector!
	var best_seg: DlcOpticsSolver.BeamSegment = null
	var best_bd := 0.22
	for seg_raw in last_segments:
		var seg: DlcOpticsSolver.BeamSegment = seg_raw
		var d := _dist_ray_to_seg_3d(cam_pos, cam_dir, seg.start, seg.end, wall_t + 0.15)
		if d < best_bd:
			best_bd = d
			best_seg = seg
	if best_seg != null:
		ui.set_prompt(_format_beam_info(best_seg))
		ui.set_crosshair_state("inspect")
		return

	ui.set_prompt("")
	ui.set_crosshair_state("idle")


func _dist_ray_to_seg_3d(ro: Vector3, rd: Vector3, a: Vector3, b: Vector3, max_t: float) -> float:
	var ab := b - a
	var ab_len2 := ab.length_squared()
	if ab_len2 < 0.00001:
		var t0 := clampf((a - ro).dot(rd), 0.2, max_t)
		return (ro + rd * t0).distance_to(a)
	var w0 := ro - a
	var a_dot := 1.0 # rd.dot(rd)
	var b_dot := rd.dot(ab)
	var c_dot := ab_len2
	var d_dot := rd.dot(w0)
	var e_dot := ab.dot(w0)
	var denom := a_dot * c_dot - b_dot * b_dot
	var sc := 0.0
	var tc := 0.0
	if denom < 0.00001:
		tc = clampf(e_dot / c_dot, 0.0, 1.0)
		sc = clampf((a + ab * tc - ro).dot(rd), 0.2, max_t)
	else:
		sc = (b_dot * e_dot - c_dot * d_dot) / denom
		tc = (a_dot * e_dot - b_dot * d_dot) / denom
		if sc < 0.2:
			sc = 0.2
			tc = clampf(((ro + rd * sc) - a).dot(ab) / c_dot, 0.0, 1.0)
		elif sc > max_t:
			sc = max_t
			tc = clampf(((ro + rd * sc) - a).dot(ab) / c_dot, 0.0, 1.0)
		elif tc < 0.0:
			tc = 0.0
			sc = clampf((a - ro).dot(rd), 0.2, max_t)
		elif tc > 1.0:
			tc = 1.0
			sc = clampf((b - ro).dot(rd), 0.2, max_t)
	return (ro + rd * sc).distance_to(a + ab * tc)


func _format_fixed_surface_info(s: DlcOpticsSolver.OpticalSurface) -> String:
	var yaw := int(round(fposmod(s.node.rotation_degrees.y, 360.0)))
	match s.kind:
		"polarizer":
			if not s.pol_enabled:
				return "【固定】空偏振环（未开启 · 直通）"
			return "【固定】线偏振门  |  只放行: %s" % _format_pol_name(true, s.pol_axis_deg)
		"pbs":
			return "【固定】偏振分光棱镜 (PBS · 朝向 %d°)  |  0° 竖光透射 / 90° 横光反射" % yaw
		"dichroic":
			var rcol := _format_spectrum_name(s.reflect_mask)
			var tcol := _format_spectrum_name(Vector3(1.0 - s.reflect_mask.x, 1.0 - s.reflect_mask.y, 1.0 - s.reflect_mask.z))
			return "【固定】二向色分光镜 (%d°)  |  反射 %s / 透射 %s" % [yaw, rcol, tcol]
		"splitter":
			return "【固定】50/50 分光镜 (%d°)" % yaw
		"mirror":
			return "【固定】平面反射镜 (%d°)" % yaw
		"filter":
			return "【固定】有色滤光片  |  只放行: %s" % _format_spectrum_name(s.filter_mask)
		"hwp":
			return "【固定】半波片 λ/2  |  快轴: %.1f°" % s.pol_axis_deg
		"faraday":
			return "【固定】法拉第旋转器  |  %s" % ("+45° 磁场常开（往返叠加 +90°）" if s.pol_enabled else "关闭")
		"calcite":
			return "【固定】方解石双折射晶体  |  0° 直穿 / 90° 侧移 0.95m"
		"phase_plate":
			return "【固定】相位延迟片  |  %s" % ("180° (π反相)" if s.pol_enabled else "0° (同相)")
		"prism":
			return "【固定】色散三棱镜"
	return "【固定】光学元件"


func _format_element_display_name(cid: String, ctrl: Dictionary) -> String:
	var base_name := ""
	var inter: SiteInteractable = ctrl.get("interactable")
	if inter != null and not inter.station_name.is_empty():
		base_name = inter.station_name.split("  ")[0].strip_edges()
	if base_name.is_empty():
		match String(ctrl.get("type", "")):
			"turntable":
				base_name = "便携二向色镜" if bool(ctrl.get("swappable", false)) else ("便携光学元件" if bool(ctrl.get("free", false)) else "旋转光学元件")
			"rail":
				base_name = "滑轨光学元件"
			"filter":
				base_name = "滤片插槽"
			"prism":
				base_name = "色散三棱镜"
			"polarizer":
				base_name = "线偏振片"
			"hwp":
				base_name = "半波片 λ/2"
			"faraday":
				base_name = "法拉第旋转器"
			"calcite":
				base_name = "方解石双折射晶体"
			"phase_plate":
				base_name = "相位延迟片"
			_:
				base_name = "光学元件"
	var id_prefix := "[%s] " % cid if show_element_info else ""
	if ctrl.has("angle"):
		return "%s%s (%.1f°)" % [id_prefix, base_name, fposmod(float(ctrl["angle"]), 360.0)]
	return "%s%s" % [id_prefix, base_name]


static func _format_spectrum_name(spec: Vector3) -> String:
	var r := spec.x > 0.1
	var g := spec.y > 0.1
	var b := spec.z > 0.1
	if r and g and b:
		return "白光 (RGB)"
	if r and g:
		return "黄光 (R+G)"
	if r and b:
		return "品红 (R+B)"
	if g and b:
		return "青光 (G+B)"
	if r:
		return "红光 (R)"
	if g:
		return "绿光 (G)"
	if b:
		return "蓝光 (B)"
	return "无光"


static func _format_pol_name(polarized: bool, deg: float) -> String:
	if not polarized:
		return "非偏振"
	var a := int(round(fposmod(deg, 180.0)))
	if a <= 5 or a >= 175:
		return "0° 竖偏振 ↕"
	if absi(a - 90) <= 5:
		return "90° 横偏振 ↔"
	if absi(a - 45) <= 5:
		return "45° 斜偏振 ⟋"
	if absi(a - 135) <= 5:
		return "135° 斜偏振 ⟍"
	return "%d° 线偏振" % a


static func _dist_point_seg_2d(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 0.00001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _on_exit_airlock_entered(body: Node3D) -> void:
	if body != player or not chamber_solved or advancing:
		return
	advancing = true
	await get_tree().create_timer(0.45).timeout
	if custom_playtest_mode:
		_return_to_sandbox_editor()
		return
	if coop_chamber_mode:
		if current_coop_chamber + 1 < CoopChambers.COOP_TITLES.size():
			_load_coop_chamber(current_coop_chamber + 1)
		else:
			_load_hub()
			ui.show_solved_banner("★ SECTOR Ω 全部 %d 间双人协同测试室通关！欢迎回到中央光学大厅！" % CoopChambers.COOP_TITLES.size())
		return
	if test_chamber_mode:
		if current_test_chamber + 1 < TestChambers.get_count():
			_load_test_chamber(current_test_chamber + 1)
		else:
			_load_hub()
			ui.show_solved_banner("★ 全部测试关卡已试玩完毕！欢迎返回中央大厅")
		return
	if current_chamber in [15, 18, 30, 34]:
		_load_hub()
		ui.show_solved_banner("★ 本篇章已全部通关！中央光学大厅已进化——解开大厅光学锁即可开启下一章大门！")
	elif current_chamber + 1 < CHAMBER_TITLES.size():
		_load_chamber(current_chamber + 1)
	else:
		ui.show_all_complete()


# =============================================================================
# ARCHITECTURAL SHELL & FURNITURE BUILDERS
# =============================================================================
func _build_extra_airlock(door_x: float, wall_z: float, out_dir: float, door_w: float, door_h: float) -> void:
	var door_node := StaticBody3D.new()
	door_node.position = Vector3(door_x, door_h * 0.5, wall_z + out_dir * 0.12)
	chamber_root.add_child(door_node)
	var dmesh := MeshInstance3D.new()
	var dbox := BoxMesh.new()
	dbox.size = Vector3(door_w, door_h, 0.16)
	dmesh.mesh = dbox
	dmesh.material_override = mat_door
	door_node.add_child(dmesh)
	var dcol := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(door_w, door_h, 0.16)
	dcol.shape = dshape
	door_node.add_child(dcol)

	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = IDLE_AMBER
	lmat.emission_enabled = true
	lmat.emission = IDLE_AMBER
	lmat.emission_energy_multiplier = 1.4
	_box(chamber_root, Vector3(door_x, door_h + 0.18, wall_z - out_dir * 0.04), Vector3(0.75, 0.10, 0.06), lmat, false)

	var alc_z := wall_z + out_dir * 1.35
	_box(chamber_root, Vector3(door_x, -0.15, alc_z), Vector3(2.6, 0.3, 2.6), mat_floor, true)
	_box(chamber_root, Vector3(door_x, door_h + 0.15, alc_z), Vector3(2.6, 0.3, 2.6), mat_ceiling, true)
	_box(chamber_root, Vector3(door_x, door_h * 0.5, wall_z + out_dir * 2.65), Vector3(2.6, door_h, 0.2), mat_wall, true)
	_box(chamber_root, Vector3(door_x - 1.25, door_h * 0.5, alc_z), Vector3(0.2, door_h, 2.6), mat_wall, true)
	_box(chamber_root, Vector3(door_x + 1.25, door_h * 0.5, alc_z), Vector3(0.2, door_h, 2.6), mat_wall, true)

	var alc_light := OmniLight3D.new()
	alc_light.position = Vector3(door_x, 2.2, alc_z)
	alc_light.light_color = Color(0.55, 0.95, 0.72)
	alc_light.light_energy = 1.2
	alc_light.omni_range = 4.5
	chamber_root.add_child(alc_light)

	var trig := Area3D.new()
	trig.position = Vector3(door_x, 1.0, alc_z + out_dir * 0.15)
	trig.collision_layer = 0
	trig.collision_mask = 1
	var tcol := CollisionShape3D.new()
	var tshape := BoxShape3D.new()
	tshape.size = Vector3(1.8, 2.0, 1.4)
	tcol.shape = tshape
	trig.add_child(tcol)
	trig.body_entered.connect(_on_exit_airlock_entered)
	chamber_root.add_child(trig)

	extra_exit_doors.append({
		"node": door_node,
		"open_pos": door_node.position + Vector3(0.0, door_h - 0.15, 0.0),
		"lamp_mat": lmat,
	})


func _build_room_shell(width: float, depth: float, height: float, door_x: float, chamber_num: String, door_x2: float = INF, south_door_x: float = INF) -> void:
	extra_exit_doors.clear()
	coop_glass_wall = null
	room_half_w = width * 0.5
	room_half_d = depth * 0.5
	var hw := room_half_w
	var hd := room_half_d
	var wall_t := 0.30
	var door_w := 2.0
	var door_h := 2.55

	_box(chamber_root, Vector3(0, -0.15, 0), Vector3(width + 0.6, 0.3, depth + 0.6), mat_floor, true)
	ceiling_mesh = Node3D.new()
	ceiling_mesh.name = "CeilingGroup"
	chamber_root.add_child(ceiling_mesh)
	_box(ceiling_mesh, Vector3(0, height + 0.15, 0), Vector3(width + 0.6, 0.3, depth + 0.6), mat_ceiling, true)
	if top_down_mode:
		ceiling_mesh.hide()
	if is_instance_valid(top_camera):
		var vp_size := get_viewport().get_visible_rect().size
		var aspect := maxf(1.2, vp_size.x / maxf(1.0, vp_size.y))
		var half_fov := deg_to_rad(top_camera.fov * 0.5)
		var tan_v := tan(half_fov)
		var tan_h := tan_v * aspect
		var needed_h := maxf((depth * 0.5 + 2.3) / tan_v, (width * 0.5 + 1.6) / tan_h) + OPTIC_Y
		top_camera.position = Vector3(0.0, clampf(needed_h, 12.5, 25.0), 0.35)

	# South wall (either solid, or carved for a co-op South wing exit door!)
	if is_finite(south_door_x):
		var s_left := south_door_x - door_w * 0.5
		var s_right := south_door_x + door_w * 0.5
		if s_left > -hw + 0.05:
			var slw := s_left - (-hw)
			_box(chamber_root, Vector3(-hw + slw * 0.5, height * 0.5, hd + wall_t * 0.5), Vector3(slw, height, wall_t), mat_wall, true)
		if hw > s_right + 0.05:
			var srw := hw - s_right
			_box(chamber_root, Vector3(s_right + srw * 0.5, height * 0.5, hd + wall_t * 0.5), Vector3(srw, height, wall_t), mat_wall, true)
		var s_lintel_h := height - door_h
		_box(chamber_root, Vector3(south_door_x, door_h + s_lintel_h * 0.5, hd + wall_t * 0.5), Vector3(door_w + 0.1, s_lintel_h, wall_t), mat_wall, true)
		_build_extra_airlock(south_door_x, hd, 1.0, door_w, door_h)
	else:
		_box(chamber_root, Vector3(0, height * 0.5, hd + wall_t * 0.5), Vector3(width + 0.6, height, wall_t), mat_wall, true)
	_box(chamber_root, Vector3(-hw - wall_t * 0.5, height * 0.5, 0), Vector3(wall_t, height, depth + 0.6), mat_wall, true)
	_box(chamber_root, Vector3(hw + wall_t * 0.5, height * 0.5, 0), Vector3(wall_t, height, depth + 0.6), mat_wall, true)

	# North wall (supports 1 door normally, or 2 symmetric co-op doors when door_x2 is finite!)
	var north_doors: Array[float] = [door_x]
	if is_finite(door_x2):
		north_doors.append(door_x2)
		north_doors.sort()
	var cursor_x := -hw
	var lintel_h := height - door_h
	for ndx in north_doors:
		var dl := ndx - door_w * 0.5
		var dr := ndx + door_w * 0.5
		if dl > cursor_x + 0.05:
			var sw := dl - cursor_x
			_box(chamber_root, Vector3(cursor_x + sw * 0.5, height * 0.5, -hd - wall_t * 0.5), Vector3(sw, height, wall_t), mat_wall, true)
		_box(chamber_root, Vector3(ndx, door_h + lintel_h * 0.5, -hd - wall_t * 0.5), Vector3(door_w + 0.1, lintel_h, wall_t), mat_wall, true)
		cursor_x = dr
	if hw > cursor_x + 0.05:
		var rw := hw - cursor_x
		_box(chamber_root, Vector3(cursor_x + rw * 0.5, height * 0.5, -hd - wall_t * 0.5), Vector3(rw, height, wall_t), mat_wall, true)
	if is_finite(door_x2):
		_build_extra_airlock(door_x2, -hd, -1.0, door_w, door_h)

	dado_nodes.clear()
	var dado_w := _box(chamber_root, Vector3(-hw + 0.02, 0.55, 0), Vector3(0.04, 1.1, depth - 0.1), mat_dado, false)
	var dado_e := _box(chamber_root, Vector3(hw - 0.02, 0.55, 0), Vector3(0.04, 1.1, depth - 0.1), mat_dado, false)
	var show_dado := String(settings.get("wall_style", "arch")) != "arch"
	dado_w.visible = show_dado
	dado_e.visible = show_dado
	dado_nodes.append(dado_w)
	dado_nodes.append(dado_e)

	var plaque_x := door_x - 1.55 if door_x > 0.0 else door_x + 1.55
	plaque_x = clampf(plaque_x, -hw + 0.9, hw - 0.9)
	_box(chamber_root, Vector3(plaque_x, 2.35, -hd + 0.03), Vector3(0.88, 0.88, 0.05), mat_iron, false)
	var num_lbl := Label3D.new()
	num_lbl.text = chamber_num if not chamber_num.is_empty() else ("%02d" % (current_chamber + 1))
	num_lbl.font_size = 110
	num_lbl.pixel_size = 0.0045
	num_lbl.modulate = Color("#f1be72")
	num_lbl.position = Vector3(plaque_x, 2.35, -hd + 0.065)
	chamber_root.add_child(num_lbl)

	var door_node := StaticBody3D.new()
	exit_door_x = door_x
	door_node.position = Vector3(door_x, door_h * 0.5, -hd - 0.12)
	chamber_root.add_child(door_node)
	var dmesh := MeshInstance3D.new()
	var dbox := BoxMesh.new()
	dbox.size = Vector3(door_w, door_h, 0.16)
	dmesh.mesh = dbox
	dmesh.material_override = mat_door
	door_node.add_child(dmesh)
	var dcol := CollisionShape3D.new()
	var dshape := BoxShape3D.new()
	dshape.size = Vector3(door_w, door_h, 0.16)
	dcol.shape = dshape
	door_node.add_child(dcol)
	exit_door = door_node
	exit_door_open_pos = door_node.position + Vector3(0.0, door_h - 0.15, 0.0)

	exit_lamp_mat = StandardMaterial3D.new()
	exit_lamp_mat.albedo_color = IDLE_AMBER
	exit_lamp_mat.emission_enabled = true
	exit_lamp_mat.emission = IDLE_AMBER
	exit_lamp_mat.emission_energy_multiplier = 1.4
	_box(chamber_root, Vector3(door_x, door_h + 0.18, -hd + 0.04), Vector3(0.75, 0.10, 0.06), exit_lamp_mat, false)

	var alc_z := -hd - 1.35
	_box(chamber_root, Vector3(door_x, -0.15, alc_z), Vector3(2.6, 0.3, 2.6), mat_floor, true)
	_box(chamber_root, Vector3(door_x, door_h + 0.15, alc_z), Vector3(2.6, 0.3, 2.6), mat_ceiling, true)
	_box(chamber_root, Vector3(door_x, door_h * 0.5, -hd - 2.65), Vector3(2.6, door_h, 0.2), mat_wall, true)
	_box(chamber_root, Vector3(door_x - 1.25, door_h * 0.5, alc_z), Vector3(0.2, door_h, 2.6), mat_wall, true)
	_box(chamber_root, Vector3(door_x + 1.25, door_h * 0.5, alc_z), Vector3(0.2, door_h, 2.6), mat_wall, true)

	var alc_light := OmniLight3D.new()
	alc_light.position = Vector3(door_x, 2.2, alc_z)
	alc_light.light_color = Color(0.55, 0.95, 0.72)
	alc_light.light_energy = 1.2
	alc_light.omni_range = 4.5
	chamber_root.add_child(alc_light)

	var trig := Area3D.new()
	trig.position = Vector3(door_x, 1.0, alc_z - 0.15)
	trig.collision_layer = 0
	trig.collision_mask = 1
	var tcol := CollisionShape3D.new()
	var tshape := BoxShape3D.new()
	tshape.size = Vector3(1.8, 2.0, 1.4)
	tcol.shape = tshape
	trig.add_child(tcol)
	trig.body_entered.connect(_on_exit_airlock_entered)
	chamber_root.add_child(trig)

	var lamp_diff_mat := StandardMaterial3D.new()
	lamp_diff_mat.albedo_color = Color(0.92, 0.98, 1.0)
	lamp_diff_mat.emission_enabled = true
	lamp_diff_mat.emission = Color(0.82, 0.94, 0.98)
	lamp_diff_mat.emission_energy_multiplier = 1.35
	var lite_lights := OS.has_feature("web") or bool(settings.get("lite_geometry", false))
	for lz in [-hd * 0.48, hd * 0.48]:
		for lx in [-hw * 0.45, hw * 0.45]:
			if not lite_lights:
				var l := OmniLight3D.new()
				l.position = Vector3(lx, height - 0.45, lz)
				l.light_color = Color(0.84, 0.93, 0.95)
				l.light_energy = 0.95
				l.omni_range = 10.5
				chamber_root.add_child(l)
			_box(ceiling_mesh, Vector3(lx, height - 0.04, lz), Vector3(1.42, 0.07, 0.28), mat_iron, false)
			_box(ceiling_mesh, Vector3(lx, height - 0.082, lz), Vector3(1.26, 0.018, 0.18), lamp_diff_mat, false)
	if lite_lights:
		for lx in [-hw * 0.42, hw * 0.42]:
			var l := OmniLight3D.new()
			l.position = Vector3(lx, height - 0.45, 0.0)
			l.light_color = Color(0.84, 0.93, 0.95)
			l.light_energy = 1.32
			l.omni_range = 12.5
			chamber_root.add_child(l)

	_build_ambient_dust(width, depth, height)


func _build_ambient_dust(width: float, depth: float, height: float) -> void:
	# Subtle atmospheric optical dust motes gently drifting inside the chamber (zero collision, no shadows)
	const DUST_COUNT := 90
	var hw := maxf(1.0, width * 0.5 - 0.45)
	var hd := maxf(1.0, depth * 0.5 - 0.45)
	var max_y := maxf(1.2, height - 0.35)
	ambient_dust_bounds = Vector3(hw, max_y, hd)
	ambient_dust_data.clear()
	ambient_dust_time = 0.0

	var sphere := SphereMesh.new()
	sphere.radius = 0.012
	sphere.height = 0.024
	sphere.radial_segments = 6
	sphere.rings = 4

	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	dmat.albedo_color = Color(0.74, 0.92, 0.98, 0.24)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sphere
	mm.instance_count = DUST_COUNT

	var rng := RandomNumberGenerator.new()
	rng.seed = (current_chamber + 1) * 4099 + 17
	for i in DUST_COUNT:
		var pos := Vector3(
			rng.randf_range(-hw, hw),
			rng.randf_range(0.30, max_y),
			rng.randf_range(-hd, hd)
		)
		var vel := Vector3(
			rng.randf_range(-0.020, 0.020),
			rng.randf_range(0.016, 0.042),
			rng.randf_range(-0.020, 0.020)
		)
		var sc := rng.randf_range(0.70, 1.30)
		var entry := {
			"pos": pos,
			"vel": vel,
			"phase": rng.randf_range(0.0, TAU),
			"amp": rng.randf_range(0.035, 0.095),
			"freq": rng.randf_range(0.35, 0.80),
			"scale": sc,
		}
		ambient_dust_data.append(entry)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), pos))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "AmbientOpticalDust"
	mmi.multimesh = mm
	mmi.material_override = dmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visible = String(settings.get("quality", "high")) != "low"
	chamber_root.add_child(mmi)
	ambient_dust_mmi = mmi


func _update_ambient_dust(delta: float) -> void:
	if not is_instance_valid(ambient_dust_mmi) or ambient_dust_mmi.multimesh == null:
		return
	if not bool(settings.get("ambient_dust", true)):
		if ambient_dust_mmi.visible:
			ambient_dust_mmi.hide()
		return
	if not ambient_dust_mmi.visible:
		ambient_dust_mmi.show()

	ambient_dust_time += delta
	var mm := ambient_dust_mmi.multimesh
	var hw := ambient_dust_bounds.x
	var max_y := ambient_dust_bounds.y
	var hd := ambient_dust_bounds.z
	var min_y := 0.25
	var y_span := maxf(0.5, max_y - min_y)

	for i in ambient_dust_data.size():
		var d: Dictionary = ambient_dust_data[i]
		var p: Vector3 = d["pos"]
		var v: Vector3 = d["vel"]
		p += v * delta
		if p.y > max_y:
			p.y -= y_span
		if p.x > hw:
			p.x -= hw * 2.0
		elif p.x < -hw:
			p.x += hw * 2.0
		if p.z > hd:
			p.z -= hd * 2.0
		elif p.z < -hd:
			p.z += hd * 2.0
		d["pos"] = p
		var freq: float = d["freq"]
		var phase: float = d["phase"]
		var amp: float = d["amp"]
		var sc: float = d["scale"]
		var sx := sin(ambient_dust_time * freq + phase) * amp
		var sz := cos(ambient_dust_time * freq * 0.8 + phase * 1.3) * amp
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), Vector3(p.x + sx, p.y, p.z + sz)))


func _add_bench(pos: Vector3, size: Vector3) -> void:
	# Precision optical bench: dark iron top plate + brass perimeter trim + recessed enamel pedestal + base plinth
	_box(chamber_root, pos + Vector3(0, size.y - 0.065, 0), Vector3(size.x, 0.13, size.z), mat_iron, true)
	_box(chamber_root, pos + Vector3(0, size.y - 0.142, 0), Vector3(size.x * 0.96, 0.026, size.z * 0.96), mat_brass, false)
	_box(chamber_root, pos + Vector3(0, (size.y - 0.22) * 0.5 + 0.07, 0), Vector3(size.x * 0.74, size.y - 0.22, size.z * 0.74), mat_enamel, true)
	_box(chamber_root, pos + Vector3(0, 0.04, 0), Vector3(size.x * 0.88, 0.08, size.z * 0.88), mat_iron, false)


func _add_optical_rail(center: Vector3, length: float, axis: Vector3) -> void:
	var along_x := absf(axis.x) > absf(axis.z)
	var base_size := Vector3(length, 0.18, 0.62) if along_x else Vector3(0.62, 0.18, length)
	_box(chamber_root, center + Vector3(0, 0.86, 0), base_size, mat_iron, true)
	for side in [-0.18, 0.18]:
		var rail_off := Vector3(0, 0.98, side) if along_x else Vector3(side, 0.98, 0)
		var rail_sz := Vector3(length - 0.1, 0.06, 0.06) if along_x else Vector3(0.06, 0.06, length - 0.1)
		_box(chamber_root, center + rail_off, rail_sz, mat_brass, false)
	var count := maxi(2, int(round(length / 2.2)) + 1)
	for i in count:
		var t := -0.5 + float(i) / float(count - 1)
		var leg_off := axis.normalized() * (t * (length - 0.5))
		_box(chamber_root, center + leg_off + Vector3(0, 0.39, 0), Vector3(0.24, 0.78, 0.46), mat_enamel, true)


func _add_baffle(pos: Vector3, size: Vector3) -> void:
	_box(chamber_root, pos, size, mat_baffle, true)


func _add_slit_frame(pos: Vector3) -> void:
	_box(chamber_root, pos + Vector3(-0.34, 0, 0), Vector3(0.05, 0.99, 0.478), mat_brass, false)
	_box(chamber_root, pos + Vector3(0.34, 0, 0), Vector3(0.05, 0.99, 0.478), mat_brass, false)
	_box(chamber_root, pos + Vector3(0, 0.52, 0), Vector3(0.74, 0.05, 0.48), mat_brass, false)
	_box(chamber_root, pos + Vector3(0, -0.52, 0), Vector3(0.74, 0.05, 0.48), mat_brass, false)


func _make_interactable(parent: Node3D, id: String, label: String, box_size: Vector3) -> SiteInteractable:
	var area := SiteInteractable.new()
	area.station_id = id
	area.station_name = label
	area.collision_layer = 2
	area.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box_size
	cs.shape = bs
	area.add_child(cs)
	parent.add_child(area)
	return area


func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, with_collision: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_collision:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _build_beam_pool() -> void:
	for i in 96:
		var outer := MeshInstance3D.new()
		var c1 := CylinderMesh.new()
		c1.top_radius = 0.018
		c1.bottom_radius = 0.018
		c1.height = 1.0
		c1.radial_segments = 10
		outer.mesh = c1
		var m1 := StandardMaterial3D.new()
		m1.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m1.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m1.albedo_color = Color(BEAM_COLOR, 0.55)
		outer.material_override = m1
		outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		outer.hide()
		beam_root.add_child(outer)
		beam_pool.append(outer)

		var core := MeshInstance3D.new()
		var c2 := CylinderMesh.new()
		c2.top_radius = 0.007
		c2.bottom_radius = 0.007
		c2.height = 1.0
		c2.radial_segments = 8
		core.mesh = c2
		var m2 := StandardMaterial3D.new()
		m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m2.albedo_color = Color.WHITE
		core.material_override = m2
		core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		core.hide()
		beam_root.add_child(core)
		core_pool.append(core)

		var spot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.032
		sm.height = 0.064
		spot.mesh = sm
		var m3 := StandardMaterial3D.new()
		m3.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m3.albedo_color = BEAM_COLOR
		spot.material_override = m3
		spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spot.hide()
		beam_root.add_child(spot)
		spot_pool.append(spot)


func _place_cylinder(
	seg: MeshInstance3D,
	start: Vector3,
	end: Vector3,
	color: Color,
	intensity := 1.0,
	start_r := 0.018,
	end_r := 0.018,
	polarized := false,
	pol_angle_deg := 0.0
) -> void:
	var offset := end - start
	var length := offset.length()
	if length < 0.002:
		seg.hide()
		return
	var cyl := seg.mesh as CylinderMesh
	if cyl != null:
		cyl.bottom_radius = maxf(0.004, start_r)
		cyl.top_radius = maxf(0.004, end_r)
	var y := offset / length
	var up := Vector3.UP if absf(y.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x := y.cross(up).normalized()
	var z := x.cross(y)
	# Visually flatten polarized beams into subtle ribbons aligned with their polarization plane!
	var b := Basis(x, y * length, z)
	if polarized:
		var rot_pol := Basis(Vector3.UP, deg_to_rad(pol_angle_deg))
		b = Basis(x, y, z) * rot_pol * Basis.from_scale(Vector3(0.55, length, 1.55))
	seg.global_transform = Transform3D(b, (start + end) * 0.5)
	var mat := seg.material_override as StandardMaterial3D
	var vis_i := sqrt(clampf(intensity, 0.0, 1.5))
	var vis_alpha := clampf(0.26 + 0.32 * vis_i, 0.24, 0.60)
	if mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
		mat.albedo_color = Color(color.r * 1.15, color.g * 1.15, color.b * 1.15, vis_alpha)
	else:
		var boost := 1.25 + 0.45 * vis_i
		var c_core := color.lerp(Color.WHITE, 0.55)
		mat.albedo_color = Color(c_core.r * boost, c_core.g * boost, c_core.b * boost, 1.0)
	seg.show()


func _load_external_texture(res_path: String) -> Texture2D:
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(res_path):
		var res := load(res_path)
		if res is Texture2D:
			return res as Texture2D
	return null


func _init_materials() -> void:
	var tex_wall_arch := _load_external_texture("res://textures/wall_architectural_brass.jpg")
	tex_wall_styles = {
		"arch": tex_wall_arch if tex_wall_arch != null else _make_panel_texture(Color(0.27, 0.32, 0.33), Color(0.17, 0.21, 0.22), Color(0.36, 0.42, 0.43), 256),
		"panel": _make_panel_texture(Color(0.27, 0.32, 0.33), Color(0.17, 0.21, 0.22), Color(0.36, 0.42, 0.43), 256),
		"hex": _make_hex_texture(Color(0.25, 0.30, 0.31), Color(0.18, 0.23, 0.25), 192),
		"grid": _make_grid_texture(Color(0.28, 0.33, 0.34), Color(0.21, 0.26, 0.28), 256, 3),
		"solid": null,
	}
	tex_baffle_styles = {
		"panel": _make_panel_texture(Color(0.11, 0.14, 0.15), Color(0.06, 0.08, 0.09), Color(0.19, 0.24, 0.25), 256),
		"hex": _make_hex_texture(Color(0.10, 0.13, 0.14), Color(0.19, 0.27, 0.29), 192),
		"grid": _make_grid_texture(Color(0.11, 0.14, 0.15), Color(0.18, 0.23, 0.25), 256, 2),
		"solid": null,
	}
	tex_floor_grid = _make_grid_texture(Color(0.16, 0.20, 0.21), Color(0.26, 0.35, 0.37), 256, 2)

	mat_wall = _std_mat(Color.WHITE, 0.66, 0.14)
	mat_wall.albedo_texture = tex_wall_styles["arch"]
	mat_wall.uv1_triplanar = true
	mat_wall.uv1_world_triplanar = true
	mat_wall.uv1_scale = Vector3(0.227, 0.227, 0.227)

	mat_dado = _std_mat(Color(0.13, 0.19, 0.19), 0.64, 0.22)
	mat_floor = _std_mat(Color.WHITE, 0.66, 0.16)
	mat_floor.albedo_texture = tex_floor_grid
	mat_floor.uv1_triplanar = true
	mat_floor.uv1_scale = Vector3(1.0, 1.0, 1.0)

	mat_ceiling = _std_mat(Color(0.12, 0.15, 0.16), 0.88, 0.05)
	mat_iron = _std_mat(Color(0.19, 0.22, 0.24), 0.42, 0.70)
	mat_brass = _std_mat(Color(0.84, 0.67, 0.34), 0.24, 0.86)
	mat_enamel = _std_mat(Color(0.16, 0.28, 0.24), 0.38, 0.40)
	mat_mirror_face = _std_mat(Color(0.90, 0.96, 0.98), 0.05, 0.95)
	mat_door = _std_mat(Color(0.23, 0.29, 0.29), 0.50, 0.50)
	mat_baffle = _std_mat(Color.WHITE, 0.80, 0.14)
	mat_baffle.albedo_texture = tex_baffle_styles["panel"]
	mat_baffle.uv1_triplanar = true
	mat_baffle.uv1_scale = Vector3(0.5, 0.5, 0.5)

	mat_splitter_glass = StandardMaterial3D.new()
	mat_splitter_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_splitter_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_splitter_glass.albedo_color = Color(0.55, 0.92, 1.0, 0.36)
	mat_splitter_glass.roughness = 0.06
	mat_splitter_glass.metallic = 0.35
	mat_splitter_glass.emission_enabled = true
	mat_splitter_glass.emission = Color(0.25, 0.58, 0.68)
	mat_splitter_glass.emission_energy_multiplier = 0.28

	mat_convex_glass = StandardMaterial3D.new()
	mat_convex_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_convex_glass.albedo_color = Color(0.68, 0.94, 1.0, 0.34)
	mat_convex_glass.roughness = 0.05
	mat_convex_glass.metallic = 0.25
	mat_convex_glass.emission_enabled = true
	mat_convex_glass.emission = Color(0.22, 0.54, 0.66)
	mat_convex_glass.emission_energy_multiplier = 0.24

	mat_concave_glass = StandardMaterial3D.new()
	mat_concave_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_concave_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_concave_glass.albedo_color = Color(0.85, 0.88, 1.0, 0.30)
	mat_concave_glass.roughness = 0.08
	mat_concave_glass.metallic = 0.22
	mat_concave_glass.emission_enabled = true
	mat_concave_glass.emission = Color(0.32, 0.38, 0.62)
	mat_concave_glass.emission_energy_multiplier = 0.22

	mat_prism_glass = StandardMaterial3D.new()
	mat_prism_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_prism_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_prism_glass.albedo_color = Color(0.86, 0.96, 1.0, 0.38)
	mat_prism_glass.roughness = 0.04
	mat_prism_glass.metallic = 0.28
	mat_prism_glass.emission_enabled = true
	mat_prism_glass.emission = Color(0.36, 0.56, 0.66)
	mat_prism_glass.emission_energy_multiplier = 0.26

	mat_glass_obs = StandardMaterial3D.new()
	mat_glass_obs.albedo_color = Color(0.05, 0.09, 0.10, 0.92)
	mat_glass_obs.roughness = 0.08
	mat_glass_obs.metallic = 0.45
	mat_glass_obs.emission_enabled = true
	mat_glass_obs.emission = Color(0.20, 0.24, 0.22)
	mat_glass_obs.emission_energy_multiplier = 0.22


func _std_mat(color: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m


func _make_grid_texture(base_col: Color, line_col: Color, size := 256, line_w := 2) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(base_col)
	var mid_col := base_col.lerp(line_col, 0.42)
	var half := size / 2
	for y in size:
		for x in size:
			if x < line_w or y < line_w or x >= size - line_w or y >= size - line_w:
				img.set_pixel(x, y, line_col)
			elif abs(x - half) < 1 or abs(y - half) < 1:
				img.set_pixel(x, y, mid_col)
	# Subtle precision corner alignment ticks
	for d in range(line_w + 3, line_w + 9):
		img.set_pixel(d, line_w + 3, line_col)
		img.set_pixel(line_w + 3, d, line_col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_panel_texture(base_col: Color, seam_col: Color, hi_col: Color, size := 256) -> ImageTexture:
	# Cleanroom architectural modular armor panels with recessed seams & subtle corner rivets
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(base_col)
	var half := size / 2
	for y in size:
		for x in size:
			var bx := x % half
			var by := y % half
			if bx < 2 or by < 2 or bx >= half - 1 or by >= half - 1:
				img.set_pixel(x, y, seam_col)
			elif bx == 2 or by == 2:
				img.set_pixel(x, y, hi_col)
			elif (bx == 10 or bx == half - 10) and (by == 10 or by == half - 10):
				img.set_pixel(x, y, seam_col)
			elif abs(bx - 10) <= 1 and abs(by - 10) <= 1:
				img.set_pixel(x, y, hi_col.lerp(base_col, 0.5))
			elif abs(bx - (half - 10)) <= 1 and abs(by - (half - 10)) <= 1:
				img.set_pixel(x, y, hi_col.lerp(base_col, 0.5))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_hex_texture(base_col: Color, edge_col: Color, size := 192) -> ImageTexture:
	# Sleek sci-fi hexagonal carbon / acoustic absorber pattern (tileable)
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var cell := 24.0
	var s3 := sqrt(3.0)
	for y in size:
		for x in size:
			var fx := float(x) / cell
			var fy := float(y) / (cell * s3 * 0.5)
			var row := int(floor(fy))
			var ox := fx + (0.5 if (row & 1) == 1 else 0.0)
			var cx := fposmod(ox, 1.0) - 0.5
			var cy := fposmod(fy, 1.0) - 0.5
			var ax := absf(cx)
			var ay := absf(cy) * (s3 * 0.5)
			var d := maxf(ax, ax * 0.5 + ay * (s3 * 0.5))
			if d > 0.44:
				img.set_pixel(x, y, edge_col)
			else:
				img.set_pixel(x, y, base_col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# =============================================================================
# SANDBOX LAB & CUSTOM LEVEL EDITOR (OPTICS_MAP_v1)
# =============================================================================
func _load_sandbox(with_starter := true) -> void:
	hub_mode = false
	hub_aurora_active = false
	sandbox_mode = true
	sandbox_playtest = false
	custom_playtest_mode = false
	coop_chamber_mode = false
	test_chamber_mode = false
	ui.set_custom_playtest_mode(false)
	sandbox_cursor_unlocked = false
	sandbox_selected_id = ""
	sandbox_seq = 0
	chamber_solved = false
	all_receivers_satisfied = false
	solve_hold_timer = 0.0
	advancing = false
	emitters.clear()
	surfaces.clear()
	controls.clear()
	info_labels.clear()
	receivers.clear()
	exit_door = null
	exit_lamp_mat = null
	carried_id = ""
	coherent_mode = false
	top_drag_id = ""
	top_hover_id = ""
	ceiling_mesh = null
	ambient_dust_mmi = null
	ambient_dust_data.clear()
	ambient_dust_time = 0.0
	last_segments.clear()
	last_hit_receivers.clear()
	last_hit_surfaces.clear()
	prev_satisfied_receivers.clear()
	initial_retrace_done = false
	last_used_portable = 0
	used_demo_this_run = false
	undo_stack.clear()
	_last_rot_undo_id = ""
	_last_rot_undo_ms = -10000

	if is_instance_valid(chamber_root):
		remove_child(chamber_root)
		chamber_root.queue_free()
	chamber_root = Node3D.new()
	chamber_root.name = "Sandbox_Lab"
	add_child(chamber_root)

	# Build real-chamber-identical architectural shell with configurable room size & exit airlock door!
	sandbox_room_w = clampf(sandbox_room_w, 10.0, 24.0)
	sandbox_room_d = clampf(sandbox_room_d, 10.0, 20.0)
	sandbox_room_h = clampf(sandbox_room_h, 3.4, 5.2)
	sandbox_door_x = clampf(sandbox_door_x, -sandbox_room_w * 0.5 + 1.8, sandbox_room_w * 0.5 - 1.8)
	_build_room_shell(sandbox_room_w, sandbox_room_d, sandbox_room_h, sandbox_door_x, "SB")
	_build_ambient_dust(sandbox_room_w, sandbox_room_d, sandbox_room_h)
	_place_player(Vector3(0.0, 0.05, sandbox_room_d * 0.5 - 1.6), 0.0)

	if with_starter:
		_sandbox_spawn("emitter", Vector3(-6.0, OPTIC_Y, 0.0), 90.0, {"c": "white"}, true)
		_sandbox_spawn("receiver", Vector3(6.0, OPTIC_Y, 0.0), 270.0, {"m": "any"}, true)
		_sandbox_spawn("mirror", Vector3(0.0, OPTIC_Y, 2.5), 225.0, {}, true)

	if audio != null and audio.has_method("set_music_theme"):
		audio.set_music_theme("workshop")
	ui.set_chamber(current_chamber, "自由光学沙盒  ·  CUSTOM SANDBOX LAB", "", "【沙盒编辑器】按 TAB 切俯视蓝图，点击下方元件栏自由生成光源/接收屏/光学元件！左键搬运、E/Q/滚轮旋转、F 切颜色与属性、X 删除、Ctrl+Z 撤回；切「试玩模式」即可挑战，按 Esc 导出/导入 OPTICS_MAP_v1 关卡分享码！")
	ui.set_challenge_info("沙盒编辑模式  |  点击下方工具栏生成元件", false, false)
	ui.set_sandbox_mode(true, sandbox_playtest, coherent_mode)
	ui.set_prompt("")
	trace_dirty = true
	retrace_frames = 3
	if coop != null and coop.is_coop_active:
		coop.broadcast_room("chamber", current_chamber)


func _sandbox_spawn(kind: String, pos_override := Vector3(999.0, 0.0, 999.0), angle_override := 999.0, extra := {}, silent := false) -> String:
	if not sandbox_mode and not custom_playtest_mode:
		return ""
	if not silent:
		_push_undo_state()
	sandbox_seq += 1
	var req_id := String(extra.get("id", "")).strip_edges()
	var id := req_id if (not req_id.is_empty() and not controls.has(req_id)) else ("sb_%s_%d" % [kind, sandbox_seq])
	var pos := pos_override
	if pos.x > 900.0:
		if top_down_mode:
			var ang := float(sandbox_seq) * 1.15
			var rad := 1.2 + float(sandbox_seq % 4) * 0.75
			pos = Vector3(clampf(cos(ang) * rad, -room_half_w + 1.2, room_half_w - 1.2), OPTIC_Y, clampf(sin(ang) * rad, -room_half_d + 1.2, room_half_d - 1.2))
		else:
			var cam: Camera3D = player.camera
			var fwd: Vector3 = -cam.global_transform.basis.z
			fwd.y = 0.0
			fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
			var raw_p: Vector3 = player.global_position + fwd * 2.4
			pos = Vector3(clampf(raw_p.x, -room_half_w + 1.0, room_half_w - 1.0), OPTIC_Y, clampf(raw_p.z, -room_half_d + 1.0, room_half_d - 1.0))
	var yaw := angle_override if angle_override < 900.0 else 0.0

	if kind == "emitter":
		_add_sb_emitter(id, pos, yaw if angle_override < 900.0 else 90.0, String(extra.get("c", "white")))
	elif kind == "receiver":
		_add_sb_receiver(id, pos, yaw if angle_override < 900.0 else 270.0, String(extra.get("m", "any")), float(extra.get("req_pol", -1.0)), float(extra.get("min_i", 0.0)), bool(extra.get("wm", false)))
	elif kind == "wall":
		_add_sb_baffle(id, pos, yaw, float(extra.get("wall_w", 1.5)), float(extra.get("wall_h", 3.1)), float(extra.get("wall_d", 0.32)))
	else:
		_add_portable_stand(id, kind, pos, yaw if angle_override < 900.0 else 225.0)
		if controls.has(id):
			var ctrl: Dictionary = controls[id]
			ctrl["sandbox_kind"] = kind
			if extra.has("coat") and ctrl["type"] == "turntable":
				ctrl["coat"] = String(extra["coat"])
				_apply_dichroic_visual(ctrl)
			if extra.has("axis") and (ctrl["type"] == "hwp" or ctrl["type"] == "polarizer"):
				ctrl["axis"] = float(extra["axis"])
				if ctrl["type"] == "hwp":
					_apply_hwp_visual(ctrl)
				else:
					_apply_polarizer_visual(ctrl)
			if extra.has("enabled") and ctrl["type"] == "phase_plate":
				ctrl["enabled"] = bool(extra["enabled"])
				if extra.has("shift"):
					ctrl["shift_deg"] = float(extra["shift"])
					(ctrl["surface"] as Solver.OpticalSurface).phase_shift_deg = float(extra["shift"])
				_apply_phase_plate_visual(ctrl)
			if extra.has("enabled") and ctrl["type"] == "faraday":
				ctrl["enabled"] = bool(extra["enabled"])
				_apply_faraday_visual(ctrl)
			if extra.has("key") and ctrl["type"] == "filter":
				ctrl["key"] = String(extra["key"])
				_apply_filter_visual(ctrl, false)
			if extra.has("flip") and ctrl["type"] == "calcite":
				ctrl["flip"] = float(extra["flip"])
				_apply_calcite_visual(ctrl)
			if extra.has("flip") and ctrl["type"] == "prism":
				ctrl["flip"] = float(extra["flip"])
				ctrl["offset"] = float(extra.get("offset", 0.0))
				_apply_prism_visual(ctrl)

	if controls.has(id):
		var cdict: Dictionary = controls[id]
		cdict["sandbox_kind"] = kind
		var default_lm := "locked" if kind in ["emitter", "receiver", "wall"] else "free"
		cdict["lock_mode"] = String(extra.get("lock_mode", default_lm))
		_apply_sandbox_lock_visual(cdict)
		if sandbox_playtest:
			cdict["free"] = (String(cdict["lock_mode"]) == "free")
		else:
			cdict["free"] = true
	_build_element_info_labels()
	if not silent:
		_select_sandbox_control(id)
		if audio != null:
			audio.play("pickup", 0.04)
	trace_dirty = true
	retrace_frames = 2
	return id


func _sandbox_color_spec(ckey: String) -> Vector3:
	match ckey:
		"red": return Vector3(1.0, 0.0, 0.0)
		"green": return Vector3(0.0, 1.0, 0.0)
		"blue": return Vector3(0.0, 0.0, 1.0)
		"yellow": return Vector3(1.0, 1.0, 0.0)
		"cyan": return Vector3(0.0, 1.0, 1.0)
		"magenta": return Vector3(1.0, 0.0, 1.0)
		_: return Vector3(1.0, 1.0, 1.0)


func _add_sb_emitter(id: String, pos: Vector3, yaw_deg: float, color_key: String) -> void:
	var root := Node3D.new()
	root.name = "SbEmitter_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	# Shared 100% identical Precision Cylindrical Laser Head as real campaign chambers!
	var spec := _sandbox_color_spec(color_key)
	var init_col := Solver.spectrum_to_color(spec) if not spec.is_equal_approx(Vector3.ONE) else BEAM_COLOR
	var evis := _build_emitter_visuals(root, pos, 0.018, init_col, false)
	var ring_mat: StandardMaterial3D = evis["status_mat"]
	var lens_mat: StandardMaterial3D = evis["lens_mat"]

	var origin_node := Node3D.new()
	origin_node.position = Vector3(0, 0, 0.28)
	root.add_child(origin_node)

	var em_dict := {
		"origin_node": origin_node,
		"dir": Vector3.FORWARD,
		"dynamic": true,
		"spectrum": spec,
		"radius": 0.018,
		"divergence": 0.0,
	}
	emitters.append(em_dict)

	var inter := _make_interactable(root, id, "", Vector3(0.84, 1.35, 0.84))
	inter.position = Vector3(0, -0.35, 0)
	var ctrl := {
		"type": "emitter",
		"sandbox_kind": "emitter",
		"free": not sandbox_playtest,
		"node": root,
		"angle": yaw_deg,
		"color_key": color_key,
		"em_dict": em_dict,
		"ring_mat": ring_mat,
		"lens_mat": lens_mat,
		"interactable": inter,
		"tween": null,
	}
	controls[id] = ctrl
	_apply_sb_emitter_visual(ctrl)


func _apply_sb_emitter_visual(ctrl: Dictionary) -> void:
	var ck := String(ctrl.get("color_key", "white"))
	var spec := _sandbox_color_spec(ck)
	var col := Solver.spectrum_to_color(spec) if not spec.is_equal_approx(Vector3.ONE) else BEAM_COLOR
	var em_dict: Dictionary = ctrl["em_dict"]
	em_dict["spectrum"] = spec
	var rmat: StandardMaterial3D = ctrl["ring_mat"]
	rmat.albedo_color = col
	rmat.emission = col
	var lmat: StandardMaterial3D = ctrl.get("lens_mat")
	if lmat != null:
		lmat.albedo_color = Color(col.r * 1.4, col.g * 1.4, col.b * 1.4, 1.0)
	var cname_map := {"white": "白光", "red": "红光", "green": "绿光", "blue": "蓝光", "yellow": "黄光", "cyan": "青光", "magenta": "品红"}
	var cname: String = String(cname_map.get(ck, "白光"))
	var inter: SiteInteractable = ctrl["interactable"]
	inter.station_name = "沙盒激光器 [%s]  [左键/G] 搬运 | [E/Q/滚轮] 旋转 | [F] 换色 | [X] 删除" % cname


func _add_sb_receiver(id: String, pos: Vector3, yaw_deg: float, rec_mode: String, req_pol := -1.0, min_i := 0.0, wall_mount := false) -> void:
	var root := Node3D.new()
	root.name = "SbReceiver_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	var pedestal := Node3D.new()
	pedestal.name = "PedestalBase"
	root.add_child(pedestal)
	_box(pedestal, Vector3(0, -0.66, -0.05), Vector3(0.18, 1.08, 0.18), mat_iron, false)
	_box(pedestal, Vector3(0, -1.16, -0.05), Vector3(0.56, 0.08, 0.56), mat_brass, false)

	# Shared 100% identical Precision Photodetector face rebuilt via _build_receiver_visuals!
	var face_root := Node3D.new()
	face_root.name = "ReceiverFace"
	root.add_child(face_root)

	var surf := Solver.OpticalSurface.new(id, "receiver", root, Vector2(0.30, 0.22), 0.026)
	surfaces.append(surf)
	receivers[id] = {
		"surface": surf,
		"screen_mat": null,
		"ring_mat": null,
		"light": null,
		"req_spec": Vector3.ZERO,
		"idle_col": IDLE_AMBER,
		"mode": "any",
	}

	var inter := _make_interactable(root, id, "", Vector3(0.84, 1.35, 0.84))
	inter.position = Vector3(0, -0.35, 0)
	var ctrl := {
		"type": "receiver",
		"sandbox_kind": "receiver",
		"free": not sandbox_playtest,
		"node": root,
		"angle": yaw_deg,
		"rec_mode": rec_mode,
		"req_pol": req_pol,
		"min_i": min_i,
		"wall_mount": wall_mount,
		"pedestal": pedestal,
		"face_root": face_root,
		"surface": surf,
		"ring_mat": null,
		"interactable": inter,
		"tween": null,
	}
	controls[id] = ctrl
	_apply_sb_receiver_visual(ctrl)


func _apply_sb_receiver_visual(ctrl: Dictionary) -> void:
	var ped: Node3D = ctrl.get("pedestal")
	if is_instance_valid(ped):
		ped.visible = not bool(ctrl.get("wall_mount", false))
	var rm := String(ctrl.get("rec_mode", "any"))
	var req_pol := float(ctrl.get("req_pol", -1.0))
	var min_i := float(ctrl.get("min_i", 0.0))
	var surf: DlcOpticsSolver.OpticalSurface = ctrl["surface"]
	var rec_info: Dictionary = receivers[surf.id]

	var eff_mode := "dark" if rm == "dark" else "any"
	var eff_spec := Vector3.ZERO if (rm == "dark" or rm == "any") else _sandbox_color_spec(rm)
	var eff_pol := -1.0 if rm == "dark" else req_pol
	var eff_min := 0.0 if rm == "dark" else min_i

	surf.receiver_mode = eff_mode
	surf.required_spectrum = eff_spec
	surf.required_pol = eff_pol
	surf.min_intensity = eff_min
	rec_info["mode"] = eff_mode
	rec_info["req_spec"] = eff_spec
	if rm == "dark":
		rec_info["idle_col"] = Color("#7a44ff")
	elif rm == "any":
		rec_info["idle_col"] = IDLE_AMBER
	else:
		rec_info["idle_col"] = Solver.spectrum_to_color(eff_spec)

	# Rebuild the EXACT SAME 3D receiver face as real campaign chambers!
	var face_root: Node3D = ctrl["face_root"]
	for ch in face_root.get_children():
		face_root.remove_child(ch)
		ch.queue_free()
	var vis := _build_receiver_visuals(face_root, eff_mode, eff_spec, eff_min, eff_pol)
	rec_info["screen_mat"] = vis["screen_mat"]
	rec_info["ring_mat"] = vis["ring_mat"]
	rec_info["light"] = vis["light"]
	ctrl["ring_mat"] = vis["ring_mat"]

	var rmap := {"any": "任意光靶", "white": "纯白光靶", "dark": "暗纹靶 (DARK)", "red": "红光靶", "green": "绿光靶", "blue": "蓝光靶", "yellow": "黄光靶", "cyan": "青光靶", "magenta": "品红靶"}
	var inter: SiteInteractable = ctrl["interactable"]
	inter.station_name = "接收屏 [%s]  [左键/G] 搬运 | [E/Q/滚轮] 旋转 | [F] 切目标 | [X] 删除" % String(rmap.get(rm, "接收屏"))


func _add_sb_baffle(id: String, pos: Vector3, yaw_deg: float, w := 1.5, h := 3.1, d := 0.32) -> void:
	var root := Node3D.new()
	root.name = "SbBaffle_%s" % id
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	chamber_root.add_child(root)

	var body_mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, d)
	body_mesh.mesh = bm
	body_mesh.material_override = mat_baffle
	root.add_child(body_mesh)

	var body_sb := StaticBody3D.new()
	var body_col := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(w, h, d)
	body_col.shape = bshape
	body_sb.add_child(body_col)
	root.add_child(body_sb)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("#46e0ff")
	ring_mat.emission_enabled = true
	ring_mat.emission = Color("#46e0ff")
	ring_mat.emission_energy_multiplier = 0.65
	var trim_mesh := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(w + 0.08, 0.04, d + 0.08)
	trim_mesh.mesh = tm
	trim_mesh.material_override = ring_mat
	trim_mesh.position = Vector3(0, -OPTIC_Y + 0.025, 0)
	root.add_child(trim_mesh)

	var inter := _make_interactable(root, id, "", Vector3(maxf(0.8, w), maxf(1.4, h * 0.7), maxf(0.6, d + 0.2)))
	inter.position = Vector3(0, -0.2, 0)
	var inter_col: CollisionShape3D = null
	for ch in inter.get_children():
		if ch is CollisionShape3D:
			inter_col = ch as CollisionShape3D
			break

	var ctrl := {
		"type": "wall",
		"sandbox_kind": "wall",
		"lock_mode": "locked",
		"free": not sandbox_playtest,
		"node": root,
		"angle": yaw_deg,
		"wall_w": w,
		"wall_h": h,
		"wall_d": d,
		"body_mesh": body_mesh,
		"body_col": body_col,
		"trim_mesh": trim_mesh,
		"inter_col": inter_col,
		"ring_mat": ring_mat,
		"interactable": inter,
		"tween": null,
	}
	controls[id] = ctrl
	_apply_sb_baffle_visual(ctrl)


func _apply_sb_baffle_visual(ctrl: Dictionary) -> void:
	var w := clampf(float(ctrl.get("wall_w", 1.5)), 0.3, 12.0)
	var h := clampf(float(ctrl.get("wall_h", 3.1)), 1.0, 4.2)
	var d := clampf(float(ctrl.get("wall_d", 0.32)), 0.2, 4.0)
	ctrl["wall_w"] = w
	ctrl["wall_h"] = h
	ctrl["wall_d"] = d
	var cy := h * 0.5 - OPTIC_Y
	var body_mesh: MeshInstance3D = ctrl.get("body_mesh")
	if body_mesh != null:
		(body_mesh.mesh as BoxMesh).size = Vector3(w, h, d)
		body_mesh.position.y = cy
	var body_col: CollisionShape3D = ctrl.get("body_col")
	if body_col != null:
		(body_col.shape as BoxShape3D).size = Vector3(w, h, d)
		body_col.position.y = cy
	var trim_mesh: MeshInstance3D = ctrl.get("trim_mesh")
	if trim_mesh != null:
		(trim_mesh.mesh as BoxMesh).size = Vector3(w + 0.08, 0.04, d + 0.08)
	var inter_col: CollisionShape3D = ctrl.get("inter_col")
	if inter_col != null:
		(inter_col.shape as BoxShape3D).size = Vector3(maxf(0.8, w), maxf(1.4, h * 0.7), maxf(0.6, d + 0.2))
	var inter: SiteInteractable = ctrl.get("interactable")
	if inter != null:
		inter.station_name = "沙盒墙体 [%.1fm × %.1fm × %.1fm]  [左键/G] 搬运 | [E/Q] 旋转 | 侧边栏自由调尺寸" % [w, d, h]


func _apply_sandbox_lock_visual(ctrl: Dictionary) -> void:
	var sk := String(ctrl.get("sandbox_kind", ""))
	if sk in ["emitter", "receiver", "wall"]:
		return
	var lm := String(ctrl.get("lock_mode", "free"))
	var tb: Node3D = ctrl.get("tripod_base")
	var bb: Node3D = ctrl.get("bench_base")
	if is_instance_valid(tb) and is_instance_valid(bb):
		var is_portable := (lm == "free")
		tb.visible = is_portable
		bb.visible = not is_portable
	var rmat: StandardMaterial3D = ctrl.get("ring_mat")
	if rmat == null:
		return
	if lm == "fixed":
		rmat.albedo_color = Color("#ffcb6b")
		rmat.emission = Color("#ffcb6b")
		rmat.emission_energy_multiplier = 1.15
	elif lm == "locked":
		rmat.albedo_color = Color("#ff5a52")
		rmat.emission = Color("#ff5a52")
		rmat.emission_energy_multiplier = 1.15
	else:
		rmat.albedo_color = Color("#46e0ff")
		rmat.emission = Color("#46e0ff")
		rmat.emission_energy_multiplier = 0.85


func _sandbox_toggle_playtest() -> void:
	if custom_playtest_mode:
		_return_to_sandbox_editor()
		return
	if not sandbox_mode:
		return
	if not carried_id.is_empty():
		_drop_portable()
	sandbox_editor_snapshot = export_sandbox_map_code()
	_load_custom_playtest(sandbox_editor_snapshot)


func _load_custom_playtest(map_code: String) -> bool:
	var code := map_code.strip_edges()
	if not code.begins_with("OPTICS_MAP_v1:"):
		return false
	var json_str := Marshalls.base64_to_utf8(code.substr(14))
	var parsed = JSON.parse_string(json_str)
	if not (parsed is Dictionary) or not parsed.has("items"):
		return false
	var pdict: Dictionary = parsed

	sandbox_editor_snapshot = code
	hub_mode = false
	hub_aurora_active = false
	sandbox_mode = false
	sandbox_playtest = false
	custom_playtest_mode = true
	coop_chamber_mode = false
	test_chamber_mode = false
	sandbox_cursor_unlocked = false
	sandbox_selected_id = ""
	sandbox_seq = 0
	chamber_solved = false
	all_receivers_satisfied = false
	solve_hold_timer = 0.0
	advancing = false
	emitters.clear()
	surfaces.clear()
	controls.clear()
	info_labels.clear()
	receivers.clear()
	exit_door = null
	exit_lamp_mat = null
	carried_id = ""
	top_drag_id = ""
	top_hover_id = ""
	ceiling_mesh = null
	ambient_dust_mmi = null
	ambient_dust_data.clear()
	ambient_dust_time = 0.0
	last_segments.clear()
	last_hit_receivers.clear()
	last_hit_surfaces.clear()
	prev_satisfied_receivers.clear()
	initial_retrace_done = false
	last_used_portable = 0
	used_demo_this_run = false
	undo_stack.clear()
	_last_rot_undo_id = ""
	_last_rot_undo_ms = -10000

	sandbox_room_w = clampf(float(pdict.get("room_w", 16.0)), 10.0, 24.0)
	sandbox_room_d = clampf(float(pdict.get("room_d", 12.0)), 10.0, 20.0)
	sandbox_room_h = clampf(float(pdict.get("room_h", 3.8)), 3.4, 5.2)
	sandbox_door_x = clampf(float(pdict.get("door_x", -4.5)), -sandbox_room_w * 0.5 + 1.8, sandbox_room_w * 0.5 - 1.8)
	coherent_mode = bool(pdict.get("coherent", false))

	if is_instance_valid(chamber_root):
		remove_child(chamber_root)
		chamber_root.queue_free()
	chamber_root = Node3D.new()
	chamber_root.name = "Chamber_CustomPlaytest"
	add_child(chamber_root)

	_build_room_shell(sandbox_room_w, sandbox_room_d, sandbox_room_h, sandbox_door_x, "LAB")
	_build_ambient_dust(sandbox_room_w, sandbox_room_d, sandbox_room_h)
	_place_player(Vector3(0.0, 0.05, room_half_d - 1.8), 0.0)
	if top_down_mode:
		_set_top_down_mode(false)
	if is_instance_valid(player):
		player.set_panel_open(false)

	var raw_items: Array = pdict["items"]
	var locked_cids: Array[String] = []
	for it_raw in raw_items:
		if not (it_raw is Dictionary):
			continue
		var it: Dictionary = it_raw
		var k := String(it.get("k", "mirror"))
		var p := Vector3(
			clampf(float(it.get("x", 0.0)), -room_half_w + 0.22, room_half_w - 0.22),
			OPTIC_Y,
			clampf(float(it.get("z", 0.0)), -room_half_d + 0.22, room_half_d - 0.22)
		)
		var a := float(it.get("a", 0.0))
		var cid := _sandbox_spawn(k, p, a, it, true)
		if controls.has(cid):
			var ctrl: Dictionary = controls[cid]
			var default_lm := "locked" if k in ["emitter", "receiver", "wall"] else "free"
			var lm := String(it.get("lock_mode", default_lm))
			ctrl["lock_mode"] = lm
			ctrl["free"] = (lm == "free")
			_apply_sandbox_lock_visual(ctrl)
			if lm == "locked":
				locked_cids.append(cid)
			elif lm == "fixed":
				var inter: SiteInteractable = ctrl.get("interactable")
				if is_instance_valid(inter):
					inter.station_name = inter.station_name.replace("[左键/G] 搬运 | ", "").replace(" | [X] 删除", "")

	# Strip editor interactables & control entries from locked scenery (emitters, receivers, walls, locked optics)
	# so the custom chamber behaves 100% identically to an official campaign chamber!
	for lcid in locked_cids:
		if controls.has(lcid):
			var lctrl: Dictionary = controls[lcid]
			var inter: SiteInteractable = lctrl.get("interactable")
			if is_instance_valid(inter):
				inter.station_name = ""
				inter.collision_layer = 0
				inter.collision_mask = 0
			controls.erase(lcid)

	_build_element_info_labels()
	ui.set_sandbox_mode(false, false, coherent_mode, false)
	ui.set_custom_playtest_mode(true)
	if audio != null and audio.has_method("set_music_theme"):
		audio.set_music_theme("wave" if coherent_mode else "workshop")
	var title_show := sandbox_level_title if not sandbox_level_title.strip_edges().is_empty() else "自定义测试室  ·  CUSTOM CHAMBER"
	var note_show := sandbox_level_note if not sandbox_level_note.strip_edges().is_empty() else "【真实关卡试玩】点亮全部接收屏开启出口气闸门！按 [R] 重置本关，按 [F5] 随时返回编辑器（不破坏原始设计）。"
	ui.set_chamber(current_chamber, title_show, sandbox_level_sol_text, note_show)
	ui.set_challenge_info("自定义关卡试玩  |  %s  |  [R] 重置  ·  [F5] 返回编辑" % ("相干干涉模式" if coherent_mode else "非相干光学模式"), false, false)
	ui.set_prompt("")
	if audio != null:
		audio.play("switch", 0.03)
	trace_dirty = true
	retrace_frames = 3
	return true


func _return_to_sandbox_editor() -> void:
	if sandbox_editor_snapshot.is_empty():
		_load_sandbox(true)
		return
	var code := sandbox_editor_snapshot
	var json_str := Marshalls.base64_to_utf8(code.substr(14))
	var parsed = JSON.parse_string(json_str)
	if not (parsed is Dictionary) or not parsed.has("items"):
		_load_sandbox(true)
		return
	var pdict: Dictionary = parsed
	sandbox_room_w = clampf(float(pdict.get("room_w", 16.0)), 10.0, 24.0)
	sandbox_room_d = clampf(float(pdict.get("room_d", 12.0)), 10.0, 20.0)
	sandbox_room_h = clampf(float(pdict.get("room_h", 3.8)), 3.4, 5.2)
	sandbox_door_x = clampf(float(pdict.get("door_x", -4.5)), -sandbox_room_w * 0.5 + 1.8, sandbox_room_w * 0.5 - 1.8)
	_load_sandbox(false)
	coherent_mode = bool(pdict.get("coherent", false))
	var raw_items: Array = pdict["items"]
	for it_raw in raw_items:
		if not (it_raw is Dictionary):
			continue
		var it: Dictionary = it_raw
		var k := String(it.get("k", "mirror"))
		var p := Vector3(float(it.get("x", 0.0)), OPTIC_Y, float(it.get("z", 0.0)))
		var a := float(it.get("a", 0.0))
		_sandbox_spawn(k, p, a, it, true)
	ui.set_sandbox_mode(true, false, coherent_mode, false)
	ui.set_sandbox_room_info(sandbox_room_w, sandbox_room_d, sandbox_door_x)
	if audio != null:
		audio.play("switch", 0.03)
	ui.show_solved_banner("✎ 已返回实验室编辑器（原始设计已完整恢复）")
	trace_dirty = true
	retrace_frames = 3


func _sandbox_toggle_coherent() -> void:
	if not sandbox_mode:
		return
	coherent_mode = not coherent_mode
	ui.set_sandbox_mode(true, sandbox_playtest, coherent_mode)
	if audio != null:
		audio.play("switch", 0.03)
	ui.show_solved_banner("物理模式已切换：%s" % ("相干干涉模式 (Coherent)" if coherent_mode else "非相干自由模式 (Incoherent)"))
	trace_dirty = true


func export_sandbox_map_code() -> String:
	if custom_playtest_mode and not sandbox_editor_snapshot.is_empty():
		return sandbox_editor_snapshot
	var items: Array = []
	for cid in controls.keys():
		var ctrl: Dictionary = controls[cid]
		if bool(ctrl.get("stowed", false)):
			continue
		var node: Node3D = ctrl["node"]
		var entry: Dictionary = {
			"id": String(cid),
			"k": String(ctrl.get("sandbox_kind", ctrl.get("type", "mirror"))),
			"x": snappedf(node.position.x, 0.001),
			"z": snappedf(node.position.z, 0.001),
			"a": snappedf(float(ctrl.get("angle", node.rotation_degrees.y)), 0.01),
		}
		if ctrl.has("color_key"):
			entry["c"] = String(ctrl["color_key"])
		if ctrl.has("rec_mode"):
			entry["m"] = String(ctrl["rec_mode"])
			if float(ctrl.get("req_pol", -1.0)) >= 0.0:
				entry["req_pol"] = float(ctrl["req_pol"])
			if float(ctrl.get("min_i", 0.0)) > 0.01:
				entry["min_i"] = float(ctrl["min_i"])
			if bool(ctrl.get("wall_mount", false)):
				entry["wm"] = true
		if ctrl.has("coat"):
			entry["coat"] = String(ctrl["coat"])
		if ctrl.has("axis"):
			entry["axis"] = snappedf(float(ctrl["axis"]), 0.01)
		if ctrl.has("enabled") and (ctrl["type"] == "phase_plate" or ctrl["type"] == "faraday"):
			entry["enabled"] = bool(ctrl["enabled"])
			if ctrl["type"] == "phase_plate" and float(ctrl.get("shift_deg", 180.0)) != 180.0:
				entry["shift"] = float(ctrl["shift_deg"])
		if ctrl.has("key") and ctrl["type"] == "filter":
			entry["key"] = String(ctrl["key"])
		if ctrl.has("flip") and ctrl["type"] == "calcite":
			entry["flip"] = float(ctrl["flip"])
		if ctrl.has("flip") and ctrl["type"] == "prism":
			entry["flip"] = float(ctrl["flip"])
			entry["offset"] = snappedf(float(ctrl.get("offset", 0.0)), 0.01)
		if ctrl.has("lock_mode"):
			entry["lock_mode"] = String(ctrl["lock_mode"])
		if ctrl["type"] == "wall":
			entry["wall_w"] = snappedf(float(ctrl.get("wall_w", 1.5)), 0.01)
			entry["wall_h"] = snappedf(float(ctrl.get("wall_h", 3.1)), 0.01)
			entry["wall_d"] = snappedf(float(ctrl.get("wall_d", 0.32)), 0.01)
		items.append(entry)
	var payload := {
		"v": 2,
		"coherent": coherent_mode,
		"room_w": snappedf(sandbox_room_w, 0.5),
		"room_d": snappedf(sandbox_room_d, 0.5),
		"room_h": snappedf(sandbox_room_h, 0.1),
		"door_x": snappedf(sandbox_door_x, 0.5),
		"items": items,
	}
	return "OPTICS_MAP_v1:" + Marshalls.utf8_to_base64(JSON.stringify(payload))


func import_sandbox_map_code(raw_code: String) -> String:
	var code := raw_code.strip_edges()
	if not code.begins_with("OPTICS_MAP_v1:"):
		return "导入失败：不是有效的 OPTICS_MAP_v1 自定义关卡码。"
	var json_str := Marshalls.base64_to_utf8(code.substr(14))
	var parsed = JSON.parse_string(json_str)
	if not (parsed is Dictionary) or not parsed.has("items"):
		return "导入失败：自定义关卡分享码格式损坏。"
	var pdict: Dictionary = parsed
	var raw_items: Array = pdict["items"]
	if not _load_custom_playtest(code):
		return "导入失败：无法构建自定义关卡。"
	return "已成功导入自定义光学关卡（%.0fm×%.0fm，共 %d 个元件，已进入真实关卡试玩！按 F5 可进入编辑器）！" % [sandbox_room_w, sandbox_room_d, raw_items.size()]


func _capture_playtest_solution() -> Dictionary:
	var sol: Dictionary = {}
	for cid in controls.keys():
		var ctrl: Dictionary = controls[cid]
		var node: Node3D = ctrl.get("node")
		if node == null or not is_instance_valid(node):
			continue
		var entry: Dictionary = {}
		if bool(ctrl.get("stowed", false)):
			entry["stowed"] = true
		else:
			if bool(ctrl.get("free", false)):
				entry["x"] = snappedf(node.position.x, 0.001)
				entry["z"] = snappedf(node.position.z, 0.001)
			entry["a"] = snappedf(float(ctrl.get("angle", node.rotation_degrees.y)), 0.01)
			if ctrl.has("coat"):
				entry["coat"] = String(ctrl["coat"])
			if ctrl.has("axis"):
				entry["axis"] = snappedf(float(ctrl["axis"]), 0.01)
			if ctrl.has("enabled") and (ctrl["type"] == "phase_plate" or ctrl["type"] == "faraday" or ctrl["type"] == "polarizer"):
				entry["enabled"] = bool(ctrl["enabled"])
			if ctrl.has("key") and ctrl["type"] == "filter":
				entry["key"] = String(ctrl["key"])
			if ctrl.has("flip") and (ctrl["type"] == "calcite" or ctrl["type"] == "prism"):
				entry["flip"] = float(ctrl["flip"])
			if ctrl.has("offset") and ctrl["type"] == "prism":
				entry["offset"] = snappedf(float(ctrl["offset"]), 0.01)
		sol[String(cid)] = entry
	return sol


func _apply_custom_solution_dict(sol: Dictionary) -> void:
	for cid_raw in sol.keys():
		var cid := String(cid_raw)
		if not controls.has(cid):
			continue
		var ctrl: Dictionary = controls[cid]
		var val = sol[cid_raw]
		if not (val is Dictionary):
			continue
		var entry: Dictionary = val
		var node: Node3D = ctrl.get("node")
		var stowed := bool(entry.get("stowed", false))
		ctrl["stowed"] = stowed
		if is_instance_valid(node):
			node.visible = not stowed
			if stowed:
				node.position.y = -10.0
			else:
				if entry.has("x") or entry.has("z"):
					node.position = Vector3(float(entry.get("x", node.position.x)), OPTIC_Y, float(entry.get("z", node.position.z)))
				elif node.position.y < 0.0:
					node.position.y = OPTIC_Y
				if entry.has("a"):
					ctrl["angle"] = float(entry["a"])
					node.rotation_degrees.y = float(entry["a"])
		var ctype: String = String(ctrl.get("type", ""))
		if entry.has("coat") and ctype == "turntable":
			ctrl["coat"] = String(entry["coat"])
			_apply_dichroic_visual(ctrl)
		if entry.has("axis"):
			ctrl["axis"] = float(entry["axis"])
			if ctype == "hwp":
				_apply_hwp_visual(ctrl)
			elif ctype == "polarizer":
				_apply_polarizer_visual(ctrl)
		if entry.has("enabled"):
			ctrl["enabled"] = bool(entry["enabled"])
			if ctype == "faraday":
				_apply_faraday_visual(ctrl)
			elif ctype == "phase_plate":
				_apply_phase_plate_visual(ctrl)
			elif ctype == "polarizer":
				_apply_polarizer_visual(ctrl)
		if entry.has("key") and ctype == "filter":
			ctrl["key"] = String(entry["key"])
			_apply_filter_visual(ctrl, false)
		if entry.has("flip") and ctype == "calcite":
			ctrl["flip"] = float(entry["flip"])
			_apply_calcite_visual(ctrl)
		if (entry.has("flip") or entry.has("offset")) and ctype == "prism":
			if entry.has("flip"):
				ctrl["flip"] = float(entry["flip"])
			if entry.has("offset"):
				ctrl["offset"] = float(entry["offset"])
			_apply_prism_visual(ctrl)


func get_custom_levels_dir() -> String:
	# On Web exports, res:// is read-only inside .pck; always write to user:// (IndexedDB).
	if not OS.has_feature("web"):
		var res_abs := ProjectSettings.globalize_path("res://custom_levels")
		if not res_abs.is_empty():
			var err := DirAccess.make_dir_recursive_absolute(res_abs)
			if err == OK:
				return res_abs
	var user_abs := ProjectSettings.globalize_path("user://custom_levels")
	DirAccess.make_dir_recursive_absolute(user_abs)
	return user_abs


func _sanitize_level_id(raw_id: String) -> String:
	var s := raw_id.strip_edges().to_lower()
	var out := ""
	for i in range(s.length()):
		var ch := s[i]
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-":
			out += ch
		elif ch == " ":
			out += "_"
	return out if not out.is_empty() else "custom_level_01"


func export_local_level_dict(meta := {}) -> Dictionary:
	var map_code := export_sandbox_map_code()
	var json_str := Marshalls.base64_to_utf8(map_code.substr(14))
	var parsed = JSON.parse_string(json_str)
	var base: Dictionary = parsed if (parsed is Dictionary) else {"items": []}
	var lid := _sanitize_level_id(String(meta.get("id", sandbox_level_id)))
	var ltitle := String(meta.get("title", sandbox_level_title)).strip_edges()
	if ltitle.is_empty():
		ltitle = lid
	var lnote := String(meta.get("principle_note", sandbox_level_note)).strip_edges()
	var lsol_txt := String(meta.get("solution_text", sandbox_level_sol_text)).strip_edges()
	sandbox_level_id = lid
	sandbox_level_title = ltitle
	sandbox_level_note = lnote
	sandbox_level_sol_text = lsol_txt
	return {
		"schema": "OPTICS_LEVEL_v1",
		"id": lid,
		"title": ltitle,
		"principle_note": lnote,
		"solution_text": lsol_txt,
		"verified": sandbox_level_verified,
		"coherent": bool(base.get("coherent", coherent_mode)),
		"room_w": float(base.get("room_w", sandbox_room_w)),
		"room_d": float(base.get("room_d", sandbox_room_d)),
		"room_h": float(base.get("room_h", sandbox_room_h)),
		"door_x": float(base.get("door_x", sandbox_door_x)),
		"items": base.get("items", []),
		"solution": sandbox_level_solution.duplicate(true),
	}


func save_local_level_json(meta := {}) -> Dictionary:
	var payload := export_local_level_dict(meta)
	var dir_path := get_custom_levels_dir()
	var lid := String(payload["id"])
	var full_path := dir_path.path_join("%s.json" % lid)
	var f := FileAccess.open(full_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "path": full_path, "id": lid, "msg": "导出失败：无法写入文件 %s" % full_path}
	f.store_string(JSON.stringify(payload, "\t") + "\n")
	f.close()
	var sol_cnt: int = (payload["solution"] as Dictionary).size()
	var ver_str := "已验证最优解(%d件)" % sol_cnt if bool(payload["verified"]) and sol_cnt > 0 else "未试玩验证（通关试玩一次后会自动写入最优解）"
	return {
		"ok": true,
		"path": full_path,
		"id": lid,
		"msg": "★ 已导出本地关卡：%s.json（%s）" % [lid, ver_str],
	}


func list_local_custom_levels() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen_paths: Dictionary = {}
	var dirs: Array[String] = [get_custom_levels_dir()]
	var user_dir := ProjectSettings.globalize_path("user://custom_levels")
	if not user_dir.is_empty() and user_dir != dirs[0] and DirAccess.dir_exists_absolute(user_dir):
		dirs.append(user_dir)
	for dpath in dirs:
		var da := DirAccess.open(dpath)
		if da == null:
			continue
		da.list_dir_begin()
		var fname := da.get_next()
		while not fname.is_empty():
			if not da.current_is_dir() and fname.to_lower().ends_with(".json"):
				var fpath := dpath.path_join(fname)
				if not seen_paths.has(fpath):
					seen_paths[fpath] = true
					var txt := FileAccess.get_file_as_string(fpath)
					var parsed = JSON.parse_string(txt)
					if parsed is Dictionary and parsed.has("items"):
						var pd: Dictionary = parsed
						out.append({
							"id": String(pd.get("id", fname.get_basename())),
							"title": String(pd.get("title", fname.get_basename())),
							"path": fpath,
							"verified": bool(pd.get("verified", false)),
							"item_count": (pd["items"] as Array).size(),
							"coherent": bool(pd.get("coherent", false)),
							"has_solution": (pd.get("solution") is Dictionary) and not (pd["solution"] as Dictionary).is_empty(),
						})
			fname = da.get_next()
		da.list_dir_end()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	return out


func load_local_level_json(file_path: String, playtest := false) -> Dictionary:
	var txt := FileAccess.get_file_as_string(file_path)
	if txt.is_empty():
		return {"ok": false, "msg": "导入失败：无法读取文件 %s" % file_path}
	var parsed = JSON.parse_string(txt)
	if not (parsed is Dictionary) or not parsed.has("items"):
		return {"ok": false, "msg": "导入失败：JSON 格式无效或缺少 items 字段"}
	var pd: Dictionary = parsed
	sandbox_level_id = _sanitize_level_id(String(pd.get("id", file_path.get_file().get_basename())))
	sandbox_level_title = String(pd.get("title", sandbox_level_id))
	sandbox_level_note = String(pd.get("principle_note", ""))
	sandbox_level_sol_text = String(pd.get("solution_text", ""))
	sandbox_level_verified = bool(pd.get("verified", false))
	sandbox_level_solution = (pd["solution"] as Dictionary).duplicate(true) if pd.get("solution") is Dictionary else {}
	var map_payload := {
		"v": 2,
		"coherent": bool(pd.get("coherent", false)),
		"room_w": clampf(float(pd.get("room_w", 16.0)), 10.0, 24.0),
		"room_d": clampf(float(pd.get("room_d", 12.0)), 10.0, 20.0),
		"room_h": clampf(float(pd.get("room_h", 3.8)), 3.4, 5.2),
		"door_x": float(pd.get("door_x", -4.5)),
		"items": pd["items"],
	}
	var code := "OPTICS_MAP_v1:" + Marshalls.utf8_to_base64(JSON.stringify(map_payload))
	sandbox_editor_snapshot = code
	if playtest:
		_load_custom_playtest(code)
		return {"ok": true, "msg": "★ 已加载本地关卡试玩：%s (%s)" % [sandbox_level_title, sandbox_level_id]}
	_return_to_sandbox_editor()
	ui.show_solved_banner("★ 已导入本地关卡到编辑器：%s (%s)" % [sandbox_level_title, sandbox_level_id])
	return {"ok": true, "msg": "★ 已导入本地关卡到编辑器：%s (%s)" % [sandbox_level_title, sandbox_level_id]}


func _push_local_levels_to_ui() -> void:
	if ui != null and ui.has_method("set_local_levels_data"):
		ui.set_local_levels_data(
			list_local_custom_levels(),
			get_custom_levels_dir(),
			{
				"id": sandbox_level_id,
				"title": sandbox_level_title,
				"principle_note": sandbox_level_note,
				"solution_text": sandbox_level_sol_text,
				"verified": sandbox_level_verified,
				"sol_count": sandbox_level_solution.size(),
			}
		)


func _on_local_level_save(meta: Dictionary) -> void:
	var res := save_local_level_json(meta)
	_push_local_levels_to_ui()
	if audio != null:
		audio.play("solved" if bool(res["ok"]) else "ui", 0.03)
	ui.show_solved_banner(String(res["msg"]))


func _on_local_level_load(file_path: String, playtest: bool) -> void:
	var res := load_local_level_json(file_path, playtest)
	if audio != null:
		audio.play("switch" if bool(res["ok"]) else "ui", 0.03)
	if not bool(res["ok"]):
		ui.show_solved_banner(String(res["msg"]))


func _on_sandbox_room_changed(prop: String, val: float) -> void:
	if not sandbox_mode:
		return
	var saved_code := export_sandbox_map_code()
	var was_playtest := sandbox_playtest
	match prop:
		"room_w":
			sandbox_room_w = clampf(val, 10.0, 24.0)
		"room_d":
			sandbox_room_d = clampf(val, 10.0, 20.0)
		"door_x":
			sandbox_door_x = clampf(val, -sandbox_room_w * 0.5 + 1.8, sandbox_room_w * 0.5 - 1.8)
	# Rebuild shell preserving all placed elements!
	var json_str := Marshalls.base64_to_utf8(saved_code.substr(14))
	var parsed = JSON.parse_string(json_str)
	var prev_coherent := coherent_mode
	_load_sandbox(false)
	coherent_mode = prev_coherent
	if parsed is Dictionary and parsed.has("items"):
		for it_raw in (parsed["items"] as Array):
			if it_raw is Dictionary:
				var it: Dictionary = it_raw
				var p := Vector3(
					clampf(float(it.get("x", 0.0)), -room_half_w + 0.6, room_half_w - 0.6),
					OPTIC_Y,
					clampf(float(it.get("z", 0.0)), -room_half_d + 0.6, room_half_d - 0.6)
				)
				_sandbox_spawn(String(it.get("k", "mirror")), p, float(it.get("a", 0.0)), it, true)
	if was_playtest:
		_sandbox_toggle_playtest()
	ui.set_sandbox_room_info(sandbox_room_w, sandbox_room_d, sandbox_door_x)
	trace_dirty = true
	retrace_frames = 3


func _select_sandbox_control(id: String) -> void:
	if not sandbox_mode:
		return
	if id.is_empty() or not controls.has(id) or bool(controls[id].get("stowed", false)):
		sandbox_selected_id = ""
		ui.set_sandbox_inspector({})
		return
	sandbox_selected_id = id
	var ctrl: Dictionary = controls[id]
	var node: Node3D = ctrl["node"]
	var info: Dictionary = {
		"id": id,
		"type": String(ctrl.get("type", "")),
		"sandbox_kind": String(ctrl.get("sandbox_kind", ctrl.get("type", ""))),
		"name": _format_element_display_name(id, ctrl),
		"pos": node.position if is_instance_valid(node) else Vector3.ZERO,
		"angle": float(ctrl.get("angle", node.rotation_degrees.y if is_instance_valid(node) else 0.0)),
		"locked": not bool(ctrl.get("free", true)),
	}
	for k in ["color_key", "rec_mode", "req_pol", "min_i", "wall_mount", "coat", "key", "axis", "enabled", "shift_deg", "flip", "offset", "lock_mode", "wall_w", "wall_h", "wall_d"]:
		if ctrl.has(k):
			info[k] = ctrl[k]
	if String(ctrl.get("type", "")) == "receiver" and ctrl.has("surface"):
		info["live_status"] = _format_receiver_info(id, ctrl["surface"])
	ui.set_sandbox_inspector(info)


func _refresh_sandbox_inspector_if_selected(cid := "") -> void:
	if not sandbox_mode or sandbox_selected_id.is_empty():
		return
	if not cid.is_empty() and cid != sandbox_selected_id:
		return
	if not controls.has(sandbox_selected_id):
		return
	var foc := get_viewport().gui_get_focus_owner()
	if foc is LineEdit:
		return
	_select_sandbox_control(sandbox_selected_id)


func _on_sandbox_prop_changed(id: String, prop: String, value: Variant) -> void:
	if not sandbox_mode or not controls.has(id):
		return
	var ctrl: Dictionary = controls[id]
	if sandbox_playtest and String(ctrl.get("lock_mode", "free")) == "locked":
		return
	_push_undo_state()
	if prop == "angle":
		var a := fposmod(float(value), 360.0)
		ctrl["angle"] = a
		(ctrl["node"] as Node3D).rotation_degrees.y = a
	elif prop == "pos_x":
		var rnode: Node3D = ctrl["node"]
		rnode.position.x = clampf(float(value), -room_half_w + 0.22, room_half_w - 0.22)
	elif prop == "pos_z":
		var rnode: Node3D = ctrl["node"]
		rnode.position.z = clampf(float(value), -room_half_d + 0.22, room_half_d - 0.22)
	elif prop == "lock_mode":
		ctrl["lock_mode"] = String(value)
		_apply_sandbox_lock_visual(ctrl)
		if sandbox_playtest:
			ctrl["free"] = (String(value) == "free")
	elif prop == "wall_w" or prop == "wall_h" or prop == "wall_d":
		ctrl[prop] = float(value)
		_apply_sb_baffle_visual(ctrl)
	elif prop == "color_key":
		ctrl["color_key"] = String(value)
		_apply_sb_emitter_visual(ctrl)
	elif prop == "rec_mode":
		ctrl["rec_mode"] = String(value)
		_apply_sb_receiver_visual(ctrl)
	elif prop == "req_pol":
		ctrl["req_pol"] = float(value)
		_apply_sb_receiver_visual(ctrl)
	elif prop == "min_i":
		ctrl["min_i"] = float(value)
		_apply_sb_receiver_visual(ctrl)
	elif prop == "wall_mount":
		ctrl["wall_mount"] = bool(value)
		_apply_sb_receiver_visual(ctrl)
	elif prop == "snap_wall":
		var side := String(value)
		var rnode: Node3D = ctrl["node"]
		ctrl["wall_mount"] = true
		match side:
			"north":
				rnode.position = Vector3(clampf(rnode.position.x, -room_half_w + 0.7, room_half_w - 0.7), OPTIC_Y, -room_half_d + 0.22)
				ctrl["angle"] = 0.0
			"south":
				rnode.position = Vector3(clampf(rnode.position.x, -room_half_w + 0.7, room_half_w - 0.7), OPTIC_Y, room_half_d - 0.22)
				ctrl["angle"] = 180.0
			"west":
				rnode.position = Vector3(-room_half_w + 0.22, OPTIC_Y, clampf(rnode.position.z, -room_half_d + 0.7, room_half_d - 0.7))
				ctrl["angle"] = 90.0
			"east":
				rnode.position = Vector3(room_half_w - 0.22, OPTIC_Y, clampf(rnode.position.z, -room_half_d + 0.7, room_half_d - 0.7))
				ctrl["angle"] = 270.0
		rnode.rotation_degrees.y = float(ctrl["angle"])
		_apply_sb_receiver_visual(ctrl)
	elif prop == "coat":
		ctrl["coat"] = String(value)
		_apply_dichroic_visual(ctrl)
	elif prop == "axis":
		ctrl["axis"] = float(value)
		if ctrl["type"] == "hwp":
			_apply_hwp_visual(ctrl)
		elif ctrl["type"] == "polarizer":
			_apply_polarizer_visual(ctrl)
	elif prop == "enabled":
		ctrl["enabled"] = bool(value)
		if ctrl["type"] == "phase_plate":
			_apply_phase_plate_visual(ctrl)
		elif ctrl["type"] == "faraday":
			_apply_faraday_visual(ctrl)
	elif prop == "key":
		ctrl["key"] = String(value)
		if ctrl["type"] == "filter":
			_apply_filter_visual(ctrl, false)
	elif prop == "shift_deg":
		ctrl["shift_deg"] = float(value)
		if ctrl["type"] == "phase_plate":
			(ctrl["surface"] as Solver.OpticalSurface).phase_shift_deg = float(value)
			_apply_phase_plate_visual(ctrl)
	elif prop == "flip":
		ctrl["flip"] = float(value)
		if ctrl["type"] == "calcite":
			_apply_calcite_visual(ctrl)
		else:
			_apply_prism_visual(ctrl)
	elif prop == "offset":
		ctrl["offset"] = float(value)
		_apply_prism_visual(ctrl)
	_refresh_element_info_labels()
	_select_sandbox_control(id)
	trace_dirty = true
	retrace_frames = 2


func _on_sandbox_duplicate(id: String) -> void:
	if not sandbox_mode or not controls.has(id):
		return
	var ctrl: Dictionary = controls[id]
	var skind := String(ctrl.get("sandbox_kind", ctrl.get("type", "mirror")))
	var node: Node3D = ctrl["node"]
	var new_pos := Vector3(clampf(node.position.x + 1.1, -room_half_w + 1.0, room_half_w - 1.0), OPTIC_Y, clampf(node.position.z + 0.6, -room_half_d + 1.0, room_half_d - 1.0))
	var extra: Dictionary = {}
	for k in ["color_key", "rec_mode", "req_pol", "min_i", "wall_mount", "coat", "key", "axis", "enabled", "shift_deg", "flip", "offset", "lock_mode", "wall_w", "wall_h", "wall_d"]:
		if ctrl.has(k):
			extra[k] = ctrl[k]
	if extra.has("color_key"):
		extra["c"] = extra["color_key"]
	if extra.has("rec_mode"):
		extra["m"] = extra["rec_mode"]
	_sandbox_spawn(skind, new_pos, float(ctrl.get("angle", node.rotation_degrees.y)), extra, false)


func _on_sandbox_delete(id: String) -> void:
	if not sandbox_mode or not controls.has(id):
		return
	var ctrl: Dictionary = controls[id]
	if carried_id == id:
		carried_id = ""
	if top_drag_id == id:
		top_drag_id = ""
	if top_hover_id == id:
		top_hover_id = ""
	if ctrl.has("em_dict"):
		emitters.erase(ctrl["em_dict"])
	if ctrl.has("surface"):
		surfaces.erase(ctrl["surface"])
	if receivers.has(id):
		receivers.erase(id)
	var node: Node3D = ctrl.get("node")
	if is_instance_valid(node):
		node.queue_free()
	controls.erase(id)
	_select_sandbox_control("")
	_build_element_info_labels()
	_update_challenge_hud()
	if audio != null:
		audio.play("ui", 0.02)
	trace_dirty = true
	retrace_frames = 2


func _on_sandbox_cursor_toggled() -> void:
	if not sandbox_mode or top_down_mode:
		return
	sandbox_cursor_unlocked = not sandbox_cursor_unlocked
	if sandbox_cursor_unlocked:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_instance_valid(player):
			player.set_panel_open(true)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if is_instance_valid(player):
			player.set_panel_open(false)
	ui.set_sandbox_mode(true, sandbox_playtest, coherent_mode, sandbox_cursor_unlocked)


# =============================================================================
# SECTOR Ω — 2-PLAYER LAN CO-OP CHAMBERS & STATE SYNC
# =============================================================================
func _load_coop_chamber(coop_idx: int) -> void:
	hub_mode = false
	sandbox_mode = false
	sandbox_playtest = false
	custom_playtest_mode = false
	coop_chamber_mode = true
	current_coop_chamber = clampi(coop_idx, 0, CoopChambers.COOP_TITLES.size() - 1)
	ui.set_sandbox_mode(false, false, false)
	ui.set_custom_playtest_mode(false)
	hub_aurora_active = false
	chamber_solved = false
	all_receivers_satisfied = false
	solve_hold_timer = 0.0
	advancing = false
	emitters.clear()
	surfaces.clear()
	controls.clear()
	info_labels.clear()
	receivers.clear()
	exit_door = null
	exit_lamp_mat = null
	carried_id = ""
	top_drag_id = ""
	top_hover_id = ""
	ceiling_mesh = null
	ambient_dust_mmi = null
	ambient_dust_data.clear()
	ambient_dust_time = 0.0
	last_segments.clear()
	last_hit_receivers.clear()
	last_hit_surfaces.clear()
	prev_satisfied_receivers.clear()
	initial_retrace_done = false
	undo_stack.clear()

	if is_instance_valid(chamber_root):
		remove_child(chamber_root)
		chamber_root.queue_free()
	chamber_root = Node3D.new()
	chamber_root.name = "Coop_Omega_%02d" % (current_coop_chamber + 1)
	add_child(chamber_root)

	var is_p2 := (coop != null and coop.is_coop_active and not coop.is_host)
	CoopChambers.build_coop(self, current_coop_chamber, is_p2)
	if audio != null and audio.has_method("set_music_theme"):
		audio.set_music_theme(CoopChambers.get_music_theme(current_coop_chamber))
	_build_element_info_labels()
	ui.set_chamber(current_chamber, "SECTOR Ω 双人翼  ·  %s" % CoopChambers.COOP_TITLES[current_coop_chamber], "", "【双人协同测试室】透明玻璃幕墙隔开 P1 与 P2 两翼，但激光可无损穿透！按 [T] 键可向搭档发射全息定位标记；两人需协作点亮全部接收屏！")
	ui.set_challenge_info("SECTOR Ω 双人协同  |  当前身份：%s  |  按 [T] 标记位置" % ("P2 搭档" if is_p2 else "P1 房主"), false, false)
	ui.set_prompt("")
	trace_dirty = true
	retrace_frames = 3
	if coop != null and coop.is_coop_active:
		coop.broadcast_room("coop", current_coop_chamber)


func get_current_room_key() -> String:
	if hub_mode:
		return "hub"
	if sandbox_mode:
		return "sandbox"
	if coop_chamber_mode:
		return "coop:%d" % current_coop_chamber
	if test_chamber_mode:
		return "test:%d" % current_test_chamber
	return "chamber:%s" % Catalog.get_chamber_id(current_chamber)


func _encode_coop_hub_records() -> String:
	var src: Dictionary = records if (coop == null or coop.is_host or coop_hub_records.is_empty()) else coop_hub_records
	var payload := {
		"completed": src.get("completed", {}),
		"hub_unlocked": src.get("hub_unlocked", {}),
	}
	return JSON.stringify(payload)


func _coop_push_current_room() -> void:
	if coop == null or not coop.is_coop_active:
		return
	if hub_mode:
		coop.broadcast_room("hub", 0, _encode_coop_hub_records())
	elif sandbox_mode:
		coop.broadcast_room("sandbox", 0, export_sandbox_map_code())
	elif coop_chamber_mode:
		coop.broadcast_room("coop", current_coop_chamber)
	elif test_chamber_mode:
		coop.broadcast_room("test", current_test_chamber)
	else:
		coop.broadcast_room("chamber", current_chamber)
	coop.broadcast_full_state(_capture_controls_state())


func _coop_apply_remote_room(mode: String, idx: int, extra_code: String) -> void:
	if coop != null:
		coop.remote_held_id = ""
		coop._remote_held_has_pose = false
	if mode == "hub":
		if not extra_code.is_empty():
			var parsed = JSON.parse_string(extra_code)
			if parsed is Dictionary:
				coop_hub_records = parsed
		_load_hub()
	elif mode == "coop":
		_load_coop_chamber(idx)
	elif mode == "test":
		_load_test_chamber(idx)
	elif mode == "sandbox":
		if not extra_code.is_empty():
			import_sandbox_map_code(extra_code)
		else:
			_load_sandbox(true)
	else:
		_load_chamber(idx)


func _coop_apply_hub_toy(sid: String) -> void:
	if not hub_mode:
		return
	var dummy := SiteInteractable.new()
	dummy.station_id = sid
	_on_station_forward(dummy)
	dummy.free()


func _coop_broadcast_single(cid: String) -> void:
	if coop == null or not coop.is_coop_active or not controls.has(cid):
		return
	var ctrl: Dictionary = controls[cid]
	var ctype: String = String(ctrl.get("type", ""))
	var entry: Dictionary = {"stowed": bool(ctrl.get("stowed", false))}
	var node: Node3D = ctrl.get("node")
	if node != null and is_instance_valid(node):
		# Use authoritative target transform (never stale mid-tween node transform!)
		if ctype == "rail" and ctrl.has("origin") and ctrl.has("axis") and ctrl.has("offset"):
			entry["pos"] = (ctrl["origin"] as Vector3) + (ctrl["axis"] as Vector3) * float(ctrl["offset"])
		else:
			entry["pos"] = node.position
		if ctype == "turntable" and ctrl.has("angle"):
			entry["rot_y"] = float(ctrl["angle"])
		else:
			entry["rot_y"] = node.rotation_degrees.y
	for k in ["angle", "offset", "flip", "coat", "key", "axis", "enabled", "color_key", "rec_mode"]:
		if ctrl.has(k):
			entry[k] = ctrl[k]
	coop.broadcast_control(cid, entry)


func _coop_apply_remote_control(cid: String, entry: Dictionary) -> void:
	if not controls.has(cid):
		return
	var snap: Dictionary = {cid: entry}
	_restore_controls_state(snap)


# =============================================================================
# TEST CHAMBERS CATEGORY (SETTINGS-ONLY DRAFT / TUNING CHAMBERS)
# =============================================================================
func _load_test_chamber(test_idx: int) -> void:
	hub_mode = false
	sandbox_mode = false
	sandbox_playtest = false
	custom_playtest_mode = false
	coop_chamber_mode = false
	test_chamber_mode = true
	current_test_chamber = clampi(test_idx, 0, TestChambers.get_count() - 1)
	ui.set_sandbox_mode(false, false, false)
	ui.set_custom_playtest_mode(false)
	hub_aurora_active = false
	chamber_solved = false
	all_receivers_satisfied = false
	solve_hold_timer = 0.0
	advancing = false
	emitters.clear()
	surfaces.clear()
	controls.clear()
	info_labels.clear()
	receivers.clear()
	exit_door = null
	exit_lamp_mat = null
	carried_id = ""
	top_drag_id = ""
	top_hover_id = ""
	ceiling_mesh = null
	ambient_dust_mmi = null
	ambient_dust_data.clear()
	ambient_dust_time = 0.0
	last_segments.clear()
	last_hit_receivers.clear()
	last_hit_surfaces.clear()
	prev_satisfied_receivers.clear()
	initial_retrace_done = false
	undo_stack.clear()

	if is_instance_valid(chamber_root):
		remove_child(chamber_root)
		chamber_root.queue_free()
	chamber_root = Node3D.new()
	var meta := TestChambers.get_test_info(current_test_chamber)
	chamber_root.name = "Test_%s" % String(meta["id"])
	add_child(chamber_root)

	TestChambers.build_test(self, current_test_chamber)
	if audio != null and audio.has_method("set_music_theme"):
		audio.set_music_theme(String(meta.get("theme", "geometric")))
	_build_element_info_labels()
	ui.set_chamber(current_chamber, "%s  [ID: %s]" % [String(meta["title"]), String(meta["id"])], "", "【测试关卡类】仅在设置面板中可见，使用独立永久 ID，不影响正式关卡进度与排序。")
	ui.set_challenge_info("测试关卡 ID：%s  |  通关后气闸门将自动开启" % String(meta["id"]), false, false)
	ui.set_prompt("")
	trace_dirty = true
	retrace_frames = 3
	if coop != null and coop.is_coop_active:
		coop.remote_held_id = ""
		coop._remote_held_has_pose = false
		coop.broadcast_room("test", current_test_chamber)
