extends Node3D

const AURA_SHADER := preload("res://Scripts/Skills/endure_aura.gdshader")

var _material := ShaderMaterial.new()
var _elapsed := 0.0


func _ready() -> void:
	_material.shader = AURA_SHADER
	var shell := SphereMesh.new()
	shell.radial_segments = 48
	shell.rings = 24
	var aura := MeshInstance3D.new()
	aura.mesh = shell
	aura.material_override = _material
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura.position.y = 0.76
	aura.scale = Vector3(1.48, 1.76, 1.38)
	add_child(aura)
	_spawn_sparks()
	_spawn_ring()
	_update_material()


func _process(delta: float) -> void:
	_elapsed += delta
	_update_material()


func _update_material() -> void:
	var flash := 1.25 * (1.0 - smoothstep(0.02, 0.28, _elapsed))
	_material.set_shader_parameter(&"intensity", 0.66 + flash + 0.08 * sin(_elapsed * 6.0))
	_material.set_shader_parameter(&"elapsed", _elapsed)


func _spawn_sparks() -> void:
	var spark := BoxMesh.new()
	spark.size = Vector3(0.022, 0.11, 0.022)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	spark.material = material
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.13, 0.65, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.63, 0.14, 0.0), Color(1.0, 0.86, 0.40, 1.0), Color(1.0, 0.48, 0.08, 0.8), Color(1.0, 0.32, 0.03, 0.0)])
	var particles := CPUParticles3D.new()
	particles.amount = 32
	particles.lifetime = 0.78
	particles.preprocess = 0.30
	particles.position.y = 0.22
	particles.mesh = spark
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.local_coords = true
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	particles.emission_ring_axis = Vector3.UP
	particles.emission_ring_radius = 0.63
	particles.emission_ring_inner_radius = 0.41
	particles.emission_ring_height = 0.20
	particles.direction = Vector3.UP
	particles.spread = 10.0
	particles.gravity = Vector3(0.0, 0.55, 0.0)
	particles.initial_velocity_min = 1.05
	particles.initial_velocity_max = 1.92
	particles.scale_amount_min = 0.46
	particles.scale_amount_max = 1.2
	particles.color_ramp = fade
	add_child(particles)


func _spawn_ring() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.46
	mesh.outer_radius = 0.51
	mesh.ring_segments = 8
	mesh.rings = 48
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(1.0, 0.67, 0.17, 0.85)
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.055
	add_child(ring)
	var burst := create_tween().set_parallel()
	burst.tween_property(ring, "scale", Vector3(3.15, 0.65, 3.15), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	burst.tween_property(material, "albedo_color:a", 0.0, 0.35)
	burst.chain().tween_callback(ring.queue_free)
