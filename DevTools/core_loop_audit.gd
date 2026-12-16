extends "res://DevTools/core_loop_arena.gd"

func _ready() -> void:
	await get_tree().physics_frame
	var player = $Player
	var goblin = $FirstGoblin
	if not _check(player.level == 1 and player.current_exp == 0 and player.stat_points == 0,
			"Fighter starts at level 1 with no EXP or stat points"):
		return

	var attack_before: int = player.physical_attack
	player.global_position = goblin.global_position + Vector3(0, 0, 1.5)
	goblin.take_damage(goblin.max_health)
	# Simulate a second hit arriving before the dead enemy leaves the scene.
	goblin.take_damage(goblin.max_health)
	await get_tree().create_timer(1.5).timeout
	if not _check(player.enemies_killed == 1 and player.level == 2
			and player.current_exp == 0 and player.stat_points == 1,
			"One death awards one EXP pickup, one level and one stat point"):
		return

	var menu = preload("res://Scenes/UI/character_menu.tscn").instantiate()
	add_child(menu)
	menu.setup(player)
	menu.find_child("BtnUpSTR", true, false).pressed.emit()
	menu._confirm_stats()
	if not _check(player.stat_points == 0 and player.physical_attack == attack_before + 2,
			"Spending the point on STR raises physical attack by two"):
		return

	var defense_before: int = player.physical_defense
	menu._equip_item("armor", "leather_armor")
	if not _check(Global.equipment["armor"] == "leather_armor"
			and not Global.inventory.has("leather_armor") and player.physical_defense > defense_before,
			"Equipping Leather Armor consumes the inventory entry and raises defense"):
		return
	menu._unequip_item("armor")
	if not _check(Global.equipment["armor"].is_empty()
			and Global.inventory.get("leather_armor") == 1 and player.physical_defense == defense_before,
			"Unequipping restores inventory and defense"):
		return

	Global.current_class = "scout"
	Global.inventory["practice_long_bow"] = 1
	menu._equip_item("main_weapon", "practice_long_bow")
	player.stat_points = 1
	menu.setup(player)
	var bow_attack_before: int = player.physical_attack
	if not _check(menu.ui_details["Atk"].text.to_int() == bow_attack_before,
			"Longbow ATK in the character menu matches combat ATK"):
		return
	menu.find_child("BtnUpDEX", true, false).pressed.emit()
	if not _check(menu.ui_details["Atk"].text.to_int() == bow_attack_before + 2
			and player.physical_attack == bow_attack_before,
			"DEX previews two more longbow ATK before applying the point"):
		return
	menu._confirm_stats()
	if not _check(player.physical_attack == bow_attack_before + 2
			and menu.ui_details["Atk"].text.to_int() == player.physical_attack,
			"Applying DEX produces the previewed longbow ATK"):
		return
	await get_tree().process_frame
	get_tree().quit()

func _check(passed: bool, message: String) -> bool:
	if passed:
		print("CORE LOOP PASS - ", message)
	else:
		push_error("CORE LOOP FAIL - " + message)
		get_tree().quit(1)
	return passed
