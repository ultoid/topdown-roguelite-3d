@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Horizon-wide Flumen Lucis river channel along northern edge (Z: -175..-20, X: -140..+140, Y = -2.0 m)
	Greybox.add_box(water_cliffs, "FlumenLucisWater", Vector3(0.0, -2.2, -97.5), Vector3(280.0, 0.4, 155.0), "water", false)

	# City quadrant land deck (Z: -20..+42, Y = 0.0 m)
	Greybox.add_box(ground, "CityBaseDeck", Vector3(0.0, -0.5, 11.0), Vector3(108.0, 1.0, 62.0), "road", true)
	Greybox.add_box(ground, "OuterGrassWest", Vector3(-31.0, 0.02, 39.5), Vector3(46.0, 0.06, 5.0), "grass", false)
	Greybox.add_box(ground, "OuterGrassEast", Vector3(31.0, 0.02, 39.5), Vector3(46.0, 0.06, 5.0), "grass", false)

	# Visual-only out-of-bounds extensions & distant vistas on all 4 cardinal sides (zero coplanar overlap)
	Greybox.add_bridge_buffer(landmarks, "VistaBridgeArx", Vector3(0.0, 0.9, -42.0), Vector3(0.0, 0.0, -1.0), 34.0, 12.0, 4.2, 0.6)
	Greybox.add_arx_distant_vista(landmarks, "VistaArxLucis", Vector3(0.0, 0.0, -106.0))
	Greybox.add_road_buffer(landmarks, "VistaRoadPetra", Vector3(0.0, 0.0, 42.0), Vector3(0.0, 0.0, 1.0), 34.0, 11.0, 4.2, "grass", 148.0)
	Greybox.add_bastion_distant_vista(landmarks, "VistaBastionPetra", Vector3(0.0, 0.0, 76.0), 0.0, false)
	Greybox.add_box(landmarks, "VistaDeckWest", Vector3(-65.0, -0.5, 11.0), Vector3(22.0, 1.0, 62.0), "road", false)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantWest", Vector3(-76.0, 0.0, 11.0), -PI * 0.5)
	Greybox.add_box(landmarks, "VistaDeckEast", Vector3(65.0, -0.5, 11.0), Vector3(22.0, 1.0, 62.0), "road", false)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantEast", Vector3(76.0, 0.0, 11.0), PI * 0.5)

	# Quay retaining wall & safety parapet along Flumen Lucis
	Greybox.add_box(water_cliffs, "QuayWallWest", Vector3(-30.0, -1.15, -20.0), Vector3(48.0, 2.2, 1.4), "cliff", true)
	Greybox.add_box(water_cliffs, "QuayWallEast", Vector3(30.0, -1.15, -20.0), Vector3(48.0, 2.2, 1.4), "cliff", true)
	Greybox.add_box(structures, "QuayParapetWest", Vector3(-30.0, 0.65, -19.8), Vector3(48.0, 1.3, 0.7), "bridge", true)
	Greybox.add_box(structures, "QuayParapetEast", Vector3(30.0, 0.65, -19.8), Vector3(48.0, 1.3, 0.7), "bridge", true)

	# Pons Petra Grand Bridge
	Greybox.add_ramp(ground, "PonsPetraDeck", Vector3(0.0, 0.0, -20.0), Vector3(0.0, 0.9, -42.0), 12.0, "bridge", 0.9)
	Greybox.add_ramp(ground, "PonsPetraGoldInlay", Vector3(0.0, 0.04, -20.0), Vector3(0.0, 0.94, -42.0), 4.2, "ceremonial", 0.04, false)
	Greybox.add_ramp(structures, "PonsRailWest", Vector3(-5.7, 1.15, -20.0), Vector3(-5.7, 2.05, -42.0), 0.7, "road", 1.3)
	Greybox.add_ramp(structures, "PonsRailEast", Vector3(5.7, 1.15, -20.0), Vector3(5.7, 2.05, -42.0), 0.7, "road", 1.3)
	for pier_z in [-26.0, -34.0]:
		Greybox.add_box(structures, "PonsPierW_%d" % int(pier_z), Vector3(-5.2, -1.2, pier_z), Vector3(1.8, 3.0, 2.2), "wall", false)
		Greybox.add_box(structures, "PonsPierE_%d" % int(pier_z), Vector3(5.2, -1.2, pier_z), Vector3(1.8, 3.0, 2.2), "wall", false)
	Greybox.add_box(landmarks, "BridgeArchPillarW", Vector3(-5.6, 1.8, -31.0), Vector3(1.8, 2.8, 2.4), "road", false)
	Greybox.add_overhead_box(landmarks, "BridgeArchPillarWUpper", Vector3(-5.6, 5.8, -31.0), Vector3(1.8, 5.2, 2.4), "road")
	Greybox.add_box(landmarks, "BridgeArchPillarE", Vector3(5.6, 1.8, -31.0), Vector3(1.8, 2.8, 2.4), "road", false)
	Greybox.add_overhead_box(landmarks, "BridgeArchPillarEUpper", Vector3(5.6, 5.8, -31.0), Vector3(1.8, 5.2, 2.4), "road")
	Greybox.add_overhead_box(landmarks, "BridgeArchTop", Vector3(0.0, 8.2, -31.0), Vector3(13.0, 1.6, 2.6), "ceremonial")
	Greybox.add_box(landmarks, "WingedStatueWest", Vector3(-6.8, 3.4, -22.2), Vector3(2.4, 6.8, 2.4), "ceremonial", true)
	Greybox.add_box(landmarks, "WingedStatueEast", Vector3(6.8, 3.4, -22.2), Vector3(2.4, 6.8, 2.4), "ceremonial", true)
	Greybox.add_landmark_label(landmarks, "LabelPonsPetra", "Pons Petra", Vector3(0.0, 10.2, -31.0))

	Greybox.add_box(ground, "CeremonialBoulevard", Vector3(0.0, 0.02, 11.0), Vector3(4.5, 0.04, 62.0), "ceremonial", false)
	Greybox.add_cylinder(ground, "WelcomePlazaMedallion", Vector3(0.0, 0.06, 9.0), 7.2, 7.2, 0.04, "ceremonial", false, 32)
	Greybox.add_landmark_label(landmarks, "LabelAlunAlun", "Alun-Alun Sambutan", Vector3(0.0, 4.0, 9.0))

	Greybox.add_box(structures, "CurtainWallSW", Vector3(-30.0, 4.0, 35.5), Vector3(48.0, 8.0, 3.6), "wall", true)
	Greybox.add_box(structures, "CurtainWallSE", Vector3(30.0, 4.0, 35.5), Vector3(48.0, 8.0, 3.6), "wall", true)
	Greybox.add_box(structures, "SouthGateTowerW", Vector3(-8.4, 5.5, 35.5), Vector3(4.8, 11.0, 5.0), "wall", true)
	Greybox.add_box(structures, "SouthGateTowerE", Vector3(8.4, 5.5, 35.5), Vector3(4.8, 11.0, 5.0), "wall", true)

	Greybox.add_box(landmarks, "WismaDiplomasi", Vector3(-17.5, 6.0, -1.5), Vector3(13.0, 12.0, 11.0), "landmark", true)
	Greybox.add_box(landmarks, "WismaDiplomasiRoof", Vector3(-17.5, 12.6, -1.5), Vector3(13.8, 1.2, 11.8), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelWisma", "Wisma Diplomasi", Vector3(-17.5, 14.8, -1.5))

	Greybox.add_box(landmarks, "Refectorium", Vector3(17.5, 5.75, -2.0), Vector3(13.0, 11.5, 10.5), "landmark", true)
	Greybox.add_box(landmarks, "RefectoriumRoof", Vector3(17.5, 12.1, -2.0), Vector3(13.8, 1.2, 11.3), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelRefectorium", "Refectorium", Vector3(17.5, 14.3, -2.0))

	Greybox.add_box(landmarks, "LumbungTribute", Vector3(17.5, 5.0, 14.0), Vector3(12.0, 10.0, 9.5), "landmark", true)
	Greybox.add_box(landmarks, "LumbungRoof", Vector3(17.5, 10.6, 14.0), Vector3(12.8, 1.2, 10.3), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelLumbung", "Lumbung Tribute", Vector3(17.5, 12.8, 14.0))

	Greybox.add_box(landmarks, "PosPengawal", Vector3(-15.0, 3.75, 18.0), Vector3(7.5, 7.5, 6.5), "house", true)
	Greybox.add_landmark_label(landmarks, "LabelPosPengawal", "Pos Pengawal", Vector3(-15.0, 9.2, 18.0))
	Greybox.add_box(landmarks, "PosSuratIzin", Vector3(15.0, 3.75, 22.0), Vector3(7.5, 7.5, 5.5), "house", true)
	Greybox.add_landmark_label(landmarks, "LabelPosIzin", "Pos Surat Izin", Vector3(15.0, 9.2, 22.0))

	Greybox.add_box(ground, "GardenSW", Vector3(-37.5, 0.02, 7.5), Vector3(24.0, 0.05, 26.0), "grass", false)
	Greybox.add_resonantia_pavilion(landmarks, "PaviliunSW", Vector3(-37.5, 0.0, 7.5), 4.2)
	var sw_houses := [
		[Vector3(-46.5, 3.75, -2.5), Vector3(7.5, 7.5, 7.0)],
		[Vector3(-34.5, 4.25, -4.5), Vector3(8.5, 8.5, 6.5)],
		[Vector3(-46.5, 4.0, 10.0), Vector3(7.5, 8.0, 8.5)],
		[Vector3(-46.5, 3.5, 19.5), Vector3(8.0, 7.0, 6.5)],
		[Vector3(-31.5, 3.75, 19.5), Vector3(9.0, 7.5, 6.5)],
	]
	for i in range(sw_houses.size()):
		var h: Array = sw_houses[i]
		Greybox.add_box(structures, "HouseSW_%d" % i, h[0], h[1], "house", true)

	Greybox.add_box(ground, "GardenSE", Vector3(37.5, 0.02, 7.5), Vector3(24.0, 0.05, 26.0), "grass", false)
	Greybox.add_resonantia_pavilion(landmarks, "PaviliunSE", Vector3(37.5, 0.0, 7.5), 4.2)
	var se_houses := [
		[Vector3(46.5, 3.75, -2.5), Vector3(7.5, 7.5, 7.0)],
		[Vector3(34.5, 4.25, -4.5), Vector3(8.5, 8.5, 6.5)],
		[Vector3(46.5, 4.0, 10.0), Vector3(7.5, 8.0, 8.5)],
		[Vector3(46.5, 3.5, 19.5), Vector3(8.0, 7.0, 6.5)],
		[Vector3(31.5, 3.75, 19.5), Vector3(9.0, 7.5, 6.5)],
	]
	for i in range(se_houses.size()):
		var h: Array = se_houses[i]
		Greybox.add_box(structures, "HouseSE_%d" % i, h[0], h[1], "house", true)

	for z_pos in [-36.0, -26.0, -10.0, 0.0, 18.0, 30.0]:
		var y_base := 0.65 if z_pos < -30.0 else (0.25 if z_pos < -20.0 else 0.0)
		Greybox.add_crystal_lantern(landmarks, "LanternW_%d" % int(z_pos), Vector3(-5.8, y_base, z_pos))
		Greybox.add_crystal_lantern(landmarks, "LanternE_%d" % int(z_pos), Vector3(5.8, y_base, z_pos))

	for z_raw in [-8.0, 2.0, 16.0]:
		var tz: float = float(z_raw)
		Greybox.add_cypress_tree(landmarks, "BlvdCypressW_%d" % int(tz), Vector3(-8.4, 0.0, tz), 1.15, false)
		Greybox.add_cypress_tree(landmarks, "BlvdCypressE_%d" % int(tz), Vector3(8.4, 0.0, tz), 1.15, false)
	for side_raw in [-1.0, 1.0]:
		var side: float = float(side_raw)
		var tag := "SW" if side < 0.0 else "SE"
		Greybox.add_cypress_tree(landmarks, "GardenCypress1_%s" % tag, Vector3(side * 28.5, 0.0, 3.0), 1.1, false)
		Greybox.add_cypress_tree(landmarks, "GardenCypress2_%s" % tag, Vector3(side * 28.5, 0.0, 12.0), 1.1, false)
		Greybox.add_garden_tree(landmarks, "GardenTree_%s" % tag, Vector3(side * 38.0, 0.0, -10.0), 1.05, false)
