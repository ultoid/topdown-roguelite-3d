extends CanvasLayer

const PartyTabs := preload("res://Scripts/UI/party_tab_bar.gd")

var player: CharacterBody3D
var party_tabs: PartyTabs
var save_button: Button
var notice: Label
var exit_dialog: ConfirmationDialog
var _switching_section: bool = false

func setup(character: CharacterBody3D) -> void:
	player = character
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var initial_hero := "hector"
	if get_node_or_null("/root/Global"):
		initial_hero = Global.menu_preferred_hero if not Global.menu_preferred_hero.is_empty() else Global.selected_hero
		Global.begin_menu_inspect(initial_hero, player)
	_build_menu(initial_hero)
	get_tree().paused = true

func _build_menu(initial_hero: String) -> void:
	party_tabs = PartyTabs.attach(self, initial_hero, "main", player, true)
	party_tabs.hero_selected.connect(_on_party_hero_selected)
	party_tabs.section_requested.connect(_open_section)
	party_tabs.close_requested.connect(_close_menu)

	var content := PanelContainer.new()
	content.name = "SystemContent"
	add_child(content)
	party_tabs.frame_content_panel(content)

	var center := CenterContainer.new()
	content.add_child(center)

	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(360, 0)
	column.add_theme_constant_override("separation", 10)
	center.add_child(column)

	var heading := Label.new()
	heading.text = "MAIN MENU"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", Color(0.94, 0.85, 0.65))
	column.add_child(heading)

	var sub := Label.new()
	sub.text = "Pilih anggota party di sisi kiri, lalu buka Status, Inventory, atau Skill."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.76, 0.78, 0.82))
	column.add_child(sub)

	var status := _button(column, "Status & Equipment  [C]", "Status")
	status.pressed.connect(_open_section.bind("status"))
	var inventory := _button(column, "Inventory  [B]", "Inventory")
	inventory.pressed.connect(_open_section.bind("inventory"))
	var skills := _button(column, "Skill  [K]", "Skill")
	skills.pressed.connect(_open_section.bind("skill"))
	save_button = _button(column, "Save Game", "SaveGame")
	save_button.disabled = not _can_save()
	save_button.pressed.connect(_save_game)
	var exit_button := _button(column, "Exit", "Exit")
	exit_button.pressed.connect(_confirm_exit)

	notice = Label.new()
	notice.name = "Notice"
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_font_size_override("font_size", 14)
	notice.text = "Save tersedia di safe zone."
	column.add_child(notice)

	exit_dialog = ConfirmationDialog.new()
	exit_dialog.title = "Exit"
	exit_dialog.dialog_text = "Keluar dari game? Progres yang belum disimpan akan hilang."
	exit_dialog.ok_button_text = "Exit"
	exit_dialog.confirmed.connect(func(): get_tree().quit())
	add_child(exit_dialog)
	status.grab_focus()

func _on_party_hero_selected(hero_id: String) -> void:
	if get_node_or_null("/root/Global"):
		Global.begin_menu_inspect(hero_id, player)

func _button(parent: Node, label: String, node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = label
	button.custom_minimum_size = Vector2(320, 44)
	button.add_theme_font_size_override("font_size", 20)
	parent.add_child(button)
	return button

func _can_save() -> bool:
	var scene := get_tree().current_scene
	return is_instance_valid(player) and not player.is_dead and Global.dungeon_intro_completed and is_instance_valid(scene) and scene.has_method("can_save_game") and scene.can_save_game(player)

func _save_game() -> void:
	if not _can_save():
		save_button.disabled = true
		notice.text = "Save hanya tersedia di safe zone."
		return
	var keep_hero: String = Global.get_inspected_hero()
	Global.end_menu_inspect(player)
	var result: Error = Global.save_dungeon_checkpoint(player)
	Global.begin_menu_inspect(keep_hero, player)
	match result:
		OK: notice.text = "Progres berhasil disimpan."
		ERR_FILE_UNRECOGNIZED: notice.text = "Versi save belum didukung. Save lama dipertahankan."
		_: notice.text = "Progres gagal disimpan: %s" % error_string(result)

func _open_section(section: String) -> void:
	if section == "main":
		return
	var keep_hero: String = Global.get_inspected_hero() if get_node_or_null("/root/Global") else ""
	_switching_section = true
	if get_node_or_null("/root/Global"):
		Global.end_menu_inspect(player)
		Global.menu_preferred_hero = keep_hero
	queue_free()
	match section:
		"status": player.player_ui_manager.toggle_menu()
		"inventory": player.player_ui_manager._open_inventory()
		"skill": player.player_ui_manager._open_skill_menu()

func _confirm_exit() -> void:
	exit_dialog.popup_centered()

func _exit_tree() -> void:
	if get_node_or_null("/root/Global") and not _switching_section:
		if not Global.menu_inspect_hero.is_empty():
			Global.end_menu_inspect(player)
		Global.menu_preferred_hero = ""

func _close_menu() -> void:
	if get_node_or_null("/root/Global"):
		Global.end_menu_inspect(player)
		Global.menu_preferred_hero = ""
	get_tree().paused = false
	queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not exit_dialog.visible:
		_close_menu()
		get_viewport().set_input_as_handled()
