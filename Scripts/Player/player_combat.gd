extends Node
class_name PlayerCombat

# Jeda waktu (dalam detik) sebelum urutan combo direset kembali ke serangan pertama
const COMBO_TIMEOUT: float = 1.0
const KICK_LEAP_RANGE := 5.0
const BASIC_LEAP_RANGE := 3.0
const KICK_LEAP_STOP_DISTANCE := 1.1
const STAFF_BASIC_RANGE := 10.0
const STAFF_HEAVY_MP := 30
const STAFF_BASIC_SPEED := 60.0 / 3.6
const CYCLONE_HIT_INTERVAL := 0.25
const FATAL_BLOW_RANGE := 5.0
const FATAL_BLOW_REACH := 1.25
const FATAL_BLOW_PUSH_DISTANCE := 2.0
const MAGIC_PROJECTILE := preload("res://Scenes/Skills/mana_projectile.tscn")
const WeaponFeedback := preload("res://Scripts/Skills/weapon_feedback.gd")
const SwordTrail := preload("res://Scripts/Skills/sword_trail.gd")

# Sequence counter untuk mencegah timer dari serangan lama mengaktifkan hitbox serangan baru
var _attack_seq: int = 0
var _staff_shot_pending := false
var _staff_charge_glow: MeshInstance3D
var _staff_charge_tip: Marker3D
var _sword_trail: SwordTrail
var _sword_impact_seq := -1
var _cyclone_hit_timer := 0.0
var _cyclone_critical: Callable
var _cyclone_recovery_time := 0.0
var _fighter_attack_tween: Tween
var _provoke_active := false
var _provoke_radius := 0.0
var _provoke_duration := 0.0

func cancel_attack():
	if player.bow_combat: player.bow_combat.cancel()
	_clear_staff_charge()
	_stop_sword_trail()
	_attack_seq += 1
	_staff_shot_pending = false
	player.combo_step = 1
	if player.animation_tree and player.animation_tree.tree_root.has_node("AttackTimeScale"):
		player.animation_tree.set("parameters/AttackTimeScale/scale", 1.0)
	if player.player_input and player.player_input.has_method("clear_attack_buffer"):
		player.player_input.clear_attack_buffer()
	if player.player_movement:
		player.player_movement.heavy_attack_buffer_remaining = 0.0
		player.player_movement.clear_basic_attack_step()
	player.is_attacking = false
	player.is_charge_attacking = false
	player.attack_lunge_timer = 0.0
	player.charge_lunge_timer = 0.0
	if player.sword_hitbox_area and player.sword_hitbox_area.has_method("deactivate"):
		player.sword_hitbox_area.deactivate()

@onready var player: CharacterBody3D = get_parent()

static func supports_basic_leap(weapon_type: String) -> bool:
	return weapon_type in ["None", "", "sword"]

func _find_kick_target() -> Node3D:
	return _find_leap_target(KICK_LEAP_RANGE)

func _find_leap_target(max_range: float, aim := Vector3.ZERO) -> Node3D:
	if not player.is_on_floor():
		return null
	var best: Node3D = null
	var best_distance := max_range
	for candidate in get_tree().get_nodes_in_group("Enemy"):
		if not candidate is CharacterBody3D or candidate.is_queued_for_deletion():
			continue
		if player.target_lock_enabled and player.is_live_target(player.locked_target) and candidate != player.locked_target:
			continue
		if candidate.get("is_dead") or candidate.get("current_health") <= 0:
			continue
		var offset: Vector3 = candidate.global_position - player.global_position
		var distance := Vector2(offset.x, offset.z).length()
		if absf(offset.y) > 1.0 or distance > max_range or distance < 0.01:
			continue
		offset.y = 0.0
		if candidate != player.locked_target and (distance > best_distance or (not aim.is_zero_approx() and aim.dot(offset.normalized()) < 0.5)):
			continue
		var excluded: Array[RID] = [player.get_rid(), candidate.get_rid()]
		for ally in get_tree().get_nodes_in_group("Ally"):
			if ally is CollisionObject3D:
				excluded.append(ally.get_rid())
		var ray := PhysicsRayQueryParameters3D.create(
			player.global_position + Vector3.UP, candidate.global_position + Vector3.UP, 1,
			excluded
		)
		if not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		if candidate == player.locked_target:
			return candidate
		best = candidate
		best_distance = distance
	return best

func _execute_skill(skill_id: String, data: Dictionary, t_pos: Vector3, indicator: Node = null):
	var skill_db = player.get_node_or_null("/root/SkillDB")
	if not skill_db: return
	var cur_lvl = Global.unlocked_skills.get(skill_id, 0)
	var dmg = skill_db.get_skill_val(skill_id, "damages", cur_lvl)
	var dur = skill_db.get_skill_val(skill_id, "effect_durations", cur_lvl)
	var aoe = skill_db.get_skill_val(skill_id, "aoe_radiuses", cur_lvl)
	var crit_chance: float = player.critical_chance
	var skill_chance: float = skill_db.get_skill_val(skill_id, "crit_chances", cur_lvl)
	if skill_chance > 0.0:
		crit_chance = skill_chance * 100.0
	var roll_critical := skill_critical_roll(crit_chance)
	
	var el_multiplier = 1.0 + player.elemental_mastery_bonus_pct
	
	var manual_anim_skills = ["aqua_blast", "cyclone_sweep", "fatal_blow", "impact_wave", "fatal_smash", "endure", "provoke", "implosion"]
	if not skill_id in manual_anim_skills:
		player.is_animating_skill = true
		var anim_state = skill_id.capitalize().replace(" ", "")
		var anim_time = player._get_state_length(anim_state, 0.3)
		if skill_id == "seismic_fissure":
			anim_time = player._get_state_length(anim_state, 0.6)
		player.get_tree().create_timer(anim_time).timeout.connect(func(): player.is_animating_skill = false)
	
	var c_name = Global.current_class
	if c_name == "apprentice":
		ApprenticeSkills.execute(player, skill_id, data, t_pos, indicator, cur_lvl, dmg, dur, aoe, roll_critical, el_multiplier)
	elif c_name == "fighter":
		FighterSkills.execute(player, skill_id, data, t_pos, indicator, cur_lvl, dmg, dur, aoe, roll_critical, el_multiplier)
	elif c_name == "scout":
		ScoutSkills.execute(player, skill_id, data, t_pos, indicator, cur_lvl, dmg, dur, aoe, roll_critical, el_multiplier)

func level_up():
	player.player_stats.level_up()


func _use_skill(slot_index: int):
	# Hapus player.is_attacking dari blokir agar skill jadi prioritas
	if player.is_dead or player.is_casting or player.is_dashing or player.is_targeting or player.is_spinning or player.is_animating_skill or not get_node_or_null("/root/Global"): return
	if player.status_manager and not player.status_manager.can_move():
		var effect_name = player.status_manager.get_movement_restriction_name()
		player.spawn_floating_text("Terkena " + effect_name + "!", Color(1, 0.2, 0.2))
		return
	if player.status_manager and player.status_manager.has_effect("silence"):
		player.spawn_floating_text("Terkena Silence!", Color(0.8, 0.2, 1.0))
		return
	var skill_id = Global.quick_skills[slot_index]
	if skill_id == "": return
	
	# Cek persyaratan senjata untuk skill tertentu
	const BOW_SKILLS = ["falcon_dive", "arrow_rain"]
	if skill_id in BOW_SKILLS:
		var has_bow = false
		var item_db = get_node_or_null("/root/ItemDB")
		if item_db:
			var main_w = Global.equipment.get("main_weapon", "")
			if main_w != "":
				var w_data = item_db.get_item(main_w)
				if typeof(w_data) == TYPE_DICTIONARY:
					if w_data.get("weapon_type", "None") in ["long_bow", "crossbow"]:
						has_bow = true
		if not has_bow:
			player.spawn_floating_text("Butuh Bow/Crossbow!", Color(1, 0.3, 0.2))
			return
	
	if player.active_skill_cooldowns.get(skill_id, 0.0) > 0:
		player.spawn_floating_text("Skill Cooldown!", Color(0.5, 0.5, 1))
		return
		
	if skill_id == "heal" and player.current_health >= player.max_health:
		player.spawn_floating_text("HP Penuh!", Color(0.2, 1.0, 0.2))
		return
		
	if skill_id == "soul_drain":
		var enemies = get_tree().get_nodes_in_group("Enemy")
		var cursed_exists = false
		for e in enemies:
			if e.get("status_manager") and e.status_manager.has_effect("curse"):
				cursed_exists = true
				break
		if not cursed_exists:
			player.spawn_floating_text("Tidak ada target curse!", Color(0.8, 0.0, 1.0))
			return
	
	var skill_db = get_node_or_null("/root/SkillDB")
	if not skill_db: return
	
	var data = skill_db.get_skill(skill_id)
	if data.is_empty(): return
	
	var cur_lvl = Global.unlocked_skills.get(skill_id, 0)
	if cur_lvl <= 0 or (skill_id not in ["dash", "heavy"] and data.get("class_owner", "").to_lower() != Global.current_class.to_lower()):
		return
	var mp_cost = skill_db.get_skill_val(skill_id, "mp_costs", cur_lvl)
	var ep_cost = skill_db.get_skill_val(skill_id, "ep_costs", cur_lvl)
	
	if player.current_mana < mp_cost:
		player.spawn_floating_text("MP Tidak Cukup!", Color(0.2, 0.5, 1))
		return
	if player.current_energy < ep_cost:
		player.spawn_floating_text("EP Tidak Cukup!", Color(1.0, 0.5, 0.2))
		return
		
	# Skill valid, cancel attack jika sedang player.attack(agar skill memprioritaskan attack)
	if player.is_attacking:
		if _is_staff_heavy_active():
			cancel_attack()
			player.play_anim("Idle")
		else:
			player.is_attacking = false
	if player.sword_hitbox_area and player.sword_hitbox_area.has_method("deactivate"):
		player.sword_hitbox_area.deactivate()
		
	var cost = mp_cost # Passed down just in case
	var type = data.get("type", "instant")
	if type in ["target_aoe", "target_single", "target_cone"]:
		player.is_targeting = true
		player.current_targeting_skill = skill_id
		Engine.time_scale = 0.2
		
		var indicator_scene = load("res://Scenes/Skills/target_indicator.tscn")
		if indicator_scene:
			player.target_indicator_node = indicator_scene.instantiate()
			var custom_range = skill_db.get_skill_val(skill_id, "ranges", cur_lvl)
			var custom_aoe = skill_db.get_skill_val(skill_id, "aoe_radiuses", cur_lvl)
			
			if custom_range == 0: 
				if skill_id == "fatal_smash": custom_range = 10.0
				elif skill_id == "fire_bolt": custom_range = 8.0
				elif skill_id == "sonic_boom": custom_range = 5.0
				elif skill_id == "seismic_fissure": custom_range = 10.0
				elif skill_id == "hex": custom_range = 5.0
				else: custom_range = 2.5
			if custom_aoe == 0: 
				if skill_id == "fatal_smash": custom_aoe = 3.0
				elif skill_id == "seismic_fissure": custom_aoe = 2.0
				else: custom_aoe = 0.6
			
			player.target_indicator_node.max_range = float(custom_range)
			player.target_indicator_node.aoe_radius = float(custom_aoe)
			player.target_indicator_node.player_node = player
			if type == "target_single":
				player.target_indicator_node.indicator_type = "single"
			elif type == "target_cone":
				player.target_indicator_node.indicator_type = "cone"
			else:
				player.target_indicator_node.indicator_type = "circle"
			player.add_child(player.target_indicator_node)
	else:
		player._start_cast_skill(skill_id, data, cost, Vector3.ZERO)


func _start_cast_skill(skill_id: String, data: Dictionary, cost: int, t_pos: Vector3, indicator: Node = null):
	player.is_casting = true
	player.casting_skill_id = skill_id
	var cast_cancelled = false
	
	var sm_lvl = Global.unlocked_skills.get("spell_mastery", 0) if get_node_or_null("/root/Global") else 0
	var cdr_pct = sm_lvl * 0.02

	var skill_db = get_node_or_null("/root/SkillDB")
	if skill_db:
		var cur_lvl = Global.unlocked_skills.get(skill_id, 0)
		var cooldown_time = skill_db.get_skill_val(skill_id, "cooldowns", cur_lvl)
		if typeof(cooldown_time) == TYPE_FLOAT or typeof(cooldown_time) == TYPE_INT:
			var final_cd = float(cooldown_time) * (1.0 - cdr_pct)
			var hardcaps = {"aqua_blast": 5.0, "fire_bolt": 5.0, "sonic_boom": 3.0, "seismic_fissure": 15.0, "heal": 5.0, "holy_veil": 10.0, "hex": 10.0, "soul_drain": 5.0}
			if hardcaps.has(skill_id) and final_cd < hardcaps[skill_id]:
				final_cd = hardcaps[skill_id]
			player.active_skill_cooldowns[skill_id] = final_cd
	
	var base_cast_time = 0.0
	skill_db = get_node_or_null("/root/SkillDB")
	if skill_db:
		var cur_lvl = Global.unlocked_skills.get(skill_id, 0)
		base_cast_time = skill_db.get_skill_val(skill_id, "cast_times", cur_lvl)
		if typeof(base_cast_time) != TYPE_FLOAT and typeof(base_cast_time) != TYPE_INT:
			base_cast_time = 0.0
	
	base_cast_time = float(base_cast_time) * (1.0 - cdr_pct)
	var final_cast_time = base_cast_time / player.casting_speed
	
	var max_range = 0.0
	if skill_db:
		var cur_lvl = Global.unlocked_skills.get(skill_id, 0)
		max_range = skill_db.get_skill_val(skill_id, "ranges", cur_lvl)
	if max_range == 0.0:
		if skill_id == "fatal_smash": max_range = 10.0
		elif skill_id == "fire_bolt": max_range = 8.0
		elif skill_id == "sonic_boom": max_range = 5.0
		elif skill_id == "seismic_fissure": max_range = 10.0
		else: max_range = 2.5
	
	# Membuat Casting Bar
	player.cast_bar = ProgressBar.new()
	player.cast_bar.min_value = 0
	player.cast_bar.max_value = final_cast_time
	player.cast_bar.value = 0
	player.cast_bar.show_percentage = false
	player.cast_bar.custom_minimum_size = Vector2(30, 4)
	player.cast_bar.position = Vector2(-15, 12)
	
	var sb_bg = StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.2, 0.2, 0.2, 0.8)
	var sb_fg = StyleBoxFlat.new()
	sb_fg.bg_color = Color(1.0, 0.8, 0.2, 1.0)
	player.cast_bar.add_theme_stylebox_override("background", sb_bg)
	player.cast_bar.add_theme_stylebox_override("fill", sb_fg)
	player._get_hud_canvas().add_child(player.cast_bar)
	
	# Visual indikator casting
	var tween = get_tree().create_tween()
	tween.set_loops()
	tween.tween_property(player, "modulate", Color(1, 1, 1, 0.5), 0.2)
	tween.tween_property(player, "modulate", Color(1, 1, 1, 1), 0.2)
	
	var aqua_ind = null
	if skill_id == "aqua_blast":
		var ind_scene = load("res://Scenes/Skills/target_indicator.tscn")
		if ind_scene:
			aqua_ind = ind_scene.instantiate()
			aqua_ind.indicator_type = "circle"
			aqua_ind.frozen = true
			var cur_lvl = Global.unlocked_skills.get("aqua_blast", 0)
			var aoe = 0.8
			var skill_db_node = get_node_or_null("/root/SkillDB")
			if skill_db_node: aoe = skill_db_node.get_skill_val("aqua_blast", "aoe_radiuses", cur_lvl)
			if aoe == 0: aoe = 0.8
			aqua_ind.aoe_radius = float(aoe)
			aqua_ind.max_range = 0.0 # Don't draw the outer circle
			player.add_child(aqua_ind)
	
	var timer = 0.0
	while timer < final_cast_time:
		var dt = get_process_delta_time()
		timer += dt
		if is_instance_valid(player.cast_bar):
			player.cast_bar.value = timer
			
		if not player.is_casting or player.is_dead:
			cast_cancelled = true
			break
			
		if data.get("type", "instant") == "target_aoe" and player.global_position.distance_to(t_pos) > max_range:
			cast_cancelled = true
			player.is_casting = false
			player.spawn_floating_text("Terlalu Jauh!", Color(1, 0.5, 0))
			break
			
		if data.get("type", "instant") == "target_single" and is_instance_valid(indicator):
			var single_tgt = indicator.get("single_target_node")
			if not is_instance_valid(single_tgt) or single_tgt.get("player.is_dead"):
				cast_cancelled = true
				player.is_casting = false
				player.spawn_floating_text("Target Hilang!", Color(1, 0.5, 0))
				break
			
		await get_tree().process_frame
	
	if is_instance_valid(player.cast_bar):
		player.cast_bar.queue_free()
		
	if is_instance_valid(indicator):
		indicator.queue_free()
		
	if is_instance_valid(aqua_ind):
		aqua_ind.queue_free()
	
	if Input.is_action_just_pressed("interact") and Global.current_class == "scout":
		if player.status_manager and player.status_manager.has_effect("shadow_walk"):
			pass # shadow walk handles it
		else:
			# evasive leap
			player.velocity = -player.last_direction * 8.0
			player.is_invincible = true
			player.apply_camera_shake(2.0, 0.1)
			get_tree().create_timer(0.3).timeout.connect(func(): player.is_invincible = false)

	if not is_instance_valid(tween): return
	tween.kill()
	player.modulate = Color(1, 1, 1)
	
	if cast_cancelled:
		if player.active_skill_cooldowns.has(skill_id):
			player.active_skill_cooldowns.erase(skill_id)
		return
	player.is_casting = false
	
	player.current_mana -= cost
	player.emit_signal("mana_changed", player.current_mana, player.max_mana)
	
	var cur_lvl = Global.unlocked_skills.get(skill_id, 0)
	skill_db = get_node_or_null("/root/SkillDB")
	if skill_db:
		var ep_cost = skill_db.get_skill_val(skill_id, "ep_costs", cur_lvl)
		player.current_energy -= ep_cost
		if player.current_energy < 0: player.current_energy = 0
		player.emit_signal("energy_changed", player.current_energy, player.max_energy)

	
	player._execute_skill(skill_id, data, t_pos, indicator)



func attack(is_charge: bool, free_aim := false):
	if player.status_manager and not player.status_manager.can_attack(): return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	# Reset combo jika pemain diam tidak menyerang lebih dari batas waktu yang ditentukan
	if current_time - player.last_attack_time > COMBO_TIMEOUT:
		player.combo_step = 1
		
	# Increment sequence & deactivate hitbox lama agar timer dari serangan sebelumnya tidak bisa
	# mengaktifkan hitbox yang sudah milik serangan baru
	_attack_seq += 1
	if player.sword_hitbox_area and player.sword_hitbox_area.has_method("deactivate"):
		player.sword_hitbox_area.deactivate()
	
	if player.status_manager and player.status_manager.has_effect("shadow_walk"):
		player.status_manager.remove_effect("shadow_walk")
	player._update_aim_to_mouse(true)
	
	var item_db = get_node_or_null("/root/ItemDB")
	var w_type = "None"
	var is_dual_wield = false
	if item_db and Global.equipment.get("main_weapon", "") != "":
		var w_data = item_db.get_item(Global.equipment["main_weapon"])
		w_type = w_data.get("weapon_type", "None")
		if w_type == "dagger" and Global.equipment.get("secondary_weapon", "") != "":
			var sec_data = item_db.get_item(Global.equipment["secondary_weapon"])
			if sec_data.get("weapon_type", "None") == "dagger":
				is_dual_wield = true
				

	player.is_attacking = true
	if player.sword_hitbox_area and player.sword_hitbox_area.has_method("set_radius_by_weapon"):
		player.sword_hitbox_area.set_radius_by_weapon(w_type)
	player.is_charge_attacking = is_charge
	
	

	var is_crit := _roll_critical()
	if w_type == "rune":
		player.current_attack_damage = player.magic_attack
	else:
		player.current_attack_damage = player.physical_attack
	
	player.current_attack_speed = player.attack_speed_multiplier
	
	var should_lunge = true
	
	if is_charge:
		if w_type == "rune":
			player.current_attack_damage = player.magic_attack * 2
		else:
			player.current_attack_damage = player.physical_attack * 2
		if w_type == "long_sword" or w_type == "rune":
			player.current_attack_speed *= 1.5
			should_lunge = false
		elif w_type == "dagger":
			should_lunge = false
		elif w_type == "gloves":
			player.current_attack_damage = int(player.physical_attack * 1.5)
			player.apply_camera_shake(12.0, 0.2) # Uppercut shake
		elif w_type == "lance":
			player.apply_camera_shake(5.0, 0.15) # Jousting shake
		elif w_type == "sword":
			player.current_attack_speed *= 2.0
			
		if w_type != "sword":
			player.current_attack_speed *= 1.5
	else:
		match w_type:
			"long_sword", "rune": player.current_attack_speed *= 0.7 
			"gloves": player.current_attack_speed *= 2.0 
			"dagger": player.current_attack_speed *= 1.5 
			
	player.is_current_attack_critical = is_crit
	if is_crit:
		player.current_attack_damage = _critical_damage(player.current_attack_damage)
		print("CRITICAL HIT!")
		
	# Hitbox pedang tidak lagi diaktifkan secara instan di sini.
	# Semua bergantung pada activate_weapon_hitbox() di AnimationPlayer.
	if player.status_manager: player.current_attack_speed *= player.status_manager.get_attack_speed_multiplier()
	
	var target_state = ""
	var base_state_name = ""
	if is_charge:
		target_state = player.get_anim_state("HeavyAttack")
		base_state_name = "HeavyAttack"
	else:
		# Combo dilanjutkan selama player terus menyerang.
		# Combo reset hanya terjadi saat player terkena serangan musuh.
			
		var combo_state = "Attack" + str(player.combo_step)
		target_state = player.get_anim_state(combo_state)
		base_state_name = combo_state
		
		# Fallback to normal "Attack" if the combo state doesn't exist (e.g. for bare hands)
		var has_combo = false
		if player.animation_tree:
			var root = player.animation_tree.tree_root
			if root is AnimationNodeStateMachine and root.has_node(target_state):
				has_combo = true
			elif root is AnimationNodeBlendTree:
				if root.has_node("BaseStateMachine") and root.get_node("BaseStateMachine").has_node(target_state): has_combo = true
				if root.has_node("UpperStateMachine") and root.get_node("UpperStateMachine").has_node(target_state): has_combo = true
		
		if not has_combo:
			target_state = player.get_anim_state("Attack")
			base_state_name = "Attack"
		
		player.combo_step += 1
		if player.combo_step > 3:
			player.combo_step = 1
			
	var has_target = false
	if player.animation_tree:
		var root = player.animation_tree.tree_root
		if root is AnimationNodeStateMachine and root.has_node(target_state):
			has_target = true
		elif root is AnimationNodeBlendTree:
			if root.has_node("BaseStateMachine") and root.get_node("BaseStateMachine").has_node(target_state): has_target = true
			if root.has_node("UpperStateMachine") and root.get_node("UpperStateMachine").has_node(target_state): has_target = true
			
	if not has_target:
		target_state = player.get_anim_state("Attack")
		base_state_name = "Attack"
		
		# Final fallback
		var has_fallback = false
		if player.animation_tree:
			var root = player.animation_tree.tree_root
			if root is AnimationNodeStateMachine and root.has_node(target_state):
				has_fallback = true
			elif root is AnimationNodeBlendTree:
				if root.has_node("BaseStateMachine") and root.get_node("BaseStateMachine").has_node(target_state): has_fallback = true
		
		if not has_fallback:
			target_state = "Attack"
			base_state_name = "Attack"
	var base_dur = player.base_attack_duration
	if is_charge:
		if w_type == "None" or w_type == "":
			base_dur = 1.0
			should_lunge = false
		elif w_type == "long_sword" or w_type == "rune":
			base_dur = 1.2
		elif w_type == "sword":
			base_dur = 2.3333
	elif not is_charge:
		if w_type == "None" or w_type == "":
			base_dur = 0.55
		elif "Attack1" in target_state:
			base_dur = 0.68 if w_type == "sword" else 0.5
		elif "Attack2" in target_state:
			if w_type == "rune": base_dur = 0.5
			else: base_dur = 0.61 if w_type == "sword" else 0.3
		elif "Attack3" in target_state:
			if w_type == "rune": base_dur = 0.75
			else: base_dur = 0.75 if w_type == "sword" else 0.7
			
	var actual_len = player._get_state_length(target_state, base_dur)
	player.current_anim_speed_ratio = actual_len / base_dur
	
	if player.animation_player:
		player.animation_player.speed_scale = 1.0
	if player.animation_tree and player.animation_tree.tree_root is AnimationNodeBlendTree and player.animation_tree.tree_root.has_node("AttackTimeScale"):
		player.animation_tree.set("parameters/AttackTimeScale/scale", player.current_attack_speed * player.current_anim_speed_ratio)
	
	player.play_anim(base_state_name)
	if w_type == "sword":
		_start_sword_trail(target_state)
		
	var current_attack_duration = base_dur / player.current_attack_speed
	if is_charge and w_type in ["None", ""]:
		var target := _find_kick_target()
		if is_instance_valid(target):
			var offset: Vector3 = target.global_position - player.global_position
			offset.y = 0.0
			var distance := offset.length()
			player.last_direction = offset.normalized()
			if player.sprite:
				player.sprite.rotation.y = atan2(-player.last_direction.z, player.last_direction.x) + PI / 2.0
			player.charge_lunge_duration = current_attack_duration * 0.35
			player.charge_lunge_timer = player.charge_lunge_duration
			player.charge_lunge_speed = maxf(0.0, distance - KICK_LEAP_STOP_DISTANCE) / player.charge_lunge_duration
			var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
			player.velocity.y = gravity * current_attack_duration * 0.4
	if not is_charge and not free_aim and supports_basic_leap(w_type):
		var target := _find_leap_target(BASIC_LEAP_RANGE)
		if is_instance_valid(target):
			var offset: Vector3 = target.global_position - player.global_position
			offset.y = 0.0
			var distance := offset.length()
			if distance > KICK_LEAP_STOP_DISTANCE:
				player.last_direction = offset.normalized()
				if player.sprite:
					player.sprite.rotation.y = atan2(-player.last_direction.z, player.last_direction.x) + PI / 2.0
				player.attack_lunge_timer = current_attack_duration * 0.35
				player.attack_lunge_speed = (distance - KICK_LEAP_STOP_DISTANCE) / player.attack_lunge_timer
				var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
				player.velocity.y = gravity * current_attack_duration * 0.25
	# Jika user belum menambahkan Method Track di AnimationPlayer, ini akan memanggil hitbox secara otomatis.
	var seq = _attack_seq
	var hit_start = 0.37 if is_charge and w_type in ["None", ""] else 0.3
	var hit_end = 0.62 if is_charge and w_type in ["None", ""] else 0.8
	if is_charge and w_type == "sword":
		hit_start = 0.08
		hit_end = 0.78
	elif not is_charge and w_type == "sword":
		if "Attack1" in target_state:
			hit_start = 0.59
			hit_end = 0.90
		elif "Attack2" in target_state:
			hit_start = 0.61
			hit_end = 0.95
		elif "Attack3" in target_state:
			hit_start = 0.60
			hit_end = 0.90
	get_tree().create_timer(current_attack_duration * hit_start).timeout.connect(func():
		if _attack_seq == seq: player.activate_weapon_hitbox()
	)
	get_tree().create_timer(current_attack_duration * hit_end).timeout.connect(func():
		if _attack_seq == seq: player.deactivate_weapon_hitbox()
	)

	if is_charge and should_lunge:
		if w_type == "sword":
			player.charge_lunge_timer = current_attack_duration
			player.charge_lunge_duration = current_attack_duration
			player.charge_lunge_speed = 3.0 / current_attack_duration
		else:
			player.charge_lunge_timer = current_attack_duration * 0.2
			player.charge_lunge_duration = current_attack_duration * 0.2
			player.charge_lunge_speed = player.dash_speed
	elif not is_charge and not free_aim and w_type == "long_sword":
		player.attack_lunge_timer = current_attack_duration * 0.15 # Slide smoothly for a fraction of the attack duration
		player.attack_lunge_speed = player.dash_speed * 0.4 # A subtle, realistic lunge (40% of dash speed)

	if is_dual_wield or (w_type == "sword" and not is_charge):
		# (AnimationPlayer di dual wield harus memanggil activate_weapon_hitbox() 2x di tengah animasi)
		await get_tree().create_timer(current_attack_duration).timeout
	else:
		# Tambahkan buffer 0.05s agar animasi tidak terpotong sebelum Call Method Track dieksekusi saat klik di-spam
		await get_tree().create_timer(current_attack_duration + 0.05).timeout

	if player.is_attacking and _attack_seq == seq:
		if w_type == "sword" and not is_charge and player.player_input and player.player_input.start_queued_sword_combo():
			return
		player.attack_finished()


func attack_finished():
	_clear_staff_charge()
	_stop_sword_trail()
	if player.player_movement:
		player.player_movement.clear_basic_attack_step()
	if player.player_input:
		player.player_input.sword_combo_queued = false
	if player.animation_tree and player.animation_tree.tree_root.has_node("AttackTimeScale"):
		player.animation_tree.set("parameters/AttackTimeScale/scale", 1.0)
	player.is_attacking = false
	player.is_charge_attacking = false
	player.current_attack_speed = 1.0
	player.last_attack_time = Time.get_ticks_msec() / 1000.0
	# Deactivate di-handle oleh AnimationPlayer (atau reset state)
	player.play_anim("Idle")

func _start_sword_trail(attack_state: StringName) -> void:
	_stop_sword_trail()
	var scene := get_tree().current_scene
	var blade: Node3D = null
	var slot_weapon := player.find_child("Slot_Weapon", true, false)
	if slot_weapon:
		for child in slot_weapon.get_children():
			if child is Node3D and child.visible and child.has_node("SwordTrailBase") and child.has_node("SwordTrailTip"):
				blade = child
				break
	if not blade:
		blade = player.find_child("Sword", true, false) as Node3D
	if not scene or not blade or not player.general_skeleton or not SwordTrail.SWING_WINDOWS.has(attack_state):
		return
	var hand := player.general_skeleton.get_node("HandAttachment") as BoneAttachment3D
	_sword_trail = SwordTrail.new()
	_sword_trail.name = "SwordTrail"
	_sword_trail.track_blade(hand, blade.get_node("SwordTrailBase"), blade.get_node("SwordTrailTip"))
	_sword_trail.playback = player.state_machine
	_sword_trail.attack_state = attack_state
	scene.add_child(_sword_trail)
	if player.is_charge_attacking:
		WeaponFeedback.sword_windup(scene, blade.global_position)

func _stop_sword_trail() -> void:
	if is_instance_valid(_sword_trail):
		_sword_trail.stop()
	_sword_trail = null

func play_sword_impact(contact: Vector3, direction: Vector3, critical: bool) -> void:
	var scene := get_tree().current_scene
	if not scene:
		return
	var first_hit := _sword_impact_seq != _attack_seq
	_sword_impact_seq = _attack_seq
	var heavy: bool = player.is_charge_attacking
	WeaponFeedback.impact(scene, contact, direction, WeaponFeedback.STEEL, 1.50 if heavy else 0.85, critical, first_hit)
	if first_hit:
		player.apply_camera_shake((7.0 if heavy else 3.2) + (1.8 if critical else 0.0), 0.15 if heavy else 0.09)


func _get_state_length(state_name: String, fallback: float) -> float:
	if not player.animation_tree: return fallback
	
	var root = player.animation_tree.tree_root
	var sm: AnimationNodeStateMachine = null
	
	if root is AnimationNodeStateMachine:
		sm = root
	elif root is AnimationNodeBlendTree:
		if root.has_node("BaseStateMachine") and root.get_node("BaseStateMachine").has_node(state_name):
			sm = root.get_node("BaseStateMachine")
		elif root.has_node("UpperStateMachine") and root.get_node("UpperStateMachine").has_node(state_name):
			sm = root.get_node("UpperStateMachine")
			
	if not sm: return fallback
	if not sm.has_node(state_name): return fallback
	
	var node = sm.get_node(state_name)
	if node is AnimationNodeAnimation:
		var anim_name = node.animation
		var ap_path = player.animation_tree.anim_player
		var ap = player.animation_tree.get_node_or_null(ap_path)
		if ap and ap.has_animation(anim_name):
			return ap.get_animation(anim_name).length
	return fallback


func _perform_spin_attack(dmg: int, is_mana_burst: bool = false):
	if is_mana_burst:
		var max_radius = 3.0
		var duration = 0.2
		
		var burst_vis = CSGCylinder3D.new()
		burst_vis.radius = max_radius
		burst_vis.height = 0.2
		burst_vis.sides = 32
		var mat = StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.0, 0.8, 1.0, 0.5)
		burst_vis.material = mat
		get_tree().current_scene.add_child(burst_vis)
		burst_vis.global_position = player.global_position
		
		player.is_casting = true
		
		var t = get_tree().create_tween()
		burst_vis.scale = Vector3(0.01, 1.0, 0.01)
		t.tween_property(burst_vis, "scale", Vector3(1.0, 1.0, 1.0), duration)
		t.parallel().tween_property(mat, "albedo_color:a", 0.0, duration)
		
		var hit_enemies = []
		var check_timer = Timer.new()
		check_timer.wait_time = 0.05
		check_timer.autostart = true
		check_timer.timeout.connect(func():
			if not is_instance_valid(burst_vis): return
			var current_radius = burst_vis.scale.x * max_radius
			var enemies = get_tree().get_nodes_in_group("Enemy")
			for body in enemies:
				if not hit_enemies.has(body):
					var dist = player.global_position.distance_to(body.global_position)
					if dist <= current_radius:
						hit_enemies.append(body)
						if body.has_method("take_damage"):
							# Call take_damage but pass Vector3.ZERO so it doesn't apply its own 1-meter knockback
							var reduced_damage := EnemyHurtbox.damage_after_defense(body, dmg, EnemyHurtbox.DamageType.MAGIC)
							body.take_damage(reduced_damage, Vector3.ZERO)
						if "knockback_velocity" in body:
							var push_dir = (body.global_position - player.global_position)
							push_dir.y = 0
							if push_dir == Vector3.ZERO: push_dir = Vector3(0, 0, 1)
							# 10.954 velocity with 6.0 friction = exactly 10 meters distance
							body.knockback_velocity = push_dir.normalized() * 10.954
						elif body.get("velocity") != null:
							var push_dir = (body.global_position - player.global_position).normalized()
							body.velocity = push_dir * 1100
		)
		burst_vis.add_child(check_timer)
		
		t.tween_callback(func():
			player.is_casting = false
			if is_instance_valid(burst_vis):
				burst_vis.queue_free()
		)
		return
	else:
		_aoe_instant_hit(player.global_position, 4.5, dmg, ["netral"], 6.0)
		
		# Spin player player.sprite
		if player.sprite:
			var t = get_tree().create_tween()
			t.tween_property(player.sprite, "rotation", Vector3(0, PI * 2.0, 0), 0.2).as_relative()
			t.tween_callback(func(): player.sprite.rotation.y = 0)


func _spawn_mana_blast(damage: int) -> void:
	const RADIUS := 3.0
	const DURATION := 0.24
	const KNOCKBACK := 6.0
	var origin: Vector3 = player.global_position + Vector3.UP * 0.08
	var scene := get_tree().current_scene
	var ring := WeaponFeedback.mana_wave(scene, origin, RADIUS)
	WeaponFeedback.update_mana_wave(ring, 0.02)
	player.apply_camera_shake(6.3, 0.12)
	var show_impact := func(enemy: Node3D, critical: bool):
		var contact := enemy.global_position + Vector3.UP * 0.76
		WeaponFeedback.impact(scene, contact, origin.direction_to(contact), WeaponFeedback.MANA, 1.23, critical, false)

	var targets_hit: Array = []
	var wave := ring.create_tween()
	wave.tween_method(func(progress: float):
		WeaponFeedback.update_mana_wave(ring, progress)
		targets_hit.append_array(_aoe_instant_hit(
			origin, RADIUS * progress, damage, ["netral"], KNOCKBACK,
			targets_hit, EnemyHurtbox.DamageType.MAGIC, true, show_impact
		))
	, 0.02, 1.0, DURATION)
	wave.tween_callback(ring.queue_free)


func start_staff_heavy():
	if player.current_mana < STAFF_HEAVY_MP:
		player.spawn_floating_text("MP Tidak Cukup!", Color(0.2, 0.5, 1.0))
		return
	if not _start_staff_attack(&"staff_HeavyAttack"):
		return
	player.is_charge_attacking = true
	player.current_mana -= STAFF_HEAVY_MP
	player.emit_signal("mana_changed", player.current_mana, player.max_mana)
	player.charge_attack_cooldown = 1.0
	_staff_charge_tip = player.find_child("StaffTip", true, false) as Marker3D
	if _staff_charge_tip:
		_staff_charge_glow = WeaponFeedback.charge_glow(player, WeaponFeedback.MANA)
		_staff_charge_glow.top_level = true
		_staff_charge_glow.global_position = _staff_charge_tip.global_position
		WeaponFeedback.update_charge_glow(_staff_charge_glow, 0.16)
		var glow := _staff_charge_glow
		var windup := glow.create_tween()
		windup.tween_method(func(charge: float): WeaponFeedback.update_charge_glow(glow, charge), 0.16, 1.0, 0.24)


func release_staff_mana_blast():
	if not _is_staff_heavy_active():
		return
	_clear_staff_charge()
	if player.status_manager and not player.status_manager.can_cast():
		return
	var weapon_id: String = Global.equipment.get("main_weapon", "")
	if weapon_id.is_empty() or ItemDB.get_item(weapon_id).get("weapon_type", "") != "staff":
		return
	if not get_tree().current_scene:
		return
	player.charge_attack_cooldown = 1.0
	_spawn_mana_blast(int(player.magic_attack * 1.5))

func _clear_staff_charge() -> void:
	if is_instance_valid(_staff_charge_glow):
		_staff_charge_glow.queue_free()
	_staff_charge_glow = null
	_staff_charge_tip = null


func finish_staff_mana_blast():
	if _is_staff_heavy_active():
		attack_finished()


func _is_staff_heavy_active() -> bool:
	return (player.is_attacking and player.is_charge_attacking and not player.is_dead
		and player.state_machine.get_current_node() == &"staff_HeavyAttack")


func start_staff_basic():
	if _start_staff_attack(&"staff_BasicCast"):
		_staff_shot_pending = true


func _start_staff_attack(state: StringName) -> bool:
	if player.is_attacking or player.is_dead or not player.state_machine:
		return false
	if player.status_manager and not player.status_manager.can_cast():
		return false
	if player.status_manager and player.status_manager.has_effect("shadow_walk"):
		player.status_manager.remove_effect("shadow_walk")

	player._update_aim_to_mouse(true)
	player.is_attacking = true
	player.current_attack_speed = player.casting_speed
	if player.status_manager:
		player.current_attack_speed *= player.status_manager.get_attack_speed_multiplier()
	var clip_length: float = player._get_state_length(state, player.base_attack_duration)
	player.current_anim_speed_ratio = clip_length / player.base_attack_duration
	player.animation_tree.set("parameters/AttackTimeScale/scale", player.current_attack_speed * player.current_anim_speed_ratio)
	player.state_machine.start(state)
	return true


func _roll_critical() -> bool:
	return _roll_critical_chance(player.critical_chance)


static func _roll_critical_chance(chance: float) -> bool:
	return chance >= 100.0 or randf() * 100.0 < chance


func _critical_damage(damage: int) -> int:
	return int(damage * player.critical_damage_multiplier)


func apply_hit_critical(damage: int, elements: Array) -> int:
	return _apply_critical(damage, elements, player.critical_chance, player.critical_damage_multiplier)


func skill_critical_roll(chance: float) -> Callable:
	# Capture the cast's stats. Each target rolls separately when the hit lands.
	return _apply_critical.bind(chance, player.critical_damage_multiplier)


static func _apply_critical(damage: int, elements: Array, chance: float, multiplier: float) -> int:
	if not _roll_critical_chance(chance):
		return damage
	elements.append("CRITICAL")
	return int(damage * multiplier)


func start_fatal_blow(damage: int, roll_critical: Callable) -> void:
	var start := player.global_position
	var direction := _ground_aim()
	var target := _find_leap_target(FATAL_BLOW_RANGE, direction) as CharacterBody3D
	if not player.target_lock_enabled:
		player.locked_target = null
	var distance := FATAL_BLOW_RANGE
	if target:
		var offset := target.global_position - start
		offset.y = 0.0
		direction = offset.normalized()
		distance = maxf(0.0, offset.length() - 1.0)
		var origin := start + Vector3.UP
		var contacts := EnemyHurtbox.melee_contacts(target, origin, direction, FATAL_BLOW_RANGE)
		for contact in contacts:
			distance = minf(distance, maxf(0.0, direction.dot(contact - origin) - 0.65))
	_begin_fighter_attack(&"FatalBlow", direction)

	var clip: Animation = player.animation_player.get_animation(&"fatal_blow/strike")
	var lunge := clip.get_marker_time(&"lunge")
	var impact := clip.get_marker_time(&"impact")
	var retreat := clip.get_marker_time(&"return")
	var end := start + direction * distance
	_fighter_attack_tween.tween_interval(lunge)
	_fighter_attack_tween.tween_method(_move_fatal_blow_to, start, end, impact - lunge).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fighter_attack_tween.tween_callback(_fatal_blow_impact.bind(weakref(target), direction, damage, roll_critical))
	_fighter_attack_tween.tween_interval(retreat - impact)
	_fighter_attack_tween.tween_method(_move_fatal_blow_to, end, start, clip.length - retreat).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fighter_attack_tween.tween_callback(_finish_fighter_attack)


func start_impact_wave(damage: int, slow_duration: float, roll_critical: Callable) -> void:
	var direction := _ground_aim()
	if not player.target_lock_enabled:
		player.locked_target = null
	_begin_fighter_attack(&"ImpactWave", direction)

	var clip: Animation = player.animation_player.get_animation(&"impact_wave/slash")
	var release := clip.get_marker_time(&"release")
	_fighter_attack_tween.tween_interval(release)
	_fighter_attack_tween.tween_callback(_release_impact_wave.bind(direction, damage, slow_duration, roll_critical))
	_fighter_attack_tween.tween_interval(clip.length - release)
	_fighter_attack_tween.tween_callback(_finish_fighter_attack)


func start_endure(duration: float) -> void:
	_begin_fighter_attack(&"Endure", player.last_direction)
	var clip: Animation = player.animation_player.get_animation(&"endure/brace")
	var harden := clip.get_marker_time(&"harden")
	_fighter_attack_tween.tween_interval(harden)
	_fighter_attack_tween.tween_callback(_activate_endure.bind(duration))
	_fighter_attack_tween.tween_interval(clip.length - harden)
	_fighter_attack_tween.tween_callback(_finish_fighter_attack)


func _activate_endure(duration: float) -> void:
	if not player.status_manager or player.current_health <= 0 or not player.status_manager.can_move():
		return
	player.status_manager.apply_effect("endure", duration)


func start_provoke(radius: float, duration: float) -> void:
	cancel_attack()
	_provoke_active = true
	_provoke_radius = radius
	_provoke_duration = duration
	_begin_fighter_attack(&"Provoke", _ground_aim(), true)


func release_provoke() -> void:
	var duration := _provoke_duration
	_provoke_duration = 0.0
	if duration <= 0.0 or player.state_machine.get_current_node() != &"Provoke" or not _provoke_active:
		return
	if player.is_dead or player.current_health <= 0 or (player.status_manager and not player.status_manager.can_move()):
		return
	var origin: Vector3 = player.global_position
	for enemy: Node3D in get_tree().get_nodes_in_group("Enemy"):
		if not player.is_live_target(enemy) or origin.distance_to(enemy.global_position) > _provoke_radius:
			continue
		var status := enemy.get("status_manager") as StatusEffectManager
		if status:
			status.apply_effect("taunt", duration, {"caster": player})
	var scene := get_tree().current_scene
	if scene:
		WeaponFeedback.provoke_pulse(scene, origin + Vector3.UP * 0.07, _provoke_radius)


func finish_provoke() -> void:
	if _provoke_active:
		_provoke_active = false
		_provoke_duration = 0.0
		_finish_fighter_attack()


func _release_impact_wave(direction: Vector3, damage: int, slow_duration: float, roll_critical: Callable) -> void:
	var wave := preload("res://Scripts/Skills/impact_wave.gd").new()
	wave.source_position = player.global_position + Vector3.UP * 0.85
	wave.caster_rid = player.get_rid()
	wave.direction = direction
	wave.damage = damage
	wave.slow_duration = slow_duration
	wave.roll_critical = roll_critical
	get_tree().current_scene.add_child(wave)
	wave.global_position = wave.source_position + direction * 0.66
	wave.look_at(wave.global_position + direction)


func _ground_aim() -> Vector3:
	var aim: Vector3 = player.get_attack_aim_point() - player.global_position
	aim.y = 0.0
	return player.last_direction if aim.is_zero_approx() else aim.normalized()


func _begin_fighter_attack(state: StringName, direction: Vector3, animation_driven := false) -> void:
	player.last_direction = direction
	player.sprite.rotation.y = atan2(-direction.z, direction.x) + PI / 2.0
	player.is_animating_skill = true
	player.animation_tree.set("parameters/AttackTimeScale/scale", 1.0)
	player.state_machine.start(state)
	if not animation_driven:
		_fighter_attack_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)


func _finish_fighter_attack() -> void:
	_fighter_attack_tween = null
	player.is_animating_skill = false
	player.play_anim("Idle")


func is_fighter_attack_active() -> bool:
	return _fighter_attack_tween != null or _provoke_active


func _move_fatal_blow_to(position: Vector3) -> void:
	var motion := position - player.global_position
	motion.y = 0.0
	player.move_and_collide(motion)


func _fatal_blow_impact(target_ref: WeakRef, direction: Vector3, damage: int, roll_critical: Callable) -> void:
	var target := target_ref.get_ref() as CharacterBody3D if target_ref else null
	if not target or target.is_queued_for_deletion() or target.get("is_dead"):
		return
	var origin := player.global_position + Vector3.UP
	var contacts := EnemyHurtbox.melee_contacts(target, origin, direction, FATAL_BLOW_REACH)
	var excluded: Array[RID] = [player.get_rid(), target.get_rid()]
	for ally in get_tree().get_nodes_in_group("Ally"):
		if ally is CollisionObject3D:
			excluded.append(ally.get_rid())
	for contact in contacts:
		var ray := PhysicsRayQueryParameters3D.create(origin, contact, 129, excluded)
		if not player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue

		var elements := ["netral"]
		var hit_damage: int = roll_critical.call(damage, elements)
		var hurtbox := target.get_node_or_null("Hurtbox") as EnemyHurtbox
		if hurtbox:
			if not hurtbox.receive_hit(hit_damage, player.global_position, elements, 0.0):
				return
		else:
			target.take_damage(hit_damage, player.global_position, elements, 0.0)
		player.apply_camera_shake(12.0, 0.15)
		if not target.get("is_dead") and not target.is_queued_for_deletion():
			_push_fatal_blow_target(target, direction)
		return


func _push_fatal_blow_target(target: CharacterBody3D, direction: Vector3) -> void:
	var was_processing := target.is_physics_processing()
	target.set_physics_process(false)
	target.velocity = Vector3.ZERO
	if "knockback_velocity" in target:
		target.knockback_velocity = Vector3.ZERO
	var start := target.global_position
	var finish := start + direction * FATAL_BLOW_PUSH_DISTANCE
	var push := target.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	push.tween_method(func(position: Vector3):
		if not target.get("is_dead"):
			var motion := position - target.global_position
			motion.y = 0.0
			target.move_and_collide(motion)
	, start, finish, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	push.tween_callback(func():
		if not target.get("is_dead"):
			target.set_physics_process(was_processing)
	)


func start_cyclone_sweep(roll_critical: Callable) -> void:
	_cyclone_hit_timer = 0.0
	_cyclone_critical = roll_critical
	if not player.state_machine:
		return
	var windup: float = player.animation_player.get_animation(&"cyclone/windup").length
	var turn: float = player.animation_player.get_animation(&"cyclone/turn").length
	var recovery: float = player.animation_player.get_animation(&"cyclone/recovery").length
	# Fit a whole number of turns into the skill duration so recovery starts facing forward.
	var turns := maxi(1, roundi((player.spin_timer - windup - recovery) / turn))
	var speed: float = (windup + turns * turn + recovery) / player.spin_timer
	_cyclone_recovery_time = recovery / speed
	player.animation_tree.set("parameters/AttackTimeScale/scale", speed)
	player.state_machine.start(&"CycloneWindup")


func release_staff_basic():
	if not _staff_shot_pending or not player.is_attacking or player.is_dead:
		return
	_staff_shot_pending = false
	if player.status_manager and not player.status_manager.can_cast():
		return
	var scene := get_tree().current_scene
	if not scene:
		return

	var projectile := MAGIC_PROJECTILE.instantiate() as PlayerProjectile
	var origin := player.global_position + Vector3(0, 0.85, 0)
	var marker := player.find_child("StaffTip", true, false) as Marker3D
	var spawn_position := origin
	if marker:
		var skeleton: Skeleton3D = player.general_skeleton
		var hand := skeleton.get_node("HandAttachment") as BoneAttachment3D
		var hand_to_tip := hand.to_local(marker.global_position)
		var muzzle := skeleton.to_global(skeleton.get_bone_global_pose(hand.bone_idx) * hand_to_tip)
		# Cassian's tall staff swings to the side. Keep horizontal shots on the aim line.
		var forward := Vector3(player.last_direction.x, 0.0, player.last_direction.z).normalized()
		muzzle = origin + forward * maxf(0.0, (muzzle - origin).dot(forward))
		# Keep close targets and walls between the player and an extended staff hittable.
		var query := PhysicsRayQueryParameters3D.create(origin, muzzle, projectile.collision_mask, [player.get_rid()])
		query.collide_with_areas = true
		if player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			spawn_position = muzzle

	projectile.atk_elements = projectile.atk_elements.duplicate()
	projectile.damage = apply_hit_critical(player.magic_attack, projectile.atk_elements)
	projectile.damage_type = EnemyHurtbox.DamageType.MAGIC
	projectile.direction = player.last_direction
	projectile.speed = STAFF_BASIC_SPEED
	projectile.lifetime = STAFF_BASIC_RANGE / STAFF_BASIC_SPEED
	projectile.staff_feedback = true
	projectile.position = scene.to_local(spawn_position) if scene is Node3D else spawn_position
	scene.add_child(projectile)
	WeaponFeedback.launch(scene, spawn_position, projectile.direction, 0.92, false)


func finish_staff_basic():
	_staff_shot_pending = false
	if player.is_attacking and not player.is_dead and player.state_machine.get_current_node() == &"staff_BasicCast":
		attack_finished()


func _fire_projectile(type: String, is_charge: bool, charge_time: float = 0.0):
	if type.begins_with("magic") and player.status_manager and not player.status_manager.can_cast(): return
	if not type.begins_with("magic") and player.status_manager and not player.status_manager.can_attack(): return
	if player.status_manager and player.status_manager.has_effect("shadow_walk"):
		player.status_manager.remove_effect("shadow_walk")
	player._update_aim_to_mouse(true)
	player.is_attacking = true
	var fire_dir = player.last_direction
	
	if type.begins_with("magic"):
		player.current_attack_speed = player.casting_speed
	else:
		player.current_attack_speed = player.attack_speed_multiplier
		
	if player.status_manager: player.current_attack_speed *= player.status_manager.get_attack_speed_multiplier()
		
	var target_state = player.get_anim_state("Attack")
	var actual_len = player._get_state_length(target_state, player.base_attack_duration)
	player.current_anim_speed_ratio = actual_len / player.base_attack_duration
	
	if player.animation_tree:
		player.animation_tree.set("parameters/AttackTimeScale/scale", player.current_attack_speed * player.current_anim_speed_ratio)
			
	if is_charge:
		if type == "arrow":
			target_state = player.get_anim_state("AttackRelease")
			player.play_anim("AttackRelease")
		else:
			target_state = player.get_anim_state("ChargeAttackRelease")
			player.play_anim("ChargeAttackRelease")
	else:
		if type == "arrow":
			# Untuk basic attack panah: Load dulu, lalu Release
			var w_type_check = "None"
			var item_db_check = get_node_or_null("/root/ItemDB")
			if item_db_check and Global.equipment.get("main_weapon", "") != "":
				var w_check = item_db_check.get_item(Global.equipment["main_weapon"])
				if w_check: w_type_check = w_check.get("weapon_type", "None")
			
			if w_type_check == "long_bow":
				var load_state = player.get_anim_state("AttackLoad")
				var release_state_name = player.get_anim_state("AttackRelease")
				var load_raw = player._get_state_length(load_state, 0.3)
				var rel_raw = player._get_state_length(release_state_name, 0.8)
				
				# Mainkan Load dengan kecepatan normal (tanpa scaling)
				player.play_anim("AttackLoad")
				# Potong ekor animasi load agar langsung masuk ke release tanpa jeda/delay
				await get_tree().create_timer(load_raw * 0.6).timeout
				if player.is_dead or not player.is_attacking: return
				
				# Mainkan Release
				player.play_anim("AttackRelease")
				await get_tree().create_timer(0.05).timeout
				if player.is_dead or not player.is_attacking: return
				
				# Spawn proyektil
				var arrow_scene_bow = load("res://Scenes/Skills/arrow_projectile.tscn")
				if arrow_scene_bow:
					var proj = arrow_scene_bow.instantiate()
					proj.position = player.global_position + Vector3(0, 0.85, 0)
					proj.direction = player.last_direction
					proj.damage = player.physical_attack
					if "atk_elements" in proj: proj.atk_elements = player.atk_elements.duplicate()
					proj.rotation.y = atan2(-player.last_direction.z, player.last_direction.x)
					get_tree().current_scene.add_child(proj)
				
				# Tunggu sisa Release (potong ekor lebih banyak agar responsif dan tidak ada delay)
				await get_tree().create_timer((rel_raw - 0.05) * 0.3).timeout
				if player.is_attacking:
					player.is_attacking = false
					player.play_anim("Idle")
				return
			else:
				target_state = player.get_anim_state("AttackRelease")
				player.play_anim("AttackRelease")
		else:
			player.play_anim("Attack")
		
	var duration = (player.base_attack_duration / player.current_attack_speed)
	var spawn_delay = duration * 0.5
	var finish_delay = duration - spawn_delay
	

	await get_tree().create_timer(spawn_delay).timeout
	
	if player.is_dead or not player.is_attacking: return
		
	var proj_scene = load("res://Scenes/Skills/player_projectile.tscn")
	if proj_scene and get_tree().current_scene:
		var spawn_pos = player.global_position + Vector3(0, 0.85, 0)
		
		if type == "bolt":
			var arrow_scene = load("res://Scenes/Skills/arrow_projectile.tscn")
			if not arrow_scene: arrow_scene = proj_scene
			
			if is_charge:
				# Rapid fire 5 bolts
				for i in range(5):
					if not is_instance_valid(player): return
					var proj = arrow_scene.instantiate()
					proj.position = spawn_pos
					proj.direction = fire_dir.rotated(Vector3.UP, randf_range(-0.1, 0.1))
					proj.damage = int(player.physical_attack * 0.5)
					proj.rotation.y = atan2(-proj.direction.z, proj.direction.x)
					get_tree().current_scene.add_child(proj)
					await get_tree().create_timer(0.1).timeout
			else:
				var proj = arrow_scene.instantiate()
				proj.position = spawn_pos
				proj.direction = fire_dir
				proj.damage = player.physical_attack
				proj.rotation.y = atan2(-proj.direction.z, proj.direction.x)
				get_tree().current_scene.add_child(proj)
				
		elif type == "dagger":
			for angle_offset in [-0.4, 0.0, 0.4]:
				var proj = proj_scene.instantiate()
				proj.position = spawn_pos
				proj.direction = fire_dir.rotated(Vector3.UP, angle_offset)
				proj.damage = int(player.physical_attack * 0.7) 
				proj.speed = 600.0
				var vis = proj.get_node_or_null("Visual")
				if vis: 
					vis.color = Color(0.4, 0.4, 0.4)
					vis.size = Vector3(0.3, 0.05, 0.1)
					vis.position = Vector3(-0.15, 0, 0)
					proj.rotation.y = atan2(-proj.direction.z, proj.direction.x)
				get_tree().current_scene.add_child(proj)
				
		elif type == "arrow":
			var arrow_scene = load("res://Scenes/Skills/arrow_projectile.tscn")
			if not arrow_scene: arrow_scene = proj_scene
			
			if is_charge:
				# Piercing Shot (High damage, very fast)
				var proj = arrow_scene.instantiate()
				proj.position = spawn_pos
				proj.direction = fire_dir
				var multiplier = 1.0 + (charge_time / 2.0)
				proj.damage = int(player.physical_attack * 2.0 * multiplier) 
				if "player.atk_elements" in proj:
					proj.atk_elements = player.atk_elements.duplicate()
				proj.rotation.y = atan2(-proj.direction.z, proj.direction.x)
				get_tree().current_scene.add_child(proj)
			else:
				var proj = arrow_scene.instantiate()
				proj.position = spawn_pos
				proj.direction = fire_dir
				proj.damage = player.physical_attack
				if "player.atk_elements" in proj:
					proj.atk_elements = player.atk_elements.duplicate()
				proj.rotation.y = atan2(-proj.direction.z, proj.direction.x)
				get_tree().current_scene.add_child(proj)
				
	await get_tree().create_timer(finish_delay).timeout
	if player.is_attacking:
		player.is_attacking = false
		player.play_anim("Idle")


func take_damage(amount: int, knockback_source: Vector3 = Vector3.ZERO, attack_element: String = "netral", kb_force: float = 200.0, damage_type: String = "physical"):
	var roll_progress = 1.0 - clamp(player.dash_timer / max(player.dash_duration / max(player.global_movement_scale, 0.001), 0.001), 0.0, 1.0)
	if player.is_dead or player.is_invincible or (player.is_dashing and roll_progress >= 0.15 and roll_progress <= 0.8): return
	if player.status_manager and player.status_manager.has_effect("endure"):
		return
	
	# Reset combo saat terkena hit
	player.combo_step = 1
	if player.is_attacking:
		cancel_attack()
	
	player.apply_camera_shake(5.0, 0.15)
	
	if player.is_casting:
		player.is_casting = false
		player.spawn_floating_text("Batal!", Color(1, 0.5, 0))
		
	var defense: int = player.magic_defense if damage_type == "magic" else player.physical_defense
	var final_damage = amount - defense
	if final_damage < 1: final_damage = 1
		
	if player.status_manager and player.status_manager.has_effect("holy_veil"):
		var hv_data = player.status_manager.get_effect_data("holy_veil")
		var shield = hv_data.get("shield", 0)
		if shield >= final_damage:
			shield -= final_damage
			hv_data["shield"] = shield
			player.spawn_floating_text("Absorbed!", Color(1.0, 1.0, 0.5))
			return
		else:
			final_damage -= shield
			player.status_manager.remove_effect("holy_veil")
			
	if player.status_manager:
		final_damage = int(final_damage * player.status_manager.get_damage_taken_multiplier())
		player.status_manager.handle_damage_taken()
		
	# Elemental Multiplier (Attack vs Defense Element)
	var current_def_element = player.def_element
	if player.status_manager and player.status_manager.has_effect("holy_veil"):
		current_def_element = "cahaya"
	var element_multiplier = Global.get_element_multiplier([attack_element], current_def_element)
	final_damage = int(final_damage * element_multiplier)
		
	# Elemental Resistance Logic
	var resist = 0.0
	if player.def_resistances.has(attack_element):
		resist = player.def_resistances[attack_element] / 100.0
		
	final_damage = int(final_damage * (1.0 - resist))
	
	if final_damage <= 0 and resist >= 1.0:
		player.spawn_floating_text("Immune!", Color(0.8, 0.8, 0.8))
		return
		
	player.current_health -= final_damage
	player.emit_signal("health_changed", player.current_health, player.max_health)
	
	var dmg_color = Color(1, 0.2, 0.2)
	if resist >= 0.5: dmg_color = Color(0.6, 0.6, 0.6) # Gray for resisted
	player.spawn_damage_text(final_damage, dmg_color)
	
	if knockback_source != Vector3.ZERO and not player.is_charge_attacking and not player.falcon_dive_active:
		var knockback_direction = (player.global_position - knockback_source)
		knockback_direction.y = 0 # Jangan pantulkan ke atas/bawah agar tidak menembus tanah
		knockback_direction = knockback_direction.normalized()
		var knockback_strength = 40.0 # 40^2 / (2 * 800) = 1 meter
		player.knockback_velocity = knockback_direction * knockback_strength
		
	if get_node_or_null("/root/Global"):
		Global.flash_red_3d(player)
		var current_scene = get_tree().current_scene
		if current_scene:
			Global.spawn_hit_spark(player.global_position + Vector3(0, 1.0, 0), current_scene)
	if player.hit_reaction and final_damage > 0 and player.current_health > 0:
		player.hit_reaction.play(knockback_source, player.last_direction)
				
	await get_tree().create_timer(0.1).timeout
	player.modulate = Color(1, 1, 1)
	
	if player.current_health <= 0: player.die()


func spawn_damage_text(amount: int, color: Color):
	if not is_inside_tree(): return
	var label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.005
	label.font_size = 64
	label.outline_size = 12
	label.text = str(amount)
	label.modulate = color
	label.position = player.global_position + Vector3(0, 0.5, 0)
	 
	get_tree().current_scene.add_child(label)
	var tween = label.create_tween()
	tween.tween_property(label, "global_position", label.global_position + Vector3(0, 0.5, 0), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)


func spawn_floating_text(msg: String, color: Color):
	if not is_inside_tree(): return
	print("--- SPAWN TEXT: ", msg, " ---")
	var label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.005
	label.font_size = 64
	label.outline_size = 12
	label.text = msg
	label.modulate = color
	get_tree().current_scene.add_child(label)
	label.position = player.global_position + Vector3(0, 0.5, 0)
	var tween = label.create_tween()
	tween.tween_property(label, "global_position", label.global_position + Vector3(0, 0.5, 0), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)


func die():
	if player.is_dead: return
	player.is_dead = true
	_provoke_active = false
	_provoke_duration = 0.0
	_clear_staff_charge()
	_stop_sword_trail()
	if player.status_manager and player.status_manager.has_effect("endure"):
		player.status_manager.remove_effect("endure")
	if _fighter_attack_tween:
		_fighter_attack_tween.kill()
		_fighter_attack_tween = null
	if player.sword_hitbox_area and player.sword_hitbox_area.has_method("deactivate"):
		player.sword_hitbox_area.deactivate()
	if player.animation_tree: player.animation_tree.active = false
	if player.animation_player and player.animation_player.has_animation("Death"):
		player.animation_player.play("Death")
		var death_animation: Animation = player.animation_player.get_animation("Death")
		if death_animation.loop_mode == Animation.LOOP_NONE:
			await player.animation_player.animation_finished
	player.emit_signal("player_died", player.survival_time, player.enemies_killed, player.level, player.coins)
	
	var go_scene = load("res://Scenes/UI/game_over_hud.tscn")
	if go_scene and get_tree().current_scene:
		var go = go_scene.instantiate()
		get_tree().current_scene.add_child(go)
		if go.has_method("show_game_over"):
			go.show_game_over(player.survival_time, player.enemies_killed, player.level, player.coins)


func add_coin(amount: int):
	player.coins += amount
	if get_node_or_null("/root/Global"): Global.coins = player.coins
	player.emit_signal("coin_changed", player.coins)


func add_exp(amount: int):
	player.current_exp += amount
	if get_node_or_null("/root/Global"): 
		Global.current_exp = player.current_exp
		
		# Class EXP
		var cls = Global.current_class
		Global.class_exp[cls] += amount
		while Global.class_exp[cls] >= Global.class_max_exp[cls]:
			Global.class_levels[cls] += 1
			Global.class_exp[cls] -= Global.class_max_exp[cls]
			Global.class_max_exp[cls] = int(Global.class_max_exp[cls] * 1.5)
			Global.class_skill_points[cls] += 1
			player.spawn_floating_text("Class Level Up!", Color(1.0, 0.8, 0.2))
			
	player.emit_signal("exp_changed", player.current_exp, player.max_exp, player.level)
	
	while player.current_exp >= player.max_exp:
		player.level_up()
	if get_node_or_null("/root/Global") and Global.has_method("grant_partner_exp"):
		Global.grant_partner_exp(amount)


func restore_hp(amount: int):
	if player.is_dead: return
	player.current_health += amount
	if player.current_health > player.max_health: player.current_health = player.max_health
	player.emit_signal("health_changed", player.current_health, player.max_health)


func restore_mp(amount: int):
	if player.is_dead: return
	player.current_mana += amount
	if player.current_mana > player.max_mana: player.current_mana = player.max_mana
	player.emit_signal("mana_changed", player.current_mana, player.max_mana)



func _process(delta):
	if player.is_dead: return
	if _provoke_active and player.status_manager and not player.status_manager.can_move():
		finish_provoke()
	if is_instance_valid(_staff_charge_glow) and is_instance_valid(_staff_charge_tip):
		_staff_charge_glow.global_position = _staff_charge_tip.global_position
	
	var has_holy_veil = player.status_manager and player.status_manager.has_effect("holy_veil")
	
	if has_holy_veil:
		player.modulate = Color(1.5, 1.5, 0.8)
	else:
		if player.modulate == Color(1.5, 1.5, 0.8):
			player.modulate = Color(1, 1, 1)
	
	if player.is_spinning:
		player.spin_timer -= delta
		if is_instance_valid(player.spin_bar):
			player.spin_bar.value = player.spin_timer
		if player.spin_timer <= _cyclone_recovery_time and player.state_machine and player.state_machine.get_current_node() == &"CycloneTurn":
			player.state_machine.travel(&"CycloneRecovery")
		_cyclone_hit_timer -= delta
		if _cyclone_hit_timer <= 0.0:
			_cyclone_hit_timer += CYCLONE_HIT_INTERVAL
			var enemies = get_tree().get_nodes_in_group("Enemy")
			var sweep_radius = 3.0 # Radius putaran pedang
			for e in enemies:
				if e.global_position.distance_to(player.global_position) <= sweep_radius:
					if e.has_method("take_damage"):
						var elements := ["netral"]
						var hit_damage: int = _cyclone_critical.call(int(player.physical_attack * 0.5), elements)
						var reduced_damage := EnemyHurtbox.damage_after_defense(e, hit_damage)
						e.take_damage(reduced_damage, player.global_position, elements)
		if player.spin_timer <= 0:
			player.is_spinning = false
			if player.state_machine:
				player.animation_tree.set("parameters/AttackTimeScale/scale", 1.0)
				player.play_anim("Idle")
			if is_instance_valid(player.spin_bar):
				player.spin_bar.queue_free()

# =================================================================
# SISTEM AOE GENERIK -- DIABLO IMMORTAL STYLE
# =================================================================

## [AOE INSTANT] Deal damage ke semua enemy dalam radius secara instan.
## Gunakan untuk: Spin Attack, Ground Slam, Explosion, dsb.
## Return: Array berisi enemy yang terkena.
func _aoe_instant_hit(
	origin: Vector3,
	radius: float,
	damage: int,
	elements: Array = ["netral"],
	kb_force: float = 3.0,
	exclude_list: Array = [],
	damage_type: EnemyHurtbox.DamageType = EnemyHurtbox.DamageType.PHYSICAL,
	can_crit: bool = false,
	on_hit: Callable = Callable()
) -> Array:
	var hit_list = []
	var enemies = get_tree().get_nodes_in_group("Enemy")
	for e in enemies:
		if not is_instance_valid(e): continue
		if e in exclude_list: continue
		if e.get("is_dead"): continue
		# Cek jarak di XZ plane saja -- ignore Y persis seperti Diablo Immortal
		var e_pos = Vector3(e.global_position.x, 0, e.global_position.z)
		var o_pos = Vector3(origin.x, 0, origin.z)
		if e_pos.distance_to(o_pos) <= radius:
			hit_list.append(e)
			var hit_elements := elements.duplicate() if can_crit else elements
			var hit_damage := apply_hit_critical(damage, hit_elements) if can_crit else damage
			var hurtbox := e.get_node_or_null("Hurtbox") as EnemyHurtbox
			var health_before: int = e.current_health if on_hit.is_valid() else 0
			if hurtbox:
				hurtbox.receive_hit(hit_damage, origin, hit_elements, kb_force, damage_type)
			elif e.has_method("take_damage"):
				e.take_damage(hit_damage, origin, hit_elements, kb_force)
			if on_hit.is_valid() and e.current_health < health_before:
				on_hit.call(e, "CRITICAL" in hit_elements)
	return hit_list


## [AOE DELAYED] AoE dengan jeda sebelum hit (Earthquake, Meteor, dsb).
## Enemy di dalam area SAAT DELAY SELESAI yang terkena damage.
func _aoe_delayed_hit(
	origin: Vector3,
	radius: float,
	damage: int,
	delay: float,
	elements: Array = ["netral"],
	kb_force: float = 3.0
):
	await get_tree().create_timer(delay).timeout
	if not is_instance_valid(player) or player.is_dead: return
	_aoe_instant_hit(origin, radius, damage, elements, kb_force)


## [AOE TICK] AoE berulang selama durasi tertentu (Whirlwind, Burn Zone, dsb).
## origin_getter: Callable yang return posisi saat ini (bisa mengikuti player).
func _aoe_tick_hit(
	origin_getter: Callable,
	radius: float,
	damage_per_tick: int,
	tick_interval: float,
	total_duration: float,
	elements: Array = ["netral"],
	kb_force: float = 1.0
):
	var elapsed = 0.0
	while elapsed < total_duration:
		await get_tree().create_timer(tick_interval).timeout
		elapsed += tick_interval
		if not is_instance_valid(player) or player.is_dead: return
		_aoe_instant_hit(origin_getter.call(), radius, damage_per_tick, elements, kb_force)

# =================================================================
# END SISTEM AOE GENERIK
# =================================================================
