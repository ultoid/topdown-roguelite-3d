extends Node

const CharacterSave := preload("res://Scripts/System/character_save.gd")
const STARTER_WEAPONS := {"fighter": "practice_sword", "apprentice": "practice_staff", "scout": "practice_long_bow"}
const STARTER_POTIONS := ["potion", "ether", "energy_drink"]
const HERO_DEFAULT_CLASS := {"cassian": "apprentice", "hector": "fighter"}
const HERO_DISPLAY_NAMES := {"cassian": "Cassian", "hector": "Hector"}
const HERO_ORDER := ["hector", "cassian"]
const HERO_VISUAL_SCENES := {
	"cassian": "res://Scenes/Entities/Player/cassian_visual.tscn",
	"hector": "res://Scenes/Entities/Player/hector_visual.tscn",
}
const HERO_FIELDS := [
	"level", "current_exp", "max_exp", "stat_points",
	"current_class", "class_levels", "class_exp", "class_max_exp", "class_skill_points",
	"perm_stat_str", "perm_stat_vit", "perm_stat_int", "perm_stat_luk", "perm_stat_agi", "perm_stat_dex",
	"equipment", "customization", "unlocked_skills", "quick_skills",
	"current_health", "current_mana", "current_energy"
]

var coins: int = 0
var level: int = 1
var current_exp: int = 0
var max_exp: int = 10

var current_health: float = -1.0
var current_mana: float = -1.0
var current_energy: float = -1.0
var controls_open: bool = false
var debug_cheats_enabled: bool = false
var sprint_toggle_enabled: bool = false
var dungeon_intro_completed := false
var town_intro_pending := false
var selected_hero: String = "cassian"
var party_data: Dictionary = {}
var menu_inspect_hero: String = ""
var menu_preferred_hero: String = ""
var _menu_saved_active_hero: String = ""
var character_save_path := CharacterSave.PATH
var dungeon_checkpoint_checked := false
var loaded_checkpoint := CharacterSave.CHECKPOINT_GATE
var new_game_defaults := {}
var pending_spawn_id: String = ""
var avalerion_flags: Dictionary = {
	"has_castle_permit": false,
}

# Class Job System
var current_class: String = "fighter"
var stat_points: int = 0
var class_levels: Dictionary = {"fighter": 1, "apprentice": 1, "scout": 1}
var class_exp: Dictionary = {"fighter": 0, "apprentice": 0, "scout": 0}
var class_max_exp: Dictionary = {"fighter": 10, "apprentice": 10, "scout": 10}
var class_skill_points: Dictionary = {"fighter": 0, "apprentice": 0, "scout": 0}

var CLASS_BASE_STATS: Dictionary = {}

# Stats Tambahan (didapat dari stat points saat level up)
var perm_stat_str: int = 0
var perm_stat_vit: int = 0
var perm_stat_int: int = 0
var perm_stat_luk: int = 0
var perm_stat_agi: int = 0
var perm_stat_dex: int = 0

# Inventory Dictionary [item_id: jumlah]
var inventory: Dictionary = {
	"potion": 5,
	"ether": 5,
	"pickaxe": 1,
	"axe": 1,
	"hoe": 1,
	"watering_can": 1,
	"practice_long_sword": 1,
	"practice_sword": 1,
	"practice_gloves": 1,
	"practice_lance": 1,
	"practice_staff": 1,
	"practice_rune": 1,
	"practice_long_bow": 1,
	"practice_crossbow": 1,
	"practice_dagger": 2
}

var equipment: Dictionary = {
	"main_weapon": "",
	"secondary_weapon": "",
	"helm": "",
	"armor": "",
	"boots": "",
	"accessory1": "",
	"accessory2": "",
	"artifact": ""
}

# Character Customization State
# Storing the ID of the mesh to load (e.g. 1 -> SK_HUMN_BASE_01_02HAIR)
var customization: Dictionary = {
	"hair": 1,
	"eyebrows": 1,
	"facialhair": 0, # 0 means none
	"ears": 1,
	"nose": 1,
	"teeth": 1
}

var quick_items = ["", "", "", ""] # item_id slot 1 to 4

var unlocked_skills: Dictionary = {"dash": 1, "heavy": 1} # ID skill : level
var quick_skills = ["", "", "", "", "", "", "", ""] # skill slot 1 to 8

var unlocked_recipes: Array = [""]
	
var farm_plots: Dictionary = {}

var is_crafting: bool = false
var craft_timer: float = 0.0
var craft_duration: float = 0.0
var craft_recipe_id: String = ""

var CRAFTING_RECIPES: Dictionary = {}


func _ready():
	var database = load("res://Data/game_database.tres")
	CLASS_BASE_STATS = database.class_base_stats.duplicate(true)
	ELEMENT_MULTIPLIERS = database.element_multipliers.duplicate(true)
	for field in CharacterSave.COUNTER_MINIMUMS.keys() + CharacterSave.CLASS_COUNTER_MINIMUMS.keys() + CharacterSave.STRING_LISTS.keys() + CharacterSave.OTHER_FIELDS + CharacterSave.RESOURCES:
		var value = get(field)
		new_game_defaults[field] = value.duplicate(true) if value is Dictionary or value is Array else value
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_inputs()
	var controls = preload("res://Scripts/System/control_settings.gd").new()
	add_child(controls)

func start_new_game() -> void:
	for field in new_game_defaults:
		var value = new_game_defaults[field]
		set(field, value.duplicate(true) if value is Dictionary or value is Array else value)
	dungeon_intro_completed = false
	town_intro_pending = false
	selected_hero = "cassian"
	menu_inspect_hero = ""
	menu_preferred_hero = ""
	_menu_saved_active_hero = ""
	party_data.clear()
	loaded_checkpoint = CharacterSave.CHECKPOINT_GATE
	dungeon_checkpoint_checked = true
	farm_plots.clear()
	is_crafting = false
	craft_timer = 0.0
	craft_duration = 0.0
	craft_recipe_id = ""
	pending_spawn_id = ""
	avalerion_flags = {
		"has_castle_permit": false,
	}

func get_avalerion_flag(flag_name: String, default_value: bool = false) -> bool:
	return bool(avalerion_flags.get(flag_name, default_value))

func set_avalerion_flag(flag_name: String, value: bool) -> void:
	avalerion_flags[flag_name] = value

func get_hero_name(hero_id: String = "") -> String:
	var key := selected_hero if hero_id.is_empty() else hero_id
	return HERO_DISPLAY_NAMES.get(key, "Cassian")

func get_follower_hero(hero_id: String = "") -> String:
	var key := selected_hero if hero_id.is_empty() else hero_id
	return "cassian" if key == "hector" else "hector"

func get_hero_visual_path(hero_id: String = "") -> String:
	var key := selected_hero if hero_id.is_empty() else hero_id
	return HERO_VISUAL_SCENES.get(key, HERO_VISUAL_SCENES["cassian"])

func create_default_hero_state(hero_id: String, with_starter_kit: bool = true) -> Dictionary:
	var hero := hero_id if hero_id in HERO_DEFAULT_CLASS else "cassian"
	var cls: String = HERO_DEFAULT_CLASS[hero]
	var state := {}
	for field in HERO_FIELDS:
		if new_game_defaults.has(field):
			var value = new_game_defaults[field]
			state[field] = value.duplicate(true) if value is Dictionary or value is Array else value
	state["current_class"] = cls
	state["equipment"] = {
		"main_weapon": "", "secondary_weapon": "", "helm": "", "armor": "",
		"boots": "", "accessory1": "", "accessory2": "", "artifact": ""
	}
	state["unlocked_skills"] = {"dash": 1, "heavy": 1}
	state["quick_skills"] = ["", "", "", "", "", "", "", ""]
	state["current_health"] = -1.0
	state["current_mana"] = -1.0
	state["current_energy"] = -1.0
	if with_starter_kit:
		if hero == "hector":
			state["equipment"]["main_weapon"] = "silver_sword"
			state["equipment"]["secondary_weapon"] = "silver_shield"
		else:
			state["equipment"]["main_weapon"] = STARTER_WEAPONS[cls]
	return state

func ensure_party_initialized() -> void:
	for hero_id in HERO_ORDER:
		if not party_data.has(hero_id) or not party_data[hero_id] is Dictionary:
			if hero_id == selected_hero and not current_class.is_empty():
				party_data[hero_id] = _capture_global_hero_state()
			else:
				party_data[hero_id] = create_default_hero_state(hero_id, true)

func _capture_global_hero_state(player_node: Node = null) -> Dictionary:
	var state := {}
	for field in HERO_FIELDS:
		var value = get(field)
		state[field] = value.duplicate(true) if value is Dictionary or value is Array else value
	if is_instance_valid(player_node):
		var int_map := {
			"level": "level", "current_exp": "current_exp", "max_exp": "max_exp",
			"stat_points": "stat_points", "stat_str": "perm_stat_str", "stat_vit": "perm_stat_vit",
			"stat_int": "perm_stat_int", "stat_luk": "perm_stat_luk", "stat_agi": "perm_stat_agi",
			"stat_dex": "perm_stat_dex"
		}
		for prop in int_map:
			var val = player_node.get(prop)
			if val != null:
				state[int_map[prop]] = int(val)
		for res_prop in ["current_health", "current_mana", "current_energy"]:
			var rval = player_node.get(res_prop)
			if rval != null:
				state[res_prop] = float(rval)
	return state

func _apply_hero_state_to_global(state: Dictionary) -> void:
	for field in HERO_FIELDS:
		if state.has(field):
			var value = state[field]
			set(field, value.duplicate(true) if value is Dictionary or value is Array else value)

func sync_active_to_party(player_node: Node = null) -> void:
	ensure_party_initialized()
	var target_key := menu_inspect_hero if not menu_inspect_hero.is_empty() else selected_hero
	var live_player: Node = player_node if menu_inspect_hero.is_empty() else null
	party_data[target_key] = _capture_global_hero_state(live_player)

func sync_follower_resources_to_party(follower_node: Node) -> void:
	if not is_instance_valid(follower_node):
		return
	var fid: String = str(follower_node.get("hero_id"))
	if fid.is_empty():
		return
	ensure_party_initialized()
	if not party_data.has(fid):
		return
	party_data[fid]["current_health"] = float(follower_node.get("current_health"))
	if follower_node.get("current_mana") != null:
		party_data[fid]["current_mana"] = float(follower_node.get("current_mana"))
	if follower_node.get("current_energy") != null:
		party_data[fid]["current_energy"] = float(follower_node.get("current_energy"))

func load_hero_from_party(hero_id: String) -> void:
	ensure_party_initialized()
	if not party_data.has(hero_id):
		return
	selected_hero = hero_id
	_apply_hero_state_to_global(party_data[hero_id])

func is_inspecting_partner() -> bool:
	return not menu_inspect_hero.is_empty() and menu_inspect_hero != selected_hero

func get_inspected_hero() -> String:
	return menu_inspect_hero if not menu_inspect_hero.is_empty() else selected_hero

func begin_menu_inspect(hero_id: String, player_node: Node = null) -> void:
	if not hero_id in HERO_ORDER:
		return
	ensure_party_initialized()
	if menu_inspect_hero.is_empty():
		_menu_saved_active_hero = selected_hero
		party_data[selected_hero] = _capture_global_hero_state(player_node)
		if is_instance_valid(player_node) and player_node.is_inside_tree():
			var ally := player_node.get_tree().get_first_node_in_group("Ally")
			if is_instance_valid(ally):
				sync_follower_resources_to_party(ally)
	else:
		party_data[menu_inspect_hero] = _capture_global_hero_state(null)
	menu_inspect_hero = hero_id
	menu_preferred_hero = hero_id
	_apply_hero_state_to_global(party_data[hero_id])

func end_menu_inspect(player_node: Node = null) -> void:
	if menu_inspect_hero.is_empty():
		return
	party_data[menu_inspect_hero] = _capture_global_hero_state(null)
	var restore_hero := _menu_saved_active_hero if not _menu_saved_active_hero.is_empty() else selected_hero
	menu_inspect_hero = ""
	_menu_saved_active_hero = ""
	if party_data.has(restore_hero):
		_apply_hero_state_to_global(party_data[restore_hero])
	selected_hero = restore_hero
	if is_instance_valid(player_node):
		if player_node.has_method("sync_from_global_state"):
			player_node.sync_from_global_state(false)
		else:
			if player_node.has_method("recalculate_stats"):
				player_node.recalculate_stats()
			if player_node.has_method("update_equipped_weapon"):
				player_node.update_equipped_weapon()
		if player_node.is_inside_tree():
			for ally in player_node.get_tree().get_nodes_in_group("Ally"):
				if ally.has_method("sync_stats_from_party"):
					ally.sync_stats_from_party()
	var hud := get_node_or_null("/root/PlayerHUD")
	if hud:
		if hud.has_method("update_class_ui"): hud.update_class_ui()
		if hud.has_method("_update_quick_skills"): hud._update_quick_skills()
		if hud.has_method("_update_quick_items"): hud._update_quick_items()
		if hud.has_method("_update_hp_mp_ep"): hud._update_hp_mp_ep()
		if hud.has_method("_refresh_portrait"): hud._refresh_portrait()
		if hud.has_method("_refresh_follower_portrait"): hud._refresh_follower_portrait()

func get_hero_state(hero_id: String) -> Dictionary:
	ensure_party_initialized()
	if (not menu_inspect_hero.is_empty() and menu_inspect_hero == hero_id) or (menu_inspect_hero.is_empty() and selected_hero == hero_id):
		return _capture_global_hero_state(null)
	return party_data.get(hero_id, create_default_hero_state(hero_id, true))

func compute_hero_derived_stats(hero_id: String) -> Dictionary:
	var state := get_hero_state(hero_id)
	var cls: String = state.get("current_class", HERO_DEFAULT_CLASS.get(hero_id, "fighter"))
	var fallback := {"str": 5, "agi": 5, "vit": 5, "int": 5, "dex": 5, "luk": 5}
	var base_stats: Dictionary = CLASS_BASE_STATS.get(cls, fallback)
	var bonuses := {
		"str": 0, "vit": 0, "int": 0, "luk": 0, "agi": 0, "dex": 0,
		"p_atk": 0, "m_atk": 0, "p_def": 0, "m_def": 0,
		"hit": 0, "flee": 0, "critical": 0, "aspd": 0,
		"max_hp": 0, "max_mp": 0
	}
	var item_db := get_node_or_null("/root/ItemDB")
	var eq: Dictionary = state.get("equipment", {})
	if item_db:
		for slot in eq.keys():
			var item_id: String = str(eq[slot])
			if not item_id.is_empty():
				var data: Dictionary = item_db.get_item(item_id)
				bonuses["str"] += data.get("bonus_str", 0)
				bonuses["vit"] += data.get("bonus_vit", 0)
				bonuses["int"] += data.get("bonus_int", 0)
				bonuses["luk"] += data.get("bonus_luk", 0)
				bonuses["agi"] += data.get("bonus_agi", 0)
				bonuses["dex"] += data.get("bonus_dex", 0)
				bonuses["p_atk"] += data.get("bonus_p_atk", 0)
				bonuses["m_atk"] += data.get("bonus_m_atk", 0)
				bonuses["p_def"] += data.get("bonus_p_def", 0)
				bonuses["m_def"] += data.get("bonus_m_def", 0)
				bonuses["hit"] += data.get("bonus_hit", 0)
				bonuses["flee"] += data.get("bonus_flee", 0)
				bonuses["critical"] += data.get("bonus_critical", 0)
				bonuses["aspd"] += data.get("bonus_aspd", 0)
				bonuses["max_hp"] += data.get("bonus_max_hp", 0)
				bonuses["max_mp"] += data.get("bonus_max_mp", 0)

	var t_str: int = int(base_stats["str"]) + int(state.get("perm_stat_str", 0)) + bonuses["str"]
	var t_vit: int = int(base_stats["vit"]) + int(state.get("perm_stat_vit", 0)) + bonuses["vit"]
	var t_int: int = int(base_stats["int"]) + int(state.get("perm_stat_int", 0)) + bonuses["int"]
	var t_luk: int = int(base_stats["luk"]) + int(state.get("perm_stat_luk", 0)) + bonuses["luk"]
	var t_agi: int = int(base_stats["agi"]) + int(state.get("perm_stat_agi", 0)) + bonuses["agi"]
	var t_dex: int = int(base_stats["dex"]) + int(state.get("perm_stat_dex", 0)) + bonuses["dex"]

	var skills: Dictionary = state.get("unlocked_skills", {})
	var skill_db := get_node_or_null("/root/SkillDB")
	var wp_level: int = int(skills.get("weapon_mastery", 0)) if cls == "fighter" else 0
	var wp_bonus: int = int(skill_db.get_skill_val("weapon_mastery", "damages", wp_level)) if wp_level > 0 and skill_db else 0
	var vit_level: int = int(skills.get("vitality_mastery", 0)) if cls == "fighter" else 0
	var vit_bonus: int = int(skill_db.get_skill_val("vitality_mastery", "damages", vit_level)) if vit_level > 0 and skill_db else 0
	var el_lvl: int = int(skills.get("elemental_mastery", 0)) if cls == "apprentice" else 0
	var el_mp_bonus: int = int(skill_db.get_skill_val("elemental_mastery", "mp_costs", el_lvl)) if el_lvl > 0 and skill_db else 0

	var w_type := "None"
	var main_w: String = str(eq.get("main_weapon", ""))
	if item_db and not main_w.is_empty():
		var w_data: Dictionary = item_db.get_item(main_w)
		if not w_data.is_empty():
			w_type = str(w_data.get("weapon_type", "None"))
	var attack_stat := t_dex if w_type in ["long_bow", "crossbow"] else t_str
	return {
		"max_health": 50 + (t_vit * 10) + bonuses["max_hp"],
		"max_mana": 20 + (t_int * 5) + bonuses["max_mp"] + el_mp_bonus,
		"max_energy": 50.0 + (t_str * 10.0),
		"physical_defense": t_vit + bonuses["p_def"] + vit_bonus,
		"magic_defense": int(t_vit / 2.0 + t_int / 2.0) + bonuses["m_def"] + vit_bonus,
		"physical_attack": 10 + (attack_stat * 2) + bonuses["p_atk"] + wp_bonus,
		"magic_attack": 10 + (t_int * 2) + bonuses["m_atk"],
		"attack_speed_multiplier": 1.0 + (t_agi * 0.05) + (bonuses.get("aspd", 0) * 0.01),
		"critical_chance": clampf(t_luk * 1.0 + bonuses.get("critical", 0), 0.0, 100.0),
		"weapon_type": w_type,
		"current_class": cls,
		"level": int(state.get("level", 1)),
	}

func grant_partner_exp(amount: int) -> void:
	if amount <= 0:
		return
	ensure_party_initialized()
	var partner_id := get_follower_hero()
	if not party_data.has(partner_id):
		return
	var pstate: Dictionary = party_data[partner_id]
	pstate["current_exp"] = int(pstate.get("current_exp", 0)) + amount
	while int(pstate["current_exp"]) >= int(pstate.get("max_exp", 10)):
		pstate["current_exp"] = int(pstate["current_exp"]) - int(pstate["max_exp"])
		pstate["level"] = int(pstate.get("level", 1)) + 1
		pstate["max_exp"] = int(int(pstate["max_exp"]) * 1.5)
		pstate["stat_points"] = int(pstate.get("stat_points", 0)) + 1
	var cls: String = str(pstate.get("current_class", HERO_DEFAULT_CLASS.get(partner_id, "fighter")))
	var c_exp: Dictionary = pstate.get("class_exp", {})
	var c_max: Dictionary = pstate.get("class_max_exp", {})
	var c_lvl: Dictionary = pstate.get("class_levels", {})
	var c_sp: Dictionary = pstate.get("class_skill_points", {})
	c_exp[cls] = int(c_exp.get(cls, 0)) + amount
	while int(c_exp[cls]) >= int(c_max.get(cls, 10)):
		c_exp[cls] = int(c_exp[cls]) - int(c_max.get(cls, 10))
		c_lvl[cls] = int(c_lvl.get(cls, 1)) + 1
		c_max[cls] = int(int(c_max.get(cls, 10)) * 1.5)
		c_sp[cls] = int(c_sp.get(cls, 0)) + 1
	party_data[partner_id] = pstate
	for ally in get_tree().get_nodes_in_group("Ally"):
		if ally.has_method("sync_stats_from_party"):
			ally.sync_stats_from_party()

func start_hero_new_game(hero_id: String) -> void:
	var chosen := hero_id if hero_id in HERO_DEFAULT_CLASS else "cassian"
	start_new_game()
	inventory.clear()
	quick_items = ["", "", "", ""]
	for i in STARTER_POTIONS.size():
		var item_id: String = STARTER_POTIONS[i]
		inventory[item_id] = 5
		quick_items[i] = item_id
	inventory["practice_sword"] = 1
	inventory["practice_long_bow"] = 1
	for id in HERO_ORDER:
		party_data[id] = create_default_hero_state(id, true)
	load_hero_from_party(chosen)
	dungeon_intro_completed = true
	town_intro_pending = true

func load_selected_checkpoint() -> Error:
	var checkpoint := CharacterSave.read_checkpoint(character_save_path, self)
	if checkpoint.error != OK:
		return checkpoint.error
	CharacterSave.apply_checkpoint(checkpoint.document.character, self, checkpoint.document.get("party", {}))
	loaded_checkpoint = checkpoint.document.get("checkpoint", CharacterSave.CHECKPOINT_GATE)
	town_intro_pending = false
	dungeon_checkpoint_checked = true
	return OK

func give_dungeon_starter_kit(character_class: String) -> void:
	equipment["main_weapon"] = STARTER_WEAPONS[character_class]
	for i in STARTER_POTIONS.size():
		var item_id: String = STARTER_POTIONS[i]
		inventory[item_id] = 5
		quick_items[i] = item_id
	dungeon_intro_completed = true

func equip_class_starter(character_class: String, allow_unowned := false) -> bool:
	var weapon: String = STARTER_WEAPONS.get(character_class, "")
	if weapon.is_empty() or not equipment["main_weapon"].is_empty():
		return false
	var owned: int = inventory.get(weapon, 0)
	if owned <= 0 and not allow_unowned:
		return false
	if owned > 1:
		inventory[weapon] = owned - 1
	elif owned == 1:
		inventory.erase(weapon)
	equipment["main_weapon"] = weapon
	if weapon in ["practice_long_bow", "practice_staff"] and not equipment.get("secondary_weapon", "").is_empty():
		var sec_id: String = equipment["secondary_weapon"]
		inventory[sec_id] = inventory.get(sec_id, 0) + 1
		equipment["secondary_weapon"] = ""
	return true

func start_town_game() -> void:
	start_new_game()
	give_town_starter_kit()

func give_town_starter_kit() -> void:
	inventory.clear()
	give_dungeon_starter_kit(current_class)
	for character_class in STARTER_WEAPONS:
		if character_class != current_class:
			inventory[STARTER_WEAPONS[character_class]] = 1

func restore_resources(player: CharacterBody3D) -> void:
	player.current_health = player.max_health
	player.current_mana = player.max_mana
	player.current_energy = player.max_energy
	current_health = player.current_health
	current_mana = player.current_mana
	current_energy = player.current_energy
	player.health_changed.emit(player.current_health, player.max_health)
	player.mana_changed.emit(player.current_mana, player.max_mana)
	player.energy_changed.emit(player.current_energy, player.max_energy)
	if player.is_inside_tree():
		for ally in player.get_tree().get_nodes_in_group("Ally"):
			if ally.has_method("restore_full"):
				ally.restore_full()

func load_dungeon_checkpoint() -> String:
	if dungeon_checkpoint_checked:
		return ""
	dungeon_checkpoint_checked = true
	var checkpoint := CharacterSave.read_checkpoint(character_save_path, self)
	match checkpoint.error:
		OK:
			CharacterSave.apply_checkpoint(checkpoint.document.character, self, checkpoint.document.get("party", {}))
			if checkpoint.get("recovered", false):
				return "Save utama tidak bisa dibaca. Progres dari cadangan dimuat."
			return "Progres karakter dimuat."
		ERR_FILE_NOT_FOUND:
			return ""
		ERR_FILE_UNRECOGNIZED:
			return "Versi Save Game belum didukung. File save dipertahankan."
		_:
			return "Save Game tidak bisa dibaca. Memulai karakter baru."

func save_dungeon_checkpoint(player: Node) -> Error:
	return CharacterSave.save_checkpoint(character_save_path, self, player)

func _debug_setup_apprentice():
	# === DEBUG: Apprentice Level 40 ===
	level = 40
	current_exp = 0
	max_exp = 9999
	
	# Set class to Apprentice level 40
	current_class = "apprentice"
	class_levels["apprentice"] = 40
	class_exp["apprentice"] = 0
	class_max_exp["apprentice"] = 9999
	class_skill_points["apprentice"] = 0
	
	# Unlock ALL apprentice skills at their actual max level (only the ones in the skill tree)
	unlocked_skills = {
		"heal": 10,
		"spell_mastery": 10,
		"elemental_mastery": 10,
		"aqua_blast": 5,
		"fire_bolt": 5,
		"sonic_boom": 5,
		"seismic_fissure": 1,
		"holy_veil": 1,
		"hex": 10,
		"soul_drain": 1,
	}
	
	# Assign apprentice skills to quick slots (8 slots)
	quick_skills = [
		"heal",
		"aqua_blast",
		"fire_bolt",
		"sonic_boom",
		"seismic_fissure",
		"holy_veil",
		"hex",
		"soul_drain",
	]

func _debug_setup_fighter():
	# === DEBUG: Fighter Level 40 ===
	level = 40
	current_exp = 0
	max_exp = 9999
	
	# Set class to Fighter level 40
	current_class = "fighter"
	class_levels["fighter"] = 40
	class_exp["fighter"] = 0
	class_max_exp["fighter"] = 9999
	class_skill_points["fighter"] = 0
	
	# Unlock ALL fighter skills at their actual max level
	unlocked_skills = {
		"dash": 1,           # max_level = 1 (default)
		"heavy": 1,          # max_level = 1 (default)
		"weapon_mastery": 10,
		"vitality_mastery": 10,
		"cyclone_sweep": 5,
		"fatal_blow": 10,
		"impact_wave": 5,
		"fatal_smash": 1,    # max_level = 1 (default)
		"endure": 10,
		"provoke": 5,
		"implosion": 1,      # max_level = 1 (default)
	}
	
	# Assign fighter skills to quick slots (8 slots)
	quick_skills = [
		"cyclone_sweep",
		"fatal_blow",
		"impact_wave",
		"fatal_smash",
		"endure",
		"provoke",
		"implosion",
		"",
	]

func _debug_setup_scout():
	# === DEBUG: Scout Level 40 ===
	level = 40
	current_exp = 0
	max_exp = 9999
	
	# Set class to Scout level 40
	current_class = "scout"
	class_levels["scout"] = 40
	class_exp["scout"] = 0
	class_max_exp["scout"] = 9999
	class_skill_points["scout"] = 0
	
	# Unlock ALL scout skills at their actual max level
	unlocked_skills = {
		"dodge": 1,
		"evasion_mastery": 10,
		"agility_mastery": 10,
		"hunters_mark": 5,
		"falcon_dive": 5,
		"arrow_rain": 5,
		"haste": 5,
		"mirage_strike": 5,
		"poison_weapon": 5,
		"shadow_walk": 5,
		"thief": 1,
		"phantom_strike": 5,
		"phantom_flurry": 1,
	}
	
	# Assign scout skills to quick slots (8 slots)
	quick_skills = [
		"falcon_dive",
		"arrow_rain",
		"hunters_mark",
		"phantom_strike",
		"shadow_walk",
		"mirage_strike",
		"poison_weapon",
		"haste",
	]

func _process(delta):
	# Farming
	for plot_id in farm_plots.keys():
		var data = farm_plots[plot_id]
		# State.PLANTED is 1
		if data["state"] == 1:
			if data["watered_time_left"] > 0:
				data["watered_time_left"] -= delta
				data["growth_time"] += delta
				if data["growth_time"] >= data["max_growth_time"]:
					data["state"] = 2 # State.READY
					data["watered_time_left"] = 0
					
	# Crafting
	if is_crafting:
		craft_timer += delta
		if craft_timer >= craft_duration:
			_finish_crafting()

func _finish_crafting():
	is_crafting = false
	
	var item_name = craft_recipe_id.capitalize()
	var item_db = get_node_or_null("/root/ItemDB")
	if item_db:
		var db_data = item_db.get_item(craft_recipe_id)
		if db_data.has("name"): item_name = db_data["name"]
	
	if not inventory.has(craft_recipe_id):
		inventory[craft_recipe_id] = 0
	inventory[craft_recipe_id] += 1
	
	# Try to notify player
	var current_scene = get_tree().current_scene
	if current_scene:
		var player = current_scene.get_node_or_null("Player")
		if player and player.has_method("spawn_floating_text"):
			player.spawn_floating_text("+1 " + item_name + " (Crafted)", Color(0.2, 1.0, 0.2))

func _setup_inputs():
	var inputs = {
		"move_up": KEY_W,
		"move_down": KEY_S,
		"move_left": KEY_A,
		"move_right": KEY_D,
		"run": KEY_SHIFT,
		"jump": KEY_SPACE,
		"interact": KEY_Q,
		"switch_character": KEY_TAB,
		"open_menu": KEY_C,
		"open_inventory": KEY_B,
		"open_skill_menu": KEY_K,
		"open_crafting": KEY_J,
		"open_customization": KEY_P,
		"skill_1": KEY_1,
		"skill_2": KEY_2,
		"skill_3": KEY_3,
		"skill_4": KEY_4,
		"skill_5": KEY_5,
		"skill_6": KEY_6,
		"skill_7": KEY_7,
		"skill_8": KEY_8,
		"item_1": KEY_9,
		"item_2": KEY_0,
		"item_3": KEY_MINUS,
		"item_4": KEY_EQUAL
	}
	
	for action in inputs.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev = InputEventKey.new()
		ev.physical_keycode = inputs[action]
		InputMap.action_add_event(action, ev)
		
	# Mouse inputs
	if not InputMap.has_action("basic_attack"):
		InputMap.add_action("basic_attack")
		var ev_left = InputEventMouseButton.new()
		ev_left.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("basic_attack", ev_left)
		
	if not InputMap.has_action("charge_attack"):
		InputMap.add_action("charge_attack")
		var ev_right = InputEventMouseButton.new()
		ev_right.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("charge_attack", ev_right)

	if not InputMap.has_action("toggle_target_lock"):
		InputMap.add_action("toggle_target_lock")
	if InputMap.action_get_events("toggle_target_lock").is_empty():
		var ev_middle = InputEventMouseButton.new()
		ev_middle.button_index = MOUSE_BUTTON_MIDDLE
		InputMap.action_add_event("toggle_target_lock", ev_middle)

func reset_dungeon_run():
	# Dipanggil setiap kali mati
	# Koin, level, exp, dan perm_stats TIDAK direset!
	pass

var ELEMENT_MULTIPLIERS: Dictionary = {}

func get_element_multiplier(atk_elements: Array, def_element: String) -> float:
	if atk_elements.is_empty():
		atk_elements = ["netral"]
		
	var best_multiplier = 0.0
	var found_any = false
	
	for atk in atk_elements:
		if atk == "netral" or atk == "":
			if 1.0 > best_multiplier: best_multiplier = 1.0
			found_any = true
			continue
			
		if ELEMENT_MULTIPLIERS.has(atk):
			if ELEMENT_MULTIPLIERS[atk].has(def_element):
				var m = ELEMENT_MULTIPLIERS[atk][def_element]
				if m > best_multiplier: best_multiplier = m
				found_any = true
			else:
				# Neutral interaction
				if 1.0 > best_multiplier: best_multiplier = 1.0
				found_any = true
				
	if not found_any:
		return 1.0
		
	return best_multiplier

func flash_red_3d(node: Node3D):
	if not is_instance_valid(node): return
	var meshes = node.find_children("*", "MeshInstance3D", true, false)
	var red_mat = StandardMaterial3D.new()
	red_mat.albedo_color = Color(1, 0, 0)
	red_mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	red_mat.blend_mode = StandardMaterial3D.BLEND_MODE_ADD
	for m in meshes:
		if is_instance_valid(m) and m.material_overlay == null:
			m.material_overlay = red_mat
	
	await node.get_tree().create_timer(0.15).timeout
	
	if is_instance_valid(node):
		for m in meshes:
			if is_instance_valid(m) and m.material_overlay == red_mat:
				m.material_overlay = null

func spawn_hit_spark(global_pos: Vector3, parent_scene: Node):
	if not is_instance_valid(parent_scene): return
	var p = GPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 15
	p.lifetime = 0.25
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.8, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.0)
	mat.emission_energy_multiplier = 3.0
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.08, 0.08, 0.08)
	mesh.material = mat
	p.draw_pass_1 = mesh
	
	var process_mat = ParticleProcessMaterial.new()
	process_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process_mat.emission_sphere_radius = 0.2
	process_mat.direction = Vector3(0, 1, 0)
	process_mat.spread = 180.0
	process_mat.initial_velocity_min = 4.0
	process_mat.initial_velocity_max = 8.0
	process_mat.gravity = Vector3(0, -8, 0)
	p.process_material = process_mat
	
	parent_scene.add_child(p)
	p.global_position = global_pos
	p.emitting = true
	
	parent_scene.get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(p): p.queue_free())
