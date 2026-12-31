extends CharacterBody3D

const Detection := preload("res://Scripts/Enemy/enemy_detection.gd")
var modulate: Color = Color(1, 1, 1) # Dummy for 3D

@export var speed: float = 0.7
@export var max_health: int = 30
@export var damage: int = 5
@export_enum("netral", "api", "air", "tanah", "udara", "listrik", "es", "besi", "suara", "cahaya", "kegelapan") var element: String = "netral"

@export var chase_radius: float = 12.0
@export var lose_interest_radius: float = 18.0
var alert_distance := 0.0
@export var leash_radius: float = 25.0
@export var ideal_min_dist: float = 2.3
@export var ideal_max_dist: float = 12.0

const GRAVITY := 20.0
const WALK_PACE := 0.7
const SPEAR_PROJECTILE := preload("res://Scenes/Skills/spear_projectile.tscn")
const HitReaction := preload("res://Scripts/System/hit_reaction.gd")
const Defeat := preload("res://Scripts/Enemy/enemy_defeat.gd")

var current_health: int
var is_dead := false
var hit_reaction: HitReaction
var hp_bar: ProgressBar = null
var health_display: Node3D
var knockback_velocity: Vector3 = Vector3.ZERO

var is_chasing: bool = false
var spawn_position: Vector3
var shoot_timer: float = 0.0
var throwing := false
var spear_released := false
var throw_target := Vector3.ZERO
var release_time := 0.0

var player: Node3D
var combat_target: Node3D

@onready var sprite: Node3D = $Visuals
@onready var animation_player: AnimationPlayer = $Visuals/Leprechaun/AnimationPlayer
@onready var skeleton: Skeleton3D = $Visuals/Leprechaun/Skeleton3D
@onready var spear_socket: BoneAttachment3D = $Visuals/Leprechaun/Skeleton3D/SpearSocket
@onready var held_spear: MeshInstance3D = $Visuals/Leprechaun/Skeleton3D/SpearSocket/HeldSpear

var status_manager: StatusEffectManager = null

func _ready():
	release_time = animation_player.get_animation(&"attack").get_marker_time(&"release")
	animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation_player.play(&"idle")
	animation_player.advance(0.0)

	hit_reaction = HitReaction.new()
	hit_reaction.torso_bone = &"mune"
	hit_reaction.head_bone = &"kubi"
	hit_reaction.strength = 0.29
	skeleton.add_child(hit_reaction)

	status_manager = StatusEffectManager.new()
	add_child(status_manager)
	status_manager.setup(self)
	current_health = max_health
	
	health_display = preload("res://Scripts/UI/enemy_health_bar.gd").new()
	add_child(health_display)
	health_display.configure(1.8, max_health)
	hp_bar = health_display.hp_bar
	
	spawn_position = global_position
	add_to_group("Enemy")
	
	var players = get_tree().get_nodes_in_group("Player")
	if players.size() > 0:
		player = players[0]

func _physics_process(delta: float) -> void:
	shoot_timer = maxf(0.0, shoot_timer - delta)
	var pushed := knockback_velocity != Vector3.ZERO
	var can_move := not status_manager or status_manager.can_move()
	var can_attack := current_health > 0 and (not status_manager or status_manager.can_attack())
	if pushed:
		velocity.x = knockback_velocity.x
		velocity.z = knockback_velocity.z
		knockback_velocity = knockback_velocity.lerp(Vector3.ZERO, 0.1)
		if knockback_velocity.length_squared() < 0.01:
			knockback_velocity = Vector3.ZERO
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	combat_target = Detection.choose_target(self, player)
	var has_target: bool = is_instance_valid(combat_target)
	if throwing and (pushed or not can_attack or not has_target):
		_finish_throw()
	if not pushed and not throwing and current_health > 0:
		_update_position(can_move, can_attack, has_target)

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	if throwing:
		_advance_throw(delta)
	else:
		_advance_locomotion(delta, can_move and not pushed)

func _update_position(can_move: bool, can_attack: bool, has_target: bool) -> void:
	if has_target:
		var target := combat_target
		var offset := target.global_position - global_position
		var target_distance := offset.length()
		var forward := Vector3(offset.x, 0.0, offset.z).normalized()
		var aggro_range := chase_radius
		if status_manager and status_manager.has_effect("blind"):
			aggro_range *= 0.2
		if Detection.is_taunted_by(self, target):
			is_chasing = true
		elif not Detection.within_leash(self, target, spawn_position, leash_radius) or (target.get("status_manager") and target.status_manager.has_effect("shadow_walk")):
			is_chasing = false
		elif is_chasing:
			is_chasing = target_distance <= maxf(lose_interest_radius, alert_distance)
		else:
			alert_distance = 0.0
			is_chasing = target_distance <= aggro_range and Detection.can_see(self, target)

		if is_chasing:
			_face_direction(forward)
			if shoot_timer <= 0.0 and can_attack and target_distance <= ideal_max_dist:
				_start_throw()
			elif can_move and target_distance > ideal_max_dist:
				_walk_in_direction(forward)
			elif can_move and target_distance < ideal_min_dist:
				_walk_in_direction(-forward)
			return

	var to_spawn := spawn_position - global_position
	to_spawn.y = 0.0
	if can_move and to_spawn.length_squared() > 0.25:
		var forward := to_spawn.normalized()
		_walk_in_direction(forward)
		_face_direction(forward)

func _walk_in_direction(direction: Vector3) -> void:
	var move_speed := speed
	if status_manager:
		direction = status_manager.get_override_movement(direction)
		move_speed *= status_manager.get_speed_multiplier()
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed

func _face_direction(direction: Vector3) -> void:
	if not direction.is_zero_approx():
		sprite.look_at(sprite.global_position + direction, Vector3.UP)

func _start_throw() -> void:
	var target := combat_target if is_instance_valid(combat_target) else player
	var collider := target.get_node_or_null("CollisionShape3D") as CollisionShape3D
	throw_target = target.global_position.lerp(collider.global_position, 0.6) if collider else target.global_position + Vector3.UP * 0.85
	var attack_speed := status_manager.get_attack_speed_multiplier() if status_manager else 1.0
	shoot_timer = 2.0 / attack_speed
	throwing = true
	spear_released = false
	animation_player.speed_scale = 1.0
	animation_player.play(&"attack", 0.07)

func _advance_throw(delta: float) -> void:
	var time_after_step := animation_player.current_animation_position + delta
	animation_player.advance(delta)
	if not spear_released and time_after_step >= release_time:
		_release_spear()
	if not animation_player.is_playing():
		_finish_throw()

func _release_spear() -> void:
	spear_released = true
	var grip := skeleton.get_bone_global_pose(spear_socket.bone_idx).origin
	var release_position := skeleton.to_global(grip)
	var level := get_tree().current_scene
	if not level:
		level = get_parent()
	var projectile := SPEAR_PROJECTILE.instantiate()
	level.add_child(projectile)
	projectile.launch(release_position, throw_target, self, damage, element)
	held_spear.hide()

func _finish_throw() -> void:
	throwing = false
	held_spear.show()
	animation_player.play(&"idle", 0.1)

func _advance_locomotion(delta: float, can_walk: bool) -> void:
	var clip := &"idle"
	var playback_speed := 1.0
	if can_walk and Vector2(velocity.x, velocity.z).length_squared() > 0.0025:
		var motion := get_real_velocity()
		var pace := Vector2(motion.x, motion.z).length()
		if pace > 0.05:
			clip = &"walk"
			playback_speed = pace / WALK_PACE
			if motion.dot(-sprite.global_basis.z) < 0.0:
				playback_speed = -playback_speed

	if animation_player.assigned_animation != clip:
		animation_player.play(clip, 0.12, 1.0, playback_speed < 0.0)
	animation_player.speed_scale = playback_speed
	animation_player.advance(delta)

# Melee contact (in case player touches them)
func _on_contact_hitbox_body_entered(body):
	if body.is_in_group("Player") and body.has_method("take_damage"):
		body.take_damage(damage, global_position, element)
		knockback_velocity = (global_position - body.global_position).normalized() * 1.5

func take_damage(amount: int, knockback_source: Vector3 = Vector3.ZERO, atk_elements: Array = ["netral"], _kb_force: float = 3.464):
	if current_health <= 0 or is_queued_for_deletion():
		return
	var multiplier = 1.0
	if get_node_or_null("/root/Global"):
		multiplier = Global.get_element_multiplier(atk_elements, element)
		
	var final_damage = int(amount * multiplier)
	
	if final_damage <= 0 and multiplier == 0.0:
		spawn_damage_text("Immune!", Color(0.8, 0.8, 0.8))
		return
		
	if status_manager:
		final_damage = int(final_damage * status_manager.get_damage_taken_multiplier())
		status_manager.handle_damage_taken()
		
	current_health -= final_damage
	var defeated := current_health <= 0
	if throwing and final_damage > 0:
		_finish_throw()
	if final_damage > 0 and not defeated:
		hit_reaction.play(knockback_source, -sprite.global_basis.z)
	if is_instance_valid(hp_bar):
		health_display.show_damage(current_health, max_health)
	
	var dmg_color = Color(1, 1, 1) # Putih
	if multiplier > 1.0: dmg_color = Color(1, 0.5, 0.2) # Orange (Super Effective)
	elif multiplier < 1.0: dmg_color = Color(0.6, 0.6, 0.6) # Abu-abu (Resisted)
	
	if atk_elements.has("CRITICAL"):
		dmg_color = Color(1, 0.1, 0.1) # Merah terang untuk kritikal
	
	spawn_damage_text(final_damage, dmg_color)
	
	if knockback_source != Vector3.ZERO:
		var knockback_direction = (global_position - knockback_source).normalized()
		knockback_velocity = knockback_direction * 2.0
	
	if defeated:
		is_dead = true
		if is_instance_valid(player) and not player.is_dead:
			player.enemies_killed += 1
		drop_loot()
		Defeat.play(self, sprite, animation_player, health_display, status_manager, knockback_source)
		return
	modulate = Color(1, 0, 0)
	await get_tree().create_timer(0.1).timeout
	modulate = Color(1, 1, 1)

func drop_loot():
	if not is_inside_tree(): return
	var level = get_tree().current_scene
	if not level: return
	var drop_position: Vector3 = level.to_local(global_position) if level is Node3D else global_position
	if randf() > 0.5:
		var coin_scene = load("res://Scenes/Items/coin.tscn")
		if coin_scene:
			var coin = coin_scene.instantiate()
			coin.position = drop_position
			level.call_deferred("add_child", coin)
			
	var exp_scene = load("res://Scenes/Items/exp_gem.tscn")
	if exp_scene:
		var exp_gem = exp_scene.instantiate()
		exp_gem.position = drop_position
		level.call_deferred("add_child", exp_gem)

func spawn_damage_text(text_val: Variant, color: Color):
	if not is_inside_tree(): return
	var label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.05
	label.text = str(text_val)
	label.modulate = color
	 
	
	get_tree().current_scene.add_child(label)
	label.global_position = global_position + Vector3(0, 2.0, 0)
	
	var tween = label.create_tween()
	tween.tween_property(label, "global_position", label.global_position + Vector3(0, 3.0, 0), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)
