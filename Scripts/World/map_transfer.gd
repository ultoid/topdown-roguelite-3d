extends RefCounted

const TOWN := "res://Scenes/World/small_town.tscn"
const DUNGEON := "res://Scenes/Dungeons/horde_dungeon.tscn"
const REST_ROOM := "res://Scenes/Dungeons/dungeon_rest_room.tscn"

static func go(tree: SceneTree, destination: String) -> Error:
	var result := tree.change_scene_to_file(destination)
	if result == OK:
		tree.paused = false
	return result
