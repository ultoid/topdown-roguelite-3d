@tool
extends Node3D

## Plays the gameplay idle pose in the editor without running combat or movement.
@export var animation_player_path: NodePath
@export var idle_animation: StringName = &"base/idle"
@export var animate_preview := true
@export var face_player_in_range := false

var preview_player: AnimationPlayer

func _ready() -> void:
	set_process(Engine.is_editor_hint())
	if not Engine.is_editor_hint():
		return
	preview_player = get_node_or_null(animation_player_path) as AnimationPlayer
	if not preview_player:
		return
	# Preview libraries belong to this instance so opening a scene cannot change imports.
	if preview_player.has_animation(idle_animation):
		var library := AnimationLibrary.new()
		var idle := preview_player.get_animation(idle_animation).duplicate() as Animation
		idle.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(&"idle", idle)
		if animation_player_path == NodePath("Bovian/AnimationPlayer"):
			var actions := load("res://Assets/Models/Enemy/Bovian/editor_action_previews.tres") as AnimationLibrary
			if actions:
				for animation_name in actions.get_animation_list():
					library.add_animation(animation_name, actions.get_animation(animation_name).duplicate())
		elif animation_player_path == NodePath("enemy_model/AnimationPlayer"):
			var walk := load("res://Assets/Models/Enemy/goblin_walk.tres") as Animation
			if walk:
				library.add_animation(&"walk", walk.duplicate())
		if preview_player.has_animation_library(&"editor_preview"):
			preview_player.remove_animation_library(&"editor_preview")
		preview_player.add_animation_library(&"editor_preview", library)
		preview_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		preview_player.play(&"editor_preview/idle")
		preview_player.advance(0.0)

func _process(delta: float) -> void:
	if Engine.is_editor_hint() and animate_preview and is_instance_valid(preview_player) and preview_player.assigned_animation == &"editor_preview/idle":
		preview_player.advance(delta)
	if Engine.is_editor_hint() and face_player_in_range:
		var actor := get_parent() as Node3D
		var arena := actor.get_parent() if actor else null
		var player := arena.get_node_or_null("Player") as Node3D if arena else null
		if player and actor.global_position.distance_to(player.global_position) <= float(actor.get("chase_radius")):
			var direction := player.global_position - global_position
			direction.y = 0.0
			if not direction.is_zero_approx():
				look_at(global_position + direction, Vector3.UP)
