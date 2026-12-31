extends SceneTree

const TITLE := "res://Scenes/UI/title_screen.tscn"
const CHAR_SELECT := "res://Scenes/UI/character_select.tscn"
const DUNGEON := "res://Scenes/Maps/MinotaurDungeon/horde_dungeon.tscn"
const REST_ROOM := "res://Scenes/Maps/MinotaurDungeon/dungeon_rest_room.tscn"
const TOWN := "res://Scenes/Maps/SmallTown/small_town.tscn"

class SavePlayer extends Node:
 var current_health := 90
 var current_mana := 20
 var current_energy := 45.0
 var is_dead := false

func _initialize() -> void:
 _run.call_deferred()

func _run() -> void:
 var globals = root.get_node("Global")
 var save_path := "user://title-audit-%d.json" % OS.get_process_id()
 globals.character_save_path = save_path
 change_scene_to_file(TITLE)
 await scene_changed
 await process_frame
 if not current_scene.get_node("Menu/LoadGame").disabled:
  return _fail("Load Game should be disabled without a save")
 globals.dungeon_intro_completed = true
 globals.coins = 37
 var player := SavePlayer.new()
 if globals.save_dungeon_checkpoint(player) != OK:
  return _fail("Could not write temporary save")
 player.free()
 change_scene_to_file(TITLE)
 await scene_changed
 await process_frame
 if current_scene.get_node("Menu/LoadGame").disabled:
  return _fail("Load Game should be enabled for a valid save")
 globals.coins = 999
 current_scene.get_node("Menu/LoadGame").pressed.emit()
 await scene_changed
 if current_scene.scene_file_path != DUNGEON or globals.coins != 37 or not globals.dungeon_intro_completed:
  return _fail("Load Game did not restore the checkpoint")
 # Save from the rest room and load it through the real title-screen button.
 change_scene_to_file(REST_ROOM)
 await scene_changed
 await process_frame
 var rest_player = current_scene.get_node("Player")
 rest_player.add_coin(23)
 rest_player.current_health = 29
 if globals.save_dungeon_checkpoint(rest_player) != OK:
  return _fail("Could not save rest-room checkpoint")
 change_scene_to_file(TITLE)
 await scene_changed
 await process_frame
 current_scene.get_node("Menu/LoadGame").pressed.emit()
 await scene_changed
 if current_scene.scene_file_path != REST_ROOM or globals.coins != 60 or current_scene.get_node("Player").current_health != 29:
  return _fail("Load Game did not restore the rest room and character resources")
 # Old version-1 saves have no checkpoint field and must load at the gate.
 var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
 document.erase("checkpoint")
 var legacy := FileAccess.open(save_path, FileAccess.WRITE)
 legacy.store_string(JSON.stringify(document))
 legacy.close()
 change_scene_to_file(TITLE)
 await scene_changed
 await process_frame
 current_scene.get_node("Menu/LoadGame").pressed.emit()
 await scene_changed
 if current_scene.scene_file_path != DUNGEON or globals.coins != 60:
  return _fail("Legacy checkpoint did not load at the gate")
 change_scene_to_file(TITLE)
 await scene_changed
 await process_frame
 current_scene.get_node("Menu/NewGame").pressed.emit()
 await scene_changed
 if current_scene.scene_file_path != CHAR_SELECT:
  return _fail("New Game did not open the character select screen")
 current_scene.select_hero("hector", true)
 current_scene.start_button.pressed.emit()
 await scene_changed
 if current_scene.scene_file_path != TOWN or globals.coins != 0 or globals.level != 1 or globals.selected_hero != "hector" or globals.current_class != "fighter" or globals.equipment["main_weapon"] != "silver_sword" or globals.equipment["secondary_weapon"] != "silver_shield":
  return _fail("Character select did not start in town with Hector's Silver Sword, Silver Shield, and fighter class")
 if not current_scene.has_node("TownIntro") or current_scene.get_node("Player").can_process() or root.get_node("PlayerHUD").visible:
  return _fail("New Game did not start the town intro before enabling gameplay")
 if current_scene.has_node("Hector"):
  return _fail("Static Hector NPC should be removed from village")
 if not current_scene.has_node("CompanionFollower") or current_scene.get_node("CompanionFollower").hero_id != "cassian":
  return _fail("Opposite hero did not spawn as companion follower")
 if not FileAccess.file_exists(save_path):
  return _fail("New Game removed the previous save")
 var saved = globals.CharacterSave.read_checkpoint(save_path, globals)
 if saved.error != OK or saved.document.character.coins != 60:
  return _fail("New Game modified the previous save")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
 if FileAccess.file_exists(save_path + ".bak"): DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + ".bak"))
 print("TITLE SCREEN AUDIT PASS: gate, rest room, legacy save, new game and preserved save")
 quit()

func _fail(message: String) -> void:
 push_error("TITLE SCREEN AUDIT FAIL: " + message)
 quit(1)
