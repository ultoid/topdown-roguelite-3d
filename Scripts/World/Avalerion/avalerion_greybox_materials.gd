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


# ==============================================================================
# Industry-standard out-of-bounds visual buffers & distant vista proxies
# (all non-colliding so portal triggers stay at the exact playable perimeter)
# ==============================================================================

static func add_bridge_buffer(
	parent: Node3D,
	node_name: String,
	start_pos: Vector3,
	dir_vec: Vector3,
	length: float = 34.0,
	width: float = 12.0,
	gold_width: float = 4.0,
	end_y_offset: float = 0.0
) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	var flat_dir := Vector3(dir_vec.x, 0.0, dir_vec.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	var side := Vector3(-flat_dir.z, 0.0, flat_dir.x)
	var end_pos := start_pos + flat_dir * length + Vector3(0.0, end_y_offset, 0.0)
	var rail_off := width * 0.5 - 0.35

	add_ramp(root, "Deck", start_pos, end_pos, width, "bridge", 0.95, false)
	if gold_width > 0.1:
		add_ramp(root, "Gold", start_pos + Vector3(0.0, 0.04, 0.0), end_pos + Vector3(0.0, 0.04, 0.0), gold_width, "ceremonial", 0.04, false)
	add_ramp(root, "RailL", start_pos + side * rail_off + Vector3(0.0, 1.15, 0.0), end_pos + side * rail_off + Vector3(0.0, 1.15, 0.0), 0.7, "road", 1.3, false)
	add_ramp(root, "RailR", start_pos - side * rail_off + Vector3(0.0, 1.15, 0.0), end_pos - side * rail_off + Vector3(0.0, 1.15, 0.0), 0.7, "road", 1.3, false)

	for frac in [0.28, 0.68]:
		var t: float = float(frac)
		var p := start_pos.lerp(end_pos, t)
		add_box(root, "PierL_%d" % int(t * 100.0), Vector3(p.x, -1.2, p.z) + side * (rail_off - 0.5), Vector3(2.0, 3.2, 2.0), "wall", false)
		add_box(root, "PierR_%d" % int(t * 100.0), Vector3(p.x, -1.2, p.z) - side * (rail_off - 0.5), Vector3(2.0, 3.2, 2.0), "wall", false)
		add_crystal_lantern(root, "LanternL_%d" % int(t * 100.0), p + side * (rail_off - 0.25))
		add_crystal_lantern(root, "LanternR_%d" % int(t * 100.0), p - side * (rail_off - 0.25))

	parent.add_child(root)
	return root


static func add_road_buffer(
	parent: Node3D,
	node_name: String,
	start_pos: Vector3,
	dir_vec: Vector3,
	length: float = 38.0,
	road_width: float = 11.0,
	gold_width: float = 3.6,
	flanking_mat: String = "grass",
	flanking_span: float = 84.0
) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = start_pos
	var flat_dir := Vector3(dir_vec.x, 0.0, dir_vec.z).normalized()
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	root.rotation.y = atan2(flat_dir.x, flat_dir.z)

	var half_l := length * 0.5
	add_box(root, "FlankGround", Vector3(0.0, -0.5, half_l), Vector3(flanking_span, 1.0, length), flanking_mat, false)
	if flanking_mat != "road":
		add_box(root, "RoadDeck", Vector3(0.0, 0.02, half_l), Vector3(road_width, 0.04, length), "road", false)
	if gold_width > 0.1:
		add_box(root, "GoldStrip", Vector3(0.0, 0.06, half_l), Vector3(gold_width, 0.04, length), "ceremonial", false)

	for dz_raw in [10.0, 24.0]:
		var dz: float = float(dz_raw)
		if dz < length - 2.0:
			add_crystal_lantern(root, "LanternL_%d" % int(dz), Vector3(-road_width * 0.5 - 0.6, 0.0, dz))
			add_crystal_lantern(root, "LanternR_%d" % int(dz), Vector3(road_width * 0.5 + 0.6, 0.0, dz))
			if flanking_mat == "grass":
				add_cypress_tree(root, "CypressL_%d" % int(dz), Vector3(-road_width * 0.5 - 5.5, 0.0, dz + 2.0), 1.15, false)
				add_cypress_tree(root, "CypressR_%d" % int(dz), Vector3(road_width * 0.5 + 5.5, 0.0, dz + 2.0), 1.15, false)

	parent.add_child(root)
	return root


static func add_arx_distant_vista(parent: Node3D, node_name: String, center: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = center

	# Low-poly cliff island + terrace + citadel + Turris Lucis spire + golden barrier dome
	add_cylinder(root, "IslandCliff", Vector3(0.0, -0.76, 0.0), 31.6, 34.8, 4.0, "cliff", false, 20)
	add_cylinder(root, "IslandGrass", Vector3(0.0, 1.32, 0.0), 31.0, 31.0, 0.36, "grass", false, 24)
	add_cylinder(root, "CitadelTerrace", Vector3(0.0, 2.5, 0.0), 20.5, 20.5, 2.0, "road", false, 24)
	add_box(root, "LowerKeep", Vector3(0.0, 9.0, 0.0), Vector3(22.0, 11.0, 17.0), "landmark", false)
	add_box(root, "UpperKeep", Vector3(0.0, 16.5, 0.0), Vector3(14.5, 6.5, 12.5), "roof", false)
	for sx in [-9.5, 9.5]:
		for sz in [-7.5, 6.5]:
			add_cylinder(root, "Spire_%d_%d" % [int(sx), int(sz)], Vector3(sx, 14.5, sz), 1.6, 2.0, 14.0, "road", false, 10)
			add_cylinder(root, "Cap_%d_%d" % [int(sx), int(sz)], Vector3(sx, 23.0, sz), 0.15, 1.8, 3.6, "ceremonial", false, 10)
	add_cylinder(root, "TurrisShaft", Vector3(0.0, 20.0, 0.0), 3.0, 3.8, 25.0, "road", false, 8)
	add_cylinder(root, "TurrisBalcony", Vector3(0.0, 29.5, 0.0), 4.8, 4.2, 1.2, "ceremonial", false, 10)
	add_box(root, "TurrisWingW", Vector3(-2.4, 33.8, 0.0), Vector3(1.1, 6.2, 1.6), "ceremonial", false)
	add_box(root, "TurrisWingE", Vector3(2.4, 33.8, 0.0), Vector3(1.1, 6.2, 1.6), "ceremonial", false)
	add_cylinder(root, "TurrisOrb", Vector3(0.0, 33.5, 0.0), 1.35, 1.35, 2.4, "crystal", false, 12)
	add_barrier_dome(root, "BarrierDome", Vector3(0.0, 1.5, 0.0), 40.5)

	parent.add_child(root)
	return root


static func add_quadrant_distant_vista(parent: Node3D, node_name: String, center: Vector3, yaw: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = center
	root.rotation.y = yaw

	# City terrace deck + quay + ivory-marble skyline cluster + glowing crystal dome (starts cleanly at local Z = 0)
	add_box(root, "CityDeck", Vector3(0.0, -0.5, 19.0), Vector3(92.0, 1.0, 38.0), "road", false)
	add_box(root, "QuayFace", Vector3(0.0, -1.15, -0.8), Vector3(92.0, 2.2, 1.6), "cliff", false)
	add_box(root, "CentralAisle", Vector3(0.0, 0.03, 19.0), Vector3(4.6, 0.05, 38.0), "ceremonial", false)
	# Flanking monumental halls
	add_box(root, "HallL", Vector3(-18.0, 5.5, 16.0), Vector3(14.0, 11.0, 12.0), "landmark", false)
	add_box(root, "HallLRoof", Vector3(-18.0, 11.6, 16.0), Vector3(14.8, 1.2, 12.8), "roof", false)
	add_box(root, "HallR", Vector3(18.0, 5.5, 16.0), Vector3(14.0, 11.0, 12.0), "landmark", false)
	add_cylinder(root, "HallRDome", Vector3(18.0, 13.0, 16.0), 1.0, 5.2, 4.5, "crystal", false, 14)
	# Outer houses & curtain skyline
	for hx_raw in [-34.0, -28.0, 28.0, 34.0]:
		var hx: float = float(hx_raw)
		add_box(root, "House_%d" % int(hx), Vector3(hx, 3.8, 22.0), Vector3(9.0, 7.6, 8.5), "house", false)
	add_box(root, "DistantCurtainL", Vector3(-26.0, 4.5, 35.0), Vector3(38.0, 9.0, 3.2), "wall", false)
	add_box(root, "DistantCurtainR", Vector3(26.0, 4.5, 35.0), Vector3(38.0, 9.0, 3.2), "wall", false)
	add_cypress_tree(root, "CypressL", Vector3(-8.5, 0.0, 8.0), 1.2, false)
	add_cypress_tree(root, "CypressR", Vector3(8.5, 0.0, 8.0), 1.2, false)

	parent.add_child(root)
	return root


static func add_bastion_distant_vista(parent: Node3D, node_name: String, center: Vector3, yaw: float = 0.0, sea_bastion: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = center
	root.rotation.y = yaw

	if sea_bastion:
		add_box(root, "IslandRock", Vector3(0.0, -1.5, 18.0), Vector3(38.0, 2.2, 36.0), "cliff", false)
		add_box(root, "IslandDeck", Vector3(0.0, -0.5, 17.0), Vector3(36.0, 1.0, 34.0), "road", false)
	else:
		add_box(root, "BastionDeck", Vector3(0.0, -0.5, 18.0), Vector3(68.0, 1.0, 36.0), "road", false)

	# Fortified gatehouse + twin towers + crystal beacons
	add_box(root, "WallL", Vector3(-18.0, 4.5, 4.0), Vector3(24.0, 9.0, 3.6), "wall", false)
	add_box(root, "WallR", Vector3(18.0, 4.5, 4.0), Vector3(24.0, 9.0, 3.6), "wall", false)
	add_box(root, "GateLintel", Vector3(0.0, 8.0, 4.0), Vector3(12.0, 3.0, 3.8), "wall", false)
	add_box(root, "TowerL", Vector3(-7.6, 7.0, 4.0), Vector3(5.2, 14.0, 5.2), "wall", false)
	add_box(root, "TowerR", Vector3(7.6, 7.0, 4.0), Vector3(5.2, 14.0, 5.2), "wall", false)
	add_box(root, "BeaconL", Vector3(-7.6, 14.8, 4.0), Vector3(1.5, 1.6, 1.5), "crystal", false)
	add_box(root, "BeaconR", Vector3(7.6, 14.8, 4.0), Vector3(1.5, 1.6, 1.5), "crystal", false)
	add_box(root, "KeepHall", Vector3(0.0, 5.5, 20.0), Vector3(16.0, 11.0, 11.0), "landmark", false)

	parent.add_child(root)
	return root


static func add_world_horizon_vista(parent: Node3D, node_name: String, center: Vector3, yaw: float, theme: String) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = center
	root.rotation.y = yaw

	match theme:
		"arkananta":
			add_box(root, "RangeBase", Vector3(0.0, -0.5, 35.0), Vector3(160.0, 1.0, 70.0), "cliff", false)
			add_box(root, "PeakL", Vector3(-34.0, 12.0, 26.0), Vector3(36.0, 24.0, 24.0), "cliff", false)
			add_box(root, "PeakC", Vector3(4.0, 16.0, 38.0), Vector3(46.0, 32.0, 26.0), "cliff", false)
			add_box(root, "PeakR", Vector3(38.0, 11.0, 22.0), Vector3(34.0, 22.0, 24.0), "cliff", false)
		"astradipa":
			add_box(root, "ForestBase", Vector3(0.0, -0.5, 35.0), Vector3(160.0, 1.0, 70.0), "grass", false)
			for i in range(9):
				var fx := -40.0 + float(i) * 10.0
				var fz := 10.0 + float((i * 7) % 18)
				add_garden_tree(root, "Canopy_%d" % i, Vector3(fx, 0.0, fz), 1.7 + float(i % 3) * 0.35, false)
		"mandala":
			add_box(root, "PlainsBase", Vector3(0.0, -0.5, 35.0), Vector3(160.0, 1.0, 70.0), "grass", false)
			add_box(root, "DistantRoad", Vector3(0.0, 0.02, 35.0), Vector3(10.0, 0.04, 70.0), "road", false)
			add_box(root, "HillL", Vector3(-36.0, 2.5, 26.0), Vector3(36.0, 5.0, 28.0), "grass", false)
			add_box(root, "HillR", Vector3(36.0, 3.0, 30.0), Vector3(40.0, 6.0, 28.0), "grass", false)
			add_cypress_tree(root, "WayCypressL", Vector3(-11.0, 0.0, 14.0), 1.4, false)
			add_cypress_tree(root, "WayCypressR", Vector3(11.0, 0.0, 14.0), 1.4, false)
		"western_sea":
			# Distant rocky sea stacks & horizon light-sail fleet
			add_cylinder(root, "SeaStackL", Vector3(-28.0, 3.0, 22.0), 4.5, 9.0, 10.0, "cliff", false, 10)
			add_cylinder(root, "SeaStackR", Vector3(32.0, 4.0, 30.0), 5.0, 11.0, 12.0, "cliff", false, 10)
			for s_idx in range(2):
				var sx := -14.0 + float(s_idx) * 28.0
				var sz := 16.0 + float(s_idx) * 10.0
				add_box(root, "HorizonHull_%d" % s_idx, Vector3(sx, -1.3, sz), Vector3(3.4, 1.5, 10.0), "house", false)
				add_box(root, "HorizonSail_%d" % s_idx, Vector3(sx, 2.4, sz), Vector3(3.8, 4.2, 0.3), "crystal", false)

	parent.add_child(root)
	return root
