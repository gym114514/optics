extends "res://scripts/dlc_optics_chamber.gd"
## Independent two-shift puzzle, using the workshop's surfaces, optics and beam renderer.

const PIECES := ["A", "B", "M"]
const RACK := [Vector2(-4.5, 4.5), Vector2(2.5, 4.5), Vector2(4.5, 4.5)]
const COLOR_NAMES := ["无光", "红", "绿", "黄", "蓝", "品红", "青", "白"]
const AMBER := Color("#ffd47e")
const TEAL := Color("#56d4d6")

enum Shift { FIRST, SECOND, COMPLETE }
var shift := Shift.FIRST
var chosen := "A"
var changeover_piece := ""
var original_angle := 0.0
var sockets: Array[Vector2] = []
var pressed_piece := ""

func _ready() -> void:
	get_window().title = "光路实验室 · 换班"
	player.set_panel_open(true)
	player.hide()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_init_materials()
	chamber_root = Node3D.new()
	add_child(chamber_root)
	beam_root = Node3D.new()
	add_child(beam_root)
	_build_beam_pool()
	top_down_mode = true
	_build_room_shell(16, 12, 3.8, -4.5, "↔")
	top_camera = Camera3D.new()
	top_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	top_camera.rotation_degrees = Vector3(-90, 0, 0)
	top_camera.position = Vector3(0, 16, 0)
	add_child(top_camera)
	top_camera.current = true
	get_viewport().size_changed.connect(_fit_board)
	_fit_board()

	_add_emitter(Vector3(0, OPTIC_Y, -5), Vector3.BACK, 0.018, 0, Vector3(1, 0, 0))
	_add_emitter(Vector3(0, OPTIC_Y, 5), Vector3.FORWARD, 0.018, 0, Vector3(0, 0, 1))
	_add_emitter(Vector3(-7, OPTIC_Y, -3), Vector3.RIGHT, 0.018, 0, Vector3(0, 1, 0))
	_add_sb_receiver("left", Vector3(-6, OPTIC_Y, 0), 90, "yellow")
	_add_sb_receiver("right", Vector3(6, OPTIC_Y, 0), 270, "cyan")
	for x in [-3, 0, 3]:
		for z in [-3, 0, 3]:
			sockets.append(Vector2(x, z))
			var marker := TorusMesh.new()
			marker.inner_radius = 0.34
			marker.outer_radius = 0.38
			var ring := MeshInstance3D.new()
			ring.mesh = marker
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.albedo_color = Color("#81ada6")
			ring.material_override = mat
			ring.position = Vector3(x, 0.025, z)
			chamber_root.add_child(ring)
	for i in PIECES.size():
		var id: String = PIECES[i]
		var start: Vector2 = RACK[i]
		_add_portable_stand(id, "mirror" if id == "M" else "splitter", Vector3(start.x, OPTIC_Y, start.y), 0)
		var tag := Label3D.new()
		tag.text = id
		tag.font_size = 40
		tag.pixel_size = 0.008
		tag.outline_size = 6
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		chamber_root.add_child(tag)
		controls[id]["tag"] = tag
	%Handoff.pressed.connect(_handoff)
	%UndoHandoff.pressed.connect(_undo_handoff)
	%Reset.pressed.connect(_restart)
	_restart()

func _fit_board() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	top_camera.size = maxf(14.8, 17.4 * viewport_size.y / maxf(viewport_size.x, 1))

func _physics_process(_delta: float) -> void:
	if trace_dirty or retrace_frames > 0:
		_retrace()
		trace_dirty = false
		retrace_frames = maxi(0, retrace_frames - 1)
		if shift == Shift.SECOND and all_receivers_satisfied:
			shift = Shift.COMPLETE
		_update_challenge_hud()

func _goals(swapped: bool) -> void:
	for id in ["left", "right"]:
		controls[id]["rec_mode"] = "yellow" if ((id == "left") != swapped) else "cyan"
		_apply_sb_receiver_visual(controls[id])
	all_receivers_satisfied = false
	last_hit_receivers.clear()
	trace_dirty = true

func _restart() -> void:
	shift = Shift.FIRST
	changeover_piece = ""
	pressed_piece = ""
	chosen = "A"
	for i in PIECES.size():
		var id: String = PIECES[i]
		var start: Vector2 = RACK[i]
		controls[id]["node"].position = Vector3(start.x, OPTIC_Y, start.y)
		_set_angle(id, 0)
	_goals(false)
	_update_challenge_hud()

func _handoff() -> void:
	if shift != Shift.FIRST or trace_dirty or not all_receivers_satisfied:
		return
	changeover_piece = chosen
	original_angle = controls[chosen]["angle"]
	pressed_piece = ""
	shift = Shift.SECOND
	_goals(true)
	_update_challenge_hud()

func _undo_handoff() -> void:
	if shift != Shift.SECOND:
		return
	_set_angle(changeover_piece, original_angle)
	changeover_piece = ""
	shift = Shift.FIRST
	_goals(false)
	_update_challenge_hud()

func _choose(id: String) -> void:
	if shift == Shift.FIRST:
		chosen = id
		_update_challenge_hud()

func _place(id: String, socket: Vector2) -> void:
	if shift != Shift.FIRST or not sockets.has(socket):
		return
	var pos := Vector3(socket.x, OPTIC_Y, socket.y)
	for other in PIECES:
		if other != id and controls[other]["node"].position.is_equal_approx(pos):
			return
	controls[id]["node"].position = pos
	trace_dirty = true
	_update_challenge_hud()

func _set_angle(id: String, degrees: float) -> void:
	var angle := fposmod(degrees, 360.0)
	controls[id]["angle"] = angle
	controls[id]["node"].rotation_degrees.y = angle
	trace_dirty = true

func _turn(step: int) -> void:
	if shift == Shift.COMPLETE or (shift == Shift.SECOND and chosen != changeover_piece):
		return
	_set_angle(chosen, float(controls[chosen]["angle"]) + step * 22.5)
	_update_challenge_hud()

func _near_piece(point: Vector2) -> String:
	for id in PIECES:
		var pos: Vector3 = controls[id]["node"].position
		if point.distance_to(Vector2(pos.x, pos.z)) < 0.65:
			return id
	return ""

func _place_near(point: Vector2) -> void:
	for socket in sockets:
		if point.distance_to(socket) < 0.75:
			_place(chosen, socket)
			return

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1: _choose("A")
			KEY_2: _choose("B")
			KEY_3: _choose("M")
			KEY_Q: _turn(-1)
			KEY_E: _turn(1)
			KEY_ENTER, KEY_KP_ENTER: _handoff()
			_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var origin := top_camera.project_ray_origin(event.position)
		var ray := top_camera.project_ray_normal(event.position)
		var pos := origin + ray * ((OPTIC_Y - origin.y) / ray.y)
		var point := Vector2(pos.x, pos.z)
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				pressed_piece = _near_piece(point)
				if not pressed_piece.is_empty():
					_choose(pressed_piece)
				else:
					_place_near(point)
			elif not pressed_piece.is_empty():
				_place_near(point)
				pressed_piece = ""
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_turn(1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1)

func _update_challenge_hud() -> void:
	for id in PIECES:
		var optic: Dictionary = controls[id]
		var tint := AMBER if id == chosen else TEAL
		optic["ring_mat"].albedo_color = tint
		optic["ring_mat"].emission = tint
		optic["tag"].position = optic["node"].position + Vector3(0.48, 0.1, -0.40)
		optic["tag"].modulate = tint
	for id in ["left", "right"]:
		var label: Label = %LeftScreen if id == "left" else %RightScreen
		var report: Dictionary = last_hit_receivers.get(id, {})
		var spec: Vector3 = report.get("spectrum", Vector3.ZERO)
		var mask := int(spec.x > 0.1) + 2 * int(spec.y > 0.1) + 4 * int(spec.z > 0.1)
		var name_text := "左屏" if id == "left" else "右屏"
		var goal := "黄" if controls[id]["rec_mode"] == "yellow" else "青"
		label.text = "%s需%s　%s %.2f" % [name_text, goal, COLOR_NAMES[mask], float(report.get("intensity", 0.0))]
		label.modulate = Color("#86efb1") if report.get("satisfied", false) else Color.WHITE
	%Shift.text = ["首班布阵　左黄右青 → 次班左青右黄", "次班　仅可转动 " + changeover_piece, "两班交接完成"][shift]
	var kind := "单面反射镜" if chosen == "M" else "五五分光镜"
	%State.text = "%s · %s　%.1f°" % [chosen, kind, float(controls[chosen]["angle"])]
	%Help.text = "点光具，再点圆座放置｜Q/E 或滚轮转 22.5°｜两屏满足后选定交班镜" if shift == Shift.FIRST else "Q/E 或滚轮转镜｜要改选镜子，可撤回交班"
	if shift == Shift.COMPLETE:
		%Help.text = "两屏均已满足。点「重开」可以尝试另一种布局。"
	%Handoff.visible = shift == Shift.FIRST
	%Handoff.disabled = trace_dirty or not all_receivers_satisfied
	%Handoff.text = "用 %s 交班" % chosen
	%UndoHandoff.visible = shift == Shift.SECOND
