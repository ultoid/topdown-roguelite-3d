extends Node3D

func _ready():
	var player = $Player
	var dummy = $DummyEnemy
	$MeleeEnemy.set_physics_process(false)
	$RangedEnemy.set_physics_process(false)
	for i in range(45): await get_tree().physics_frame
	player.global_position = Vector3(0, 0, 1.2)
	player.last_direction = Vector3.FORWARD
	player.critical_chance = 0
	player.current_attack_damage = 20
	var hitbox = player.sword_hitbox_area
	hitbox.manual_hit_radius = 1.5
	hitbox.hit_enemies.clear()
	var before = dummy.current_health
	hitbox._deal_damage(dummy)
	print("RULE forward_damage=", before - dummy.current_health)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2, 3, 0.1)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(0, 0, 0.6)
	add_child(wall)
	await get_tree().physics_frame
	hitbox.hit_enemies.clear()
	before = dummy.current_health
	hitbox._deal_damage(dummy)
	print("RULE through_wall_damage=", before - dummy.current_health)
	wall.queue_free()
	await get_tree().physics_frame
	dummy.global_position = Vector3(0, 0, 2.4)
	hitbox.hit_enemies.clear()
	before = dummy.current_health
	hitbox._deal_damage(dummy)
	print("RULE behind_damage=", before - dummy.current_health)
	var ranged = $RangedEnemy
	ranged.global_position = Vector3.ZERO
	await get_tree().physics_frame
	hitbox.hit_enemies.clear()
	var ranged_before = ranged.current_health
	hitbox._deal_damage(ranged)
	print("RULE ranged_damage=", ranged_before - ranged.current_health)
	dummy.global_position = Vector3.ZERO
	dummy.knockback_velocity = Vector3.ZERO
	player.is_dashing = true
	player.dash_timer = player.dash_duration * 0.5
	player.current_health = player.max_health
	player.take_damage(player.physical_defense + 10, Vector3.ZERO, "netral", 0)
	print("RULE roll_middle_damage=", player.max_health - player.current_health)
	player.dash_timer = player.dash_duration * 0.98
	player.take_damage(player.physical_defense + 10, Vector3.ZERO, "netral", 0)
	print("RULE roll_start_damage=", player.max_health - player.current_health)
	player.is_dashing = false
	player.is_attacking = true
	hitbox.is_active = true
	player.player_combat.cancel_attack()
	print("RULE cancelled_attack=", not player.is_attacking, " hitbox_active=", hitbox.is_active)
	var controls = Global.get_child(Global.get_child_count() - 1)
	print("RULE input_match_supported=", InputEventKey.new().has_method("is_match"))
	controls._set_open(true)
	print("RULE settings_open=", Global.controls_open, " paused=", get_tree().paused)
	controls._set_open(false)
	print("RULE settings_closed=", not Global.controls_open, " paused=", get_tree().paused)
	get_tree().quit()
