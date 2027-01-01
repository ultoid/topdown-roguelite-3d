@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Non-overlapping marble floor decks surrounding twin turquoise water channels (zero coplanar overlap)
	Greybox.add_box(ground, "CenterWalkway", Vector3(0.0, -0.5, 4.0), Vector3(8.4, 1.0, 19.0), "marble_floor", true)
	Greybox.add_box(ground, "WalkwayGoldTrim", Vector3(0.0, 0.02, 2.0), Vector3(5.0, 0.04, 30.0), "carpet", false)
	Greybox.add_box(ground, "OuterSideFloorW", Vector3(-14.2, -0.5, 4.0), Vector3(4.6, 1.0, 19.0), "marble_floor", true)
	Greybox.add_box(ground, "OuterSideFloorE", Vector3(14.2, -0.5, 4.0), Vector3(4.6, 1.0, 19.0), "marble_floor", true)
	Greybox.add_box(ground, "NorthDaisBaseFloor", Vector3(0.0, -0.5, -12.5), Vector3(33.0, 1.0, 14.0), "marble_floor", true)
	Greybox.add_box(ground, "SouthEntryFloor", Vector3(0.0, -0.5, 16.5), Vector3(33.0, 1.0, 6.0), "marble_floor", true)

	# Twin Turquoise Reflective Water Channels flanking central walkway
	Greybox.add_box(water_cliffs, "MirrorPoolWest", Vector3(-8.0, -0.35, 3.5), Vector3(7.6, 0.25, 20.0), "pavilion", false)
	Greybox.add_box(water_cliffs, "MirrorPoolEast", Vector3(8.0, -0.35, 3.5), Vector3(7.6, 0.25, 20.0), "pavilion", false)
	# Low safety rims around pools so player stays on marble walkways
	Greybox.add_box(structures, "PoolCurbWInner", Vector3(-4.2, 0.25, 3.5), Vector3(0.45, 0.6, 20.0), "road", true)
	Greybox.add_box(structures, "PoolCurbWOuter", Vector3(-11.8, 0.25, 3.5), Vector3(0.45, 0.6, 20.0), "road", true)
	Greybox.add_box(structures, "PoolCurbEInner", Vector3(4.2, 0.25, 3.5), Vector3(0.45, 0.6, 20.0), "road", true)
	Greybox.add_box(structures, "PoolCurbEOuter", Vector3(11.8, 0.25, 3.5), Vector3(0.45, 0.6, 20.0), "road", true)

	# Stepped Semicircular Throne Dais (exact vertical cylinders + rim-flush ramp)
	Greybox.add_cylinder(ground, "ThroneDaisLower", Vector3(0.0, 0.25, -12.0), 8.2, 8.2, 0.5, "road", true, 24)
	Greybox.add_cylinder(ground, "ThroneDaisUpper", Vector3(0.0, 0.75, -12.5), 6.4, 6.4, 0.5, "marble_floor", true, 24)
	Greybox.add_ramp(ground, "DaisRamp", Vector3(0.0, 0.0, -1.5), Vector3(0.0, 1.02, -6.1), 5.6, "carpet", 0.5)

	# Three Winged Council Thrones (Central Sovereign + Two Flanking Councilors)
	var throne_data := [
		["ThroneCenter", Vector3(0.0, 1.0, -14.2), 1.25],
		["ThroneWest", Vector3(-3.8, 1.0, -13.0), 1.0],
		["ThroneEast", Vector3(3.8, 1.0, -13.0), 1.0],
	]
	for td in throne_data:
		var tname: String = td[0]
		var tpos: Vector3 = td[1]
		var s: float = float(td[2])
		Greybox.add_box(landmarks, "%s_Seat" % tname, tpos + Vector3(0.0, 0.5 * s, 0.0), Vector3(1.8 * s, 1.0 * s, 1.6 * s), "ceremonial", true)
		Greybox.add_box(landmarks, "%s_Back" % tname, tpos + Vector3(0.0, 2.0 * s, -0.6 * s), Vector3(2.2 * s, 2.8 * s, 0.5 * s), "road", false)
		Greybox.add_box(landmarks, "%s_Wings" % tname, tpos + Vector3(0.0, 2.8 * s, -0.7 * s), Vector3(3.0 * s, 1.4 * s, 0.35 * s), "ceremonial", false)
	Greybox.add_landmark_label(landmarks, "LabelThrone", "Ruang Dewan & Tiga Takhta Cahaya", Vector3(0.0, 6.2, -13.8))

	# Circular Radiant Winged-Star Stained Glass Emblem on North Wall
	Greybox.add_cylinder(landmarks, "RadiantRoseWindow", Vector3(0.0, 7.2, -18.2), 4.2, 4.2, 0.4, "crystal", false, 24)
	var win := landmarks.get_node_or_null("RadiantRoseWindow") as Node3D
	if win:
		win.rotation.x = PI * 0.5

	# Side colonnade pillars & banners along West & East walls
	for pz_raw in [10.0, 3.0, -4.0, -11.0]:
		var pz: float = float(pz_raw)
		Greybox.add_cylinder(structures, "ColW_%d" % int(pz), Vector3(-13.2, 4.5, pz), 0.65, 0.75, 9.0, "road", true, 12)
		Greybox.add_cylinder(structures, "ColE_%d" % int(pz), Vector3(13.2, 4.5, pz), 0.65, 0.75, 9.0, "road", true, 12)

	# Perimeter walls (South cutaway low for top-down visibility)
	Greybox.add_box(structures, "NorthWall", Vector3(0.0, 5.5, -19.0), Vector3(33.0, 11.0, 1.4), "road", true)
	Greybox.add_box(structures, "WestWall", Vector3(-16.0, 5.0, 0.0), Vector3(1.4, 10.0, 39.0), "road", true)
	Greybox.add_box(structures, "EastWall", Vector3(16.0, 5.0, 0.0), Vector3(1.4, 10.0, 39.0), "road", true)
	Greybox.add_box(structures, "SouthWallCutW", Vector3(-10.5, 0.9, 19.0), Vector3(12.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthWallCutE", Vector3(10.5, 0.9, 19.0), Vector3(12.0, 1.8, 1.2), "wall", true)
