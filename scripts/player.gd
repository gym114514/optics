extends CharacterBody3D

signal target_changed(station_name: String)
signal station_used(target: SiteInteractable)
signal footstep()

const STANDING_HEIGHT := 1.80
const CROUCH_HEIGHT := 1.14
const WALK_SPEED := 3.0
const SPRINT_SPEED := 5.15
const JUMP_VELOCITY := 5.6
const LOOK_SENSITIVITY := 0.0023
const GRAVITY := 15.0

@onready var camera: Camera3D = $Camera3D
@onready var ray: RayCast3D = $Camera3D/InteractionRay
@onready var body_shape: CollisionShape3D = $BodyShape

var panel_open := false
var touch_controls_active := false
var mobile_move_vec := Vector2.ZERO
var _mobile_jump_queued := false
var crouched := false
var sprinting := false
var crouch_blend := 0.0
var base_fov := 75.0
var sensitivity_mult := 1.0
var head_bob_enabled := true
var bob_phase := 0.0
var bob_prev_sin := 0.0
var yaw_goal := 0.0
var pitch_goal := 0.0
var target: SiteInteractable
var stand_clearance := SphereShape3D.new()

var local_body_root: Node3D = null
var local_body_mesh: MeshInstance3D = null
var local_shoulder_mesh: MeshInstance3D = null
var local_visor_mesh: MeshInstance3D = null
var local_ring_mesh: MeshInstance3D = null
var local_body_mat: StandardMaterial3D = null
var local_visor_mat: StandardMaterial3D = null
var local_puppy_rig: Dictionary = {}
var local_puppy_anim: Dictionary = {}
var local_kitty_rig: Dictionary = {}
var local_kitty_anim: Dictionary = {}
var _tail_phase := 0.0
var current_skin := "amber"
var _prism_hue := 0.0
var _emote_kind := ""
var _emote_timer := 0.0

func _ready() -> void:
	pitch_goal = camera.rotation.x
	stand_clearance.radius = 0.265
	ray.add_exception(self)
	# Exclude visual layers 2 (body) & 8 (head) from FPS camera by default; when visible-self is enabled, Layer 2 (body) is shown while Layer 8 (head) stays hidden to prevent lens clipping!
	camera.cull_mask = camera.cull_mask & (~10)
	camera.position.z = -0.17
	_build_local_body_mesh()
	var is_mob := OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("android") or OS.has_feature("ios")
	if not is_mob:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_local_body_mesh() -> void:
	local_body_root = Node3D.new()
	local_body_root.name = "LocalPlayerBody"
	add_child(local_body_root)

	local_body_mat = StandardMaterial3D.new()
	local_body_mat.albedo_color = Color("#243336")
	local_body_mat.roughness = 0.44
	local_body_mat.metallic = 0.52

	local_body_mesh = MeshInstance3D.new()
	var caps := CapsuleMesh.new()
	caps.radius = 0.26
	caps.height = 1.44
	local_body_mesh.mesh = caps
	local_body_mesh.material_override = local_body_mat
	local_body_mesh.position = Vector3(0.0, 0.86, 0.0)
	local_body_mesh.layers = 2
	local_body_root.add_child(local_body_mesh)

	local_shoulder_mesh = MeshInstance3D.new()
	var sbox := BoxMesh.new()
	sbox.size = Vector3(0.64, 0.22, 0.28)
	local_shoulder_mesh.mesh = sbox
	local_shoulder_mesh.material_override = local_body_mat
	local_shoulder_mesh.position = Vector3(0.0, 1.16, 0.0)
	local_shoulder_mesh.layers = 2
	local_body_root.add_child(local_shoulder_mesh)

	local_visor_mat = StandardMaterial3D.new()
	local_visor_mat.albedo_color = Color("#f3c376")
	local_visor_mat.emission_enabled = true
	local_visor_mat.emission = Color("#f3c376")
	local_visor_mat.emission_energy_multiplier = 1.75
	local_visor_mesh = MeshInstance3D.new()
	var vbox := BoxMesh.new()
	vbox.size = Vector3(0.34, 0.13, 0.16)
	local_visor_mesh.mesh = vbox
	local_visor_mesh.material_override = local_visor_mat
	local_visor_mesh.position = Vector3(0.0, 1.44, -0.22)
	local_visor_mesh.layers = 8
	local_body_root.add_child(local_visor_mesh)

	local_ring_mesh = MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 0.34
	rt.outer_radius = 0.42
	local_ring_mesh.mesh = rt
	local_ring_mesh.material_override = local_visor_mat
	local_ring_mesh.position = Vector3(0.0, 0.03, 0.0)
	local_ring_mesh.layers = 2
	local_body_root.add_child(local_ring_mesh)
	local_puppy_rig = DlcOpticsCoop.build_puppy_rig(local_body_root, 2, 8)
	local_kitty_rig = DlcOpticsCoop.build_kitty_rig(local_body_root, 2, 8)
	apply_skin(current_skin)


func apply_skin(skin_id: String) -> void:
	current_skin = skin_id
	if local_body_mat == null or local_visor_mat == null:
		return
	var is_puppy := (skin_id == "puppy")
	var is_kitty := (skin_id == "kitty")
	var is_animal := is_puppy or is_kitty
	if is_instance_valid(local_body_mesh):
		local_body_mesh.visible = not is_animal
	if is_instance_valid(local_shoulder_mesh):
		local_shoulder_mesh.visible = not is_animal
	if is_instance_valid(local_visor_mesh):
		local_visor_mesh.visible = not is_animal
	if not local_puppy_rig.is_empty():
		var proot: Node3D = local_puppy_rig.get("root")
		if is_instance_valid(proot):
			proot.visible = is_puppy
	if not local_kitty_rig.is_empty():
		var kroot: Node3D = local_kitty_rig.get("root")
		if is_instance_valid(kroot):
			kroot.visible = is_kitty
	var palette := {
		"amber": [Color("#25292e"), Color("#f3c376")],
		"cyan": [Color("#183238"), Color("#5ce6ff")],
		"crimson": [Color("#361b22"), Color("#ff5b73")],
		"emerald": [Color("#193426"), Color("#5df2a8")],
		"prism": [Color("#2b3342"), Color("#7be0ff")],
		"puppy": [Color("#e8a85c"), Color("#ffd15c")],
		"kitty": [Color("#e8e4f4"), Color("#ff8fd4")],
	}
	var cols: Array = palette.get(skin_id, palette["amber"])
	local_body_mat.albedo_color = cols[0]
	local_body_mat.metallic = 0.72 if skin_id == "prism" else 0.52
	local_visor_mat.albedo_color = cols[1]
	local_visor_mat.emission = cols[1]


func play_emote(emote_id: String) -> void:
	_emote_kind = emote_id
	_emote_timer = 1.35

func set_panel_open(open: bool) -> void:
	panel_open = open
	if touch_controls_active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	mobile_move_vec = Vector2.ZERO
	_update_target(null)


func set_touch_controls_active(enabled: bool) -> void:
	touch_controls_active = enabled
	if enabled:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func apply_look_delta(rel: Vector2) -> void:
	if panel_open:
		return
	var sens := LOOK_SENSITIVITY * sensitivity_mult * 1.45
	yaw_goal -= rel.x * sens
	pitch_goal = clampf(pitch_goal - rel.y * sens, -1.45, 1.45)


func request_mobile_jump() -> void:
	_mobile_jump_queued = true


func trigger_interact() -> bool:
	if target != null:
		station_used.emit(target)
		return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if panel_open:
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_update_target(null)
		get_viewport().set_input_as_handled()
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if not touch_controls_active and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		if touch_controls_active:
			return
		var sens := LOOK_SENSITIVITY * sensitivity_mult
		yaw_goal -= event.relative.x * sens
		pitch_goal = clampf(pitch_goal - event.relative.y * sens, -1.45, 1.45)
	elif event.is_action_pressed("interact") and target != null:
		get_viewport().set_input_as_handled()
		station_used.emit(target)

func _process(delta: float) -> void:
	if not panel_open:
		var fraction := 1.0 - exp(-30.0 * delta)
		rotation.y = lerp_angle(rotation.y, yaw_goal, fraction)
		camera.rotation.x = lerpf(camera.rotation.x, pitch_goal, fraction)
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var bob_off := 0.0
	if not panel_open and is_on_floor() and horiz_speed > 0.35:
		bob_phase += delta * (7.2 if crouched else (13.2 if sprinting else 9.6))
		var s := sin(bob_phase)
		if bob_prev_sin >= -0.85 and s < -0.85:
			footstep.emit()
		bob_prev_sin = s
		if head_bob_enabled:
			bob_off = s * (0.012 if crouched else (0.030 if sprinting else 0.022))
	else:
		bob_phase = 0.0
		bob_prev_sin = 0.0
	var target_fov := base_fov + (4.5 if (sprinting and horiz_speed > 2.0) else 0.0)
	camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 10.0, 0.0, 1.0))

	# Smooth crouch animation + dynamic prism skin + emote motion on 3D researcher body
	crouch_blend = lerpf(crouch_blend, 1.0 if crouched else 0.0, clampf(delta * 13.0, 0.0, 1.0))
	if current_skin == "prism" and local_visor_mat != null:
		_prism_hue = fposmod(_prism_hue + delta * 0.28, 1.0)
		var rc := Color.from_hsv(_prism_hue, 0.72, 1.0)
		local_visor_mat.albedo_color = rc
		local_visor_mat.emission = rc
	if is_instance_valid(local_body_root):
		if is_instance_valid(local_body_mesh):
			local_body_mesh.scale.y = lerpf(1.0, 0.66, crouch_blend)
			local_body_mesh.position.y = lerpf(0.86, 0.56, crouch_blend)
		if is_instance_valid(local_shoulder_mesh):
			local_shoulder_mesh.position.y = lerpf(1.16, 0.76, crouch_blend)
			local_shoulder_mesh.rotation.x = lerpf(0.0, -0.18, crouch_blend)
		if is_instance_valid(local_visor_mesh):
			local_visor_mesh.position.y = lerpf(1.44, 0.96, crouch_blend)
			local_visor_mesh.position.z = lerpf(-0.22, -0.27, crouch_blend)
		if is_instance_valid(local_ring_mesh):
			var rs := lerpf(1.0, 1.18, crouch_blend)
			local_ring_mesh.scale = Vector3(rs, 1.0, rs)
		if not local_puppy_rig.is_empty():
			DlcOpticsCoop.animate_puppy_rig(local_puppy_rig, local_puppy_anim, delta, crouch_blend, horiz_speed, _emote_kind, _emote_timer, pitch_goal)
		if not local_kitty_rig.is_empty():
			DlcOpticsCoop.animate_puppy_rig(local_kitty_rig, local_kitty_anim, delta, crouch_blend, horiz_speed, _emote_kind, _emote_timer, pitch_goal)
		if _emote_timer > 0.0:
			_emote_timer = maxf(0.0, _emote_timer - delta)
			var t := 1.35 - _emote_timer
			if _emote_kind == "wave":
				local_body_root.rotation.z = sin(t * 14.0) * 0.20
				local_body_root.position.y = 0.0
				local_body_root.rotation.y = 0.0
			elif _emote_kind == "celebrate":
				local_body_root.position.y = absf(sin(t * 7.5)) * 0.36
				local_body_root.rotation.y = t * TAU * 1.4
				local_body_root.rotation.z = 0.0
			elif _emote_kind == "think":
				local_body_root.rotation.z = 0.22 * sin(minf(t * 4.0, PI * 0.5))
				local_body_root.position.y = 0.0
				local_body_root.rotation.y = 0.0
			else:
				local_body_root.position.y = absf(sin(t * 9.0)) * 0.18
				local_body_root.rotation.z = 0.0
				local_body_root.rotation.y = 0.0
		else:
			local_body_root.position.y = lerpf(local_body_root.position.y, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			local_body_root.rotation.z = lerpf(local_body_root.rotation.z, 0.0, clampf(delta * 14.0, 0.0, 1.0))
			local_body_root.rotation.y = lerpf(local_body_root.rotation.y, 0.0, clampf(delta * 14.0, 0.0, 1.0))

		# Keep FPS camera rock-steady (no spin/roll nausea), tracking only vertical crouch, bob, and jump height!
		var base_y := 0.96 if crouched else 1.46
		var target_y := base_y + bob_off + local_body_root.position.y
		camera.position.x = 0.0
		camera.position.z = -0.17
		camera.position.y = lerpf(camera.position.y, target_y, clampf(delta * 18.0, 0.0, 1.0))
		camera.rotation.y = 0.0
		camera.rotation.z = 0.0

func _physics_process(delta: float) -> void:
	var active := not panel_open and (touch_controls_active or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
	var axis := Vector2.ZERO
	sprinting = false
	if active:
		axis = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if mobile_move_vec.length_squared() > 0.001:
			axis = (axis + mobile_move_vec).limit_length(1.0)
		_set_crouch(Input.is_action_pressed("crouch"))
		if ((InputMap.has_action("sprint") and Input.is_action_pressed("sprint")) or mobile_move_vec.length() > 0.88) and not crouched and axis.length_squared() > 0.01:
			sprinting = true
		var want_jump := _mobile_jump_queued or (InputMap.has_action("jump") and Input.is_action_just_pressed("jump"))
		_mobile_jump_queued = false
		if want_jump and is_on_floor():
			if crouched:
				_set_crouch(false)
			if not crouched:
				velocity.y = JUMP_VELOCITY
	var direction := basis * Vector3(axis.x, 0, axis.y)
	var speed := SPRINT_SPEED if sprinting else (WALK_SPEED * (0.53 if crouched else 1.0))
	velocity.x = move_toward(velocity.x, direction.x * speed, (22.0 if sprinting else 17.0) * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, (22.0 if sprinting else 17.0) * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	_update_target(ray.get_collider() as SiteInteractable if active else null)

func _set_crouch(wanted: bool) -> void:
	if crouched == wanted:
		return
	if not wanted:
		# Sweep the rounded top of the capsule through the full stand-up motion.
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = stand_clearance
		query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (CROUCH_HEIGHT - 0.275))
		query.motion = Vector3.UP * (STANDING_HEIGHT - CROUCH_HEIGHT)
		query.exclude = [get_rid()]
		query.collision_mask = collision_mask
		var motion := get_world_3d().direct_space_state.cast_motion(query)
		if motion.size() == 2 and motion[0] < 1.0:
			return
	crouched = wanted
	var height := CROUCH_HEIGHT if wanted else STANDING_HEIGHT
	(body_shape.shape as CapsuleShape3D).height = height
	body_shape.position.y = height * 0.5

func _update_target(next: SiteInteractable) -> void:
	if target != next:
		target = next
		target_changed.emit(target.station_name if target else "")
