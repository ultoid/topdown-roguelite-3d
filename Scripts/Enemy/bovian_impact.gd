extends Node3D

var radius := 2.25

func _ready() -> void:
	var ring_material := StandardMaterial3D.new()
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.albedo_color = Color(1.0, 0.64, 0.28, 0.85)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.88
	ring_mesh.outer_radius = 1.0
	ring_mesh.material = ring_material
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.position.y = 0.07
	ring.scale = Vector3(0.2, 0.2, 0.2)
	add_child(ring)

	var crack_material := StandardMaterial3D.new()
	crack_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crack_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crack_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	crack_material.albedo_color = Color(0.06, 0.035, 0.025, 0.9)
	var geometry := ImmediateMesh.new()
	geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES, crack_material)
	for branch in 10:
		var angle := TAU * branch / 10.0 + randf_range(-0.12, 0.12)
		var from := Vector3.ZERO
		for step in range(1, 5):
			var distance := radius * step / 4.0
			var direction := angle + randf_range(-0.15, 0.15)
			var to := Vector3(cos(direction) * distance, 0.0, sin(direction) * distance)
			var side := Vector3(-(to - from).z, 0.0, (to - from).x).normalized() * (0.045 * (1.0 - step / 5.0))
			geometry.surface_add_vertex(from + side)
			geometry.surface_add_vertex(from - side)
			geometry.surface_add_vertex(to + side)
			geometry.surface_add_vertex(to + side)
			geometry.surface_add_vertex(from - side)
			geometry.surface_add_vertex(to - side)
			from = to
	geometry.surface_end()
	var cracks := MeshInstance3D.new()
	cracks.mesh = geometry
	cracks.position.y = 0.04
	add_child(cracks)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * radius, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring_material, "albedo_color:a", 0.0, 0.45)
	tween.tween_property(crack_material, "albedo_color:a", 0.0, 0.6).set_delay(0.6)
	for i in 8:
		var chip := MeshInstance3D.new()
		var chip_mesh := BoxMesh.new()
		chip_mesh.size = Vector3(0.14, 0.14, 0.14)
		chip.mesh = chip_mesh
		chip.position.y = 0.1
		add_child(chip)
		var angle := TAU * i / 8.0 + randf_range(-0.2, 0.2)
		var end := Vector3(cos(angle) * radius * 0.75, 0.04, sin(angle) * radius * 0.75)
		tween.tween_property(chip, "position", end, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(chip, "scale", Vector3.ZERO, 0.35).set_delay(0.25)
	tween.chain().tween_callback(queue_free)
