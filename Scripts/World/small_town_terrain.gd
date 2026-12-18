@tool
extends StaticBody3D

const MIN_X := -35.0
const MIN_Z := -36.35
const STEP := 0.5
const COLUMNS := 141
const ROWS := 145
const GROUND_TEXTURE := preload("res://Assets/Maps/Texture/Ground085_1K-PNG_Color.png")
const STONE_TEXTURE := preload("res://Assets/Maps/Texture/Rock030_1K-PNG_Color.png")
const TERRAIN_SHADER := preload("res://Scripts/World/small_town_terrain.gdshader")

# Level ground under the five building footprints and at the cave mouth, with blended shoulders.
const LEVEL_PADS := [
	[Vector2(-9.0, -8.0), Vector2(3.05, 2.67), 1.27],
	[Vector2(8.4, -8.0), Vector2(2.93, 2.66), 1.12],
	[Vector2(-9.88, 2.0), Vector2(3.57, 2.67), 0.52],
	[Vector2(8.8, 2.3), Vector2(2.83, 2.58), 0.56],
	[Vector2(-8.4, 12.2), Vector2(2.43, 2.40), -0.03],
	[Vector2(0.0, -21.7), Vector2(9.2, 4.6), 1.47],
]

# Each lane stores the plaza end, doorstep end, bend and half-width.
const SIDE_LANES := [
	[Vector2(-0.8, -4.5), Vector2(-9.03, -5.56), 0.80, 0.85],
	[Vector2(0.8, -5.7), Vector2(8.44, -5.55), 0.77, 0.88],
	[Vector2(-1.7, 4.0), Vector2(-8.85, 4.55), 0.93, 0.93],
	[Vector2(2.1, 4.06), Vector2(8.08, 4.56), 0.91, 0.90],
	[Vector2(-0.78, 16.62), Vector2(-8.89, 14.50), -0.48, 0.80],
]


func _ready() -> void:
	var terrain_mesh := _make_mesh()
	var surface := MeshInstance3D.new()
	surface.name = "Surface"
	surface.mesh = terrain_mesh
	surface.material_override = make_surface_material()
	add_child(surface)

	var collision := CollisionShape3D.new()
	collision.name = "SurfaceCollision"
	collision.shape = terrain_mesh.create_trimesh_shape()
	add_child(collision)


static func make_surface_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TERRAIN_SHADER
	material.set_shader_parameter("ground_texture", GROUND_TEXTURE)
	material.set_shader_parameter("stone_texture", STONE_TEXTURE)
	return material


static func height_at(x: float, z: float) -> float:
	var point := Vector2(x, z)
	var grade := 1.52 - 2.32 * smoothstep(-23.0, 30.0, z)
	grade += 0.24 * sin(z * 0.17 + 0.30) * smoothstep(-20.0, -13.0, z)
	var relief := 0.27 * sin(x * 0.34 + z * 0.17) + 0.19 * cos(x * 0.17 - z * 0.39)
	relief += 2.60 * _mound(point, Vector2(-22, -4), Vector2(10, 11))
	relief += 1.82 * _mound(point, Vector2(-24, 15), Vector2(10, 7.5))
	relief += 2.44 * _mound(point, Vector2(21, -11), Vector2(9, 10))
	relief += 1.64 * _mound(point, Vector2(17, -26), Vector2(7.5, 7.5))
	relief += 1.30 * _mound(point, Vector2(27, 20), Vector2(8, 9))
	relief -= 1.53 * _mound(point, Vector2(16.5, 17), Vector2(8, 10))
	relief -= 0.74 * _mound(point, Vector2(-14, 24), Vector2(9, 8))
	var height := grade + relief * lerpf(0.16, 1.0, smoothstep(2.0, 7.0, absf(x - _road_center(z))))

	var plaza_blend := smoothstep(4.45, 6.85, point.distance_to(Vector2(3.25, 0.2)))
	height = lerpf(0.56, height, plaza_blend)
	for pad in LEVEL_PADS:
		var offset: Vector2 = (point - pad[0]).abs() - pad[1]
		var edge_distance := offset.max(Vector2.ZERO).length()
		height = lerpf(pad[2], height, smoothstep(0.0, 3.2, edge_distance))
	return height


static func _mound(point: Vector2, center: Vector2, spread: Vector2) -> float:
	return exp(-((point - center) / spread).length_squared())


static func _road_center(z: float) -> float:
	var curve := 1.05 * sin((z + 17.0) * 0.23) * smoothstep(-20.0, -13.0, z)
	return curve + 1.66 * smoothstep(13.0, 30.0, z)


static func road_distance_at(point: Vector2) -> float:
	var width := 1.95 + 0.22 * sin(point.y * 0.42 + 0.4) + 0.15 * sin(point.y * 0.66)
	var entrance_cap := maxf(-20.25 - point.y, 0.0)
	var distance := Vector2(point.x - _road_center(point.y), entrance_cap).length() - width
	if absf(point.x) > 11.0 or point.y < -9.0 or point.y > 19.0:
		return distance
	var square := _ellipse_distance(point - Vector2(0.72, 1.4), Vector2(5.65, 4.55))
	var shop_apron := _ellipse_distance(point - Vector2(-3.95, 4.45), Vector2(3.25, 1.86))
	distance = _soft_union(distance, square, 1.40)
	distance = _soft_union(distance, shop_apron, 1.05)
	for lane in SIDE_LANES:
		var start: Vector2 = lane[0]
		var finish: Vector2 = lane[1]
		var fraction := clampf(inverse_lerp(start.x, finish.x, point.x), 0.0, 1.0)
		var center := start.lerp(finish, fraction)
		center.y += sin(fraction * PI) * float(lane[2])
		var half_width := float(lane[3]) * (1.0 + 0.11 * sin(fraction * TAU + 0.4))
		distance = _soft_union(distance, point.distance_to(center) - half_width, 0.71)
	return distance


static func _ellipse_distance(point: Vector2, radius: Vector2) -> float:
	return ((point / radius).length() - 1.0) * minf(radius.x, radius.y)


static func _soft_union(first: float, second: float, blend: float) -> float:
	var overlap := maxf(blend - absf(first - second), 0.0) / blend
	return minf(first, second) - overlap * overlap * blend * 0.25


func _make_mesh() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	vertices.resize(COLUMNS * ROWS)
	normals.resize(vertices.size())
	colors.resize(vertices.size())
	indices.resize((COLUMNS - 1) * (ROWS - 1) * 6)
	for row in ROWS:
		var z := MIN_Z + row * STEP
		for column in COLUMNS:
			var x := MIN_X + column * STEP
			var index := row * COLUMNS + column
			vertices[index] = Vector3(x, height_at(x, z), z)
			colors[index] = Color(clampf(0.5 + road_distance_at(Vector2(x, z)) / 5.0, 0.0, 1.0), 0, 0)
	for row in ROWS:
		for column in COLUMNS:
			var index := row * COLUMNS + column
			var left := vertices[row * COLUMNS + maxi(column - 1, 0)]
			var right := vertices[row * COLUMNS + mini(column + 1, COLUMNS - 1)]
			var north := vertices[maxi(row - 1, 0) * COLUMNS + column]
			var south := vertices[mini(row + 1, ROWS - 1) * COLUMNS + column]
			normals[index] = (south - north).cross(right - left).normalized()
			if row < ROWS - 1 and column < COLUMNS - 1:
				var face := (row * (COLUMNS - 1) + column) * 6
				# Godot uses clockwise winding for front-facing polygons.
				indices[face] = index
				indices[face + 1] = index + 1
				indices[face + 2] = index + COLUMNS
				indices[face + 3] = index + 1
				indices[face + 4] = index + COLUMNS + 1
				indices[face + 5] = index + COLUMNS
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
