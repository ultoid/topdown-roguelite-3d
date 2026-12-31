extends CharacterBody3D

const Detection := preload("res://Scripts/Enemy/enemy_detection.gd")

signal health_changed(current: int, maximum: int)
signal boss_died

enum State { GROUND, SWING, JUMP_WINDUP, AIRBORNE, LANDING }

const GRAVITY := 24.0
const WALK_PACE := 1.45
const JUMP_RANGE := 6.6
const LANDING_CLEARANCE_SPEED := 3.2
const COIN := preload("res://Scenes/Items/coin.tscn")
const EXP_GEM := preload("res://Scenes/Items/exp_gem.tscn")
const HitReaction := preload("res://Scripts/System/hit_reaction.gd")
const LandingImpact := preload("res://Scripts/Enemy/bovian_impact.gd")

@export var boss_name := "Minotaur"
@export var speed := WALK_PACE
@export var max_health := 200
@export var damage := 15
@export_enum("netral", "api", "air", "tanah", "udara", "listrik", "es", "besi", "suara", "cahaya", "kegelapan") var element: String = "netral"
@export var chase_radius := 11.0
@export var lose_interest_radius := 18.0
var alert_distance := 0.0
@export var leash_radius := 25.0
@export var melee_range := 3.0
@export var slam_radius := 2.25
@export var show_reward_shop := true
var collect_rewards_on_defeat := false

var modulate := Color.WHITE # StatusEffectManager expects a modulate property.
var current_health: int
var is_dead := false
var intro_invulnerable := false
var defeat_slow_active := false
var previous_time_scale := 1.0
var defeat_time_scale := 0.25
var defeat_skeleton: Skeleton3D
var defeat_original: Dictionary = {}
var defeat_hand_index := -1
var defeat_weapon_index := -1
var defeat_weapon_grip := Transform3D.IDENTITY
var hit_reaction: HitReaction
var state := State.GROUND
var player: CharacterBody3D
var combat_target: Node3D
var status_manager: StatusEffectManager

var spawn_position: Vector3
var chasing := false
var knockback_velocity := Vector3.ZERO
var attack_cooldown := 0.0
var jump_cooldown := 0.0
var jump_target := Vector3.ZERO
var jump_speed := 0.0
var jump_contacts: Array[CharacterBody3D] = []
var swing_hit_time := 0.0
var takeoff_time := 0.0
var landing_time := 0.0

@onready var visuals: Node3D = $Visuals
@onready var animation_player: AnimationPlayer = $Visuals/Bovian/AnimationPlayer
@onready var landing_zone: Node3D = $LandingZone
@onready var body_shape: CollisionShape3D = $CollisionShape3D

func _ready() -> void:
	status_manager = StatusEffectManager.new()
	add_child(status_manager)
	status_manager.setup(self)
	current_health = max_health
	player = get_tree().get_first_node_in_group("Player") as CharacterBody3D
	spawn_position = global_position
	add_to_group("Enemy")
	add_to_group("Boss")

	swing_hit_time = animation_player.get_animation(&"attack").get_marker_time(&"hit")
	var jump := animation_player.get_animation(&"jump")
	takeoff_time = jump.get_marker_time(&"takeoff")
	landing_time = jump.get_marker_time(&"land")
	landing_zone.scale = Vector3(slam_radius, 1.0, slam_radius)
	animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation_player.play(&"idle")
	animation_player.advance(0.0)
	hit_reaction = HitReaction.new()
	hit_reaction.torso_bone = &"hara"
	hit_reaction.head_bone = &"kubi"
	hit_reaction.hand_bone = &"R_tekubi"
	hit_reaction.weapon_bone = &"f064_w"
	hit_reaction.strength = 0.19
	hit_reaction.duration = 0.28
	$Visuals/Bovian/Skeleton3D.add_child(hit_reaction)
	health_changed.emit(current_health, max_health)

func _exit_tree() -> void:
	_restore_defeat_time_scale()
	for body in jump_contacts:
		if is_instance_valid(body):
			body.remove_collision_exception_with(self)

func _physics_process(delta: float) -> void:
	if is_dead or intro_invulnerable:
		return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player") as CharacterBody3D
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	jump_cooldown = maxf(0.0, jump_cooldown - delta)
	combat_target = Detection.choose_target(self, player)
	var has_target: bool = is_instance_valid(combat_target)
	var can_move := status_manager.can_move()
	var can_attack := has_target and status_manager.can_attack()
	if (state == State.SWING or state == State.JUMP_WINDUP) and (not can_attack or not can_move):
		_return_to_ground()

	velocity.x = 0.0
	velocity.z = 0.0
	var clearing_contact := state != State.AIRBORNE and _clear_jump_contacts(delta)
	var pushed := state == State.GROUND and not knockback_velocity.is_zero_approx()
	if not clearing_contact:
		if pushed:
			_set_horizontal_motion(knockback_velocity)
			knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, 3.0 * delta)
		elif state == State.GROUND and can_move and is_on_floor():
			_update_ground_motion(has_target, can_attack)
		elif state == State.AIRBORNE:
			var remaining := jump_target - global_position
			remaining.y = 0.0
			_set_horizontal_motion(remaining.limit_length(jump_speed * delta) / delta)

	if is_on_floor() and state != State.AIRBORNE:
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	_advance_animation(delta, can_move and not pushed)

func _update_ground_motion(has_target: bool, can_attack: bool) -> void:
	if has_target:
		var target := combat_target
		var offset := target.global_position - global_position
		var aggro_range := chase_radius * (0.2 if status_manager.has_effect("blind") else 1.0)
		if Detection.is_taunted_by(self, target):
			chasing = true
		elif not Detection.within_leash(self, target, spawn_position, leash_radius) or (target.get("status_manager") and target.status_manager.has_effect("shadow_walk")):
			chasing = false
		else:
			if not chasing: alert_distance = 0.0
			chasing = offset.length() <= maxf(lose_interest_radius, alert_distance) if chasing else offset.length() <= aggro_range and Detection.can_see(self, target)
		if chasing:
			var forward := Vector3(offset.x, 0.0, offset.z).normalized()
			var distance := Vector2(offset.x, offset.z).length()
			_face(forward)
			if distance <= melee_range and absf(offset.y) <= 1.3:
				if attack_cooldown <= 0.0 and can_attack:
					state = State.SWING
					attack_cooldown = 1.35 / status_manager.get_attack_speed_multiplier()
					_play_action(&"attack")
			elif can_attack and jump_cooldown <= 0.0 and distance <= JUMP_RANGE and _mark_jump_target():
				state = State.JUMP_WINDUP
				jump_cooldown = 4.2 / status_manager.get_attack_speed_multiplier()
				_play_action(&"jump")
			else:
				_walk(forward)
			return

	chasing = false
	var home := spawn_position - global_position
	home.y = 0.0
	if home.length_squared() > 0.16:
		_walk(home.normalized())

func _walk(direction: Vector3) -> void:
	var motion := status_manager.get_override_movement(direction)
	_set_horizontal_motion(motion * speed * status_manager.get_speed_multiplier())
	_face(Vector3(motion.x, 0.0, motion.z))

func _face(direction: Vector3) -> void:
	if not direction.is_zero_approx():
		visuals.look_at(visuals.global_position + direction, Vector3.UP)

func _set_horizontal_motion(motion: Vector3) -> void:
	velocity.x = motion.x
	velocity.z = motion.z

func _mark_jump_target() -> bool:
	var focus := combat_target if is_instance_valid(combat_target) else player
	var target := focus.global_position
	var floor_hit := _find_jump_floor(target, 3.0, _jump_characters())
	if floor_hit.is_empty():
		return false
	jump_target = floor_hit.position
	if absf(jump_target.y - global_position.y) > 1.25:
		return false
	landing_zone.global_position = jump_target + Vector3.UP * 0.025
	landing_zone.show()
	return true

func _play_action(clip: StringName) -> void:
	animation_player.speed_scale = 1.0
	animation_player.play(clip, 0.12)
	animation_player.advance(0.0)

func _launch_jump() -> void:
	for body in _jump_characters():
		_ignore_jump_contact(body)
	var travel := jump_target - global_position
	var duration := landing_time - takeoff_time
	jump_speed = Vector2(travel.x, travel.z).length() / duration
	# Offset the first gravity step so the ballistic arc reaches the landing marker.
	var physics_step := 1.0 / Engine.physics_ticks_per_second
	velocity.y = 0.5 * GRAVITY * (duration + physics_step) + travel.y / duration
	state = State.AIRBORNE

func _jump_characters() -> Array[CharacterBody3D]:
	var characters: Array[CharacterBody3D] = []
	for node in get_tree().get_nodes_in_group("Player") + get_tree().get_nodes_in_group("Ally") + get_tree().get_nodes_in_group("Enemy"):
		if node is CharacterBody3D and node != self:
			characters.append(node)
	return characters

func _find_jump_floor(at: Vector3, depth: float, characters: Array[CharacterBody3D]) -> Dictionary:
	var exclude: Array[RID] = [get_rid()]
	for character in characters:
		exclude.append(character.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(
		at + Vector3.UP * 0.4, at - Vector3.UP * depth, collision_mask, exclude
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and not hit.collider is CharacterBody3D and hit.normal.y >= cos(floor_max_angle):
		return hit
	return {}

func _ignore_jump_contact(body: CharacterBody3D) -> void:
	if body in jump_contacts:
		return
	jump_contacts.append(body)
	add_collision_exception_with(body)
	body.add_collision_exception_with(self)

func _clear_jump_contacts(delta: float) -> bool:
	if jump_contacts.is_empty():
		return false

	# Delay solid contact until the bodies have separated after the slam.
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body_shape.shape
	query.transform = body_shape.global_transform
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.margin = safe_margin + 0.035
	var overlaps := get_world_3d().direct_space_state.intersect_shape(query)
	var touching: Array[CharacterBody3D] = []
	for contact in overlaps:
		var body := contact.collider as CharacterBody3D
		if body and body in jump_contacts and body not in touching:
			touching.append(body)
	for i in range(jump_contacts.size() - 1, -1, -1):
		var body := jump_contacts[i]
		if is_instance_valid(body) and body in touching:
			continue
		if is_instance_valid(body):
			remove_collision_exception_with(body)
			body.remove_collision_exception_with(self)
		jump_contacts.remove_at(i)
	if touching.is_empty():
		return false

	var direction := Vector3.ZERO
	for body in touching:
		direction += global_position - body.global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		direction = visuals.global_basis.z
	direction = direction.normalized()
	var step := LANDING_CLEARANCE_SPEED * delta
	var lateral := direction.cross(Vector3.UP)
	for candidate: Vector3 in [direction, lateral, -lateral, -direction]:
		if not test_move(global_transform, candidate * step) and not _find_jump_floor(
			global_position + candidate * step, 0.4, touching
		).is_empty():
			_set_horizontal_motion(candidate * LANDING_CLEARANCE_SPEED)
			break
	return true

func _land() -> void:
	state = State.LANDING
	attack_cooldown = maxf(attack_cooldown, 0.95)
	_set_horizontal_motion(Vector3.ZERO)
	animation_player.seek(landing_time, true)
	var level := get_tree().current_scene
	if level:
		var impact := LandingImpact.new()
		impact.name = "BovianImpact"
		impact.radius = slam_radius
		level.add_child(impact)
		impact.global_position = global_position
	if is_instance_valid(player) and player.has_method("apply_camera_shake"):
		player.apply_camera_shake(14.0, 0.35)
	_hit_party(global_position, slam_radius, 0.9, roundi(damage * 1.5), Vector3.ZERO, true)

func _return_to_ground() -> void:
	state = State.GROUND
	landing_zone.hide()
	_play_action(&"idle")

func _advance_animation(delta: float, can_walk: bool) -> void:
	match state:
		State.GROUND:
			var motion := get_real_velocity()
			var pace := Vector2(motion.x, motion.z).length()
			var walking := can_walk and pace > 0.08 and Vector2(velocity.x, velocity.z).length_squared() > 0.0025
			var clip := &"walk" if walking else &"idle"
			if animation_player.assigned_animation != clip:
				animation_player.play(clip, 0.14)
			animation_player.speed_scale = pace / WALK_PACE if walking else 1.0
			animation_player.advance(delta)
		State.SWING:
			var time := animation_player.current_animation_position
			animation_player.advance(delta)
			if time < swing_hit_time and time + delta >= swing_hit_time:
				_hit_player(global_position, melee_range, 1.3, damage, -visuals.global_basis.z)
			if not animation_player.is_playing():
				_return_to_ground()
		State.JUMP_WINDUP:
			animation_player.advance(delta)
			if animation_player.current_animation_position >= takeoff_time:
				_launch_jump()
		State.AIRBORNE:
			if is_on_floor():
				for i in get_slide_collision_count():
					var collision := get_slide_collision(i)
					var body := collision.get_collider() as CharacterBody3D
					if body and collision.get_normal().dot(Vector3.UP) >= cos(floor_max_angle):
						_ignore_jump_contact(body)
						return
				_land()
			else:
				var remaining := landing_time - 0.035 - animation_player.current_animation_position
				animation_player.advance(clampf(remaining, 0.0, delta))
		State.LANDING:
			animation_player.advance(delta)
			if not animation_player.is_playing():
				_return_to_ground()
			elif animation_player.current_animation_position >= landing_time + 0.18:
				landing_zone.hide()

func _hit_player(center: Vector3, reach: float, height: float, amount: int, forward := Vector3.ZERO) -> void:
	_hit_party(center, reach, height, amount, forward, false)

func _hit_party(center: Vector3, reach: float, height: float, amount: int, forward := Vector3.ZERO, check_jump_zone := false) -> void:
	var targets: Array[Node3D] = []
	if Detection.is_valid_combatant(player):
		targets.append(player)
	for ally in get_tree().get_nodes_in_group("Ally"):
		if Detection.is_valid_combatant(ally) and ally not in targets:
			targets.append(ally as Node3D)
	for target in targets:
		if check_jump_zone:
			var warned_offset := target.global_position - jump_target
			if Vector2(warned_offset.x, warned_offset.z).length_squared() > slam_radius * slam_radius:
				continue
		var offset := target.global_position - center
		var horizontal := Vector3(offset.x, 0.0, offset.z)
		if absf(offset.y) > height or horizontal.length_squared() > reach * reach:
			continue
		if not forward.is_zero_approx() and not horizontal.is_zero_approx() and forward.dot(horizontal.normalized()) < 0.7:
			continue
		var exclude: Array[RID] = [get_rid()]
		if target is CollisionObject3D:
			exclude.append(target.get_rid())
		var ray := PhysicsRayQueryParameters3D.create(
			center + Vector3.UP * 0.8, target.global_position + Vector3.UP * 0.8, collision_mask, exclude
		)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			target.take_damage(amount, center, element)

func take_damage(amount: int, knockback_source: Vector3 = Vector3.ZERO, atk_elements: Array = ["netral"], _kb_force: float = 3.464) -> void:
	if is_dead or intro_invulnerable:
		return
	var multiplier := Global.get_element_multiplier(atk_elements, element)
	if is_zero_approx(multiplier):
		spawn_damage_text("Immune!", Color(0.8, 0.8, 0.8))
		return

	var final_damage := int(amount * multiplier)
	final_damage = int(final_damage * status_manager.get_damage_taken_multiplier())
	if status_manager.has_effect("hex"):
		var reduction: float = status_manager.get_effect_data("hex").get("mdef_reduction", 0)
		final_damage += int(final_damage * reduction / 100.0)
	status_manager.handle_damage_taken()

	current_health = maxi(0, current_health - final_damage)
	is_dead = current_health == 0
	health_changed.emit(current_health, max_health)
	var text_color := Color(1.0, 0.84, 0.0)
	if atk_elements.has("CRITICAL"):
		text_color = Color(1.0, 0.1, 0.1)
	elif multiplier > 1.0:
		text_color = Color(1.0, 0.5, 0.2)
	elif multiplier < 1.0:
		text_color = Color(0.6, 0.6, 0.6)
	spawn_damage_text(final_damage, text_color)
	if is_dead:
		landing_zone.hide()
		_finish_defeat.call_deferred()
	else:
		if final_damage > 0:
			hit_reaction.play(knockback_source, -visuals.global_basis.z)
		Global.flash_red_3d(self)
		if state == State.GROUND and knockback_source != Vector3.ZERO:
			var away := global_position - knockback_source
			knockback_velocity = Vector3(away.x, 0.0, away.z).normalized() * 0.5

func _finish_defeat() -> void:
	previous_time_scale = Engine.time_scale
	defeat_time_scale = previous_time_scale * 0.25
	defeat_slow_active = true
	Engine.time_scale = defeat_time_scale
	if is_instance_valid(player):
		player.apply_camera_shake(11.0, 0.18)
	collision_layer = 0
	collision_mask = 0
	$Hurtbox.set_deferred("monitorable", false)
	animation_player.stop()
	_prepare_defeat_pose()
	var floor_position := _defeat_floor_position()
	var collapse := create_tween().set_parallel(true).set_ignore_time_scale(true)
	collapse.tween_property(visuals, "rotation:x", 0.5, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	collapse.tween_property(self, "global_position:y", floor_position.y, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.6, true, false, true).timeout
	_restore_defeat_time_scale()
	var fall := create_tween().set_parallel(true)
	fall.tween_property(visuals, "rotation:x", 1.38, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fall.tween_method(_set_defeat_pose, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	await fall.finished
	await get_tree().create_timer(0.2).timeout
	var fade := create_tween().set_parallel(true)
	for geometry in visuals.find_children("*", "GeometryInstance3D", true, false):
		fade.tween_property(geometry, "transparency", 1.0, 0.9)
	# Ensure the sequence finishes even if an alternative visual has no mesh.
	fade.tween_interval(0.9)
	await fade.finished
	var level := get_tree().current_scene
	if level:
		var hud := level.get_node_or_null("BossHUD")
		if hud:
			hud.queue_free()
		for i in 5:
			_drop_reward(COIN, level)
		for i in 3:
			_drop_reward(EXP_GEM, level)
		if is_instance_valid(player) and not player.is_dead:
			player.enemies_killed += 1
			if show_reward_shop:
				var shop: CanvasLayer = load("res://Scenes/UI/buff_shop_menu.tscn").instantiate()
				level.add_child(shop)
				shop.setup(player)
	boss_died.emit()
	queue_free()



func _prepare_defeat_pose() -> void:
	defeat_skeleton = get_node_or_null("Visuals/Bovian/Skeleton3D") as Skeleton3D
	if not defeat_skeleton:
		return
	for bone_name in ["hara", "mune", "kubi", "L_kata", "R_kata", "L_hiji", "R_hiji"]:
		var index := defeat_skeleton.find_bone(bone_name)
		if index >= 0:
			defeat_original[index] = defeat_skeleton.get_bone_pose_rotation(index)
	defeat_hand_index = defeat_skeleton.find_bone("R_tekubi")
	defeat_weapon_index = defeat_skeleton.find_bone("f064_w")
	if defeat_hand_index >= 0 and defeat_weapon_index >= 0:
		defeat_weapon_grip = defeat_skeleton.get_bone_global_pose(defeat_hand_index).affine_inverse() * defeat_skeleton.get_bone_global_pose(defeat_weapon_index)

func _set_defeat_pose(weight: float) -> void:
	if not is_instance_valid(defeat_skeleton):
		return
	var rotations := {
		"hara": Vector3(0.24, 0, 0), "mune": Vector3(0.2, 0, 0),
		"kubi": Vector3(0.35, 0, 0), "L_kata": Vector3(0.35, 0, 0.35),
		"R_kata": Vector3(0.35, 0, -0.35), "L_hiji": Vector3(0.25, 0, 0),
		"R_hiji": Vector3(0.25, 0, 0)
	}
	for bone_name in rotations:
		var index := defeat_skeleton.find_bone(bone_name)
		if index >= 0 and defeat_original.has(index):
			var offset := Quaternion.from_euler(rotations[bone_name] * weight)
			defeat_skeleton.set_bone_pose_rotation(index, (defeat_original[index] * offset).normalized())
	if defeat_hand_index >= 0 and defeat_weapon_index >= 0:
		defeat_skeleton.set_bone_global_pose(defeat_weapon_index, defeat_skeleton.get_bone_global_pose(defeat_hand_index) * defeat_weapon_grip)

func _defeat_floor_position() -> Vector3:
	var excluded: Array[RID] = [get_rid()]
	for character in _jump_characters():
		excluded.append(character.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, global_position - Vector3.UP * 30.0, 1, excluded)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.position if not hit.is_empty() else global_position

func _restore_defeat_time_scale() -> void:
	if not defeat_slow_active:
		return
	if is_equal_approx(Engine.time_scale, defeat_time_scale):
		Engine.time_scale = previous_time_scale
	defeat_slow_active = false

func _drop_reward(scene: PackedScene, level: Node) -> void:
	var reward = scene.instantiate()
	var drop_position := global_position + Vector3(randf_range(-1.45, 1.45), 0.0, randf_range(-1.45, 1.45))
	reward.position = level.to_local(drop_position) if level is Node3D else drop_position
	level.add_child(reward)
	if collect_rewards_on_defeat and is_instance_valid(player) and not player.is_dead:
		reward._collect(player)

func spawn_damage_text(value: Variant, color: Color) -> void:
	var level := get_tree().current_scene
	if not level:
		return
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.05
	label.text = str(value)
	label.modulate = color
	level.add_child(label)
	label.global_position = global_position + Vector3(0.0, 3.1, 0.0)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y + 1.5, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(label.queue_free)
