extends Node3D

const SAVE_RADIUS := 4.0
const Terrain := preload("res://Scripts/World/small_town_terrain.gd")
const Follower := preload("res://Scripts/Player/companion_follower.gd")

func _enter_tree() -> void:
	if not Global.dungeon_intro_completed and not Global.current_class.is_empty():
		Global.start_town_game()

func _ready() -> void:
	var safe_zone := preload("res://Scripts/World/safe_zone_visual.gd").new()
	add_child(safe_zone)
	safe_zone.global_position = $Aria.global_position
	safe_zone.setup(SAVE_RADIUS, can_save_game.bind($Player), Terrain.height_at)
	Follower.attach_to_scene(self, $Player)
	if Global.town_intro_pending or Global.current_class.is_empty():
		var intro := preload("res://Scripts/World/town_intro.gd").new()
		intro.name = "TownIntro"
		add_child(intro)
		safe_zone.hide()
		await intro.play()
		safe_zone.show()

func can_save_game(candidate: Node3D) -> bool:
	if candidate != $Player:
		return false
	var offset: Vector3 = candidate.global_position - $Aria.global_position
	return Vector2(offset.x, offset.z).length_squared() <= SAVE_RADIUS * SAVE_RADIUS
