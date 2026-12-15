@tool
extends Resource

@export var class_base_stats: Dictionary = {
	"fighter": {"str": 9, "agi": 3, "vit": 6, "int": 1, "dex": 1, "luk": 5},
	"apprentice": {"str": 1, "agi": 2, "vit": 2, "int": 9, "dex": 6, "luk": 5},
	"scout": {"str": 4, "agi": 8, "vit": 2, "int": 1, "dex": 5, "luk": 5}
}

@export var element_multipliers: Dictionary = {
	"api": {"api": 0.5, "air": 0.5, "tanah": 2.0, "es": 2.0, "besi": 2.0},
	"air": {"api": 2.0, "air": 0.5, "tanah": 0.5},
	"tanah": {"api": 0.5, "tanah": 0.5, "udara": 2.0, "listrik": 2.0},
	"udara": {"air": 2.0, "tanah": 0.0, "udara": 0.5},
	"listrik": {"air": 2.0, "tanah": 0.0, "listrik": 0.5, "es": 0.0, "besi": 2.0},
	"es": {"api": 0.5, "listrik": 2.0, "es": 0.5, "suara": 0.5},
	"besi": {"api": 0.5, "listrik": 0.5, "besi": 0.5, "suara": 2.0},
	"suara": {"es": 2.0, "besi": 0.0, "suara": 0.5},
	"cahaya": {"cahaya": 0.5, "kegelapan": 2.0},
	"kegelapan": {"cahaya": 2.0, "kegelapan": 0.5}
}

@export_group("Class")
@export var class_settings: Dictionary = {
	"fighter": {"name": "Fighter", "exp_curve": [30, 20, 30, 30], "parameter_curves": {}, "learnable_skills": [], "traits": [], "note": ""},
	"apprentice": {"name": "Apprentice", "exp_curve": [30, 20, 30, 30], "parameter_curves": {}, "learnable_skills": [], "traits": [], "note": ""},
	"scout": {"name": "Scout", "exp_curve": [30, 20, 30, 30], "parameter_curves": {}, "learnable_skills": [], "traits": [], "note": ""}
}

@export_group("States")
@export var states: Dictionary = {
	"poison": {"name": "Poison", "restriction": "none", "duration_seconds": 0.0, "traits": [], "note": ""},
	"burn": {"name": "Burn", "restriction": "none", "duration_seconds": 0.0, "traits": [], "note": ""},
	"stun": {"name": "Stun", "restriction": "cannot_move", "duration_seconds": 0.0, "traits": [], "note": ""},
	"freeze": {"name": "Freeze", "restriction": "cannot_move", "duration_seconds": 0.0, "traits": [], "note": ""},
	"sleep": {"name": "Sleep", "restriction": "cannot_move", "duration_seconds": 0.0, "traits": [], "note": ""},
	"silence": {"name": "Silence", "restriction": "cannot_cast", "duration_seconds": 0.0, "traits": [], "note": ""},
	"curse": {"name": "Curse", "restriction": "none", "duration_seconds": 0.0, "traits": [], "note": ""}
}

@export_group("System")
@export var system_settings: Dictionary = {
	"game_title": "Tales of The Dark Time 3D", "currency_unit": "Coin",
	"starting_class": "fighter", "starting_level": 1, "starting_items": {},
	"start_map": "", "start_position": Vector3.ZERO,
	"title_music": "", "battle_music": "", "gameover_music": "",
	"gameover_message": "Game Over"
}

@export_group("Type")
@export var types: Dictionary = {
	"elements": ["netral", "api", "air", "tanah", "udara", "listrik", "es", "besi", "suara", "cahaya", "kegelapan"],
	"skill_types": ["instant", "target_aoe", "passive", "buff"],
	"weapon_types": ["long_sword", "sword", "gloves", "lance", "staff", "rune", "long_bow", "crossbow", "dagger"],
	"armor_types": ["helm", "armor", "boots", "accessory", "artifact"],
	"equipment_types": ["main_weapon", "secondary_weapon", "helm", "armor", "boots", "accessory", "artifact"]
}

@export_group("Terms")
@export var terms: Dictionary = {
	"basic": {"level": "Level", "hp": "HP", "mp": "MP", "energy": "EP", "exp": "EXP"},
	"parameters": {"str": "STR", "agi": "AGI", "vit": "VIT", "int": "INT", "dex": "DEX", "luk": "LUK", "attack": "Attack", "defense": "Defense"},
	"commands": {"attack": "Attack", "skill": "Skill", "item": "Item", "equip": "Equip", "status": "Status", "save": "Save", "game_end": "Quit"},
	"messages": {"level_up": "Level Up!", "obtain_item": "Item obtained", "victory": "Victory", "defeat": "Defeat"}
}
