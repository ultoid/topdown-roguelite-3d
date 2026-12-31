extends Node3D

const Maps := preload("res://Scripts/World/map_transfer.gd")
const Follower := preload("res://Scripts/Player/companion_follower.gd")

func _ready() -> void:
	var safe_zone := preload("res://Scripts/World/safe_zone_visual.gd").new()
	add_child(safe_zone)
	safe_zone.global_position = $Aria.global_position
	safe_zone.setup(5.0, can_save_game.bind($Player), Callable(), true)
	Follower.attach_to_scene(self, $Player)

func _on_aria_replay_requested() -> void:
	Maps.go(get_tree(), Maps.DUNGEON)

func _on_aria_town_requested() -> void:
	Maps.go(get_tree(), Maps.TOWN)

func can_save_game(candidate: Node3D) -> bool:
	return is_instance_valid(candidate) and is_instance_valid($Aria)
