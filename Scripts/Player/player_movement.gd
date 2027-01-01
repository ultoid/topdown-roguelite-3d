extends Node
class_name PlayerMovement

const BowCombat := preload("res://Scripts/Player/bow_combat.gd")
const BASIC_ATTACK_STEP_DISTANCE := 0.70
const BASIC_ATTACK_STEP_DURATION := 0.18

@onready var player: CharacterBody3D = get_parent()

var fall_start_y: float = 0.0
var was_on_floor: bool = true
var sprint_toggled: bool = false
var sprint_exhausted: bool = false
var auto_target_running: bool = false
var heavy_attack_buffer_remaining := 0.0
var _basic_attack_step_remaining := 0.0
var _basic_attack_step_direction := Vector3.ZERO

func start_basic_attack_step() -> void:
	if player.is_on_floor():
		_basic_attack_step_remaining = BASIC_ATTACK_STEP_DURATION
		var direction: Vector3 = player.last_direction
		direction.y = 0.0
		_basic_attack_step_direction = direction.normalized()

func clear_basic_attack_step() -> void:
	_basic_attack_step_remaining = 0.0

func _get_camera_relative_input() -> Vector3:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input == Vector2.ZERO:
		return Vector3.ZERO
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return Vector3(input.x, 0.0, input.y)
	var right := camera.global_basis.x
	var back := camera.global_basis.z
	right.y = 0.0
	back.y = 0.0
	if right.length_squared() < 0.0001 or back.length_squared() < 0.0001:
		return Vector3(input.x, 0.0, input.y)
	return (right.normalized() * input.x + back.normalized() * input.y).limit_length(1.0)

func _physics_process(delta):
	auto_target_running = false
	if not player.is_attacking or player.is_charge_attacking or player.is_dead or player.is_damaged or player.is_dashing or (player.status_manager and not player.status_manager.can_move()):
		clear_basic_attack_step()
	var current_y_velocity = player.velocity.y
	if not player.is_on_floor():
		var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
		current_y_velocity -= gravity * delta
		if was_on_floor:
			fall_start_y = player.global_position.y
		was_on_floor = false
	else:
		if not was_on_floor:
			var fall_distance = fall_start_y - player.global_position.y
			if fall_distance >= 5.0:
				player.take_damage(1, Vector3.ZERO, "netral", 0.0) # 1 damage for debugging fall
		was_on_floor = true
		if current_y_velocity < 0:
			current_y_velocity = 0.0

	player._update_interaction_prompt()
	
	if not Input.is_action_pressed("charge_attack"):
		player.charge_input_consumed = false

	heavy_attack_buffer_remaining = maxf(0.0, heavy_attack_buffer_remaining - delta)
	if player.is_dead or player.is_damaged or player.is_dashing or player.is_jumping or player.is_targeting or player.is_farming_targeting or player.is_doing_life_skill or player.charge_input_consumed or player.targeting_cancel_cooldown > 0.0:
		heavy_attack_buffer_remaining = 0.0
	elif player.is_attacking and player.charge_attack_cooldown <= 0.0 and Input.is_action_just_pressed("charge_attack"):
		heavy_attack_buffer_remaining = PlayerInput.ATTACK_BUFFER_SECONDS

	if player.is_farming_targeting and is_instance_valid(player.farming_indicator):
		player.farming_indicator.global_position = player.get_mouse_3d_pos()
		if player.farming_zone_ref and player.farming_zone_ref.has_method("is_valid_plot_pos"):
			if player.farming_zone_ref.is_valid_plot_pos(player.farming_indicator.global_position):
				player.farming_indicator.modulate = Color(1, 1, 1, 0.5)
			else:
				player.farming_indicator.modulate = Color(1, 0.2, 0.2, 0.8)

	if player.is_dead: return
	if player.is_doing_life_skill:
		player.velocity.x = 0
		player.velocity.z = 0
		player.velocity.y = current_y_velocity
		player.move_and_slide()
		return
	
	if player.animation_tree:
		if player.status_manager and (player.status_manager.has_effect("freeze") or player.status_manager.has_effect("sleep")):
			player.animation_tree.active = false
		else:
			player.animation_tree.active = true
	
	if player.status_manager and not player.status_manager.can_move():
		pass # Can't move if frozen
		
	if player.current_dash_cooldown > 0: player.current_dash_cooldown -= delta
	if player.charge_attack_cooldown > 0: player.charge_attack_cooldown -= delta
	if player.targeting_cancel_cooldown > 0: player.targeting_cancel_cooldown -= delta
	if player.jump_cooldown > 0: player.jump_cooldown -= delta
	for key in player.active_skill_cooldowns.keys():
		if player.active_skill_cooldowns[key] > 0:
			player.active_skill_cooldowns[key] -= delta
	
	var item_db = get_node_or_null("/root/ItemDB")
	var w_type = "None"
	if item_db and Global.equipment.get("main_weapon", "") != "":
		var w_data = item_db.get_item(Global.equipment["main_weapon"])
		w_type = w_data.get("weapon_type", "None")
	var supports_basic_leap := PlayerCombat.supports_basic_leap(w_type)
	if player.is_dead or player.is_damaged or player.is_attacking or player.is_dashing or player.is_jumping or player.is_casting or player.is_targeting or player.is_farming_targeting or player.is_animating_skill or player.is_spinning or not supports_basic_leap:
		player.player_input.locked_basic_attack_queued = false
		
	# Handle Run (Hold Shift + Direction)
	var move_keys = ["move_up", "move_down", "move_left", "move_right"]
	var is_any_move_pressed = false
	for key in move_keys:
		if Input.is_action_pressed(key):
			is_any_move_pressed = true
			
	if Global.sprint_toggle_enabled and Input.is_action_just_pressed("run"):
		sprint_toggled = not sprint_toggled
	if not Global.sprint_toggle_enabled:
		sprint_toggled = false
	var sprint_requested = sprint_toggled if Global.sprint_toggle_enabled else Input.is_action_pressed("run")
	if is_any_move_pressed and sprint_requested and not sprint_exhausted and player.current_energy > 0 and not player.is_spinning and player.magic_charge_timer == 0.0:
		player.is_running_from_double_tap = true
	else:
		player.is_running_from_double_tap = false
				
	# --- DIRECTIONAL DASH ---
	# Trigger: Spasi ditekan (jump)
	var should_trigger_dash = Input.is_action_just_pressed("jump")
	if should_trigger_dash and _get_camera_relative_input() == Vector3.ZERO:
		should_trigger_dash = false
		if not player.is_jumping and player.is_on_floor() and not player.is_dashing and not player.is_attacking and not player.is_casting and not player.is_animating_skill and not player.is_spinning and (not player.status_manager or player.status_manager.can_move()):
			player.is_jumping = true
			player.jump_timer = player.jump_duration
			player.velocity = Vector3(0.0, ProjectSettings.get_setting("physics/3d/default_gravity") * player.jump_duration * 0.5, 0.0)
			current_y_velocity = player.velocity.y
			if player.animation_player: player.animation_player.speed_scale = 1.0
			if player.state_machine: player.state_machine.start("Jump", true)

	if should_trigger_dash:
		# player.is_casting diizinkan jika itu state aim/charge ranged (player.magic_charge_timer > 0)
		# bukan casting skill biasa (player.magic_charge_timer == 0)
		var casting_blocks_dash = player.is_casting and player.magic_charge_timer == 0.0
		# player.is_attacking boleh diinterupsi oleh dash (kombinasi klik + arah + Shift)
		if not player.is_dashing and not player.is_jumping and not casting_blocks_dash and not player.is_animating_skill and not player.is_spinning:
			if player.current_dash_cooldown <= 0:
				if player.status_manager and not player.status_manager.can_move():
					var effect_name = player.status_manager.get_movement_restriction_name()
					player.spawn_floating_text("Terkena " + effect_name + "!", Color(1, 0.2, 0.2))
				elif player.current_energy >= 10.0:
					# Cancel animasi player.attack jika sedang player.attack saat dash
					if player.is_attacking:
						player.player_combat.cancel_attack()
						# if player.sword_hitbox:
						# 	player.sword_hitbox.set_deferred("disabled", true)
					# Cancel aim/charge jika sedang aim saat dash
					if player.magic_charge_timer > 0.0:
						player.magic_charge_timer = 0.0
						player.is_casting = false
						if is_instance_valid(player.magic_charge_bar):
							player.magic_charge_bar.queue_free()
					player.current_energy -= 10.0
					player.emit_signal("energy_changed", player.current_energy, player.max_energy)
					player.is_dashing = true
					if player.animation_player: player.animation_player.speed_scale = 1.0
					player.play_anim("Dash")
					if player.state_machine: player.state_machine.start("Dash", true)
					player.dash_timer = player.dash_duration / player.global_movement_scale
					
					player.current_dash_cooldown = player.player_stats.get_dash_cooldown(player.stat_agi)
					# Hitung arah dash dari input saat ini
					var dir = _get_camera_relative_input().normalized()
					# Jika tidak ada tombol arah -> dash ke arah hadap karakter
					if dir == Vector3.ZERO:
						dir = player.last_direction
					if dir == Vector3.ZERO:
						dir = Vector3(0, 0, 1) # Fallback
					# Karakter menghadap ke arah dash
					player.last_direction = dir
					if player.sprite:
						player.sprite.rotation.y = atan2(-dir.z, dir.x) + PI / 2.0
					player.velocity = dir * player.dash_speed
				else:
					player.spawn_floating_text("EP Tidak Cukup!", Color(1, 0.5, 0))
			else:
				player.spawn_floating_text("Masih Cooldown!", Color(0.4, 0.6, 1))
		
	if player.is_dashing:
		# Animasi dash sekarang in-place: gerak maju sepenuhnya dari kode.
		# Pakai kecepatan konstan agar karakter bergerak sepanjang durasi dash.
		# Sedikit ease-out di akhir (10% terakhir) agar terasa smooth saat berhenti.
		var progress = 1.0 - clamp(player.dash_timer / player.dash_duration, 0.0, 1.0)
		var ease_out = 1.0 - smoothstep(0.85, 1.0, progress)
		player.velocity = player.last_direction * (player.dash_speed * ease_out * player.global_movement_scale)

		player.velocity.y = current_y_velocity
		player.dash_timer -= delta
		player.move_and_slide()
		player.modulate.a = 0.5
		# Percepat animasi agar pas dengan durasi dash (advance seluruh tree sesuai rasio)
		if player.animation_tree:
			var current_dash_state = player.get_anim_state("Dash")
			var actual_dash_length = player._get_state_length(current_dash_state, player.dash_anim_length)
			var req_speed = (actual_dash_length / player.dash_duration) * player.global_movement_scale
			var extra_advance = delta * (req_speed - 1.0)
			if extra_advance > 0.0:
				player.animation_tree.advance(extra_advance)
		if player.dash_timer <= 0:
			player.is_dashing = false
			player.modulate.a = 1.0
			# Paksa langsung ke Idle tanpa crossfade (start = hard cut, tidak ada blend 0.2s)
			# agar tidak ada "gerakan tambahan" dari blending Dash->Idle
			if player.animation_player:
				player.animation_player.speed_scale = 1.0
			if player.state_machine:
				player.state_machine.start("Idle", true)
		return


	
	# --- FATAL SMASH / IMPLOSION: gerak lompatan & arc vertikal dihandle oleh PlayerCombat ---
	if player.is_smashing or player.player_combat.is_fighter_airborne():
		fall_start_y = player.global_position.y
		was_on_floor = true
		player.velocity = Vector3.ZERO
		return

	if player.is_targeting and player.current_targeting_skill == "fatal_smash":
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		player.velocity.y = current_y_velocity
		player.move_and_slide()
		if player.state_machine:
			player.play_anim("Idle")
		return
		
	if player.player_combat.is_fighter_attack_active():
		player.velocity = Vector3(0.0, current_y_velocity, 0.0)
		player.move_and_slide()
		return

	if player.is_jumping:
		player.jump_timer -= delta
		player.velocity.x = 0.0
		player.velocity.z = 0.0
		player.velocity.y = current_y_velocity
		player.move_and_slide()
		
		if player.jump_timer <= 0 and player.is_on_floor():
			player.is_jumping = false
			if not player.is_spinning:
				player.play_anim("Idle")
		return

	if player.knockback_velocity != Vector3.ZERO:
		player.velocity = player.knockback_velocity
		player.velocity.y = current_y_velocity
		player.knockback_velocity = player.knockback_velocity.move_toward(Vector3.ZERO, 800 * delta)
		player.move_and_slide()
		return
		
	var raw_input = _get_camera_relative_input()
	
	if player.is_live_target(player.locked_target) and (not player.target_lock_enabled or player.player_input.locked_basic_attack_queued):
		# Batal HANYA JIKA player menekan tombol gerakan BARU. 
		# Jika tombol sudah ditahan sebelum klik, biarkan auto-walk mengambil alih sementara!
		var new_movement := Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_down")
		if not player.target_lock_enabled and new_movement:
			player.locked_target = null # Batal jika player gerak sendiri
		else:
			var t_pos = player.locked_target.global_position
			var dist = player.global_position.distance_to(t_pos)
			var attack_range = 1.5
			var hitbox: Area3D = player.sword_hitbox_area
			if is_instance_valid(hitbox) and "manual_hit_radius" in hitbox:
				attack_range = hitbox.manual_hit_radius
			if attack_range <= 0.0: attack_range = 1.5
			var can_reach: bool = dist <= attack_range
			if is_instance_valid(hitbox) and hitbox.has_method("can_reach_target"):
				can_reach = hitbox.can_reach_target(player.locked_target, player)

			if w_type == "long_bow" or w_type == "staff":
				var los_excluded: Array[RID] = [player.get_rid(), player.locked_target.get_rid()]
				for ally in get_tree().get_nodes_in_group("Ally"):
					if ally is CollisionObject3D:
						los_excluded.append(ally.get_rid())
				var ray := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP, t_pos + Vector3.UP, 1, los_excluded)
				var ranged_reach := PlayerCombat.STAFF_BASIC_RANGE if w_type == "staff" else BowCombat.BOW_RANGE
				can_reach = dist <= ranged_reach and player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
			elif supports_basic_leap:
				var offset: Vector3 = t_pos - player.global_position
				var flat_distance := Vector2(offset.x, offset.z).length()
				if absf(offset.y) <= 1.0 and flat_distance <= PlayerCombat.BASIC_LEAP_RANGE:
					can_reach = player.is_on_floor() and player._target_has_line_of_sight(player.locked_target)

			if can_reach:
				# Sudah dalam jarak, saatnya menyerang!
				var dir = (t_pos - player.global_position)
				dir.y = 0
				if dir.length_squared() > 0.01:
					player.last_direction = dir.normalized()
				if not player.is_attacking and not player.is_casting and not player.is_dashing and not player.is_jumping and not player.is_damaged and not player.is_animating_skill and not player.is_spinning and (not player.status_manager or player.status_manager.can_move()):
					if w_type == "long_bow":
						player.bow_combat.start_basic()
					elif w_type == "staff":
						player.player_combat.start_staff_basic()
					else:
						player.attack(false)
					current_y_velocity = player.velocity.y
					# Hanya serang SATU kali, lalu hapus lock-on agar tidak nyepam auto-attack
					if player.is_attacking:
						player.player_input.locked_basic_attack_queued = false
						if not player.target_lock_enabled:
							player.locked_target = null
			elif not player.target_lock_enabled or raw_input.is_zero_approx():
				# Berjalan ke arah musuh
				auto_target_running = not sprint_exhausted and player.current_energy > 0
				if auto_target_running: player.is_running_from_double_tap = true
				if player.nav_agent:
					player.nav_agent.target_position = t_pos
					if not player.nav_agent.is_navigation_finished():
						var next_pos = player.nav_agent.get_next_path_position()
						raw_input = (next_pos - player.global_position)
						raw_input.y = 0
						raw_input = raw_input.normalized()
					else:
						raw_input = (t_pos - player.global_position)
						raw_input.y = 0
						raw_input = raw_input.normalized()
				else:
					raw_input = (t_pos - player.global_position)
					raw_input.y = 0
					raw_input = raw_input.normalized()

	if player.is_auto_walking:
		if raw_input != Vector3.ZERO:
			player._cancel_auto_walk()
		else:
			var dist = player.global_position.distance_to(player.auto_walk_target)
			if dist <= 25.0:
				player._complete_auto_walk()
			else:
				if player.nav_agent and not player.nav_agent.is_navigation_finished():
					var next_pos = player.nav_agent.get_next_path_position()
					if player.global_position.distance_to(next_pos) < 2.0:
						raw_input = (player.auto_walk_target - player.global_position).normalized()
					else:
						raw_input = (next_pos - player.global_position).normalized()
				else:
					raw_input = (player.auto_walk_target - player.global_position).normalized()
					
	var input_direction = raw_input.normalized() if not player.is_auto_walking else raw_input
	
	if player.is_damaged:
		input_direction = Vector3.ZERO
	
	if player.status_manager:
		if not player.status_manager.can_move() or player.is_animating_skill:
			input_direction = Vector3.ZERO
		elif input_direction != Vector3.ZERO or player.status_manager.has_effect("fear") or player.status_manager.has_effect("confuse"):
			input_direction = player.status_manager.get_override_movement(input_direction)

	if player.is_attacking:
		if player.animation_tree and not (player.animation_tree.tree_root is AnimationNodeBlendTree and player.animation_tree.tree_root.has_node("AttackTimeScale")):
			var total_speed = player.current_attack_speed * player.current_anim_speed_ratio
			if total_speed != 1.0:
				player.animation_tree.advance(delta * (total_speed - 1.0))
		
		if w_type == "long_bow" and player.bow_combat and player.bow_combat.can_move_while_aiming():
			var aim_walk_speed: float = player.walk_speed * 0.5 * player.global_movement_scale
			if player.status_manager: aim_walk_speed *= player.status_manager.get_speed_multiplier()
			player.velocity = input_direction * aim_walk_speed
			player.velocity.y = current_y_velocity
		elif player.is_charge_attacking and player.charge_lunge_timer > 0:
			player.charge_lunge_timer -= delta
			
			var current_spd = player.charge_lunge_speed
			
			if w_type == "sword" and player.charge_lunge_duration > 0:
				var progress = 1.0 - (player.charge_lunge_timer / player.charge_lunge_duration)
				
				# Fokuskan pergerakan hanya di fase melayang di udara (20% - 60% dari animasi)
				var jump_start = 0.10
				var jump_end = 0.72
				
				if progress >= jump_start and progress <= jump_end:
					var jump_length = jump_end - jump_start
					var local_progress = (progress - jump_start) / jump_length
					var actual_jump_time = player.charge_lunge_duration * jump_length
					var max_speed = (3.0 / actual_jump_time) * (PI / 2.0)
					current_spd = max_speed * sin(local_progress * PI)
				else:
					current_spd = 0.0
			
			player.velocity = player.last_direction * current_spd
			player.velocity.y = current_y_velocity
		elif not player.is_charge_attacking and player.attack_lunge_timer > 0:
			player.attack_lunge_timer -= delta
			player.velocity = player.last_direction * player.attack_lunge_speed
			player.velocity.y = current_y_velocity
		elif _basic_attack_step_remaining > 0.0:
			var before := _basic_attack_step_remaining / BASIC_ATTACK_STEP_DURATION
			_basic_attack_step_remaining = maxf(0.0, _basic_attack_step_remaining - delta)
			var after := _basic_attack_step_remaining / BASIC_ATTACK_STEP_DURATION
			# Apply the distance covered by this tick of the ease-out curve.
			var step_distance := BASIC_ATTACK_STEP_DISTANCE * (before * before - after * after)
			player.velocity = _basic_attack_step_direction * (step_distance / delta)
			player.velocity.y = current_y_velocity
		else:
			# Saat menyerang, karakter tidak bisa berlari/berjalan (diam di tempat)
			player.velocity.x = 0
			player.velocity.z = 0
			player.velocity.y = current_y_velocity
			
		player.move_and_slide()
		return
	
	var current_speed = player.walk_speed
	var anim_stride = 1.6
	var faces_locked_target: bool = (
		player.target_lock_enabled and player.is_live_target(player.locked_target)
		and not player.is_damaged and not player.is_spinning and not player.is_animating_skill
		and not player.is_targeting and not player.is_farming_targeting
	)
	
	if player.is_casting or faces_locked_target:
		player._update_aim_to_mouse(false)

	if player.is_casting:
		if w_type == "long_bow":
			current_speed = player.walk_speed * 0.25
		else:
			current_speed = player.walk_speed * 0.5
	elif player.is_running_from_double_tap and player.current_energy > 0:
		current_speed = player.run_speed
		anim_stride = 4.8
		
	if player.status_manager:
		current_speed *= player.status_manager.get_speed_multiplier()
		
	current_speed *= player.global_movement_scale
	var anim_speed = current_speed / anim_stride
			
	if player.animation_player:
		if not player.is_attacking and not player.is_casting and not player.is_dashing and not player.is_jumping and not player.is_spinning:
			player.animation_player.speed_scale = anim_speed
		elif player.magic_charge_timer == 0.0:
			player.animation_player.speed_scale = 1.0
		
	if input_direction != Vector3.ZERO:
		var physical_speed = current_speed
		player.velocity = input_direction * physical_speed
		player.velocity.y = current_y_velocity
		
		# Selalu simpan arah terakhir agar dash/player.attack yang dilakukan saat diam mengarah ke arah yang benar
		if not faces_locked_target:
			player.last_direction = input_direction
		
		if player.sprite and not player.is_attacking and not player.is_casting and not player.is_spinning and not faces_locked_target:
			var target_angle = atan2(-input_direction.z, input_direction.x)
			player.sprite.rotation.y = lerp_angle(player.sprite.rotation.y, target_angle + PI/2.0, 15.0 * delta)
			if is_instance_valid(player.sword_hitbox_area):
				player.sword_hitbox_area.rotation.y = player.sprite.rotation.y
		
		if player.state_machine and not player.is_attacking and not player.is_damaged and not player.is_spinning and player.magic_charge_timer == 0.0:
			if player.is_running_from_double_tap and player.current_energy > 0:
				player.play_anim("Run")
			else:
				player.play_anim("Walk")
	else:
		player.velocity.x = 0
		player.velocity.z = 0
		player.velocity.y = current_y_velocity
		if player.state_machine and not player.is_attacking and not player.is_damaged and not player.is_spinning and player.magic_charge_timer == 0.0:
			player.play_anim("Idle")
		
	player.move_and_slide()
		

	var heavy_requested := Input.is_action_just_pressed("charge_attack") or heavy_attack_buffer_remaining > 0.0
	if w_type != "long_bow" and heavy_requested and not player.charge_input_consumed and not player.is_attacking and not player.is_jumping and not player.is_casting and not player.is_targeting and not player.is_farming_targeting and player.targeting_cancel_cooldown <= 0.0 and player.magic_charge_timer == 0.0 and not player.is_animating_skill and not player.is_spinning and not player.is_dashing and not player.is_damaged:
		heavy_attack_buffer_remaining = 0.0
		if player.status_manager and not player.status_manager.can_move():
			var effect_name = player.status_manager.get_movement_restriction_name()
			player.spawn_floating_text("Terkena " + effect_name + "!", Color(1, 0.2, 0.2))
		elif player.charge_attack_cooldown <= 0:
			if w_type == "staff":
				player.player_combat.start_staff_heavy()
				return
			var is_tap_weapon = w_type in ["long_sword", "sword", "gloves", "lance", "rune", "crossbow", "dagger"]
			if is_tap_weapon or w_type == "None":
				var can_cast = false
				
				if w_type == "rune":
					var cost = 20
					if player.current_mana >= cost:
						player.current_mana -= cost
						player.emit_signal("mana_changed", player.current_mana, player.max_mana)
						can_cast = true
					else:
						player.spawn_floating_text("MP Tidak Cukup!", Color(0.2, 0.5, 1))
				else:
					var cost = 30
					if player.current_energy >= cost:
						player.current_energy -= cost
						player.emit_signal("energy_changed", player.current_energy, player.max_energy)
						can_cast = true
					else:
						player.spawn_floating_text("EP Tidak Cukup!", Color(1, 0.5, 0))
						
				if can_cast:
					player.charge_attack_cooldown = 2.0
					if w_type == "crossbow":
						player.charge_attack_cooldown = 1.0
					
					match w_type:
						"crossbow":
							player._fire_projectile("bolt", true)
						"dagger":
							player._fire_projectile("dagger", true)
						_:
							player.attack(true)
		else:
			player.spawn_floating_text("Masih Cooldown!", Color(0.4, 0.6, 1))


func _process(delta):
	if player.is_dead: return
	var is_running_now = false
	if player.is_running_from_double_tap and not player.is_attacking and not player.is_dashing and not player.is_jumping:
		var input_dir = Vector3(
			Input.get_action_strength("move_right") - Input.get_action_strength("move_left"), 0, Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
		)
		if input_dir != Vector3.ZERO or auto_target_running:
			is_running_now = true
			
	if is_running_now and player.current_energy > 0:
		player.current_energy -= 1.0 * delta # Mengurangi 1 EP per detik
		if player.current_energy <= 0:
			player.current_energy = 0
			sprint_exhausted = true
		player.emit_signal("energy_changed", player.current_energy, player.max_energy)
	elif not is_running_now and player.current_energy < player.max_energy:
		player.current_energy += player.energy_regen * delta
		if player.current_energy > player.max_energy: player.current_energy = player.max_energy
		if player.current_energy >= player.max_energy * 0.2:
			sprint_exhausted = false
		player.emit_signal("energy_changed", player.current_energy, player.max_energy)
