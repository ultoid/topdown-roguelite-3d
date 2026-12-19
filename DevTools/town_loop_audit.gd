extends SceneTree

const Maps := preload("res://Scripts/World/map_transfer.gd")
const TITLE := "res://Scenes/UI/title_screen.tscn"
const OPTIONS := "Panel/Margin/VBox/Options/"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var state = root.get_node("Global")
	var save_path := "user://town-audit-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	state.character_save_path = save_path
	change_scene_to_file(TITLE)
	await scene_changed
	current_scene.get_node("Menu/NewGame").pressed.emit()
	await scene_changed
	var town := current_scene
	var player = town.get_node("Player")
	if town.scene_file_path != Maps.TOWN:
		return _fail("New Game did not load the town")
	var building_names := ["inn", "elder_hall", "general_shop", "smithy", "pioneer_cottage"]
	for index in building_names.size():
		var house := town.get_node_or_null("Houses/House%d" % (index + 1))
		if house == null or house.scene_file_path != "res://Scenes/World/TownBuildings/%s.tscn" % building_names[index]:
			return _fail("Town did not load the modular %s" % building_names[index])
	var intro = town.get_node("TownIntro")
	Engine.time_scale = 4.0
	var intro_timeout := create_timer(35.0)
	while not is_instance_valid(intro.continue_button) and intro_timeout.time_left > 0:
		await process_frame
	if not is_instance_valid(intro.continue_button):
		return _fail("Elder dialogue did not open")
	intro.continue_button.pressed.emit()
	intro.continue_button.pressed.emit()
	var menu := intro.get_node_or_null("ClassChangerMenu")
	if not menu or not menu.selection_required:
		return _fail("Elder did not require a class choice")
	menu.btn_fighter.pressed.emit()
	while not intro.dialogue.visible and intro_timeout.time_left > 0:
		await process_frame
	if not intro.dialogue.visible or not intro.dialogue_text.text.contains("Gua Minotaur"):
		return _fail("Elder did not explain the dungeon")
	intro.continue_button.pressed.emit()
	while town.has_node("TownIntro") and intro_timeout.time_left > 0:
		await process_frame
	Engine.time_scale = 1.0
	if town.has_node("TownIntro") or not player.can_process():
		return _fail("Town intro did not return control to the player")
	if state.equipment["main_weapon"] != "practice_sword" or state.inventory.get("potion") != 5:
		return _fail("Town did not prepare initial equipment and supplies")
	if town.can_save_game(player):
		return _fail("Town save unlocked outside Aria's safe zone")

	var conversation := _talk(player, "VillagerWoman").get_child(-1) as AcceptDialog
	if not conversation or not conversation.visible or not "gua" in conversation.dialog_text:
		return _fail("Villager dialogue is missing")
	conversation.confirmed.emit()
	await process_frame
	player.current_health = 9
	player.current_mana = 4
	player.current_energy = 5
	var inn := _talk(player, "Inn").get_child(-1) as ConfirmationDialog
	if not inn or not inn.visible:
		return _fail("Inn confirmation is missing")
	inn.confirmed.emit()
	if player.current_health != player.max_health or player.current_mana != player.max_mana or player.current_energy != player.max_energy:
		return _fail("Inn did not restore all resources")
	town.get_node("Inn").get_child(-1).confirmed.emit()
	await process_frame

	_talk(player, "Elder")
	town.get_node("ClassChangerMenu/Panel/VBoxContainer/BtnScout").pressed.emit()
	await process_frame
	if state.current_class != "scout" or state.equipment["main_weapon"] != "practice_long_bow" or state.inventory.get("practice_sword") != 1:
		return _fail("Class change did not equip the owned starter or keep the old weapon")

	player.add_coin(200)
	_talk(player, "GeneralShop")
	var shop = town.get_node("ShopMenu")
	var items := "Panel/HBox/LeftPanel/ScrollContainer/VBoxContainer"
	shop.get_node(items).get_child(0).pressed.emit()
	if state.inventory.get("potion") != 6 or player.coins != 190:
		return _fail("General Shop did not sell a Potion")
	shop.get_node("Panel/TopBar/BtnSell").pressed.emit()
	shop.get_node(items).get_child(0).pressed.emit()
	if state.inventory.get("potion") != 5 or player.coins != 195:
		return _fail("General Shop did not buy back the Potion")
	shop.get_node("Panel/TopBar/BtnCancel").pressed.emit()
	await process_frame
	_talk(player, "Armorer")
	shop = town.get_node("ShopMenu")
	shop.get_node(items).get_child(5).pressed.emit()
	if state.inventory.get("leather_armor") != 1 or player.coins != 75:
		return _fail("Equipment Shop did not sell Leather Armor")
	if not shop.get_node(items).get_child(3).disabled:
		return _fail("Equipment Shop allowed an unaffordable purchase")
	shop.get_node("Panel/TopBar/BtnCancel").pressed.emit()
	await process_frame

	player.current_health = 35
	_talk(player, "Aria")
	var aria := town.get_node("AriaServices")
	if not town.can_save_game(player) or aria.get_node(OPTIONS + "Heal").visible or not aria.get_node(OPTIONS + "Save").visible:
		return _fail("Aria showed the wrong town services")
	aria.get_node(OPTIONS + "Save").pressed.emit()
	var saved: Dictionary = state.CharacterSave.read_checkpoint(save_path, state)
	if saved.error != OK or saved.document.checkpoint != state.CharacterSave.CHECKPOINT_TOWN:
		return _fail("Aria did not write the town checkpoint")
	paused = false
	change_scene_to_file(TITLE)
	await scene_changed
	current_scene.get_node("Menu/LoadGame").pressed.emit()
	await scene_changed
	town = current_scene
	player = town.get_node("Player")
	if town.scene_file_path != Maps.TOWN or player.current_health != 35 or player.coins != 75 or state.current_class != "scout":
		return _fail("Town checkpoint did not restore the character")

	var guard := _talk(player, "Guard").get_child(-1) as ConfirmationDialog
	if not guard or not "Minotaur" in guard.dialog_text:
		return _fail("Dungeon guard did not explain the dungeon")
	guard.canceled.emit()
	await process_frame
	var cave := _talk(player, "CaveEntrance").get_child(-1) as ConfirmationDialog
	if not cave or cave.ok_button_text != "Masuk dungeon":
		return _fail("Cave does not offer dungeon transfer")
	cave.confirmed.emit()
	await scene_changed
	var dungeon = current_scene
	if dungeon.scene_file_path != Maps.DUNGEON or dungeon.enemies.size() != 12 or dungeon.player.current_health != 35 or dungeon.player.coins != 75:
		return _fail("Cave transfer did not preserve the character in a fresh dungeon")
	if not dungeon.debug_start_boss():
		return _fail("Could not start boss for the return trip audit")
	await dungeon.get_node("BovianIntro").finished
	dungeon.boss.take_damage(10000)
	await scene_changed
	if current_scene.scene_file_path != Maps.REST_ROOM:
		return _fail("Victory did not lead to the rest room")
	player = current_scene.get_node("Player")
	var rewarded_coins: int = player.coins
	var rewarded_exp: int = player.current_exp
	_talk(player, "Aria")
	var back_to_town: Button = current_scene.get_node("AriaServices/" + OPTIONS + "Town")
	if not back_to_town.visible:
		return _fail("Victory did not offer a return to town")
	back_to_town.pressed.emit()
	await scene_changed
	player = current_scene.get_node("Player")
	if current_scene.scene_file_path != Maps.TOWN or player.coins != rewarded_coins or player.current_exp != rewarded_exp:
		return _fail("Returning to town lost the dungeon reward")
	if rewarded_coins <= 75 or state.inventory.get("leather_armor") != 1:
		return _fail("Returning to town lost the purchased armor or victory coins")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	print("TOWN LOOP AUDIT PASS: five houses, dialogue, inn, class, both shops, town save, cave and return")
	quit()

func _talk(player: Node3D, npc_name: String) -> Node3D:
	var npc := current_scene.get_node(npc_name) as Node3D
	player.global_position = npc.global_position + Vector3(0, 0, 1.5)
	player._try_interact()
	return npc

func _fail(message: String) -> void:
	push_error("TOWN LOOP AUDIT FAIL: " + message)
	quit(1)
