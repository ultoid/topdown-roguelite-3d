extends Node3D

const OUTPUT_DIR = "res://Assets/Models/Animation/Locomotion"

func _ready():
	await get_tree().process_frame
	var ap: AnimationPlayer = $Player.animation_player
	var walk: Animation = ap.get_animation("base/walk")
	var run: Animation = ap.get_animation("base/run")
	var skeleton: Skeleton3D = $Player.find_child("GeneralSkeleton", true, false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	var idle := Animation.new()
	idle.length = 3.0
	idle.loop_mode = Animation.LOOP_LINEAR
	for index in range(walk.get_track_count()):
		var track_type := walk.track_get_type(index)
		if track_type != Animation.TYPE_ROTATION_3D and track_type != Animation.TYPE_POSITION_3D:
			continue
		var path := walk.track_get_path(index)
		if path.get_subname_count() > 0 and skeleton.find_bone(path.get_subname(0)) < 0:
			continue
		if track_type == Animation.TYPE_POSITION_3D and str(path) != "." and not str(path).ends_with(":Hips"):
			continue
		var target := idle.add_track(track_type)
		idle.track_set_path(target, path)
		if track_type == Animation.TYPE_ROTATION_3D:
			var first := walk.rotation_track_interpolate(index, 0.0)
			var opposite := walk.rotation_track_interpolate(index, walk.length * 0.5)
			var neutral := first.slerp(opposite, 0.5).normalized()
			var breathing := Quaternion.IDENTITY
			if str(path).ends_with(":Chest") or str(path).ends_with(":Spine"):
				breathing = Quaternion(Vector3.RIGHT, deg_to_rad(1.2))
			idle.rotation_track_insert_key(target, 0.0, neutral)
			idle.rotation_track_insert_key(target, 1.5, (neutral * breathing).normalized())
			idle.rotation_track_insert_key(target, 3.0, neutral)
		else:
			var start := walk.position_track_interpolate(index, 0.0)
			var opposite := walk.position_track_interpolate(index, walk.length * 0.5)
			var neutral := (start + opposite) * 0.5
			neutral.x = 0.0
			neutral.z = 0.0
			idle.position_track_insert_key(target, 0.0, neutral)
			idle.position_track_insert_key(target, 3.0, neutral)
	for pair in [[idle, "idle"], [walk.duplicate(true), "walk"], [run.duplicate(true), "run"]]:
		for index in range(pair[0].get_track_count() - 1, -1, -1):
			var path: NodePath = pair[0].track_get_path(index)
			if path.get_subname_count() > 0 and skeleton.find_bone(path.get_subname(0)) < 0:
				pair[0].remove_track(index)
		var result := ResourceSaver.save(pair[0], OUTPUT_DIR.path_join(pair[1] + ".tres"))
		print("LOCOMOTION saved=", pair[1], " result=", result, " tracks=", pair[0].get_track_count())
	get_tree().quit()
