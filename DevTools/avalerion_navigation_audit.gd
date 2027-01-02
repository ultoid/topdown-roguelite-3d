extends Node

const MapTransfer := preload("res://Scripts/World/map_transfer.gd")

const EXTERIOR_MAPS := {
	"arx_lucis_hub": MapTransfer.AVALERION_ARX_LUCIS,
	"quadrant_south": MapTransfer.AVALERION_QUADRANT_SOUTH,
	"quadrant_east": MapTransfer.AVALERION_QUADRANT_EAST,
	"quadrant_north": MapTransfer.AVALERION_QUADRANT_NORTH,
	"quadrant_west": MapTransfer.AVALERION_QUADRANT_WEST,
	"bastion_petra": MapTransfer.AVALERION_BASTION_PETRA,
	"bastion_ventus": MapTransfer.AVALERION_BASTION_VENTUS,
	"bastion_flamma": MapTransfer.AVALERION_BASTION_FLAMMA,
	"bastion_maris": MapTransfer.AVALERION_BASTION_MARIS,
}

const INTERIOR_MAPS := {
	"atrium_lucis": MapTransfer.AVALERION_INT_ATRIUM,
	"council_chamber": MapTransfer.AVALERION_INT_COUNCIL,
	"turris_lucis_interior": MapTransfer.AVALERION_INT_TURRIS,
	"inner_sanctum_courtyard": MapTransfer.AVALERION_INT_COURTYARD,
	"arx_prison": MapTransfer.AVALERION_INT_PRISON,
	"wisma_diplomasi": MapTransfer.AVALERION_INT_WISMA,
	"refectorium": MapTransfer.AVALERION_INT_REFECTORIUM,
	"arcanum_sanctum_hall": MapTransfer.AVALERION_INT_ARCANUM,
	"perpustakaan_kristal": MapTransfer.AVALERION_INT_LIBRARY,
	"legio_aegis_hq": MapTransfer.AVALERION_INT_LEGIO,
	"balai_tempa_suci": MapTransfer.AVALERION_INT_FORGE,
	"galangan_kapal": MapTransfer.AVALERION_INT_SHIPYARD,
}

const REQUIRED_NODES := [
	"WorldEnvironment",
	"DirectionalLight3D",
	"Geometry/Ground",
	"Geometry/WaterAndCliffs",
	"Geometry/Structures",
	"Landmarks",
	"Portals",
	"Spawns",
	"FutureInteriors",
	"Bounds",
	"Player",
	"Player/Camera3D",
]

# Complete 24-direction exterior portal contract from avalerion_greybox_plan.md Section 3.C
const PORTAL_CONTRACT := [
	["bastion_petra", "to_quadrant_south", "quadrant_south", "from_bastion_petra"],
	["quadrant_south", "to_bastion_petra", "bastion_petra", "from_quadrant_south"],
	["bastion_ventus", "to_quadrant_east", "quadrant_east", "from_bastion_ventus"],
	["quadrant_east", "to_bastion_ventus", "bastion_ventus", "from_quadrant_east"],
	["bastion_flamma", "to_quadrant_north", "quadrant_north", "from_bastion_flamma"],
	["quadrant_north", "to_bastion_flamma", "bastion_flamma", "from_quadrant_north"],
	["bastion_maris", "to_quadrant_west", "quadrant_west", "from_bastion_maris"],
	["quadrant_west", "to_bastion_maris", "bastion_maris", "from_quadrant_west"],
	["quadrant_south", "to_quadrant_east", "quadrant_east", "from_quadrant_south"],
	["quadrant_east", "to_quadrant_south", "quadrant_south", "from_quadrant_east"],
	["quadrant_east", "to_quadrant_north", "quadrant_north", "from_quadrant_east"],
	["quadrant_north", "to_quadrant_east", "quadrant_east", "from_quadrant_north"],
	["quadrant_north", "to_quadrant_west", "quadrant_west", "from_quadrant_north"],
	["quadrant_west", "to_quadrant_north", "quadrant_north", "from_quadrant_west"],
	["quadrant_west", "to_quadrant_south", "quadrant_south", "from_quadrant_west"],
	["quadrant_south", "to_quadrant_west", "quadrant_west", "from_quadrant_south"],
	["quadrant_south", "to_arx_south", "arx_lucis_hub", "from_pons_petra"],
	["arx_lucis_hub", "to_pons_petra", "quadrant_south", "from_arx_south"],
	["quadrant_east", "to_arx_east", "arx_lucis_hub", "from_pons_ventus"],
	["arx_lucis_hub", "to_pons_ventus", "quadrant_east", "from_arx_east"],
	["quadrant_north", "to_arx_north", "arx_lucis_hub", "from_pons_flamma"],
	["arx_lucis_hub", "to_pons_flamma", "quadrant_north", "from_arx_north"],
	["quadrant_west", "to_arx_west", "arx_lucis_hub", "from_pons_maris"],
	["arx_lucis_hub", "to_pons_maris", "quadrant_west", "from_arx_west"],
]

# Connected exterior -> interior doors inside exterior FutureInteriors/
const CONNECTED_INTERIOR_DOORS := [
	["arx_lucis_hub", "stub_atrium_south", "atrium_lucis", "from_arx_south"],
	["arx_lucis_hub", "stub_atrium_north", "atrium_lucis", "from_arx_north"],
	["arx_lucis_hub", "stub_atrium_east", "atrium_lucis", "from_arx_east"],
	["arx_lucis_hub", "stub_atrium_west", "atrium_lucis", "from_arx_west"],
	["quadrant_south", "stub_wisma_diplomasi", "wisma_diplomasi", "from_quadrant_south"],
	["quadrant_south", "stub_refectorium", "refectorium", "from_quadrant_south"],
	["quadrant_east", "stub_arcanum_sanctum_hall", "arcanum_sanctum_hall", "from_quadrant_east"],
	["quadrant_east", "stub_perpustakaan_kristal", "perpustakaan_kristal", "from_quadrant_east"],
	["quadrant_north", "stub_legio_aegis_hq", "legio_aegis_hq", "from_quadrant_north"],
	["quadrant_north", "stub_balai_tempa_suci", "balai_tempa_suci", "from_quadrant_north"],
	["quadrant_west", "stub_galangan_kapal", "galangan_kapal", "from_quadrant_west"],
]

# Vertical Arx Lucis interior stack contract (3F Turris <-> 2F Council <-> 1F Atrium <-> B1 Courtyard <-> B2 Prison)
const ARX_INTERIOR_CONTRACT := [
	["atrium_lucis", "to_arx_south", "arx_lucis_hub", "from_atrium_south"],
	["atrium_lucis", "to_arx_north", "arx_lucis_hub", "from_atrium_north"],
	["atrium_lucis", "to_arx_east", "arx_lucis_hub", "from_atrium_east"],
	["atrium_lucis", "to_arx_west", "arx_lucis_hub", "from_atrium_west"],
	["atrium_lucis", "to_council_chamber", "council_chamber", "from_atrium_lucis"],
	["atrium_lucis", "to_inner_courtyard", "inner_sanctum_courtyard", "from_atrium_lucis"],
	["council_chamber", "to_atrium_lucis", "atrium_lucis", "from_council_chamber"],
	["council_chamber", "to_turris_lucis", "turris_lucis_interior", "from_council_chamber"],
	["turris_lucis_interior", "to_council_chamber", "council_chamber", "from_turris_lucis"],
	["inner_sanctum_courtyard", "to_atrium_lucis", "atrium_lucis", "from_inner_courtyard"],
	["inner_sanctum_courtyard", "to_arx_prison", "arx_prison", "from_inner_courtyard"],
	["arx_prison", "to_inner_courtyard", "inner_sanctum_courtyard", "from_arx_prison"],
]

const REQUIRED_WORLD_STUBS := [
	["bastion_petra", "stub_world_mandala"],
	["bastion_ventus", "stub_world_astradipa"],
	["bastion_flamma", "stub_world_arkananta"],
	["bastion_maris", "stub_world_western_sea"],
]


func _ready() -> void:
	call_deferred("_run_audit")


func _run_audit() -> void:
	var errors: Array[String] = []
	var all_maps: Dictionary = {}
	for k in EXTERIOR_MAPS.keys():
		all_maps[k] = EXTERIOR_MAPS[k]
	for k in INTERIOR_MAPS.keys():
		all_maps[k] = INTERIOR_MAPS[k]

	var instances: Dictionary = {}
	var path_to_id: Dictionary = {}

	# 1. Load & instantiate all 21 scenes (9 exterior + 12 interior)
	for map_id in all_maps.keys():
		var path: String = all_maps[map_id]
		path_to_id[path] = map_id
		if not ResourceLoader.exists(path):
			errors.append("Missing scene: %s" % path)
			continue
		var packed := load(path) as PackedScene
		if packed == null:
			errors.append("Failed to load PackedScene: %s" % path)
			continue
		var inst := packed.instantiate()
		if inst == null:
			errors.append("Failed to instantiate scene: %s" % path)
			continue
		instances[map_id] = inst

		if str(inst.get("map_id")) != map_id:
			errors.append("%s: map_id mismatch (%s)" % [map_id, str(inst.get("map_id"))])

		for rel_path in REQUIRED_NODES:
			if inst.get_node_or_null(rel_path) == null:
				errors.append("%s: missing required node '%s'" % [map_id, rel_path])

		var default_spawn := str(inst.get("default_spawn_id"))
		var spawns_node := inst.get_node_or_null("Spawns")
		if spawns_node == null or spawns_node.get_node_or_null(default_spawn) == null:
			errors.append("%s: missing default_spawn_id '%s'" % [map_id, default_spawn])

	# 2. Verify all 24 exterior portal directions
	var verified_ext_portals := 0
	for entry in PORTAL_CONTRACT:
		var src_id: String = entry[0]
		var portal_name: String = entry[1]
		var dst_id: String = entry[2]
		var spawn_name: String = entry[3]

		if not instances.has(src_id) or not instances.has(dst_id):
			continue
		var portal: Node = instances[src_id].get_node_or_null("Portals/%s" % portal_name)
		if portal == null:
			errors.append("%s: missing portal '%s'" % [src_id, portal_name])
			continue
		if str(portal.get("target_scene")) != all_maps[dst_id]:
			errors.append("%s/%s: target_scene mismatch" % [src_id, portal_name])
		if str(portal.get("target_spawn_id")) != spawn_name:
			errors.append("%s/%s: target_spawn_id mismatch" % [src_id, portal_name])
		if not (instances[dst_id].get_node_or_null("Spawns/%s" % spawn_name) is Marker3D):
			errors.append("%s: missing spawn '%s' for %s/%s" % [dst_id, spawn_name, src_id, portal_name])
		else:
			verified_ext_portals += 1

	# 3. Verify all 11 connected exterior -> interior doors
	var verified_doors := 0
	for door_entry in CONNECTED_INTERIOR_DOORS:
		var src_id: String = door_entry[0]
		var stub_name: String = door_entry[1]
		var dst_id: String = door_entry[2]
		var spawn_name: String = door_entry[3]

		if not instances.has(src_id) or not instances.has(dst_id):
			continue
		var door: Node = instances[src_id].get_node_or_null("FutureInteriors/%s" % stub_name)
		if door == null:
			errors.append("%s: missing interior door '%s'" % [src_id, stub_name])
			continue
		if str(door.get("target_scene")) != all_maps[dst_id]:
			errors.append("%s/%s: door target_scene '%s' != '%s'" % [src_id, stub_name, str(door.get("target_scene")), all_maps[dst_id]])
		if str(door.get("target_spawn_id")) != spawn_name:
			errors.append("%s/%s: door target_spawn_id '%s' != '%s'" % [src_id, stub_name, str(door.get("target_spawn_id")), spawn_name])
		if not (instances[dst_id].get_node_or_null("Spawns/%s" % spawn_name) is Marker3D):
			errors.append("%s: missing spawn '%s' for door %s/%s" % [dst_id, spawn_name, src_id, stub_name])
		else:
			verified_doors += 1

	# 3b. Verify exact 12-direction Arx Lucis interior vertical stack contract
	var verified_arx_links := 0
	for link in ARX_INTERIOR_CONTRACT:
		var src_id: String = link[0]
		var portal_name: String = link[1]
		var dst_id: String = link[2]
		var spawn_name: String = link[3]
		if not instances.has(src_id) or not instances.has(dst_id):
			continue
		var portal: Node = instances[src_id].get_node_or_null("Portals/%s" % portal_name)
		if portal == null:
			errors.append("%s: missing Arx interior portal '%s'" % [src_id, portal_name])
			continue
		if str(portal.get("target_scene")) != all_maps[dst_id]:
			errors.append("%s/%s: target_scene mismatch" % [src_id, portal_name])
		if str(portal.get("target_spawn_id")) != spawn_name:
			errors.append("%s/%s: target_spawn_id mismatch" % [src_id, portal_name])
		if not (instances[dst_id].get_node_or_null("Spawns/%s" % spawn_name) is Marker3D):
			errors.append("%s: missing spawn '%s' for %s/%s" % [dst_id, spawn_name, src_id, portal_name])
		else:
			verified_arx_links += 1

	# 4. Verify every PortalTrigger inside all 12 interiors resolves to a valid scene & Marker3D spawn
	var verified_int_portals := 0
	for int_id in INTERIOR_MAPS.keys():
		if not instances.has(int_id):
			continue
		var portals_node: Node = instances[int_id].get_node_or_null("Portals")
		if portals_node == null or portals_node.get_child_count() == 0:
			errors.append("%s: interior has no exit portals" % int_id)
			continue
		for p in portals_node.get_children():
			var t_scene := str(p.get("target_scene"))
			var t_spawn := str(p.get("target_spawn_id"))
			if not path_to_id.has(t_scene):
				errors.append("%s/%s: unknown target_scene '%s'" % [int_id, p.name, t_scene])
				continue
			var dst_id: String = path_to_id[t_scene]
			if not (instances[dst_id].get_node_or_null("Spawns/%s" % t_spawn) is Marker3D):
				errors.append("%s: missing return spawn '%s' for %s/%s" % [dst_id, t_spawn, int_id, p.name])
			else:
				verified_int_portals += 1

	# 5. Verify world-exit stubs & hidden hatch inactive
	for ws in REQUIRED_WORLD_STUBS:
		var b_id: String = ws[0]
		var s_name: String = ws[1]
		if instances.has(b_id):
			var stub: Node = instances[b_id].get_node_or_null("FutureInteriors/%s" % s_name)
			if stub == null or str(stub.get("stub_type")) != "world_exit":
				errors.append("%s: invalid world exit stub '%s'" % [b_id, s_name])

	if instances.has("arx_lucis_hub"):
		var hatch: Node = instances["arx_lucis_hub"].get_node_or_null("FutureInteriors/stub_hidden_prison_hatch")
		if hatch == null or bool(hatch.get("active")):
			errors.append("arx_lucis_hub: stub_hidden_prison_hatch missing or active")

	# 6. Verify gate flag lock behavior
	var global_node := get_node_or_null("/root/Global")
	if global_node == null:
		errors.append("Autoload Global not found")
	else:
		var prev_permit: bool = global_node.get_avalerion_flag("has_castle_permit")
		global_node.set_avalerion_flag("has_castle_permit", false)
		var locked_err := MapTransfer.go_to_spawn(get_tree(), all_maps["arx_lucis_hub"], "from_pons_ventus", "has_castle_permit")
		if locked_err != ERR_UNAUTHORIZED:
			errors.append("Expected ERR_UNAUTHORIZED when has_castle_permit=false, got %d" % locked_err)
		global_node.set_avalerion_flag("has_castle_permit", prev_permit)

	for inst in instances.values():
		if is_instance_valid(inst):
			inst.free()

	if errors.is_empty():
		print("AVALERION_FULL_AUDIT_PASS: 9/9 exteriors, 12/12 interiors, %d/24 ext portals, %d/11 ext->int doors, %d/12 Arx stack links, %d int portals, gate flag OK." % [
			verified_ext_portals, verified_doors, verified_arx_links, verified_int_portals
		])
		get_tree().quit(0)
	else:
		for err in errors:
			push_error("AVALERION_AUDIT_FAIL: %s" % err)
		get_tree().quit(1)
