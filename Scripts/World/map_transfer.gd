extends RefCounted

const TITLE := "res://Scenes/UI/title_screen.tscn"
const CHARACTER_SELECT := "res://Scenes/UI/character_select.tscn"
const TOWN := "res://Scenes/Maps/SmallTown/small_town.tscn"
const DUNGEON := "res://Scenes/Maps/MinotaurDungeon/horde_dungeon.tscn"
const REST_ROOM := "res://Scenes/Maps/MinotaurDungeon/dungeon_rest_room.tscn"

static func go(tree: SceneTree, destination: String) -> Error:
	var result := tree.change_scene_to_file(destination)
	if result == OK:
		tree.paused = false
	return result

static func enter_dungeon(tree: SceneTree) -> Error:
	var scene := load(DUNGEON) as PackedScene
	if scene == null:
		return ERR_CANT_OPEN
	var dungeon := scene.instantiate()
	dungeon.play_guard_entrance = true
	var result := tree.change_scene_to_node(dungeon)
	if result == OK:
		tree.paused = false
	else:
		dungeon.free()
	return result
