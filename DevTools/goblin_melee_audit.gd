extends "res://DevTools/core_loop_arena.gd"

@onready var player = $Player
@onready var goblin = $FirstGoblin
var failed := false

func _ready() -> void:
	await _frames(12)
	var start: Vector3 = player.global_position
	_key(KEY_A, true)
	await _frames(4)
	_key(KEY_A, false)
	_check(player.global_position.x < start.x - 0.02, "Move begins within four physics frames")
	await _frames(4)
	var released_x: float = player.global_position.x
	await _frames(4)
	_check(is_equal_approx(player.global_position.x, released_x), "Movement stops after release")

	goblin.set_physics_process(false)
	goblin.current_health = 200
	player.critical_chance = 0.0
	for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		_place_player()
		var hp: int = goblin.current_health
		_mouse(button, true)
		await _frames(3)
		# Headless runs have no OS mouse position. Aim at the Goblin once input starts the attack.
		player.last_direction = Vector3.FORWARD
		_mouse(button, false)
		_check(player.is_attacking and not player.sword_hitbox_area.is_active
			and goblin.current_health == hp, "Attack starts promptly and has a windup")
		await _frames(20)
		_check(goblin.current_health == hp - player.current_attack_damage, "Hit window damages the Goblin")
		await _frames(54)
		_check(goblin.current_health == hp - player.current_attack_damage
			and not player.is_attacking and not player.sword_hitbox_area.is_active,
			"One hit lands and the hitbox closes")

	_place_player()
	var hp: int = goblin.current_health
	player.current_energy = player.max_energy
	_mouse(MOUSE_BUTTON_LEFT, true)
	await _frames(3)
	_mouse(MOUSE_BUTTON_LEFT, false)
	var roll_energy: Array[float] = []
	player.energy_changed.connect(
		func(value: float, _maximum: float): roll_energy.append(value),
		CONNECT_ONE_SHOT
	)
	_key(KEY_W, true)
	_key(KEY_SPACE, true)
	await _frames(3)
	_key(KEY_SPACE, false)
	_key(KEY_W, false)
	_check(player.is_dashing and not player.is_attacking and not player.sword_hitbox_area.is_active,
		"Roll cancels an attack during windup")
	_check(not roll_energy.is_empty() and is_equal_approx(player.max_energy - roll_energy[0], 10.0)
		and player.current_dash_cooldown > 0.0, "Roll costs 10 EP and starts cooldown")
	await _frames(40)
	_check(goblin.current_health == hp and not player.sword_hitbox_area.is_active,
		"Cancelled attack never activates its hitbox")
	_check(not roll_energy.is_empty() and player.current_energy > roll_energy[0],
		"Energy recovers after paying the roll cost")
	var energy_before_retry: float = player.current_energy
	_key(KEY_W, true)
	_key(KEY_SPACE, true)
	await _frames(3)
	_key(KEY_SPACE, false)
	_key(KEY_W, false)
	_check(not player.is_dashing and player.current_dash_cooldown > 0.0
		and player.current_energy >= energy_before_retry, "Cooldown blocks a second roll without spending EP")

	await _goblin_strike(false, false)
	await _goblin_strike(true, false)
	await _goblin_strike(false, true)
	get_tree().quit(int(failed))

func _goblin_strike(roll: bool, wall: bool) -> void:
	_place_player()
	goblin.knockback_velocity = Vector3.ZERO
	goblin.attack_state = "idle"
	goblin.attack_cooldown = 0.0
	goblin.set_physics_process(true)
	player.current_dash_cooldown = 0.0
	player.current_energy = player.max_energy
	var hp: int = player.current_health
	var blocker: StaticBody3D
	if wall:
		blocker = StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.0, 2.0, 0.06)
		collision.shape = shape
		blocker.position = goblin.position + Vector3(0, 1, 0.52)
		blocker.add_child(collision)
		add_child(blocker)
	for tick in range(24):
		if goblin.attack_state == "lunging" and goblin.attack_time >= 0.18:
			break
		await _frames(1)
	_check(goblin.attack_state == "lunging" and player.current_health == hp,
		"Goblin swing has a windup before dealing damage")
	if roll:
		_key(KEY_W, true)
		_key(KEY_SPACE, true)
	await _frames(2)
	if roll:
		_key(KEY_W, false)
		_key(KEY_SPACE, false)
	for tick in range(18):
		if goblin.attack_time >= goblin.HIT_TIME:
			break
		await _frames(1)
	_check(goblin.attack_time >= goblin.HIT_TIME, "Goblin swing reaches its hit frame")
	if roll:
		var distance: float = player.global_position.distance_to(goblin.global_position)
		_check(distance <= goblin.ATTACK_REACH + goblin.player_radius
			and player.is_dashing and player.current_health == hp,
			"Roll protects while within reach of the Goblin swing")
	elif wall:
		_check(player.current_health == hp, "A wall blocks the Goblin swing")
	else:
		_check(player.current_health == hp - maxi(1, goblin.damage - player.physical_defense),
			"One Goblin swing damages an exposed player once")
	if is_instance_valid(blocker):
		blocker.queue_free()
	goblin.set_physics_process(false)
	await _frames(42)

func _place_player() -> void:
	player.global_position = goblin.global_position + Vector3(0, 0, 1.05)
	player.velocity = Vector3.ZERO
	player.knockback_velocity = Vector3.ZERO
	player.is_damaged = false
	player.last_direction = Vector3.FORWARD

func _frames(count: int) -> void:
	for tick in range(count):
		await get_tree().physics_frame

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)

func _mouse(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)

func _check(condition: bool, message: String) -> void:
	print("GOBLIN AUDIT ", "PASS " if condition else "FAIL ", message)
	failed = failed or not condition
