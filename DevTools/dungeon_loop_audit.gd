extends SceneTree

const DUNGEON := "res://Scenes/Dungeons/horde_dungeon.tscn"
const REST_ROOM := "res://Scenes/Dungeons/dungeon_rest_room.tscn"
const STARTER_WEAPONS := {
	"Fighter": "practice_sword",
	"Apprentice": "practice_staff",
	"Scout": "practice_long_bow",
}

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var chosen_class := "Fighter"
	var arguments := OS.get_cmdline_user_args()
	if not arguments.is_empty():
		chosen_class = arguments[0]
	if not STARTER_WEAPONS.has(chosen_class):
		return _fail("Class audit tidak dikenal: " + chosen_class)
	var globals = root.get_node("Global")
	globals.character_save_path = "user://dungeon-loop-audit-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	change_scene_to_file(DUNGEON)
	await scene_changed
	var dungeon = current_scene
	var player = dungeon.player
	if not globals.inventory.is_empty() or globals.equipment["main_weapon"] != "" or not dungeon.enemies.is_empty():
		return _fail("Pemain tidak mulai tanpa item atau musuh muncul sebelum onboarding")
	var start_depth: float = player.position.z
	await create_timer(0.7).timeout
	if player.position.z >= start_depth or player.process_mode != Node.PROCESS_MODE_DISABLED:
		return _fail("Cutscene masuk tidak menggerakkan player")
	await create_timer(3.7).timeout
	var menu = dungeon.get_node_or_null("AriaServices")
	if not menu or not paused or not menu.description.text.begins_with("Selamat datang"):
		return _fail("Aria tidak menyambut otomatis setelah cutscene")
	_option(menu, "Class").pressed.emit()
	var picker = dungeon.get_node_or_null("ClassChangerMenu")
	if not picker or picker.btn_close.visible:
		return _fail("Pilihan class awal tidak tersedia")
	picker.get_node("Panel/VBoxContainer/Btn" + chosen_class).pressed.emit()
	await process_frame
	await process_frame
	if paused or not dungeon.run_started or not dungeon.get_node("DungeonUI").visible or dungeon.enemies.size() != 12:
		return _fail("Dungeon tidak dimulai setelah memilih class")
	for enemy in dungeon.enemies:
		if not enemy.is_inside_tree():
			return _fail("Musuh dibuat tetapi tidak masuk scene")
	var starter_kit := {"potion": 5, "ether": 5, "energy_drink": 5}
	if globals.current_class != chosen_class.to_lower() or globals.equipment["main_weapon"] != STARTER_WEAPONS[chosen_class] or globals.inventory != starter_kit:
		return _fail("Class, senjata, atau potion awal salah")
	if player.move_and_collide(Vector3(0, 0, 12), true):
		return _fail("Gerbang menghalangi jalur masuk")
	player.current_health = player.max_health - 10
	player.player_input._use_quick_item(0)
	if player.current_health != player.max_health or globals.inventory["potion"] != 4:
		return _fail("Potion starter tidak dapat dipakai")
	if not dungeon.debug_start_boss():
		return _fail("Tidak dapat memulai pertarungan Minotaur")
	var intro = dungeon.get_node("BovianIntro")
	await intro.finished
	dungeon.boss.take_damage(10000)
	await scene_changed
	if current_scene.scene_file_path != REST_ROOM:
		return _fail("Kemenangan tidak memindahkan pemain ke ruang istirahat")
	player = current_scene.get_node("Player")
	if player.coins != 55 or globals.class_levels[chosen_class.to_lower()] == 1 or not get_nodes_in_group("Enemy").is_empty():
		return _fail("Hadiah kemenangan atau kondisi ruang istirahat salah")
	menu = _talk_to_aria(player)
	if not menu or not _option(menu, "Replay").visible or not _option(menu, "Class").visible or not _option(menu, "Save").visible or _option(menu, "Info").visible:
		return _fail("Layanan Aria di ruang istirahat salah")
	player.current_health = 1
	player.current_mana = 1
	player.current_energy = 1
	_option(menu, "Heal").pressed.emit()
	if player.current_health != player.max_health or player.current_mana != player.max_mana or player.current_energy != player.max_energy:
		return _fail("Aria tidak memulihkan HP, MP, dan EP")
	player.current_health = player.max_health - 6
	var prior_health: float = player.current_health
	var prior_level: int = player.level
	var prior_exp: int = player.current_exp
	_option(menu, "Replay").pressed.emit()
	await scene_changed
	dungeon = current_scene
	player = dungeon.player
	if dungeon.scene_file_path != DUNGEON or paused or not dungeon.run_started or dungeon.enemies.size() != 12 or not is_instance_valid(dungeon.boss_gate):
		return _fail("Dungeon tidak kembali ke gerbang dengan musuh baru")
	if globals.inventory["potion"] != 4 or player.coins != 55 or player.level != prior_level or player.current_exp != prior_exp or player.current_health != prior_health:
		return _fail("Progres sesi berubah saat mengulang")
	if dungeon.has_node("AriaServices") or globals.equipment["main_weapon"] != STARTER_WEAPONS[chosen_class]:
		return _fail("Onboarding terulang atau senjata hilang")
	menu = _talk_to_aria(player)
	if not menu or not _option(menu, "Class").visible or not _option(menu, "Heal").visible or not _option(menu, "Save").visible or not _option(menu, "Info").visible or _option(menu, "Replay").visible:
		return _fail("Layanan Aria di gerbang salah")
	_option(menu, "Info").pressed.emit()
	if not "Minotaur" in menu.description.text:
		return _fail("Informasi dungeon tidak tersedia")
	menu.back_button.pressed.emit()
	_option(menu, "Close").pressed.emit()
	await process_frame
	player.take_damage(10000)
	await create_timer(0.55).timeout
	var defeat = dungeon.get_node_or_null("GameOverHUD")
	if not paused or not is_instance_valid(defeat):
		return _fail("Game over tidak tersedia pada run berikutnya")
	defeat.btn_restart.pressed.emit()
	await scene_changed
	if paused or not current_scene.run_started or current_scene.enemies.size() != 12 or globals.inventory["potion"] != 4:
		return _fail("Coba Lagi mengulang onboarding atau kehilangan progres")
	player = current_scene.player
	if player.current_health != player.max_health or player.current_mana != player.max_mana or player.current_energy != player.max_energy:
		return _fail("HP, MP, atau EP tidak kembali penuh setelah Coba Lagi")
	print("DUNGEON LOOP AUDIT PASS: ", chosen_class, ", starter kit, victory, rest, replay, retry")
	quit(0)

func _talk_to_aria(player: CharacterBody3D) -> Node:
	var aria := current_scene.get_node("Aria") as Node3D
	player.global_position = aria.global_position + Vector3(0, 0, 2)
	player._try_interact()
	return current_scene.get_node_or_null("AriaServices")

func _option(menu: Node, option: String) -> Button:
	return menu.get_node("Panel/Margin/VBox/Options/" + option) as Button

func _fail(message: String) -> void:
	push_error("DUNGEON LOOP AUDIT FAIL: " + message)
	quit(1)
