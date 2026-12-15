extends "res://Scripts/Enemy/enemy.gd"

var wobble: Tween

func _ready():
	super._ready()
	speed = 0.0
	chase_radius = 0.0
	max_health = 9999999
	current_health = max_health
	damage = 0
	if hp_bar:
		hp_bar.max_value = max_health
		hp_bar.value = current_health

func _physics_process(delta):
	if knockback_velocity != Vector3.ZERO:
		velocity = knockback_velocity
		knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, 6.0 * delta)
	else:
		velocity = Vector3.ZERO
		
	# Apply gravity
	if not is_on_floor():
		velocity.y -= 9.8 * delta
		
	move_and_slide()

func take_damage(amount: int, knockback_source: Vector3 = Vector3.ZERO, atk_elements: Array = ["netral"], kb_force: float = 3.464):
	var before := current_health
	super.take_damage(amount, knockback_source, atk_elements, kb_force)
	if current_health < before and not is_queued_for_deletion():
		_wobble(knockback_source)
	if current_health <= 100000:
		current_health = max_health
		if hp_bar: hp_bar.value = current_health

func _wobble(source: Vector3) -> void:
	var away := global_position - source
	away.y = 0.0
	if source.is_zero_approx() or away.is_zero_approx():
		away = global_basis.z
	var axis := Vector3.UP.cross(away.normalized())
	var tilt := global_basis.orthonormalized().inverse() * axis * 0.21
	if wobble:
		wobble.kill()
	wobble = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	wobble.tween_property(visuals, "rotation", tilt, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	wobble.tween_property(visuals, "rotation", -tilt * 0.2, 0.12).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	wobble.tween_property(visuals, "rotation", Vector3.ZERO, 0.07).set_trans(Tween.TRANS_QUAD)
