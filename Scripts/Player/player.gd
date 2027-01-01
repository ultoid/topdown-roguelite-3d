extends CharacterBody3D
const HitReaction := preload("res://Scripts/System/hit_reaction.gd")

@onready var player_combat = get_node_or_null("PlayerCombat")
@onready var player_stats = get_node_or_null("PlayerStats")
@onready var player_life_skill = get_node_or_null("PlayerLifeSkill")
@onready var player_ui_manager = get_node_or_null("PlayerUIManager")
@onready var player_movement = get_node_or_null("PlayerMovement")
@onready var player_input = get_node_or_null("PlayerInput")
@onready var bow_combat = get_node_or_null("BowCombat")

@onready var animation_tree = get_node_or_null("AnimationTree")
@onready var state_machine = animation_tree.get("parameters/BaseStateMachine/playback") if animation_tree else null
@onready var upper_state_machine = animation_tree.get("parameters/UpperStateMachine/playback") if animation_tree else null
var sword_hitbox_area: Area3D:
	get:
		var slot = find_child("Slot_Weapon", true, false)
		if slot:
			for child in slot.get_children():
				if child.visible:
					# Cari node Area3D yang memiliki kata "Hitbox" di namanya
					var hb = _find_hitbox_recursive(child)
					if hb: return hb
					
		# Fallback ke hitbox tangan jika tidak bawa senjata
		var rh = find_child("RightHandHitBox", true, false)
		if is_instance_valid(rh): return rh
		var hb = find_child("HitBox", true, false)
		if is_instance_valid(hb): return hb
		return find_child("SwordHitBox", true, false)

func _find_hitbox_recursive(node: Node) -> Area3D:
	if node is Area3D and "Hitbox" in node.name.replace("_", ""):
		return node
	for child in node.get_children():
		var res = _find_hitbox_recursive(child)
		if res: return res
	return null


var sword_hitbox: CollisionShape3D:
	get:
		var area = sword_hitbox_area
		return area.get_node_or_null("CollisionShape3D") if area else null
@onready var nav_agent = get_node_or_null("NavigationAgent3D")
@onready var animation_player = get_node_or_null("visual_player/AnimationPlayer")
@onready var sprite = get_node_or_null("visual_player")
@onready var left_hand_ik = find_child("IK_TanganKiri", true, false)
@onready var general_skeleton: Skeleton3D = find_child("GeneralSkeleton", true, false)

# --- Head Look-At System ---
var head_look_enabled: bool = false
var head_look_weight: float = 0.0  # 0.0 = animasi asli, 1.0 = full look-at
var head_look_speed: float = 5.0   # Kecepatan transisi smooth
var _head_bone_idx: int = -1

var modulate: Color = Color(1, 1, 1) # Dummy for 3D

signal health_changed(current_health: int, max_health: int)
signal mana_changed(current_mana: int, max_mana: int)
signal energy_changed(current_energy: float, max_energy: float)
signal player_died(survival_time: float, enemies_killed: int, level: int, coins: int)
signal coin_changed(coins: int)
signal exp_changed(current_exp: int, max_exp: int, level: int)

@export var max_health: int = 100
@export var base_attack_duration: float = 0.6 

var current_health: int
var current_mana: int
var max_mana: int = 50

var current_energy: float = 100.0
var max_energy: float = 100.0
var energy_regen: float = 7.5
var mana_regen_accumulator: float = 0.0
var elemental_mastery_bonus_pct: float = 0.0 # Regen 7.5 energy / sec

var knockback_velocity: Vector3 = Vector3.ZERO

# 6 Base Stats
var stat_str: int = 1
var stat_vit: int = 1
var stat_int: int = 1
var stat_luk: int = 1
var stat_agi: int = 1
var stat_dex: int = 1
var stat_points: int = 0

var is_damaged: bool = false
var hit_reaction: HitReaction

# Derived stats
var physical_attack: int = 10
var magic_attack: int = 10
var casting_speed: float = 1.0
var physical_defense: int = 0
var magic_defense: int = 0
var critical_chance: float = 0.0
var walk_speed: float = 5.0 * (1000.0 / 3600.0) # 5 km/h
var run_speed: float = 20.0 * (1000.0 / 3600.0) # 20 km/h
var attack_speed_multiplier: float = 1.0
var accuracy: float = 1.0
var critical_damage_multiplier: float = 1.5

var current_attack_damage: int = 10

# Elemental Stats
var atk_elements: Array = ["netral"]
var def_element: String = "netral"
var def_resistances: Dictionary = {}
var element_dmg_bonus: Dictionary = {}

var coins: int = 0
var level: int = 1
var current_exp: int = 0
var max_exp: int = 10

var is_attacking: bool = false
var current_attack_speed: float = 1.0
var current_anim_speed_ratio: float = 1.0
var is_charge_attacking: bool = false
var last_charge_time: float = 0.0
var last_direction: Vector3 = Vector3(0, 0, 1)

var combo_step: int = 1
var last_attack_time: float = 0.0

var is_dead: bool = false
var is_invincible: bool = false
var casting_skill_id: String = ""

var interaction_prompt: Label = null

var survival_time: float = 0.0
var enemies_killed: int = 0

var is_fishing: bool = false

var falcon_dive_active: bool = false
var mirage_strike_charges: int = 0

var is_dashing: bool = false
var is_casting: bool = false
var is_animating_skill: bool = false

var is_charging_magic: bool = false
var magic_charge_timer: float = 0.0
var magic_charge_bar: ProgressBar = null

var is_current_attack_critical: bool = false
var stats_manager = null
var is_farming_targeting: bool = false
var farming_indicator: MeshInstance3D = null
var farming_zone_ref: Node = null
var is_targeting: bool = false
var targeting_cancel_cooldown: float = 0.0

var locked_target: Node3D = null
var target_lock_enabled: bool = false
var target_lock_toggle_pending: bool = false
var target_lock_range: float = 18.0
var target_lock_grace: float = 0.35
var _target_lock_lost_timer: float = 0.0
var enemy_indicator_mesh: MeshInstance3D = null
var hover_indicator_mesh: MeshInstance3D = null
var enemy_lock_brackets: Array = []

var _cam3d: Camera3D = null
var _cam_offset: Vector3 = Vector3.ZERO
var _cam_follow_speed: float = 6.5

var charge_input_consumed: bool = false
var current_targeting_skill: String = ""
var target_pos: Vector3 = Vector3.ZERO
var target_indicator_node: Node3D = null

var dash_timer: float = 0.0
var dash_duration: float = 0.4
var dash_anim_length: float = 1.0
var dash_speed: float = 15.0
var dash_cooldown: float = 3.0
var current_dash_cooldown: float = 0.0

var global_movement_scale: float = 1.0

var last_tap_key: String = ""
var last_tap_time: float = 0.0
var is_running_from_double_tap: bool = false

var is_jumping: bool = false
var jump_timer: float = 0.0
var jump_duration: float = 0.8
var jump_height: float = 15.0
var base_y_offset: float = 0.0
var jump_cooldown: float = 0.0

# Fatal Smash state (gerak lompatan dihandle oleh PlayerCombat)
var is_smashing: bool = false

var is_spinning: bool = false
var spin_timer: float = 0.0
var max_spin_time: float = 0.0
var spin_bar: ProgressBar = null

var status_manager: StatusEffectManager = null

# Life Skill States
var is_doing_life_skill: bool = false
var life_skill_target: Node = null
var life_skill_type: String = ""
var life_skill_progress: int = 0
var life_skill_max_progress: int = 0
var life_skill_bar: ProgressBar = null


var cast_bar: ProgressBar = null

var active_skill_cooldowns: Dictionary = {}
var charge_attack_cooldown: float = 0.0
var charge_lunge_timer: float = 0.0
var charge_lunge_duration: float = 0.0
var charge_lunge_speed: float = 0.0
var attack_lunge_timer: float = 0.0
var attack_lunge_speed: float = 0.0

var is_auto_walking: bool = false
var auto_walk_target: Vector3 = Vector3.ZERO
var auto_walk_callback: Callable

var hud_canvas: CanvasLayer = null

func _get_hud_canvas() -> CanvasLayer:
	return player_ui_manager._get_hud_canvas()
func get_equipment_bonuses() -> Dictionary:
	return player_stats.get_equipment_bonuses()
func recalculate_stats():
	player_stats.recalculate_stats()
func _recalculate_elemental_stats():
	player_stats._recalculate_elemental_stats()
func update_equipped_weapon():
	update_visual_equipment()


func update_visual_equipment():
	var equipped_weapon: String = Global.equipment.get("main_weapon", "")
	var secondary_weapon: String = Global.equipment.get("secondary_weapon", "")
	var weapon_data = ItemDB.get_item(equipped_weapon) if not equipped_weapon.is_empty() else {}
	var weapon_type: String = weapon_data.get("weapon_type", "")
	var bow = find_child("LongBow", true, false)
	if bow:
		bow.visible = weapon_type == "long_bow"
		if not bow.visible and bow_combat:
			bow_combat.cancel()
	var shield = find_child("SilverShield", true, false)
	if shield:
		shield.visible = secondary_weapon == "silver_shield"

	var slot_weapon = find_child("Slot_Weapon", true, false)
	if not slot_weapon:
		return

	var active_weapon: Node3D
	var normalized_id := equipped_weapon.replace("_", "")
	for child in slot_weapon.get_children():
		if not child is Node3D:
			continue
		if child.name == &"SilverSword":
			child.visible = equipped_weapon == "silver_sword"
		elif child.name == &"Sword":
			child.visible = weapon_type == "sword" and equipped_weapon != "silver_sword"
		elif child.name == &"Staff":
			child.visible = weapon_type == "staff"
		else:
			child.visible = child.name.replace("_", "") == normalized_id
		if child.visible and not active_weapon:
			active_weapon = child

	if not left_hand_ik:
		return
	if weapon_type not in ["long_sword", "staff", "lance", "long_bow", "crossbow"]:
		left_hand_ik.stop()
		return
	if active_weapon:
		var target_node = active_weapon.find_child("LeftHand_Target", true, false)
		if target_node:
			left_hand_ik.target_node = left_hand_ik.get_path_to(target_node)
	left_hand_ik.start()




var _current_visual_hero: String = "cassian"

func _apply_selected_hero_visual() -> void:
	var target_hero: String = Global.selected_hero if get_node_or_null("/root/Global") else "cassian"
	swap_hero_visual(target_hero, true)

func swap_hero_visual(hero_id: String, initial_setup: bool = false) -> void:
	var target := hero_id if hero_id in ["cassian", "hector"] else "cassian"
	if initial_setup and target == _current_visual_hero:
		return
	if not initial_setup and target == _current_visual_hero:
		return
	var old_visual := get_node_or_null("visual_player") as Node3D
	if not old_visual:
		return
	var visual_path: String = Global.get_hero_visual_path(target) if get_node_or_null("/root/Global") else "res://Scenes/Entities/Player/cassian_visual.tscn"
	var visual_scene := load(visual_path) as PackedScene
	if not visual_scene:
		return
	var new_visual := visual_scene.instantiate() as Node3D
	if not new_visual:
		return
	var old_transform := old_visual.transform
	var old_index := old_visual.get_index()
	old_visual.name = "visual_player_old"
	remove_child(old_visual)
	old_visual.queue_free()
	new_visual.name = "visual_player"
	new_visual.transform = old_transform
	add_child(new_visual)
	move_child(new_visual, old_index)
	_current_visual_hero = target
	sprite = new_visual
	animation_player = new_visual.get_node_or_null("AnimationPlayer")
	if animation_player:
		if not animation_player.has_animation_library(&"provoke"):
			animation_player.add_animation_library(&"provoke", preload("res://Assets/Models/Animation/Sword/provoke.tres"))
		if not animation_player.has_animation_library(&"fatal_smash"):
			animation_player.add_animation_library(&"fatal_smash", preload("res://Assets/Models/Animation/Sword/fatal_smash.tres"))
		if not animation_player.has_animation_library(&"implosion"):
			animation_player.add_animation_library(&"implosion", preload("res://Assets/Models/Animation/Sword/implosion.tres"))
		if not animation_player.has_animation_library(&"staff_cast"):
			animation_player.add_animation_library(&"staff_cast", preload("res://Assets/Models/Player/Luneth/staff_cast_animations.tres"))
	left_hand_ik = find_child("IK_TanganKiri", true, false)
	general_skeleton = find_child("GeneralSkeleton", true, false)
	if general_skeleton:
		hit_reaction = HitReaction.new()
		hit_reaction.torso_bone = &"Chest"
		hit_reaction.head_bone = &"Head"
		general_skeleton.add_child(hit_reaction)
	if animation_tree:
		animation_tree.active = false
		animation_tree.root_node = NodePath("../visual_player")
		animation_tree.anim_player = NodePath("../visual_player/AnimationPlayer")
		state_machine = animation_tree.get("parameters/BaseStateMachine/playback")
		upper_state_machine = animation_tree.get("parameters/UpperStateMachine/playback")
	_strip_root_motion_from_animations()
	if not initial_setup:
		update_equipped_weapon()
		if animation_tree:
			animation_tree.active = true
			if state_machine:
				state_machine.start("Idle")
				animation_tree.advance(0.0)

func _strip_root_motion_from_animations() -> void:
	var ap: AnimationPlayer = null
	if animation_tree and animation_tree.anim_player != NodePath(""):
		ap = animation_tree.get_node_or_null(animation_tree.anim_player)
	if not ap:
		ap = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not ap:
		ap = get_node_or_null("visual_player/AnimationPlayer") as AnimationPlayer
	if not ap:
		return
	for lib_name in ap.get_animation_library_list():
		var lib = ap.get_animation_library(lib_name)
		for anim_name in lib.get_animation_list():
			var anim = lib.get_animation(anim_name)
			var lower_name = anim_name.to_lower()
			if "dash" in lower_name:
				dash_anim_length = anim.length
			for j in range(anim.get_track_count()):
				if anim.track_get_type(j) == Animation.TYPE_POSITION_3D:
					var path_str = str(anim.track_get_path(j))
					var is_root_bone = (
						path_str.ends_with(":Hips") or
						path_str.ends_with(":Root") or
						path_str.ends_with(":root") or
						path_str.ends_with(":mixamorig_Hips") or
						path_str.ends_with(":pelvis") or
						path_str.ends_with(":Pelvis") or
						path_str.ends_with(":hip") or
						path_str.ends_with(":Hip")
					)
					if is_root_bone:
						for i in range(anim.track_get_key_count(j)):
							var val = anim.track_get_key_value(j, i)
							anim.track_set_key_value(j, i, Vector3(0, val.y, 0))
						break

func sync_from_global_state(restore_saved_resources: bool = true) -> void:
	if not get_node_or_null("/root/Global"):
		return
	coins = Global.coins
	level = Global.level
	current_exp = Global.current_exp
	max_exp = Global.max_exp
	stat_points = Global.stat_points
	stat_str = Global.perm_stat_str
	stat_vit = Global.perm_stat_vit
	stat_int = Global.perm_stat_int
	stat_luk = Global.perm_stat_luk
	stat_agi = Global.perm_stat_agi
	stat_dex = Global.perm_stat_dex
	recalculate_stats()
	update_equipped_weapon()
	if restore_saved_resources:
		if Global.current_health > 0:
			current_health = clampi(int(Global.current_health), 1, max_health)
		else:
			current_health = max_health
		if Global.current_mana >= 0:
			current_mana = clampi(int(Global.current_mana), 0, max_mana)
		else:
			current_mana = max_mana
		if Global.current_energy >= 0:
			current_energy = clampf(float(Global.current_energy), 0.0, max_energy)
		else:
			current_energy = max_energy
	emit_signal("health_changed", current_health, max_health)
	emit_signal("mana_changed", current_mana, max_mana)
	emit_signal("energy_changed", current_energy, max_energy)
	emit_signal("coin_changed", coins)
	emit_signal("exp_changed", current_exp, max_exp, level)
	var hud := get_node_or_null("/root/PlayerHUD")
	if hud:
		if hud.has_method("update_class_ui"): hud.update_class_ui()
		if hud.has_method("_update_quick_skills"): hud._update_quick_skills()
		if hud.has_method("_update_quick_items"): hud._update_quick_items()
		if hud.has_method("_refresh_portrait"): hud._refresh_portrait()
		if hud.has_method("_refresh_follower_portrait"): hud._refresh_follower_portrait()

func switch_character() -> bool:
	if is_dead or get_tree().paused or not get_node_or_null("/root/Global"):
		return false
	if is_casting or is_dashing or is_jumping or is_spinning or is_animating_skill or is_targeting or is_farming_targeting or is_doing_life_skill:
		return false
	var ally := get_tree().get_first_node_in_group("Ally") as Node3D
	if not is_instance_valid(ally):
		return false
	if ally.get("is_downed") == true:
		var partner_name: String = str(ally.get("display_name")) if ally.get("display_name") != null else "Partner"
		spawn_floating_text("%s sedang pingsan!" % partner_name, Color(1.0, 0.55, 0.25))
		return false

	if player_combat:
		player_combat.cancel_attack()
	unlock_target()

	var old_hero: String = Global.selected_hero
	var new_hero: String = str(ally.get("hero_id"))
	if new_hero.is_empty() or new_hero == old_hero:
		new_hero = Global.get_follower_hero(old_hero)

	var old_player_pos := global_position
	var old_player_dir := last_direction
	var old_ally_pos := ally.global_position
	var old_ally_dir: Vector3 = ally.get("_facing") if ally.get("_facing") is Vector3 else last_direction

	Global.sync_active_to_party(self)
	Global.sync_follower_resources_to_party(ally)
	Global.load_hero_from_party(new_hero)

	global_position = old_ally_pos
	velocity = Vector3.ZERO
	last_direction = old_ally_dir
	swap_hero_visual(new_hero, false)
	if sprite:
		sprite.rotation.y = atan2(last_direction.x, last_direction.z)
	sync_from_global_state(true)
	play_anim("Idle")

	ally.global_position = old_player_pos
	if ally.has_method("reconfigure_hero"):
		ally.reconfigure_hero(old_hero)
	if ally.has_method("face_direction"):
		ally.face_direction(old_player_dir)

	spawn_floating_text("Kontrol: %s" % Global.get_hero_name(new_hero), Color(0.55, 0.92, 1.0))
	return true

func _ready():
	add_to_group("Player")
	_apply_selected_hero_visual()
	status_manager = StatusEffectManager.new()
	add_child(status_manager)
	status_manager.setup(self)
	
	_cam3d = get_node_or_null("Camera3D")
	if _cam3d:
		_cam_offset = _cam3d.global_position - global_position
		_cam3d.set_as_top_level(true)
		
	update_equipped_weapon()
	if general_skeleton and not is_instance_valid(hit_reaction):
		hit_reaction = HitReaction.new()
		hit_reaction.torso_bone = &"Chest"
		hit_reaction.head_bone = &"Head"
		general_skeleton.add_child(hit_reaction)

	_strip_root_motion_from_animations()


	if get_node_or_null("/root/Global"):
		coins = Global.coins
		level = Global.level
		current_exp = Global.current_exp
		max_exp = Global.max_exp
		stat_points = Global.stat_points
		stat_str = Global.perm_stat_str
		stat_vit = Global.perm_stat_vit
		stat_int = Global.perm_stat_int
		stat_luk = Global.perm_stat_luk
		stat_agi = Global.perm_stat_agi
		stat_dex = Global.perm_stat_dex
		
	recalculate_stats()
	if get_node_or_null("/root/Global") and Global.current_health > 0:
		current_health = min(Global.current_health, max_health)
		current_mana = min(Global.current_mana, max_mana)
		current_energy = min(Global.current_energy, max_energy)
	else:
		current_health = max_health
		current_mana = max_mana
		current_energy = max_energy
	if sprite:
		base_y_offset = sprite.position.y
		
	if sword_hitbox_area and sword_hitbox_area.has_method("deactivate"):
		sword_hitbox_area.deactivate()
	if animation_tree:
		animation_tree.active = true
		
	call_deferred("emit_signal", "health_changed", current_health, max_health)
	call_deferred("emit_signal", "mana_changed", current_mana, max_mana)
	call_deferred("emit_signal", "energy_changed", current_energy, max_energy)
	call_deferred("emit_signal", "coin_changed", coins)
	call_deferred("emit_signal", "exp_changed", current_exp, max_exp, level)
func _exit_tree():
	if get_node_or_null("/root/Global"):
		Global.stat_points = stat_points
		Global.current_health = current_health
		Global.current_mana = current_mana
		Global.current_energy = current_energy
		if Global.has_method("sync_active_to_party") and Global.menu_inspect_hero.is_empty():
			Global.sync_active_to_party(self)

func _open_inventory():
	player_ui_manager._open_inventory()
func _open_skill_menu():
	player_ui_manager._open_skill_menu()
func _use_skill(slot_index: int):
	player_combat._use_skill(slot_index)
func _start_cast_skill(skill_id: String, data: Dictionary, cost: int, t_pos: Vector3, indicator: Node = null):
	player_combat._start_cast_skill(skill_id, data, cost, t_pos, indicator)
func _execute_skill(skill_id: String, data: Dictionary, t_pos: Vector3, indicator: Node = null):
	player_combat._execute_skill(skill_id, data, t_pos, indicator)

func toggle_menu():
	player_ui_manager.toggle_menu()
func attack(is_charge: bool, free_aim := false):
	player_combat.attack(is_charge, free_aim)
func attack_finished():
	player_combat.attack_finished()
func _get_state_length(state_name: String, fallback: float) -> float:
	return player_combat._get_state_length(state_name, fallback)

func _animation_state_available(machine: AnimationNodeStateMachine, state: String) -> bool:
	if not machine or not machine.has_node(state):
		return false
	var node = machine.get_node(state)
	if node is AnimationNodeAnimation:
		return animation_player != null and animation_player.has_animation(node.animation)
	return true

func get_anim_state(base_state: String) -> String:
	var item_db = get_node_or_null("/root/ItemDB")
	var w_type = "None"
	if item_db and Global.equipment.get("main_weapon", "") != "":
		var w_data = item_db.get_item(Global.equipment["main_weapon"])
		w_type = w_data.get("weapon_type", "None")
	
	if w_type == "None" or w_type == "":
		return base_state
		
	var specific_state = w_type.replace("_", "") + "_" + base_state
	
	if animation_tree:
		var root = animation_tree.tree_root
		var sm_to_check = root
		if root is AnimationNodeBlendTree:
			if root.has_node("UpperStateMachine") and _animation_state_available(root.get_node("UpperStateMachine"), specific_state):
				return specific_state
			if root.has_node("BaseStateMachine"):
				sm_to_check = root.get_node("BaseStateMachine")
		if sm_to_check is AnimationNodeStateMachine:
			if _animation_state_available(sm_to_check, specific_state):
				return specific_state
				
			var lower_state = specific_state.to_lower()
			if _animation_state_available(sm_to_check, lower_state):
				return lower_state
	
	return base_state

func play_anim(base_state: String):
	if not animation_tree: return
	
	var w_type = "None"
	var item_db = get_node_or_null("/root/ItemDB")
	if item_db and Global.equipment.get("main_weapon", "") != "":
		var w_data = item_db.get_item(Global.equipment["main_weapon"])
		w_type = w_data.get("weapon_type", "None")
		
	if left_hand_ik:
		var two_handed_types = ["long_sword", "staff", "lance", "crossbow"]
		if w_type in two_handed_types:
			if w_type == "staff" and base_state.to_lower() == "dash":
				left_hand_ik.stop()
			else:
				left_hand_ik.start()
		else:
			left_hand_ik.stop()
				
	var is_full_body = "Attack" in base_state or "Skill" in base_state or base_state in ["Dash", "Jump"]
	if w_type == "staff" and base_state in ["Idle", "Walk", "Run", "CastMagic"]:
		is_full_body = true
	
	# Matikan sistem blend (pembagian tubuh atas/bawah) khusus untuk pedang 1 tangan (sword)
	if w_type.to_lower() in ["sword", "long_bow"]:
		is_full_body = true
	
	if is_full_body:
		# Animasi serangan/dash bersifat Full Body, matikan maskable blend
		if animation_tree.tree_root is AnimationNodeBlendTree and animation_tree.tree_root.has_node("Blend2"):
			animation_tree.set("parameters/Blend2/blend_amount", 0.0)
			
		if state_machine:
			var specific_state = base_state
			if w_type != "None" and w_type != "":
				specific_state = w_type.replace("_", "") + "_" + base_state
				
			var target_base = specific_state
			var root = animation_tree.tree_root
			var sm_node = root.get_node("BaseStateMachine") if root is AnimationNodeBlendTree and root.has_node("BaseStateMachine") else null
			if not sm_node and root is AnimationNodeStateMachine: sm_node = root
			
			if sm_node and sm_node is AnimationNodeStateMachine:
				if not _animation_state_available(sm_node, specific_state):
					if _animation_state_available(sm_node, specific_state.to_lower()):
						target_base = specific_state.to_lower()
					elif _animation_state_available(sm_node, base_state):
						target_base = base_state
					elif _animation_state_available(sm_node, "Idle"):
						target_base = "Idle"
					else:
						return
			
			# Gunakan start() untuk Attack agar animasi dipaksa reset dari awal.
			# travel() bisa gagal jika state machine sedang mid-transition (penyebab animasi hilang saat spam klik).
			if "Attack" in base_state or base_state == "CastMagic":
				state_machine.start(target_base)
			else:
				state_machine.travel(target_base)
		return

	# Logika untuk locomotion / idle (menggunakan maskable blend)
	if state_machine:
		state_machine.travel(base_state)
		
	if w_type != "None" and w_type != "":
		# Aktifkan maskable blend (Blend2 amount 1.0)
		if animation_tree.tree_root is AnimationNodeBlendTree and animation_tree.tree_root.has_node("Blend2"):
			animation_tree.set("parameters/Blend2/blend_amount", 1.0)
			
		if upper_state_machine:
			var specific_state = w_type.replace("_", "") + "_" + base_state
			var target_upper = specific_state
			
			var root = animation_tree.tree_root
			var sm_node = root.get_node("UpperStateMachine") if root is AnimationNodeBlendTree and root.has_node("UpperStateMachine") else null
			if sm_node and sm_node is AnimationNodeStateMachine:
				if not _animation_state_available(sm_node, specific_state):
					if _animation_state_available(sm_node, specific_state.to_lower()):
						target_upper = specific_state.to_lower()
					elif _animation_state_available(sm_node, w_type.replace("_", "") + "_Idle"):
						target_upper = w_type.replace("_", "") + "_Idle"
					elif _animation_state_available(sm_node, w_type.replace("_", "") + "_idle"):
						target_upper = w_type.replace("_", "") + "_idle"
					elif _animation_state_available(sm_node, base_state):
						target_upper = base_state
					else:
						animation_tree.set("parameters/Blend2/blend_amount", 0.0)
						return
						
			if upper_state_machine.get_current_node() != target_upper:
				if "Idle" in target_upper or "idle" in target_upper:
					upper_state_machine.start(target_upper)
				else:
					upper_state_machine.travel(target_upper)
	else:
		# Matikan maskable blend jika tidak ada senjata
		if animation_tree.tree_root is AnimationNodeBlendTree and animation_tree.tree_root.has_node("Blend2"):
			animation_tree.set("parameters/Blend2/blend_amount", 0.0)

func _perform_spin_attack(dmg: int, is_mana_burst: bool = false):
	player_combat._perform_spin_attack(dmg, is_mana_burst)
func _fire_projectile(type: String, is_charge: bool, charge_time: float = 0.0):
	player_combat._fire_projectile(type, is_charge, charge_time)
func take_damage(amount: int, knockback_source: Vector3 = Vector3.ZERO, attack_element: String = "netral", kb_force: float = 200.0, damage_type: String = "physical"):
	player_combat.take_damage(amount, knockback_source, attack_element, kb_force, damage_type)
func spawn_damage_text(amount: int, color: Color):
	player_combat.spawn_damage_text(amount, color)
func spawn_floating_text(msg: String, color: Color):
	player_combat.spawn_floating_text(msg, color)
func die():
	player_combat.die()
func add_coin(amount: int):
	player_combat.add_coin(amount)
func add_exp(amount: int):
	player_combat.add_exp(amount)
func restore_hp(amount: int):
	player_combat.restore_hp(amount)
func restore_mp(amount: int):
	player_combat.restore_mp(amount)
func level_up():
	level += 1
	current_exp -= max_exp
	max_exp = int(max_exp * 1.5)
	stat_points += 1
	Global.stat_points = stat_points
	spawn_floating_text("LEVEL UP!", Color(1.0, 1.0, 0.0))
	
	if get_node_or_null("/root/Global"):
		Global.level = level
		Global.current_exp = current_exp
		Global.max_exp = max_exp
		
	emit_signal("exp_changed", current_exp, max_exp, level)

func _get_closest_interactable() -> Node:
	return player_life_skill._get_closest_interactable()
func _get_interactable_at_mouse() -> Node:
	return player_life_skill._get_interactable_at_mouse()
func _try_interact():
	player_life_skill._try_interact()
func _cancel_life_skill():
	player_life_skill._cancel_life_skill()
func start_life_skill(target_node: Node, required_cycles: int, skill_type: String = ""):
	player_life_skill.start_life_skill(target_node, required_cycles, skill_type)
func _life_skill_loop():
	player_life_skill._life_skill_loop()
func start_farming_targeting(zone):
	player_life_skill.start_farming_targeting(zone)
func _cancel_farming_targeting():
	player_life_skill._cancel_farming_targeting()
func _confirm_farming():
	player_life_skill._confirm_farming()
func start_auto_walk(target_pos: Vector3, callback: Callable):
	player_life_skill.start_auto_walk(target_pos, callback)
func _cancel_auto_walk():
	player_life_skill._cancel_auto_walk()
func _complete_auto_walk():
	player_life_skill._complete_auto_walk()
func _update_interaction_prompt():
	player_ui_manager._update_interaction_prompt()
func _open_crafting_menu():
	player_ui_manager._open_crafting_menu()


func get_mouse_3d_pos() -> Vector3:
	var camera = get_viewport().get_camera_3d()
	if not camera: return global_position
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)
	if ray_dir.y == 0: return global_position
	var t = -ray_origin.y / ray_dir.y
	return ray_origin + ray_dir * t

func apply_camera_shake(intensity: float, duration: float):
	var cam3d = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam3d:
		var tween = get_tree().create_tween()
		var shake_count = max(1, int(duration / 0.05))
		for i in range(shake_count):
			var h_off = randf_range(-intensity, intensity) * 0.02
			var v_off = randf_range(-intensity, intensity) * 0.02
			tween.tween_property(cam3d, "h_offset", h_off, 0.025)
			tween.parallel().tween_property(cam3d, "v_offset", v_off, 0.025)
			tween.tween_property(cam3d, "h_offset", 0.0, 0.025)
			tween.parallel().tween_property(cam3d, "v_offset", 0.0, 0.025)
		tween.tween_property(cam3d, "h_offset", 0.0, 0.01)
		tween.parallel().tween_property(cam3d, "v_offset", 0.0, 0.01)
		return
		
	var cam2d = get_node_or_null("Camera2D")
	if cam2d:
		var tween = get_tree().create_tween()
		var shake_count = max(1, int(duration / 0.05))
		for i in range(shake_count):
			var offset = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
			tween.tween_property(cam2d, "offset", offset, 0.025)
			tween.tween_property(cam2d, "offset", Vector2.ZERO, 0.025)
		tween.tween_property(cam2d, "offset", Vector2.ZERO, 0.01)

func _update_aim_to_mouse(instant: bool = false):
	var target_point := get_attack_aim_point()
		
	var aim_dir = (target_point - global_position)
	aim_dir.y = 0
	aim_dir = aim_dir.normalized()
	if aim_dir != Vector3.ZERO:
		last_direction = aim_dir
		
		if sprite:
			var target_angle = atan2(-aim_dir.z, aim_dir.x)
			if instant:
				sprite.rotation.y = target_angle + PI/2.0
			else:
				sprite.rotation.y = lerp_angle(sprite.rotation.y, target_angle + PI/2.0, 15.0 * get_physics_process_delta_time())
			if is_instance_valid(sword_hitbox_area):
				var is_bone_attached = false
				var curr_parent = sword_hitbox_area.get_parent()
				while curr_parent:
					if curr_parent is BoneAttachment3D:
						is_bone_attached = true
						break
					curr_parent = curr_parent.get_parent()
				
				if not is_bone_attached:
					sword_hitbox_area.rotation.y = sprite.rotation.y

func activate_weapon_hitbox():
	if not is_attacking and not is_charge_attacking:
		return # Batal karena animasi serangan sudah terinterupsi (misal kena damage)
		
	var item_db = get_node_or_null("/root/ItemDB")
	var w_type = ""
	if item_db and Global.equipment.get("main_weapon", "") != "":
		var w_data = item_db.get_item(Global.equipment["main_weapon"])
		w_type = w_data.get("weapon_type", "") if w_data else ""
		
	# Untuk long_bow/crossbow, panah ditembakkan langsung dari script player_combat.gd
	# BUKAN dari activate_weapon_hitbox, untuk menghindari double-fire
	if w_type in ["long_bow", "crossbow"]:
		return
		
	if is_charge_attacking:
		if w_type == "long_sword":
			_perform_spin_attack_aoe()
			return
		elif w_type == "rune":
			_perform_spin_attack(current_attack_damage * 2, true)
			return
				
	print("[DEBUG] activate_weapon_hitbox called!")
	if sword_hitbox_area:
		print("[DEBUG] sword_hitbox_area found: ", sword_hitbox_area.name)
		if sword_hitbox_area.has_method("clear_hit_list"):
			sword_hitbox_area.clear_hit_list()
			print("[DEBUG] clear_hit_list() called")
		elif "is_active" in sword_hitbox_area:
			sword_hitbox_area.is_active = true
			print("[DEBUG] is_active set to true")
	else:
		print("[DEBUG] sword_hitbox_area IS NULL!")
	
	var _item_db = get_node_or_null("/root/ItemDB")
	var _w_type = "None"
	if _item_db and Global.equipment.get("main_weapon", "") != "":
		var _w_data = _item_db.get_item(Global.equipment["main_weapon"])
		if _w_data: _w_type = _w_data.get("weapon_type", "None")
	
	if _w_type == "rune":
		var is_third_attack = (combo_step == 1)
		var proj_scene = load("res://Scenes/Skills/player_projectile.tscn")
		if proj_scene:
			var proj = proj_scene.instantiate()
			proj.damage = current_attack_damage
			if is_third_attack:
				proj.damage *= 2
				proj.scale = Vector3(2.5, 2.5, 2.5)
				apply_camera_shake(5.0, 0.15)
			else:
				apply_camera_shake(2.0, 0.1)
				
			var _el = atk_elements.duplicate()
			if status_manager:
				var _ov = status_manager.get_override_element()
				if _ov != "": _el = [_ov]
			if is_current_attack_critical:
				_el.append("CRITICAL")
				
			proj.atk_elements = _el
			
			var fire_dir = last_direction
			if fire_dir.length_squared() < 0.1:
				fire_dir = -global_transform.basis.z
			proj.direction = fire_dir.normalized()
			proj.speed = 20.0
			proj.lifetime = 0.75
			
			get_parent().add_child(proj)
			proj.global_position = global_position + Vector3(0, 1.0, 0) + fire_dir.normalized() * 1.0
	else:
		# Beri efek getaran kecil untuk semua serangan jarak dekat biasa saat senjata diayunkan
		if w_type != "sword" and has_method("apply_camera_shake"):
			apply_camera_shake(2.0, 0.1)


func _perform_spin_attack_aoe():
	var kb_force = 6.0 # 3 meter knockback
	var enemies = get_tree().get_nodes_in_group("Enemy")
	for e in enemies:
		if is_instance_valid(e) and global_position.distance_to(e.global_position) <= 3.5:
			if e.has_method("take_damage"):
				var final_atk_elements = atk_elements.duplicate()
				if status_manager:
					var override = status_manager.get_override_element()
					if override != "":
						final_atk_elements = [override]
				var reduced_damage := EnemyHurtbox.damage_after_defense(e, current_attack_damage)
				e.take_damage(reduced_damage, global_position, final_atk_elements, kb_force)
				
	if has_method("apply_camera_shake"):
		apply_camera_shake(8.0, 0.2)

func deactivate_weapon_hitbox():
	if sword_hitbox_area:
		if sword_hitbox_area.has_method("deactivate"):
			sword_hitbox_area.deactivate()
		elif "is_active" in sword_hitbox_area:
			sword_hitbox_area.is_active = false


# --- Head Look-At: dieksekusi setiap frame setelah AnimationTree memproses pose ---
func _process(delta: float):
	_update_head_look_at(delta)
	_update_enemy_indicator()

func _physics_process(delta: float):
	if target_lock_toggle_pending:
		target_lock_toggle_pending = false
		if not is_dead and not is_targeting and not is_farming_targeting:
			toggle_target_lock()
	_update_target_lock(delta)

	if is_instance_valid(_cam3d):
		var target_cam_pos = global_position + _cam_offset
		var camera_focus = global_position + Vector3.UP * 1.2
		var excluded: Array[RID] = [get_rid()]
		for char_node in get_tree().get_nodes_in_group("Enemy") + get_tree().get_nodes_in_group("Ally") + get_tree().get_nodes_in_group("Player"):
			if char_node is CollisionObject3D:
				excluded.append(char_node.get_rid())
		var query = PhysicsRayQueryParameters3D.create(camera_focus, target_cam_pos, 1, excluded)
		var obstruction = get_world_3d().direct_space_state.intersect_ray(query)
		if not obstruction.is_empty():
			var away = (target_cam_pos - camera_focus).normalized()
			target_cam_pos = obstruction.position - away * 0.25
			_cam3d.global_position = target_cam_pos
		else:
			_cam3d.global_position = _cam3d.global_position.lerp(target_cam_pos, clamp(_cam_follow_speed * delta, 0.0, 1.0))


func _update_head_look_at(delta: float):
	if not general_skeleton: return

	# Cek apakah senjata yang dipakai adalah bow
	var item_db = get_node_or_null("/root/ItemDB")
	var w_type = "None"
	if item_db and Global.equipment.get("main_weapon", "") != "":
		var w_data = item_db.get_item(Global.equipment["main_weapon"])
		if w_data: w_type = w_data.get("weapon_type", "None")

	# Aktifkan head look-at hanya saat animasi bow AND sedang menyerang/aiming
	var bow_anim_active = (w_type == "long_bow") and (is_attacking or is_casting)
	head_look_enabled = bow_anim_active and not is_dead and not is_dashing

	# Transisi weight secara smooth
	var target_weight = 1.0 if head_look_enabled else 0.0
	head_look_weight = move_toward(head_look_weight, target_weight, head_look_speed * delta)

	if head_look_weight <= 0.01: return

	# Cari index tulang Head (cache agar tidak dicari setiap frame)
	if _head_bone_idx == -1:
		_head_bone_idx = general_skeleton.find_bone("Head")
		if _head_bone_idx == -1: return

	# Hitung arah dari kepala karakter ke posisi mouse di dunia 3D
	var head_global_pos = general_skeleton.get_bone_global_pose(_head_bone_idx).origin
	head_global_pos = general_skeleton.global_transform * head_global_pos

	var look_target := get_attack_aim_point()
	look_target.y = head_global_pos.y  # Jaga agar kepala tidak menunduk/mendongak

	var look_dir = (look_target - head_global_pos).normalized()
	if look_dir.length_squared() < 0.01: return

	# Bangun rotasi target: kepala menghadap ke arah look_dir
	# Godot Skeleton3D menggunakan local space, jadi kita perlu konversi dari world ke local skeleton
	var skeleton_basis = general_skeleton.global_transform.basis
	var local_look_dir = skeleton_basis.inverse() * look_dir

	# Buat quaternion rotasi untuk tulang Head berdasarkan arah look
	# Asumsi: forward tulang Head adalah +Z lokal
	var target_rotation = Quaternion(Vector3.FORWARD, local_look_dir) if local_look_dir.length_squared() > 0.01 else Quaternion.IDENTITY

	# Ambil rotasi bawaan animasi lalu blend dengan target look-at
	var anim_pose = general_skeleton.get_bone_pose_rotation(_head_bone_idx)
	var blended = anim_pose.slerp(target_rotation, head_look_weight)
	general_skeleton.set_bone_pose_rotation(_head_bone_idx, blended)

func get_enemy_under_mouse() -> Node3D:
	var camera = get_viewport().get_camera_3d()
	if not camera: return null
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)
	
	var space_state = get_world_3d().direct_space_state
	var excluded: Array[RID] = [get_rid()]
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_dir * 1000.0, 5, excluded)
	query.collide_with_areas = true
	
	var max_iter = 5
	while max_iter > 0:
		var result = space_state.intersect_ray(query)
		if result:
			var collider = result.collider
			if collider.is_in_group("Enemy"):
				return collider if is_live_target(collider) else null
			if collider is Area3D and collider.get_parent() and collider.get_parent().is_in_group("Enemy"):
				var enemy := collider.get_parent() as Node3D
				return enemy if is_live_target(enemy) else null
				
			# Abaikan player, follower, dan semua hitbox/area milik player
			if collider == self or is_ancestor_of(collider) or collider.is_in_group("Player") or collider.is_in_group("Ally"):
				excluded.append(collider.get_rid())
				query.exclude = excluded
				max_iter -= 1
				continue
				
			# Jika menabrak tanah/tembok, hentikan pencarian
			return null
		else:
			return null
			
	return null

func toggle_target_lock() -> void:
	if target_lock_enabled:
		unlock_target()
		return
	var target := find_best_lock_target()
	if is_instance_valid(target):
		locked_target = target
		target_lock_enabled = true
		_target_lock_lost_timer = 0.0

func unlock_target() -> void:
	target_lock_enabled = false
	_target_lock_lost_timer = 0.0
	locked_target = null
	if player_input:
		player_input.locked_basic_attack_queued = false

func is_live_target(target: Variant) -> bool:
	return is_instance_valid(target) and not target.is_queued_for_deletion() and not target.get("is_dead") and target.get("current_health") > 0

func get_attack_aim_point() -> Vector3:
	return locked_target.global_position if is_live_target(locked_target) else get_mouse_3d_pos()

func find_best_lock_target() -> Node3D:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return null
	var viewport_rect := get_viewport().get_visible_rect()
	var screen_center := viewport_rect.get_center()
	var best_target: Node3D = null
	var best_score := INF
	for candidate in get_tree().get_nodes_in_group("Enemy"):
		if not candidate is CollisionObject3D or not is_live_target(candidate):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance > target_lock_range or camera.is_position_behind(candidate.global_position):
			continue
		var screen_pos := camera.unproject_position(candidate.global_position + Vector3.UP)
		if not viewport_rect.has_point(screen_pos) or not _target_has_line_of_sight(candidate):
			continue
		var screen_distance := screen_pos.distance_to(screen_center)
		var score := screen_distance + distance * 8.0
		if score < best_score:
			best_score = score
			best_target = candidate
	return best_target

func _target_has_line_of_sight(target: CollisionObject3D) -> bool:
	var origin := global_position + Vector3.UP
	var destination := target.global_position + Vector3.UP
	var excluded: Array[RID] = [get_rid(), target.get_rid()]
	for ally in get_tree().get_nodes_in_group("Ally"):
		if ally is CollisionObject3D:
			excluded.append(ally.get_rid())
	var query := PhysicsRayQueryParameters3D.create(origin, destination, 1, excluded)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _update_target_lock(delta: float) -> void:
	if not target_lock_enabled:
		return
	if is_dead or not is_live_target(locked_target):
		unlock_target()
		return
	var distance := global_position.distance_to(locked_target.global_position)
	if distance > target_lock_range or not _target_has_line_of_sight(locked_target):
		_target_lock_lost_timer += delta
	else:
		_target_lock_lost_timer = 0.0
	if _target_lock_lost_timer >= target_lock_grace:
		unlock_target()

func _update_enemy_indicator():
	var hovered_enemy = get_enemy_under_mouse()
	
	if is_live_target(locked_target):
		if not is_instance_valid(enemy_indicator_mesh):
			enemy_indicator_mesh = MeshInstance3D.new()
			var ring = TorusMesh.new()
			ring.inner_radius = 0.78
			ring.outer_radius = 1.0
			ring.rings = 32
			ring.ring_segments = 8
			enemy_indicator_mesh.mesh = ring
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.18, 0.12, 0.88)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			enemy_indicator_mesh.material_override = mat
			enemy_indicator_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(enemy_indicator_mesh)
			enemy_indicator_mesh.top_level = true
		
		enemy_indicator_mesh.visible = true
		var t_pos = locked_target.global_position
		enemy_indicator_mesh.global_position = t_pos + Vector3.UP * 0.08
		enemy_indicator_mesh.scale = Vector3(0.95, 0.95, 0.95)

		if enemy_lock_brackets.is_empty():
			for i in range(4):
				var bracket := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.16, 0.16, 0.025)
				bracket.mesh = box
				var bracket_mat := StandardMaterial3D.new()
				bracket_mat.albedo_color = Color(1.0, 0.20, 0.14, 0.95)
				bracket_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				bracket_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				bracket.material_override = bracket_mat
				bracket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(bracket)
				bracket.top_level = true
				enemy_lock_brackets.append(bracket)

		var camera := get_viewport().get_camera_3d()
		if camera:
			var center: Vector3 = t_pos + Vector3.UP * 1.15
			var right := camera.global_basis.x.normalized()
			var up := camera.global_basis.y.normalized()
			var corners := [
				center - right * 0.55 + up * 0.55,
				center + right * 0.55 + up * 0.55,
				center - right * 0.55 - up * 0.55,
				center + right * 0.55 - up * 0.55,
			]
			for i in range(enemy_lock_brackets.size()):
				enemy_lock_brackets[i].visible = true
				enemy_lock_brackets[i].global_position = corners[i]
				enemy_lock_brackets[i].look_at(camera.global_position, Vector3.UP)
	else:
		if is_instance_valid(enemy_indicator_mesh):
			enemy_indicator_mesh.visible = false
		for bracket in enemy_lock_brackets:
			if is_instance_valid(bracket):
				bracket.visible = false
			
	if is_instance_valid(hovered_enemy) and hovered_enemy != locked_target:
		if not is_instance_valid(hover_indicator_mesh):
			hover_indicator_mesh = MeshInstance3D.new()
			var ring = TorusMesh.new()
			ring.inner_radius = 0.94
			ring.outer_radius = 1.0
			ring.rings = 32
			ring.ring_segments = 6
			hover_indicator_mesh.mesh = ring
			var mat = StandardMaterial3D.new()
			mat.albedo_color = Color(0.72, 0.92, 1.0, 0.72)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			hover_indicator_mesh.material_override = mat
			hover_indicator_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(hover_indicator_mesh)
			hover_indicator_mesh.top_level = true
		
		hover_indicator_mesh.visible = true
		var h_pos = hovered_enemy.global_position
		hover_indicator_mesh.global_position = h_pos + Vector3.UP * 0.09
		hover_indicator_mesh.scale = Vector3(0.62, 0.62, 0.62)
	else:
		if is_instance_valid(hover_indicator_mesh):
			hover_indicator_mesh.visible = false
