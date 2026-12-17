extends SceneTree

const DUNGEON := "res://Scenes/Dungeons/horde_dungeon.tscn"
const REST_ROOM := "res://Scenes/Dungeons/dungeon_rest_room.tscn"
const AUDIT := "res://DevTools/character_save_audit.gd"
const TEST_PREFIX := "user://character-save-audit-"

var globals: Node
var path: String

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		_run_in_fresh_processes()
		return
	if arguments.size() != 2 or not arguments[1].begins_with(TEST_PREFIX) or arguments[1].get_file() != "character.json":
		return _fail("Jalur audit tidak valid")
	path = arguments[1]
	globals = root.get_node("Global")
	globals.character_save_path = path
	if arguments[0] in ["title_primary", "title_backup"]:
		await _check_title_checkpoint(arguments[0] == "title_backup")
		return
	change_scene_to_file(DUNGEON)
	await scene_changed
	var dungeon = current_scene
	match arguments[0]:
		"save":
			await _write_checkpoints(dungeon)
		"primary", "backup":
			_check_loaded_character(dungeon, arguments[0] == "backup")
		"corrupt", "future":
			await _check_unreadable_character(dungeon, arguments[0] == "future")
		_:
			return _fail("Mode audit tidak dikenal")

func _run_in_fresh_processes() -> void:
	var directory := TEST_PREFIX + "%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(directory) != OK:
		return _fail("Folder audit gagal dibuat")
	path = directory.path_join("character.json")
	var passed := _run_phase("save") and _run_phase("primary") and _run_phase("title_primary")
	if passed:
		passed = _write_fixture(path, '{"version":1,"character":{"coins":99999}}') and _run_phase("backup") and _run_phase("title_backup")
	if passed:
		DirAccess.remove_absolute(path + ".bak")
		passed = _run_phase("corrupt")
	if passed:
		passed = _write_fixture(path, '{"version":2,"character":{}}') and _run_phase("future")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path + ".bak"):
		DirAccess.remove_absolute(path + ".bak")
	DirAccess.remove_absolute(directory)
	if not passed:
		return _fail("Salah satu pemeriksaan simpan/muat gagal")
	print("CHARACTER SAVE AUDIT PASS: two Aria checkpoints, cold start, backup, corrupt and newer versions")
	quit()

func _run_phase(phase: String) -> bool:
	var output: Array = []
	var arguments := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--fixed-fps", "60", "--quit-after", "1200", "--script", AUDIT, "--", phase, path])
	var code := OS.execute(OS.get_executable_path(), arguments, output, true)
	var log := "".join(output)
	if code != 0 or not "CHECKPOINT PASS " + phase in log or "ERROR:" in log:
		print(log)
		return false
	print("CHECKPOINT PASS ", phase)
	return true

func _check_title_checkpoint(backup: bool) -> void:
	change_scene_to_file("res://Scenes/UI/title_screen.tscn")
	await scene_changed
	await process_frame
	var load_button := current_scene.get_node("Menu/LoadGame") as Button
	if load_button.disabled:
		return _fail("Load Game tidak tersedia untuk checkpoint valid")
	load_button.pressed.emit()
	await scene_changed
	var expected := DUNGEON if backup else REST_ROOM
	if current_scene.scene_file_path != expected or globals.coins != (37 if backup else 60):
		return _fail("Title screen memuat lokasi atau progres checkpoint yang salah")
	_pass("title_backup" if backup else "title_primary")

func _write_checkpoints(dungeon: Node) -> void:
	if not globals.inventory.is_empty() or globals.dungeon_intro_completed or not dungeon.checkpoint_notice.is_empty():
		return _fail("Tanpa save, pemain harus mulai dengan inventory kosong")
	await _choose_apprentice()
	var player = dungeon.player
	player.add_exp(34)
	player.add_coin(37)
	player.stat_str = 2
	player.stat_points -= 2
	globals.stat_points = player.stat_points
	globals.equipment["armor"] = "leather_armor"
	globals.class_skill_points["apprentice"] -= 1
	globals.unlocked_skills["heal"] = 1
	globals.quick_skills[0] = "heal"
	globals.unlocked_recipes.append("potion")
	globals.customization["hair"] = 2
	player.recalculate_stats()
	var menu = _talk_to_aria(player)
	player.current_health = 61
	player.current_mana = 0
	player.current_energy = 18.5
	if not _save_from_aria(menu):
		return _fail("Save lewat Aria di gerbang gagal")
	menu.back_button.pressed.emit()
	menu.options.get_node("Close").pressed.emit()

	change_scene_to_file(REST_ROOM)
	await scene_changed
	player = current_scene.get_node("Player")
	player.add_coin(23)
	globals.inventory["potion"] = 4
	menu = _talk_to_aria(player)
	player.current_health = 29
	player.current_mana = 4
	player.current_energy = 9.75
	if not _save_from_aria(menu):
		return _fail("Save lewat Aria di ruang istirahat gagal")
	if not FileAccess.file_exists(path + ".bak"):
		return _fail("Checkpoint sebelumnya hilang setelah menyimpan ulang")

	# A failed update must leave both copies readable.
	var saved_primary := FileAccess.get_file_as_string(path)
	var saved_backup := FileAccess.get_file_as_string(path + ".bak")
	if DirAccess.rename_absolute(path + ".bak", path + ".held") != OK or DirAccess.make_dir_absolute(path + ".bak") != OK:
		return _fail("Tidak dapat membuat fixture kegagalan tulis")
	player.add_coin(100)
	menu.back_button.pressed.emit()
	_save_button(menu).pressed.emit()
	var failed_as_expected: bool = "gagal disimpan" in menu.description.text and FileAccess.get_file_as_string(path) == saved_primary
	DirAccess.remove_absolute(path + ".bak")
	DirAccess.rename_absolute(path + ".held", path + ".bak")
	if not failed_as_expected or FileAccess.get_file_as_string(path + ".bak") != saved_backup:
		return _fail("Save gagal mengubah checkpoint yang masih valid")
	_pass("save")

func _check_loaded_character(dungeon: Node, backup: bool) -> void:
	var player = dungeon.player
	if not dungeon.run_started or dungeon.enemies.size() != 12 or not is_instance_valid(dungeon.boss_gate) or dungeon.has_node("AriaServices"):
		return _fail("Cold start gagal kembali ke dungeon baru di gerbang")
	if ("cadangan" in dungeon.checkpoint_notice) != backup:
		return _fail("Status pemulihan checkpoint salah")
	if not globals.dungeon_intro_completed or globals.current_class != "apprentice" or player.level != 3 or player.current_exp != 9 or player.max_exp != 22:
		return _fail("Level, EXP, atau class tidak dipulihkan")
	if player.coins != (37 if backup else 60) or globals.inventory.get("potion", 0) != (5 if backup else 4):
		return _fail("Save terakhir atau isi cadangan tidak sesuai")
	if player.stat_str != 2 or player.stat_points != 0 or globals.class_levels["apprentice"] != 3 or globals.class_exp["apprentice"] != 9 or globals.class_skill_points["apprentice"] != 1:
		return _fail("Alokasi stat atau progres class berubah")
	if globals.equipment["main_weapon"] != "practice_staff" or globals.equipment["armor"] != "leather_armor":
		return _fail("Equipment tidak dipulihkan")
	if globals.unlocked_skills.get("heal", 0) != 1 or globals.quick_skills[0] != "heal" or globals.quick_items[2] != "energy_drink":
		return _fail("Skill atau quick slot tidak dipulihkan")
	if not "potion" in globals.unlocked_recipes or globals.customization["hair"] != 2:
		return _fail("Resep atau data kustomisasi tidak dipulihkan")
	if player.current_health != (61 if backup else 29) or player.current_mana != (0 if backup else 4) or not is_equal_approx(player.current_energy, 18.5 if backup else 9.75):
		return _fail("HP, MP, atau EP tidak dipulihkan (%d/%d/%.3f)" % [player.current_health, player.current_mana, player.current_energy])
	_pass("backup" if backup else "primary")

func _check_unreadable_character(dungeon: Node, future: bool) -> void:
	var original := FileAccess.get_file_as_string(path)
	if dungeon.run_started or globals.dungeon_intro_completed or not globals.inventory.is_empty() or globals.coins != 0:
		return _fail("Save tidak valid diterapkan sebagian")
	var expected := "Versi" if future else "tidak bisa dibaca"
	if not expected in dungeon.checkpoint_notice:
		return _fail("Status save tidak valid tidak ditampilkan")
	if future:
		await _choose_apprentice()
		var menu = _talk_to_aria(dungeon.player)
		if _save_from_aria(menu) or not "File save dipertahankan" in menu.description.text:
			return _fail("Save dari versi baru dapat ditimpa")
	if FileAccess.get_file_as_string(path) != original:
		return _fail("File yang belum dapat dibuka berubah")
	_pass("future" if future else "corrupt")

func _choose_apprentice() -> void:
	await create_timer(4.4).timeout
	var welcome := current_scene.get_node("AriaServices")
	welcome.get_node("Panel/Margin/VBox/Options/Class").pressed.emit()
	current_scene.get_node("ClassChangerMenu/Panel/VBoxContainer/BtnApprentice").pressed.emit()
	await process_frame
	await process_frame

func _talk_to_aria(player: Node) -> Node:
	var aria := current_scene.get_node("Aria") as Node3D
	player.global_position = aria.global_position + Vector3(0, 0, 2)
	player._try_interact()
	return current_scene.get_node_or_null("AriaServices")

func _save_from_aria(menu: Node) -> bool:
	if menu == null:
		return false
	_save_button(menu).pressed.emit()
	return menu.back_button.visible and "Progres karakter tersimpan." in menu.description.text

func _save_button(menu: Node) -> Button:
	return menu.get_node("Panel/Margin/VBox/Options/Save") as Button

func _write_fixture(file_path: String, data: String) -> bool:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	return file != null and file.store_string(data)

func _pass(phase: String) -> void:
	print("CHECKPOINT PASS ", phase)
	quit()

func _fail(message: String) -> void:
	push_error("CHARACTER SAVE AUDIT FAIL: " + message)
	quit(1)
