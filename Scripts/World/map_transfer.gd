extends RefCounted

const TITLE := "res://Scenes/UI/title_screen.tscn"
const CHARACTER_SELECT := "res://Scenes/UI/character_select.tscn"
const TOWN := "res://Scenes/Maps/SmallTown/small_town.tscn"
const DUNGEON := "res://Scenes/Maps/MinotaurDungeon/horde_dungeon.tscn"
const REST_ROOM := "res://Scenes/Maps/MinotaurDungeon/dungeon_rest_room.tscn"

const AVALERION_ARX_LUCIS := "res://Scenes/Maps/Avalerion/arx_lucis_hub.tscn"
const AVALERION_QUADRANT_SOUTH := "res://Scenes/Maps/Avalerion/quadrant_south.tscn"
const AVALERION_QUADRANT_EAST := "res://Scenes/Maps/Avalerion/quadrant_east.tscn"
const AVALERION_QUADRANT_NORTH := "res://Scenes/Maps/Avalerion/quadrant_north.tscn"
const AVALERION_QUADRANT_WEST := "res://Scenes/Maps/Avalerion/quadrant_west.tscn"
const AVALERION_BASTION_PETRA := "res://Scenes/Maps/Avalerion/bastion_petra.tscn"
const AVALERION_BASTION_VENTUS := "res://Scenes/Maps/Avalerion/bastion_ventus.tscn"
const AVALERION_BASTION_FLAMMA := "res://Scenes/Maps/Avalerion/bastion_flamma.tscn"
const AVALERION_BASTION_MARIS := "res://Scenes/Maps/Avalerion/bastion_maris.tscn"

const AVALERION_INT_ATRIUM := "res://Scenes/Maps/Avalerion/Interiors/atrium_lucis.tscn"
const AVALERION_INT_COUNCIL := "res://Scenes/Maps/Avalerion/Interiors/council_chamber.tscn"
const AVALERION_INT_TURRIS := "res://Scenes/Maps/Avalerion/Interiors/turris_lucis_interior.tscn"
const AVALERION_INT_COURTYARD := "res://Scenes/Maps/Avalerion/Interiors/inner_sanctum_courtyard.tscn"
const AVALERION_INT_PRISON := "res://Scenes/Maps/Avalerion/Interiors/arx_prison.tscn"
const AVALERION_INT_WISMA := "res://Scenes/Maps/Avalerion/Interiors/wisma_diplomasi.tscn"
const AVALERION_INT_REFECTORIUM := "res://Scenes/Maps/Avalerion/Interiors/refectorium.tscn"
const AVALERION_INT_ARCANUM := "res://Scenes/Maps/Avalerion/Interiors/arcanum_sanctum_hall.tscn"
const AVALERION_INT_LIBRARY := "res://Scenes/Maps/Avalerion/Interiors/perpustakaan_kristal.tscn"
const AVALERION_INT_LEGIO := "res://Scenes/Maps/Avalerion/Interiors/legio_aegis_hq.tscn"
const AVALERION_INT_FORGE := "res://Scenes/Maps/Avalerion/Interiors/balai_tempa_suci.tscn"
const AVALERION_INT_SHIPYARD := "res://Scenes/Maps/Avalerion/Interiors/galangan_kapal.tscn"

static func go(tree: SceneTree, destination: String) -> Error:
	var result := tree.change_scene_to_file(destination)
	if result == OK:
		tree.paused = false
	return result

static func go_to_spawn(tree: SceneTree, destination: String, spawn_id: String = "", lock_flag: String = "") -> Error:
	var global_node := tree.root.get_node_or_null("Global")
	if not lock_flag.is_empty() and global_node and global_node.has_method("get_avalerion_flag"):
		if not global_node.get_avalerion_flag(lock_flag):
			return ERR_UNAUTHORIZED
	if not ResourceLoader.exists(destination):
		return ERR_FILE_NOT_FOUND
	if global_node:
		global_node.pending_spawn_id = spawn_id
	return go(tree, destination)

static func enter_dungeon(tree: SceneTree) -> Error:
	var scene := load(DUNGEON) as PackedScene
	if scene == null:
		return ERR_CANT_OPEN
	var dungeon := scene.instantiate()
	dungeon.play_guard_entrance = true
	var result := tree.change_scene_to_node(dungeon)
	if result == OK:
		tree.paused = false
	else:
		dungeon.free()
	return result
