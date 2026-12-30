extends Node3D

const SAMPLE_SECONDS := 6.0
const PHYSICAL_REDUCTION := 0.10
const MAGIC_REDUCTION := 0.20

@onready var player = $Player
@onready var dummy = $DummyEnemy


func _ready() -> void:
	dummy.set_physics_process(false)
	var hurtbox := EnemyHurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.add_child(dummy.get_node("CollisionShape3D").duplicate())
	dummy.add_child(hurtbox)
	await get_tree().physics_frame

	for setup in [
		["fighter", "practice_sword", 38, 57],
		["scout", "practice_long_bow", 30, 46],
		["apprentice", "practice_staff", 28, 43],
	]:
		var weapon: String = setup[1]
		_equip(setup[0], weapon)
		if not await _verify_basic(0.0, setup[2], weapon + " normal"):
			return
		if not await _verify_basic(100.0, setup[3], weapon + " critical"):
			return
		player.critical_chance = 0.0
		for distance in [2.0, 8.0, 12.0]:
			var sample := await _measure_repeated(distance)
			print("STAGE 4 DPS %s %.0f m: %d damage, %.1f DPS" % [
				weapon, distance, sample, sample / SAMPLE_SECONDS
			])

	hurtbox.physical_damage_reduction = PHYSICAL_REDUCTION
	hurtbox.magic_damage_reduction = MAGIC_REDUCTION
	_equip("scout", "practice_long_bow")
	if not await _verify_basic(0.0, 27, "physical basic with 10% defense"):
		return
	_equip("apprentice", "practice_staff")
	if not await _verify_basic(0.0, 22, "magic basic with 20% defense"):
		return
	var second_target = load("res://Scenes/Entities/Enemies/dummy_enemy.tscn").instantiate()
	add_child(second_target)
	second_target.set_physics_process(false)
	second_target.position = Vector3(0, 0, -0.8)
	for sample in [[0.0, 33, 42], [100.0, 52, 65]]:
		await _reset_positions(2.0)
		player.current_mana = player.max_mana
		player.critical_chance = sample[0]
		var primary_health: int = dummy.current_health
		var second_health: int = second_target.current_health
		player.player_combat.start_staff_heavy()
		await get_tree().create_timer(1.5).timeout
		if not _check(primary_health - dummy.current_health == sample[1]
				and second_health - second_target.current_health == sample[2],
				"Mana Blast hits each target once at %s%% critical and applies magic defense" % sample[0]):
			return
	second_target.queue_free()

	for chance in [0.0, 100.0]:
		if not await _verify_magic_skill("fire_bolt", chance, player.magic_attack * 2, 0.7):
			return
		if not await _verify_magic_skill("aqua_blast", chance, int(player.magic_attack * 1.5), 0.8):
			return
		if not await _verify_magic_skill("fireball", chance, int(player.magic_attack * 1.5), 0.5):
			return

	_equip("fighter", "practice_sword")
	await _reset_positions(2.0)
	Global.unlocked_skills["cyclone_sweep"] = 1
	Global.quick_skills[0] = "cyclone_sweep"
	player.current_energy = player.max_energy
	player.critical_chance = 100.0
	var before: int = dummy.current_health
	var raw_damage := int(int(player.physical_attack * 0.5) * player.critical_damage_multiplier)
	player._use_skill(0)
	await get_tree().create_timer(0.12).timeout
	if not _check(before - dummy.current_health == int(raw_damage * (1.0 - PHYSICAL_REDUCTION)),
			"Cyclone Sweep lands one critical hit from the quick slot before the next tick"):
		return
	await get_tree().create_timer(2.0).timeout

	_equip("scout", "practice_long_bow")
	await _reset_positions(2.0)
	Global.unlocked_skills["phantom_strike"] = 1
	player.critical_chance = 0.0
	var indicator := preload("res://Scenes/Skills/target_indicator.tscn").instantiate()
	indicator.single_target_node = dummy
	before = dummy.current_health
	raw_damage = int(SkillDB.get_skill_val("phantom_strike", "damages", 1) * 2 * player.critical_damage_multiplier)
	player._execute_skill("phantom_strike", SkillDB.get_skill("phantom_strike"), dummy.global_position, indicator)
	indicator.free()
	if not _check(before - dummy.current_health == int(raw_damage * (1.0 - PHYSICAL_REDUCTION))
			and player.critical_chance == 0.0 and "CRITICAL" not in player.atk_elements,
			"Phantom Strike uses its guaranteed critical without changing the player's stats or elements"):
		return

	print("STAGE 4 COMBAT AUDIT PASS")
	get_tree().quit(0)


func _verify_magic_skill(skill_id: String, chance: float, attack_damage: int, wait: float) -> bool:
	await _reset_positions(2.0)
	Global.unlocked_skills[skill_id] = 1
	player.critical_chance = chance
	var raw_damage: int = attack_damage + SkillDB.get_skill_val(skill_id, "damages", 1)
	if chance == 100.0:
		raw_damage = int(raw_damage * player.critical_damage_multiplier)
	var before: int = dummy.current_health
	player._execute_skill(skill_id, SkillDB.get_skill(skill_id), dummy.global_position)
	# Effects should use the stats from when the skill was cast.
	player.critical_chance = 100.0 - chance
	await get_tree().create_timer(wait).timeout
	var expected := int(raw_damage * (1.0 - MAGIC_REDUCTION))
	var actual: int = before - dummy.current_health
	return _check(actual == expected, "%s at %s%% critical with magic defense (%d / %d damage)" % [
		skill_id, chance, actual, expected
	])


func _equip(player_class: String, weapon: String) -> void:
	Global.current_class = player_class
	Global.equipment["main_weapon"] = weapon
	player.update_equipped_weapon()
	player.recalculate_stats()


func _reset_positions(distance: float) -> void:
	player.player_combat.cancel_attack()
	for child in get_children():
		if child is ArrowProjectile or child is PlayerProjectile:
			child.queue_free()
	dummy.global_position = Vector3.ZERO
	player.global_position = Vector3(0, 0, distance)
	player.velocity = Vector3.ZERO
	player.last_direction = Vector3.FORWARD
	player.sprite.rotation.y = PI
	player.combo_step = 1
	player.charge_attack_cooldown = 0.0
	await get_tree().physics_frame


func _click_basic() -> void:
	var click := InputEventAction.new()
	click.action = &"basic_attack"
	click.pressed = true
	player.player_input._unhandled_input(click)


func _verify_basic(chance: float, expected_damage: int, label: String) -> bool:
	await _reset_positions(2.0)
	player.critical_chance = chance
	var before: int = dummy.current_health
	_click_basic()
	await get_tree().create_timer(1.3).timeout
	var actual_damage: int = before - dummy.current_health
	return _check(actual_damage == expected_damage, "%s (%d / %d damage)" % [label, actual_damage, expected_damage])


func _measure_repeated(distance: float) -> int:
	await _reset_positions(distance)
	var before: int = dummy.current_health
	var frames := int(Engine.physics_ticks_per_second * SAMPLE_SECONDS)
	for i in frames:
		if not player.is_attacking:
			_click_basic()
		await get_tree().physics_frame
	return before - dummy.current_health


func _check(passed: bool, label: String) -> bool:
	if passed:
		print("STAGE 4 PASS ", label)
	else:
		push_error("STAGE 4 FAIL " + label)
		get_tree().quit(1)
	return passed
