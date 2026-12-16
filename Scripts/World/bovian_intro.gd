extends Node

signal finished

const IMPACT := preload("res://Scripts/Enemy/bovian_impact.gd")
const ROAR := preload("res://Assets/Audio/Effects/bovian_roar_placeholder.wav")

var dungeon: Node3D
var player: CharacterBody3D
var boss: CharacterBody3D
var camera: Camera3D
var previous_camera: Camera3D
var player_mode: Node.ProcessMode
var was_invincible := false
var roar_skeleton: Skeleton3D
var roar_original: Dictionary = {}
var roar_weapon_grip := Transform3D.IDENTITY
var roar_hand_index := -1
var roar_weapon_index := -1

func start(dungeon_node: Node3D, player_node: CharacterBody3D, boss_node: CharacterBody3D) -> void:
	dungeon = dungeon_node
	player = player_node
	boss = boss_node
	previous_camera = get_viewport().get_camera_3d()
	player_mode = player.process_mode
	was_invincible = player.is_invincible
	if player.is_attacking:
		player.player_combat.cancel_attack()
	player.player_input.clear_attack_buffer()
	player.velocity = Vector3.ZERO
	player.is_invincible = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	boss.set_physics_process(false)
	boss.intro_invulnerable = true
	boss.global_position = dungeon.to_global(dungeon._world_tile(dungeon.BOSS_ROOM * dungeon.ROOM_SPACING))
	var landing: Vector3 = boss.global_position
	boss.spawn_position = landing
	boss._face((player.global_position - landing).normalized())
	boss.animation_player.play(&"jump")
	boss.animation_player.seek(lerpf(boss.takeoff_time, boss.landing_time, 0.65), true)
	boss.global_position = landing + Vector3.UP * 8.0
	dungeon.get_node("DungeonUI").visible = false
	camera = Camera3D.new()
	camera.name = "BovianIntroCamera"
	camera.fov = 58.0
	dungeon.add_child(camera)
	camera.global_position = landing + Vector3(6.0, 5.0, 8.0)
	camera.look_at(landing + Vector3.UP * 2.5, Vector3.UP)
	camera.make_current()
	await get_tree().create_timer(0.45).timeout
	var fall := create_tween()
	fall.tween_property(boss, "global_position", landing, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fall.finished
	boss.animation_player.seek(boss.landing_time, true)
	var effect := IMPACT.new()
	effect.name = "BovianEntranceImpact"
	effect.radius = boss.slam_radius * 1.4
	dungeon.add_child(effect)
	effect.global_position = landing
	player.apply_camera_shake(18.0, 0.5)
	await get_tree().create_timer(0.45).timeout
	# Hold the landing pose, then animate the actual skeleton for the roar.
	boss.animation_player.stop()
	roar_skeleton = boss.get_node("Visuals/Bovian/Skeleton3D")
	for bone_name in ["hara", "mune", "kubi", "L_kata", "R_kata", "L_hiji", "R_hiji"]:
		var index := roar_skeleton.find_bone(bone_name)
		if index >= 0:
			roar_original[index] = roar_skeleton.get_bone_pose_rotation(index)
	roar_hand_index = roar_skeleton.find_bone("R_tekubi")
	roar_weapon_index = roar_skeleton.find_bone("f064_w")
	if roar_hand_index >= 0 and roar_weapon_index >= 0:
		roar_weapon_grip = roar_skeleton.get_bone_global_pose(roar_hand_index).affine_inverse() * roar_skeleton.get_bone_global_pose(roar_weapon_index)
	var toward_player: Vector3 = player.global_position - landing
	toward_player.y = 0.0
	if toward_player.length_squared() < 0.01:
		toward_player = Vector3.BACK
	var close_position: Vector3 = landing + toward_player.normalized() * 5.5 + Vector3.UP * 2.5
	var camera_move := create_tween()
	camera_move.tween_method(_move_roar_camera, camera.global_position, close_position, 0.5).set_trans(Tween.TRANS_SINE)
	await camera_move.finished
	var roar_audio := AudioStreamPlayer3D.new()
	roar_audio.stream = ROAR
	roar_audio.max_distance = 35.0
	boss.add_child(roar_audio)
	roar_audio.play()
	var roar := create_tween()
	roar.tween_method(_set_roar_pose, 0.0, 1.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	roar.tween_interval(0.6)
	roar.tween_method(_set_roar_pose, 1.0, 0.0, 0.48).set_trans(Tween.TRANS_SINE)
	await roar.finished
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(previous_camera):
		previous_camera.make_current()
	player.process_mode = player_mode
	player.is_invincible = was_invincible
	boss.intro_invulnerable = false
	boss._return_to_ground()
	boss.attack_cooldown = 1.2
	boss.jump_cooldown = 2.0
	boss.set_physics_process(true)
	dungeon.get_node("DungeonUI").visible = true
	camera.queue_free()
	finished.emit()
	queue_free()

func _move_roar_camera(at: Vector3) -> void:
	camera.global_position = at
	camera.look_at(boss.global_position + Vector3.UP * 1.8, Vector3.UP)

func _set_roar_pose(weight: float) -> void:
	var rotations := {
		"hara": Vector3(-0.18, 0.0, 0.0),
		"mune": Vector3(-0.28, 0.0, 0.0),
		"kubi": Vector3(-0.48, 0.0, 0.0),
		"L_kata": Vector3(-0.25, 0.0, 0.95),
		"R_kata": Vector3(-0.25, 0.0, -0.95),
		"L_hiji": Vector3(0.0, -0.30, 0.20),
		"R_hiji": Vector3(0.0, 0.30, -0.20)
	}
	for bone_name in rotations:
		var index := roar_skeleton.find_bone(bone_name)
		if index >= 0 and roar_original.has(index):
			var offset := Quaternion.from_euler(rotations[bone_name] * weight)
			roar_skeleton.set_bone_pose_rotation(index, (roar_original[index] * offset).normalized())
	if roar_hand_index >= 0 and roar_weapon_index >= 0:
		roar_skeleton.set_bone_global_pose(roar_weapon_index, roar_skeleton.get_bone_global_pose(roar_hand_index) * roar_weapon_grip)
