@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Light-Sail Shipyard Interior (39 x 30 m): West indoor drydock basin + East rigging workshop
	Greybox.add_box(water_cliffs, "DrydockBasinWater", Vector3(-10.5, -2.0, -1.5), Vector3(16.0, 0.4, 21.0), "water", false)
	# Walkable perimeter decks cleanly butt-jointed around drydock slipway (zero coplanar overlap)
	Greybox.add_box(ground, "EastWorkshopDeck", Vector3(9.0, -0.5, 0.0), Vector3(21.0, 1.0, 30.0), "road", true)
	Greybox.add_box(ground, "SouthEntryDeck", Vector3(-9.2, -0.5, 12.0), Vector3(15.4, 1.0, 6.0), "road", true)
	Greybox.add_box(ground, "NorthSlipwayDeck", Vector3(-9.2, -0.5, -13.2), Vector3(15.4, 1.0, 3.6), "road", true)
	Greybox.add_box(ground, "WestCatwalk", Vector3(-18.2, -0.5, 0.0), Vector3(2.6, 1.0, 30.0), "bridge", true)

	# Safety curbs around drydock basin (clean non-overlapping corners)
	Greybox.add_box(structures, "DockCurbWest", Vector3(-16.9, 0.55, -1.3), Vector3(0.6, 1.1, 20.0), "bridge", true)
	Greybox.add_box(structures, "DockCurbEast", Vector3(-1.8, 0.55, -1.3), Vector3(0.6, 1.1, 20.0), "bridge", true)
	Greybox.add_box(structures, "DockCurbSouth", Vector3(-9.5, 0.55, 9.0), Vector3(14.8, 1.1, 0.6), "bridge", true)
	Greybox.add_box(structures, "DockCurbNorth", Vector3(-9.5, 0.55, -11.6), Vector3(14.8, 1.1, 0.6), "bridge", true)

	# Light-Sail Vessel Under Construction inside Drydock Basin
	Greybox.add_box(landmarks, "ShipKeelHull", Vector3(-9.5, -0.6, -1.5), Vector3(6.2, 2.6, 15.5), "wood", false)
	Greybox.add_box(landmarks, "ShipDeckGold", Vector3(-9.5, 0.8, -1.5), Vector3(5.4, 0.2, 14.2), "ceremonial", false)
	Greybox.add_cylinder(landmarks, "ShipMainMast", Vector3(-9.5, 4.2, -1.5), 0.26, 0.34, 7.6, "road", false, 8)
	Greybox.add_box(landmarks, "ShipCrystalSail", Vector3(-9.5, 4.6, -1.5), Vector3(5.6, 4.8, 0.3), "crystal", false)
	Greybox.add_landmark_label(landmarks, "LabelDrydock", "Dok Kapal Berlayar Cahaya", Vector3(-9.5, 8.6, -1.5), Color("#D9F4FF"))

	# East Workshop: Sail-Weaving Loom, Crystal Rigging Tables & Timber Stacks
	Greybox.add_box(landmarks, "RiggingTable", Vector3(8.5, 0.6, -4.5), Vector3(8.5, 1.2, 3.0), "wood", true)
	Greybox.add_box(landmarks, "SailFrame", Vector3(15.2, 2.4, -4.5), Vector3(1.2, 4.8, 7.5), "crystal", true)
	Greybox.add_box(structures, "TimberStack", Vector3(9.5, 0.9, 5.5), Vector3(7.0, 1.8, 3.2), "wood", true)
	Greybox.add_landmark_label(landmarks, "LabelWorkshop", "Bengkel Layar & Rangka Kristal", Vector3(9.5, 4.2, -4.5))

	# Perimeter walls (South cutaway low)
	Greybox.add_box(structures, "NorthWall", Vector3(0.0, 4.8, -14.6), Vector3(39.0, 9.6, 1.2), "wall", true)
	Greybox.add_box(structures, "WestWall", Vector3(-19.0, 4.8, 0.5), Vector3(1.2, 9.6, 29), "wall", true)
	Greybox.add_box(structures, "EastWall", Vector3(19.0, 4.8, 0.5), Vector3(1.2, 9.6, 29), "wall", true)
	Greybox.add_box(structures, "SouthCutW", Vector3(-12.5, 0.9, 14.5), Vector3(14.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthCutE", Vector3(12.5, 0.9, 14.5), Vector3(14.0, 1.8, 1.2), "wall", true)

	for lz_raw in [-9.0, 3.0, 11.0]:
		var lz: float = float(lz_raw)
		Greybox.add_crystal_lantern(landmarks, "LanternE_%d" % int(lz), Vector3(1.2, 0.0, lz))
