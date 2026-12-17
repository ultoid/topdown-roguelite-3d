extends Node3D

# The entrance ring matches its five-unit save radius. The rest-room label
# explains that the entire room is safe, including outside the decorative ring.
func setup(radius: float, entire_room: bool = false) -> void:
 var material := StandardMaterial3D.new()
 material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 material.albedo_color = Color(0.16, 0.78, 1.0, 0.72)
 material.emission_enabled = true
 material.emission = Color(0.08, 0.6, 1.0)
 material.emission_energy_multiplier = 1.4
 _add_ring(radius, 0.045, 0.045, material)
 _add_ring(radius - 0.18, 0.012, 0.05, material)
 var label := Label3D.new()
 label.text = "SAFE ZONE\nSeluruh ruangan" if entire_room else "SAFE ZONE"
 label.position = Vector3(0, 2.8, 0)
 label.font_size = 36
 label.pixel_size = 0.004
 label.modulate = Color(0.55, 0.92, 1.0, 0.95)
 label.outline_size = 5
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 add_child(label)

func _add_ring(radius: float, thickness: float, height: float, material: Material) -> void:
 var mesh := TorusMesh.new()
 mesh.inner_radius = radius - thickness
 mesh.outer_radius = radius
 mesh.rings = 96
 mesh.ring_segments = 8
 var instance := MeshInstance3D.new()
 instance.mesh = mesh
 instance.material_override = material
 instance.position.y = height
 add_child(instance)
