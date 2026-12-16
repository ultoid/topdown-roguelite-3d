extends "res://DevTools/core_loop_arena.gd"

var failed := false

func _ready() -> void:
	var player = $Player
	var goblin = $FirstGoblin
	$SecondGoblin.queue_free()
	goblin.set_physics_process(false)
	Global.equipment["main_weapon"] = ""
	player.critical_chance = 0.0
	goblin.current_health = 1000
	await _frames(12)
	player.global_position = goblin.global_position + Vector3(0, 0, 4.0)
	player.velocity = Vector3.ZERO
	await _frames(3)
	var start: Vector3 = player.global_position
	var health: int = goblin.current_health
	player.attack(true)
	await _frames(8)
	_check(player.global_position.y > start.y + 0.02 and player.global_position.distance_to(goblin.global_position) < 4.0, "Nearby enemy triggers a jump towards it")
	await _frames(30)
	_check(goblin.current_health < health, "Jump kick hits the target")
	await _frames(30)
	player.global_position = goblin.global_position + Vector3(0, 0, 7.0)
	player.velocity = Vector3.ZERO
	await _frames(3)
	start = player.global_position
	player.attack(true)
	await _frames(20)
	_check(player.global_position.distance_to(start) < 0.05, "Outside range the kick stays in place")
	await _frames(40)
	player.global_position = goblin.global_position + Vector3(0, 0, 4.0)
	player.velocity = Vector3.ZERO
	var wall := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4, 3, 0.3)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	wall.position = goblin.global_position + Vector3(0, 1.5, 2.0)
	wall.add_child(collision)
	add_child(wall)
	await _frames(3)
	start = player.global_position
	player.attack(true)
	await _frames(20)
	_check(player.global_position.distance_to(start) < 0.05, "A wall prevents target acquisition")
	get_tree().quit(int(failed))

func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func _check(condition: bool, message: String) -> void:
	print("KICK LEAP AUDIT ", "PASS " if condition else "FAIL ", message)
	failed = failed or not condition
