extends Node3D

func _ready():
	await get_tree().process_frame
	var skeleton = $Player.find_child("GeneralSkeleton", true, false)
	var ap = $Player.animation_player
	for bone in ["Hips", "Spine", "LeftUpperArm", "LeftUpperLeg", "LeftLowerLeg"]:
		var index = skeleton.find_bone(bone)
		print("BONE ", bone, " rest=", skeleton.get_bone_rest(index).basis.get_rotation_quaternion(), " pose=", skeleton.get_bone_pose_rotation(index), " position=", skeleton.get_bone_pose_position(index))
	var anim = ap.get_animation("base/walk")
	for i in range(anim.get_track_count()):
		var path = str(anim.track_get_path(i))
		if path.ends_with(":LeftUpperLeg") or path.ends_with(":Spine") or path.ends_with(":Hips"):
			print("TRACK ", path, " type=", anim.track_get_type(i), " first=", anim.track_get_key_value(i, 0))
	print("PATH skeleton=", $Player.get_node("visual_player").get_node_or_null("%GeneralSkeleton"))
	for mesh in skeleton.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin:
			var missing := []
			for i in range(mesh.skin.get_bind_count()):
				var bone_name = mesh.skin.get_bind_name(i)
				if bone_name != &"" and skeleton.find_bone(bone_name) < 0:
					missing.append(bone_name)
			if not missing.is_empty(): print("SKIN missing mesh=", mesh.name, " bones=", missing)
	$Player/PlayerMovement.set_physics_process(false)
	$Player/PlayerMovement.set_process(false)
	$Player.animation_player.speed_scale = 1.0
	for state in ["Idle", "Walk", "Run"]:
		$Player.play_anim(state)
		for frame in range(30): await get_tree().process_frame
		var hip = skeleton.find_bone("Hips")
		var foot = skeleton.find_bone("LeftFoot")
		var min_foot = INF
		for frame in range(120):
			await get_tree().process_frame
			for foot_name in ["LeftFoot", "RightFoot"]:
				var index = skeleton.find_bone(foot_name)
				min_foot = min(min_foot, skeleton.to_global(skeleton.get_bone_global_pose(index).origin).y - $Player.global_position.y)
		print("POSE state=", state, " actual=", $Player.state_machine.get_current_node(), " visual=", $Player.sprite.position, " local_hip=", skeleton.get_bone_pose_position(hip), " hip=", skeleton.to_global(skeleton.get_bone_global_pose(hip).origin), " foot=", skeleton.to_global(skeleton.get_bone_global_pose(foot).origin), " min_foot=", min_foot)
	get_tree().quit()
