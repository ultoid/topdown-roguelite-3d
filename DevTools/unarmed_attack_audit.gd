extends Node3D

func _ready():
	await get_tree().physics_frame
	var player = $Player
	var dummy = $DummyEnemy
	$MeleeEnemy.set_physics_process(false)
	$RangedEnemy.set_physics_process(false)
	Global.equipment["main_weapon"] = ""
	player.global_position = Vector3(0, 0, 1.2)
	player.critical_chance = 0
	await get_tree().physics_frame
	var before = dummy.current_health
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	Input.parse_input_event(event)
	for i in range(4): await get_tree().physics_frame
	print("UNARMED TEST basic_state=", player.state_machine.get_current_node(), " attacking=", player.is_attacking)
	event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = false
	Input.parse_input_event(event)
	for i in range(80): await get_tree().physics_frame
	print("UNARMED TEST basic_damage=", before - dummy.current_health, " expected=", player.physical_attack, " complete=", not player.is_attacking)
	dummy.global_position = Vector3.ZERO
	dummy.knockback_velocity = Vector3.ZERO
	dummy.velocity = Vector3.ZERO
	await get_tree().physics_frame
	before = dummy.current_health
	player.current_energy = player.max_energy
	event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	Input.parse_input_event(event)
	for i in range(4): await get_tree().physics_frame
	print("UNARMED TEST heavy_state=", player.state_machine.get_current_node(), " attacking=", player.is_attacking)
	event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = false
	Input.parse_input_event(event)
	for i in range(100): await get_tree().physics_frame
	print("UNARMED TEST heavy_damage=", before - dummy.current_health, " expected=", player.physical_attack * 2, " complete=", not player.is_attacking)
	get_tree().quit()
