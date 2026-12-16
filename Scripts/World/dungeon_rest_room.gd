extends Node3D

const DUNGEON := "res://Scenes/Dungeons/horde_dungeon.tscn"

func _on_aria_replay_requested() -> void:
	get_tree().change_scene_to_file(DUNGEON)
