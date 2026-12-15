extends Node3D

func _ready():
	await get_tree().physics_frame
	var player = $Player
	$MeleeEnemy.set_physics_process(false)
	$RangedEnemy.set_physics_process(false)
	var camera = player.get_node("Camera3D")
	camera.rotation_degrees.y = 90.0
	await get_tree().physics_frame
	var expected = -camera.global_basis.z
	expected.y = 0
	expected = expected.normalized()
	var start = player.global_position
	Input.action_press("move_up")
	for i in range(30):
		await get_tree().physics_frame
	Input.action_release("move_up")
	var displacement = player.global_position - start
	displacement.y = 0
	print("MOVEMENT forward dot=", displacement.normalized().dot(expected), " distance=", displacement.length())
	for i in range(5):
		await get_tree().physics_frame
	var stopped_at = player.global_position
	for i in range(10):
		await get_tree().physics_frame
	var stopped_delta = player.global_position - stopped_at
	stopped_delta.y = 0
	print("MOVEMENT released distance=", stopped_delta.length())
	Input.action_press("move_up")
	Input.action_press("move_right")
	await get_tree().physics_frame
	var diagonal = player.player_movement._get_camera_relative_input()
	print("MOVEMENT diagonal magnitude=", diagonal.length())
	Input.action_release("move_up")
	Input.action_release("move_right")
	Input.action_press("move_up")
	Input.action_press("run")
	for i in range(30):
		await get_tree().physics_frame
	print("MOVEMENT run state=", player.state_machine.get_current_node(), " velocity=", Vector2(player.velocity.x, player.velocity.z).length(), " target=", player.run_speed * player.global_movement_scale, " animation_speed=", player.animation_player.speed_scale)
	Input.action_release("run")
	Input.action_release("move_up")
	print("MOVEMENT done")
	get_tree().quit()
