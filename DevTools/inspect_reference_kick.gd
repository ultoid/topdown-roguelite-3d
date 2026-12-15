extends Node

func _ready():
	var packed = load("res://Assets/Models/Animation/Unarmed/Mma Kick.fbx")
	if not packed:
		print("REFERENCE failed to load")
		get_tree().quit(1)
		return
	var instance = packed.instantiate()
	add_child(instance)
	_inspect(instance)
	var source_skeleton: Skeleton3D = instance.find_child("Skeleton3D", true, false)
	var player: AnimationPlayer = instance.find_child("AnimationPlayer", true, false)
	for clip in player.get_animation_list():
		player.play(clip)
		var duration = player.get_animation(clip).length
		for step in range(11):
			var time = duration * float(step) / 10.0
			player.seek(time, true)
			source_skeleton.force_update_all_bone_transforms()
			var hand = source_skeleton.get_bone_global_pose(source_skeleton.find_bone("mixamorig_RightFoot")).origin
			var left_foot = source_skeleton.get_bone_global_pose(source_skeleton.find_bone("mixamorig_LeftFoot")).origin
			var shoulder = source_skeleton.get_bone_global_pose(source_skeleton.find_bone("mixamorig_Hips")).origin
			print("REFERENCE sample clip=", clip, " t=", time, " right=", hand - shoulder, " left=", left_foot - shoulder)
	get_tree().quit()

func _inspect(node: Node):
	if node is Skeleton3D:
		var bones := []
		for i in range(node.get_bone_count()): bones.append(node.get_bone_name(i))
		print("REFERENCE skeleton path=", node.get_path(), " bones=", bones)
	if node is AnimationPlayer:
		print("REFERENCE player path=", node.get_path(), " root=", node.root_node, " animations=", node.get_animation_list())
		for anim_name in node.get_animation_list():
			var anim: Animation = node.get_animation(anim_name)
			print("REFERENCE animation=", anim_name, " length=", anim.length, " tracks=", anim.get_track_count())
			for i in range(min(anim.get_track_count(), 12)):
				print("REFERENCE track=", anim.track_get_path(i), " type=", anim.track_get_type(i))
	for child in node.get_children(): _inspect(child)
