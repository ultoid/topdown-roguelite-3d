extends Sprite2D
class_name ItemData

@export var item_name: String = ""
@export_multiline var description: String = ""
@export_enum("material", "consumable", "equipment", "upgrade_item", "key_item") var type: String = "consumable"
@export_enum("common", "rare", "epic", "legendary", "mythic") var rarity: String = "common"
@export var price: int = 0

@export_group("RPG Maker Data")
@export var item_type: String = "regular"
@export var scope: String = "one_ally"
@export var occasion: String = "always"
@export var consumable: bool = true
@export var speed: int = 0
@export var success_rate: float = 100.0
@export var repeats: int = 1
@export var hit_type: String = "certain"
@export var damage_type: String = "none"
@export var damage_formula: String = ""
@export var damage_element: String = "netral"
@export var variance: int = 20
@export var critical_enabled: bool = false
@export var effects: Array[Dictionary] = []
@export var traits: Array[Dictionary] = []
@export_multiline var note: String = ""

@export_group("Consumable Effect")
@export_enum("None", "heal_hp", "heal_mp", "heal_ep", "unlock_recipe") var effect_type: String = "None"
@export var effect_amount: int = 0
@export var recipe_id: String = ""

@export_group("Equipment Stats")
@export_enum("None", "main_weapon", "secondary_weapon", "helm", "armor", "boots", "accessory", "artifact") var equipment_slot: String = "None"
@export_enum("None", "long_sword", "sword", "gloves", "lance", "staff", "rune", "long_bow", "crossbow", "dagger") var weapon_type: String = "None"
@export_file("*.tscn") var weapon_scene_path: String = ""
@export var bonus_p_atk: int = 0
@export var bonus_m_atk: int = 0
@export var bonus_p_def: int = 0
@export var bonus_m_def: int = 0
@export var bonus_str: int = 0
@export var bonus_agi: int = 0
@export var bonus_vit: int = 0
@export var bonus_int: int = 0
@export var bonus_dex: int = 0
@export var bonus_luk: int = 0
@export var bonus_hit: int = 0
@export var bonus_flee: int = 0
@export var bonus_critical: int = 0
@export var bonus_aspd: int = 0
@export var bonus_max_hp: int = 0
@export var bonus_max_mp: int = 0

@export_group("Elemental Attributes")
@export var weapon_element: String = "netral"
@export var defense_element: String = "netral"

@export_group("Elemental Resistances (%)")
@export var resist_api: float = 0.0
@export var resist_air: float = 0.0
@export var resist_tanah: float = 0.0
@export var resist_udara: float = 0.0
@export var resist_listrik: float = 0.0
@export var resist_es: float = 0.0
@export var resist_besi: float = 0.0
@export var resist_suara: float = 0.0
@export var resist_cahaya: float = 0.0
@export var resist_kegelapan: float = 0.0

@export_group("Elemental Damage Bonus (%)")
@export var bonus_dmg_api: float = 0.0
@export var bonus_dmg_air: float = 0.0
@export var bonus_dmg_tanah: float = 0.0
@export var bonus_dmg_udara: float = 0.0
@export var bonus_dmg_listrik: float = 0.0
@export var bonus_dmg_es: float = 0.0
@export var bonus_dmg_besi: float = 0.0
@export var bonus_dmg_suara: float = 0.0
@export var bonus_dmg_cahaya: float = 0.0
@export var bonus_dmg_kegelapan: float = 0.0

@export_group("Crafting Recipe")
@export var is_craftable: bool = false
@export var craft_time: float = 2.0
@export var req_mat_1: String = ""
@export var req_amount_1: int = 0
@export var req_mat_2: String = ""
@export var req_amount_2: int = 0
@export var req_mat_3: String = ""
@export var req_amount_3: int = 0
