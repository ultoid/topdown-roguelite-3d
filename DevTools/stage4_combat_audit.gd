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
	var second_target = load("res://Scenes/Entities/dummy_enemy.tscn").instantiate()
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

	await _reset_positions(2.0)
	var fire_bolt: Dictionary = SkillDB.get_skill("fire_bolt")
	Global.unlocked_skills["fire_bolt"] = 1
	var skill_damage: int = SkillDB.get_skill_val("fire_bolt", "damages", 1)
	var unmitigated: int = player.magic_attack * 2 + skill_damage
	var before: int = dummy.current_health
	player.player_combat._execute_skill("fire_bolt", fire_bolt, dummy.global_position)
	await get_tree().create_timer(0.7).timeout
	if not _check(before - dummy.current_health == int(unmitigated * (1.0 - MAGIC_REDUCTION)),
			"Fire Bolt applies magic defense once"):
		return

	await _reset_positions(2.0)
	Global.unlocked_skills["aqua_blast"] = 1
	var aqua_blast: Dictionary = SkillDB.get_skill("aqua_blast")
	skill_damage = SkillDB.get_skill_val("aqua_blast", "damages", 1)
	unmitigated = int(player.magic_attack * 1.5) + skill_damage
	before = dummy.current_health
	player.player_combat._execute_skill("aqua_blast", aqua_blast, dummy.global_position)
	await get_tree().create_timer(0.8).timeout
	if not _check(before - dummy.current_health == int(unmitigated * (1.0 - MAGIC_REDUCTION)),
			"Aqua Blast applies magic defense once on the direct skill damage path"):
		return

	print("STAGE 4 COMBAT AUDIT PASS")
	get_tree().quit(0)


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
