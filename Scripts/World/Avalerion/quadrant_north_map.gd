@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Flumen Lucis circular moat along southern edge (Z: +20..+42, Y = -2.0 m)
	Greybox.add_box(water_cliffs, "FlumenLucisSouth", Vector3(0.0, -2.2, 31.0), Vector3(108.0, 0.4, 22.0), "water", false)

	# City quadrant land deck (Z: -42..+20, Y = 0.0 m)
	Greybox.add_box(ground, "CityBaseDeck", Vector3(0.0, -0.5, -11.0), Vector3(108.0, 1.0, 62.0), "road", true)
	# Rocky mountain foothills outside north curtain wall (Z: -42..-37)
	Greybox.add_box(ground, "OuterSlopeWest", Vector3(-31.0, 0.02, -39.5), Vector3(46.0, 0.06, 5.0), "cliff", false)
	Greybox.add_box(ground, "OuterSlopeEast", Vector3(31.0, 0.02, -39.5), Vector3(46.0, 0.06, 5.0), "cliff", false)

	# Quay retaining wall (tucked cleanly below Y = -0.05) & safety parapet along Flumen Lucis
	Greybox.add_box(water_cliffs, "QuayWallWest", Vector3(-30.0, -1.15, 20.0), Vector3(48.0, 2.2, 1.4), "cliff", true)
	Greybox.add_box(water_cliffs, "QuayWallEast", Vector3(30.0, -1.15, 20.0), Vector3(48.0, 2.2, 1.4), "cliff", true)
	Greybox.add_box(structures, "QuayParapetWest", Vector3(-30.0, 0.65, 19.8), Vector3(48.0, 1.3, 0.7), "bridge", true)
	Greybox.add_box(structures, "QuayParapetEast", Vector3(30.0, 0.65, 19.8), Vector3(48.0, 1.3, 0.7), "bridge", true)

	# Pons Flamma Grand Bridge (X: -6..+6, Z: +20..+42, sloped deck + sloped gold inlay)
	Greybox.add_ramp(ground, "PonsFlammaDeck", Vector3(0.0, 0.0, 20.0), Vector3(0.0, 0.9, 42.0), 12.0, "bridge", 0.9)
	Greybox.add_ramp(ground, "PonsFlammaGold", Vector3(0.0, 0.04, 20.0), Vector3(0.0, 0.94, 42.0), 4.2, "ceremonial", 0.04, false)
	Greybox.add_ramp(structures, "PonsRailWest", Vector3(-5.7, 1.15, 20.0), Vector3(-5.7, 2.05, 42.0), 0.7, "road", 1.3)
	Greybox.add_ramp(structures, "PonsRailEast", Vector3(5.7, 1.15, 20.0), Vector3(5.7, 2.05, 42.0), 0.7, "road", 1.3)
	for pier_z_raw in [26.0, 34.0]:
		var pier_z: float = float(pier_z_raw)
		Greybox.add_box(structures, "PonsPierW_%d" % int(pier_z), Vector3(-5.2, -1.2, pier_z), Vector3(1.8, 3.0, 2.2), "wall", false)
		Greybox.add_box(structures, "PonsPierE_%d" % int(pier_z), Vector3(5.2, -1.2, pier_z), Vector3(1.8, 3.0, 2.2), "wall", false)
	# Mid-bridge triumphal arch + twin winged guardian statue plinths
	Greybox.add_box(landmarks, "BridgeArchW", Vector3(-5.6, 1.8, 31.0), Vector3(1.8, 2.8, 2.4), "road", false)
	Greybox.add_overhead_box(landmarks, "BridgeArchWUpper", Vector3(-5.6, 5.8, 31.0), Vector3(1.8, 5.2, 2.4), "road")
	Greybox.add_box(landmarks, "BridgeArchE", Vector3(5.6, 1.8, 31.0), Vector3(1.8, 2.8, 2.4), "road", false)
	Greybox.add_overhead_box(landmarks, "BridgeArchEUpper", Vector3(5.6, 5.8, 31.0), Vector3(1.8, 5.2, 2.4), "road")
	Greybox.add_overhead_box(landmarks, "BridgeArchTop", Vector3(0.0, 8.2, 31.0), Vector3(13.0, 1.6, 2.6), "ceremonial")
	Greybox.add_box(landmarks, "WingedStatueW", Vector3(-6.8, 3.4, 22.2), Vector3(2.4, 6.8, 2.4), "ceremonial", true)
	Greybox.add_box(landmarks, "WingedStatueE", Vector3(6.8, 3.4, 22.2), Vector3(2.4, 6.8, 2.4), "ceremonial", true)
	Greybox.add_landmark_label(landmarks, "LabelPonsFlamma", "Pons Flamma", Vector3(0.0, 10.2, 31.0))

	# North-South Martial Boulevard + Central Plaza (clean 4 cm layering, zero Z-fighting)
	Greybox.add_box(ground, "MartialBoulevard", Vector3(0.0, 0.02, -11.0), Vector3(4.5, 0.04, 62.0), "ceremonial", false)
	Greybox.add_cylinder(ground, "MilitaryPlazaMedallion", Vector3(0.0, 0.06, -8.0), 6.2, 6.2, 0.04, "ceremonial", false, 28)
	Greybox.add_landmark_label(landmarks, "LabelPlazaUtara", "Plaza Legio Aegis", Vector3(0.0, 4.0, -8.0))

	# Northern City Curtain Wall (Z = -35.5) with heavy North Gate (X: -5.5..+5.5)
	Greybox.add_box(structures, "CurtainWallNW", Vector3(-30.0, 5.0, -35.5), Vector3(48.0, 10.0, 4.0), "wall", true)
	Greybox.add_box(structures, "CurtainWallNE", Vector3(30.0, 5.0, -35.5), Vector3(48.0, 10.0, 4.0), "wall", true)
	Greybox.add_overhead_box(structures, "NorthGateTop", Vector3(0.0, 8.6, -35.5), Vector3(13.0, 3.2, 4.2), "wall")
	Greybox.add_box(structures, "NorthGateTowerW", Vector3(-8.2, 7.5, -35.5), Vector3(5.4, 15.0, 5.6), "wall", true)
	Greybox.add_box(structures, "NorthGateTowerE", Vector3(8.2, 7.5, -35.5), Vector3(5.4, 15.0, 5.6), "wall", true)

	# NW Zone: Markas Legio Aegis, Lapangan Formasi Paladin, Barak Paladin & Permukiman Utara
	Greybox.add_box(landmarks, "LegioAegisHQ", Vector3(-16.0, 6.25, -17.0), Vector3(13.0, 12.5, 11.5), "landmark", true)
	Greybox.add_box(landmarks, "LegioAegisRoof", Vector3(-16.0, 13.2, -17.0), Vector3(13.8, 1.4, 12.3), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelLegioAegis", "Markas Legio Aegis", Vector3(-16.0, 15.5, -17.0))

	# Lapangan Formasi Paladin (clean 4 cm layering, non-overlapping cross lines)
	Greybox.add_box(ground, "FormationYard", Vector3(-38.0, 0.02, -17.0), Vector3(22.0, 0.04, 15.0), "bridge", false)
	Greybox.add_box(ground, "FormationLineA", Vector3(-38.0, 0.06, -17.0), Vector3(16.0, 0.04, 0.6), "ceremonial", false)
	Greybox.add_box(ground, "FormationLineBN", Vector3(-38.0, 0.06, -20.0), Vector3(0.6, 0.04, 4.4), "ceremonial", false)
	Greybox.add_box(ground, "FormationLineBS", Vector3(-38.0, 0.06, -14.0), Vector3(0.6, 0.04, 4.4), "ceremonial", false)
	Greybox.add_box(structures, "YardCurbN", Vector3(-37.6, 0.45, -24.5), Vector3(21.2, 0.9, 0.8), "wall", true)
	Greybox.add_box(structures, "YardCurbW", Vector3(-49.0, 0.45, -17.0), Vector3(0.8, 0.9, 15.8), "wall", true)
	Greybox.add_landmark_label(landmarks, "LabelFormation", "Lapangan Formasi Paladin", Vector3(-38.0, 4.2, -17.0))

	# Barak Paladin & Permukiman Utara
	Greybox.add_box(landmarks, "BarakPaladin", Vector3(-34.0, 4.5, 1.5), Vector3(16.0, 9.0, 8.5), "landmark", true)
	Greybox.add_box(landmarks, "BarakRoof", Vector3(-34.0, 9.6, 1.5), Vector3(16.8, 1.2, 9.3), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelBarak", "Barak Paladin", Vector3(-34.0, 11.8, 1.5))

	var north_houses := [
		[Vector3(-16.0, 3.75, 2.0), Vector3(9.5, 7.5, 7.5)],
		[Vector3(-47.5, 3.75, 1.5), Vector3(7.0, 7.5, 8.0)],
	]
	for i in range(north_houses.size()):
		var h: Array = north_houses[i]
		Greybox.add_box(structures, "HouseNorth_%d" % i, h[0], h[1], "house", true)

	# NE Zone: Arena Latih Melingkar (Circular Amphitheater matching top-down map!)
	var arena_center := Vector3(19.5, 0.0, -17.0)
	Greybox.add_cylinder(ground, "ArenaFloor", arena_center + Vector3(0.0, 0.03, 0.0), 8.2, 8.2, 0.06, "bridge", false, 24)
	Greybox.add_cylinder(ground, "ArenaCenterRing", arena_center + Vector3(0.0, 0.06, 0.0), 3.6, 3.6, 0.05, "ceremonial", false, 20)
	# 16 ring segments leaving open South (i=4) and West (i=8) walkable entrances
	var arena_segs := 16
	var arena_radius := 9.2
	for i in range(arena_segs):
		if i == 4 or i == 8:
			continue
		var ang := TAU * float(i) / float(arena_segs)
		var seg_pos := arena_center + Vector3(cos(ang) * arena_radius, 2.4, sin(ang) * arena_radius)
		var seg := Greybox.add_box(landmarks, "ArenaWall_%d" % i, seg_pos, Vector3(3.26, 4.8, 2.0), "landmark", true)
		seg.rotation.y = -ang + PI * 0.5
	Greybox.add_landmark_label(landmarks, "LabelArena", "Arena Latih Melingkar", arena_center + Vector3(0.0, 7.4, 0.0))

	# NE Far East: Balai Tempa Suci (U-shaped Sacred Forge Complex + Crystal Forge Beacon)
	Greybox.add_box(landmarks, "BalaiTempaMain", Vector3(41.5, 5.5, -19.5), Vector3(14.0, 11.0, 9.0), "landmark", true)
	Greybox.add_box(landmarks, "BalaiTempaWingW", Vector3(36.0, 4.5, -12.0), Vector3(4.5, 9.0, 7.5), "landmark", true)
	Greybox.add_box(landmarks, "BalaiTempaWingE", Vector3(47.0, 4.5, -12.0), Vector3(4.5, 9.0, 7.5), "landmark", true)
	Greybox.add_cylinder(landmarks, "ForgeCrystalChimney", Vector3(41.5, 13.0, -19.5), 1.4, 2.0, 4.8, "crystal", false, 12)
	Greybox.add_landmark_label(landmarks, "LabelTempa", "Balai Tempa Suci", Vector3(41.5, 17.0, -19.5), Color("#D9F4FF"))

	# SE of North Quadrant: Gudang Zirah/Logistik + Paviliun Meditasi Resonantia
	Greybox.add_box(landmarks, "GudangZirah", Vector3(39.0, 4.25, 2.0), Vector3(14.5, 8.5, 8.5), "house", true)
	Greybox.add_landmark_label(landmarks, "LabelGudang", "Gudang Zirah & Logistik", Vector3(39.0, 10.6, 2.0))

	Greybox.add_box(ground, "GardenNorthEast", Vector3(18.5, 0.02, 2.0), Vector3(15.0, 0.05, 12.0), "grass", false)
	Greybox.add_resonantia_pavilion(landmarks, "PaviliunUtara", Vector3(18.5, 0.0, 2.0), 3.8)

	# Prabha Crystal lanterns along boulevard and Pons Flamma
	for z_pos_raw in [-30.0, -18.0, 0.0, 10.0, 26.0, 36.0]:
		var z_pos: float = float(z_pos_raw)
		var y_base: float = 0.65 if z_pos > 30.0 else (0.25 if z_pos > 20.0 else 0.0)
		Greybox.add_crystal_lantern(landmarks, "LanternW_%d" % int(z_pos), Vector3(-5.8, y_base, z_pos))
		Greybox.add_crystal_lantern(landmarks, "LanternE_%d" % int(z_pos), Vector3(5.8, y_base, z_pos))

	# Formal martial boulevard cypresses & garden accent trees
	for z_raw in [-24.0, -12.0, 4.0]:
		var tz: float = float(z_raw)
		Greybox.add_cypress_tree(landmarks, "NorthCypressW_%d" % int(tz), Vector3(-8.2, 0.0, tz), 1.1, false)
		Greybox.add_cypress_tree(landmarks, "NorthCypressE_%d" % int(tz), Vector3(8.2, 0.0, tz), 1.1, false)
	Greybox.add_garden_tree(landmarks, "NorthGardenTreeA", Vector3(13.0, 0.0, 6.5), 1.0, false)
	Greybox.add_garden_tree(landmarks, "NorthGardenTreeB", Vector3(24.0, 0.0, 6.5), 1.0, false)
