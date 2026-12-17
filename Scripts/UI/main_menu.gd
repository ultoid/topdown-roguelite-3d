extends CanvasLayer

var player: CharacterBody3D
var save_button: Button
var notice: Label
var exit_dialog: ConfirmationDialog

func setup(character: CharacterBody3D) -> void:
 player = character
 layer = 20
 process_mode = Node.PROCESS_MODE_ALWAYS
 _build_menu()
 get_tree().paused = true

func _build_menu() -> void:
 var backdrop := ColorRect.new()
 backdrop.color = Color(0.01, 0.015, 0.025, 0.75)
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 add_child(backdrop)
 var panel := PanelContainer.new()
 panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
 panel.offset_left = -205
 panel.offset_top = -235
 panel.offset_right = 205
 panel.offset_bottom = 235
 var style := StyleBoxFlat.new()
 style.bg_color = Color(0.055, 0.065, 0.085, 0.98)
 style.border_color = Color(0.7, 0.57, 0.36)
 style.set_border_width_all(1)
 style.set_corner_radius_all(4)
 style.content_margin_left = 28
 style.content_margin_right = 28
 style.content_margin_top = 20
 style.content_margin_bottom = 20
 panel.add_theme_stylebox_override("panel", style)
 add_child(panel)
 var column := VBoxContainer.new()
 column.add_theme_constant_override("separation", 8)
 panel.add_child(column)
 var heading := Label.new()
 heading.text = "MAIN MENU"
 heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 heading.add_theme_font_size_override("font_size", 28)
 heading.add_theme_color_override("font_color", Color(0.94, 0.85, 0.65))
 column.add_child(heading)
 var status := _button(column, "Status  [C]", "Status")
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
 notice.text = "Save tersedia di safe zone dekat Aria." if save_button.disabled else "Save tersedia di safe zone."
 column.add_child(notice)
 exit_dialog = ConfirmationDialog.new()
 exit_dialog.title = "Exit"
 exit_dialog.dialog_text = "Keluar dari game? Progres yang belum disimpan akan hilang."
 exit_dialog.ok_button_text = "Exit"
 exit_dialog.confirmed.connect(func(): get_tree().quit())
 add_child(exit_dialog)
 status.grab_focus()

func _button(parent: Node, label: String, node_name: String) -> Button:
 var button := Button.new()
 button.name = node_name
 button.text = label
 button.custom_minimum_size = Vector2(300, 43)
 button.add_theme_font_size_override("font_size", 21)
 parent.add_child(button)
 return button

func _can_save() -> bool:
 var scene := get_tree().current_scene
 return is_instance_valid(player) and not player.is_dead and Global.dungeon_intro_completed and is_instance_valid(scene) and scene.has_method("can_save_game") and scene.can_save_game(player)

func _save_game() -> void:
 if not _can_save():
  save_button.disabled = true
  notice.text = "Save hanya tersedia di safe zone dekat Aria."
  return
 var result: Error = Global.save_dungeon_checkpoint(player)
 match result:
  OK: notice.text = "Progres berhasil disimpan."
  ERR_FILE_UNRECOGNIZED: notice.text = "Versi save belum didukung. Save lama dipertahankan."
  _: notice.text = "Progres gagal disimpan: %s" % error_string(result)

func _open_section(section: String) -> void:
 queue_free()
 match section:
  "status": player.player_ui_manager.toggle_menu()
  "inventory": player.player_ui_manager._open_inventory()
  "skill": player.player_ui_manager._open_skill_menu()

func _confirm_exit() -> void:
 exit_dialog.popup_centered()

func _unhandled_key_input(event: InputEvent) -> void:
 if event.is_action_pressed("ui_cancel") and not exit_dialog.visible:
  get_tree().paused = false
  queue_free()
  get_viewport().set_input_as_handled()
