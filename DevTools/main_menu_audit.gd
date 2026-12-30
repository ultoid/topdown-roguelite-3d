extends SceneTree

func _initialize() -> void:
 _run.call_deferred()

func _run() -> void:
 var globals = root.get_node("Global")
 var path := "user://main-menu-audit-%d.json" % OS.get_process_id()
 globals.character_save_path = path
 globals.dungeon_intro_completed = true
 globals.dungeon_checkpoint_checked = true
 change_scene_to_file("res://Scenes/Maps/MinotaurDungeon/horde_dungeon.tscn")
 await scene_changed
 await process_frame
 var scene = current_scene
 var player = scene.player
 var manager = player.player_ui_manager
 Input.parse_input_event(_escape())
 await process_frame
 var menu = scene.get_node_or_null("MainMenu")
 if not menu or not paused or not menu.save_button.disabled:
  return _fail("Menu must pause with saving disabled at the dungeon entrance")
 menu._save_game()
 if FileAccess.file_exists(path):
  return _fail("The dungeon entrance still allows saving")
 menu._unhandled_key_input(_escape())
 await process_frame
 if paused or scene.has_node("MainMenu"):
  return _fail("Escape did not close and unpause main menu")
 player.global_position = Vector3(0, 0, 0)
 manager.open_main_menu()
 menu = scene.get_node("MainMenu")
 if not menu.save_button.disabled:
  return _fail("Save should be disabled outside the safe zone")
 menu._save_game()
 if not menu.save_button.disabled:
  return _fail("Save access should be checked again when requested")
 menu._unhandled_key_input(_escape())
 await process_frame
 for entry in [["Status", "CharacterMenu"], ["Inventory", "InventoryMenu"], ["Skill", "SkillMenu"]]:
  manager.open_main_menu()
  menu = scene.get_node("MainMenu")
  menu.find_child(entry[0], true, false).pressed.emit()
  await process_frame
  var child = scene.get_node_or_null(entry[1])
  if not child or not paused:
   return _fail("Main menu failed to open " + entry[1])
  child._unhandled_key_input(_escape())
  await process_frame
  if paused or scene.has_node(entry[1]):
   return _fail("Escape failed to close " + entry[1])
 change_scene_to_file("res://Scenes/Maps/MinotaurDungeon/dungeon_rest_room.tscn")
 await scene_changed
 await process_frame
 scene = current_scene
 player = scene.get_node("Player")
 player.player_ui_manager.open_main_menu()
 menu = scene.get_node("MainMenu")
 if menu.save_button.disabled:
  return _fail("Save should be enabled in the rest room")
 menu.save_button.pressed.emit()
 if not FileAccess.file_exists(path) or not menu.notice.text.contains("berhasil"):
  return _fail("Save from main menu failed")
 menu._unhandled_key_input(_escape())
 await process_frame
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 print("MAIN MENU AUDIT PASS: pause, safe zone save, submenu navigation, Escape, rest room")
 quit()

func _escape() -> InputEventKey:
 var event := InputEventKey.new()
 event.keycode = KEY_ESCAPE
 event.pressed = true
 return event

func _fail(message: String) -> void:
 push_error("MAIN MENU AUDIT FAIL: " + message)
 quit(1)
