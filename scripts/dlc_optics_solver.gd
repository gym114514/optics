class_name DlcOpticsSolver
extends RefCounted
## Deterministic 3D optical ray & beam solver.
## Supports:
## - Flat mirrors & 90-degree corner reflectors
## - 50/50 half-silvered beam splitters
## - RGB spectral color filters (subtractive filtering & blocking)
## - Additive RGB color mixing on photodetector receivers
## - Convex & concave thin lenses (kept for later advanced chambers)

const MAX_BOUNCES := 28
const MAX_RAY_DIST := 60.0
const EPSILON := 0.008
const MIN_WAIST_RADIUS := 0.006


static func spectrum_to_color(spec: Vector3) -> Color:
	var r := 1.0 if spec.x > 0.1 else 0.0
	var g := 1.0 if spec.y > 0.1 else 0.0
	var b := 1.0 if spec.z > 0.1 else 0.0
	if r > 0.5 and g > 0.5 and b > 0.5:
		return Color(0.84, 0.96, 1.0) # Crisp cool-white
	if r > 0.5 and g > 0.5:
		return Color(1.0, 0.92, 0.22) # Yellow
	if r > 0.5 and b > 0.5:
		return Color(1.0, 0.28, 0.92) # Magenta
	if g > 0.5 and b > 0.5:
		return Color(0.22, 0.96, 1.0) # Cyan
	if r > 0.5:
		return Color(1.0, 0.20, 0.18) # Red
	if g > 0.5:
		return Color(0.26, 1.0, 0.36) # Green
	if b > 0.5:
		return Color(0.26, 0.58, 1.0) # Blue
	return Color(0.0, 0.0, 0.0)


class RayPacket extends RefCounted:
	var origin: Vector3
	var direction: Vector3
	var spectrum: Vector3 = Vector3(1.0, 1.0, 1.0)
	var color: Color = Color(0.84, 0.96, 1.0)
	var intensity: float = 1.0
	var radius: float = 0.018
	var divergence: float = 0.0
	var polarized: bool = false
	var pol_angle_deg: float = 0.0 # 0=Vertical, 45=Diag, 90=Horizontal
	var phase_deg: float = 0.0 # Wave phase in degrees (for coherent interference)
	var path_dist: float = 0.0 # Optical path length traveled (time-of-flight ordering)
	var bounce_count: int = 0

	func _init(
		p_origin: Vector3,
		p_dir: Vector3,
		p_spectrum := Vector3(1.0, 1.0, 1.0),
		p_intensity := 1.0,
		p_bounces := 0,
		p_radius := 0.018,
		p_divergence := 0.0,
		p_polarized := false,
		p_pol_angle := 0.0,
		p_phase := 0.0,
		p_path_dist := 0.0
	) -> void:
		origin = p_origin
		direction = p_dir.normalized()
		spectrum = p_spectrum
		color = DlcOpticsSolver.spectrum_to_color(p_spectrum)
		intensity = p_intensity
		bounce_count = p_bounces
		radius = p_radius
		divergence = p_divergence
		polarized = p_polarized
		pol_angle_deg = p_pol_angle
		phase_deg = fposmod(p_phase, 360.0)
		path_dist = p_path_dist


class BeamSegment extends RefCounted:
	var start: Vector3
	var end: Vector3
	var color: Color
	var intensity: float
	var start_radius: float
	var end_radius: float
	var polarized: bool = false
	var pol_angle_deg: float = 0.0
	var phase_deg: float = 0.0
	var spectrum: Vector3 = Vector3.ONE

	func _init(
		p_start: Vector3,
		p_end: Vector3,
		p_color: Color,
		p_intensity: float,
		p_r0 := 0.018,
		p_r1 := 0.018,
		p_polarized := false,
		p_pol_angle := 0.0,
		p_phase := 0.0,
		p_spec := Vector3.ONE
	) -> void:
		start = p_start
		end = p_end
		color = p_color
		intensity = p_intensity
		start_radius = p_r0
		end_radius = p_r1
		polarized = p_polarized
		pol_angle_deg = p_pol_angle
		phase_deg = fposmod(p_phase, 360.0)
		spectrum = p_spec


class OpticalSurface extends RefCounted:
	## kind: "mirror", "splitter", "dichroic", "prism", "polarizer", "hwp", "faraday", "calcite", "wollaston", "pbs", "filter", "convex_lens", "concave_lens", or "receiver"
	var id: String
	var kind: String
	var node: Node3D
	var surface_z: float = 0.0
	var half_extent: Vector2 = Vector2(0.36, 0.28)
	var double_sided: bool = false
	## Color filter transmission mask (RGB each 0.0 or 1.0)
	var filter_mask: Vector3 = Vector3(1.0, 1.0, 1.0)
	## Dichroic splitter reflection mask (reflected = spec * reflect_mask, transmitted = spec * (1 - reflect_mask))
	var reflect_mask: Vector3 = Vector3(1.0, 0.0, 0.0)
	## Prism dispersion controls: base_offset_deg shifts the whole rainbow fan; base_flip (+1/-1) flips bend side
	var prism_offset_deg: float = 0.0
	var prism_flip: float = 1.0
	## Polarizer / HWP axis in degrees; enabled=false means OFF (open ring)
	var pol_axis_deg: float = 0.0
	var pol_enabled: bool = true
	## Phase plate shift in degrees when enabled (180° = half-wave pi flip, 90° = quarter-wave pi/2 for Michelson round-trip)
	var phase_shift_deg: float = 180.0
	## Lens focal length in meters; chromatic=true splits RGB into different focal lengths (R:1.40f, G:1.00f, B:0.72f)
	var focal_length: float = 3.0
	var chromatic: bool = false
	## Receiver requirements
	var receiver_mode: String = "any" # "any", "focused", "wide"
	var min_radius: float = 0.0
	var max_radius: float = 10.0
	var min_intensity: float = 0.0
	## Required RGB spectrum on receiver; Vector3.ZERO means any color accepted
	var required_spectrum: Vector3 = Vector3.ZERO
	## Required polarization axis in degrees on receiver (< 0 means any polarization accepted)
	var required_pol: float = -1.0

	func _init(p_id: String, p_kind: String, p_node: Node3D, p_half: Vector2, p_surface_z := 0.0) -> void:
		id = p_id
		kind = p_kind
		node = p_node
		half_extent = p_half
		surface_z = p_surface_z


class TraceResult extends RefCounted:
	var segments: Array[BeamSegment] = []
	var hit_receivers: Dictionary = {} # receiver_id -> {spectrum, color, radius, satisfied}
	var hit_surfaces: Dictionary = {} # surface_id -> true (all surfaces touched by rays)
	var impact_points: Array[Dictionary] = []


static func trace(
	space_state: PhysicsDirectSpaceState3D,
	initial_rays: Array,
	surfaces: Array,
	exclude_rids: Array[RID] = [],
	coherent := false
) -> TraceResult:
	var result := TraceResult.new()
	var queue: Array = []
	for ray in initial_rays:
		queue.append(ray)

	var receiver_surfaces: Dictionary = {}
	for s in surfaces:
		if s.kind == "receiver":
			receiver_surfaces[s.id] = s

	while not queue.is_empty():
		var ray: RayPacket
		if coherent:
			# Time-of-flight ordering: pop ray with smallest optical path length first
			var best_idx := 0
			var min_p := (queue[0] as RayPacket).path_dist
			for qi in range(1, queue.size()):
				var pd := (queue[qi] as RayPacket).path_dist
				if pd < min_p:
					min_p = pd
					best_idx = qi
			ray = queue.pop_at(best_idx)
			# Coherently merge all collinear, same-origin, same-polarization rays at this wave-front!
			var re_sum := sqrt(maxf(0.0, ray.intensity)) * cos(deg_to_rad(ray.phase_deg))
			var im_sum := sqrt(maxf(0.0, ray.intensity)) * sin(deg_to_rad(ray.phase_deg))
			var merged_any := false
			var keep_q: Array = []
			for other_raw in queue:
				var other: RayPacket = other_raw
				var same_pos := ray.origin.distance_squared_to(other.origin) < 0.008
				var same_dir := ray.direction.dot(other.direction) > 0.995
				var same_spec := ray.spectrum.is_equal_approx(other.spectrum)
				var compat_pol := (not ray.polarized and not other.polarized) or (
					ray.polarized and other.polarized and absf(sin(deg_to_rad(ray.pol_angle_deg - other.pol_angle_deg))) < 0.05
				)
				if same_pos and same_dir and same_spec and compat_pol:
					var amp := sqrt(maxf(0.0, other.intensity))
					re_sum += amp * cos(deg_to_rad(other.phase_deg))
					im_sum += amp * sin(deg_to_rad(other.phase_deg))
					merged_any = true
				else:
					keep_q.append(other)
			if merged_any:
				queue = keep_q
				var i_merged := re_sum * re_sum + im_sum * im_sum
				if i_merged < 0.03:
					continue # Complete destructive interference: beam cancels out!
				ray.intensity = i_merged
				ray.phase_deg = fposmod(rad_to_deg(atan2(im_sum, re_sum)), 360.0)
		else:
			ray = queue.pop_front()
		if ray.bounce_count > MAX_BOUNCES or ray.intensity < 0.01 or ray.spectrum.length_squared() < 0.01:
			continue

		var query := PhysicsRayQueryParameters3D.create(
			ray.origin,
			ray.origin + ray.direction * MAX_RAY_DIST,
			1,
			exclude_rids
		)
		var wall_hit := space_state.intersect_ray(query)
		var best_dist := MAX_RAY_DIST
		var best_pos := ray.origin + ray.direction * MAX_RAY_DIST
		var best_normal := -ray.direction
		var hit_wall := false
		if not wall_hit.is_empty():
			best_dist = ray.origin.distance_to(wall_hit.position)
			best_pos = wall_hit.position
			best_normal = wall_hit.normal
			hit_wall = true

		var best_surface: OpticalSurface = null
		var hit_front := false
		for surf in surfaces:
			if not is_instance_valid(surf.node):
				continue
			var hit_info := _intersect_surface(ray.origin, ray.direction, surf)
			if hit_info.is_empty():
				continue
			var d: float = hit_info["dist"]
			if d > EPSILON and d < best_dist - 0.0005:
				best_dist = d
				best_pos = hit_info["pos"]
				best_normal = hit_info["normal"]
				hit_front = hit_info["front"]
				best_surface = surf

		# Propagate beam radius & handle mid-air focal waist if converging
		var end_radius := ray.radius
		var end_div := ray.divergence
		if ray.divergence < -0.0001:
			var d_focus := ray.radius / (-ray.divergence)
			if d_focus > EPSILON and d_focus < best_dist - EPSILON:
				var focus_pos := ray.origin + ray.direction * d_focus
				var rem_dist := best_dist - d_focus
				end_div = -ray.divergence
				end_radius = maxf(MIN_WAIST_RADIUS, rem_dist * end_div)
				result.segments.append(BeamSegment.new(
					ray.origin, focus_pos, ray.color, ray.intensity,
					maxf(MIN_WAIST_RADIUS, ray.radius), MIN_WAIST_RADIUS
				))
				result.impact_points.append({
					"pos": focus_pos,
					"normal": ray.direction,
					"color": Color.WHITE,
					"radius": 0.026,
				})
				result.segments.append(BeamSegment.new(
					focus_pos, best_pos, ray.color, ray.intensity,
					MIN_WAIST_RADIUS, end_radius
				))
			else:
				end_radius = maxf(MIN_WAIST_RADIUS, ray.radius + ray.divergence * best_dist)
				result.segments.append(BeamSegment.new(
					ray.origin, best_pos, ray.color, ray.intensity,
					maxf(MIN_WAIST_RADIUS, ray.radius), end_radius,
					ray.polarized, ray.pol_angle_deg
				))
		else:
			end_radius = maxf(MIN_WAIST_RADIUS, ray.radius + ray.divergence * best_dist)
			result.segments.append(BeamSegment.new(
				ray.origin, best_pos, ray.color, ray.intensity,
				maxf(MIN_WAIST_RADIUS, ray.radius), end_radius,
				ray.polarized, ray.pol_angle_deg, ray.phase_deg, ray.spectrum
			))

		if best_surface == null:
			if hit_wall:
				result.impact_points.append({
					"pos": best_pos,
					"normal": best_normal,
					"color": ray.color,
					"radius": clampf(end_radius, 0.024, 0.28),
				})
			continue
		result.hit_surfaces[best_surface.id] = true

		if best_surface.kind == "receiver":
			if hit_front:
				var eff_intensity := ray.intensity
				if best_surface.required_pol >= 0.0:
					if ray.polarized:
						var c_ang := cos(deg_to_rad(ray.pol_angle_deg - best_surface.required_pol))
						eff_intensity = ray.intensity * c_ang * c_ang
					else:
						eff_intensity = ray.intensity * 0.5
				if eff_intensity >= 0.005:
					var radius_ok := true
					if best_surface.receiver_mode == "focused":
						radius_ok = end_radius <= best_surface.max_radius
					elif best_surface.receiver_mode == "wide":
						radius_ok = end_radius >= best_surface.min_radius
					var prev: Dictionary = result.hit_receivers.get(best_surface.id, {})
					var prev_spec: Vector3 = prev.get("spectrum", Vector3.ZERO)
					var merged_spec := Vector3(
						maxf(prev_spec.x, ray.spectrum.x),
						maxf(prev_spec.y, ray.spectrum.y),
						maxf(prev_spec.z, ray.spectrum.z)
					)
					var prev_radius_ok: bool = bool(prev.get("radius_ok", false))
					var prev_intensity: float = float(prev.get("intensity", 0.0))
					result.hit_receivers[best_surface.id] = {
						"spectrum": merged_spec,
						"color": spectrum_to_color(merged_spec),
						"radius": end_radius,
						"radius_ok": prev_radius_ok or radius_ok,
						"intensity": prev_intensity + eff_intensity,
						"satisfied": false, # finalized after all rays accumulate
					}
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": clampf(end_radius, 0.024, 0.28),
			})
		elif best_surface.kind == "mirror":
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": clampf(end_radius, 0.024, 0.16),
			})
			if hit_front or best_surface.double_sided:
				var refl_dir := ray.direction.bounce(best_normal).normalized()
				queue.append(RayPacket.new(
					best_pos + refl_dir * EPSILON,
					refl_dir,
					ray.spectrum,
					ray.intensity,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					ray.polarized,
					ray.pol_angle_deg,
					ray.phase_deg,
					ray.path_dist + best_dist
				))
		elif best_surface.kind == "splitter":
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": clampf(end_radius, 0.024, 0.14),
			})
			var refl_dir := ray.direction.bounce(best_normal).normalized()
			var split_intensity := ray.intensity * 0.50
			var refl_phase := fposmod(ray.phase_deg + (90.0 if coherent else 0.0), 360.0)
			queue.append(RayPacket.new(
				best_pos + refl_dir * EPSILON,
				refl_dir,
				ray.spectrum,
				split_intensity,
				ray.bounce_count + 1,
				end_radius,
				end_div,
				ray.polarized,
				ray.pol_angle_deg,
				refl_phase,
				ray.path_dist + best_dist
			))
			queue.append(RayPacket.new(
				best_pos + ray.direction * EPSILON,
				ray.direction,
				ray.spectrum,
				split_intensity,
				ray.bounce_count + 1,
				end_radius,
				end_div,
				ray.polarized,
				ray.pol_angle_deg,
				ray.phase_deg,
				ray.path_dist + best_dist
			))
		elif best_surface.kind == "dichroic":
			# Dichroic beam splitter: reflects reflect_mask channels, transmits complementary channels!
			var rmask := best_surface.reflect_mask
			var tmask := Vector3(1.0 - rmask.x, 1.0 - rmask.y, 1.0 - rmask.z)
			var refl_spec := Vector3(
				ray.spectrum.x * rmask.x,
				ray.spectrum.y * rmask.y,
				ray.spectrum.z * rmask.z
			)
			var trans_spec := Vector3(
				ray.spectrum.x * tmask.x,
				ray.spectrum.y * tmask.y,
				ray.spectrum.z * tmask.z
			)
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": clampf(end_radius, 0.024, 0.14),
			})
			if refl_spec.length_squared() > 0.01:
				var refl_dir := ray.direction.bounce(best_normal).normalized()
				queue.append(RayPacket.new(
					best_pos + refl_dir * EPSILON,
					refl_dir,
					refl_spec,
					ray.intensity,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					ray.polarized,
					ray.pol_angle_deg,
					ray.phase_deg,
					ray.path_dist + best_dist
				))
			if trans_spec.length_squared() > 0.01:
				queue.append(RayPacket.new(
					best_pos + ray.direction * EPSILON,
					ray.direction,
					trans_spec,
					ray.intensity,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					ray.polarized,
					ray.pol_angle_deg,
					ray.phase_deg,
					ray.path_dist + best_dist
				))
		elif best_surface.kind == "prism":
			# Realistic 2-face triangular prism refraction:
			# 1) Incoming beam stops at the exact entry point on glass Face 1.
			# 2) Inside the glass, each active RGB channel refracts (~45% of total deviation)
			#    and travels continuously from entry_pos to its exact exit_pos on glass Face 2.
			# 3) At exit_pos on Face 2, each channel refracts the remaining angle into air (zero gap!).
			var entry_pos := best_pos
			result.impact_points.append({
				"pos": entry_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": 0.022,
			})
			var tri := _prism_world_vertices(best_surface.node)
			var channels := [
				[ray.spectrum.x, Vector3(1.0, 0.0, 0.0), 15.0],
				[ray.spectrum.y, Vector3(0.0, 1.0, 0.0), 30.0],
				[ray.spectrum.z, Vector3(0.0, 0.0, 1.0), 45.0],
			]
			for ch in channels:
				if float(ch[0]) > 0.1:
					var spec_ch: Vector3 = ch[1]
					var col_ch := spectrum_to_color(spec_ch)
					var dev_deg: float = best_surface.prism_flip * (best_surface.prism_offset_deg + float(ch[2]))
					var in_dir := ray.direction.rotated(Vector3.UP, deg_to_rad(dev_deg * 0.45)).normalized()
					var out_dir := ray.direction.rotated(Vector3.UP, deg_to_rad(dev_deg)).normalized()
					var exit_pos := _prism_exit_point(entry_pos, in_dir, tri)
					# Continuous internal refracted ray inside the glass prism
					result.segments.append(BeamSegment.new(
						entry_pos,
						exit_pos,
						col_ch,
						ray.intensity * 0.72,
						maxf(MIN_WAIST_RADIUS, end_radius * 0.85),
						maxf(MIN_WAIST_RADIUS, end_radius * 0.95)
					))
					# External refracted ray emerging directly from Face 2 (zero gap!)
					queue.append(RayPacket.new(
						exit_pos + out_dir * EPSILON,
						out_dir,
						spec_ch,
						ray.intensity,
						ray.bounce_count + 1,
						end_radius,
						end_div,
						ray.polarized,
						ray.pol_angle_deg,
						ray.phase_deg,
						ray.path_dist + best_dist
					))
		elif best_surface.kind == "polarizer":
			# Linear polarizer obeying Malus's Law: I_out = I_in * cos^2(delta_theta).
			# If pol_enabled is false (empty slot), ray passes straight through unchanged.
			if not best_surface.pol_enabled:
				queue.append(RayPacket.new(
					best_pos + ray.direction * EPSILON,
					ray.direction,
					ray.spectrum,
					ray.intensity,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					ray.polarized,
					ray.pol_angle_deg,
					ray.phase_deg,
					ray.path_dist + best_dist
				))
			else:
				result.impact_points.append({
					"pos": best_pos,
					"normal": best_normal,
					"color": ray.color,
					"radius": 0.026,
				})
				var axis_deg := best_surface.pol_axis_deg
				var transmit := 0.50
				var pol_phase := ray.phase_deg
				if ray.polarized:
					var diff := deg_to_rad(axis_deg - ray.pol_angle_deg)
					var c_val := cos(diff)
					transmit = c_val * c_val
					if coherent and c_val < 0.0:
						pol_phase = fposmod(pol_phase + 180.0, 360.0)
				if transmit >= 0.01:
					var out_i := ray.intensity * transmit
					queue.append(RayPacket.new(
						best_pos + ray.direction * EPSILON,
						ray.direction,
						ray.spectrum,
						out_i,
						ray.bounce_count + 1,
						end_radius,
						end_div,
						true,
						axis_deg,
						pol_phase,
						ray.path_dist + best_dist
					))
		elif best_surface.kind == "phase_plate":
			# Coherent Phase Shifter (0° or phase_shift_deg: 180° pi or 90° pi/2)
			var is_quarter := absf(best_surface.phase_shift_deg - 90.0) < 1.0
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": (Color("#ffcf5c") if is_quarter else Color("#46d8ff")) if best_surface.pol_enabled else ray.color,
				"radius": 0.026,
			})
			var next_phase := fposmod(ray.phase_deg + (best_surface.phase_shift_deg if best_surface.pol_enabled else 0.0), 360.0)
			queue.append(RayPacket.new(
				best_pos + ray.direction * EPSILON,
				ray.direction,
				ray.spectrum,
				ray.intensity,
				ray.bounce_count + 1,
				end_radius,
				end_div,
				ray.polarized,
				ray.pol_angle_deg,
				next_phase,
				ray.path_dist + best_dist
			))
		elif best_surface.kind == "hwp":
			# Half-Wave Plate (lambda/2): losslessly mirrors polarization angle across fast axis!
			# theta_out = (2 * fast_axis - theta_in) mod 180
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": 0.026,
			})
			var new_pol := ray.pol_angle_deg
			if ray.polarized:
				new_pol = fposmod(2.0 * best_surface.pol_axis_deg - ray.pol_angle_deg, 180.0)
			queue.append(RayPacket.new(
				best_pos + ray.direction * EPSILON,
				ray.direction,
				ray.spectrum,
				ray.intensity,
				ray.bounce_count + 1,
				end_radius,
				end_div,
				ray.polarized,
				new_pol,
				ray.phase_deg,
				ray.path_dist + best_dist
			))
		elif best_surface.kind == "faraday":
			# Non-reciprocal Faraday Rotator: rotates polarization by +pol_axis_deg (e.g. +45°)
			# in the SAME direction on BOTH forward and backward passes!
			# Round-trip through +45° Faraday + mirror = +90° total rotation!
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": 0.026,
			})
			var new_pol := ray.pol_angle_deg
			if ray.polarized and best_surface.pol_enabled:
				new_pol = fposmod(ray.pol_angle_deg + best_surface.pol_axis_deg, 180.0)
			queue.append(RayPacket.new(
				best_pos + ray.direction * EPSILON,
				ray.direction,
				ray.spectrum,
				ray.intensity,
				ray.bounce_count + 1,
				end_radius,
				end_div,
				ray.polarized,
				new_pol,
				ray.phase_deg,
				ray.path_dist + best_dist
			))
		elif best_surface.kind == "calcite":
			# Birefringent Calcite Crystal:
			# 0° Vertical (o-ray) goes straight through;
			# 90° Horizontal (e-ray) walks off laterally by +-0.95m inside the crystal and exits PARALLEL!
			var entry_pos := best_pos
			var v_frac := 0.5
			var h_frac := 0.5
			if ray.polarized:
				var rad := deg_to_rad(ray.pol_angle_deg)
				v_frac = cos(rad) * cos(rad)
				h_frac = sin(rad) * sin(rad)
			var crystal_len := 0.88
			# Lateral walk-off perpendicular to ray direction in XZ plane (+1 = CCW/left, -1 = CW/right)
			var side_dir := Vector3.UP.cross(ray.direction).normalized() * best_surface.prism_flip
			var o_exit := entry_pos + ray.direction * crystal_len
			var e_exit := o_exit + side_dir * 0.95
			result.impact_points.append({
				"pos": entry_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": 0.024,
			})
			if v_frac >= 0.02:
				# Continuous internal o-ray inside calcite
				result.segments.append(BeamSegment.new(
					entry_pos, o_exit, ray.color, ray.intensity * v_frac * 0.82,
					end_radius, end_radius, true, 0.0
				))
				queue.append(RayPacket.new(
					o_exit + ray.direction * EPSILON,
					ray.direction,
					ray.spectrum,
					ray.intensity * v_frac,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					true,
					0.0,
					ray.phase_deg,
					ray.path_dist + best_dist
				))
			if h_frac >= 0.02:
				# Continuous slanted internal e-ray walk-off inside calcite!
				result.segments.append(BeamSegment.new(
					entry_pos, e_exit, ray.color, ray.intensity * h_frac * 0.82,
					end_radius, end_radius, true, 90.0
				))
				queue.append(RayPacket.new(
					e_exit + ray.direction * EPSILON,
					ray.direction,
					ray.spectrum,
					ray.intensity * h_frac,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					true,
					90.0,
					ray.phase_deg,
					ray.path_dist + best_dist
				))
		elif best_surface.kind == "wollaston":
			# Wollaston Prism (two orthogonally cemented calcite wedges):
			# Splits 0° Vertical (+15° * flip) and 90° Horizontal (-15° * flip) symmetrically!
			var entry_pos := best_pos
			var mid_pos := entry_pos + ray.direction * 0.30
			var v_frac := 0.5
			var h_frac := 0.5
			if ray.polarized:
				var rad := deg_to_rad(ray.pol_angle_deg)
				v_frac = cos(rad) * cos(rad)
				h_frac = sin(rad) * sin(rad)
			result.impact_points.append({
				"pos": entry_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": 0.024,
			})
			# Beam travels to the internal cemented diagonal seam before splitting!
			result.segments.append(BeamSegment.new(
				entry_pos, mid_pos, ray.color, ray.intensity * 0.85,
				end_radius, end_radius, ray.polarized, ray.pol_angle_deg
			))
			var v_dir := ray.direction.rotated(Vector3.UP, deg_to_rad(15.0 * best_surface.prism_flip)).normalized()
			var h_dir := ray.direction.rotated(Vector3.UP, deg_to_rad(-15.0 * best_surface.prism_flip)).normalized()
			if v_frac >= 0.02:
				queue.append(RayPacket.new(
					mid_pos + v_dir * EPSILON,
					v_dir,
					ray.spectrum,
					maxf(0.22, ray.intensity * v_frac * 0.96),
					ray.bounce_count + 1,
					end_radius,
					end_div,
					true,
					0.0
				))
			if h_frac >= 0.02:
				queue.append(RayPacket.new(
					mid_pos + h_dir * EPSILON,
					h_dir,
					ray.spectrum,
					maxf(0.22, ray.intensity * h_frac * 0.96),
					ray.bounce_count + 1,
					end_radius,
					end_div,
					true,
					90.0
				))
		elif best_surface.kind == "pbs":
			# Polarizing Beam Splitter (PBS):
			# Vertical (0 deg) component transmits straight through as 0 deg;
			# Horizontal (90 deg) component reflects 90 deg as 90 deg!
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": 0.028,
			})
			var v_frac := 0.5
			var h_frac := 0.5
			if ray.polarized:
				var rad := deg_to_rad(ray.pol_angle_deg)
				v_frac = cos(rad) * cos(rad)
				h_frac = sin(rad) * sin(rad)
			if v_frac >= 0.02:
				queue.append(RayPacket.new(
					best_pos + ray.direction * EPSILON,
					ray.direction,
					ray.spectrum,
					ray.intensity * v_frac,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					true,
					0.0,
					ray.phase_deg,
					ray.path_dist + best_dist
				))
			if h_frac >= 0.02:
				var refl_dir := ray.direction.bounce(best_normal).normalized()
				queue.append(RayPacket.new(
					best_pos + refl_dir * EPSILON,
					refl_dir,
					ray.spectrum,
					ray.intensity * h_frac,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					true,
					90.0,
					ray.phase_deg,
					ray.path_dist + best_dist
				))
		elif best_surface.kind == "filter":
			var out_spec := Vector3(
				ray.spectrum.x * best_surface.filter_mask.x,
				ray.spectrum.y * best_surface.filter_mask.y,
				ray.spectrum.z * best_surface.filter_mask.z
			)
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": spectrum_to_color(out_spec) if out_spec.length_squared() > 0.01 else ray.color,
				"radius": clampf(end_radius, 0.024, 0.14),
			})
			if out_spec.length_squared() > 0.01:
				queue.append(RayPacket.new(
					best_pos + ray.direction * EPSILON,
					ray.direction,
					out_spec,
					ray.intensity,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					ray.polarized,
					ray.pol_angle_deg,
					ray.phase_deg,
					ray.path_dist + best_dist
				))
		elif best_surface.kind == "pinhole":
			# Pinhole aperture: passes beam cleanly only if focused within max_radius; blocks wider beams!
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color if end_radius <= best_surface.max_radius else Color(1.0, 0.45, 0.15),
				"radius": clampf(end_radius, 0.024, 0.16),
			})
			if end_radius <= best_surface.max_radius:
				queue.append(RayPacket.new(
					best_pos + ray.direction * EPSILON,
					ray.direction,
					ray.spectrum,
					ray.intensity * 0.98,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					ray.polarized,
					ray.pol_angle_deg
				))
		elif best_surface.kind == "center_stop":
			# Central circular occluder: blocks narrow beams (r < min_radius); expanded beams wrap around!
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color if end_radius >= best_surface.min_radius else Color(1.0, 0.45, 0.15),
				"radius": clampf(end_radius, 0.024, 0.16),
			})
			if end_radius >= best_surface.min_radius:
				queue.append(RayPacket.new(
					best_pos + ray.direction * EPSILON,
					ray.direction,
					ray.spectrum,
					ray.intensity * 0.94,
					ray.bounce_count + 1,
					end_radius,
					end_div,
					ray.polarized,
					ray.pol_angle_deg
				))
		elif best_surface.kind == "convex_lens" or best_surface.kind == "concave_lens":
			result.impact_points.append({
				"pos": best_pos,
				"normal": best_normal,
				"color": ray.color,
				"radius": clampf(end_radius, 0.024, 0.16),
			})
			var f := best_surface.focal_length
			if best_surface.chromatic:
				# Chromatic Aberration: Red focuses farther (1.40*f), Green at f, Blue closer (0.72*f)!
				var ch_list := [
					[ray.spectrum.x, Vector3(1.0, 0.0, 0.0), f * 1.40],
					[ray.spectrum.y, Vector3(0.0, 1.0, 0.0), f * 1.00],
					[ray.spectrum.z, Vector3(0.0, 0.0, 1.0), f * 0.72],
				]
				for ch in ch_list:
					if float(ch[0]) > 0.1:
						var fc := float(ch[2])
						var cdiv := end_div - (end_radius / fc) if absf(fc) > 0.01 else end_div
						queue.append(RayPacket.new(
							best_pos + ray.direction * EPSILON,
							ray.direction,
							ch[1],
							ray.intensity * 0.97,
							ray.bounce_count + 1,
							end_radius,
							cdiv,
							ray.polarized,
							ray.pol_angle_deg
						))
			else:
				var new_div := end_div - (end_radius / f) if absf(f) > 0.01 else end_div
				queue.append(RayPacket.new(
					best_pos + ray.direction * EPSILON,
					ray.direction,
					ray.spectrum,
					ray.intensity * 0.97,
					ray.bounce_count + 1,
					end_radius,
					new_div,
					ray.polarized,
					ray.pol_angle_deg
				))

	# Finalize receiver satisfaction after additive spectral accumulation
	for rid in receiver_surfaces.keys():
		var surf: OpticalSurface = receiver_surfaces[rid]
		if surf.receiver_mode == "dark":
			# Dark-fringe Null Sensor: satisfied ONLY when ZERO light hits it!
			var hit_i: float = float(result.hit_receivers.get(rid, {}).get("intensity", 0.0))
			if hit_i < 0.03:
				result.hit_receivers[rid] = {
					"spectrum": Vector3.ZERO,
					"color": Color(0.28, 1.0, 0.46),
					"radius": 0.0,
					"radius_ok": true,
					"intensity": 0.0,
					"satisfied": true,
				}
			else:
				var dinfo: Dictionary = result.hit_receivers[rid]
				dinfo["satisfied"] = false
				result.hit_receivers[rid] = dinfo
			continue
		if not result.hit_receivers.has(rid):
			continue
		var info: Dictionary = result.hit_receivers[rid]
		var color_ok := true
		if surf.required_spectrum.length_squared() > 0.01:
			var spec: Vector3 = info["spectrum"]
			color_ok = spec.is_equal_approx(surf.required_spectrum)
		var intensity_ok: bool = float(info.get("intensity", 0.0)) >= surf.min_intensity - 0.001
		info["satisfied"] = bool(info["radius_ok"]) and color_ok and intensity_ok
		result.hit_receivers[rid] = info

	return result


static func _prism_world_vertices(node: Node3D) -> Array[Vector3]:
	# Matches PrismMesh size=(0.62, 0.54, 0.54) rotated +90 deg on X:
	# Apex at local (0, 0, +0.27), flat base at local (±0.31, 0, -0.27)
	return [
		node.to_global(Vector3(0.0, 0.0, 0.27)),
		node.to_global(Vector3(-0.31, 0.0, -0.27)),
		node.to_global(Vector3(0.31, 0.0, -0.27)),
	]


static func _ray_seg_2d(o: Vector2, d: Vector2, a: Vector2, b: Vector2) -> float:
	var v1 := o - a
	var v2 := b - a
	var v3 := Vector2(-d.y, d.x)
	var denom := v2.dot(v3)
	if absf(denom) < 0.00001:
		return -1.0
	var t1 := (v2.x * v1.y - v2.y * v1.x) / denom
	var t2 := v1.dot(v3) / denom
	if t1 > EPSILON and t2 >= -0.001 and t2 <= 1.001:
		return t1
	return -1.0


static func _prism_exit_point(entry_pos: Vector3, in_dir: Vector3, tri: Array[Vector3]) -> Vector3:
	var o2 := Vector2(entry_pos.x, entry_pos.z) + Vector2(in_dir.x, in_dir.z) * 0.015
	var d2 := Vector2(in_dir.x, in_dir.z).normalized()
	var best_t := -1.0
	for i in range(3):
		var p1 := tri[i]
		var p2 := tri[(i + 1) % 3]
		var t := _ray_seg_2d(o2, d2, Vector2(p1.x, p1.z), Vector2(p2.x, p2.z))
		if t > 0.01 and (best_t < 0.0 or t < best_t):
			best_t = t
	if best_t > 0.0:
		var exit_2d := o2 + d2 * best_t
		return Vector3(exit_2d.x, entry_pos.y, exit_2d.y)
	return entry_pos + in_dir * 0.24


static func _intersect_surface(origin: Vector3, direction: Vector3, surf: OpticalSurface) -> Dictionary:
	if surf.node == null or not is_instance_valid(surf.node) or not surf.node.is_visible_in_tree():
		return {}
	if surf.kind == "prism":
		var center := surf.node.global_position
		if absf(origin.y - center.y) > surf.half_extent.y:
			return {}
		var tri := _prism_world_vertices(surf.node)
		var o2 := Vector2(origin.x, origin.z)
		var d2 := Vector2(direction.x, direction.z)
		var d2_len := d2.length()
		if d2_len < 0.00001:
			return {}
		var d2n := d2 / d2_len
		var best_t := -1.0
		var best_n := -direction
		for i in range(3):
			var p1 := tri[i]
			var p2 := tri[(i + 1) % 3]
			var t := _ray_seg_2d(o2, d2n, Vector2(p1.x, p1.z), Vector2(p2.x, p2.z))
			if t > EPSILON and (best_t < 0.0 or t < best_t):
				best_t = t
				var edge := Vector2(p2.x - p1.x, p2.z - p1.z).normalized()
				var n2 := Vector2(-edge.y, edge.x)
				if n2.dot(d2n) > 0.0:
					n2 = -n2
				best_n = Vector3(n2.x, 0.0, n2.y)
		if best_t < 0.0:
			return {}
		var dist3 := best_t / d2_len
		var hit_pos := origin + direction * dist3
		if absf(hit_pos.y - center.y) > surf.half_extent.y:
			return {}
		return {
			"dist": dist3,
			"pos": hit_pos,
			"normal": best_n,
			"front": true,
		}
	var inv := surf.node.global_transform.affine_inverse()
	var local_o := inv * origin
	var local_d := inv.basis * direction
	if absf(local_d.z) < 0.00001:
		return {}
	var dist := (surf.surface_z - local_o.z) / local_d.z
	if dist <= EPSILON:
		return {}
	var local_hit := local_o + local_d * dist
	if absf(local_hit.x) > surf.half_extent.x or absf(local_hit.y) > surf.half_extent.y:
		return {}
	var world_normal := surf.node.global_basis.z.normalized()
	var front := direction.dot(world_normal) < -0.001
	if not front:
		world_normal = -world_normal
	return {
		"dist": dist,
		"pos": origin + direction * dist,
		"normal": world_normal,
		"front": front,
	}
