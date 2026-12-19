extends Node3D

const SEGMENTS := 128
const RADIAL_STEPS := 16
const GROUND_CLEARANCE := 0.075
const ZONE_SHADER := preload("res://Scripts/World/safe_zone_surface.gdshader")

var is_player_inside: Callable
var marker: Node3D

func setup(radius: float, contains_player: Callable, terrain_height := Callable(), entire_room := false) -> void:
	is_player_inside = contains_player
	marker = Node3D.new()
	marker.name = "ZoneMarker"
	add_child(marker)

	var disk := MeshInstance3D.new()
	disk.mesh = _make_disk(radius, terrain_height)
	var material := ShaderMaterial.new()
	material.shader = ZONE_SHADER
	disk.material_override = material
	disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.add_child(disk)

	var label := Label3D.new()
	label.text = "SAFE ZONE\nSeluruh ruangan" if entire_room else "SAFE ZONE"
	label.position = Vector3(0, 2.8, 0)
	label.font_size = 36
	label.pixel_size = 0.004
	label.modulate = Color(0.55, 0.92, 1.0, 0.95)
	label.outline_size = 5
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.add_child(label)
	_update_visibility()

func _process(_delta: float) -> void:
	_update_visibility()

func _update_visibility() -> void:
	if marker:
		marker.visible = is_player_inside.is_valid() and is_player_inside.call()

func _make_disk(radius: float, terrain_height: Callable) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	vertices.append(_ground_point(Vector2.ZERO, terrain_height))
	uvs.append(Vector2(0.5, 0.5))
	for ring in range(1, RADIAL_STEPS + 1):
		var fraction := float(ring) / RADIAL_STEPS
		for segment in range(SEGMENTS):
			var direction := Vector2.from_angle(TAU * segment / SEGMENTS)
			vertices.append(_ground_point(direction * fraction * radius, terrain_height))
			uvs.append(Vector2(0.5, 0.5) + direction * fraction * 0.5)
			var current := 1 + (ring - 1) * SEGMENTS + segment
			var next := 1 + (ring - 1) * SEGMENTS + (segment + 1) % SEGMENTS
			if ring == 1:
				indices.append_array(PackedInt32Array([0, current, next]))
			else:
				var inner := current - SEGMENTS
				var inner_next := next - SEGMENTS
				indices.append_array(PackedInt32Array([inner, current, next, inner, next, inner_next]))

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _ground_point(offset: Vector2, terrain_height: Callable) -> Vector3:
	var height := GROUND_CLEARANCE
	if terrain_height.is_valid():
		var ground_position := position + Vector3(offset.x, 0, offset.y)
		height += float(terrain_height.call(ground_position.x, ground_position.z)) - position.y
	return Vector3(offset.x, height, offset.y)
