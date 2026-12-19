extends Node3D

const TRAVEL_DISTANCE := 4.0
const SPEED := 10.0
const HALF_WIDTH := 1.55
const LEADING_EDGE := 0.64
const SEGMENTS := 32
const BAND_COLORS := [
	Color(0.12, 0.72, 1.0, 0.0),
	Color(0.12, 0.70, 1.0, 0.40),
	Color(0.20, 0.82, 1.0, 0.82),
	Color(0.64, 0.96, 1.0, 0.98),
	Color(0.93, 1.0, 1.0, 0.9),
	Color(0.36, 0.90, 1.0, 0.0),
]

var direction := Vector3.FORWARD
var source_position := Vector3.ZERO
var caster_rid: RID
var damage := 0
var slow_duration := 3.0
var roll_critical: Callable

var _hit_enemies := {}
var _distance := 0.0
var _hit_shape := BoxShape3D.new()
var _material := StandardMaterial3D.new()


func _ready() -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = _build_crescent()
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.vertex_color_use_as_albedo = true
	visual.material_override = _material
	add_child(visual)


func _physics_process(delta: float) -> void:
	var step := minf(SPEED * delta, TRAVEL_DISTANCE - _distance)
	var next_position := global_position + direction * step
	var ray_start := source_position if _distance == 0.0 else global_position
	var wall := _find_wall(ray_start, next_position + direction * LEADING_EDGE)
	if not wall.is_empty():
		var wall_position: Vector3 = wall["position"]
		step = clampf(direction.dot(wall_position - global_position) - LEADING_EDGE, 0.0, step)

	_hit_sweep(step)
	global_position += direction * step
	_distance += step
	_material.albedo_color.a = 1.0 - smoothstep(2.5, TRAVEL_DISTANCE, _distance)
	if not wall.is_empty() or _distance >= TRAVEL_DISTANCE:
		queue_free()


func _build_crescent() -> ArrayMesh:
	var ribbon := SurfaceTool.new()
	ribbon.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for band in BAND_COLORS.size() - 1:
		if band > 0:
			ribbon.add_vertex(_ribbon_vertex(1.0, band))
			ribbon.add_vertex(_ribbon_vertex(-1.0, band))
		for segment in SEGMENTS + 1:
			var across := 2.0 * segment / SEGMENTS - 1.0
			for edge in [band, band + 1]:
				ribbon.set_color(BAND_COLORS[edge])
				ribbon.add_vertex(_ribbon_vertex(across, edge))
	return ribbon.commit()


func _ribbon_vertex(across: float, band: int) -> Vector3:
	var taper := pow(maxf(0.0, 1.0 - across * across), 0.72)
	var fraction := float(band) / (BAND_COLORS.size() - 1)
	var tip_curve := 0.96 * across * across
	var depth := -LEADING_EDGE + tip_curve + 0.68 * taper * (1.0 - fraction)
	return Vector3(HALF_WIDTH * across, 0.10 * taper * sin(fraction * PI), depth)


func _hit_sweep(step: float) -> void:
	_hit_shape.size = Vector3(HALF_WIDTH * 2.0, 1.45, step + 0.85)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _hit_shape
	query.transform = Transform3D(global_basis, global_position + direction * (step * 0.5 + 0.16))
	query.collision_mask = 5
	query.collide_with_areas = true
	query.exclude = [caster_rid]

	for contact in get_world_3d().direct_space_state.intersect_shape(query, 64):
		var collider: Node = contact["collider"]
		var target := (collider.enemy if collider is EnemyHurtbox else collider) as Node3D
		if not is_instance_valid(target) or not target.is_in_group("Enemy") or target.get("is_dead"):
			continue
		if _hit_enemies.has(target.get_instance_id()):
			continue
		var hit_position := Vector3(target.global_position.x, global_position.y, target.global_position.z)
		if not _find_wall(source_position, hit_position).is_empty():
			continue
		_hit_enemies[target.get_instance_id()] = true
		_apply_hit(target)


func _apply_hit(target: Node3D) -> void:
	var elements := ["netral"]
	var hit_damage: int = roll_critical.call(damage, elements)
	var hurtbox := target.get_node_or_null("Hurtbox") as EnemyHurtbox
	if hurtbox:
		if not hurtbox.receive_hit(hit_damage, source_position, elements):
			return
	elif target.has_method("take_damage"):
		target.take_damage(hit_damage, source_position, elements)
	else:
		return
	preload("res://Scripts/Enemy/enemy_detection.gd").alert_from_projectile(target)
	var status: Variant = target.get("status_manager")
	if is_instance_valid(status) and not target.get("is_dead"):
		status.apply_effect("slow", slow_duration)


func _find_wall(from: Vector3, to: Vector3) -> Dictionary:
	var excluded: Array[RID] = [caster_rid]
	var ray := PhysicsRayQueryParameters3D.create(from, to, 129, excluded)
	var space := get_world_3d().direct_space_state
	while true:
		var hit := space.intersect_ray(ray)
		var collider: Variant = hit.get("collider")
		if hit.is_empty() or collider is StaticBody3D or collider is GridMap or collider is CSGShape3D:
			return hit
		excluded.append(hit["rid"])
		ray.exclude = excluded
	return {}
