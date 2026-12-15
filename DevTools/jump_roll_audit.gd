extends Node3D

func _ready():
	var player = $Player
	$MeleeEnemy.set_physics_process(false)
	$RangedEnemy.set_physics_process(false)
	for i in range(60): await get_tree().physics_frame
	var start = player.global_position
	_key(KEY_SPACE, true)
	for i in range(5): await get_tree().physics_frame
	print("JUMPTEST active=", player.is_jumping, " dash=", player.is_dashing, " state=", player.state_machine.get_current_node(), " rise=", player.global_position.y - start.y)
	_key(KEY_SPACE, false)
	for i in range(110): await get_tree().physics_frame
	print("JUMPTEST landed=", player.is_on_floor(), " active=", player.is_jumping, " delta_y=", player.global_position.y - start.y)
	var roll_start = player.global_position
	_key(KEY_W, true)
	await get_tree().physics_frame
	_key(KEY_SPACE, true)
	for i in range(5): await get_tree().physics_frame
	print("ROLLTEST active=", player.is_dashing, " jump=", player.is_jumping, " state=", player.state_machine.get_current_node(), " distance=", player.global_position.distance_to(roll_start))
	_key(KEY_SPACE, false)
	_key(KEY_W, false)
	for i in range(60): await get_tree().physics_frame
	print("ROLLTEST complete=", not player.is_dashing, " distance=", player.global_position.distance_to(roll_start))
	get_tree().quit()

func _key(code: Key, pressed: bool):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
