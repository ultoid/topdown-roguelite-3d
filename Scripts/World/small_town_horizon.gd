@tool
extends Node3D

const Terrain := preload("res://Scripts/World/small_town_terrain.gd")
const FROM_TREE_PACK := [
	[
		preload("res://Assets/tree_pack_1.1/models/tree05.fbx"),
		preload("res://Assets/tree_pack_1.1/textures/tree05.png"),
	],
	[
		preload("res://Assets/tree_pack_1.1/models/tree11.fbx"),
		preload("res://Assets/tree_pack_1.1/textures/tree11.png"),
	],
	[
		preload("res://Assets/tree_pack_1.1/models/tree19.fbx"),
		preload("res://Assets/tree_pack_1.1/textures/tree19.png"),
	],
]
const RING_SCALES := [
	1.0, 1.10, 1.23, 1.39, 1.58, 1.80, 2.05, 2.33, 2.65, 2.98, 3.35,
	3.76, 4.18, 4.68, 5.22, 5.87, 6.62, 7.51, 8.57, 9.75, 11.10, 12.8,
]
const CENTER := Vector2(0, -0.35)
# Visible trunk radii at the base of the three unscaled models.
const TRUNK_BASE_RADII := [0.62, 0.48, 0.72]


func _ready() -> void:
	var edge := _village_perimeter()
	var ground := _make_rings(edge)
	var landscape := MeshInstance3D.new()
	landscape.name = "DistantHills"
	landscape.mesh = _make_mesh(ground, edge.size())
	landscape.material_override = Terrain.make_surface_material()
	landscape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(landscape)
	_add_forest(ground, edge.size())


func _village_perimeter() -> PackedVector2Array:
	var edge := PackedVector2Array()
	var min_x := Terrain.MIN_X
	var min_z := Terrain.MIN_Z
	var max_x := min_x + (Terrain.COLUMNS - 1) * Terrain.STEP
	var max_z := min_z + (Terrain.ROWS - 1) * Terrain.STEP
	# Share the exact terrain border, with no overlap or gaps between the meshes.
	for column in range(Terrain.COLUMNS - 1):
		edge.append(Vector2(min_x + column * Terrain.STEP, min_z))
	for row in range(Terrain.ROWS - 1):
		edge.append(Vector2(max_x, min_z + row * Terrain.STEP))
	for column in range(Terrain.COLUMNS - 1):
		edge.append(Vector2(max_x - column * Terrain.STEP, max_z))
	for row in range(Terrain.ROWS - 1):
		edge.append(Vector2(min_x, max_z - row * Terrain.STEP))
	return edge


func _make_rings(edge: PackedVector2Array) -> PackedVector3Array:
	var vertices := PackedVector3Array()
	vertices.resize(edge.size() * RING_SCALES.size())
	for index in edge.size():
		var edge_point := edge[index]
		var radial := edge_point - CENTER
		var direction := radial.normalized()
		var angle := direction.angle()
		var edge_height := Terrain.height_at(edge_point.x, edge_point.y)
		vertices[index] = Vector3(edge_point.x, edge_height, edge_point.y)
		for ring in range(1, RING_SCALES.size()):
			var scale: float = RING_SCALES[ring]
			var radius := lerpf(radial.length(), 38.0, smoothstep(1.10, 3.1, scale)) * scale
			var point := CENTER + direction * radius
			var distance := point.distance_to(edge_point)
			var relief := _ridge_height(point, angle, radius)
			var height := lerpf(edge_height, relief, smoothstep(0.0, 24.0, distance))
			vertices[ring * edge.size() + index] = Vector3(point.x, height, point.y)
	return vertices


func _ridge_height(point: Vector2, angle: float, radius: float) -> float:
	var rolling := 1.7 * sin(point.x * 0.083 + point.y * 0.046)
	rolling += 1.35 * cos(point.x * 0.056 - point.y * 0.075)
	rolling += 0.66 * sin(point.x * 0.157 + point.y * 0.109)
	var ridge := 102.0 + 14.0 * sin(angle * 3.0 + 0.2) + 9.0 * sin(angle * 7.0)
	var ridge_height := 13.0 + 5.0 * sin(angle * 5.0) + 5.5 * absf(cos(angle * 9.0 + 1.6))
	var mountains := 204.0 + 26.0 * cos(angle * 4.0 + 0.4) + 13.0 * sin(angle * 7.0)
	var mountains_height := 39.0 + 12.0 * cos(angle * 3.0 - 0.7) + 7.0 * absf(sin(angle * 13.0))
	var farther := 333.0 + 33.0 * sin(angle * 5.0)
	var farther_height := 55.0 + 18.0 * cos(angle * 6.0 + 1.1)
	# A valley toward the southwest keeps the horizon open behind the cottage.
	var valley := smoothstep(0.81, 0.995, Vector2.from_angle(angle).dot(Vector2(-0.912, 0.410)))
	var near_relief := _ridge(radius, ridge, 25.0) * ridge_height * (1.0 - 0.52 * valley)
	var middle_relief := _ridge(radius, mountains, 40.0) * mountains_height * (1.0 - 0.32 * valley)
	return rolling + near_relief + middle_relief + _ridge(radius, farther, 55.0) * farther_height


func _ridge(radius: float, center: float, width: float) -> float:
	var offset := (radius - center) / width
	return exp(-offset * offset)


func _make_mesh(vertices: PackedVector3Array, edge_size: int) -> ArrayMesh:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	builder.set_smooth_group(0)
	for index in vertices.size():
		var vertex := vertices[index]
		var point := Vector2(vertex.x, vertex.z)
		var inner_vertex := vertices[index % edge_size]
		var blend_distance := vertex.distance_to(inner_vertex)
		var path := 1.0
		if point.y >= 34.0:
			var path_edge := clampf(0.5 + Terrain.road_distance_at(point) / 5.0, 0.0, 1.0)
			path = lerpf(path_edge, 1.0, smoothstep(1.0, 11.0, blend_distance))
		builder.set_color(Color(path, smoothstep(7.0, 48.0, blend_distance), 0.0))
		builder.add_vertex(vertex)
	for ring in range(RING_SCALES.size() - 1):
		for index in edge_size:
			var next := (index + 1) % edge_size
			var inner := ring * edge_size
			var outer := inner + edge_size
			builder.add_index(inner + index)
			builder.add_index(outer + index)
			builder.add_index(inner + next)
			builder.add_index(inner + next)
			builder.add_index(outer + index)
			builder.add_index(outer + next)
	builder.generate_normals()
	return builder.commit()


func _add_forest(vertices: PackedVector3Array, edge_size: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 83171
	var placements: Array[Vector3] = []
	var species: Array = [[], [], []]
	# Sample inside the same triangles as the rendered hillside so trunks meet the ground.
	for ring in range(8):
		for index in range(ring * 7 % 13, edge_size, 10):
			var sample := (index + rng.randi_range(0, 8)) % edge_size
			var next := (sample + 1) % edge_size
			var inner := ring * edge_size
			var outer := inner + edge_size
			var a := vertices[inner + sample]
			var b := vertices[outer + sample]
			var c := vertices[inner + next]
			var point := _triangle_point(a, b, c, rng)
			if rng.randf() < 0.31 or (point.z > 35.0 and point.z < 56.0 and absf(point.x - 2.0) < 5.3):
				continue
			if not _has_tree_space(placements, point):
				continue
			placements.append(point)
			var scale := rng.randf_range(0.37, 0.70)
			var orientation := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3(scale, scale, scale))
			var variant := rng.randi_range(0, species.size() - 1)
			var normal := (b - a).cross(c - a)
			var slope := Vector2(normal.x, normal.z).length() / maxf(absf(normal.y), 0.001)
			var embed := 0.08 + float(TRUNK_BASE_RADII[variant]) * scale * slope
			species[variant].append(Transform3D(orientation, point - Vector3.UP * embed))
	for index in species.size():
		_add_tree_batch(index, species[index])


func _triangle_point(a: Vector3, b: Vector3, c: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var first := rng.randf()
	var second := rng.randf()
	if first + second > 1.0:
		first = 1.0 - first
		second = 1.0 - second
	return a + first * (b - a) + second * (c - a)


func _has_tree_space(placements: Array[Vector3], point: Vector3) -> bool:
	for other in placements:
		if Vector2(point.x - other.x, point.z - other.z).length_squared() < 30.25:
			return false
	return true


func _add_tree_batch(index: int, placements: Array) -> void:
	var asset: PackedScene = FROM_TREE_PACK[index][0]
	var prototype := asset.instantiate() as Node3D
	var source := prototype.get_child(0) as MeshInstance3D
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = source.mesh
	instances.instance_count = placements.size()
	for instance in placements.size():
		instances.set_instance_transform(instance, placements[instance] * source.transform)
	prototype.free()

	var material := StandardMaterial3D.new()
	material.albedo_texture = FROM_TREE_PACK[index][1]
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.42
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 1.0
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	var visual := MultiMeshInstance3D.new()
	visual.name = "FarTrees%d" % (index + 1)
	visual.multimesh = instances
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
