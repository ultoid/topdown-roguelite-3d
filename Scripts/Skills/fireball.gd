extends Area3D

var damage: int = 10
var aoe_radius: float = 0.6
var roll_critical: Callable


func _ready() -> void:
	collision_layer = 0
	collision_mask = 5
	var shape := CylinderShape3D.new()
	shape.radius = aoe_radius
	shape.height = 2.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)

	var blast := CSGCylinder3D.new()
	blast.radius = aoe_radius
	blast.height = 0.1
	blast.material = _make_material(Color(1.0, 0.4, 0.0, 0.8))
	add_child(blast)
	var tween := create_tween()
	tween.tween_property(blast, "radius", aoe_radius * 1.2, 0.1)
	tween.tween_property(blast.material, "albedo_color:a", 0.0, 0.3)
	tween.tween_callback(queue_free)

	await get_tree().create_timer(0.05).timeout
	_deal_damage()

	var scorch := CSGCylinder3D.new()
	scorch.radius = aoe_radius
	scorch.height = 0.02
	scorch.material = _make_material(Color(0.1, 0.1, 0.1, 0.6))
	get_parent().add_child(scorch)
	scorch.global_position = global_position + Vector3.UP * 0.02

	var scorch_tween := scorch.create_tween()
	scorch_tween.tween_property(scorch.material, "albedo_color:a", 0.0, 12.0)
	scorch_tween.tween_callback(scorch.queue_free)


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _deal_damage() -> void:
	var targets := {}
	for body in get_overlapping_bodies():
		targets[body] = true
	for area in get_overlapping_areas():
		if area is EnemyHurtbox:
			targets[area.enemy] = true

	var hit_enemy := false
	for target in targets:
		if not is_instance_valid(target) or not target.is_in_group("Enemy") or not target.has_method("take_damage"):
			continue
		var elements := ["api"]
		var hit_damage: int = roll_critical.call(damage, elements) if roll_critical.is_valid() else damage
		var reduced_damage := EnemyHurtbox.damage_after_defense(target, hit_damage, EnemyHurtbox.DamageType.MAGIC)
		target.take_damage(reduced_damage, global_position, elements)
		preload("res://Scripts/Enemy/enemy_detection.gd").alert_from_projectile(target)
		hit_enemy = true

	if hit_enemy:
		var player := get_tree().get_first_node_in_group("Player")
		if player and player.has_method("apply_camera_shake"):
			player.apply_camera_shake(4.0, 0.15)
