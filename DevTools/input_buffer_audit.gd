extends Node3D

func _ready():
	$MeleeEnemy.set_physics_process(false)
	$RangedEnemy.set_physics_process(false)
	var player = $Player
	Global.equipment["main_weapon"] = ""
	for i in range(20): await get_tree().physics_frame
	_click(true)
	await get_tree().physics_frame
	_click(false)
	var first_seq = player.player_combat._attack_seq
	for i in range(23): await get_tree().physics_frame
	_click(true)
	await get_tree().physics_frame
	_click(false)
	for i in range(30): await get_tree().physics_frame
	print("BUFFER first=", first_seq, " after=", player.player_combat._attack_seq)
	get_tree().quit()

func _click(pressed: bool):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	Input.parse_input_event(event)
