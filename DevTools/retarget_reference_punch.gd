extends Node3D

const REFERENCE = "res://Assets/Models/Animation/Unarmed/Cross Punch.fbx"
const OUTPUT = "res://Assets/Models/Animation/Unarmed/punch_reference.tres"

func _ready():
	await get_tree().process_frame
	var source = load(REFERENCE).instantiate()
	add_child(source)
	var source_skeleton: Skeleton3D = source.find_child("Skeleton3D", true, false)
	var source_player: AnimationPlayer = source.find_child("AnimationPlayer", true, false)
	var source_anim: Animation = source_player.get_animation("mixamo_com")
	var target_skeleton: Skeleton3D = $Player.find_child("GeneralSkeleton", true, false)
	var idle: Animation = $Player.animation_player.get_animation("base/idle")
	var result: Animation = idle.duplicate(true)
	result.length = 0.55
	result.loop_mode = Animation.LOOP_NONE
	for index in range(result.get_track_count()):
		var type = result.track_get_type(index)
		var path = result.track_get_path(index)
		var initial = result.track_get_key_value(index, 0)
		while result.track_get_key_count(index) > 0: result.track_remove_key(index, 0)
		if type == Animation.TYPE_POSITION_3D:
			result.position_track_insert_key(index, 0.0, initial)
			result.position_track_insert_key(index, result.length, initial)
		elif type == Animation.TYPE_ROTATION_3D:
			var target_name = str(path.get_subname(0)) if path.get_subname_count() > 0 else ""
			var source_name = _source_name(target_name)
			var source_index = source_skeleton.find_bone(source_name)
			var target_index = target_skeleton.find_bone(target_name)
			var source_track = source_anim.find_track(NodePath("Skeleton3D:" + source_name), Animation.TYPE_ROTATION_3D)
			if source_index < 0 or target_index < 0 or source_track < 0:
				result.rotation_track_insert_key(index, 0.0, initial)
				result.rotation_track_insert_key(index, result.length, initial)
				continue
			result.rotation_track_insert_key(index, 0.0, initial)
	for frame in range(61):
		source_player.play("mixamo_com")
		source_player.seek(source_anim.length * float(frame) / 60.0, true)
		source_skeleton.force_update_all_bone_transforms()
		for target_index in range(target_skeleton.get_bone_count()):
			var target_name = target_skeleton.get_bone_name(target_index)
			var source_name = _source_name(target_name)
			var source_index = source_skeleton.find_bone(source_name)
			var track = result.find_track(NodePath("%GeneralSkeleton:" + target_name), Animation.TYPE_ROTATION_3D)
			if source_index < 0 or track < 0: continue
			var source_pose = source_skeleton.get_bone_global_pose(source_index).basis.get_rotation_quaternion()
			var source_rest = source_skeleton.get_bone_global_rest(source_index).basis.get_rotation_quaternion()
			var target_rest = target_skeleton.get_bone_global_rest(target_index).basis.get_rotation_quaternion()
			var desired_global = source_pose * source_rest.inverse() * target_rest
			var parent = target_skeleton.get_bone_parent(target_index)
			var parent_global = Quaternion.IDENTITY
			if parent >= 0: parent_global = target_skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
			var retargeted = (parent_global.inverse() * desired_global).normalized()
			target_skeleton.set_bone_pose_rotation(target_index, retargeted)
			target_skeleton.force_update_all_bone_transforms()
			result.rotation_track_insert_key(track, result.length * float(frame) / 60.0, retargeted)
	print("RETARGET result=", ResourceSaver.save(result, OUTPUT), " tracks=", result.get_track_count())
	get_tree().quit()

func _source_name(target: String) -> String:
	var names = {
		"Hips":"Hips", "Spine":"Spine", "Chest":"Spine1", "UpperChest":"Spine2", "Neck":"Neck", "Head":"Head",
		"LeftUpperArm":"LeftArm", "RightUpperArm":"RightArm", "LeftLowerArm":"LeftForeArm", "RightLowerArm":"RightForeArm",
		"LeftUpperLeg":"LeftUpLeg", "RightUpperLeg":"RightUpLeg", "LeftLowerLeg":"LeftLeg", "RightLowerLeg":"RightLeg",
		"LeftToes":"LeftToeBase", "RightToes":"RightToeBase"
	}
	if names.has(target): return "mixamorig_" + names[target]
	for side in ["Left", "Right"]:
		if target in [side + "Shoulder", side + "Hand", side + "Foot"]: return "mixamorig_" + target
		for finger in ["Thumb", "Index", "Middle", "Ring", "Little"]:
			var mixamo_finger = "Pinky" if finger == "Little" else finger
			for part in ["Proximal", "Intermediate", "Distal"]:
				if target == side + finger + part:
					var number = {"Proximal":"1", "Intermediate":"2", "Distal":"3"}[part]
					return "mixamorig_" + side + "Hand" + mixamo_finger + number
	return ""
