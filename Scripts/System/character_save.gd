extends RefCounted

const PATH := "user://character_save.json"
const VERSION := 1
const CHECKPOINT_GATE := "gate"
const CHECKPOINT_REST := "rest_room"
const CHECKPOINT_TOWN := "town"
const Maps := preload("res://Scripts/World/map_transfer.gd")
const CLASSES := ["fighter", "apprentice", "scout"]
const HEROES := ["cassian", "hector"]
const COUNTER_MINIMUMS := {
	"coins": 0, "level": 1, "current_exp": 0, "max_exp": 1, "stat_points": 0,
	"perm_stat_str": 0, "perm_stat_vit": 0, "perm_stat_int": 0,
	"perm_stat_luk": 0, "perm_stat_agi": 0, "perm_stat_dex": 0,
}
const CLASS_COUNTER_MINIMUMS := {
	"class_levels": 1, "class_exp": 0, "class_max_exp": 1, "class_skill_points": 0,
}
const RESOURCES := ["current_health", "current_mana", "current_energy"]
const STRING_LISTS := {"quick_items": 4, "quick_skills": 8, "unlocked_recipes": -1}
const OTHER_FIELDS := ["current_class", "inventory", "equipment", "customization", "unlocked_skills"]
const MAX_JSON_INTEGER := 9007199254740991.0


static func read_checkpoint(path: String, globals: Node) -> Dictionary:
	var primary := _read(path, globals)
	if primary.error in [OK, ERR_FILE_UNRECOGNIZED]:
		return primary

	var backup := _read(path + ".bak", globals)
	if backup.error == OK:
		backup.recovered = true
		return backup
	if backup.error == ERR_FILE_UNRECOGNIZED or primary.error == ERR_FILE_NOT_FOUND:
		return backup
	return primary


static func save_checkpoint(path: String, globals: Node, player: Node) -> Error:
	if not globals.dungeon_intro_completed or not is_instance_valid(player) or player.is_dead:
		return ERR_INVALID_DATA

	var state := {}
	for field in COUNTER_MINIMUMS.keys() + CLASS_COUNTER_MINIMUMS.keys() + STRING_LISTS.keys() + OTHER_FIELDS:
		state[field] = globals.get(field)
	state["selected_hero"] = globals.selected_hero if globals.get("selected_hero") in HEROES else "cassian"
	for field in RESOURCES:
		state[field] = player.get(field)
	if not _validate(state, globals):
		return ERR_INVALID_DATA

	if globals.has_method("sync_active_to_party"):
		globals.sync_active_to_party(player)
	if player.is_inside_tree() and globals.has_method("sync_follower_resources_to_party"):
		for ally in player.get_tree().get_nodes_in_group("Ally"):
			globals.sync_follower_resources_to_party(ally)
	var party_payload: Dictionary = globals.party_data.duplicate(true) if globals.get("party_data") is Dictionary else {}

	var primary := _read(path, globals)
	var backup_path := path + ".bak"
	if _read(backup_path, globals).error == ERR_FILE_UNRECOGNIZED:
		return ERR_FILE_UNRECOGNIZED
	match primary.error:
		OK:
			var backup_error := _replace_file(backup_path, JSON.stringify(primary.document, "", true, true))
			if backup_error != OK:
				return backup_error
		ERR_FILE_NOT_FOUND, ERR_FILE_CORRUPT:
			# Keep the last usable backup while replacing a missing or corrupt primary.
			pass
		_:
			return primary.error
	var checkpoint := CHECKPOINT_GATE
	if player.is_inside_tree() and player.get_tree().current_scene:
		match player.get_tree().current_scene.scene_file_path:
			Maps.REST_ROOM: checkpoint = CHECKPOINT_REST
			Maps.TOWN: checkpoint = CHECKPOINT_TOWN
	return _replace_file(path, JSON.stringify({"version": VERSION, "character": state, "party": party_payload, "checkpoint": checkpoint}, "", true, true))


static func _read(path: String, globals: Node) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": FileAccess.get_open_error()}

	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or not json.data is Dictionary:
		return {"error": ERR_FILE_CORRUPT}
	var document: Dictionary = json.data
	var version: Variant = document.get("version")
	if not _is_counter(version, 1):
		return {"error": ERR_FILE_CORRUPT}
	if version != VERSION:
		return {"error": ERR_FILE_UNRECOGNIZED}

	var checkpoint: Variant = document.get("checkpoint", CHECKPOINT_GATE)
	if not checkpoint is String or checkpoint not in [CHECKPOINT_GATE, CHECKPOINT_REST, CHECKPOINT_TOWN]:
		return {"error": ERR_FILE_CORRUPT}
	var state: Variant = document.get("character")
	if not state is Dictionary or not _validate(state, globals):
		return {"error": ERR_FILE_CORRUPT}
	var party: Variant = document.get("party")
	if party != null:
		if not party is Dictionary:
			return {"error": ERR_FILE_CORRUPT}
		for hero_key in party.keys():
			if not hero_key in HEROES or not party[hero_key] is Dictionary:
				return {"error": ERR_FILE_CORRUPT}
	return {"error": OK, "document": document}


static func _validate(state: Dictionary, globals: Node) -> bool:
	if not state.get("current_class") in CLASSES:
		return false
	if state.has("selected_hero") and not state.get("selected_hero") in HEROES:
		return false
	for field in COUNTER_MINIMUMS:
		if not _is_counter(state.get(field), COUNTER_MINIMUMS[field]):
			return false
	if state.current_exp >= state.max_exp:
		return false
	for field in CLASS_COUNTER_MINIMUMS:
		if not _has_counters(state.get(field), CLASS_COUNTER_MINIMUMS[field], CLASSES):
			return false
	for character_class in CLASSES:
		if state.class_exp[character_class] >= state.class_max_exp[character_class]:
			return false
	for field in ["inventory", "unlocked_skills", "customization"]:
		var required: Array = globals.customization.keys() if field == "customization" else []
		if not _has_counters(state.get(field), 0, required):
			return false

	var equipment: Variant = state.get("equipment")
	if not equipment is Dictionary or equipment.size() != globals.equipment.size():
		return false
	for slot in globals.equipment:
		if not equipment.get(slot) is String:
			return false
	for field in STRING_LISTS:
		var values: Variant = state.get(field)
		if not values is Array or (STRING_LISTS[field] >= 0 and values.size() != STRING_LISTS[field]):
			return false
		for value in values:
			if not value is String:
				return false
	var energy: Variant = state.get("current_energy")
	return _is_counter(state.get("current_health"), 1) and _is_counter(state.get("current_mana"), 0) \
		and (energy is float or energy is int) and is_finite(energy) and energy >= 0.0


static func apply_checkpoint(state: Dictionary, globals: Node, party: Dictionary = {}) -> void:
	for field in COUNTER_MINIMUMS:
		globals.set(field, int(state[field]))
	for field in CLASS_COUNTER_MINIMUMS.keys() + ["inventory", "unlocked_skills", "customization"]:
		var counters: Dictionary = state[field]
		for key in counters:
			counters[key] = int(counters[key])
		globals.set(field, counters)
	for field in STRING_LISTS.keys() + RESOURCES + ["current_class", "equipment"]:
		globals.set(field, state[field])
	globals.selected_hero = state.get("selected_hero", "cassian")
	globals.dungeon_intro_completed = true
	if globals.get("party_data") is Dictionary:
		globals.party_data.clear()
		for hero_key in HEROES:
			if party.has(hero_key) and party[hero_key] is Dictionary:
				globals.party_data[hero_key] = _normalize_party_hero(party[hero_key], hero_key, globals)
		if globals.has_method("ensure_party_initialized"):
			globals.ensure_party_initialized()
		globals.party_data[globals.selected_hero] = globals._capture_global_hero_state(null)


static func _normalize_party_hero(raw: Dictionary, hero_key: String, globals: Node) -> Dictionary:
	var base: Dictionary = globals.create_default_hero_state(hero_key, true) if globals.has_method("create_default_hero_state") else {}
	for key in raw.keys():
		if key in ["inventory", "quick_items"]:
			continue
		var val = raw[key]
		if key in ["level", "current_exp", "max_exp", "stat_points", "perm_stat_str", "perm_stat_vit", "perm_stat_int", "perm_stat_luk", "perm_stat_agi", "perm_stat_dex"]:
			base[key] = int(val)
		elif key in ["class_levels", "class_exp", "class_max_exp", "class_skill_points", "unlocked_skills", "customization"] and val is Dictionary:
			var fixed := {}
			for k in val:
				fixed[k] = int(val[k])
			base[key] = fixed
		elif val is Dictionary or val is Array:
			base[key] = val.duplicate(true)
		else:
			base[key] = val
	return base


static func _has_counters(value: Variant, minimum: int, required: Array) -> bool:
	if not value is Dictionary or not value.has_all(required):
		return false
	for key in value:
		if not key is String or key.is_empty() or not _is_counter(value[key], minimum):
			return false
	return true


static func _is_counter(value: Variant, minimum: int) -> bool:
	return (value is int or value is float) and value >= minimum and value <= MAX_JSON_INTEGER and floor(value) == value


static func _replace_file(path: String, contents: String) -> Error:
	var destination := ProjectSettings.globalize_path(path)
	var temporary := "%s.%d.%d.tmp" % [destination, OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()

	var written := file.store_string(contents)
	file.flush()
	var error := file.get_error()
	file.close()
	if written and error == OK:
		error = DirAccess.rename_absolute(temporary, destination)
	elif error == OK:
		error = ERR_FILE_CANT_WRITE
	if error != OK:
		DirAccess.remove_absolute(temporary)
	return error
