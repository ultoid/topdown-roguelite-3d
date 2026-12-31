extends CharacterBody3D
class_name CompanionFollower

const HECTOR_VISUAL := preload("res://Scenes/Entities/Player/hector_visual.tscn")
const CASSIAN_VISUAL := preload("res://Scenes/Entities/Player/cassian_visual.tscn")
const STAFF_CAST_LIB := preload("res://Assets/Models/Player/Luneth/staff_cast_animations.tres")
const MAGIC_PROJECTILE := preload("res://Scenes/Skills/mana_projectile.tscn")
const WeaponFeedback := preload("res://Scripts/Skills/weapon_feedback.gd")
const HitReaction := preload("res://Scripts/System/hit_reaction.gd")
const Detection := preload("res://Scripts/Enemy/enemy_detection.gd")
const HealthBarScript := preload("res://Scripts/UI/enemy_health_bar.gd")

const GRAVITY := 20.0
const WALK_SPEED := 3.4
const RUN_SPEED := 5.6
const FOLLOW_STOP_DIST := 1.25
const FOLLOW_RUN_DIST := 4.4
const PERSONAL_SPACE_RADIUS := 1.05
const SIDESTEP_SPEED := 3.6
const TELEPORT_DIST := 16.0
const AGGRO_PLAYER_RADIUS := 11.0
const AGGRO_SELF_RADIUS := 9.0
const LEASH_PLAYER_RADIUS := 13.5
const REVIVE_DURATION := 10.0
const OUT_OF_COMBAT_REGEN_DELAY := 4.0

var hero_id: String = "hector"
var display_name: String = "Hector"
var current_class: String = "fighter"
var level: int = 1
var equipped_weapon_id: String = ""
var equipped_secondary_id: String = ""
var is_melee: bool = true

var leader: CharacterBody3D
var status_manager: StatusEffectManager
var hit_reaction: HitReaction
var health_display: Node3D
var downed_label: Label3D
var visual: Node3D
var animation_player: AnimationPlayer
var general_skeleton: Skeleton3D

var max_health: int = 120
var current_health: int = 120
var max_mana: int = 45
var current_mana: int = 45
var max_energy: float = 100.0
var current_energy: float = 100.0
var basic_damage: int = 16
var physical_defense: int = 5
var magic_defense: int = 3
var attack_range: float = 2.15
var ideal_min_dist: float = 0.0
var attack_interval: float = 0.95

var is_dead: bool = false
var is_downed: bool = false
var revive_timer: float = 0.0
var knockback_velocity: Vector3 = Vector3.ZERO
var modulate: Color = Color.WHITE

var _attack_cooldown: float = 0.0
var _attack_active_timer: float = 0.0
var _attack_hit_timer: float = 0.0
var _attack_hit_done: bool = false
var _attack_target: Node3D = null
var _combo_step: int = 0
var _time_since_combat: float = OUT_OF_COMBAT_REGEN_DELAY
var _regen_accum: float = 0.0
var _mp_regen_accum: float = 0.0
var _current_anim: String = ""
var _facing: Vector3 = Vector3.FORWARD


static func attach_to_scene(parent: Node, player_node: CharacterBody3D, forced_hero_id: String = "") -> CompanionFollower:
	if not is_instance_valid(parent) or not is_instance_valid(player_node):
		return null
	var existing := parent.get_node_or_null("CompanionFollower") as CompanionFollower
	if is_instance_valid(existing):
		return existing
	var follower := CompanionFollower.new()
	follower.name = "CompanionFollower"
	follower.leader = player_node
	if not forced_hero_id.is_empty():
		follower.hero_id = forced_hero_id
	elif parent.get_node_or_null("/root/Global"):
		follower.hero_id = parent.get_node("/root/Global").get_follower_hero()
	parent.add_child(follower)
	follower.snap_beside_leader()
	return follower


func _ready() -> void:
	add_to_group("Ally")
	add_to_group("PartyMember")
	collision_layer = 1
	collision_mask = 129

	var collider := CollisionShape3D.new()
	collider.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.9
	collider.shape = capsule
	collider.position = Vector3(0.0, 0.95, 0.0)
	add_child(collider)

	if not is_instance_valid(leader):
		leader = get_tree().get_first_node_in_group("Player") as CharacterBody3D
	if is_instance_valid(leader):
		add_collision_exception_with(leader)
		leader.add_collision_exception_with(self)

	status_manager = StatusEffectManager.new()
	add_child(status_manager)
	status_manager.setup(self)

	_configure_hero_profile(true)
	_setup_visual()
	_setup_overhead_ui()
	_play_idle()


func _exit_tree() -> void:
	if get_node_or_null("/root/Global") and Global.has_method("sync_follower_resources_to_party"):
		Global.sync_follower_resources_to_party(self)


func reconfigure_hero(new_hero_id: String) -> void:
	hero_id = new_hero_id if new_hero_id in ["hector", "cassian"] else "hector"
	_attack_active_timer = 0.0
	_attack_target = null
	_attack_cooldown = 0.15
	is_downed = false
	is_dead = false
	revive_timer = 0.0
	velocity = Vector3.ZERO
	_configure_hero_profile(true)
	_setup_visual()
	_reset_downed_visual()
	if is_instance_valid(health_display):
		health_display.show_damage(current_health, max_health)


func sync_stats_from_party() -> void:
	var old_melee := is_melee
	var old_max_hp := max_health
	var old_max_mp := max_mana
	_configure_hero_profile(false)
	if max_health > old_max_hp and not is_downed:
		current_health = mini(max_health, current_health + (max_health - old_max_hp))
	else:
		current_health = mini(current_health, max_health)
	if max_mana > old_max_mp:
		current_mana = mini(max_mana, current_mana + (max_mana - old_max_mp))
	else:
		current_mana = mini(current_mana, max_mana)
	_apply_equipment_visuals()
	if old_melee != is_melee and is_instance_valid(animation_player):
		_prepare_animations(animation_player)
		_current_anim = ""
		_play_idle()
	if is_instance_valid(health_display):
		health_display.show_damage(current_health, max_health)


func _configure_hero_profile(load_saved_resources: bool) -> void:
	var globals := get_node_or_null("/root/Global")
	if globals and globals.has_method("compute_hero_derived_stats"):
		var state: Dictionary = globals.get_hero_state(hero_id)
		var derived: Dictionary = globals.compute_hero_derived_stats(hero_id)
		display_name = globals.get_hero_name(hero_id)
		current_class = str(derived.get("current_class", "fighter" if hero_id == "hector" else "apprentice"))
		level = int(derived.get("level", 1))
		var eq: Dictionary = state.get("equipment", {})
		equipped_weapon_id = str(eq.get("main_weapon", ""))
		equipped_secondary_id = str(eq.get("secondary_weapon", ""))
		var weapon_type: String = str(derived.get("weapon_type", "None"))
		is_melee = weapon_type != "staff" and weapon_type != "long_bow" and weapon_type != "crossbow"
		max_health = maxi(1, int(derived.get("max_health", 100)))
		max_mana = maxi(1, int(derived.get("max_mana", 40)))
		max_energy = maxf(1.0, float(derived.get("max_energy", 100.0)))
		physical_defense = int(derived.get("physical_defense", 4))
		magic_defense = int(derived.get("magic_defense", 4))
		var aspd := maxf(0.5, float(derived.get("attack_speed_multiplier", 1.0)))
		if is_melee:
			basic_damage = maxi(1, int(derived.get("physical_attack", 16)))
			attack_range = 2.15
			ideal_min_dist = 0.0
			attack_interval = clampf(1.0 / aspd, 0.55, 1.15)
		else:
			basic_damage = maxi(1, int(derived.get("magic_attack", 14)))
			attack_range = 8.5
			ideal_min_dist = 3.8
			attack_interval = clampf(1.15 / aspd, 0.65, 1.25)
		if load_saved_resources:
			var saved_hp: float = float(state.get("current_health", -1.0))
			var saved_mp: float = float(state.get("current_mana", -1.0))
			var saved_ep: float = float(state.get("current_energy", -1.0))
			current_health = clampi(int(saved_hp), 1, max_health) if saved_hp > 0.0 else max_health
			current_mana = clampi(int(saved_mp), 0, max_mana) if saved_mp >= 0.0 else max_mana
			current_energy = clampf(saved_ep, 0.0, max_energy) if saved_ep >= 0.0 else max_energy
		return

	is_melee = hero_id == "hector"
	display_name = "Hector" if is_melee else "Cassian"
	current_class = "fighter" if is_melee else "apprentice"
	level = 1
	max_health = 120 if is_melee else 90
	max_mana = 45 if is_melee else 65
	max_energy = 100.0
	basic_damage = 16 if is_melee else 14
	physical_defense = 5 if is_melee else 2
	magic_defense = 3 if is_melee else 6
	attack_range = 2.15 if is_melee else 8.5
	ideal_min_dist = 0.0 if is_melee else 3.8
	attack_interval = 0.95 if is_melee else 1.1
	if load_saved_resources:
		current_health = max_health
		current_mana = max_mana
		current_energy = max_energy


func _setup_visual() -> void:
	if is_instance_valid(visual):
		visual.name = "VisualOld"
		remove_child(visual)
		visual.queue_free()
		visual = null
	var packed: PackedScene = HECTOR_VISUAL if hero_id == "hector" else CASSIAN_VISUAL
	visual = packed.instantiate() as Node3D
	visual.name = "Visual"
	_strip_scripts_and_hitboxes(visual)
	add_child(visual)
	visual.rotation.y = atan2(_facing.x, _facing.z)

	_apply_equipment_visuals()

	general_skeleton = visual.find_child("GeneralSkeleton", true, false) as Skeleton3D
	if general_skeleton:
		hit_reaction = HitReaction.new()
		hit_reaction.torso_bone = &"Chest"
		hit_reaction.head_bone = &"Head"
		general_skeleton.add_child(hit_reaction)

	animation_player = visual.get_node_or_null("AnimationPlayer") as AnimationPlayer
	_current_anim = ""
	if animation_player:
		_prepare_animations(animation_player)


func _apply_equipment_visuals() -> void:
	if not is_instance_valid(visual):
		return
	var weapon_type := "sword" if hero_id == "hector" else "staff"
	var item_db := get_node_or_null("/root/ItemDB")
	if item_db and not equipped_weapon_id.is_empty():
		var w_data: Dictionary = item_db.get_item(equipped_weapon_id)
		weapon_type = str(w_data.get("weapon_type", ""))
	elif equipped_weapon_id.is_empty() and get_node_or_null("/root/Global"):
		weapon_type = ""
	var sword := visual.find_child("Sword", true, false) as Node3D
	var silver_sword := visual.find_child("SilverSword", true, false) as Node3D
	var staff := visual.find_child("Staff", true, false) as Node3D
	var shield := visual.find_child("SilverShield", true, false) as Node3D
	var bow := visual.find_child("LongBow", true, false) as Node3D
	if bow:
		bow.visible = weapon_type == "long_bow"
	if silver_sword:
		silver_sword.visible = equipped_weapon_id == "silver_sword"
	if sword:
		sword.visible = weapon_type == "sword" and equipped_weapon_id != "silver_sword"
	if staff:
		staff.visible = weapon_type == "staff"
	if shield:
		shield.visible = equipped_secondary_id == "silver_shield"


func _strip_scripts_and_hitboxes(node: Node) -> void:
	if node.name == "StaffMagicAura":
		return
	if node.get_script():
		node.set_script(null)
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
		if node is Area3D:
			node.monitoring = false
			node.monitorable = false
	for child in node.get_children():
		_strip_scripts_and_hitboxes(child)


func _prepare_animations(ap: AnimationPlayer) -> void:
	if ap.has_animation_library(&"ally"):
		ap.remove_animation_library(&"ally")
	var loop_names := ["idle", "walk", "run", "sword_idle"]
	var ally_lib := AnimationLibrary.new()
	var copy_map := {
		"idle": "base/sword_idle" if is_melee else "staff/idle",
		"walk": "base/walk" if is_melee else "staff/walk",
		"run": "base/run" if is_melee else "staff/run",
		"attack_1": "base/sword_attack_1" if is_melee else "staff_cast/basic_cast",
		"attack_2": "base/sword_attack_2" if is_melee else "staff_cast/basic_cast",
		"attack_3": "base/sword_attack_3" if is_melee else "staff_cast/basic_cast",
	}
	for dst in copy_map:
		var src: String = copy_map[dst]
		var src_clip: Animation = null
		if src == "staff_cast/basic_cast" and STAFF_CAST_LIB.has_animation(&"basic_cast"):
			src_clip = STAFF_CAST_LIB.get_animation(&"basic_cast")
		elif ap.has_animation(src):
			src_clip = ap.get_animation(src)
		elif ap.has_animation("base/idle"):
			src_clip = ap.get_animation("base/idle")
		if src_clip == null:
			continue
		var clip := src_clip.duplicate() as Animation
		_strip_root_horizontal_motion(clip)
		_strip_method_tracks(clip)
		if dst in loop_names or dst in ["idle", "walk", "run"]:
			clip.loop_mode = Animation.LOOP_LINEAR
		else:
			clip.loop_mode = Animation.LOOP_NONE
		ally_lib.add_animation(dst, clip)
	ap.add_animation_library(&"ally", ally_lib)


func _strip_method_tracks(anim: Animation) -> void:
	for j in range(anim.get_track_count() - 1, -1, -1):
		if anim.track_get_type(j) == Animation.TYPE_METHOD:
			anim.remove_track(j)


func _strip_root_horizontal_motion(anim: Animation) -> void:
	for j in range(anim.get_track_count()):
		if anim.track_get_type(j) != Animation.TYPE_POSITION_3D:
			continue
		var path_str := str(anim.track_get_path(j))
		if path_str.ends_with(":Hips") or path_str.ends_with(":Root") or path_str.ends_with(":root"):
			for i in range(anim.track_get_key_count(j)):
				var val: Vector3 = anim.track_get_key_value(j, i)
				anim.track_set_key_value(j, i, Vector3(0.0, val.y, 0.0))
			break


func _setup_overhead_ui() -> void:
	health_display = HealthBarScript.new()
	add_child(health_display)
	health_display.configure(2.15, max_health)
	if health_display.hp_bar:
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color(0.20, 0.72, 0.42)
		fill.corner_radius_top_left = 2
		fill.corner_radius_top_right = 2
		fill.corner_radius_bottom_left = 2
		fill.corner_radius_bottom_right = 2
		health_display.hp_bar.add_theme_stylebox_override("fill", fill)

	downed_label = Label3D.new()
	downed_label.position = Vector3(0.0, 1.55, 0.0)
	downed_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	downed_label.no_depth_test = true
	downed_label.font_size = 34
	downed_label.outline_size = 7
	downed_label.modulate = Color(1.0, 0.78, 0.35)
	downed_label.visible = false
	add_child(downed_label)


func snap_beside_leader() -> void:
	if not is_instance_valid(leader):
		return
	var forward: Vector3 = leader.get("last_direction") if leader.get("last_direction") is Vector3 else Vector3.FORWARD
	forward.y = 0.0
	if forward.is_zero_approx():
		forward = Vector3.FORWARD
	else:
		forward = forward.normalized()
	var right := Vector3(-forward.z, 0.0, forward.x)
	global_position = leader.global_position - forward * 1.7 + right * 1.2
	velocity = Vector3.ZERO
	face_direction(forward)


func face_direction(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.is_zero_approx():
		return
	_facing = flat.normalized()
	if is_instance_valid(visual):
		visual.rotation.y = atan2(_facing.x, _facing.z)


func play_cutscene_locomotion(walking: bool) -> void:
	if walking:
		_play_anim("ally/walk")
	else:
		_play_idle()


func restore_hp(amount: int) -> void:
	if is_downed:
		revive(0.5)
	current_health = mini(max_health, current_health + amount)
	if is_instance_valid(health_display):
		health_display.show_damage(current_health, max_health)
	_spawn_floating_text("+%d HP" % amount, Color(0.35, 0.98, 0.45))


func restore_mp(amount: int) -> void:
	current_mana = mini(max_mana, current_mana + amount)
	_spawn_floating_text("+%d MP" % amount, Color(0.35, 0.72, 1.0))


func restore_full() -> void:
	is_downed = false
	is_dead = false
	revive_timer = 0.0
	current_health = max_health
	current_mana = max_mana
	current_energy = max_energy
	_reset_downed_visual()
	if is_instance_valid(health_display):
		health_display.show_damage(current_health, max_health)


func revive(hp_ratio: float = 0.5) -> void:
	is_downed = false
	is_dead = false
	revive_timer = 0.0
	current_health = clampi(roundi(float(max_health) * hp_ratio), 1, max_health)
	_reset_downed_visual()
	if is_instance_valid(health_display):
		health_display.show_damage(current_health, max_health)
	_spawn_floating_text("%s Bangkit!" % display_name, Color(0.45, 0.96, 0.62))


func _reset_downed_visual() -> void:
	if is_instance_valid(visual):
		visual.position.y = 0.0
		visual.rotation.x = 0.0
	if is_instance_valid(downed_label):
		downed_label.visible = false
	_play_idle()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(leader):
		leader = get_tree().get_first_node_in_group("Player") as CharacterBody3D
		if is_instance_valid(leader):
			add_collision_exception_with(leader)
			leader.add_collision_exception_with(self)

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)

	if is_downed:
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
		move_and_slide()
		revive_timer = maxf(0.0, revive_timer - delta)
		if is_instance_valid(downed_label):
			downed_label.visible = true
			downed_label.text = "%s Pingsan (%.0fd)" % [display_name, ceilf(revive_timer)]
		if revive_timer <= 0.0:
			revive(0.5)
		return

	current_energy = minf(max_energy, current_energy + 7.5 * delta)

	if not knockback_velocity.is_zero_approx():
		velocity.x = knockback_velocity.x
		velocity.z = knockback_velocity.z
		knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, 8.0 * delta)
	elif _attack_active_timer > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		_update_active_attack(delta)
	else:
		var enemy := _find_combat_target()
		if is_instance_valid(enemy):
			_time_since_combat = 0.0
			_update_combat(enemy, delta)
		else:
			_time_since_combat += delta
			_update_regen(delta)
			_update_follow(delta)

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	_apply_leader_personal_space()
	move_and_slide()


func _apply_leader_personal_space() -> void:
	if is_downed or not is_instance_valid(leader) or _attack_active_timer > 0.0:
		return
	var away := global_position - leader.global_position
	away.y = 0.0
	var dist := away.length()
	if dist >= PERSONAL_SPACE_RADIUS:
		return
	var push_dir: Vector3
	if dist < 0.05:
		var lf: Vector3 = leader.get("last_direction") if leader.get("last_direction") is Vector3 else Vector3.FORWARD
		lf.y = 0.0
		if lf.is_zero_approx():
			lf = Vector3.FORWARD
		push_dir = Vector3(-lf.z, 0.0, lf.x).normalized()
	else:
		push_dir = away / dist
		# Blend in a gentle sidestep perpendicular to player movement so follower steps aside cleanly
		var leader_vel := Vector3(leader.velocity.x, 0.0, leader.velocity.z)
		if leader_vel.length_squared() > 0.25:
			var move_dir := leader_vel.normalized()
			var side := Vector3(-move_dir.z, 0.0, move_dir.x)
			if side.dot(push_dir) < 0.0:
				side = -side
			push_dir = (push_dir * 0.55 + side * 0.45).normalized()
	var strength := clampf((PERSONAL_SPACE_RADIUS - dist) / PERSONAL_SPACE_RADIUS, 0.2, 1.0)
	var step_vel := push_dir * SIDESTEP_SPEED * (0.45 + 0.55 * strength)
	velocity.x += step_vel.x
	velocity.z += step_vel.z
	if Vector2(velocity.x, velocity.z).length() > 0.35:
		face_direction(Vector3(velocity.x, 0.0, velocity.z))
		_play_anim("ally/walk")


func _update_regen(delta: float) -> void:
	if _time_since_combat < OUT_OF_COMBAT_REGEN_DELAY:
		return
	if current_health < max_health:
		_regen_accum += float(max_health) * 0.06 * delta
		if _regen_accum >= 1.0:
			var heal := int(_regen_accum)
			_regen_accum -= float(heal)
			current_health = mini(max_health, current_health + heal)
			if is_instance_valid(health_display):
				health_display.show_damage(current_health, max_health)
	if current_mana < max_mana:
		_mp_regen_accum += float(max_mana) * 0.05 * delta
		if _mp_regen_accum >= 1.0:
			var mp_heal := int(_mp_regen_accum)
			_mp_regen_accum -= float(mp_heal)
			current_mana = mini(max_mana, current_mana + mp_heal)


func _update_follow(_delta: float) -> void:
	if not is_instance_valid(leader):
		velocity.x = 0.0
		velocity.z = 0.0
		_play_idle()
		return
	var leader_dist := _horiz_dist(global_position, leader.global_position)
	if leader_dist > TELEPORT_DIST:
		snap_beside_leader()
		return

	var forward: Vector3 = leader.get("last_direction") if leader.get("last_direction") is Vector3 else Vector3.FORWARD
	forward.y = 0.0
	if forward.is_zero_approx():
		forward = Vector3.FORWARD
	else:
		forward = forward.normalized()
	var right := Vector3(-forward.z, 0.0, forward.x)
	var desired := leader.global_position - forward * 1.85 + right * 1.25
	var offset := desired - global_position
	offset.y = 0.0
	var dist := offset.length()
	if dist <= FOLLOW_STOP_DIST:
		velocity.x = 0.0
		velocity.z = 0.0
		_play_idle()
		return
	var dir := offset.normalized()
	var running := dist > FOLLOW_RUN_DIST or leader_dist > FOLLOW_RUN_DIST
	var move_speed := RUN_SPEED if running else WALK_SPEED
	velocity.x = dir.x * move_speed
	velocity.z = dir.z * move_speed
	face_direction(dir)
	_play_anim("ally/run" if running else "ally/walk")


func _find_combat_target() -> Node3D:
	if is_instance_valid(leader) and _horiz_dist(global_position, leader.global_position) > LEASH_PLAYER_RADIUS:
		return null
	if is_instance_valid(leader) and leader.get("target_lock_enabled"):
		var locked: Variant = leader.get("locked_target")
		if _is_valid_enemy(locked) and _within_aggro(locked):
			return locked
	var best: Node3D = null
	var best_dist := INF
	for candidate in get_tree().get_nodes_in_group("Enemy"):
		if not _is_valid_enemy(candidate):
			continue
		if not _within_aggro(candidate):
			continue
		var d := _horiz_dist(global_position, candidate.global_position)
		if d < best_dist:
			best_dist = d
			best = candidate
	return best


func _is_valid_enemy(candidate: Variant) -> bool:
	if not is_instance_valid(candidate) or not candidate is Node3D or candidate.is_queued_for_deletion():
		return false
	if candidate.get("is_dead") == true or int(candidate.get("current_health")) <= 0:
		return false
	if candidate.get("intro_invulnerable") == true:
		return false
	return true


func _within_aggro(enemy: Node3D) -> bool:
	var self_dist := _horiz_dist(global_position, enemy.global_position)
	var leader_dist := _horiz_dist(leader.global_position, enemy.global_position) if is_instance_valid(leader) else self_dist
	if leader_dist > LEASH_PLAYER_RADIUS:
		return false
	if self_dist > AGGRO_SELF_RADIUS and leader_dist > AGGRO_PLAYER_RADIUS:
		return false
	return _has_line_of_sight(enemy)


func _has_line_of_sight(target: Node3D) -> bool:
	var exclude: Array[RID] = [get_rid()]
	if target is CollisionObject3D:
		exclude.append(target.get_rid())
	if is_instance_valid(leader):
		exclude.append(leader.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 0.9,
		target.global_position + Vector3.UP * 0.9,
		1,
		exclude
	)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _update_combat(enemy: Node3D, _delta: float) -> void:
	var offset := enemy.global_position - global_position
	offset.y = 0.0
	var dist := offset.length()
	var dir := offset.normalized() if dist > 0.001 else _facing
	face_direction(dir)

	if dist <= attack_range and _attack_cooldown <= 0.0:
		_start_basic_attack(enemy)
		return

	if dist > attack_range:
		var move_speed := RUN_SPEED if dist > attack_range + 2.0 else WALK_SPEED
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
		_play_anim("ally/run" if dist > attack_range + 2.0 else "ally/walk")
	elif not is_melee and dist < ideal_min_dist:
		velocity.x = -dir.x * WALK_SPEED * 0.75
		velocity.z = -dir.z * WALK_SPEED * 0.75
		_play_anim("ally/walk")
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		_play_idle()


func _start_basic_attack(enemy: Node3D) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_attack_target = enemy
	_attack_hit_done = false
	_attack_cooldown = attack_interval
	_combo_step = (_combo_step % 3) + 1
	var clip_name := "ally/attack_%d" % _combo_step
	_play_anim(clip_name, true)
	if is_melee:
		_attack_hit_timer = 0.22
		_attack_active_timer = 0.48
	else:
		_attack_hit_timer = 0.20
		_attack_active_timer = 0.44


func _update_active_attack(delta: float) -> void:
	if is_instance_valid(_attack_target) and _is_valid_enemy(_attack_target):
		var to_enemy := _attack_target.global_position - global_position
		to_enemy.y = 0.0
		if not to_enemy.is_zero_approx():
			face_direction(to_enemy.normalized())

	_attack_active_timer = maxf(0.0, _attack_active_timer - delta)
	if not _attack_hit_done:
		_attack_hit_timer -= delta
		if _attack_hit_timer <= 0.0:
			_attack_hit_done = true
			if is_melee:
				_perform_melee_hit()
			else:
				_fire_staff_bolt()

	if _attack_active_timer <= 0.0:
		_attack_target = null
		_play_idle()


func _perform_melee_hit() -> void:
	if not _is_valid_enemy(_attack_target):
		return
	var dist := _horiz_dist(global_position, _attack_target.global_position)
	if dist > attack_range + 0.85 or not _has_line_of_sight(_attack_target):
		return
	var hurtbox := _attack_target.get_node_or_null("Hurtbox") as EnemyHurtbox
	var hit_ok := false
	if hurtbox:
		hit_ok = hurtbox.receive_hit(basic_damage, global_position, ["netral"], 2.4, EnemyHurtbox.DamageType.PHYSICAL)
	elif _attack_target.has_method("take_damage"):
		_attack_target.take_damage(basic_damage, global_position, ["netral"], 2.4)
		hit_ok = true
	if hit_ok:
		Detection.alert_from_attacker(_attack_target, self)
		if get_tree().current_scene:
			WeaponFeedback.impact(get_tree().current_scene, _attack_target.global_position + Vector3.UP * 1.0, _facing, WeaponFeedback.STEEL, 0.85, false)


func _fire_staff_bolt() -> void:
	if not _is_valid_enemy(_attack_target):
		return
	var level_node := get_tree().current_scene
	if not level_node:
		level_node = get_parent()
	if not level_node:
		return
	var proj := MAGIC_PROJECTILE.instantiate() as PlayerProjectile
	var tip := visual.find_child("StaffTip", true, false) as Node3D
	var origin := tip.global_position if is_instance_valid(tip) else global_position + Vector3.UP * 1.25 + _facing * 0.55
	var aim_pos := _attack_target.global_position + Vector3.UP * 0.95
	proj.damage = basic_damage
	proj.speed = 16.0
	proj.lifetime = 1.2
	proj.damage_type = EnemyHurtbox.DamageType.MAGIC
	proj.atk_elements = ["netral"]
	proj.staff_feedback = true
	proj.direction = (aim_pos - origin).normalized()
	level_node.add_child(proj)
	proj.global_position = origin
	if not proj.direction.is_zero_approx():
		proj.look_at(origin + proj.direction, Vector3.UP)
	Detection.alert_from_attacker(_attack_target, self)


func take_damage(amount: int, knockback_source: Vector3 = Vector3.ZERO, _attack_element: String = "netral", _kb_force: float = 100.0, damage_type: String = "physical") -> void:
	if is_downed or is_dead:
		return
	_time_since_combat = 0.0
	var defense := magic_defense if damage_type == "magic" else physical_defense
	var final_damage := maxi(1, amount - defense)
	current_health = maxi(0, current_health - final_damage)
	if is_instance_valid(health_display):
		health_display.show_damage(current_health, max_health)
	_spawn_floating_text("-%d" % final_damage, Color(1.0, 0.48, 0.36))
	if hit_reaction:
		hit_reaction.play(knockback_source, _facing)
	if knockback_source != Vector3.ZERO:
		var push := global_position - knockback_source
		push.y = 0.0
		if not push.is_zero_approx():
			knockback_velocity = push.normalized() * 3.0
	if current_health <= 0:
		_enter_downed_state()


func _enter_downed_state() -> void:
	is_downed = true
	is_dead = true
	revive_timer = REVIVE_DURATION
	_attack_active_timer = 0.0
	_attack_target = null
	velocity = Vector3.ZERO
	if is_instance_valid(visual):
		visual.position.y = -0.35
		visual.rotation.x = 0.55
	if is_instance_valid(animation_player):
		animation_player.stop()
		_current_anim = ""
	_spawn_floating_text("%s Pingsan!" % display_name, Color(1.0, 0.72, 0.25))


func _play_idle() -> void:
	_play_anim("ally/idle")


func _play_anim(anim_name: String, force_restart: bool = false) -> void:
	if not is_instance_valid(animation_player) or not animation_player.has_animation(anim_name):
		return
	if not force_restart and _current_anim == anim_name and animation_player.is_playing():
		return
	_current_anim = anim_name
	if force_restart:
		animation_player.stop()
	animation_player.play(anim_name, 0.12)


func _spawn_floating_text(message: String, color: Color) -> void:
	var level_node := get_tree().current_scene
	if not level_node:
		return
	var lbl := Label3D.new()
	lbl.text = message
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 34
	lbl.outline_size = 7
	lbl.modulate = color
	level_node.add_child(lbl)
	lbl.global_position = global_position + Vector3(0.0, 2.0, 0.0)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + 0.75, 0.75)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.75)
	tw.chain().tween_callback(lbl.queue_free)


func _horiz_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
