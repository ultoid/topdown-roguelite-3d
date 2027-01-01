@tool
extends RefCounted
class_name AvalerionGreyboxMaterials

const SHADER_MARBLE := preload("res://Scripts/World/Avalerion/Shaders/avalerion_marble.gdshader")
const SHADER_WATER := preload("res://Scripts/World/Avalerion/Shaders/avalerion_water.gdshader")
const SHADER_WATERFALL := preload("res://Scripts/World/Avalerion/Shaders/avalerion_waterfall.gdshader")
const SHADER_CRYSTAL := preload("res://Scripts/World/Avalerion/Shaders/avalerion_crystal.gdshader")
const SHADER_DOME := preload("res://Scripts/World/Avalerion/Shaders/avalerion_barrier_dome.gdshader")

const TEX_GROUND := preload("res://Assets/Maps/Texture/Ground085_1K-PNG_Color.png")
const TEX_ROCK := preload("res://Assets/Maps/Texture/Rock030_1K-PNG_Color.png")
const TEX_PLASTER := preload("res://Assets/Maps/Town/plaster.png")
const TEX_ROOF := preload("res://Assets/Maps/Town/roof_tiles.png")
const TEX_TIMBER := preload("res://Assets/Maps/Town/timber.png")

const PALETTE := {
	"road": Color("#F0ECE1"),
	"ceremonial": Color("#E6C87A"),
	"bridge": Color("#E2DBCA"),
	"grass": Color("#5D965B"),
	"water": Color("#3B8CB8"),
	"waterfall": Color("#9AD8F2"),
	"cliff": Color("#7F8A93"),
	"wall": Color("#CFCBC0"),
	"landmark": Color("#E4CE92"),
	"house": Color("#EBE5D8"),
	"pavilion": Color("#58B4D4"),
	"crystal": Color("#D9F6FF"),
	"roof": Color("#DCD6C8"),
	"marble_floor": Color("#F6F3EA"),
	"wood": Color("#8B6849"),
	"carpet": Color("#DEC074"),
	"hearth": Color("#FF9D3B"),
	"foliage_dark": Color("#245935"),
	"foliage_mid": Color("#337345"),
	"foliage_light": Color("#4A8F56"),
	"bark": Color("#4E3829"),
	"door_active": Color(0.36, 0.90, 0.62, 0.50),
	"portal": Color(0.0, 0.898, 1.0, 0.40),
	"stub": Color(1.0, 0.596, 0.0, 0.60),
}

const MATERIAL_VERSION := 3

static var _cache: Dictionary = {}
static var _cache_version: int = 0


static func get_material(key: String) -> Material:
	if _cache_version != MATERIAL_VERSION:
		_cache.clear()
		_cache_version = MATERIAL_VERSION
	if _cache.has(key) and is_instance_valid(_cache[key]):
		return _cache[key]

	var mat: Material = _build_material(key)
	_cache[key] = mat
	return mat


static func _build_material(key: String) -> Material:
	match key:
		"water":
			var w := ShaderMaterial.new()
			w.shader = SHADER_WATER
			w.set_shader_parameter("deep_color", Color("#145C84"))
			w.set_shader_parameter("shallow_color", Color("#2F96B8"))
			w.set_shader_parameter("foam_color", Color("#DFF6FF"))
			w.set_shader_parameter("wave_speed", 0.55)
			w.set_shader_parameter("wave_scale", 0.36)
			return w
		"pavilion":
			var pw := ShaderMaterial.new()
			pw.shader = SHADER_WATER
			pw.set_shader_parameter("deep_color", Color("#1E7599"))
			pw.set_shader_parameter("shallow_color", Color("#47B5CE"))
			pw.set_shader_parameter("foam_color", Color("#E8FAFF"))
			pw.set_shader_parameter("wave_speed", 0.35)
			pw.set_shader_parameter("wave_scale", 0.60)
			return pw
		"waterfall":
			var wf := ShaderMaterial.new()
			wf.shader = SHADER_WATERFALL
			wf.set_shader_parameter("water_tint", Color("#56BCE0"))
			wf.set_shader_parameter("foam_tint", Color("#F5FCFF"))
			wf.set_shader_parameter("flow_speed", 2.4)
			return wf
		"crystal":
			var cr := ShaderMaterial.new()
			cr.shader = SHADER_CRYSTAL
			cr.set_shader_parameter("core_color", Color("#DFF7FF"))
			cr.set_shader_parameter("rim_color", Color("#FFEFA8"))
			cr.set_shader_parameter("glow_strength", 1.75)
			return cr
		"barrier_dome":
			var dm := ShaderMaterial.new()
			dm.shader = SHADER_DOME
			dm.set_shader_parameter("dome_color", Color("#FFEBA8"))
			dm.set_shader_parameter("base_alpha", 0.04)
			dm.set_shader_parameter("rim_alpha", 0.24)
			dm.set_shader_parameter("lattice_alpha", 0.07)
			return dm
		"road":
			return _make_marble(Color("#DDD6C4"), Color("#C4B99E"), Color("#9B907A"), 0.52, 0.44, 0.38, 0.0, 0.68, 0.04, TEX_PLASTER, 0.22, 0.38)
		"marble_floor":
			return _make_marble(Color("#E6E0D0"), Color("#CEC1A0"), Color("#A69878"), 0.48, 0.38, 0.40, 0.0, 0.38, 0.08, TEX_PLASTER, 0.20, 0.32)
		"ceremonial", "carpet":
			return _make_marble(Color("#D4B059"), Color("#E8CA7E"), Color("#9A7B32"), 0.65, 0.42, 0.32, 0.0, 0.44, 0.32, null, 0.2, 0.0)
		"bridge":
			return _make_marble(Color("#D0C7B2"), Color("#B8AC92"), Color("#8F846E"), 0.58, 0.48, 0.35, 0.0, 0.72, 0.05, TEX_ROCK, 0.24, 0.38)
		"wall":
			return _make_marble(Color("#C2BCB0"), Color("#A49E90"), Color("#7B766B"), 0.45, 0.50, 0.32, 0.0, 0.80, 0.04, TEX_ROCK, 0.25, 0.48)
		"cliff":
			return _make_marble(Color("#6A737A"), Color("#4E565C"), Color("#3C4247"), 0.25, 0.16, 0.48, 0.0, 0.92, 0.02, TEX_ROCK, 0.18, 0.65)
		"house":
			return _make_marble(Color("#DFD8C8"), Color("#C9BEA6"), Color("#A39780"), 0.48, 0.30, 0.26, 0.92, 0.74, 0.04, TEX_PLASTER, 0.26, 0.42)
		"landmark":
			return _make_marble(Color("#E0D0A8"), Color("#C8AC6B"), Color("#9D8346"), 0.45, 0.34, 0.32, 0.95, 0.60, 0.18, TEX_PLASTER, 0.24, 0.38)
		"roof":
			return _make_marble(Color("#C9C0AA"), Color("#B3A587"), Color("#8C7F66"), 0.75, 0.40, 0.22, 0.0, 0.72, 0.08, TEX_ROOF, 0.32, 0.55)
		"grass":
			return _make_marble(Color("#4E854B"), Color("#386A39"), Color("#2E582F"), 0.20, 0.0, 0.42, 0.0, 0.92, 0.0, TEX_GROUND, 0.22, 0.55)
		"wood":
			return _make_marble(Color("#7C5838"), Color("#5C3F27"), Color("#48301D"), 0.80, 0.26, 0.32, 0.0, 0.78, 0.04, TEX_TIMBER, 0.35, 0.62)

	var mat := StandardMaterial3D.new()
	var color: Color = PALETTE.get(key, Color(0.75, 0.75, 0.75, 1.0))
	mat.albedo_color = color
	mat.roughness = 0.86

	match key:
		"hearth":
			mat.roughness = 0.35
			mat.emission_enabled = true
			mat.emission = Color("#FF8A2B")
			mat.emission_energy_multiplier = 1.6
		"portal", "stub", "door_active":
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 1.0

	return mat


static func _make_marble(
	base_col: Color,
	vein_col: Color,
	grout_col: Color,
	tile_scale: float,
	grout_strength: float,
	vein_strength: float,
	cornice_bands: float,
	roughness_val: float,
	metallic_val: float,
	tex: Texture2D,
	tex_scale: float,
	tex_blend: float
) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = SHADER_MARBLE
	sm.set_shader_parameter("base_color", base_col)
	sm.set_shader_parameter("vein_color", vein_col)
	sm.set_shader_parameter("grout_color", grout_col)
	sm.set_shader_parameter("tile_scale", tile_scale)
	sm.set_shader_parameter("grout_strength", grout_strength)
	sm.set_shader_parameter("vein_strength", vein_strength)
	sm.set_shader_parameter("cornice_bands", cornice_bands)
	sm.set_shader_parameter("roughness_val", roughness_val)
	sm.set_shader_parameter("metallic_val", metallic_val)
	sm.set_shader_parameter("use_texture", tex != null)
	if tex != null:
		sm.set_shader_parameter("albedo_tex", tex)
	sm.set_shader_parameter("tex_scale", tex_scale)
	sm.set_shader_parameter("tex_blend", tex_blend)
	return sm


static func add_box(parent: Node3D, node_name: String, center: Vector3, size: Vector3, material_key: String, with_collision: bool = true, collision_layer: int = 1) -> Node3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = get_material(material_key)

	if not with_collision:
		mesh_instance.name = node_name
		mesh_instance.position = center
		parent.add_child(mesh_instance)
		return mesh_instance

	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = collision_layer
	body.collision_mask = 0

	mesh_instance.name = "Mesh"
	body.add_child(mesh_instance)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)

	parent.add_child(body)
	return body


static func add_overhead_box(parent: Node3D, node_name: String, center: Vector3, size: Vector3, material_key: String) -> void:
	var beam := add_box(parent, node_name, center, size, material_key, false) as MeshInstance3D
	if not Engine.is_editor_hint():
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


static func add_cylinder(parent: Node3D, node_name: String, center: Vector3, top_radius: float, bottom_radius: float, height: float, material_key: String, with_collision: bool = true, radial_segments: int = 24) -> Node3D:
	var mesh_instance := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = top_radius
	cyl.bottom_radius = bottom_radius
	cyl.height = height
	cyl.radial_segments = radial_segments
	mesh_instance.mesh = cyl
	mesh_instance.material_override = get_material(material_key)

	if not with_collision:
		mesh_instance.name = node_name
		mesh_instance.position = center
		parent.add_child(mesh_instance)
		return mesh_instance

	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0

	mesh_instance.name = "Mesh"
	body.add_child(mesh_instance)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var cyl_shape := CylinderShape3D.new()
	cyl_shape.radius = top_radius
	cyl_shape.height = height
	shape.shape = cyl_shape
	body.add_child(shape)

	parent.add_child(body)
	return body


static func add_invisible_blocker(parent: Node3D, node_name: String, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)

	parent.add_child(body)
	return body


static func add_ramp(parent: Node3D, node_name: String, start_pos: Vector3, end_pos: Vector3, width: float, material_key: String, thickness: float = 0.6, with_collision: bool = true) -> Node3D:
	var delta := end_pos - start_pos
	var horiz := Vector2(delta.x, delta.z)
	var horiz_len := horiz.length()
	var slope_len := delta.length()
	if slope_len <= 0.01:
		return Node3D.new()

	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(delta.x, delta.z)
	var pitch := -atan2(delta.y, maxf(horiz_len, 0.001))
	var drop_y := thickness * 0.5 / maxf(cos(pitch), 0.25)
	var size := Vector3(width, thickness, slope_len + 0.12)

	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = get_material(material_key)

	if not with_collision:
		mesh_instance.name = node_name
		mesh_instance.position = mid + Vector3(0.0, -drop_y, 0.0)
		mesh_instance.rotation = Vector3(pitch, yaw, 0.0)
		parent.add_child(mesh_instance)
		return mesh_instance

	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = mid + Vector3(0.0, -drop_y, 0.0)
	body.rotation = Vector3(pitch, yaw, 0.0)

	mesh_instance.name = "Mesh"
	body.add_child(mesh_instance)

	var shape := CollisionShape3D.new()
	shape.name = "Collision"
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)

	parent.add_child(body)
	return body


static func add_landmark_label(parent: Node3D, node_name: String, text: String, pos: Vector3, color: Color = Color(1.0, 0.96, 0.82, 1.0)) -> Label3D:
	var label := Label3D.new()
	label.name = node_name
	label.text = text
	label.position = pos
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.outline_size = 14
	label.pixel_size = 0.015
	label.modulate = color
	label.outline_modulate = Color(0.08, 0.09, 0.12, 0.95)
	parent.add_child(label)
	return label


static func add_crystal_lantern(parent: Node3D, node_name: String, base_pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = base_pos
	# Ornate marble plinth + gold collar + radiant Prabha Crystal prism + finial
	add_box(root, "Plinth", Vector3(0.0, 0.35, 0.0), Vector3(0.55, 0.7, 0.55), "road", false)
	add_cylinder(root, "Post", Vector3(0.0, 1.45, 0.0), 0.11, 0.16, 1.7, "road", false, 8)
	add_cylinder(root, "GoldCollar", Vector3(0.0, 2.32, 0.0), 0.28, 0.18, 0.22, "ceremonial", false, 8)
	add_cylinder(root, "Crystal", Vector3(0.0, 2.82, 0.0), 0.08, 0.26, 0.78, "crystal", false, 6)
	add_cylinder(root, "Finial", Vector3(0.0, 3.28, 0.0), 0.03, 0.16, 0.22, "ceremonial", false, 6)
	parent.add_child(root)
	return root


static func add_resonantia_pavilion(parent: Node3D, node_name: String, center: Vector3, radius: float = 4.2, use_courtyard_pool: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = center

	# The courtyard already has a circular pool and its own approach.
	if not use_courtyard_pool:
		add_box(root, "PoolRimOuter", Vector3(0.0, 0.12, 0.0), Vector3(radius * 2.35, 0.24, radius * 2.35), "road", false)
		add_box(root, "PoolTrimGold", Vector3(0.0, 0.26, 0.0), Vector3(radius * 2.08, 0.06, radius * 2.08), "ceremonial", false)
		add_box(root, "PoolWater", Vector3(0.0, 0.32, 0.0), Vector3(radius * 1.92, 0.06, radius * 1.92), "pavilion", false)
		add_ramp(root, "DeckApproach", Vector3(0.0, 0.0, radius * 1.35), Vector3(0.0, 0.66, radius * 0.74), 2.6, "road", 0.4)

	# Octagonal raised marble & gold meditation deck
	add_cylinder(root, "DeckBase", Vector3(0.0, 0.44, 0.0), radius * 0.76, radius * 0.76, 0.40, "marble_floor", true, 8)
	add_cylinder(root, "DeckInlay", Vector3(0.0, 0.67, 0.0), radius * 0.56, radius * 0.56, 0.05, "ceremonial", false, 8)

	# Six fluted marble columns with golden capitals
	var col_ring := radius * 0.62
	for i in range(6):
		var angle := TAU * float(i) / 6.0
		var col_pos := Vector3(cos(angle) * col_ring, 2.5, sin(angle) * col_ring)
		add_cylinder(root, "Pillar_%d" % i, col_pos, 0.18, 0.22, 3.8, "road", true, 10)
		add_cylinder(root, "Capital_%d" % i, col_pos + Vector3(0.0, 1.95, 0.0), 0.32, 0.20, 0.28, "ceremonial", false, 8)

	# Scalloped ivory-and-gold dome canopy + crystal spire finial
	add_cylinder(root, "CanopyRing", Vector3(0.0, 4.55, 0.0), radius * 0.78, radius * 0.82, 0.35, "ceremonial", false, 8)
	add_cylinder(root, "CanopyLower", Vector3(0.0, 5.15, 0.0), radius * 0.46, radius * 0.78, 0.95, "marble_floor", false, 8)
	add_cylinder(root, "CanopyUpper", Vector3(0.0, 5.95, 0.0), 0.12, radius * 0.46, 0.75, "ceremonial", false, 8)
	add_cylinder(root, "CanopyOrb", Vector3(0.0, 6.55, 0.0), 0.20, 0.20, 0.55, "crystal", false, 8)
	add_landmark_label(root, "Label", "Paviliun Resonantia", Vector3(0.0, 7.6, 0.0), Color("#D9F4FF"))

	parent.add_child(root)
	return root


static func add_cypress_tree(parent: Node3D, node_name: String, base_pos: Vector3, scale_factor: float = 1.0, with_collision: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = base_pos
	root.scale = Vector3.ONE * scale_factor

	add_cylinder(root, "Trunk", Vector3(0.0, 0.9, 0.0), 0.18, 0.26, 1.8, "bark", with_collision, 7)
	add_cylinder(root, "Tier1", Vector3(0.0, 2.3, 0.0), 0.58, 0.98, 2.0, "foliage_dark", false, 8)
	add_cylinder(root, "Tier2", Vector3(0.0, 3.85, 0.0), 0.36, 0.72, 1.9, "foliage_mid", false, 8)
	add_cylinder(root, "Tip", Vector3(0.0, 5.2, 0.0), 0.05, 0.40, 1.5, "foliage_light", false, 8)

	parent.add_child(root)
	return root


static func add_garden_tree(parent: Node3D, node_name: String, base_pos: Vector3, scale_factor: float = 1.0, with_collision: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = base_pos
	root.scale = Vector3.ONE * scale_factor

	add_cylinder(root, "Trunk", Vector3(0.0, 1.2, 0.0), 0.24, 0.36, 2.4, "bark", with_collision, 7)
	add_cylinder(root, "CanopyLow", Vector3(0.0, 2.9, 0.0), 1.55, 1.85, 1.5, "foliage_dark", false, 10)
	add_cylinder(root, "CanopyMid", Vector3(0.0, 4.1, 0.0), 1.05, 1.55, 1.4, "foliage_mid", false, 10)
	add_cylinder(root, "CanopyTop", Vector3(0.0, 5.1, 0.0), 0.25, 1.05, 0.9, "foliage_light", false, 10)

	parent.add_child(root)
	return root


static func add_barrier_dome(parent: Node3D, node_name: String, center: Vector3, radius: float = 42.0) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.position = center
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 48
	sphere.rings = 24
	mesh_instance.mesh = sphere
	mesh_instance.material_override = get_material("barrier_dome")
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh_instance)
	return mesh_instance
