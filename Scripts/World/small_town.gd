extends Node3D

const SAVE_RADIUS := 4.0

func _enter_tree() -> void:
	if not Global.dungeon_intro_completed:
		Global.start_town_game()

func _ready() -> void:
	var safe_zone := preload("res://Scripts/World/safe_zone_visual.gd").new()
	add_child(safe_zone)
	safe_zone.global_position = $Aria.global_position
	safe_zone.setup(SAVE_RADIUS)

func can_save_game(candidate: Node3D) -> bool:
	return candidate == $Player and candidate.global_position.distance_to($Aria.global_position) <= SAVE_RADIUS
