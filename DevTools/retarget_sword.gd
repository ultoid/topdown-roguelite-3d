extends SceneTree

func _initialize(): call_deferred("run")
func run():
 var target = load("res://Scenes/Entities/Player/player.tscn").instantiate()
 root.add_child(target)
 var target_skeleton: Skeleton3D = target.find_child("GeneralSkeleton", true, false)
 var library: AnimationLibrary = load("res://Assets/Models/Player/Luneth/gameplay_animations.res").duplicate(true)
 var idle: Animation = library.get_animation("idle")
 var jobs = [
  ["Standing Idle Looking Ver. 1.fbx", "sword_idle", 0.0, 11.2666667, true],
  ["One Hand Sword Combo.fbx", "sword_attack_1", 0.30, 1.32, false],
  ["One Hand Sword Combo.fbx", "sword_attack_2", 1.32, 2.23, false],
  ["One Hand Sword Combo.fbx", "sword_attack_3", 2.23, 3.35, false],
  ["Sword And Shield Attack.fbx", "sword_heavy", 0.0, 1.3, false],
 ]
 for job in jobs:
  var source = load("res://Assets/Models/Animation/Sword/" + job[0]).instantiate()
  root.add_child(source)
  var sk: Skeleton3D = source.find_child("Skeleton3D", true, false)
  var ap: AnimationPlayer = source.find_child("AnimationPlayer", true, false)
  var result: Animation = idle.duplicate(true)
  result.length = job[3] - job[2]
  result.loop_mode = Animation.LOOP_LINEAR if job[4] else Animation.LOOP_NONE
  for i in result.get_track_count():
   var type = result.track_get_type(i)
   var initial = result.track_get_key_value(i, 0)
   while result.track_get_key_count(i) > 0: result.track_remove_key(i, 0)
   if type == Animation.TYPE_POSITION_3D:
    result.position_track_insert_key(i, 0.0, initial)
    result.position_track_insert_key(i, result.length, initial)
   elif type == Animation.TYPE_ROTATION_3D:
    var path = result.track_get_path(i)
    var target_name = str(path.get_subname(0)) if path.get_subname_count() > 0 else ""
    if sk.find_bone(_source_name(target_name)) < 0:
     result.rotation_track_insert_key(i, 0.0, initial)
     result.rotation_track_insert_key(i, result.length, initial)
  var frames = ceili(result.length * 30.0)
  ap.play("mixamo_com")
  for frame in range(frames + 1):
   var time = result.length * float(frame) / frames
   ap.seek(float(job[2]) + time, true)
   sk.force_update_all_bone_transforms()
   for i in target_skeleton.get_bone_count():
    var target_name = target_skeleton.get_bone_name(i)
    var source_name = _source_name(target_name)
    var source_index = sk.find_bone(source_name)
    var track = result.find_track(NodePath("%GeneralSkeleton:" + target_name), Animation.TYPE_ROTATION_3D)
    if source_index < 0 or track < 0: continue
    var source_pose = sk.get_bone_global_pose(source_index).basis.get_rotation_quaternion()
    var source_rest = sk.get_bone_global_rest(source_index).basis.get_rotation_quaternion()
    var target_rest = target_skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
    var desired = source_pose * source_rest.inverse() * target_rest
    var parent = target_skeleton.get_bone_parent(i)
    var parent_global = Quaternion.IDENTITY
    if parent >= 0: parent_global = target_skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
    var rotation = (parent_global.inverse() * desired).normalized()
    target_skeleton.set_bone_pose_rotation(i, rotation)
    target_skeleton.force_update_all_bone_transforms()
    result.rotation_track_insert_key(track, time, rotation)
  if library.has_animation(job[1]): library.remove_animation(job[1])
  library.add_animation(job[1], result)
  print("GENERATED ",job[1]," duration=",result.length)
  source.free()
 print("SAVE=",ResourceSaver.save(library,"res://Assets/Models/Player/Luneth/gameplay_animations.res"))
 target.free()
 quit()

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
