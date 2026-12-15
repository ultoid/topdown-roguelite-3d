extends Node3D

func _ready():
	await get_tree().process_frame
	var player = $Player
	player.player_movement.set_physics_process(false)
	var tree = player.animation_tree
	tree.active = false
	var ap = player.animation_player
	var skeleton = player.find_child("GeneralSkeleton", true, false)
	ap.get_animation_library("base").add_animation("reference_test", load("res://Assets/Models/Animation/Unarmed/punch_reference.tres"))
	ap.get_animation_library("base").add_animation("kick_reference_test", load("res://Assets/Models/Animation/Unarmed/kick_reference.tres"))
	for clip in ["base/idle", "base/punch", "base/kick", "base/reference_test", "base/kick_reference_test"]:
		ap.play(clip)
		ap.seek(0.0 if clip == "base/idle" else ap.get_animation(clip).length * (0.6 if clip == "base/reference_test" else 0.4 if clip == "base/kick_reference_test" else 0.48), true)
		skeleton.force_update_all_bone_transforms()
		print("POSECLIP ", clip)
		for name in ["Hips", "Chest", "Head", "RightShoulder", "RightUpperArm", "RightLowerArm", "RightHand", "RightUpperLeg", "RightLowerLeg", "RightFoot", "RightToes", "LeftFoot", "LeftToes"]:
			var index = skeleton.find_bone(name)
			print("JOINT ", name, " ", skeleton.get_bone_global_pose(index).origin)
	get_tree().quit()
