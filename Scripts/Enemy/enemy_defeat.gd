extends RefCounted

const FALL_TIME := 0.46
const SETTLE_TIME := 0.10
const HOLD_TIME := 0.18
const FADE_TIME := 0.80

static func play(
	body: CharacterBody3D, visuals: Node3D, animation: AnimationPlayer,
	health_display: Node3D, status_manager: Node, impact_source: Vector3
) -> void:
	body.set_physics_process(false)
	body.velocity = Vector3.ZERO
	body.remove_from_group("Enemy")
	# Damage can arrive during a physics overlap callback.
	body.set_deferred("collision_layer", 0)
	body.set_deferred("collision_mask", 0)
	for area in body.find_children("*", "Area3D", true, false):
		if area is EnemyHurtbox:
			area.is_active = false
		area.set_deferred("monitorable", false)
		area.set_deferred("monitoring", false)
		area.set_deferred("collision_layer", 0)
		area.set_deferred("collision_mask", 0)
	if health_display:
		health_display.hide()
	if status_manager:
		status_manager.set_process(false)
		status_manager.set_physics_process(false)
	if animation:
		animation.pause()
	if not visuals:
		body.queue_free()
		return

	var away := Vector3.ZERO if impact_source.is_zero_approx() else body.global_position - impact_source
	away.y = 0.0
	if away.is_zero_approx():
		away = visuals.global_basis.z.slide(Vector3.UP)
	if away.is_zero_approx():
		away = Vector3.BACK
	var axis := Vector3.UP.cross(away.normalized())
	var start_basis := visuals.global_basis
	var start_height := visuals.global_position.y
	var ray := PhysicsRayQueryParameters3D.create(
		body.global_position + Vector3.UP * 0.2, body.global_position - Vector3.UP * 8.0, 1, [body.get_rid()]
	)
	var floor_hit := body.get_world_3d().direct_space_state.intersect_ray(ray)
	var floor_height: float = floor_hit.get("position", body.global_position).y
	var fall := body.create_tween()
	fall.tween_method(
		func(weight: float) -> void:
			visuals.global_basis = start_basis.rotated(axis, weight * 1.59)
			visuals.global_position.y = lerpf(start_height, floor_height + 0.24, weight),
		0.0, 1.0, FALL_TIME
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fall.tween_method(
		func(angle: float) -> void: visuals.global_basis = start_basis.rotated(axis, angle),
		1.59, 1.53, SETTLE_TIME
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	fall.tween_interval(HOLD_TIME)
	await fall.finished

	var fade := body.create_tween().set_parallel(true)
	for geometry in visuals.find_children("*", "GeometryInstance3D", true, false):
		fade.tween_property(geometry, "transparency", 1.0, FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_interval(FADE_TIME)
	await fade.finished
	body.queue_free()
