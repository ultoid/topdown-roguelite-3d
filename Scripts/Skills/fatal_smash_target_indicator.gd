extends Node3D
class_name FatalSmashTargetIndicator

const DISC_SHADER := preload("res://Scripts/Skills/fatal_smash_target_indicator.gdshader")
const PEAK_HEIGHT := 2.05

var max_range: float = 5.0
var aoe_radius: float = 4.0
var core_ratio: float = 0.35
var indicator_type: String = "circle"
var player_node: Node3D = null
var single_target_node: Node3D = null
var frozen: bool = false
var global_target_pos: Vector3 = Vector3.ZERO

var _range_ring: MeshInstance3D
var _aoe_disc: MeshInstance3D
var _disc_mat: ShaderMaterial
var _arc_mesh_instance: MeshInstance3D
var _arc_mesh: ImmediateMesh
var _arc_mat: StandardMaterial3D
var _pulse_time: float = 0.0
var _last_msec: int = 0


func _ready() -> void:
	top_level = true
	_last_msec = Time.get_ticks_msec()

	# 1. Outer cast-range boundary ring centered on the player
	_range_ring = MeshInstance3D.new()
	_range_ring.mesh = _build_ring_mesh(max_range, 0.11, Color(1.0, 0.88, 0.56, 0.62))
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.vertex_color_use_as_albedo = true
	_range_ring.material_override = rmat
	_range_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_range_ring)

	# 2. Dual-zone AoE landing indicator at cursor (outer 4.0 m + inner 100%-damage core)
	_aoe_disc = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(aoe_radius * 2.0, aoe_radius * 2.0)
	quad.orientation = PlaneMesh.FACE_Y
	_aoe_disc.mesh = quad
	_disc_mat = ShaderMaterial.new()
	_disc_mat.shader = DISC_SHADER
	_disc_mat.set_shader_parameter(&"core_ratio", core_ratio)
	_disc_mat.set_shader_parameter(&"locked", 0.0)
	_aoe_disc.material_override = _disc_mat
	_aoe_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_aoe_disc)

	# 3. Dashed parabolic leap arc from player to target center
	_arc_mesh = ImmediateMesh.new()
	_arc_mat = StandardMaterial3D.new()
	_arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_arc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arc_mat.vertex_color_use_as_albedo = true
	_arc_mesh_instance = MeshInstance3D.new()
	_arc_mesh_instance.mesh = _arc_mesh
	_arc_mesh_instance.material_override = _arc_mat
	_arc_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arc_mesh_instance)

	_update_visuals()


func _process(_delta: float) -> void:
	# Use real wall-clock time so pulsing and aiming feel crisp during slow-motion
	var now := Time.get_ticks_msec()
	var real_dt := clampf(float(now - _last_msec) / 1000.0, 0.0, 0.1)
	_last_msec = now
	_pulse_time += real_dt
	if _disc_mat:
		_disc_mat.set_shader_parameter(&"pulse_time", _pulse_time)
	_update_visuals()


func get_resolved_target_pos() -> Vector3:
	if frozen:
		return global_target_pos
	if not is_instance_valid(player_node):
		return global_position
	var origin: Vector3 = player_node.global_position
	var raw_mouse: Vector3 = player_node.get_mouse_3d_pos() if player_node.has_method("get_mouse_3d_pos") else origin
	return resolve_ground_target(origin, raw_mouse)


func resolve_ground_target(origin: Vector3, desired_pos: Vector3) -> Vector3:
	var offset := Vector3(desired_pos.x - origin.x, 0.0, desired_pos.z - origin.z)
	var dist := offset.length()
	var dir := Vector3.ZERO
	if dist > 0.001:
		dir = offset / dist
	if dist > max_range:
		offset = dir * max_range
		dist = max_range

	var target := Vector3(origin.x + offset.x, origin.y, origin.z + offset.z)

	# Clamp against solid walls so the preview matches the actual safe landing point
	if dist > 0.15 and is_instance_valid(player_node) and player_node.get_world_3d():
		var space := player_node.get_world_3d().direct_space_state
		var excluded: Array[RID] = []
		if player_node is CollisionObject3D:
			excluded.append(player_node.get_rid())
		var ray := PhysicsRayQueryParameters3D.create(
			origin + Vector3.UP * 0.75,
			target + Vector3.UP * 0.75,
			129,
			excluded
		)
		for _attempt in 8:
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				break
			var col: Variant = hit.get("collider")
			if col is CharacterBody3D:
				excluded.append(hit["rid"])
				ray.exclude = excluded
				continue
			var wall_pos: Vector3 = hit["position"]
			var safe_dist := maxf(0.25, Vector2(wall_pos.x - origin.x, wall_pos.z - origin.z).length() - 0.65)
			target = Vector3(origin.x + dir.x * safe_dist, origin.y, origin.z + dir.z * safe_dist)
			break

	target.y = _sample_floor_y(target, origin.y)
	return target


func start_casting(target_global: Vector3) -> void:
	frozen = true
	global_target_pos = target_global
	if _disc_mat:
		_disc_mat.set_shader_parameter(&"locked", 1.0)
	if is_instance_valid(_range_ring):
		_range_ring.hide()
	if is_instance_valid(_arc_mesh_instance):
		_arc_mesh_instance.hide()
	_update_visuals()


func _update_visuals() -> void:
	if not is_instance_valid(player_node):
		return
	var origin: Vector3 = player_node.global_position
	var floor_origin_y := _sample_floor_y(origin, origin.y)

	if not frozen:
		global_target_pos = get_resolved_target_pos()
		# Rotate player to face the aimed landing point while targeting
		var aim := Vector3(global_target_pos.x - origin.x, 0.0, global_target_pos.z - origin.z)
		if aim.length_squared() > 0.0025:
			var dir := aim.normalized()
			player_node.last_direction = dir
			if player_node.get("sprite"):
				player_node.sprite.rotation.y = atan2(-dir.z, dir.x) + PI / 2.0

	if is_instance_valid(_range_ring) and _range_ring.visible:
		_range_ring.global_position = Vector3(origin.x, floor_origin_y + 0.045, origin.z)

	if is_instance_valid(_aoe_disc):
		_aoe_disc.global_position = Vector3(global_target_pos.x, global_target_pos.y + 0.055, global_target_pos.z)

	if is_instance_valid(_arc_mesh_instance) and _arc_mesh_instance.visible:
		_draw_leap_arc(Vector3(origin.x, floor_origin_y + 0.35, origin.z), global_target_pos + Vector3.UP * 0.08)


func _draw_leap_arc(start_p: Vector3, end_p: Vector3) -> void:
	_arc_mesh.clear_surfaces()
	var span := end_p - start_p
	if Vector2(span.x, span.z).length() < 0.25:
		return
	var right := Vector3(-span.z, 0.0, span.x).normalized() * 0.055
	const STEPS := 22
	_arc_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _arc_mat)
	for i in STEPS:
		# Draw alternating dashes along the parabola
		if i % 2 == 1:
			continue
		var u0 := float(i) / float(STEPS)
		var u1 := float(i + 1) / float(STEPS)
		var p0 := start_p.lerp(end_p, u0) + Vector3.UP * (4.0 * PEAK_HEIGHT * u0 * (1.0 - u0))
		var p1 := start_p.lerp(end_p, u1) + Vector3.UP * (4.0 * PEAK_HEIGHT * u1 * (1.0 - u1))
		var c0 := Color(1.0, 0.84, 0.42, lerpf(0.25, 0.92, sin(u0 * PI)))
		var c1 := Color(1.0, 0.84, 0.42, lerpf(0.25, 0.92, sin(u1 * PI)))
		_arc_mesh.surface_set_color(c0); _arc_mesh.surface_add_vertex(p0 - right)
		_arc_mesh.surface_set_color(c0); _arc_mesh.surface_add_vertex(p0 + right)
		_arc_mesh.surface_set_color(c1); _arc_mesh.surface_add_vertex(p1 + right)
		_arc_mesh.surface_set_color(c0); _arc_mesh.surface_add_vertex(p0 - right)
		_arc_mesh.surface_set_color(c1); _arc_mesh.surface_add_vertex(p1 + right)
		_arc_mesh.surface_set_color(c1); _arc_mesh.surface_add_vertex(p1 - right)
	_arc_mesh.surface_end()


func _sample_floor_y(at: Vector3, fallback_y: float) -> float:
	if not is_instance_valid(player_node) or not player_node.get_world_3d():
		return fallback_y
	var excluded: Array[RID] = []
	if player_node is CollisionObject3D:
		excluded.append(player_node.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.6, at - Vector3.UP * 6.0, 129, excluded)
	var hit := player_node.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and not (hit["collider"] is CharacterBody3D):
		return (hit["position"] as Vector3).y
	return fallback_y


static func _build_ring_mesh(radius: float, width: float, tint: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 64
	var inner := maxf(0.05, radius - width)
	for i in SEGMENTS:
		if i % 2 == 1:
			continue
		var a0 := TAU * float(i) / float(SEGMENTS)
		var a1 := TAU * float(i + 1) / float(SEGMENTS)
		var in0 := Vector3(cos(a0) * inner, 0.0, sin(a0) * inner)
		var out0 := Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var in1 := Vector3(cos(a1) * inner, 0.0, sin(a1) * inner)
		var out1 := Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)
		st.set_color(tint); st.add_vertex(in0)
		st.set_color(tint); st.add_vertex(out0)
		st.set_color(tint); st.add_vertex(out1)
		st.set_color(tint); st.add_vertex(in0)
		st.set_color(tint); st.add_vertex(out1)
		st.set_color(tint); st.add_vertex(in1)
	return st.commit()
