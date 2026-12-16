extends Node3D

func _ready() -> void:
	var player = $Player
	var melee = $MeleeEnemy
	var ranged = $RangedEnemy
	var boss = $BossEnemy
	var hud = $BossHUD
	melee.set_physics_process(false)
	ranged.set_physics_process(false)
	boss.set_physics_process(false)
	await get_tree().process_frame
	if melee.health_display.sprite.visible or ranged.health_display.sprite.visible or hud.visible:
		_fail("Health bars should initially be hidden")
		return
	for enemy in [melee, ranged]:
		var hp: int = enemy.current_health
		enemy.take_damage(5)
		await get_tree().process_frame
		if not enemy.health_display.sprite.visible or enemy.hp_bar.value != hp - 5:
			_fail("Damage did not reveal and update an enemy bar")
			return
		enemy.health_display.remaining = 0.0
		player.locked_target = enemy
		await get_tree().process_frame
		if not enemy.health_display.sprite.visible:
			_fail("Targeted enemy bar was hidden")
			return
		player.locked_target = null
		await get_tree().process_frame
		if enemy.health_display.sprite.visible:
			_fail("Enemy bar did not hide after timeout")
			return
	player.global_position = boss.global_position + Vector3(0, 0, 4)
	await get_tree().process_frame
	if not hud.visible or hud.name_label.text != boss.boss_name:
		_fail("Boss HUD did not appear on approach")
		return
	boss.take_damage(10)
	if hud.health_bar.value != boss.current_health:
		_fail("Boss HUD did not update")
		return
	boss.take_damage(10000)
	await get_tree().process_frame
	if is_instance_valid(hud) and hud.visible:
		_fail("Boss HUD remained visible after defeat")
		return
	print("ENEMY HEALTH HUD AUDIT PASS: damage, target, timeout and boss")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error("ENEMY HEALTH HUD AUDIT FAIL: " + message)
	get_tree().quit(1)
