class_name DlcOpticsUI
extends CanvasLayer
## Release HUD, Title Screen, Full-Screen Level Select, Granular Settings, and Field Manual.

signal chamber_selected(index: int)
signal chamber_reset_requested()
signal undo_requested()
signal solution_demo_requested()
signal element_info_toggled(enabled: bool)
signal share_export_requested()
signal share_import_requested()
signal load_best_requested()
signal restore_stowed_requested()
signal settings_changed(settings: Dictionary)
signal music_rescan_requested()
signal ui_clicked()
signal title_continue_requested()
signal title_hub_requested()
signal hub_requested()
signal sandbox_requested()
signal sandbox_spawn_requested(kind: String)
signal sandbox_playtest_toggled()
signal sandbox_coherent_toggled()
signal sandbox_clear_requested()
signal local_level_save_requested(meta: Dictionary)
signal local_level_load_requested(file_path: String, playtest: bool)
signal local_levels_refresh_requested()
signal sandbox_prop_changed(id: String, prop: String, value: Variant)
signal sandbox_duplicate_requested(id: String)
signal sandbox_delete_requested(id: String)
signal sandbox_cursor_toggled()
signal sandbox_room_changed(prop: String, val: float)
signal test_chamber_selected(test_idx: int)
signal coop_host_requested(port: int)
signal coop_join_requested(ip: String, port: int)
signal coop_disconnect_requested()
signal coop_chamber_selected(coop_idx: int)
signal coop_skin_selected(skin_id: String)
signal leaderboard_chamber_selected(chamber_idx: int)
signal leaderboard_refresh_requested(chamber_idx: int)
signal leaderboard_submit_requested(chamber_idx: int)
signal leaderboard_profile_changed(player_name: String, api_url: String)
signal leaderboard_load_code_requested(code: String)
signal leaderboard_open_requested()
signal touch_action_pressed(act: String)

const PAPER := Color("#eeeede")
const MINT := Color("#93dfb6")
const GOLD := Color("#e6b979")
const CYAN := Color("#66e4ff")
const MUTED := Color("#a9bdb6")
const EDGE := Color("#526a63")
const INK := Color("#101d1c")

const CHAPTERS := [
	{"name": "Ⅰ 几何色散", "tag": "几何与光谱", "start": 0, "end": 15, "desc": "反射定律、分光、加减色滤片、二向色膜与三棱镜色散（01–16）"},
	{"name": "Ⅱ 偏振磁光", "tag": "偏振与晶体", "start": 19, "end": 30, "desc": "马吕斯定律、PBS 无损合束、半波片、法拉第旋转器与方解石双折射（20–31）"},
	{"name": "Ⅲ 波动干涉", "tag": "波动光学", "start": 35, "end": 47, "desc": "严格等臂马赫-曾德尔、迈克尔逊往返、双色独立干涉、光隔离器与量子擦除（36–48）"},
	{"name": "★ 自由工坊", "tag": "自由工坊", "start": 16, "end": 34, "indices": [16, 17, 18, 31, 32, 33, 34], "desc": "几何与偏振 7 间自由工坊 · 自由搬运无级旋转 · 极简件数挑战 · 支持分享码"},
]

var canvas := Control.new()
var hud := Control.new()
var aim_dot := ColorRect.new()
var aim_ring := Panel.new()
var chamber_badge := Label.new()
var note_toggle_btn := Button.new()
var challenge_badge := Label.new()
var principle_note := Label.new()
var prompt_label := Label.new()
var status_banner := Label.new()
var controls_hint := Label.new()
var sandbox_bar := PanelContainer.new()
var custom_playtest_bar := PanelContainer.new()
var custom_playtest_active := false
var sandbox_inspector := PanelContainer.new()
var sandbox_insp_body := VBoxContainer.new()
var sandbox_play_btn: Button
var sandbox_coh_btn: Button
var sandbox_cursor_btn: Button
var sandbox_active := false
var sandbox_cursor_unlocked := false
var sandbox_insp_id := ""
var sandbox_insp_info: Dictionary = {}
var sandbox_insp_dock_left := false
var sandbox_insp_collapsed := false

var title_panel := PanelContainer.new()
var title_progress_lbl := Label.new()
var title_hub_btn: Button
var title_start_btn: Button
var menu_panel := PanelContainer.new()
var menu_body := VBoxContainer.new()
var menu_progress_lbl := Label.new()
var level_panel := PanelContainer.new()
var level_tabs_row := HBoxContainer.new()
var level_chapter_desc := Label.new()
var level_grid := GridContainer.new()
var level_progress_lbl := Label.new()
var settings_panel := PanelContainer.new()
var manual_panel := PanelContainer.new()
var finish_panel := PanelContainer.new()
var reset_confirm_panel := PanelContainer.new()
var coop_panel := PanelContainer.new()
var leaderboard_panel := PanelContainer.new()
var lb_summary_lbl := Label.new()
var lb_mode_lbl := Label.new()
var lb_name_edit := LineEdit.new()
var lb_api_edit := LineEdit.new()
var lb_tabs_box := HBoxContainer.new()
var lb_meta_lbl := Label.new()
var lb_rows_box := VBoxContainer.new()
var lb_current_idx: int = 16
var local_levels_panel := PanelContainer.new()
var touch_layer := Control.new()
var touch_joy_base := Panel.new()
var touch_joy_knob := Panel.new()
var touch_fps_pad := VBoxContainer.new()
var touch_td_pad := HBoxContainer.new()
var touch_topdown_btn: Button = null
var touch_next_btn: Button = null
var touch_fine_fps_btn: Button = null
var touch_fine_td_btn: Button = null
var _touch_active := false
var _joy_touch_id := -1
var _look_touch_id := -1
var _joy_origin := Vector2.ZERO
var _look_last_pos := Vector2.ZERO
const JOY_RADIUS := 82.0
var local_levels_list_box := VBoxContainer.new()
var local_lvl_dir_lbl := Label.new()
var local_lvl_status_lbl := Label.new()
var local_lvl_id_edit := LineEdit.new()
var local_lvl_title_edit := LineEdit.new()
var local_lvl_note_edit := LineEdit.new()
var local_lvl_sol_edit := LineEdit.new()
var coop_status_lbl := Label.new()
var coop_ip_lbl := Label.new()
var coop_ip_edit := LineEdit.new()
var finish_title := Label.new()
var finish_sub := Label.new()
var finish_next_btn: Button
var fade_rect := ColorRect.new()
var chapter_card := PanelContainer.new()
var chapter_card_act := Label.new()
var chapter_card_title := Label.new()
var chapter_card_sub := Label.new()
var chapter_card_tween: Tween = null

# Granular Settings controls
var sens_slider := HSlider.new()
var sens_val_lbl := Label.new()
var rot_slider := HSlider.new()
var rot_val_lbl := Label.new()
var shift_slider := HSlider.new()
var shift_val_lbl := Label.new()
var fov_slider := HSlider.new()
var fov_val_lbl := Label.new()
var vol_slider := HSlider.new()
var vol_val_lbl := Label.new()
var amb_slider := HSlider.new()
var amb_val_lbl := Label.new()
var glow_int_slider := HSlider.new()
var glow_int_val_lbl := Label.new()
var mute_btn: Button
var bob_btn: Button
var topdown_player_btn: Button
var fps_hide_player_btn: Button
var keybind_btns: Dictionary = {}
var rebinding_action := ""
var shadows_btn: Button
var ceiling_lights_btn: Button
var refl_btn: Button
var lite_geo_btn: Button
var touch_mode_btn: Button
var mirror_qual_btn: Button
var manual_tab_guide_btn: Button
var manual_tab_enc_btn: Button
var manual_guide_box: VBoxContainer
var manual_enc_box: VBoxContainer
var manual_enc_count_lbl: Label

const DEFAULT_KEYBINDINGS: Dictionary = {
	"move_forward": KEY_W,
	"move_back": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"sprint": KEY_SHIFT,
	"jump": KEY_SPACE,
	"crouch": KEY_C,
	"interact": KEY_E,
	"rotate_ccw": KEY_Q,
	"pickup": KEY_G,
	"mode_switch": KEY_F,
	"stow_item": KEY_X,
	"topdown_toggle": KEY_TAB,
	"reset_chamber": KEY_R,
	"toggle_hint": KEY_H,
	"toggle_hud": KEY_U,
}

const KEYBIND_ITEMS: Array[Dictionary] = [
	{"act": "move_forward", "label": "前进"},
	{"act": "move_back", "label": "后退"},
	{"act": "move_left", "label": "左移"},
	{"act": "move_right", "label": "右移"},
	{"act": "sprint", "label": "疾跑"},
	{"act": "jump", "label": "跳跃"},
	{"act": "crouch", "label": "下蹲"},
	{"act": "interact", "label": "交互 / 顺转"},
	{"act": "rotate_ccw", "label": "逆转调节"},
	{"act": "pickup", "label": "搬运 / 招手"},
	{"act": "mode_switch", "label": "切换镀膜/色"},
	{"act": "stow_item", "label": "收回 / 删除"},
	{"act": "topdown_toggle", "label": "俯视蓝图"},
	{"act": "reset_chamber", "label": "重置房间"},
	{"act": "toggle_hint", "label": "提示显隐"},
	{"act": "toggle_hud", "label": "界面显隐"},
]
var fs_btn: Button
var res_btn: Button
var qual_btn: Button
var glow_btn: Button
var msaa_btn: Button
var floor_grid_btn: Button
var wall_grid_btn: Button
var baffle_style_btn: Button
var fog_btn: Button
var dust_btn: Button
var tonemap_btn: Button
var scale_btn: Button
var music_cur_lbl := Label.new()
var music_list_box := VBoxContainer.new()
var music_choices: Array[Dictionary] = []

const RESOLUTIONS := [
	Vector2i(960, 540),
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]
const RENDER_SCALES := [0.50, 0.75, 0.85, 1.00, 1.25, 1.50, 2.00]
const RENDER_SCALE_LABELS := ["50% (极速)", "75% (流畅)", "85% (均衡)", "100% (原生)", "125% (超采)", "150% (超高清)", "200% (极致超采)"]

var chamber_names: Array[String] = []
var chamber_pars: Dictionary = {}
var current_index := 0
var selected_chapter := 0
var current_solution_text := ""
var solution_expanded := false
var show_element_info := false
var has_saved_best := false
var has_stowed_stands := false
var note_collapsed := false
var has_note_text := false
var top_down_active := false
var hud_hidden := false
var share_feedback := ""
var menu_open := false
var title_open := false
var return_to_title := false
var completed_map: Dictionary = {}
var workshop_best_map: Dictionary = {}
var current_settings: Dictionary = {
	"sensitivity": 1.0,
	"rot_speed": 48.0,
	"shift_mult": 0.20,
	"fov": 75.0,
	"head_bob": true,
	"volume": 0.75,
	"ambient_vol": 0.45,
	"muted": false,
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
	"msaa": 1, # 0=OFF, 1=2x, 2=4x
	"floor_grid_tex": true,
	"wall_style": "panel",
	"fog": true,
	"ambient_dust": true,
	"tonemap": 2, # 0=Linear, 1=Filmic, 2=ACES
}
var world_player: CharacterBody3D = null


func _ready() -> void:
	layer = 5
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE

	canvas.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Reactive First-Person Crosshair (dot + outer ring)
	aim_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rstyle := StyleBoxFlat.new()
	rstyle.bg_color = Color(0, 0, 0, 0)
	rstyle.border_color = Color("#f5ecd788")
	rstyle.set_border_width_all(2)
	rstyle.set_corner_radius_all(12)
	aim_ring.add_theme_stylebox_override("panel", rstyle)
	hud.add_child(aim_ring)
	aim_ring.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim_ring.offset_left = -8
	aim_ring.offset_right = 8
	aim_ring.offset_top = -8
	aim_ring.offset_bottom = 8
	aim_ring.hide()

	aim_dot.color = Color("#f5ecd7cc")
	aim_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(aim_dot)
	aim_dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim_dot.offset_left = -2
	aim_dot.offset_right = 2
	aim_dot.offset_top = -2
	aim_dot.offset_bottom = 2

	chamber_badge.add_theme_font_size_override("font_size", 16)
	chamber_badge.add_theme_color_override("font_color", MINT)
	chamber_badge.add_theme_stylebox_override("normal", _plate(Color("#0c1c1ae6"), EDGE, 11, 10, 1, 6))
	hud.add_child(chamber_badge)
	chamber_badge.position = Vector2(24, 22)

	challenge_badge.add_theme_font_size_override("font_size", 15)
	challenge_badge.add_theme_color_override("font_color", GOLD)
	challenge_badge.add_theme_stylebox_override("normal", _plate(Color("#0c1c1ae6"), GOLD, 11, 10, 1, 6))
	hud.add_child(challenge_badge)
	challenge_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	challenge_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	challenge_badge.offset_right = -24
	challenge_badge.offset_top = 22
	challenge_badge.hide()

	principle_note.add_theme_font_size_override("font_size", 14)
	principle_note.add_theme_color_override("font_color", PAPER)
	principle_note.add_theme_stylebox_override("normal", _plate(Color("#0b1918e6"), GOLD, 12, 10, 1, 8))
	principle_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	principle_note.custom_minimum_size = Vector2(460, 0)
	hud.add_child(principle_note)
	principle_note.position = Vector2(24, 72)
	principle_note.hide()

	note_toggle_btn.text = "收起提示 [H]"
	note_toggle_btn.focus_mode = Control.FOCUS_NONE
	note_toggle_btn.add_theme_font_size_override("font_size", 13)
	note_toggle_btn.add_theme_color_override("font_color", GOLD)
	note_toggle_btn.add_theme_stylebox_override("normal", _plate(Color("#0c1c1ae6"), GOLD, 7, 8, 1, 4))
	note_toggle_btn.add_theme_stylebox_override("hover", _plate(Color("#193833f4"), MINT, 7, 8, 1, 6))
	note_toggle_btn.pressed.connect(toggle_principle_note)
	hud.add_child(note_toggle_btn)
	note_toggle_btn.position = Vector2(24, 68)
	note_toggle_btn.hide()

	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 16)
	prompt_label.add_theme_color_override("font_color", PAPER)
	prompt_label.add_theme_stylebox_override("normal", _plate(Color("#0b1a18eb"), GOLD, 11, 10, 1, 8))
	hud.add_child(prompt_label)
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt_label.offset_top = -96
	prompt_label.offset_bottom = -56
	prompt_label.hide()

	status_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_banner.add_theme_font_size_override("font_size", 18)
	status_banner.add_theme_color_override("font_color", MINT)
	status_banner.add_theme_stylebox_override("normal", _plate(Color("#0c241ef0"), MINT, 14, 12, 2, 10))
	hud.add_child(status_banner)
	status_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	status_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status_banner.offset_top = 24
	status_banner.hide()

	controls_hint.text = "TAB 俯视蓝图     E/右键(Q) 调节     F 切换     Ctrl+Z 撤回     H 藏提示     U 藏全UI     R 重置     ESC 菜单"
	controls_hint.add_theme_font_size_override("font_size", 14)
	controls_hint.add_theme_color_override("font_color", PAPER)
	controls_hint.add_theme_constant_override("outline_size", 4)
	controls_hint.add_theme_color_override("font_outline_color", Color("#101c1b"))
	hud.add_child(controls_hint)
	controls_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	controls_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	controls_hint.offset_right = -24
	controls_hint.offset_top = -44

	_build_title_panel()
	_build_menu_panel()
	_build_level_panel()
	_build_settings_panel()
	_build_manual_panel()
	_build_finish_panel()
	_build_reset_confirm_panel()
	_build_coop_panel()
	_build_leaderboard_panel()
	_build_sandbox_bar()
	_build_touch_controls()
	_build_transition_overlays()


func configure(p_player: CharacterBody3D, p_names: Array[String], p_pars: Dictionary = {}) -> void:
	world_player = p_player
	chamber_names = p_names
	chamber_pars = p_pars


func set_progress_data(p_completed: Dictionary, p_best: Dictionary) -> void:
	completed_map = p_completed
	workshop_best_map = p_best
	_refresh_progress_labels()


func set_settings_data(p_settings: Dictionary) -> void:
	for k in p_settings.keys():
		current_settings[k] = p_settings[k]
	sens_slider.set_value_no_signal(float(current_settings.get("sensitivity", 1.0)))
	rot_slider.set_value_no_signal(float(current_settings.get("rot_speed", 48.0)))
	shift_slider.set_value_no_signal(float(current_settings.get("shift_mult", 0.20)) * 100.0)
	fov_slider.set_value_no_signal(float(current_settings.get("fov", 75.0)))
	vol_slider.set_value_no_signal(float(current_settings.get("volume", 0.75)) * 100.0)
	amb_slider.set_value_no_signal(float(current_settings.get("ambient_vol", 0.45)) * 100.0)
	glow_int_slider.set_value_no_signal(float(current_settings.get("glow_intensity", 0.65)) * 100.0)
	_refresh_settings_labels()


func show_title_screen(has_resume: bool) -> void:
	title_open = true
	menu_open = true
	hud.hide()
	menu_panel.hide()
	level_panel.hide()
	settings_panel.hide()
	manual_panel.hide()
	finish_panel.hide()
	if is_instance_valid(title_start_btn):
		title_start_btn.text = "继续上次测试室" if has_resume else "直接进入 01 号测试室"
	_refresh_progress_labels()
	title_panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(world_player):
		world_player.set_panel_open(true)


func close_title_screen() -> void:
	title_open = false
	title_panel.hide()
	_close_menu()


func set_crosshair_state(state: String) -> void:
	if top_down_active or menu_open or hud_hidden or state == "hidden":
		aim_dot.hide()
		aim_ring.hide()
		return
	aim_dot.show()
	var rstyle: StyleBoxFlat = aim_ring.get_theme_stylebox("panel") as StyleBoxFlat
	if state == "control":
		aim_dot.color = GOLD
		if rstyle != null:
			rstyle.border_color = GOLD
		aim_ring.show()
	elif state == "inspect":
		aim_dot.color = CYAN
		if rstyle != null:
			rstyle.border_color = CYAN
		aim_ring.show()
	else:
		aim_dot.color = Color("#f5ecd7cc")
		aim_ring.hide()


func _chapter_indices(ch: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if ch.has("indices"):
		for raw_i in ch["indices"]:
			var idx := int(raw_i)
			if idx >= 0 and idx < chamber_names.size():
				out.append(idx)
	else:
		var c_start := int(ch["start"])
		var c_end := mini(int(ch["end"]), chamber_names.size() - 1)
		for k in range(c_start, c_end + 1):
			out.append(k)
	return out


func set_chamber(index: int, title_text: String, solution_text := "", note_text := "") -> void:
	current_index = index
	for c_idx in CHAPTERS.size():
		if index in _chapter_indices(CHAPTERS[c_idx]):
			selected_chapter = c_idx
			break
	current_solution_text = solution_text
	solution_expanded = false
	chamber_badge.text = title_text
	has_note_text = not note_text.is_empty()
	if not has_note_text:
		principle_note.hide()
		note_toggle_btn.hide()
	else:
		principle_note.text = note_text
		note_toggle_btn.show()
		_apply_note_visibility()
	status_banner.hide()
	finish_panel.hide()
	if menu_open and not title_open:
		_close_menu()


func set_prompt(text: String) -> void:
	if text.is_empty():
		prompt_label.hide()
	else:
		prompt_label.text = text
		prompt_label.show()


func toggle_principle_note() -> void:
	if not has_note_text:
		return
	note_collapsed = not note_collapsed
	_apply_note_visibility()


func _apply_note_visibility() -> void:
	if note_collapsed:
		principle_note.hide()
		note_toggle_btn.text = "展开提示 [H]"
	else:
		principle_note.position = Vector2(24, 106)
		principle_note.show()
		note_toggle_btn.text = "收起提示 [H]"


func set_top_down_hint(active: bool) -> void:
	top_down_active = active
	_reset_touch_state()
	_sync_touch_mode_layout()
	if active:
		aim_dot.hide()
		aim_ring.hide()
		controls_hint.text = "【俯视蓝图】 悬停看状态 | 左键点/拖 | 右键/滚轮转(+Shift精调) | F 切换 | H 藏提示 | U 藏全UI | TAB 返回"
	else:
		controls_hint.text = _build_fps_controls_hint()


func toggle_hud_hidden() -> void:
	hud_hidden = not hud_hidden
	hud.visible = not hud_hidden and not menu_open


func show_solved_banner(text: String) -> void:
	status_banner.text = text
	status_banner.show()


func set_challenge_info(text: String, saved_best: bool, stowed: bool) -> void:
	has_saved_best = saved_best
	has_stowed_stands = stowed
	if text.is_empty():
		challenge_badge.hide()
	else:
		challenge_badge.text = text
		challenge_badge.show()


func show_share_feedback(text: String) -> void:
	share_feedback = text
	if menu_open and menu_panel.visible:
		_populate_menu()
	else:
		status_banner.text = text
		status_banner.show()


func show_all_complete() -> void:
	menu_open = true
	hud.hide()
	menu_panel.hide()
	level_panel.hide()
	settings_panel.hide()
	manual_panel.hide()
	finish_title.text = "光路实验室 · 全章节通关！"
	finish_sub.text = "已完成全部 42 间光学测试室（几何色散 + 几何工坊 + 偏振磁光 + 偏振工坊 + 波动干涉与非互易进阶）。可通过选关大厅继续挑战更少元件纪录，或返回主菜单。"
	finish_next_btn.text = "重玩 01 号测试室"
	finish_panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(world_player):
		world_player.set_panel_open(true)


func _input(event: InputEvent) -> void:
	if not rebinding_action.is_empty():
		if event is InputEventKey and event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			var new_code: int = event.physical_keycode
			if new_code == KEY_ESCAPE:
				rebinding_action = ""
				_refresh_keybind_buttons()
				ui_clicked.emit()
				return
			if new_code > 0:
				var kb: Dictionary = current_settings.get("keybindings", {}) if current_settings.get("keybindings") is Dictionary else {}
				kb = kb.duplicate()
				var old_code: int = int(kb.get(rebinding_action, DEFAULT_KEYBINDINGS.get(rebinding_action, 0)))
				# Auto-swap if another action already uses new_code so there are never duplicate conflicts!
				for act_raw in DEFAULT_KEYBINDINGS.keys():
					var act := String(act_raw)
					if act == rebinding_action:
						continue
					var existing_code: int = int(kb.get(act, DEFAULT_KEYBINDINGS[act]))
					if existing_code == new_code and old_code > 0:
						kb[act] = old_code
				kb[rebinding_action] = new_code
				current_settings["keybindings"] = kb
				rebinding_action = ""
				_refresh_keybind_buttons()
				settings_changed.emit(current_settings.duplicate(true))
				ui_clicked.emit()
		return

	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		get_viewport().set_input_as_handled()
		current_settings["fullscreen"] = not bool(current_settings.get("fullscreen", false))
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		return

	# Always release stuck touch IDs even if a menu/button consumed the finger-up event
	if event is InputEventScreenTouch:
		var tev := event as InputEventScreenTouch
		if not tev.pressed:
			if tev.index == _joy_touch_id:
				_joy_touch_id = -1
				if is_instance_valid(touch_joy_knob):
					touch_joy_knob.position = Vector2(66, 66)
				if is_instance_valid(world_player):
					world_player.mobile_move_vec = Vector2.ZERO
			elif tev.index == _look_touch_id:
				_look_touch_id = -1

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if title_open:
			if manual_panel.visible or settings_panel.visible or level_panel.visible or menu_panel.visible:
				manual_panel.hide()
				settings_panel.hide()
				level_panel.hide()
				menu_panel.hide()
				title_panel.show()
			return
		if reset_confirm_panel.visible:
			_close_menu()
		elif coop_panel.visible:
			coop_panel.hide()
			_close_menu()
		elif leaderboard_panel.visible:
			leaderboard_panel.hide()
			_close_menu()
		elif local_levels_panel.visible:
			local_levels_panel.hide()
			_close_menu()
		elif manual_panel.visible or settings_panel.visible or level_panel.visible:
			manual_panel.hide()
			settings_panel.hide()
			level_panel.hide()
			menu_panel.show()
		elif finish_panel.visible:
			finish_panel.hide()
			_open_menu()
		elif menu_open:
			_close_menu()
		elif sandbox_active and sandbox_cursor_unlocked and not top_down_active:
			sandbox_cursor_toggled.emit()
		else:
			_open_menu()
	elif reset_confirm_panel.visible and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_KP_ENTER or event.physical_keycode == KEY_R:
			get_viewport().set_input_as_handled()
			ui_clicked.emit()
			_close_menu()
			chamber_reset_requested.emit()
	elif not menu_open and event is InputEventKey and event.pressed and not event.echo:
		var foc := get_viewport().gui_get_focus_owner()
		if foc is LineEdit:
			return
		if event.physical_keycode == KEY_Z and (event.ctrl_pressed or event.meta_pressed):
			get_viewport().set_input_as_handled()
			undo_requested.emit()
		elif sandbox_active and event.physical_keycode == KEY_B:
			get_viewport().set_input_as_handled()
			ui_clicked.emit()
			sandbox_cursor_toggled.emit()
		elif sandbox_active and _try_sandbox_hotkey(event.physical_keycode):
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("reset_chamber"):
			get_viewport().set_input_as_handled()
			ui_clicked.emit()
			_open_reset_confirm()
		elif event.is_action_pressed("toggle_hint"):
			get_viewport().set_input_as_handled()
			toggle_principle_note()
		elif event.is_action_pressed("toggle_hud") or event.physical_keycode == KEY_F1:
			get_viewport().set_input_as_handled()
			toggle_hud_hidden()


func _open_menu() -> void:
	_reset_touch_state()
	return_to_title = false
	menu_open = true
	hud.hide()
	title_panel.hide()
	level_panel.hide()
	settings_panel.hide()
	manual_panel.hide()
	finish_panel.hide()
	reset_confirm_panel.hide()
	coop_panel.hide()
	leaderboard_panel.hide()
	local_levels_panel.hide()
	_populate_menu()
	_fade_in_panel(menu_panel)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(world_player):
		world_player.set_panel_open(true)


func open_chapter_level_select(ch_idx: int) -> void:
	selected_chapter = clampi(ch_idx, 0, CHAPTERS.size() - 1)
	_open_level_select(false)


func _open_level_select(from_title := false) -> void:
	return_to_title = from_title
	menu_open = true
	hud.hide()
	title_panel.hide()
	menu_panel.hide()
	settings_panel.hide()
	manual_panel.hide()
	finish_panel.hide()
	_populate_level_select()
	_fade_in_panel(level_panel)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(world_player):
		world_player.set_panel_open(true)


func _close_menu() -> void:
	_reset_touch_state()
	menu_open = false
	title_open = false
	menu_panel.hide()
	level_panel.hide()
	title_panel.hide()
	settings_panel.hide()
	manual_panel.hide()
	finish_panel.hide()
	reset_confirm_panel.hide()
	coop_panel.hide()
	leaderboard_panel.hide()
	local_levels_panel.hide()
	hud.visible = not hud_hidden
	if top_down_active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_instance_valid(world_player):
			world_player.set_panel_open(true)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if is_instance_valid(world_player):
			world_player.set_panel_open(false)


func _open_manual(from_title := false) -> void:
	return_to_title = from_title
	_refresh_encyclopedia()
	title_panel.hide()
	menu_panel.hide()
	level_panel.hide()
	settings_panel.hide()
	manual_panel.show()


func _open_settings(from_title := false) -> void:
	return_to_title = from_title
	title_panel.hide()
	menu_panel.hide()
	level_panel.hide()
	manual_panel.hide()
	_refresh_settings_labels()
	_fade_in_panel(settings_panel)


func _refresh_progress_labels() -> void:
	var cleared := 0
	for i in chamber_names.size():
		if bool(completed_map.get(str(i), false)):
			cleared += 1
	var txt := "通关进度：%d / %d" % [cleared, maxi(1, chamber_names.size())]
	title_progress_lbl.text = txt
	menu_progress_lbl.text = txt
	level_progress_lbl.text = txt


func _build_title_panel() -> void:
	canvas.add_child(title_panel)
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	title_panel.custom_minimum_size = Vector2(490, 0)
	title_panel.add_theme_stylebox_override("panel", _plate(Color("#0b1918f2"), GOLD, 30, 16, 2, 18))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	title_panel.add_child(col)

	var tag := Label.new()
	tag.text = "OPTICS LAB   ·   RELEASE 1.0"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", GOLD)
	col.add_child(tag)

	var ttl := Label.new()
	ttl.text = "光路实验室"
	ttl.add_theme_font_size_override("font_size", 38)
	ttl.add_theme_color_override("font_color", PAPER)
	col.add_child(ttl)

	var sub := Label.new()
	sub.text = "48 间全物理光学测试室 · 几何色散 · 偏振磁光 · 自由工坊 · 波动干涉"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", MUTED)
	col.add_child(sub)

	title_progress_lbl.add_theme_font_size_override("font_size", 14)
	title_progress_lbl.add_theme_color_override("font_color", MINT)
	col.add_child(title_progress_lbl)

	var sep := HSeparator.new()
	col.add_child(sep)

	title_hub_btn = _btn("进入中央光学大厅    ▶", func() -> void:
		ui_clicked.emit()
		title_hub_requested.emit()
	, true)
	col.add_child(title_hub_btn)

	title_start_btn = _btn("直接进入 01 号测试室", func() -> void:
		ui_clicked.emit()
		title_continue_requested.emit()
	, false)
	col.add_child(title_start_btn)

	col.add_child(_btn("选择关卡 (全屏章节大厅 · 42 间)", func() -> void:
		ui_clicked.emit()
		_open_level_select(true)
	, false))

	col.add_child(_btn("系统设置 (操作 / 精细画质 / 音效)", func() -> void:
		ui_clicked.emit()
		_open_settings(true)
	, false))

	col.add_child(_btn("光学元件说明书", func() -> void:
		ui_clicked.emit()
		_open_manual(true)
	, false))

	if not OS.has_feature("web"):
		col.add_child(_btn("退出游戏", func() -> void:
			get_tree().quit()
		, false))

	title_panel.hide()


func _build_menu_panel() -> void:
	canvas.add_child(menu_panel)
	menu_panel.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	menu_panel.offset_top = 24
	menu_panel.offset_bottom = -24
	menu_panel.offset_right = -24
	menu_panel.offset_left = -420
	menu_panel.add_theme_stylebox_override("panel", _plate(Color("#0e1e1cf5"), EDGE, 20, 14, 1, 14))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	menu_panel.add_child(col)

	var head_row := HBoxContainer.new()
	col.add_child(head_row)
	var tag := Label.new()
	tag.text = "OPTICS LAB   /   暂停菜单"
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", GOLD)
	head_row.add_child(tag)

	menu_progress_lbl.add_theme_font_size_override("font_size", 13)
	menu_progress_lbl.add_theme_color_override("font_color", MINT)
	head_row.add_child(menu_progress_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	menu_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_body.add_theme_constant_override("separation", 9)
	scroll.add_child(menu_body)

	var resume := _btn("继续实验    Esc", func() -> void:
		ui_clicked.emit()
		_close_menu()
	, true)
	col.add_child(resume)
	menu_panel.hide()


func _populate_menu() -> void:
	for c in menu_body.get_children():
		menu_body.remove_child(c)
		c.queue_free()

	_refresh_progress_labels()

	var room_title: String = chamber_badge.text.strip_edges()
	if room_title.is_empty() and current_index >= 0 and current_index < chamber_names.size():
		room_title = chamber_names[current_index]
	if not room_title.is_empty():
		var cur_lbl := Label.new()
		cur_lbl.text = "当前房间：%s" % room_title
		cur_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cur_lbl.add_theme_font_size_override("font_size", 15)
		cur_lbl.add_theme_color_override("font_color", PAPER)
		menu_body.add_child(cur_lbl)

	if custom_playtest_active:
		menu_body.add_child(_btn("✎ 返回实验室编辑器 (F5 · 恢复原始设计)", func() -> void:
			ui_clicked.emit()
			_close_menu()
			sandbox_playtest_toggled.emit()
		, true))

	menu_body.add_child(_btn("返回中央光学大厅 (传送门 / 彩蛋 / 奖杯)", func() -> void:
		ui_clicked.emit()
		_close_menu()
		hub_requested.emit()
	, true))

	menu_body.add_child(_btn("自由光学沙盒 / 自定义关卡编辑器", func() -> void:
		ui_clicked.emit()
		_close_menu()
		sandbox_requested.emit()
	, false))

	menu_body.add_child(_btn("📁 本地 / 自制关卡库 (custom_levels)", func() -> void:
		ui_clicked.emit()
		open_local_levels_panel()
	, false))

	menu_body.add_child(_btn("双人联机模式 (SECTOR Ω 局域网协同)", func() -> void:
		ui_clicked.emit()
		open_coop_panel()
	, false))

	menu_body.add_child(_btn("★ 全服最少件排行榜 & 极简荣誉展柜", func() -> void:
		ui_clicked.emit()
		leaderboard_open_requested.emit()
	, false))

	menu_body.add_child(_btn("选择关卡 (全屏章节大厅 · 48 间)", func() -> void:
		ui_clicked.emit()
		_open_level_select(false)
	, false))

	menu_body.add_child(_btn("系统设置 (操作 / 精细画质 / 音乐与音效)", func() -> void:
		ui_clicked.emit()
		_open_settings(false)
	, false))

	menu_body.add_child(_btn("♪ 切歌：%s" % _current_music_title(), func() -> void:
		ui_clicked.emit()
		_cycle_music_choice(1)
		_populate_menu()
	, false))

	menu_body.add_child(_btn("光学元件说明书 (元件原理一览)", func() -> void:
		ui_clicked.emit()
		_open_manual(false)
	, false))

	var info_lbl := "元件编号与状态显示：已开启 ✓" if show_element_info else "元件编号与状态显示：已关闭"
	menu_body.add_child(_btn(info_lbl, func() -> void:
		ui_clicked.emit()
		show_element_info = not show_element_info
		element_info_toggled.emit(show_element_info)
		_populate_menu()
	, show_element_info))

	var sep := HSeparator.new()
	menu_body.add_child(sep)

	var sol_toggle_label := "收起本室思路提示" if solution_expanded else "查看本室思路提示"
	menu_body.add_child(_btn(sol_toggle_label, func() -> void:
		ui_clicked.emit()
		solution_expanded = not solution_expanded
		_populate_menu()
	, false))

	if solution_expanded and not current_solution_text.is_empty():
		var sol_box := PanelContainer.new()
		sol_box.add_theme_stylebox_override("panel", _plate(Color("#0c1917"), GOLD, 12, 10))
		var sol_lbl := Label.new()
		sol_lbl.text = current_solution_text
		sol_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sol_lbl.add_theme_font_size_override("font_size", 14)
		sol_lbl.add_theme_color_override("font_color", PAPER)
		sol_box.add_child(sol_lbl)
		menu_body.add_child(sol_box)

	menu_body.add_child(_btn("一键演示本室标答 (自动摆好光路)", func() -> void:
		ui_clicked.emit()
		_close_menu()
		solution_demo_requested.emit()
	, false))

	var sep2 := HSeparator.new()
	menu_body.add_child(sep2)

	menu_body.add_child(_btn("复制当前解法分享码 (到剪贴板)", func() -> void:
		ui_clicked.emit()
		share_export_requested.emit()
	, true))

	menu_body.add_child(_btn("从剪贴板导入好友分享码", func() -> void:
		ui_clicked.emit()
		share_import_requested.emit()
	, false))

	if has_saved_best:
		menu_body.add_child(_btn("加载我的历史最佳解法 ★", func() -> void:
			ui_clicked.emit()
			_close_menu()
			load_best_requested.emit()
		, true))

	if has_stowed_stands:
		menu_body.add_child(_btn("恢复所有已放弃/收起(X)的便携元件", func() -> void:
			ui_clicked.emit()
			_close_menu()
			restore_stowed_requested.emit()
		, false))

	if not share_feedback.is_empty():
		var fb := Label.new()
		fb.text = share_feedback
		fb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fb.add_theme_font_size_override("font_size", 13)
		fb.add_theme_color_override("font_color", MINT)
		menu_body.add_child(fb)

	var sep3 := HSeparator.new()
	menu_body.add_child(sep3)

	menu_body.add_child(_btn("重置当前测试室 (R)", func() -> void:
		ui_clicked.emit()
		_close_menu()
		chamber_reset_requested.emit()
	, false))

	menu_body.add_child(_btn("返回主菜单", func() -> void:
		ui_clicked.emit()
		show_title_screen(true)
	, false))

	if not OS.has_feature("web"):
		menu_body.add_child(_btn("退出游戏", func() -> void:
			get_tree().quit()
		, false))


func _build_level_panel() -> void:
	canvas.add_child(level_panel)
	level_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level_panel.offset_left = 28
	level_panel.offset_top = 24
	level_panel.offset_right = -28
	level_panel.offset_bottom = -24
	level_panel.add_theme_stylebox_override("panel", _plate(Color("#0b1817f7"), GOLD, 24, 16, 2, 18))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	level_panel.add_child(col)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 16)
	col.add_child(top_bar)

	var ttl_box := VBoxContainer.new()
	ttl_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(ttl_box)

	var tag := Label.new()
	tag.text = "OPTICS LAB   /   全屏章节选关大厅"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", GOLD)
	ttl_box.add_child(tag)

	var ttl := Label.new()
	ttl.text = "选择测试室"
	ttl.add_theme_font_size_override("font_size", 28)
	ttl.add_theme_color_override("font_color", PAPER)
	ttl_box.add_child(ttl)

	level_progress_lbl.add_theme_font_size_override("font_size", 16)
	level_progress_lbl.add_theme_color_override("font_color", MINT)
	level_progress_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(level_progress_lbl)

	var back_top := _btn("返回    Esc", func() -> void:
		ui_clicked.emit()
		level_panel.hide()
		if return_to_title and title_open:
			title_panel.show()
		else:
			menu_panel.show()
	, false)
	top_bar.add_child(back_top)

	level_tabs_row.add_theme_constant_override("separation", 8)
	col.add_child(level_tabs_row)

	level_chapter_desc.add_theme_font_size_override("font_size", 14)
	level_chapter_desc.add_theme_color_override("font_color", MUTED)
	col.add_child(level_chapter_desc)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	level_grid.columns = 3
	level_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_grid.add_theme_constant_override("h_separation", 12)
	level_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(level_grid)

	level_panel.hide()


func _populate_level_select() -> void:
	for c in level_tabs_row.get_children():
		level_tabs_row.remove_child(c)
		c.queue_free()
	for c in level_grid.get_children():
		level_grid.remove_child(c)
		c.queue_free()

	_refresh_progress_labels()

	for ci in CHAPTERS.size():
		var ch: Dictionary = CHAPTERS[ci]
		var idxs := _chapter_indices(ch)
		var c_done := 0
		var c_total := idxs.size()
		for k in idxs:
			if bool(completed_map.get(str(k), false)):
				c_done += 1
		var tb := _btn("%s  (%d/%d)" % [String(ch["name"]), c_done, c_total], func() -> void:
			ui_clicked.emit()
			selected_chapter = ci
			_populate_level_select()
		, ci == selected_chapter)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		tb.add_theme_font_size_override("font_size", 15)
		level_tabs_row.add_child(tb)

	if selected_chapter < 0 or selected_chapter >= CHAPTERS.size():
		return
	var cur_ch: Dictionary = CHAPTERS[selected_chapter]
	level_chapter_desc.text = "本篇章核心内容：%s" % String(cur_ch["desc"])
	var is_workshop_ch := selected_chapter == 3

	for i in _chapter_indices(cur_ch):
		level_grid.add_child(_make_level_card(i, String(cur_ch["tag"]), is_workshop_ch))


func _make_level_card(idx: int, ch_tag: String, is_workshop: bool) -> Control:
	var raw_title := chamber_names[idx]
	var clean_title := raw_title.replace("[工坊] ", "").replace("[偏振工坊] ", "").replace("[波动] ", "")
	var main_name := clean_title
	var sub_name := ch_tag
	var p_open := clean_title.find("(")
	var p_close := clean_title.rfind(")")
	if p_open > 0 and p_close > p_open:
		main_name = clean_title.substr(0, p_open).strip_edges()
		sub_name = clean_title.substr(p_open + 1, p_close - p_open - 1).strip_edges()

	var is_cur := idx == current_index
	var is_done := bool(completed_map.get(str(idx), false))
	var par_cnt := int(chamber_pars.get(idx, 0))
	var has_best := workshop_best_map.has(str(idx))
	var best_cnt := int(workshop_best_map.get(str(idx), 0))

	var border_col := GOLD if is_cur else (MINT if is_done else EDGE)
	var fill_col := Color("#1a332e") if is_cur else (Color("#122622") if is_done else Color("#0f1e1c"))

	var btn := Button.new()
	btn.focus_mode = Control.FOCUS_NONE
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 108)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("normal", _plate(fill_col, border_col, 14, 12, 2 if is_cur else 1, 4))
	btn.add_theme_stylebox_override("hover", _plate(Color("#1f3d37"), PAPER, 14, 12, 2, 6))
	btn.add_theme_stylebox_override("pressed", _plate(INK, GOLD, 14, 12, 2, 0))
	btn.pressed.connect(func() -> void:
		ui_clicked.emit()
		title_open = false
		return_to_title = false
		level_panel.hide()
		chamber_selected.emit(idx)
	)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vbox.offset_left = 14
	vbox.offset_right = -14
	vbox.offset_top = 12
	vbox.offset_bottom = -12
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 5)
	btn.add_child(vbox)

	var top_r := HBoxContainer.new()
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_r)

	var title_l := Label.new()
	title_l.text = main_name
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.add_theme_font_size_override("font_size", 16)
	title_l.add_theme_color_override("font_color", GOLD if is_cur else PAPER)
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_child(title_l)

	var state_l := Label.new()
	state_l.text = "▶ 当前" if is_cur else ("✓ 已通关" if is_done else "未通关")
	state_l.add_theme_font_size_override("font_size", 13)
	state_l.add_theme_color_override("font_color", GOLD if is_cur else (MINT if is_done else MUTED))
	state_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_child(state_l)

	var sub_l := Label.new()
	sub_l.text = sub_name
	sub_l.add_theme_font_size_override("font_size", 13)
	sub_l.add_theme_color_override("font_color", MUTED)
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(sub_l)

	var meta_parts: Array[String] = []
	meta_parts.append(ch_tag)
	if is_workshop and par_cnt > 0:
		meta_parts.append("参考 %d 件" % par_cnt)
		if has_best:
			var star := "★ 极简 %d 件" % best_cnt if best_cnt < par_cnt else "★ 最佳 %d 件" % best_cnt
			meta_parts.append(star)
	elif par_cnt > 0:
		meta_parts.append("核心调节 %d 处" % par_cnt)

	var meta_l := Label.new()
	meta_l.text = "  ·  ".join(meta_parts)
	meta_l.add_theme_font_size_override("font_size", 12)
	meta_l.add_theme_color_override("font_color", CYAN if (has_best and best_cnt < par_cnt) else GOLD.lightened(0.15))
	meta_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(meta_l)

	return btn


func _build_settings_panel() -> void:
	canvas.add_child(settings_panel)
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	settings_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	settings_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	settings_panel.custom_minimum_size = Vector2(620, 580)
	settings_panel.add_theme_stylebox_override("panel", _plate(Color("#0d1c1af8"), GOLD, 26, 16, 2, 16))

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	settings_panel.add_child(outer)

	var tag := Label.new()
	tag.text = "SYSTEM SETTINGS   /   系统设置"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", GOLD)
	outer.add_child(tag)

	var ttl := Label.new()
	ttl.text = "操作手感、精细画质与音效"
	ttl.add_theme_font_size_override("font_size", 24)
	ttl.add_theme_color_override("font_color", PAPER)
	outer.add_child(ttl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scroll.add_child(col)

	_add_section_header(col, "操作与视角")
	_add_slider_row(col, "鼠标视角灵敏度", sens_slider, sens_val_lbl, 0.3, 2.5, 0.05, func(val: float) -> void:
		current_settings["sensitivity"] = val
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
	)
	_add_slider_row(col, "自由旋转速度 (E / Q / 右键)", rot_slider, rot_val_lbl, 18.0, 96.0, 2.0, func(val: float) -> void:
		current_settings["rot_speed"] = val
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
	)
	_add_slider_row(col, "Shift 精调灵敏度倍率", shift_slider, shift_val_lbl, 5.0, 50.0, 1.0, func(val: float) -> void:
		current_settings["shift_mult"] = val / 100.0
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
	)
	_add_slider_row(col, "第一人称视野 (FOV)", fov_slider, fov_val_lbl, 60.0, 105.0, 1.0, func(val: float) -> void:
		current_settings["fov"] = val
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
	)
	bob_btn = _btn("走路镜头呼吸感 (Head-Bob)：开启", func() -> void:
		current_settings["head_bob"] = not bool(current_settings.get("head_bob", true))
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(bob_btn)

	topdown_player_btn = _btn("顶视角显示玩家角色：关闭", func() -> void:
		current_settings["topdown_show_player"] = not bool(current_settings.get("topdown_show_player", false))
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(topdown_player_btn)

	fps_hide_player_btn = _btn("第一人称隐藏自身角色：开启 ✓", func() -> void:
		current_settings["fps_hide_player"] = not bool(current_settings.get("fps_hide_player", true))
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(fps_hide_player_btn)

	_add_section_header(col, "自定义按键设置（点击按钮后按新键 · Esc 取消 · 冲突自动互换）")
	var kb_grid := GridContainer.new()
	kb_grid.columns = 2
	kb_grid.add_theme_constant_override("h_separation", 8)
	kb_grid.add_theme_constant_override("v_separation", 6)
	col.add_child(kb_grid)
	for item in KEYBIND_ITEMS:
		var act: String = String(item["act"])
		var btn := _btn("", func() -> void:
			rebinding_action = act
			_refresh_keybind_buttons()
			ui_clicked.emit()
		, false)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 13)
		kb_grid.add_child(btn)
		keybind_btns[act] = btn
	var kb_reset_btn := _btn("恢复全部默认按键", func() -> void:
		rebinding_action = ""
		current_settings["keybindings"] = DEFAULT_KEYBINDINGS.duplicate()
		_refresh_keybind_buttons()
		settings_changed.emit(current_settings.duplicate(true))
		ui_clicked.emit()
	, false)
	col.add_child(kb_reset_btn)

	_add_section_header(col, "画面与渲染（可预设或逐项微调）")
	qual_btn = _btn("一键画质预设：高", func() -> void:
		var order := ["low", "medium", "high"]
		var cur_q := String(current_settings.get("quality", "high"))
		var idx := order.find(cur_q)
		var next_q: String = order[(idx + 1) % order.size()]
		_apply_quality_preset_to_dict(next_q)
		set_settings_data(current_settings)
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, true)
	col.add_child(qual_btn)

	glow_btn = _btn("光学泛光 (Bloom)：开启", func() -> void:
		current_settings["glow"] = not bool(current_settings.get("glow", true))
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(glow_btn)

	_add_slider_row(col, "泛光强度 (Bloom Intensity)", glow_int_slider, glow_int_val_lbl, 20.0, 120.0, 5.0, func(val: float) -> void:
		current_settings["glow_intensity"] = val / 100.0
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
	)

	shadows_btn = _btn("实时阴影质量 (Shadows)：中", func() -> void:
		var order := ["off", "low", "medium", "high"]
		var cur_sq := String(current_settings.get("shadow_quality", "medium" if bool(current_settings.get("shadows", true)) else "off"))
		var idx := order.find(cur_sq)
		var nxt: String = order[(idx + 1) % order.size()]
		current_settings["shadow_quality"] = nxt
		current_settings["shadows"] = (nxt != "off")
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(shadows_btn)

	ceiling_lights_btn = _btn("顶部实时点光源 (OmniLights)：开启 ✓", func() -> void:
		current_settings["ceiling_lights"] = not bool(current_settings.get("ceiling_lights", true))
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(ceiling_lights_btn)

	refl_btn = _btn("表面反光与金属高光 (Reflections)：开启 ✓", func() -> void:
		current_settings["reflections"] = not bool(current_settings.get("reflections", true))
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(refl_btn)

	lite_geo_btn = _btn("轻量化低面数建模 (碰撞不变)：关闭", func() -> void:
		current_settings["lite_geometry"] = not bool(current_settings.get("lite_geometry", false))
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(lite_geo_btn)

	touch_mode_btn = _btn("手机触屏虚拟操控：自动检测", func() -> void:
		var order := ["auto", "on", "off"]
		var cur_t := String(current_settings.get("touch_mode", "auto"))
		var tidx := order.find(cur_t)
		current_settings["touch_mode"] = order[(tidx + 1) % order.size()]
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(touch_mode_btn)

	msaa_btn = _btn("抗锯齿 (MSAA)：4×", func() -> void:
		current_settings["msaa"] = (int(current_settings.get("msaa", 2)) + 1) % 3
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(msaa_btn)

	mirror_qual_btn = _btn("大厅镜面画质：高 (1536×2016)", func() -> void:
		var order := ["high", "medium", "off"]
		var cur_m := String(current_settings.get("mirror_quality", "high"))
		var idx := order.find(cur_m)
		current_settings["mirror_quality"] = order[(idx + 1) % order.size()]
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(mirror_qual_btn)

	floor_grid_btn = _btn("地面精密网格贴图：开启", func() -> void:
		current_settings["floor_grid_tex"] = not bool(current_settings.get("floor_grid_tex", true))
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(floor_grid_btn)

	wall_grid_btn = _btn("周围墙体材质：建筑黄铜饰板", func() -> void:
		var styles := ["arch", "panel", "hex", "grid", "solid"]
		var cur_s := String(current_settings.get("wall_style", "arch"))
		var idx := styles.find(cur_s)
		current_settings["wall_style"] = styles[(idx + 1) % styles.size()]
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(wall_grid_btn)

	baffle_style_btn = _btn("柱子与障碍材质：洁净室装甲板", func() -> void:
		var bstyles := ["panel", "hex", "grid", "solid"]
		var cur_b := String(current_settings.get("baffle_style", "panel"))
		var bidx := bstyles.find(cur_b)
		current_settings["baffle_style"] = bstyles[(bidx + 1) % bstyles.size()]
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(baffle_style_btn)

	fog_btn = _btn("环境景深微雾 (Fog)：开启", func() -> void:
		current_settings["fog"] = not bool(current_settings.get("fog", true))
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(fog_btn)

	dust_btn = _btn("环境浮尘粒子：开启 ✓", func() -> void:
		current_settings["ambient_dust"] = not bool(current_settings.get("ambient_dust", true))
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(dust_btn)

	tonemap_btn = _btn("色调映射 (Tonemap)：ACES 电影级", func() -> void:
		current_settings["tonemap"] = (int(current_settings.get("tonemap", 2)) + 1) % 3
		current_settings["quality"] = "custom"
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(tonemap_btn)

	fs_btn = _btn("显示模式：窗口化 (F11)", func() -> void:
		current_settings["fullscreen"] = not bool(current_settings.get("fullscreen", false))
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(fs_btn)

	scale_btn = _btn("3D 渲染分辨率：100% (原生)", func() -> void:
		current_settings["render_scale_idx"] = (int(current_settings.get("render_scale_idx", 3)) + 1) % RENDER_SCALES.size()
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(scale_btn)

	if not OS.has_feature("web"):
		res_btn = _btn("窗口分辨率：1280 × 720", func() -> void:
			current_settings["resolution_idx"] = (int(current_settings.get("resolution_idx", 1)) + 1) % RESOLUTIONS.size()
			_refresh_settings_labels()
			settings_changed.emit(current_settings.duplicate())
			ui_clicked.emit()
		, false)
		col.add_child(res_btn)

	_add_section_header(col, "背景音乐与物理音效")
	_add_slider_row(col, "音效音量", vol_slider, vol_val_lbl, 0.0, 100.0, 5.0, func(val: float) -> void:
		current_settings["volume"] = val / 100.0
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
	)
	_add_slider_row(col, "背景音乐音量", amb_slider, amb_val_lbl, 0.0, 100.0, 5.0, func(val: float) -> void:
		current_settings["ambient_vol"] = val / 100.0
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
	)

	mute_btn = _btn("静音：关闭", func() -> void:
		current_settings["muted"] = not bool(current_settings.get("muted", false))
		_refresh_settings_labels()
		settings_changed.emit(current_settings.duplicate())
		ui_clicked.emit()
	, false)
	col.add_child(mute_btn)

	var music_head := HBoxContainer.new()
	music_head.add_theme_constant_override("separation", 8)
	col.add_child(music_head)
	music_cur_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_cur_lbl.add_theme_font_size_override("font_size", 14)
	music_cur_lbl.add_theme_color_override("font_color", MINT)
	music_head.add_child(music_cur_lbl)
	music_head.add_child(_btn("◀ 上一首", func() -> void:
		ui_clicked.emit()
		_cycle_music_choice(-1)
	, false))
	music_head.add_child(_btn("下一首 ▶", func() -> void:
		ui_clicked.emit()
		_cycle_music_choice(1)
	, false))
	music_head.add_child(_btn("↻ 刷新曲库", func() -> void:
		ui_clicked.emit()
		music_rescan_requested.emit()
	, false))

	var music_hint := Label.new()
	music_hint.text = "支持将 .ogg / .mp3 / .wav 放入游戏 music/ 文件夹，点击下方即可自由选曲："
	music_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	music_hint.add_theme_font_size_override("font_size", 12)
	music_hint.add_theme_color_override("font_color", MUTED)
	col.add_child(music_hint)

	music_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_list_box.add_theme_constant_override("separation", 6)
	col.add_child(music_list_box)
	_rebuild_music_list()

	_add_section_header(col, "测试关卡类（仅设置内可见 · 调优专用）")
	var test_hint := Label.new()
	test_hint.text = "以下为草稿/候选简单关卡，均拥有独立永久 ID，不影响正式关卡排序与进度："
	test_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	test_hint.add_theme_font_size_override("font_size", 12)
	test_hint.add_theme_color_override("font_color", MUTED)
	col.add_child(test_hint)

	var test_titles := [
		"[测试 A1] 分束双折 (几何分光热身)",
		"[测试 A2] 双源合青 (绿+蓝=青)",
		"[测试 A3] 棱镜初散 (三色入门)",
		"[测试 B1] 波片分流门 (HWP+PBS初阶)",
		"[测试 B2] 磁光单向窗 (法拉第初阶)",
		"[测试 B3] 相对相位锁 (等臂MZI暗纹初阶)",
	]
	for ti in test_titles.size():
		var tidx := ti
		col.add_child(_btn(test_titles[ti], func() -> void:
			ui_clicked.emit()
			_close_menu()
			test_chamber_selected.emit(tidx)
		, false))

	outer.add_child(_btn("返回    Esc", func() -> void:
		ui_clicked.emit()
		settings_panel.hide()
		if return_to_title and title_open:
			title_panel.show()
		else:
			menu_panel.show()
	, true))

	settings_panel.hide()


func _apply_quality_preset_to_dict(preset: String) -> void:
	current_settings["quality"] = preset
	if preset == "low":
		current_settings["glow"] = false
		current_settings["glow_intensity"] = 0.40
		current_settings["shadows"] = false
		current_settings["shadow_quality"] = "off"
		current_settings["ceiling_lights"] = false
		current_settings["reflections"] = false
		current_settings["lite_geometry"] = true
		current_settings["msaa"] = 0
		current_settings["floor_grid_tex"] = false
		current_settings["wall_style"] = "solid"
		current_settings["baffle_style"] = "solid"
		current_settings["fog"] = false
		current_settings["ambient_dust"] = false
		current_settings["tonemap"] = 0
	elif preset == "medium":
		current_settings["glow"] = true
		current_settings["glow_intensity"] = 0.45
		current_settings["shadows"] = true
		current_settings["shadow_quality"] = "low"
		current_settings["ceiling_lights"] = true
		current_settings["reflections"] = true
		current_settings["lite_geometry"] = true
		current_settings["msaa"] = 1
		current_settings["floor_grid_tex"] = true
		current_settings["wall_style"] = "arch"
		current_settings["baffle_style"] = "panel"
		current_settings["fog"] = true
		current_settings["ambient_dust"] = true
		current_settings["tonemap"] = 1
	else:
		current_settings["glow"] = true
		current_settings["glow_intensity"] = 0.65
		current_settings["shadows"] = true
		current_settings["shadow_quality"] = "high"
		current_settings["ceiling_lights"] = true
		current_settings["reflections"] = true
		current_settings["lite_geometry"] = false
		current_settings["msaa"] = 2
		current_settings["floor_grid_tex"] = true
		current_settings["wall_style"] = "arch"
		current_settings["baffle_style"] = "panel"
		current_settings["fog"] = true
		current_settings["ambient_dust"] = true
		current_settings["tonemap"] = 2


func _add_section_header(parent: VBoxContainer, text: String) -> void:
	var sep := HSeparator.new()
	parent.add_child(sep)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", GOLD)
	parent.add_child(lbl)


func _add_slider_row(parent: VBoxContainer, title: String, slider: HSlider, val_lbl: Label, mn: float, mx: float, step: float, on_change: Callable) -> void:
	var row_head := HBoxContainer.new()
	parent.add_child(row_head)
	var lbl := Label.new()
	lbl.text = title
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", PAPER)
	row_head.add_child(lbl)

	val_lbl.add_theme_font_size_override("font_size", 14)
	val_lbl.add_theme_color_override("font_color", MINT)
	row_head.add_child(val_lbl)

	slider.min_value = mn
	slider.max_value = mx
	slider.step = step
	slider.value_changed.connect(on_change)
	parent.add_child(slider)


func _key_display_name(code: int) -> String:
	match code:
		KEY_SPACE: return "Space"
		KEY_SHIFT: return "Shift"
		KEY_CTRL: return "Ctrl"
		KEY_ALT: return "Alt"
		KEY_TAB: return "Tab"
		KEY_ENTER, KEY_KP_ENTER: return "Enter"
		KEY_BACKSPACE: return "Backspace"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		_:
			var s := OS.get_keycode_string(code as Key)
			return s if not s.is_empty() else str(code)


func _build_fps_controls_hint() -> String:
	var kb: Dictionary = current_settings.get("keybindings", {}) if current_settings.get("keybindings") is Dictionary else {}
	var k := func(act: String) -> String:
		return _key_display_name(int(kb.get(act, DEFAULT_KEYBINDINGS.get(act, 0))))
	return "%s 俯视蓝图    %s/右键(%s) 调节    %s 切换    %s 疾跑    %s 跳跃    Ctrl+Z 撤回    %s 提示    %s 界面    %s 重置    ESC 菜单" % [
		k.call("topdown_toggle"), k.call("interact"), k.call("rotate_ccw"), k.call("mode_switch"),
		k.call("sprint"), k.call("jump"), k.call("toggle_hint"), k.call("toggle_hud"), k.call("reset_chamber")
	]


func _refresh_keybind_buttons() -> void:
	var kb: Dictionary = current_settings.get("keybindings", {}) if current_settings.get("keybindings") is Dictionary else {}
	for item in KEYBIND_ITEMS:
		var act: String = String(item["act"])
		var btn: Button = keybind_btns.get(act)
		if not is_instance_valid(btn):
			continue
		if rebinding_action == act:
			btn.text = "%s：[ 请按新键… ]" % String(item["label"])
			btn.add_theme_color_override("font_color", GOLD)
		else:
			var code: int = int(kb.get(act, DEFAULT_KEYBINDINGS.get(act, 0)))
			btn.text = "%s：[%s]" % [String(item["label"]), _key_display_name(code)]
			btn.remove_theme_color_override("font_color")
	if is_instance_valid(controls_hint) and not top_down_active:
		controls_hint.text = _build_fps_controls_hint()


func _refresh_settings_labels() -> void:
	sens_val_lbl.text = "%.2f×" % float(current_settings.get("sensitivity", 1.0))
	rot_val_lbl.text = "%d°/秒" % int(round(float(current_settings.get("rot_speed", 48.0))))
	shift_val_lbl.text = "%.2f× (精调)" % float(current_settings.get("shift_mult", 0.20))
	fov_val_lbl.text = "%d°" % int(round(float(current_settings.get("fov", 75.0))))
	vol_val_lbl.text = "%d%%" % int(round(float(current_settings.get("volume", 0.75)) * 100.0))
	amb_val_lbl.text = "%d%%" % int(round(float(current_settings.get("ambient_vol", 0.45)) * 100.0))
	glow_int_val_lbl.text = "%.2f" % float(current_settings.get("glow_intensity", 0.65))
	if is_instance_valid(bob_btn):
		bob_btn.text = "走路镜头呼吸感 (Head-Bob)：%s" % ("开启 ✓" if bool(current_settings.get("head_bob", true)) else "关闭")
	if is_instance_valid(topdown_player_btn):
		topdown_player_btn.text = "顶视角显示玩家角色：%s" % ("开启 ✓" if bool(current_settings.get("topdown_show_player", false)) else "关闭")
	if is_instance_valid(fps_hide_player_btn):
		fps_hide_player_btn.text = "第一人称隐藏自身角色：%s" % ("开启 ✓" if bool(current_settings.get("fps_hide_player", true)) else "关闭（可见自身）")
	_refresh_keybind_buttons()
	if is_instance_valid(shadows_btn):
		var sq := String(current_settings.get("shadow_quality", "medium" if bool(current_settings.get("shadows", true)) else "off"))
		var sq_map := {
			"off": "关闭 (极速)",
			"low": "低 (1024 · 单级)",
			"medium": "中 (2048 · 双级)",
			"high": "高 (4096 · 四级)",
		}
		shadows_btn.text = "实时阴影质量 (Shadows)：%s" % String(sq_map.get(sq, "中 (2048 · 双级)"))
	if is_instance_valid(ceiling_lights_btn):
		ceiling_lights_btn.text = "顶部实时点光源 (OmniLights)：%s" % ("开启 ✓" if bool(current_settings.get("ceiling_lights", true)) else "关闭 (极速省显卡)")
	if is_instance_valid(refl_btn):
		refl_btn.text = "表面反光与金属高光 (Reflections)：%s" % ("开启 ✓" if bool(current_settings.get("reflections", true)) else "关闭 (省性能)")
	if is_instance_valid(lite_geo_btn):
		lite_geo_btn.text = "轻量化低面数建模 (碰撞不变)：%s" % ("开启 ✓ (省 80% 面数)" if bool(current_settings.get("lite_geometry", false)) else "关闭 (高模)")
	if is_instance_valid(touch_mode_btn):
		var tm := String(current_settings.get("touch_mode", "auto"))
		var tm_map := {"auto": "自动检测 (手机/触屏开启)", "on": "强制开启 ✓", "off": "关闭"}
		touch_mode_btn.text = "手机触屏虚拟操控：%s" % String(tm_map.get(tm, "自动检测"))
	if is_instance_valid(mute_btn):
		mute_btn.text = "音效静音：已开启" if bool(current_settings.get("muted", false)) else "音效静音：关闭"
	if is_instance_valid(fs_btn):
		fs_btn.text = "显示模式：全屏 (F11)" if bool(current_settings.get("fullscreen", false)) else "显示模式：窗口化 (F11)"
	if is_instance_valid(qual_btn):
		var q := String(current_settings.get("quality", "high"))
		var q_map := {"low": "低 (性能优先)", "medium": "中 (标准)", "high": "高 (推荐)", "custom": "自定义"}
		qual_btn.text = "一键画质预设：%s（点击循环切换）" % String(q_map.get(q, "高"))
	if is_instance_valid(glow_btn):
		glow_btn.text = "光学泛光 (Bloom)：%s" % ("开启 ✓" if bool(current_settings.get("glow", true)) else "关闭")
	if is_instance_valid(msaa_btn):
		var m_names := ["关闭", "2× MSAA", "4× MSAA"]
		var m_idx := clampi(int(current_settings.get("msaa", 2)), 0, 2)
		msaa_btn.text = "抗锯齿 (MSAA)：%s" % m_names[m_idx]
	if is_instance_valid(mirror_qual_btn):
		var mq := String(current_settings.get("mirror_quality", "high"))
		var mq_map := {"high": "高 (1024×1344 · 推荐)", "medium": "中 (640×840 · 流畅)", "off": "关闭 (省电/核显)"}
		mirror_qual_btn.text = "大厅镜面画质：%s" % String(mq_map.get(mq, "高 (1024×1344 · 推荐)"))
	if is_instance_valid(dust_btn):
		dust_btn.text = "环境浮尘粒子：%s" % ("开启 ✓" if bool(current_settings.get("ambient_dust", true)) else "关闭")
	if is_instance_valid(scale_btn):
		var s_idx := clampi(int(current_settings.get("render_scale_idx", 3)), 0, RENDER_SCALE_LABELS.size() - 1)
		var vp_sz := Vector2i(get_viewport().get_visible_rect().size)
		var win_sz := DisplayServer.window_get_size()
		var dpr := DisplayServer.screen_get_scale()
		var act_w := int(round(float(maxi(win_sz.x, vp_sz.x)) * float(RENDER_SCALES[s_idx])))
		var act_h := int(round(float(maxi(win_sz.y, vp_sz.y)) * float(RENDER_SCALES[s_idx])))
		scale_btn.text = "3D 渲染分辨率：%s · 约 %d×%d (DPR %.2f×)" % [RENDER_SCALE_LABELS[s_idx], act_w, act_h, dpr]
	if is_instance_valid(floor_grid_btn):
		floor_grid_btn.text = "地面精密网格贴图：%s" % ("开启 ✓" if bool(current_settings.get("floor_grid_tex", true)) else "关闭")
	if is_instance_valid(wall_grid_btn):
		var ws := String(current_settings.get("wall_style", "arch"))
		var ws_names := {
			"arch": "建筑黄铜饰板 (新)",
			"panel": "洁净室装甲板 (铆钉拼板)",
			"hex": "蜂窝科技纹 (碳纤维吸光)",
			"grid": "精密校准网格",
			"solid": "极简哑光纯色",
		}
		wall_grid_btn.text = "周围墙体材质：%s" % String(ws_names.get(ws, "建筑黄铜饰板 (新)"))
	if is_instance_valid(baffle_style_btn):
		var bs := String(current_settings.get("baffle_style", "panel"))
		var bs_names := {
			"panel": "洁净室装甲板 (铆钉拼板)",
			"hex": "蜂窝科技纹 (碳纤维吸光)",
			"grid": "精密校准网格",
			"solid": "极简哑光纯色",
		}
		baffle_style_btn.text = "柱子与障碍材质：%s" % String(bs_names.get(bs, "洁净室装甲板 (铆钉拼板)"))
	if is_instance_valid(res_btn):
		var r_idx := clampi(int(current_settings.get("resolution_idx", 0)), 0, RESOLUTIONS.size() - 1)
		var r_sz: Vector2i = RESOLUTIONS[r_idx]
		res_btn.text = "窗口分辨率：%d × %d" % [r_sz.x, r_sz.y]
	if is_instance_valid(fog_btn):
		fog_btn.text = "环境景深微雾 (Fog)：%s" % ("开启 ✓" if bool(current_settings.get("fog", true)) else "关闭")
	if is_instance_valid(tonemap_btn):
		var t_names := ["Linear 线性", "Filmic 胶片", "ACES 电影级"]
		var t_idx := clampi(int(current_settings.get("tonemap", 2)), 0, 2)
		tonemap_btn.text = "色调映射 (Tonemap)：%s" % t_names[t_idx]
	if is_instance_valid(music_cur_lbl):
		music_cur_lbl.text = "当前配乐：%s" % _current_music_title()
	_rebuild_music_list()


func set_music_choices(choices: Array[Dictionary]) -> void:
	music_choices = choices.duplicate(true)
	_refresh_settings_labels()
	if menu_panel.visible:
		_populate_menu()


func _current_music_title() -> String:
	var cur_id := String(current_settings.get("music_track", "custom_seq"))
	for ch in music_choices:
		if String(ch.get("id", "")) == cur_id:
			return String(ch.get("title", cur_id))
	if not music_choices.is_empty():
		return String(music_choices[0].get("title", "默认配乐"))
	return "默认配乐"


func _cycle_music_choice(delta: int) -> void:
	if music_choices.is_empty():
		return
	var cur_id := String(current_settings.get("music_track", "custom_seq"))
	var idx := 0
	for i in music_choices.size():
		if String(music_choices[i].get("id", "")) == cur_id:
			idx = i
			break
	var next_idx := posmod(idx + delta, music_choices.size())
	current_settings["music_track"] = String(music_choices[next_idx].get("id", "custom_seq"))
	_refresh_settings_labels()
	settings_changed.emit(current_settings.duplicate())


func _rebuild_music_list() -> void:
	if not is_instance_valid(music_list_box):
		return
	for c in music_list_box.get_children():
		music_list_box.remove_child(c)
		c.queue_free()
	var cur_id := String(current_settings.get("music_track", "custom_seq"))
	for ch in music_choices:
		var cid := String(ch.get("id", ""))
		var title := String(ch.get("title", cid))
		var is_cur := (cid == cur_id)
		var label := ("▶ " + title + "  (正在播放)") if is_cur else title
		var b := _btn(label, func() -> void:
			ui_clicked.emit()
			current_settings["music_track"] = cid
			_refresh_settings_labels()
			settings_changed.emit(current_settings.duplicate())
		, is_cur)
		music_list_box.add_child(b)


func _build_manual_panel() -> void:
	canvas.add_child(manual_panel)
	manual_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	manual_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	manual_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	manual_panel.custom_minimum_size = Vector2(760, 560)
	manual_panel.add_theme_stylebox_override("panel", _plate(Color("#0d1c1af8"), GOLD, 26, 16, 2, 16))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	manual_panel.add_child(col)

	var tag := Label.new()
	tag.text = "OPTICS FIELD MANUAL & ENCYCLOPEDIA   /   光学手册与原理图鉴"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", GOLD)
	col.add_child(tag)

	var ttl := Label.new()
	ttl.text = "光学元件说明书  ·  物理原理图鉴"
	ttl.add_theme_font_size_override("font_size", 24)
	ttl.add_theme_color_override("font_color", PAPER)
	col.add_child(ttl)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	col.add_child(tab_row)
	manual_tab_guide_btn = _btn("📖 光学元件说明书 (12件)", func() -> void:
		ui_clicked.emit()
		manual_guide_box.show()
		manual_enc_box.hide()
	, true)
	manual_tab_guide_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(manual_tab_guide_btn)

	manual_tab_enc_btn = _btn("🔬 光学原理图鉴 & 实验室档案", func() -> void:
		ui_clicked.emit()
		_refresh_encyclopedia()
		manual_guide_box.hide()
		manual_enc_box.show()
	, false)
	manual_tab_enc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_child(manual_tab_enc_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)

	var outer_list := VBoxContainer.new()
	outer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(outer_list)

	manual_guide_box = VBoxContainer.new()
	manual_guide_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manual_guide_box.add_theme_constant_override("separation", 10)
	outer_list.add_child(manual_guide_box)

	manual_enc_box = VBoxContainer.new()
	manual_enc_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	manual_enc_box.add_theme_constant_override("separation", 10)
	manual_enc_box.hide()
	outer_list.add_child(manual_enc_box)

	var list := manual_guide_box

	var entries := [
		["1. 平面反射镜 / 滑轨反射镜", "银色镜面反射光线（暗绿色背面不反光）。按 E / Q(右键) 旋转角度（15° 步进）或沿大型光具座滑轨平移。"],
		["2. 90° 角锥反射器（直角双面镜）", "两面互相垂直的镜片。无论光线从哪条平行线射入，经两次反射后都会严格原路平行返回，且角锥平移 1 格时回波光束会平移 2 格。"],
		["3. 50/50 分光镜", "无背板的半透明青色玻璃。把一束光一分为二：一半直穿透射、一半按反射定律折转，用于同时点亮多个接收屏或合束。"],
		["4. 有色滤光片 & 彩色接收屏", "白光由红(R)+绿(G)+蓝(B)组成。滤片只放行对应颜色、吸收其他颜色。不同色光汇聚到同一块接收屏时会加色混合：红+绿=黄、红+蓝=品红、绿+蓝=青。"],
		["5. 二向色分光镜（可按 F 换膜）", "按颜色无损分流的分光镜：反红透青、反绿透品红、反蓝透黄。若需把纯单色光一分二，须切回「50/50 全波段」。"],
		["6. 色散三棱镜", "白光穿过三棱镜会按波长展开为红（15°）、绿（30°）、蓝（45°）三束光；复色光只拆出其所含成分。按 E/Q 调节偏角，按 F 翻转偏折方向。"],
		["7. 线偏振片 & 偏振接收屏（马吕斯定律）", "带平行金属栅栏的圆环或集成偏振栅栏的接收屏，按 I = I₀ cos²θ 透光。0° 与 90° 正交挡死，但中间插入 45° 斜偏振片可搭桥透光。"],
		["8. 偏振分光棱镜（PBS 立方体）", "0° 竖偏振直穿透射，90° 横偏振 90° 反射，45° 斜偏振 50/50 分流。反向同时输入 0° 竖光与 90° 横光可实现 100% 零损耗合束。"],
		["9. 半波片 λ/2 & 高能接收屏", "紫金色晶体配单条发光金轴，按 E/Q 以 22.5° 旋转，可将偏振方向零损耗关于快轴镜像翻转。双金条「高能接收屏」要求极高光强。"],
		["10. 法拉第旋转器（非互易磁光）", "紫铜电磁线圈包裹翠青磁光晶体，按 E/F 开关磁场。去程与回程均同向叠加 +45°（单程 0°→45°，双程 0°→45°→90°），绝不会像半波片那样往返抵消。"],
		["11. 方解石双折射晶体（Calcite）", "0° 竖偏振（o 光）笔直穿过，90° 横偏振（e 光）在晶体内横向侧移 0.95m 后平行射出。按 E/F 翻转偏移方向。"],
		["12. 相位延迟片 & 暗纹消光靶（波动光学）", "蓝色相位片可切换 0° / 180°（π 反相），控制马赫-曾德尔干涉仪的相长（100%）与相消（0%）。深紫「DARK 暗纹靶」仅在彻底无光时锁定！"],
	]
	for item in entries:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _plate(Color("#162b28"), EDGE, 12, 10))
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		card.add_child(box)
		var h := Label.new()
		h.text = String(item[0])
		h.add_theme_font_size_override("font_size", 16)
		h.add_theme_color_override("font_color", MINT)
		box.add_child(h)
		var b := Label.new()
		b.text = String(item[1])
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", PAPER)
		box.add_child(b)
		list.add_child(card)

	var back_btn := _btn("返回    Esc", func() -> void:
		ui_clicked.emit()
		manual_panel.hide()
		if return_to_title and title_open:
			title_panel.show()
		else:
			menu_panel.show()
	, true)
	col.add_child(back_btn)
	manual_panel.hide()


func _refresh_encyclopedia() -> void:
	if not is_instance_valid(manual_enc_box):
		return
	for ch in manual_enc_box.get_children():
		ch.queue_free()
	var done_cnt := completed_map.size()
	var enc_entries: Array[Dictionary] = [
		{
			"req": -1,
			"title": "01 · 反射定律与光路可逆性",
			"formula": "θ_i = θ_r",
			"desc": "光线在理想镜面反射时，入射角严格等于反射角。若将出射光线原路反向射回，它将精确重演整个历史轨迹——这是光学系统最基础的对称性。",
			"note": "「镜子从不说谎，它只忠实回敬你给它的角度。」—— 首席工程师便签 #01",
		},
		{
			"req": 3,
			"title": "02 · 加色混合与 RGB 三原色",
			"formula": "R + G = Y,  G + B = C,  R + B = M,  R + G + B = W",
			"desc": "不同于颜料减色，光束汇聚遵循加色原理。滤色片通过吸收其余波段筛选纯色，而二向色分光镜则能无损把互补色分往两条光路。",
			"note": "「一束白光里藏着整座彩虹，别用滤片浪费掉另一半。」—— 首席工程师便签 #04",
		},
		{
			"req": 8,
			"title": "03 · 牛顿棱镜色散",
			"formula": "n(λ_blue) > n(λ_green) > n(λ_red)",
			"desc": "玻璃对不同波长光线的折射率不同，短波蓝光偏折角大于长波红光。三棱镜由此把一束白光自然展开为红、绿、蓝三条独立谱线。",
			"note": "「1666 年牛顿拉上窗帘时，一定也像你现在这样屏住了呼吸。」—— 首席工程师便签 #09",
		},
		{
			"req": 15,
			"title": "04 · 马吕斯定律与正交偏振桥",
			"formula": "I = I₀ · cos²(θ)",
			"desc": "0° 竖偏振与 90° 横偏振正交时透光率为 0%；但只要在两者之间插入一片 45° 斜偏振片，光束便会先投影至 45°、再投影至 90°，让原本漆黑的通道重获 25% 光强！",
			"note": "「两道互相锁死的门之间，斜着放一把钥匙就能打开。」—— 首席工程师便签 #16",
		},
		{
			"req": 21,
			"title": "05 · 偏振分光棱镜 (PBS) 与无损合束",
			"formula": "T(0° V) = 100%,  R(90° H) = 100%",
			"desc": "普通 50/50 分光镜合束总会损失一半能量；而 PBS 对 0° V 全透、对 90° H 全反，反向输入两束正交偏振光即可实现 100% 零损耗合束！",
			"note": "「高能接收屏不是在刁难你，它是在提醒你：别再用普通分束镜浪费光子了。」—— 首席工程师便签 #22",
		},
		{
			"req": 24,
			"title": "06 · 半波片 (λ/2) 偏振镜像翻转",
			"formula": "θ_out = 2α − θ_in",
			"desc": "半波片引入 π 相位延迟，使线偏振方向关于快轴 α 零损耗镜像翻转。快轴置 22.5° 可把 0° 变为 45°，置 45° 可把 0° 完整转为 90°。",
			"note": "「半波片旋转 1 度，偏振方向就跟着旋转 2 度——记住这个二倍关系。」—— 首席工程师便签 #25",
		},
		{
			"req": 27,
			"title": "07 · 法拉第旋光与非互易性",
			"formula": "Δθ_go = +45°,  Δθ_back = +45°  ⇒  Δθ_round = +90°",
			"desc": "磁场破坏了时间反演对称性：法拉第旋光器无论光束正向还是反向穿过，都朝同一绝对方向旋转 +45°！往返一次叠加为 90°，是光隔离器的心脏。",
			"note": "「在光学世界里，几乎一切都可逆——除了法拉第的磁场。」—— 首席工程师便签 #28",
		},
		{
			"req": 29,
			"title": "08 · 方解石双折射 (o 光与 e 光)",
			"formula": "o-ray (0° V): 直行  |  e-ray (90° H): 横向走离 0.95m",
			"desc": "各向异性方解石晶体对两种正交偏振呈现不同折射行为，使 90° H 非常光在晶体内侧移后平行射出，可用于精准绕障与空间分拣。",
			"note": "「1669 年水手从冰岛带回一块透明石头，透过它看到的每个字都是双影。」—— 首席工程师便签 #30",
		},
		{
			"req": 35,
			"title": "09 · 马赫-曾德尔干涉与暗纹消光",
			"formula": "I_out = I₀ · cos²(Δφ / 2)",
			"desc": "相干光在两臂传播后重逢：相位差 0° 时波峰叠加（相长 100%），相位差 180° 时波峰遇波谷彻底抵消（相消 0%），点亮亮靶的同时锁死暗靶。",
			"note": "「光加光，有时不是更亮，而是彻底的黑暗。」—— 首席工程师便签 #36",
		},
		{
			"req": 47,
			"title": "10 · 麦克斯韦的回响 · 终极圣殿档案",
			"formula": "c = 1 / √(ε₀ μ₀) = 299,792,458 m/s",
			"desc": "从几何折光到偏振矩阵，再到相干波前与双翼协同——你已经亲手驯服了电磁波的全部经典自由度。欢迎来到光路实验室荣誉首席研究员之列！",
			"note": "「感谢你的耐心与好奇心。愿你眼里永远有光——哪怕偶尔需要一面半波片。」—— Optics Lab 致谢",
		},
	]
	var unlocked := 0
	for e in enc_entries:
		var req_i: int = int(e["req"])
		var is_open: bool = (req_i < 0) or bool(completed_map.get(str(req_i), false)) or (done_cnt > req_i and req_i >= 0)
		if is_open:
			unlocked += 1
	var hdr := Label.new()
	hdr.text = "光学原理图鉴与首席工程师档案  [已解锁 %d / %d 篇]（随主线通关自动解锁）" % [unlocked, enc_entries.size()]
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.add_theme_color_override("font_color", GOLD)
	manual_enc_box.add_child(hdr)
	if is_instance_valid(manual_tab_enc_btn):
		manual_tab_enc_btn.text = "🔬 光学原理图鉴 (%d/%d)" % [unlocked, enc_entries.size()]

	for e in enc_entries:
		var req_i: int = int(e["req"])
		var is_open: bool = (req_i < 0) or bool(completed_map.get(str(req_i), false)) or (done_cnt > req_i and req_i >= 0)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _plate(Color("#152926") if is_open else Color("#101b1a"), GOLD if is_open else EDGE, 12, 10))
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		card.add_child(box)
		var h := Label.new()
		h.text = String(e["title"]) if is_open else ("🔒 " + String(e["title"]) + "  （通关第 %d 关解锁）" % (req_i + 1))
		h.add_theme_font_size_override("font_size", 15)
		h.add_theme_color_override("font_color", MINT if is_open else MUTED)
		box.add_child(h)
		if is_open:
			var fm := Label.new()
			fm.text = "核心公式：  " + String(e["formula"])
			fm.add_theme_font_size_override("font_size", 13)
			fm.add_theme_color_override("font_color", CYAN)
			box.add_child(fm)
			var b := Label.new()
			b.text = String(e["desc"])
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.add_theme_font_size_override("font_size", 13)
			b.add_theme_color_override("font_color", PAPER)
			box.add_child(b)
			var nt := Label.new()
			nt.text = String(e["note"])
			nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nt.add_theme_font_size_override("font_size", 12)
			nt.add_theme_color_override("font_color", GOLD)
			box.add_child(nt)
		manual_enc_box.add_child(card)


func _open_reset_confirm() -> void:
	return_to_title = false
	menu_open = true
	hud.hide()
	title_panel.hide()
	menu_panel.hide()
	level_panel.hide()
	settings_panel.hide()
	manual_panel.hide()
	finish_panel.hide()
	_fade_in_panel(reset_confirm_panel)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(world_player):
		world_player.set_panel_open(true)


const SANDBOX_HOTKEYS := [
	[KEY_1, "1", "激光器", "emitter"],
	[KEY_2, "2", "接收屏", "receiver"],
	[KEY_3, "3", "挡墙", "wall"],
	[KEY_4, "4", "平面镜", "mirror"],
	[KEY_5, "5", "分光镜", "splitter"],
	[KEY_6, "6", "二向色", "dichroic"],
	[KEY_7, "7", "三棱镜", "prism"],
	[KEY_8, "8", "PBS", "pbs"],
	[KEY_9, "9", "偏振片", "polarizer"],
	[KEY_0, "0", "半波片", "hwp"],
	[KEY_MINUS, "-", "相移片", "phase_plate"],
]


func _try_sandbox_hotkey(keycode: int) -> bool:
	for hk in SANDBOX_HOTKEYS:
		if int(hk[0]) == keycode:
			sandbox_spawn_requested.emit(String(hk[3]))
			return true
	return false


var sandbox_room_lbl := Label.new()
var sandbox_add_drawer := PanelContainer.new()
var sandbox_room_drawer := PanelContainer.new()


func set_sandbox_room_info(w: float, d: float, door_x: float) -> void:
	if is_instance_valid(sandbox_room_lbl):
		sandbox_room_lbl.text = "房间 %.0f×%.0fm · 门X %.1f" % [w, d, door_x]


func set_custom_playtest_mode(active: bool) -> void:
	custom_playtest_active = active
	if is_instance_valid(custom_playtest_bar):
		custom_playtest_bar.visible = active and not hud_hidden


func set_sandbox_mode(active: bool, is_playtest: bool, is_coherent: bool, cursor_unlocked := false) -> void:
	sandbox_active = active
	sandbox_cursor_unlocked = cursor_unlocked
	if is_instance_valid(sandbox_bar):
		sandbox_bar.visible = active and not hud_hidden
	if is_instance_valid(sandbox_inspector):
		sandbox_inspector.visible = active and not hud_hidden
	if not active or hud_hidden:
		if is_instance_valid(sandbox_add_drawer):
			sandbox_add_drawer.hide()
		if is_instance_valid(sandbox_room_drawer):
			sandbox_room_drawer.hide()
	if is_instance_valid(sandbox_play_btn):
		sandbox_play_btn.text = "✎ 返回编辑" if is_playtest else "▶ 试玩模式"
	if is_instance_valid(sandbox_coh_btn):
		sandbox_coh_btn.text = "物理：相干 ✓" if is_coherent else "物理：非相干"
	if is_instance_valid(sandbox_cursor_btn):
		sandbox_cursor_btn.text = "🔒 锁回视角(B)" if cursor_unlocked else "🖱 解锁鼠标(B)"
	if not active:
		sandbox_insp_id = ""
		sandbox_insp_info = {}


func set_sandbox_inspector(info: Dictionary) -> void:
	sandbox_insp_info = info
	sandbox_insp_id = String(info.get("id", ""))
	_rebuild_sandbox_inspector()


func _build_sandbox_bar() -> void:
	# Sleek single-row bottom action bar!
	hud.add_child(sandbox_bar)
	sandbox_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sandbox_bar.offset_left = 18
	sandbox_bar.offset_right = -18
	sandbox_bar.offset_bottom = -50
	sandbox_bar.offset_top = -108
	sandbox_bar.add_theme_stylebox_override("panel", _plate(Color("#0c1c1ae8"), GOLD, 10, 8, 1, 10))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	sandbox_bar.add_child(row)

	var add_b := _btn("＋ 添加新元件", func() -> void:
		ui_clicked.emit()
		sandbox_room_drawer.hide()
		sandbox_add_drawer.visible = not sandbox_add_drawer.visible
	, true)
	add_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(add_b)

	var room_b := _btn("房间设置", func() -> void:
		ui_clicked.emit()
		sandbox_add_drawer.hide()
		sandbox_room_drawer.visible = not sandbox_room_drawer.visible
	, false)
	room_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(room_b)

	sandbox_play_btn = _btn("▶ 试玩关卡(F5)", func() -> void:
		ui_clicked.emit()
		sandbox_add_drawer.hide()
		sandbox_room_drawer.hide()
		sandbox_playtest_toggled.emit()
	, false)
	sandbox_play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sandbox_play_btn)

	sandbox_cursor_btn = _btn("🖱 解锁鼠标(B)", func() -> void:
		ui_clicked.emit()
		sandbox_cursor_toggled.emit()
	, false)
	sandbox_cursor_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sandbox_cursor_btn)

	sandbox_coh_btn = _btn("物理：非相干", func() -> void:
		ui_clicked.emit()
		sandbox_coherent_toggled.emit()
	, false)
	sandbox_coh_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sandbox_coh_btn)

	var exp_b := _btn("导出码", func() -> void:
		ui_clicked.emit()
		share_export_requested.emit()
	, false)
	row.add_child(exp_b)

	var local_b := _btn("📁 本地关卡", func() -> void:
		ui_clicked.emit()
		sandbox_add_drawer.hide()
		sandbox_room_drawer.hide()
		open_local_levels_panel()
	, false)
	row.add_child(local_b)

	_build_local_levels_panel()

	# Sleek minimal top-right pill inside `hud` so it automatically hides when Pause/Modal menus open!
	hud.add_child(custom_playtest_bar)
	custom_playtest_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	custom_playtest_bar.offset_left = -260.0
	custom_playtest_bar.offset_right = -18.0
	custom_playtest_bar.offset_top = 18.0
	custom_playtest_bar.offset_bottom = 58.0
	custom_playtest_bar.add_theme_stylebox_override("panel", _plate(Color("#0c1a18e8"), GOLD, 10, 6, 1, 10))
	var cp_row := HBoxContainer.new()
	cp_row.add_theme_constant_override("separation", 8)
	custom_playtest_bar.add_child(cp_row)
	var back_ed_btn := _btn("✎ 返回编辑器 (F5)", func() -> void:
		ui_clicked.emit()
		sandbox_playtest_toggled.emit()
	, true)
	back_ed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_ed_btn.add_theme_font_size_override("font_size", 13)
	cp_row.add_child(back_ed_btn)
	custom_playtest_bar.hide()

	var imp_b := _btn("导入码", func() -> void:
		ui_clicked.emit()
		share_import_requested.emit()
	, false)
	row.add_child(imp_b)

	var clr_b := _btn("清空", func() -> void:
		ui_clicked.emit()
		sandbox_clear_requested.emit()
	, false)
	row.add_child(clr_b)

	sandbox_bar.hide()

	# Floating Categorized Element Picker Drawer (above bottom bar)
	hud.add_child(sandbox_add_drawer)
	sandbox_add_drawer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	sandbox_add_drawer.offset_left = 18
	sandbox_add_drawer.offset_bottom = -116
	sandbox_add_drawer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sandbox_add_drawer.custom_minimum_size = Vector2(560, 0)
	sandbox_add_drawer.add_theme_stylebox_override("panel", _plate(Color("#0c1c1af5"), GOLD, 16, 12, 2, 14))

	var dcol := VBoxContainer.new()
	dcol.add_theme_constant_override("separation", 8)
	sandbox_add_drawer.add_child(dcol)

	var dhead := HBoxContainer.new()
	dcol.add_child(dhead)
	var dtitle := Label.new()
	dtitle.text = "选择要添加的光学元件（数字键 1~0/- 也可直接快捷放置）"
	dtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dtitle.add_theme_font_size_override("font_size", 14)
	dtitle.add_theme_color_override("font_color", GOLD)
	dhead.add_child(dtitle)
	var dclose := _btn("✕", func() -> void:
		ui_clicked.emit()
		sandbox_add_drawer.hide()
	, false)
	dclose.add_theme_font_size_override("font_size", 12)
	dhead.add_child(dclose)

	var categories := [
		["基础与结构", [["[1] 激光发射器", "emitter"], ["[2] 接收屏", "receiver"], ["[3] 自定义挡墙", "wall"]]],
		["几何与色散", [["[4] 平面镜", "mirror"], ["[5] 分光镜", "splitter"], ["[6] 二向色镜", "dichroic"], ["[7] 三棱镜", "prism"], ["滤光片槽", "filter"]]],
		["偏振与磁光", [["[8] PBS 棱镜", "pbs"], ["[9] 偏振片", "polarizer"], ["[0] 半波片 λ/2", "hwp"], ["法拉第旋转器", "faraday"], ["方解石晶体", "calcite"]]],
		["波动相干", [["[-] 相移片 (λ/2 · λ/4)", "phase_plate"]]],
	]
	for cat in categories:
		var clbl := Label.new()
		clbl.text = String(cat[0])
		clbl.add_theme_font_size_override("font_size", 12)
		clbl.add_theme_color_override("font_color", CYAN)
		dcol.add_child(clbl)
		var crow := HBoxContainer.new()
		crow.add_theme_constant_override("separation", 6)
		dcol.add_child(crow)
		for item in (cat[1] as Array):
			var ilbl: String = item[0]
			var ikind: String = item[1]
			var ib := _btn(ilbl, func() -> void:
				ui_clicked.emit()
				sandbox_add_drawer.hide()
				sandbox_spawn_requested.emit(ikind)
			, ikind in ["emitter", "receiver"])
			ib.add_theme_font_size_override("font_size", 13)
			ib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			crow.add_child(ib)
	sandbox_add_drawer.hide()

	# Floating Room Size & Door X Drawer (above bottom bar)
	hud.add_child(sandbox_room_drawer)
	sandbox_room_drawer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	sandbox_room_drawer.offset_left = 150
	sandbox_room_drawer.offset_bottom = -116
	sandbox_room_drawer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	sandbox_room_drawer.custom_minimum_size = Vector2(460, 0)
	sandbox_room_drawer.add_theme_stylebox_override("panel", _plate(Color("#0c1c1af5"), CYAN, 14, 12, 2, 12))

	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 8)
	sandbox_room_drawer.add_child(rcol)
	sandbox_room_lbl.text = "房间 16×12m · 门X -4.5"
	sandbox_room_lbl.add_theme_font_size_override("font_size", 14)
	sandbox_room_lbl.add_theme_color_override("font_color", GOLD)
	rcol.add_child(sandbox_room_lbl)

	for rgrp in [
		["宽度", [["12m", "room_w", 12.0], ["14m", "room_w", 14.0], ["16m", "room_w", 16.0], ["20m", "room_w", 20.0]]],
		["深度", [["10m", "room_d", 10.0], ["12m", "room_d", 12.0], ["16m", "room_d", 16.0]]],
		["气闸门", [["北墙左侧", "door_x", -4.5], ["北墙居中", "door_x", 0.0], ["北墙右侧", "door_x", 4.5]]],
	]:
		var grow := HBoxContainer.new()
		grow.add_theme_constant_override("separation", 6)
		rcol.add_child(grow)
		var glbl := Label.new()
		glbl.text = String(rgrp[0]) + "："
		glbl.custom_minimum_size = Vector2(56, 0)
		glbl.add_theme_font_size_override("font_size", 13)
		glbl.add_theme_color_override("font_color", MINT)
		grow.add_child(glbl)
		for opt in (rgrp[1] as Array):
			var rprop: String = opt[1]
			var rval: float = float(opt[2])
			var rb := _btn(String(opt[0]), func() -> void:
				ui_clicked.emit()
				sandbox_room_changed.emit(rprop, rval)
			, false)
			rb.add_theme_font_size_override("font_size", 12)
			rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grow.add_child(rb)
	sandbox_room_drawer.hide()

	# Right-Side Sandbox Inspector Sidebar
	hud.add_child(sandbox_inspector)
	sandbox_inspector.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	sandbox_inspector.offset_left = -316
	sandbox_inspector.offset_right = -18
	sandbox_inspector.offset_top = 82
	sandbox_inspector.offset_bottom = -152
	sandbox_inspector.add_theme_stylebox_override("panel", _plate(Color("#0c1c1ae8"), GOLD, 16, 12, 1, 12))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sandbox_inspector.add_child(scroll)

	sandbox_insp_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sandbox_insp_body.add_theme_constant_override("separation", 8)
	scroll.add_child(sandbox_insp_body)
	_rebuild_sandbox_inspector()
	sandbox_inspector.hide()


func _add_insp_grid(title: String, options: Array, cur_val: Variant, id: String, prop: String, cols := 3) -> void:
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", GOLD)
	sandbox_insp_body.add_child(lbl)

	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	sandbox_insp_body.add_child(grid)
	for opt in options:
		var o_lbl: String = opt[0]
		var o_val = opt[1]
		var is_sel: bool = false
		if o_val is float and (cur_val is float or cur_val is int):
			is_sel = is_equal_approx(float(o_val), float(cur_val))
		else:
			is_sel = (str(o_val) == str(cur_val))
		var b := _btn(o_lbl, func() -> void:
			ui_clicked.emit()
			sandbox_prop_changed.emit(id, prop, o_val)
		, is_sel)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		grid.add_child(b)


func _apply_sandbox_inspector_layout() -> void:
	if not is_instance_valid(sandbox_inspector):
		return
	if sandbox_insp_collapsed:
		if sandbox_insp_dock_left:
			sandbox_inspector.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
			sandbox_inspector.offset_left = 18
			sandbox_inspector.offset_right = 178
		else:
			sandbox_inspector.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			sandbox_inspector.offset_left = -178
			sandbox_inspector.offset_right = -18
		sandbox_inspector.offset_top = 82
		sandbox_inspector.offset_bottom = 136
	else:
		if sandbox_insp_dock_left:
			sandbox_inspector.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
			sandbox_inspector.offset_left = 18
			sandbox_inspector.offset_right = 316
		else:
			sandbox_inspector.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
			sandbox_inspector.offset_left = -316
			sandbox_inspector.offset_right = -18
		sandbox_inspector.offset_top = 82
		sandbox_inspector.offset_bottom = -152


func _add_insp_num_row(label_txt: String, cur_val: float, fmt: String, id: String, prop: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	sandbox_insp_body.add_child(row)
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", PAPER)
	row.add_child(lbl)
	var le := LineEdit.new()
	le.text = fmt % cur_val
	le.custom_minimum_size = Vector2(92, 0)
	le.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var apply_fn := func(txt: String) -> void:
		var s := txt.strip_edges()
		if s.is_valid_float():
			sandbox_prop_changed.emit(id, prop, float(s))
	le.text_submitted.connect(func(txt: String) -> void:
		apply_fn.call(txt)
		le.release_focus()
	)
	le.focus_exited.connect(func() -> void:
		apply_fn.call(le.text)
	)
	row.add_child(le)


func _rebuild_sandbox_inspector() -> void:
	if not is_instance_valid(sandbox_insp_body):
		return
	for c in sandbox_insp_body.get_children():
		sandbox_insp_body.remove_child(c)
		c.queue_free()

	_apply_sandbox_inspector_layout()

	if sandbox_insp_collapsed:
		var exp_b := _btn("◀ 展开属性栏", func() -> void:
			ui_clicked.emit()
			sandbox_insp_collapsed = false
			_rebuild_sandbox_inspector()
		, true)
		exp_b.add_theme_font_size_override("font_size", 13)
		sandbox_insp_body.add_child(exp_b)
		return

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 4)
	sandbox_insp_body.add_child(hdr_row)
	var hdr := Label.new()
	hdr.text = "INSPECTOR · 属性"
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", GOLD)
	hdr_row.add_child(hdr)

	var dock_b := _btn("⇄ 左侧" if not sandbox_insp_dock_left else "⇄ 右侧", func() -> void:
		ui_clicked.emit()
		sandbox_insp_dock_left = not sandbox_insp_dock_left
		_rebuild_sandbox_inspector()
	, false)
	dock_b.add_theme_font_size_override("font_size", 11)
	hdr_row.add_child(dock_b)

	var col_b := _btn("收起", func() -> void:
		ui_clicked.emit()
		sandbox_insp_collapsed = true
		_rebuild_sandbox_inspector()
	, false)
	col_b.add_theme_font_size_override("font_size", 11)
	hdr_row.add_child(col_b)

	if sandbox_insp_info.is_empty() or sandbox_insp_id.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "未选中元件\n\n· 按数字键 [1]~[0][-] 直接放置元件\n· 第一人称按 [B] 解锁鼠标操作侧边栏\n· 俯视蓝图 [TAB] 点击任意元件即可编辑属性"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 13)
		empty_lbl.add_theme_color_override("font_color", MUTED)
		sandbox_insp_body.add_child(empty_lbl)
		return

	var id: String = sandbox_insp_id
	var ctype: String = String(sandbox_insp_info.get("type", ""))
	var skind: String = String(sandbox_insp_info.get("sandbox_kind", ctype))
	var dname: String = String(sandbox_insp_info.get("name", "元件"))
	var locked: bool = bool(sandbox_insp_info.get("locked", false))

	var title_lbl := Label.new()
	title_lbl.text = "%s%s" % [dname, " (试玩锁定)" if locked else ""]
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.add_theme_color_override("font_color", PAPER)
	sandbox_insp_body.add_child(title_lbl)

	var pos_v: Vector3 = sandbox_insp_info.get("pos", Vector3.ZERO)
	var ang_val: float = float(sandbox_insp_info.get("angle", 0.0))
	var meta_lbl := Label.new()
	meta_lbl.text = "精确数值输入（回车或失焦生效）"
	meta_lbl.add_theme_font_size_override("font_size", 11)
	meta_lbl.add_theme_color_override("font_color", MINT)
	sandbox_insp_body.add_child(meta_lbl)
	_add_insp_num_row("X 坐标 (m)", pos_v.x, "%.3f", id, "pos_x")
	_add_insp_num_row("Z 坐标 (m)", pos_v.z, "%.3f", id, "pos_z")
	_add_insp_num_row("朝向角度 (°)", ang_val, "%.2f", id, "angle")

	var live_stat := String(sandbox_insp_info.get("live_status", ""))
	if not live_stat.is_empty():
		var st_lbl := Label.new()
		st_lbl.text = live_stat
		st_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		st_lbl.add_theme_font_size_override("font_size", 12)
		st_lbl.add_theme_color_override("font_color", MINT if live_stat.contains("✓") else GOLD)
		sandbox_insp_body.add_child(st_lbl)

	if locked:
		var lock_tip := Label.new()
		lock_tip.text = "当前处于试玩模式，光源/接收屏/挡墙已锁定。\n点击下方「返回编辑模式」可继续修改。"
		lock_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock_tip.add_theme_font_size_override("font_size", 12)
		lock_tip.add_theme_color_override("font_color", MUTED)
		sandbox_insp_body.add_child(lock_tip)
		return

	# Angle quick-step buttons + slider
	var ang_lbl := Label.new()
	ang_lbl.text = "朝向角度"
	ang_lbl.add_theme_font_size_override("font_size", 13)
	ang_lbl.add_theme_color_override("font_color", GOLD)
	sandbox_insp_body.add_child(ang_lbl)

	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 4)
	sandbox_insp_body.add_child(arow)
	for step_cfg in [["-45°", -45.0], ["-15°", -15.0], ["0°", 999.0], ["+15°", 15.0], ["+45°", 45.0]]:
		var slbl: String = step_cfg[0]
		var sdelta: float = float(step_cfg[1])
		var ab := _btn(slbl, func() -> void:
			ui_clicked.emit()
			var target_a := 0.0 if sdelta > 500.0 else fposmod(ang_val + sdelta, 360.0)
			sandbox_prop_changed.emit(id, "angle", target_a)
		, false)
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.add_theme_font_size_override("font_size", 12)
		arow.add_child(ab)

	var ang_slider := HSlider.new()
	ang_slider.min_value = 0.0
	ang_slider.max_value = 359.0
	ang_slider.step = 1.0
	ang_slider.set_value_no_signal(clampf(fposmod(ang_val, 360.0), 0.0, 359.0))
	ang_slider.value_changed.connect(func(v: float) -> void:
		sandbox_prop_changed.emit(id, "angle", v)
	)
	sandbox_insp_body.add_child(ang_slider)

	# Element-specific properties!
	if ctype == "emitter":
		_add_insp_grid("激光颜色", [
			["白光", "white"], ["红光", "red"], ["绿光", "green"], ["蓝光", "blue"],
			["黄光", "yellow"], ["青光", "cyan"], ["品红", "magenta"],
		], String(sandbox_insp_info.get("color_key", "white")), id, "color_key", 4)
	elif ctype == "receiver":
		_add_insp_grid("目标类型", [
			["任意光", "any"], ["纯白光", "white"], ["红光", "red"], ["绿光", "green"], ["蓝光", "blue"],
			["黄光", "yellow"], ["青光", "cyan"], ["品红", "magenta"], ["暗纹DARK", "dark"],
		], String(sandbox_insp_info.get("rec_mode", "any")), id, "rec_mode", 3)
		_add_insp_grid("偏振要求", [
			["不限", -1.0], ["0° ↕", 0.0], ["45° ⤢", 45.0], ["90° ↔", 90.0],
		], float(sandbox_insp_info.get("req_pol", -1.0)), id, "req_pol", 2)
		_add_insp_grid("光强门槛", [
			["普通", 0.0], ["中能(0.45)", 0.45], ["高能(0.85)", 0.85],
		], float(sandbox_insp_info.get("min_i", 0.0)), id, "min_i", 3)
		_add_insp_num_row("自定义最小光强", float(sandbox_insp_info.get("min_i", 0.0)), "%.2f", id, "min_i")
		_add_insp_grid("安装方式（贴墙隐藏立柱）", [
			["落地立式", false], ["贴墙安装", true],
		], bool(sandbox_insp_info.get("wall_mount", false)), id, "wall_mount", 2)
		_add_insp_grid("一键吸附到墙面", [
			["贴北墙", "north"], ["贴南墙", "south"], ["贴西墙", "west"], ["贴东墙", "east"],
		], "", id, "snap_wall", 2)
	elif ctype == "wall":
		var ww := float(sandbox_insp_info.get("wall_w", 1.5))
		var wd := float(sandbox_insp_info.get("wall_d", 0.32))
		var wh := float(sandbox_insp_info.get("wall_h", 3.1))
		_add_insp_num_row("墙宽 W (m)", ww, "%.2f", id, "wall_w")
		_add_insp_num_row("墙厚 D (m)", wd, "%.2f", id, "wall_d")
		_add_insp_num_row("墙高 H (m)", wh, "%.2f", id, "wall_h")
		_add_insp_grid("墙体宽度 (%.1fm)" % ww, [
			["0.5m细柱", 0.5], ["1.5m标准", 1.5], ["3.0m中墙", 3.0], ["6.0m长墙", 6.0],
		], ww, id, "wall_w", 2)
		var w_slider := HSlider.new()
		w_slider.min_value = 0.3
		w_slider.max_value = 12.0
		w_slider.step = 0.1
		w_slider.set_value_no_signal(ww)
		w_slider.value_changed.connect(func(v: float) -> void:
			sandbox_prop_changed.emit(id, "wall_w", v)
		)
		sandbox_insp_body.add_child(w_slider)

		_add_insp_grid("墙体厚度 (%.1fm)" % wd, [
			["0.3m薄墙", 0.3], ["0.8m粗柱", 0.8], ["1.6m方墩", 1.6],
		], wd, id, "wall_d", 3)
		var d_slider := HSlider.new()
		d_slider.min_value = 0.2
		d_slider.max_value = 4.0
		d_slider.step = 0.1
		d_slider.set_value_no_signal(wd)
		d_slider.value_changed.connect(func(v: float) -> void:
			sandbox_prop_changed.emit(id, "wall_d", v)
		)
		sandbox_insp_body.add_child(d_slider)

		_add_insp_grid("墙体高度 (%.1fm)" % wh, [
			["1.2m矮台", 1.2], ["2.2m半墙", 2.2], ["3.4m高墙", 3.4], ["4.2m通顶", 4.2],
		], wh, id, "wall_h", 2)
	elif skind == "dichroic":
		_add_insp_grid("二向色镀膜", [
			["50/50全波", "all"], ["反红透青", "red"], ["反绿透品红", "green"], ["反蓝透黄", "blue"],
		], String(sandbox_insp_info.get("coat", "red")), id, "coat", 2)
	elif ctype == "polarizer":
		_add_insp_grid("偏振透光轴", [
			["0° 竖↕", 0.0], ["45° 斜⤢", 45.0], ["90° 横↔", 90.0], ["135° 斜⤡", 135.0],
		], float(sandbox_insp_info.get("axis", 0.0)), id, "axis", 2)
	elif ctype == "hwp":
		_add_insp_grid("半波片快轴", [
			["0°", 0.0], ["22.5°", 22.5], ["45°", 45.0], ["67.5°", 67.5], ["90°", 90.0],
		], float(sandbox_insp_info.get("axis", 0.0)), id, "axis", 3)
	elif ctype == "phase_plate":
		_add_insp_grid("波片规格", [
			["λ/2 (180°)", 180.0], ["λ/4 (90°)", 90.0],
		], float(sandbox_insp_info.get("shift_deg", 180.0)), id, "shift_deg", 2)
		_add_insp_grid("相位开关", [
			["关闭 (0°)", false], ["启用移相", true],
		], bool(sandbox_insp_info.get("enabled", false)), id, "enabled", 2)
	elif ctype == "calcite":
		_add_insp_grid("e光双折射偏移", [
			["向北偏移 (+1)", 1.0], ["向南偏移 (-1)", -1.0],
		], float(sandbox_insp_info.get("flip", 1.0)), id, "flip", 2)
	elif ctype == "faraday":
		_add_insp_grid("法拉第磁场", [
			["关闭 (0°)", false], ["通电 (+45°单向)", true],
		], bool(sandbox_insp_info.get("enabled", false)), id, "enabled", 2)
	elif ctype == "filter":
		_add_insp_grid("滤光片颜色", [
			["透明空槽", "clear"], ["纯红滤片", "red"], ["纯绿滤片", "green"], ["纯蓝滤片", "blue"],
		], String(sandbox_insp_info.get("key", "clear")), id, "key", 2)
	elif ctype == "prism":
		_add_insp_grid("色散方向", [
			["向北偏折", 1.0], ["向南偏折", -1.0],
		], float(sandbox_insp_info.get("flip", -1.0)), id, "flip", 2)
		_add_insp_grid("色散偏角", [
			["-30°", -30.0], ["-15°", -15.0], ["0°", 0.0], ["+15°", 15.0], ["+30°", 30.0],
		], float(sandbox_insp_info.get("offset", 0.0)), id, "offset", 3)

	# Playtest permission lock mode for all optical elements (and optional for others)
	if not (skind in ["emitter", "receiver", "wall"]):
		_add_insp_grid("试玩权限（青=便携 / 金=固定 / 红=锁死）", [
			["便携可搬", "free"], ["固定可调", "fixed"], ["完全锁定", "locked"],
		], String(sandbox_insp_info.get("lock_mode", "free")), id, "lock_mode", 3)

	var sep := HSeparator.new()
	sandbox_insp_body.add_child(sep)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	sandbox_insp_body.add_child(act_row)
	var dup_b := _btn("复制一个", func() -> void:
		ui_clicked.emit()
		sandbox_duplicate_requested.emit(id)
	, false)
	dup_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_row.add_child(dup_b)

	var del_b := _btn("删除 (X)", func() -> void:
		ui_clicked.emit()
		sandbox_delete_requested.emit(id)
	, false)
	del_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_row.add_child(del_b)


func open_coop_panel() -> void:
	return_to_title = false
	menu_open = true
	hud.hide()
	title_panel.hide()
	menu_panel.hide()
	level_panel.hide()
	settings_panel.hide()
	manual_panel.hide()
	finish_panel.hide()
	reset_confirm_panel.hide()
	_fade_in_panel(coop_panel)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(world_player):
		world_player.set_panel_open(true)


func set_coop_status(_active: bool, _is_host: bool, txt: String, lan_ip: String) -> void:
	if is_instance_valid(coop_status_lbl):
		coop_status_lbl.text = "联机状态：%s" % txt
	if is_instance_valid(coop_ip_lbl):
		coop_ip_lbl.text = "本机局域网 IP：%s   |   端口：24567（同机双开测试直接填 127.0.0.1）" % lan_ip


func _build_coop_panel() -> void:
	canvas.add_child(coop_panel)
	coop_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	coop_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	coop_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	coop_panel.custom_minimum_size = Vector2(560, 0)
	coop_panel.add_theme_stylebox_override("panel", _plate(Color("#0c1c1af7"), CYAN, 28, 16, 2, 16))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	coop_panel.add_child(col)

	var tag := Label.new()
	tag.text = "SECTOR Ω   /   2-PLAYER LAN CO-OP"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", CYAN)
	col.add_child(tag)

	var ttl := Label.new()
	ttl.text = "双人联机协同大厅"
	ttl.add_theme_font_size_override("font_size", 26)
	ttl.add_theme_color_override("font_color", PAPER)
	col.add_child(ttl)

	coop_status_lbl.text = "联机状态：单人模式（未联机）"
	coop_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coop_status_lbl.add_theme_font_size_override("font_size", 14)
	coop_status_lbl.add_theme_color_override("font_color", MINT)
	col.add_child(coop_status_lbl)

	coop_ip_lbl.text = "本机局域网 IP：127.0.0.1   |   端口：24567"
	coop_ip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coop_ip_lbl.add_theme_font_size_override("font_size", 13)
	coop_ip_lbl.add_theme_color_override("font_color", MUTED)
	col.add_child(coop_ip_lbl)

	var host_row := HBoxContainer.new()
	host_row.add_theme_constant_override("separation", 10)
	col.add_child(host_row)
	var host_b := _btn("创建双人房间 (Host)", func() -> void:
		ui_clicked.emit()
		coop_host_requested.emit(24567)
	, true)
	host_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host_row.add_child(host_b)

	var disc_b := _btn("断开联机", func() -> void:
		ui_clicked.emit()
		coop_disconnect_requested.emit()
	, false)
	host_row.add_child(disc_b)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	col.add_child(join_row)
	coop_ip_edit.text = "127.0.0.1"
	coop_ip_edit.placeholder_text = "输入房主 IP（同机测试填 127.0.0.1）"
	coop_ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_row.add_child(coop_ip_edit)
	var join_b := _btn("加入房间 (Join)", func() -> void:
		ui_clicked.emit()
		coop_join_requested.emit(coop_ip_edit.text, 24567)
	, false)
	join_row.add_child(join_b)

	var sep_c := HSeparator.new()
	col.add_child(sep_c)

	var skin_lbl := Label.new()
	skin_lbl.text = "联机研究员皮肤（实时同步给搭档）"
	skin_lbl.add_theme_font_size_override("font_size", 13)
	skin_lbl.add_theme_color_override("font_color", CYAN)
	col.add_child(skin_lbl)

	var skins := [
		["amber", "琥珀金"],
		["cyan", "青光"],
		["crimson", "绯红"],
		["emerald", "翡翠"],
		["prism", "七彩虹光"],
		["puppy", "🐶 小狗研究员"],
		["kitty", "🐱 猫猫研究员"],
	]
	var skin_grid := GridContainer.new()
	skin_grid.columns = 4
	skin_grid.add_theme_constant_override("h_separation", 6)
	skin_grid.add_theme_constant_override("v_separation", 6)
	col.add_child(skin_grid)
	for sk in skins:
		var sid: String = sk[0]
		var sb := _btn(String(sk[1]), func() -> void:
			ui_clicked.emit()
			coop_skin_selected.emit(sid)
		, sid == "puppy" or sid == "kitty")
		sb.add_theme_font_size_override("font_size", 13)
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		skin_grid.add_child(sb)

	var emote_lbl := Label.new()
	emote_lbl.text = "互动快捷键：[G] 挥手  |  [Y] 点赞庆祝  |  [N] 思考  |  [J] 隔窗击掌共振  |  [T] 定位标  |  [Ctrl/C] 蹲起"
	emote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	emote_lbl.add_theme_font_size_override("font_size", 12)
	emote_lbl.add_theme_color_override("font_color", MINT)
	col.add_child(emote_lbl)

	var sep_c2 := HSeparator.new()
	col.add_child(sep_c2)

	var ch_lbl := Label.new()
	ch_lbl.text = "SECTOR Ω 专属隔窗双人协同测试室（联机后房主选关自动同步给搭档，也可在任意 48 关与沙盒中联机！）"
	ch_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ch_lbl.add_theme_font_size_override("font_size", 13)
	ch_lbl.add_theme_color_override("font_color", GOLD)
	col.add_child(ch_lbl)

	var coop_titles: Array[String] = preload("res://scripts/chambers/chambers_coop.gd").COOP_TITLES
	var coop_sc := ScrollContainer.new()
	coop_sc.custom_minimum_size = Vector2(0, 175)
	coop_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(coop_sc)
	var coop_grid := GridContainer.new()
	coop_grid.columns = 3
	coop_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coop_grid.add_theme_constant_override("h_separation", 8)
	coop_grid.add_theme_constant_override("v_separation", 8)
	coop_sc.add_child(coop_grid)
	for ci in coop_titles.size():
		var idx := ci
		var full_t: String = coop_titles[ci]
		var short_t: String = full_t.split(" (")[0]
		var b := _btn(short_t, func() -> void:
			ui_clicked.emit()
			_close_menu()
			coop_chamber_selected.emit(idx)
		, false)
		b.tooltip_text = full_t
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 13)
		coop_grid.add_child(b)

	col.add_child(_btn("返回    Esc", func() -> void:
		ui_clicked.emit()
		_close_menu()
	, false))

	coop_panel.hide()
	leaderboard_panel.hide()
	local_levels_panel.hide()


func open_leaderboard_panel(summary: Dictionary, board: Dictionary, profile: Dictionary) -> void:
	return_to_title = false
	menu_open = true
	hud.hide()
	menu_panel.hide()
	level_panel.hide()
	settings_panel.hide()
	manual_panel.hide()
	coop_panel.hide()
	local_levels_panel.hide()
	reset_confirm_panel.hide()
	finish_panel.hide()
	lb_current_idx = int(summary.get("selected_idx", 16))
	lb_summary_lbl.text = "实验室档案：已通关 %d / %d 间测试室  |  自由工坊极简大师勋章：%d / 7" % [
		int(summary.get("cleared", 0)),
		int(summary.get("total", 48)),
		int(summary.get("masters", 0)),
	]
	lb_mode_lbl.text = String(profile.get("mode_label", ""))
	lb_name_edit.text = String(profile.get("name", ""))
	lb_api_edit.text = String(profile.get("api_url", ""))
	_rebuild_lb_tabs(summary.get("workshops", []))
	update_leaderboard_board(board)
	_fade_in_panel(leaderboard_panel)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(world_player):
		world_player.set_panel_open(true)


func _rebuild_lb_tabs(workshops: Array) -> void:
	for ch in lb_tabs_box.get_children():
		ch.queue_free()
	for w in workshops:
		if not (w is Dictionary):
			continue
		var widx: int = int(w.get("idx", 16))
		var lbl: String = String(w.get("short", ""))
		var best_u: int = int(w.get("best", 0))
		var par_u: int = int(w.get("par", 0))
		var suffix := " ★%d" % best_u if best_u > 0 else " (%d)" % par_u
		var b := _btn(lbl + suffix, func() -> void:
			ui_clicked.emit()
			lb_current_idx = widx
			leaderboard_chamber_selected.emit(widx)
		, widx == lb_current_idx)
		b.add_theme_font_size_override("font_size", 12)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb_tabs_box.add_child(b)


func update_leaderboard_board(board: Dictionary) -> void:
	for ch in lb_rows_box.get_children():
		ch.queue_free()
	var par_u: int = int(board.get("par", 0))
	var wb: int = int(board.get("world_best", par_u))
	var tot: int = int(board.get("total_players", 0))
	var self_rank: int = int(board.get("self_rank", 0))
	var rank_str := "#%d" % self_rank if self_rank > 0 else "未上榜"
	lb_meta_lbl.text = "参考解法：%d 件  |  全服最佳：%d 件  |  已收录：%d 人  |  我的排名：%s" % [par_u, wb, tot, rank_str]

	var top: Array = board.get("top", [])
	if top.is_empty():
		var empty := Label.new()
		empty.text = "本工坊尚无纪录。通关后自动记录并上传您的最少件解法！"
		empty.add_theme_font_size_override("font_size", 14)
		empty.add_theme_color_override("font_color", MUTED)
		lb_rows_box.add_child(empty)
		return

	for i in top.size():
		var row: Dictionary = top[i]
		var is_self := bool(row.get("is_self", false))
		var used_u: int = int(row.get("used", 0))
		var pname: String = String(row.get("name", "匿名研究员"))
		var code_s: String = String(row.get("code", ""))
		var medal := "👑" if i == 0 else ("🥈" if i == 1 else ("🥉" if i == 2 else "#%d" % (i + 1)))
		var master_tag := " ★极简大师" if (par_u > 0 and used_u < par_u) else ""

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _plate(Color("#193430") if is_self else Color("#10211f"), GOLD if is_self else EDGE, 8, 8))
		card.add_child(hbox)

		var rk := Label.new()
		rk.text = medal
		rk.custom_minimum_size = Vector2(44, 0)
		rk.add_theme_font_size_override("font_size", 14)
		rk.add_theme_color_override("font_color", GOLD if i < 3 else MUTED)
		hbox.add_child(rk)

		var nm := Label.new()
		nm.text = pname + (" (我)" if is_self else "")
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_font_size_override("font_size", 14)
		nm.add_theme_color_override("font_color", CYAN if is_self else PAPER)
		hbox.add_child(nm)

		var cnt := Label.new()
		cnt.text = "%d 件%s" % [used_u, master_tag]
		cnt.add_theme_font_size_override("font_size", 14)
		cnt.add_theme_color_override("font_color", MINT if used_u < par_u else GOLD)
		hbox.add_child(cnt)

		if not code_s.is_empty():
			var load_b := _btn("载入解法", func() -> void:
				ui_clicked.emit()
				_close_menu()
				leaderboard_load_code_requested.emit(code_s)
			, false)
			load_b.add_theme_font_size_override("font_size", 12)
			hbox.add_child(load_b)

		lb_rows_box.add_child(card)


func _build_leaderboard_panel() -> void:
	canvas.add_child(leaderboard_panel)
	leaderboard_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	leaderboard_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	leaderboard_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	leaderboard_panel.custom_minimum_size = Vector2(780, 560)
	leaderboard_panel.add_theme_stylebox_override("panel", _plate(Color("#0c1c1af8"), GOLD, 24, 16, 2, 18))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	leaderboard_panel.add_child(col)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	col.add_child(top_bar)

	var title := Label.new()
	title.text = "★ 全服最少件解法排行榜 & 极简大师荣誉展柜"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", GOLD)
	top_bar.add_child(title)

	top_bar.add_child(_btn("关闭 (Esc)", func() -> void:
		ui_clicked.emit()
		_close_menu()
	, false))

	lb_summary_lbl.add_theme_font_size_override("font_size", 14)
	lb_summary_lbl.add_theme_color_override("font_color", PAPER)
	col.add_child(lb_summary_lbl)

	lb_mode_lbl.add_theme_font_size_override("font_size", 12)
	lb_mode_lbl.add_theme_color_override("font_color", CYAN)
	col.add_child(lb_mode_lbl)

	var prof_row := HBoxContainer.new()
	prof_row.add_theme_constant_override("separation", 8)
	col.add_child(prof_row)

	var nl := Label.new()
	nl.text = "昵称："
	nl.add_theme_font_size_override("font_size", 13)
	nl.add_theme_color_override("font_color", MUTED)
	prof_row.add_child(nl)

	lb_name_edit.custom_minimum_size = Vector2(160, 0)
	lb_name_edit.placeholder_text = "输入研究员昵称"
	prof_row.add_child(lb_name_edit)

	var al := Label.new()
	al.text = "全服 API："
	al.add_theme_font_size_override("font_size", 13)
	al.add_theme_color_override("font_color", MUTED)
	prof_row.add_child(al)

	lb_api_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_api_edit.placeholder_text = "可选：https://你的榜单Worker地址（留空则用 Bilitoy SDK / 本地缓存）"
	prof_row.add_child(lb_api_edit)

	prof_row.add_child(_btn("保存配置", func() -> void:
		ui_clicked.emit()
		leaderboard_profile_changed.emit(lb_name_edit.text, lb_api_edit.text)
	, false))

	lb_tabs_box.add_theme_constant_override("separation", 5)
	col.add_child(lb_tabs_box)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	col.add_child(act_row)

	lb_meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_meta_lbl.add_theme_font_size_override("font_size", 14)
	lb_meta_lbl.add_theme_color_override("font_color", MINT)
	act_row.add_child(lb_meta_lbl)

	act_row.add_child(_btn("刷新榜单", func() -> void:
		ui_clicked.emit()
		leaderboard_refresh_requested.emit(lb_current_idx)
	, false))

	act_row.add_child(_btn("上传我的最佳", func() -> void:
		ui_clicked.emit()
		leaderboard_submit_requested.emit(lb_current_idx)
	, true))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 290)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)

	lb_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_rows_box.add_theme_constant_override("separation", 6)
	scroll.add_child(lb_rows_box)

	leaderboard_panel.hide()


func _build_reset_confirm_panel() -> void:
	canvas.add_child(reset_confirm_panel)
	reset_confirm_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reset_confirm_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	reset_confirm_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	reset_confirm_panel.custom_minimum_size = Vector2(460, 0)
	reset_confirm_panel.add_theme_stylebox_override("panel", _plate(Color("#0d1c1af7"), GOLD, 28, 16, 2, 16))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	reset_confirm_panel.add_child(col)

	var tag := Label.new()
	tag.text = "CONFIRM RESET   /   重置确认"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", GOLD)
	col.add_child(tag)

	var ttl := Label.new()
	ttl.text = "确定要重置当前测试室吗？"
	ttl.add_theme_font_size_override("font_size", 24)
	ttl.add_theme_color_override("font_color", PAPER)
	col.add_child(ttl)

	var desc := Label.new()
	desc.text = "当前房间内所有元件的角度与摆放位置将恢复为初始状态。\n（如果只是误触，可直接按 Ctrl + Z 撤回上一步操作）"
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", MUTED)
	col.add_child(desc)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)

	var ok_btn := _btn("确认重置  (Enter / R)", func() -> void:
		ui_clicked.emit()
		_close_menu()
		chamber_reset_requested.emit()
	, true)
	ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ok_btn)

	var cancel_btn := _btn("取消  (Esc)", func() -> void:
		ui_clicked.emit()
		_close_menu()
	, false)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(cancel_btn)

	reset_confirm_panel.hide()


func _build_finish_panel() -> void:
	canvas.add_child(finish_panel)
	finish_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	finish_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	finish_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	finish_panel.add_theme_stylebox_override("panel", _plate(Color("#132422fa"), GOLD, 28, 16, 2, 18))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	finish_panel.add_child(col)

	finish_title.add_theme_font_size_override("font_size", 28)
	finish_title.add_theme_color_override("font_color", PAPER)
	col.add_child(finish_title)

	finish_sub.custom_minimum_size = Vector2(440, 0)
	finish_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	finish_sub.add_theme_font_size_override("font_size", 16)
	finish_sub.add_theme_color_override("font_color", MUTED)
	col.add_child(finish_sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)

	finish_next_btn = _btn("重玩 01 号测试室", func() -> void:
		ui_clicked.emit()
		chamber_selected.emit(0)
	, true)
	row.add_child(finish_next_btn)

	row.add_child(_btn("返回主菜单", func() -> void:
		ui_clicked.emit()
		show_title_screen(true)
	, false))
	finish_panel.hide()


func _btn(label: String, callback: Callable, primary: bool) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 16)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", _plate(GOLD if primary else Color("#142724"), GOLD if primary else EDGE, 11, 8, 1, 2))
	b.add_theme_stylebox_override("hover", _plate(PAPER if primary else Color("#233f3a"), PAPER if primary else MINT, 11, 8, 1, 4))
	b.add_theme_stylebox_override("pressed", _plate(GOLD.darkened(0.18) if primary else INK, GOLD, 11, 8, 1, 0))
	for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(k, INK if primary else PAPER)
	b.pressed.connect(callback)
	return b


func _plate(fill: Color, edge: Color, pad: int, radius := 10, border_w := 1, shadow := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	if shadow > 0:
		s.shadow_size = shadow
		s.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
		s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


func _fade_in_panel(p: Control) -> void:
	p.modulate.a = 0.0
	p.show()
	var tw := create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _build_transition_overlays() -> void:
	fade_rect.color = Color(0.02, 0.035, 0.04, 1.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.modulate.a = 0.0
	fade_rect.hide()
	canvas.add_child(fade_rect)

	chapter_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chapter_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	chapter_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	chapter_card.offset_top = 86
	chapter_card.custom_minimum_size = Vector2(460, 0)
	chapter_card.add_theme_stylebox_override("panel", _plate(Color("#0a1716e8"), GOLD, 20, 14, 2, 14))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	chapter_card.add_child(box)

	chapter_card_act.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter_card_act.add_theme_font_size_override("font_size", 13)
	chapter_card_act.add_theme_color_override("font_color", GOLD)
	chapter_card_act.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(chapter_card_act)

	chapter_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter_card_title.add_theme_font_size_override("font_size", 26)
	chapter_card_title.add_theme_color_override("font_color", PAPER)
	chapter_card_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(chapter_card_title)

	chapter_card_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter_card_sub.add_theme_font_size_override("font_size", 13)
	chapter_card_sub.add_theme_color_override("font_color", MINT)
	chapter_card_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(chapter_card_sub)

	chapter_card.hide()
	canvas.add_child(chapter_card)


func play_chamber_transition(chamber_idx: int) -> void:
	# Smooth 0.32s black curtain fade-in
	fade_rect.modulate.a = 0.92
	fade_rect.show()
	var ftw := create_tween()
	ftw.tween_property(fade_rect, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ftw.tween_callback(fade_rect.hide)

	# Cinematic Chapter Title Card on the opening chamber of each of the 5 Acts!
	for ci in CHAPTERS.size():
		if int(CHAPTERS[ci]["start"]) == chamber_idx:
			var ch: Dictionary = CHAPTERS[ci]
			chapter_card_act.text = "CHAPTER %02d   ·   OPTICS LAB" % (ci + 1)
			chapter_card_title.text = String(ch["name"])
			chapter_card_sub.text = String(ch["desc"])
			if chapter_card_tween != null and chapter_card_tween.is_running():
				chapter_card_tween.kill()
			chapter_card.modulate.a = 0.0
			chapter_card.show()
			chapter_card_tween = create_tween()
			chapter_card_tween.tween_property(chapter_card, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			chapter_card_tween.tween_interval(2.2)
			chapter_card_tween.tween_property(chapter_card, "modulate:a", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			chapter_card_tween.tween_callback(chapter_card.hide)
			break


func open_local_levels_panel() -> void:
	menu_open = true
	hud.hide()
	menu_panel.hide()
	level_panel.hide()
	settings_panel.hide()
	manual_panel.hide()
	coop_panel.hide()
	local_levels_refresh_requested.emit()
	_fade_in_panel(local_levels_panel)
	if is_instance_valid(world_player):
		world_player.set_panel_open(true)


func set_local_levels_data(levels: Array[Dictionary], dir_path: String, cur_meta: Dictionary) -> void:
	if is_instance_valid(local_lvl_dir_lbl):
		local_lvl_dir_lbl.text = "本地目录：%s" % dir_path
	if is_instance_valid(local_lvl_id_edit):
		local_lvl_id_edit.text = String(cur_meta.get("id", "custom_level_01"))
	if is_instance_valid(local_lvl_title_edit):
		local_lvl_title_edit.text = String(cur_meta.get("title", "自定义光学测试室"))
	if is_instance_valid(local_lvl_note_edit):
		local_lvl_note_edit.text = String(cur_meta.get("principle_note", ""))
	if is_instance_valid(local_lvl_sol_edit):
		local_lvl_sol_edit.text = String(cur_meta.get("solution_text", ""))
	if is_instance_valid(local_lvl_status_lbl):
		var ver: bool = bool(cur_meta.get("verified", false))
		var scnt: int = int(cur_meta.get("sol_count", 0))
		if ver and scnt > 0:
			local_lvl_status_lbl.text = "✓ 已自动记录参考最优解（%d 个可调元件）· 导出 JSON 将自动写入 solution 字段" % scnt
			local_lvl_status_lbl.add_theme_color_override("font_color", MINT)
		else:
			local_lvl_status_lbl.text = "⚠ 尚未试玩通关（建议先按 F5 通关一次，通关后会自动记录参考最优解）"
			local_lvl_status_lbl.add_theme_color_override("font_color", GOLD)
	if not is_instance_valid(local_levels_list_box):
		return
	for ch in local_levels_list_box.get_children():
		ch.queue_free()
	if levels.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "目录中暂无本地关卡 .json 文件，可先在上方导出，或让 AI 直接写入 custom_levels/ 目录后点击刷新。"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 13)
		empty_lbl.add_theme_color_override("font_color", MUTED)
		local_levels_list_box.add_child(empty_lbl)
		return
	for lv in levels:
		var fpath: String = String(lv.get("path", ""))
		var lid: String = String(lv.get("id", ""))
		var ltitle: String = String(lv.get("title", lid))
		var ver: bool = bool(lv.get("verified", false))
		var icnt: int = int(lv.get("item_count", 0))
		var has_sol: bool = bool(lv.get("has_solution", false))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		local_levels_list_box.add_child(row)

		var info := Label.new()
		var badge := "✓ " if ver else ("◆ " if has_sol else "· ")
		info.text = "%s[%s]  %s  (%d件)" % [badge, lid, ltitle, icnt]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_font_size_override("font_size", 13)
		info.add_theme_color_override("font_color", MINT if ver else PAPER)
		row.add_child(info)

		var ed_b := _btn("✎ 编辑", func() -> void:
			ui_clicked.emit()
			local_levels_panel.hide()
			_close_menu()
			local_level_load_requested.emit(fpath, false)
		, false)
		ed_b.add_theme_font_size_override("font_size", 12)
		row.add_child(ed_b)

		var pl_b := _btn("▶ 试玩", func() -> void:
			ui_clicked.emit()
			local_levels_panel.hide()
			_close_menu()
			local_level_load_requested.emit(fpath, true)
		, true)
		pl_b.add_theme_font_size_override("font_size", 12)
		row.add_child(pl_b)


func _build_local_levels_panel() -> void:
	canvas.add_child(local_levels_panel)
	local_levels_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	local_levels_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	local_levels_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	local_levels_panel.custom_minimum_size = Vector2(680, 0)
	local_levels_panel.add_theme_stylebox_override("panel", _plate(Color("#0c1a18f7"), GOLD, 22, 16, 2, 14))

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	local_levels_panel.add_child(col)

	var hdr := Label.new()
	hdr.text = "LOCAL LEVELS  ·  本地关卡导出 / 导入 (OPTICS_LEVEL_v1 JSON)"
	hdr.add_theme_font_size_override("font_size", 15)
	hdr.add_theme_color_override("font_color", GOLD)
	col.add_child(hdr)

	local_lvl_dir_lbl.text = "本地目录：custom_levels/"
	local_lvl_dir_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	local_lvl_dir_lbl.add_theme_font_size_override("font_size", 12)
	local_lvl_dir_lbl.add_theme_color_override("font_color", CYAN)
	col.add_child(local_lvl_dir_lbl)

	var form := GridContainer.new()
	form.columns = 2
	form.add_theme_constant_override("h_separation", 8)
	form.add_theme_constant_override("v_separation", 6)
	col.add_child(form)

	var add_row := func(lbl_txt: String, edit: LineEdit, ph: String) -> void:
		var l := Label.new()
		l.text = lbl_txt
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", PAPER)
		form.add_child(l)
		edit.placeholder_text = ph
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		form.add_child(edit)

	add_row.call("关卡 ID（英文/下划线）", local_lvl_id_edit, "例如: lab_prism_01")
	add_row.call("关卡标题", local_lvl_title_edit, "例如: 棱镜三色折光")
	add_row.call("原理提示（可选）", local_lvl_note_edit, "玩家在关卡左上角看到的光学提示")
	add_row.call("参考解法说明（可选）", local_lvl_sol_edit, "例如: 镜子1转225° -> 滤色片选红")

	local_lvl_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	local_lvl_status_lbl.add_theme_font_size_override("font_size", 12)
	col.add_child(local_lvl_status_lbl)

	var save_b := _btn("💾 导出当前关卡为本地 JSON 文件（含 ID 与参考最优解）", func() -> void:
		ui_clicked.emit()
		local_level_save_requested.emit({
			"id": local_lvl_id_edit.text,
			"title": local_lvl_title_edit.text,
			"principle_note": local_lvl_note_edit.text,
			"solution_text": local_lvl_sol_edit.text,
		})
	, true)
	col.add_child(save_b)

	col.add_child(HSeparator.new())

	var list_hdr := HBoxContainer.new()
	col.add_child(list_hdr)
	var list_lbl := Label.new()
	list_lbl.text = "已扫描到的本地关卡列表（支持直接编辑或一键真实试玩）"
	list_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_lbl.add_theme_font_size_override("font_size", 13)
	list_lbl.add_theme_color_override("font_color", GOLD)
	list_hdr.add_child(list_lbl)
	var ref_b := _btn("↻ 刷新列表", func() -> void:
		ui_clicked.emit()
		local_levels_refresh_requested.emit()
	, false)
	ref_b.add_theme_font_size_override("font_size", 12)
	list_hdr.add_child(ref_b)

	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 180)
	col.add_child(sc)
	local_levels_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	local_levels_list_box.add_theme_constant_override("separation", 6)
	sc.add_child(local_levels_list_box)

	var close_b := _btn("返回    Esc", func() -> void:
		ui_clicked.emit()
		local_levels_panel.hide()
		_close_menu()
	, false)
	col.add_child(close_b)

	local_levels_panel.hide()


func _reset_touch_state() -> void:
	_joy_touch_id = -1
	_look_touch_id = -1
	if is_instance_valid(touch_joy_knob):
		touch_joy_knob.position = Vector2(66, 66)
	if is_instance_valid(world_player):
		world_player.mobile_move_vec = Vector2.ZERO


func set_touch_controls_enabled(enabled: bool) -> void:
	_touch_active = enabled
	touch_layer.visible = enabled
	if not enabled:
		_reset_touch_state()
	_sync_touch_mode_layout()


func set_touch_next_visible(show_next: bool) -> void:
	if is_instance_valid(touch_next_btn):
		touch_next_btn.visible = show_next


func set_touch_fine_active(active: bool) -> void:
	var lbl := "精调：开 ✓" if active else "精调：关"
	var st_norm := _plate(Color("#e6b979e6") if active else Color("#102422dc"), GOLD if active else CYAN, 10, 14, 2, 4)
	for b in [touch_fine_fps_btn, touch_fine_td_btn]:
		if is_instance_valid(b):
			b.text = lbl
			b.add_theme_stylebox_override("normal", st_norm)
			for k in ["font_color", "font_hover_color", "font_pressed_color"]:
				b.add_theme_color_override(k, INK if active else PAPER)


func _sync_touch_mode_layout() -> void:
	if not is_instance_valid(touch_layer):
		return
	touch_joy_base.visible = not top_down_active
	touch_fps_pad.visible = not top_down_active
	touch_td_pad.visible = top_down_active
	if is_instance_valid(touch_topdown_btn):
		touch_topdown_btn.text = "第一人称" if top_down_active else "俯视蓝图"


func _make_touch_btn(txt: String, act: String, primary: bool = false, min_sz: Vector2 = Vector2(116, 60)) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_stylebox_override("normal", _plate(Color("#e6b979e6") if primary else Color("#102422dc"), GOLD if primary else CYAN, 10, 14, 2, 4))
	b.add_theme_stylebox_override("pressed", _plate(PAPER if primary else Color("#244c46f0"), GOLD, 10, 14, 2, 0))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, INK if primary else PAPER)
	b.pressed.connect(func() -> void:
		ui_clicked.emit()
		if act == "menu":
			_open_menu()
		else:
			touch_action_pressed.emit(act)
	)
	return b


func _build_touch_controls() -> void:
	hud.add_child(touch_layer)
	touch_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE

	touch_joy_base.custom_minimum_size = Vector2(220, 220)
	touch_joy_base.size = Vector2(220, 220)
	touch_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	touch_joy_base.offset_left = 24
	touch_joy_base.offset_bottom = -20
	touch_joy_base.offset_top = -240
	touch_joy_base.offset_right = 244
	touch_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_joy_base.add_theme_stylebox_override("panel", _plate(Color(0.06, 0.14, 0.14, 0.44), Color(0.40, 0.90, 1.0, 0.72), 0, 110, 2, 0))
	touch_layer.add_child(touch_joy_base)

	touch_joy_knob.size = Vector2(88, 88)
	touch_joy_knob.position = Vector2(66, 66)
	touch_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_joy_knob.add_theme_stylebox_override("panel", _plate(Color(0.90, 0.72, 0.47, 0.86), PAPER, 0, 44, 2, 4))
	touch_joy_base.add_child(touch_joy_knob)

	# Top-Center mobile quick bar (well clear of Bilibili App top-right capsule buttons!)
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_bar.offset_left = -220
	top_bar.offset_right = 220
	top_bar.offset_top = 12
	top_bar.offset_bottom = 72
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_theme_constant_override("separation", 10)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_layer.add_child(top_bar)

	touch_topdown_btn = _make_touch_btn("俯视蓝图", "topdown", true, Vector2(134, 58))
	top_bar.add_child(touch_topdown_btn)
	top_bar.add_child(_make_touch_btn("重置", "reset", false, Vector2(96, 58)))
	top_bar.add_child(_make_touch_btn("菜单", "menu", false, Vector2(96, 58)))

	# Quick Next-Chamber button (auto-shown once chamber is solved — no need to switch to FPS & walk through door!)
	touch_next_btn = _make_touch_btn("▶ 进入下一关", "next", true, Vector2(210, 62))
	touch_next_btn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	touch_next_btn.offset_left = -105
	touch_next_btn.offset_right = 105
	touch_next_btn.offset_top = 80
	touch_next_btn.offset_bottom = 142
	touch_next_btn.add_theme_font_size_override("font_size", 20)
	touch_next_btn.add_theme_stylebox_override("normal", _plate(Color("#45e082f0"), Color("#d6ffe6"), 10, 14, 2, 6))
	touch_next_btn.hide()
	touch_layer.add_child(touch_next_btn)

	touch_fps_pad.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	touch_fps_pad.offset_right = -20
	touch_fps_pad.offset_bottom = -20
	touch_fps_pad.offset_left = -286
	touch_fps_pad.offset_top = -236
	touch_fps_pad.alignment = BoxContainer.ALIGNMENT_END
	touch_fps_pad.add_theme_constant_override("separation", 10)
	touch_fps_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_layer.add_child(touch_fps_pad)

	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_END
	row1.add_theme_constant_override("separation", 10)
	row1.add_child(_make_touch_btn("搬运 G", "carry", false, Vector2(116, 60)))
	row1.add_child(_make_touch_btn("切换 F", "cycle", false, Vector2(116, 60)))
	touch_fps_pad.add_child(row1)

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_END
	row2.add_theme_constant_override("separation", 10)
	row2.add_child(_make_touch_btn("反转 Q", "reverse", false, Vector2(116, 66)))
	row2.add_child(_make_touch_btn("操作 E", "interact", true, Vector2(130, 66)))
	touch_fps_pad.add_child(row2)

	var row3 := HBoxContainer.new()
	row3.alignment = BoxContainer.ALIGNMENT_END
	row3.add_theme_constant_override("separation", 10)
	touch_fine_fps_btn = _make_touch_btn("精调：关", "fine", false, Vector2(116, 58))
	row3.add_child(touch_fine_fps_btn)
	row3.add_child(_make_touch_btn("收起 X", "stow", false, Vector2(102, 58)))
	row3.add_child(_make_touch_btn("跳跃", "jump", false, Vector2(96, 58)))
	touch_fps_pad.add_child(row3)

	touch_td_pad.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	touch_td_pad.offset_bottom = -16
	touch_td_pad.offset_top = -84
	touch_td_pad.alignment = BoxContainer.ALIGNMENT_CENTER
	touch_td_pad.add_theme_constant_override("separation", 10)
	touch_td_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_layer.add_child(touch_td_pad)
	touch_td_pad.add_child(_make_touch_btn("↺ 左转", "reverse", false, Vector2(118, 64)))
	touch_td_pad.add_child(_make_touch_btn("↻ 右转", "interact", true, Vector2(118, 64)))
	touch_fine_td_btn = _make_touch_btn("精调：关", "fine", false, Vector2(118, 64))
	touch_td_pad.add_child(touch_fine_td_btn)
	touch_td_pad.add_child(_make_touch_btn("切换 F", "cycle", false, Vector2(112, 64)))
	touch_td_pad.add_child(_make_touch_btn("收起 X", "stow", false, Vector2(112, 64)))

	touch_layer.hide()


func _unhandled_input(event: InputEvent) -> void:
	if not _touch_active or menu_open or title_open or top_down_active:
		return
	var vp_w := get_viewport().get_visible_rect().size.x
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			if ev.position.x < vp_w * 0.44 and _joy_touch_id == -1:
				_joy_touch_id = ev.index
				_joy_origin = touch_joy_base.get_global_rect().get_center()
				_update_touch_joystick(ev.position)
				get_viewport().set_input_as_handled()
			elif ev.position.x >= vp_w * 0.44 and _look_touch_id == -1:
				_look_touch_id = ev.index
				_look_last_pos = ev.position
				get_viewport().set_input_as_handled()
		else:
			if ev.index == _joy_touch_id:
				_joy_touch_id = -1
				touch_joy_knob.position = Vector2(66, 66)
				if is_instance_valid(world_player):
					world_player.mobile_move_vec = Vector2.ZERO
			elif ev.index == _look_touch_id:
				_look_touch_id = -1
	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		if ev.index == _joy_touch_id:
			_update_touch_joystick(ev.position)
			get_viewport().set_input_as_handled()
		elif ev.index == _look_touch_id:
			var rel := ev.position - _look_last_pos
			_look_last_pos = ev.position
			if rel.length() <= 130.0 and is_instance_valid(world_player):
				world_player.apply_look_delta(rel)
			get_viewport().set_input_as_handled()


func _update_touch_joystick(pos: Vector2) -> void:
	var delta := pos - _joy_origin
	if delta.length() > JOY_RADIUS:
		delta = delta.normalized() * JOY_RADIUS
	touch_joy_knob.position = Vector2(66, 66) + delta
	if is_instance_valid(world_player):
		world_player.mobile_move_vec = delta / JOY_RADIUS
