extends CharacterBody3D

const Detection := preload("res://Scripts/Enemy/enemy_detection.gd")
var modulate: Color = Color(1, 1, 1) # Dummy for 3D

@export var speed: float = 0.8
@export var max_health: int = 50
@export var damage: int = 10
@export_enum("netral", "api", "air", "tanah", "udara", "listrik", "es", "besi", "suara", "cahaya", "kegelapan") var element: String = "netral"
@export var exp_reward: int = 1

@export var chase_radius: float = 7.0
@export var lose_interest_radius: float = 12.0
var alert_distance := 0.0
@export var leash_radius: float = 20.0
@export var animation_player: AnimationPlayer
var is_chasing: bool = false

var current_health: int
var is_dead := false
var player: Node3D = null
var combat_target: Node3D = null
var knockback_velocity: Vector3 = Vector3.ZERO
var attack_cooldown: float = 1.5
var spawn_position: Vector3 = Vector3.ZERO
var attack_state: String = "idle"
var attack_time: float = 0.0
var retreat_time: float = 0.0
var lunge_direction: Vector3 = Vector3.ZERO
var status_manager: StatusEffectManager = null
var hp_bar: ProgressBar = null
var health_display: Node3D

const GRAVITY: float = 20.0
const ATTACK_RANGE := 2.0
const ATTACK_REACH := 0.8
# The swing in anim1 extends forward between 0.33 and 0.40 seconds.
const LUNGE_START := 0.12
const HIT_TIME := 0.35
const ATTACK_END := 0.6
const WALK := preload("res://Assets/Models/Enemy/goblin_walk.tres")
const WALK_SPEED := 1.0
const HitReaction := preload("res://Scripts/System/hit_reaction.gd")
const Defeat := preload("res://Scripts/Enemy/enemy_defeat.gd")

var player_radius := 0.5
var hit_reaction: HitReaction

@onready var hurtbox = get_node_or_null("Hurtbox")
@onready var visuals := get_node_or_null("Visuals") as Node3D

func _ready():
	if animation_player:
		var idle: Animation = animation_player.get_animation(&"anim0").duplicate()
		idle.loop_mode = Animation.LOOP_LINEAR
		var locomotion := AnimationLibrary.new()
		locomotion.add_animation(&"idle", idle)
		locomotion.add_animation(&"walk", WALK)
		animation_player.add_animation_library(&"locomotion", locomotion)
		animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		animation_player.play(&"locomotion/idle")
		animation_player.advance(0.0)

	if hurtbox is EnemyHurtbox and hurtbox.skeleton:
		hit_reaction = HitReaction.new()
		hit_reaction.torso_bone = &"hara"
		hit_reaction.head_bone = &"atama"
		hurtbox.skeleton.add_child(hit_reaction)

	status_manager = StatusEffectManager.new()
	add_child(status_manager)
	status_manager.setup(self)
	current_health = max_health
	
	health_display = preload("res://Scripts/UI/enemy_health_bar.gd").new()
	add_child(health_display)
	health_display.configure(1.5, max_health)
	hp_bar = health_display.hp_bar
	
	spawn_position = global_position # Ingat posisi lahir/awal
	# Masukkan musuh ke grup Enemy agar bisa diserang pedang
	add_to_group("Enemy")
	
	# Cari player di dalam scene
	var players = get_tree().get_nodes_in_group("Player")
	if players.size() > 0:
		player = players[0]
		var collider := player.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if collider and collider.shape is CapsuleShape3D:
			var basis := collider.global_basis
			player_radius = collider.shape.radius * maxf(basis.x.length(), basis.z.length())

func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	var pushed := knockback_velocity != Vector3.ZERO
	var can_move := not status_manager or status_manager.can_move()
	var hit_this_frame := false
	if pushed:
		velocity = knockback_velocity
		knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, 6.0 * delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		combat_target = Detection.choose_target(self, player)
		if can_move and is_instance_valid(combat_target):
			hit_this_frame = _update_combat_movement(delta)
		elif attack_state == "lunging":
			_start_retreat()

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	if hit_this_frame and Detection.is_valid_combatant(combat_target):
		var to_target := combat_target.global_position - global_position
		var direction := Vector3(to_target.x, 0.0, to_target.z)
		if to_target.length() <= ATTACK_REACH + player_radius and (
			direction.is_zero_approx() or lunge_direction.dot(direction.normalized()) >= 0.5
		) and _has_clear_swing(combat_target):
			combat_target.take_damage(damage, global_position, element)

	_update_animation(can_move and not pushed)

func _has_clear_swing(target: Node3D = combat_target) -> bool:
	if not is_instance_valid(target):
		return false
	# Check the swing at torso height and ignore the two combatants' own bodies.
	var height := Vector3.UP * 0.8
	var exclude: Array[RID] = [get_rid()]
	if target is CollisionObject3D:
		exclude.append(target.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(
		global_position + height, target.global_position + height, 1,
		exclude
	)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _update_combat_movement(delta: float) -> bool:
	var target := combat_target
	var to_player := target.global_position - global_position
	var distance := to_player.length()
	var player_direction := Vector3(to_player.x, 0.0, to_player.z).normalized()
	var actual_chase_radius := chase_radius
	if status_manager and status_manager.has_effect("blind"):
		actual_chase_radius *= 0.2
	if Detection.is_taunted_by(self, target):
		is_chasing = true
	elif not Detection.within_leash(self, target, spawn_position, leash_radius) or (target.get("status_manager") and target.status_manager.has_effect("shadow_walk")):
		is_chasing = false
	elif is_chasing:
		is_chasing = distance < maxf(lose_interest_radius, alert_distance)
	else:
		alert_distance = 0.0
		is_chasing = distance <= actual_chase_radius and Detection.can_see(self, target)

	var move_speed := speed
	var can_attack := not status_manager or status_manager.can_attack()
	if status_manager:
		move_speed *= status_manager.get_speed_multiplier()

	match attack_state:
		"lunging":
			if not can_attack:
				_start_retreat()
				return false

			var previous_time := attack_time
			attack_time += delta
			# Move only during the lunge. The clip holds its recovery before retreat.
			var lunge_step := minf(attack_time, HIT_TIME) - maxf(previous_time, LUNGE_START)
			if lunge_step > 0.0 and distance > ATTACK_REACH + player_radius:
				_set_horizontal_velocity(lunge_direction * move_speed * 5.0 * lunge_step / delta)
			if attack_time >= ATTACK_END:
				_start_retreat()
			return previous_time < HIT_TIME and attack_time >= HIT_TIME

		"returning":
			retreat_time -= delta
			if distance >= ATTACK_RANGE or retreat_time <= 0.0:
				attack_state = "idle"
				var attack_speed := status_manager.get_attack_speed_multiplier() if status_manager else 1.0
				attack_cooldown = maxf(attack_cooldown, 1.0 / attack_speed)
			else:
				_set_horizontal_velocity(-player_direction * move_speed * 2.5)

		"idle":
			if is_chasing and distance <= ATTACK_RANGE:
				_face_direction(player_direction)
				if attack_cooldown <= 0.0 and can_attack:
					attack_state = "lunging"
					attack_time = 0.0
					lunge_direction = player_direction
			else:
				var direction := player_direction
				if not is_chasing:
					var to_spawn := spawn_position - global_position
					if to_spawn.length() <= 5.0:
						return false
					direction = Vector3(to_spawn.x, 0.0, to_spawn.z).normalized()
					move_speed *= 0.8
				if status_manager:
					direction = status_manager.get_override_movement(direction)
				_set_horizontal_velocity(direction * move_speed)
				_face_direction(direction)

	return false

func _set_horizontal_velocity(motion: Vector3) -> void:
	velocity.x = motion.x
	velocity.z = motion.z

func _face_direction(direction: Vector3) -> void:
	if visuals and Vector2(direction.x, direction.z).length_squared() > 0.0001:
		visuals.look_at(visuals.global_position + Vector3(direction.x, 0.0, direction.z), Vector3.UP)

func _start_retreat() -> void:
	attack_state = "returning"
	retreat_time = 1.0

func _update_animation(can_walk: bool) -> void:
	if not animation_player:
		return

	var clip := &"locomotion/idle"
	var playback_speed := 1.0
	if attack_state == "lunging":
		clip = &"anim1"
	elif can_walk and Vector2(velocity.x, velocity.z).length_squared() > 0.0025:
		var motion := get_real_velocity()
		var ground_speed := Vector2(motion.x, motion.z).length()
		if ground_speed > 0.05:
			clip = &"locomotion/walk"
			playback_speed = ground_speed / WALK_SPEED
			if visuals and motion.dot(-visuals.global_basis.z) < 0.0:
				playback_speed = -playback_speed

	if animation_player.assigned_animation != clip or not animation_player.is_playing():
		var blend := 0.06 if clip == &"anim1" else 0.12
		animation_player.speed_scale = 1.0
		animation_player.play(clip, blend, 1.0, playback_speed < 0.0)
	animation_player.speed_scale = playback_speed

func take_damage(amount: int, knockback_source: Vector3 = Vector3.ZERO, atk_elements: Array = ["netral"], kb_force: float = 3.464):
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
		if status_manager.has_effect("hex"):
			var hex_data = status_manager.get_effect_data("hex")
			var mdef_red = hex_data.get("mdef_reduction", 0)
			final_damage += int(final_damage * (mdef_red / 100.0))
		status_manager.handle_damage_taken()
		
	current_health -= final_damage
	if is_instance_valid(hp_bar):
		health_display.show_damage(current_health, max_health)
	
	var dmg_color = Color(1, 1, 1) # Putih
	if multiplier > 1.0: dmg_color = Color(1, 0.5, 0.2) # Orange (Super Effective)
	elif multiplier < 1.0: dmg_color = Color(0.6, 0.6, 0.6) # Abu-abu (Resisted)
	
	if atk_elements.has("CRITICAL"):
		dmg_color = Color(1, 0.1, 0.1) # Merah terang untuk kritikal
	
	spawn_damage_text(final_damage, dmg_color)
	if hit_reaction and final_damage > 0 and current_health > 0:
		hit_reaction.play(knockback_source, -visuals.global_basis.z)
	
	# Hambat musuh menyerang (Interrupt / Stun ringan)
	attack_cooldown = 5.0
	if attack_state == "lunging":
		_start_retreat()
		velocity = Vector3.ZERO
	
	# Kalkulasi efek pantulan (Knockback)
	if knockback_source != Vector3.ZERO:
		# Cari arah menjauh dari sumber serangan
		var knockback_direction = (global_position - knockback_source)
		knockback_direction.y = 0 # Jangan pantulkan ke atas/bawah
		knockback_direction = knockback_direction.normalized()
		# Terapkan daya pantul
		knockback_velocity = knockback_direction * kb_force
	
	if get_node_or_null("/root/Global"):
		Global.flash_red_3d(self)
		var current_scene = get_tree().current_scene
		if current_scene:
			Global.spawn_hit_spark(global_position + Vector3(0, 1.0, 0), current_scene)
	
	if current_health <= 0:
		is_dead = true
		if is_instance_valid(player) and not player.is_dead:
			player.enemies_killed += 1
		drop_loot()
		Defeat.play(self, visuals, animation_player, health_display, status_manager, knockback_source)

func drop_loot():
	if not is_inside_tree(): return
	# Drop Koin (50% kesempatan)
	if randf() > 0.5:
		var coin_scene = load("res://Scenes/Items/coin.tscn")
		if coin_scene:
			var coin = coin_scene.instantiate()
			coin.position = global_position
			get_tree().current_scene.call_deferred("add_child", coin)
			
	if exp_reward > 0:
		var exp_gem = preload("res://Scenes/Items/exp_gem.tscn").instantiate()
		exp_gem.amount = exp_reward
		exp_gem.position = global_position
		get_tree().current_scene.call_deferred("add_child", exp_gem)

func spawn_damage_text(text_val: Variant, color: Color):
	if not is_inside_tree(): return
	var label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.05
	label.text = str(text_val)
	label.modulate = color
	label.position = global_position + Vector3(0, 2.0, 0)
	 
	
	get_tree().current_scene.add_child(label)
	
	var tween = label.create_tween()
	tween.tween_property(label, "global_position", label.global_position + Vector3(0, 3.0, 0), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)

# Signal ini disambungkan dari Area3D (Hurtbox musuh) ketika mengenai sesuatu
func _on_hurtbox_body_entered(body):
	# Dikosongkan karena sistem serangan diganti ke _physics_process
	pass
