extends MeshInstance3D

const AIM_SHADER := preload("res://Scripts/Skills/bow_aim_indicator.gdshader")
const HALF_WIDTH := 0.56

var _material := ShaderMaterial.new()


func _ready() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for uv: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]:
		surface.set_uv(uv)
		surface.add_vertex(Vector3(lerpf(-HALF_WIDTH, HALF_WIDTH, uv.x), 0.0, -uv.y))
	mesh = surface.commit()
	_material.shader = AIM_SHADER
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func point_along(origin: Vector3, direction: Vector3, shot_range: float, charge_fraction: float) -> void:
	var orientation := Basis.looking_at(direction, Vector3.UP)
	global_transform = Transform3D(orientation * Basis.from_scale(Vector3(1.0, 1.0, shot_range)), origin)
	_material.set_shader_parameter(&"range_meters", shot_range)
	_material.set_shader_parameter(&"charge_level", charge_fraction)
