extends MeshInstance3D

const WeaponFeedback := preload("res://Scripts/Skills/weapon_feedback.gd")
# Normalized clip windows cover the cut and omit the draw and recovery.
const SWING_WINDOWS := {
	&"sword_Attack1": [Vector2(0.54, 0.87)],
	&"sword_Attack2": [Vector2(0.63, 0.90)],
	&"sword_Attack3": [Vector2(0.53, 0.86)],
	&"sword_HeavyAttack": [Vector2(0.07, 0.24), Vector2(0.37, 0.60)],
	&"FatalSmash": [Vector2(0.28, 0.54)],
	&"Implosion": [Vector2(0.46, 0.64)],
}

var playback: AnimationNodeStateMachinePlayback
var attack_state: StringName

var _skeleton: Skeleton3D
var _hand_bone: int
var _blade_base_in_hand: Vector3
var _blade_tip_in_hand: Vector3
var _ribbon := ImmediateMesh.new()
var _bases: Array[Vector3] = []
var _tips: Array[Vector3] = []
var _times: Array[float] = []
var _passes: Array[int] = []
var _elapsed := 0.0
var _previous_progress := -1.0
var _last_pass := -1
var _started := false
var _stopped := false
var _lifetime := 0.12


func track_blade(hand: BoneAttachment3D, blade_base: Marker3D, blade_tip: Marker3D) -> void:
	_skeleton = hand.get_parent() as Skeleton3D
	_hand_bone = hand.bone_idx
	_blade_base_in_hand = hand.to_local(blade_base.global_position)
	_blade_tip_in_hand = hand.to_local(blade_tip.global_position)


func _ready() -> void:
	# Read the current bone pose without waiting for BoneAttachment3D's deferred transform.
	process_priority = 10
	if attack_state == &"sword_HeavyAttack" or attack_state == &"FatalSmash" or attack_state == &"Implosion":
		_lifetime = 0.16
	mesh = _ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.vertex_color_use_as_albedo = true
	material_override = glow


func stop() -> void:
	_stopped = true


func _process(delta: float) -> void:
	_elapsed += delta
	if not _stopped:
		_sample_animation()
	while not _times.is_empty() and _elapsed - _times[0] >= _lifetime:
		_bases.pop_front()
		_tips.pop_front()
		_times.pop_front()
		_passes.pop_front()
	if _stopped and _times.is_empty():
		queue_free()
		return
	_draw_ribbon()


func _sample_animation() -> void:
	if not is_instance_valid(_skeleton) or _hand_bone < 0:
		stop()
		return
	if playback.get_current_node() != attack_state:
		if _started:
			stop()
		return
	_started = true
	var length := playback.get_current_length()
	if length <= 0.0:
		return
	var progress := playback.get_current_play_position() / length
	var windows: Array = SWING_WINDOWS[attack_state]
	var last_window: Vector2 = windows.back()
	if progress > last_window.y:
		stop()
		return
	if progress <= _previous_progress:
		return
	_previous_progress = progress
	for index in windows.size():
		var window: Vector2 = windows[index]
		if progress >= window.x and progress <= window.y:
			_sample_blade(index)
			return


func _sample_blade(index: int) -> void:
	var hand_pose := _skeleton.global_transform * _skeleton.get_bone_global_pose(_hand_bone)
	var blade_base := hand_pose * _blade_base_in_hand
	var blade_tip := hand_pose * _blade_tip_in_hand
	if index != _last_pass:
		var heavy_cut := attack_state == &"sword_HeavyAttack" and index == 1
		WeaponFeedback.sword_swing_sound(get_parent(), blade_base, 0.75 if heavy_cut else 1.0, heavy_cut)
		_last_pass = index
	_bases.append(to_local(blade_base))
	_tips.append(to_local(blade_tip))
	_times.append(_elapsed)
	_passes.append(index)


func _draw_ribbon() -> void:
	_ribbon.clear_surfaces()
	if _times.size() < 2:
		return
	var has_segments := false
	for segment in _times.size() - 1:
		if _passes[segment] != _passes[segment + 1]:
			continue
		if not has_segments:
			_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			has_segments = true
		for band in 2:
			_ribbon_vertex(segment, band)
			_ribbon_vertex(segment + 1, band)
			_ribbon_vertex(segment, band + 1)
			_ribbon_vertex(segment, band + 1)
			_ribbon_vertex(segment + 1, band)
			_ribbon_vertex(segment + 1, band + 1)
	if has_segments:
		_ribbon.surface_end()


func _ribbon_vertex(sample: int, band: int) -> void:
	var freshness := clampf(1.0 - (_elapsed - _times[sample]) / _lifetime, 0.0, 1.0)
	var inner := lerpf(0.72, 0.18, freshness)
	var offsets := [inner, 0.86, 1.0]
	var tint := WeaponFeedback.STEEL.lerp(Color.WHITE, 0.55 if band == 1 else 0.0)
	tint.a = freshness * (0.90 if band == 1 else 0.0)
	_ribbon.surface_set_color(tint)
	_ribbon.surface_add_vertex(_bases[sample].lerp(_tips[sample], offsets[band]))
