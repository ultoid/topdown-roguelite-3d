extends Node3D

const OUTPUT_DIR = "res://Assets/Models/Animation/Unarmed"

func _ready():
	await get_tree().process_frame
	var idle: Animation = $Player.animation_player.get_animation("base/idle")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	$Player/PlayerMovement.set_physics_process(false)
	$Player.animation_tree.active = false
	var skeleton: Skeleton3D = $Player.find_child("GeneralSkeleton", true, false)
	_create_attack(idle, skeleton, "punch", 0.55, "RightHand", ["RightLowerArm", "RightUpperArm"], Vector3(-25, 32, 0), Vector3(-19, 43, 48))
	_create_attack(idle, skeleton, "kick", 0.8, "RightFoot", ["RightLowerLeg", "RightUpperLeg"], Vector3(-10, -30, 25), Vector3(-10, -15, 68))
	get_tree().quit()

func _create_attack(idle: Animation, skeleton: Skeleton3D, name: String, duration: float, endpoint: String, chain: Array, windup_target: Vector3, strike_target: Vector3):
	var ap: AnimationPlayer = $Player.animation_player
	ap.play("base/idle")
	ap.seek(0.0, true)
	skeleton.force_update_all_bone_transforms()
	var start_rotations := {}
	for bone in chain:
		var idx = skeleton.find_bone(bone)
		start_rotations[bone] = skeleton.get_bone_pose_rotation(idx)
	_solve(skeleton, endpoint, chain, windup_target)
	var windup_rotations := {}
	for bone in chain:
		windup_rotations[bone] = skeleton.get_bone_pose_rotation(skeleton.find_bone(bone))
	for bone in chain:
		skeleton.set_bone_pose_rotation(skeleton.find_bone(bone), start_rotations[bone])
	skeleton.force_update_all_bone_transforms()
	_solve(skeleton, endpoint, chain, strike_target)
	var strike_rotations := {}
	for bone in chain:
		strike_rotations[bone] = skeleton.get_bone_pose_rotation(skeleton.find_bone(bone))
	print("UNARMED target=", name, " actual=", skeleton.get_bone_global_pose(skeleton.find_bone(endpoint)).origin, " requested=", strike_target)
	var anim: Animation = idle.duplicate(true)
	anim.length = duration
	anim.loop_mode = Animation.LOOP_NONE
	for index in range(anim.get_track_count()):
		var type = anim.track_get_type(index)
		var path = anim.track_get_path(index)
		var initial = anim.track_get_key_value(index, 0)
		while anim.track_get_key_count(index) > 0:
			anim.track_remove_key(index, 0)
		if type == Animation.TYPE_ROTATION_3D:
			var base: Quaternion = initial
			var bone = str(path.get_subname(0)) if path.get_subname_count() > 0 else ""
			anim.rotation_track_insert_key(index, 0.0, base)
			anim.rotation_track_insert_key(index, duration * 0.2, windup_rotations.get(bone, base))
			anim.rotation_track_insert_key(index, duration * 0.48, strike_rotations.get(bone, base))
			anim.rotation_track_insert_key(index, duration, base)
		elif type == Animation.TYPE_POSITION_3D:
			anim.position_track_insert_key(index, 0.0, initial)
			anim.position_track_insert_key(index, duration, initial)
	var result = ResourceSaver.save(anim, OUTPUT_DIR.path_join(name + ".tres"))
	print("UNARMED saved=", name, " result=", result, " tracks=", anim.get_track_count())

func _solve(skeleton: Skeleton3D, endpoint: String, chain: Array, target: Vector3):
	var end_index := skeleton.find_bone(endpoint)
	for iteration in range(40):
		for bone in chain:
			skeleton.force_update_all_bone_transforms()
			var joint := skeleton.find_bone(bone)
			var joint_pose := skeleton.get_bone_global_pose(joint)
			var origin := joint_pose.origin
			var from := skeleton.get_bone_global_pose(end_index).origin - origin
			var to := target - origin
			if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
				continue
			var delta := Quaternion(from.normalized(), to.normalized())
			var global_rotation := joint_pose.basis.get_rotation_quaternion()
			var parent := skeleton.get_bone_parent(joint)
			var parent_rotation := Quaternion.IDENTITY
			if parent >= 0:
				parent_rotation = skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
			skeleton.set_bone_pose_rotation(joint, (parent_rotation.inverse() * delta * global_rotation).normalized())
	skeleton.force_update_all_bone_transforms()
