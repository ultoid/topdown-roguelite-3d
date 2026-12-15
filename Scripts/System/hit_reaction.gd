extends SkeletonModifier3D

var torso_bone: StringName
var head_bone: StringName
var hand_bone: StringName
var weapon_bone: StringName
var duration := 0.24
var strength := 0.26

var bend := Vector3.ZERO
var recoil: Tween
var torso_index := -1
var head_index := -1
var hand_index := -1
var weapon_index := -1

func _ready() -> void:
	var skeleton := get_skeleton()
	torso_index = skeleton.find_bone(torso_bone)
	head_index = skeleton.find_bone(head_bone)
	if not hand_bone.is_empty() and not weapon_bone.is_empty():
		hand_index = skeleton.find_bone(hand_bone)
		weapon_index = skeleton.find_bone(weapon_bone)

func play(impact_source: Vector3, forward: Vector3) -> void:
	var away := get_skeleton().global_position - impact_source
	away.y = 0.0
	if impact_source.is_zero_approx() or away.is_zero_approx():
		away = Vector3(-forward.x, 0.0, -forward.z)
	var peak := Vector3.UP.cross(away.normalized()) * strength
	if recoil:
		recoil.kill()
	recoil = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	recoil.tween_property(self, "bend", peak, duration * 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	recoil.tween_property(self, "bend", -peak * 0.12, duration * 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	recoil.tween_property(self, "bend", Vector3.ZERO, duration * 0.2).set_trans(Tween.TRANS_QUAD)

func _process_modification() -> void:
	if torso_index < 0 or bend.is_zero_approx():
		return
	var skeleton := get_skeleton()
	var axis := skeleton.global_basis.orthonormalized().inverse() * bend.normalized()
	var angle := bend.length()
	var grip := Transform3D.IDENTITY
	var has_weapon := hand_index >= 0 and weapon_index >= 0
	if has_weapon:
		# Bovian's axe is on its own branch instead of being parented to the wrist.
		grip = skeleton.get_bone_global_pose(hand_index).affine_inverse() * skeleton.get_bone_global_pose(weapon_index)

	_bend_bone(skeleton, torso_index, axis, angle)
	if head_index >= 0:
		_bend_bone(skeleton, head_index, axis, angle * 0.4)
	if has_weapon:
		skeleton.set_bone_global_pose(weapon_index, skeleton.get_bone_global_pose(hand_index) * grip)

func _bend_bone(skeleton: Skeleton3D, index: int, axis: Vector3, angle: float) -> void:
	var pose := skeleton.get_bone_global_pose(index)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(index, pose)
