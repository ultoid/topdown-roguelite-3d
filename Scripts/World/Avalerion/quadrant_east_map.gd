@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Horizon-wide Flumen Lucis moat along western edge (X: -175..-20, Z: -140..+140, Y = -2.0 m)
	Greybox.add_box(water_cliffs, "FlumenLucisWest", Vector3(-97.5, -2.2, 0.0), Vector3(155.0, 0.4, 280.0), "water", false)

	# Incoming eastern Flumen Lucis river channel (X: -20..+42, Z: -26..-16, Y = -2.0 m)
	Greybox.add_box(water_cliffs, "EasternRiverInflow", Vector3(11.0, -2.2, -21.0), Vector3(62.0, 0.4, 10.0), "water", false)
	var inflow_wf := Greybox.add_box(water_cliffs, "InflowCascade", Vector3(34.5, -0.9, -21.0), Vector3(2.2, 2.8, 7.2), "waterfall", false)
	inflow_wf.rotation.z = 0.35

	# Land decks split cleanly by the incoming eastern river (Z: -26..-16):
	Greybox.add_box(ground, "NorthDeck", Vector3(11.0, -0.5, -40.0), Vector3(62.0, 1.0, 28.0), "road", true)
	Greybox.add_box(ground, "SouthMainDeck", Vector3(11.0, -0.5, 19.0), Vector3(62.0, 1.0, 70.0), "road", true)

	# Visual-only out-of-bounds extensions & distant vistas on all 4 cardinal sides (zero coplanar overlap)
	Greybox.add_bridge_buffer(landmarks, "VistaBridgeArx", Vector3(-42.0, 0.9, 0.0), Vector3(-1.0, 0.0, 0.0), 34.0, 12.0, 4.0, 0.6)
	Greybox.add_arx_distant_vista(landmarks, "VistaArxLucis", Vector3(-106.0, 0.0, 0.0))
	Greybox.add_road_buffer(landmarks, "VistaRoadVentus", Vector3(42.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0), 34.0, 11.0, 4.2, "grass", 148.0)
	Greybox.add_bastion_distant_vista(landmarks, "VistaBastionVentus", Vector3(76.0, 0.0, 0.0), PI * 0.5, false)
	Greybox.add_box(landmarks, "VistaDeckNorth", Vector3(11.0, -0.5, -65.0), Vector3(62.0, 1.0, 22.0), "road", false)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantNorth", Vector3(11.0, 0.0, -76.0), PI)
	Greybox.add_box(landmarks, "VistaDeckSouth", Vector3(11.0, -0.5, 65.0), Vector3(62.0, 1.0, 22.0), "road", false)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantSouth", Vector3(11.0, 0.0, 76.0), 0.0)

	# Outer forest strip outside east curtain wall (X: +37..+42)
	Greybox.add_box(ground, "OuterForestNorth", Vector3(39.5, 0.02, -40.0), Vector3(5.0, 0.06, 28.0), "grass", false)
	Greybox.add_box(ground, "OuterForestMid", Vector3(39.5, 0.02, -11.0), Vector3(5.0, 0.06, 10.0), "grass", false)
	Greybox.add_box(ground, "OuterForestSouth", Vector3(39.5, 0.02, 30.0), Vector3(5.0, 0.06, 48.0), "grass", false)

	# Quay walls & safety parapets along western Flumen Lucis (X = -20.0)
	Greybox.add_box(water_cliffs, "QuayWestNorth", Vector3(-20.0, -1.15, -40.0), Vector3(1.4, 2.2, 28.0), "cliff", true)
	Greybox.add_box(structures, "ParapetWestNorth", Vector3(-19.8, 0.65, -40.0), Vector3(0.7, 1.3, 28.0), "bridge", true)

	Greybox.add_box(water_cliffs, "QuayWestMid", Vector3(-20.0, -1.15, -11.0), Vector3(1.4, 2.2, 10.0), "cliff", true)
	Greybox.add_box(structures, "ParapetWestMid", Vector3(-19.8, 0.65, -11.0), Vector3(0.7, 1.3, 10.0), "bridge", true)

	Greybox.add_box(water_cliffs, "QuayWestSouth", Vector3(-20.0, -1.15, 30.0), Vector3(1.4, 2.2, 48.0), "cliff", true)
	Greybox.add_box(structures, "ParapetWestSouth", Vector3(-19.8, 0.65, 30.0), Vector3(0.7, 1.3, 48.0), "bridge", true)

	# Riverbanks & safety parapets along North (Z = -26) and South (Z = -16) of incoming eastern river
	for bank_z_raw in [-26.0, -16.0]:
		var bank_z: float = float(bank_z_raw)
		var suffix := "N" if bank_z < -20.0 else "S"
		var para_z: float = bank_z - 0.25 if bank_z < -20.0 else bank_z + 0.25
		Greybox.add_box(water_cliffs, "RiverBankW_%s" % suffix, Vector3(-16.9, -1.15, bank_z), Vector3(4.8, 2.2, 1.2), "cliff", true)
		Greybox.add_box(structures, "RiverParaW_%s" % suffix, Vector3(-16.975, 0.65, para_z), Vector3(4.95, 1.3, 0.6), "bridge", true)

		Greybox.add_box(water_cliffs, "RiverBankM_%s" % suffix, Vector3(5.25, -1.15, bank_z), Vector3(21.5, 2.2, 1.2), "cliff", true)
		Greybox.add_box(structures, "RiverParaM_%s" % suffix, Vector3(5.25, 0.65, para_z), Vector3(21.5, 1.3, 0.6), "bridge", true)

		Greybox.add_box(water_cliffs, "RiverBankE_%s" % suffix, Vector3(33.0, -1.15, bank_z), Vector3(18.0, 2.2, 1.2), "cliff", true)
		Greybox.add_box(structures, "RiverParaE_%s" % suffix, Vector3(33.0, 0.65, para_z), Vector3(18.0, 1.3, 0.6), "bridge", true)

	# Two Ring Road Bridges crossing incoming eastern river
	Greybox.add_box(ground, "InnerRiverBridge", Vector3(-10.0, -0.35, -21.0), Vector3(9.0, 0.7, 10.0), "bridge", true)
	Greybox.add_box(structures, "InnerRiverRailW", Vector3(-14.2, 0.65, -21.0), Vector3(0.6, 1.3, 10.0), "road", true)
	Greybox.add_box(structures, "InnerRiverRailE", Vector3(-5.8, 0.65, -21.0), Vector3(0.6, 1.3, 10.0), "road", true)

	Greybox.add_box(ground, "OuterRiverBridge", Vector3(20.0, -0.35, -21.0), Vector3(8.0, 0.7, 10.0), "bridge", true)
	Greybox.add_box(structures, "OuterRiverRailW", Vector3(16.3, 0.65, -21.0), Vector3(0.6, 1.3, 10.0), "road", true)
	Greybox.add_box(structures, "OuterRiverRailE", Vector3(23.7, 0.65, -21.0), Vector3(0.6, 1.3, 10.0), "road", true)

	# Pons Ventus Grand Bridge
	Greybox.add_ramp(ground, "PonsVentusDeck", Vector3(-20.0, 0.0, 0.0), Vector3(-42.0, 0.9, 0.0), 12.0, "bridge", 0.9)
	Greybox.add_ramp(ground, "PonsVentusGold", Vector3(-20.0, 0.04, 0.0), Vector3(-42.0, 0.94, 0.0), 4.0, "ceremonial", 0.04, false)
	Greybox.add_ramp(structures, "PonsVentusRailN", Vector3(-20.0, 1.15, -5.7), Vector3(-42.0, 2.05, -5.7), 0.7, "road", 1.3)
	Greybox.add_ramp(structures, "PonsVentusRailS", Vector3(-20.0, 1.15, 5.7), Vector3(-42.0, 2.05, 5.7), 0.7, "road", 1.3)
	for pier_x in [-26.0, -34.0]:
		Greybox.add_box(structures, "PonsPierN_%d" % int(pier_x), Vector3(pier_x, -1.2, -5.2), Vector3(2.2, 3.0, 1.8), "wall", false)
		Greybox.add_box(structures, "PonsPierS_%d" % int(pier_x), Vector3(pier_x, -1.2, 5.2), Vector3(2.2, 3.0, 1.8), "wall", false)
	Greybox.add_box(landmarks, "BridgeArchN", Vector3(-31.0, 1.8, -5.6), Vector3(2.4, 2.8, 1.8), "road", false)
	Greybox.add_overhead_box(landmarks, "BridgeArchNUpper", Vector3(-31.0, 5.8, -5.6), Vector3(2.4, 5.2, 1.8), "road")
	Greybox.add_box(landmarks, "BridgeArchS", Vector3(-31.0, 1.8, 5.6), Vector3(2.4, 2.8, 1.8), "road", false)
	Greybox.add_overhead_box(landmarks, "BridgeArchSUpper", Vector3(-31.0, 5.8, 5.6), Vector3(2.4, 5.2, 1.8), "road")
	Greybox.add_overhead_box(landmarks, "BridgeArchTop", Vector3(-31.0, 8.2, 0.0), Vector3(2.6, 1.6, 13.0), "ceremonial")
	Greybox.add_box(landmarks, "WingedStatueN", Vector3(-22.2, 3.4, -6.8), Vector3(2.4, 6.8, 2.4), "ceremonial", true)
	Greybox.add_box(landmarks, "WingedStatueS", Vector3(-22.2, 3.4, 6.8), Vector3(2.4, 6.8, 2.4), "ceremonial", true)
	Greybox.add_landmark_label(landmarks, "LabelPonsVentus", "Pons Ventus", Vector3(-31.0, 10.2, 0.0))

	# Ceremonial East-West Boulevard + Plaza Arcanum
	Greybox.add_box(ground, "EastWestBoulevard", Vector3(11.0, 0.02, 0.0), Vector3(62.0, 0.04, 4.4), "ceremonial", false)
	Greybox.add_cylinder(ground, "PlazaArcanumMedallion", Vector3(6.0, 0.06, 0.0), 6.5, 6.5, 0.04, "ceremonial", false, 28)
	Greybox.add_landmark_label(landmarks, "LabelPlazaArcanum", "Plaza Arcanum", Vector3(6.0, 4.0, 0.0))

	# Eastern Curtain Wall
	Greybox.add_box(structures, "CurtainWallNE", Vector3(35.5, 4.75, -40.0), Vector3(3.6, 9.5, 28.0), "wall", true)
	Greybox.add_box(structures, "RiverCulvertArchTop", Vector3(35.5, 6.25, -21.0), Vector3(3.8, 6.5, 10.0), "wall", false)
	Greybox.add_box(structures, "CurtainWallMid", Vector3(35.5, 4.75, -10.75), Vector3(3.6, 9.5, 10.5), "wall", true)
	Greybox.add_box(structures, "CurtainWallSE", Vector3(35.5, 4.75, 29.75), Vector3(3.6, 9.5, 48.5), "wall", true)
	Greybox.add_overhead_box(structures, "EastGateTop", Vector3(35.5, 8.4, 0.0), Vector3(4.0, 3.0, 13.0), "wall")
	Greybox.add_box(structures, "EastGateTowerN", Vector3(35.5, 7.0, -8.2), Vector3(5.2, 14.0, 5.0), "wall", true)
	Greybox.add_box(structures, "EastGateTowerS", Vector3(35.5, 7.0, 8.2), Vector3(5.2, 14.0, 5.0), "wall", true)

	# North-East Zone
	Greybox.add_box(ground, "GardenNorth", Vector3(12.0, 0.02, -40.0), Vector3(34.0, 0.05, 24.0), "grass", false)
	Greybox.add_box(landmarks, "PerpustakaanBase", Vector3(3.5, 5.5, -39.0), Vector3(14.0, 11.0, 12.0), "landmark", true)
	Greybox.add_cylinder(landmarks, "PerpustakaanDome", Vector3(3.5, 13.2, -39.0), 1.0, 5.6, 4.8, "crystal", false, 20)
	Greybox.add_landmark_label(landmarks, "LabelPerpustakaan", "Perpustakaan Kristal", Vector3(3.5, 17.4, -39.0), Color("#D9F4FF"))

	Greybox.add_resonantia_pavilion(landmarks, "PaviliunUtara", Vector3(24.0, 0.0, -39.0), 4.2)

	# South-East Zone
	Greybox.add_box(ground, "GardenSouthEast", Vector3(11.0, 0.02, 29.0), Vector3(38.0, 0.05, 42.0), "grass", false)

	Greybox.add_box(landmarks, "ArcanumSanctumHall", Vector3(5.5, 6.25, 17.5), Vector3(16.0, 12.5, 13.0), "landmark", true)
	Greybox.add_cylinder(landmarks, "ArcanumSanctumDome", Vector3(5.5, 14.8, 17.5), 1.2, 6.2, 5.2, "ceremonial", false, 20)
	Greybox.add_landmark_label(landmarks, "LabelArcanumHQ", "Arcanum Sanctum HQ", Vector3(5.5, 19.2, 17.5))

	Greybox.add_box(landmarks, "AsramaMuridLuar", Vector3(25.5, 4.5, 14.5), Vector3(11.5, 9.0, 10.0), "landmark", true)
	Greybox.add_box(landmarks, "AsramaRoof", Vector3(25.5, 9.6, 14.5), Vector3(12.2, 1.2, 10.8), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelAsrama", "Asrama Murid Luar", Vector3(25.5, 11.8, 14.5))

	Greybox.add_resonantia_pavilion(landmarks, "PaviliunSelatan", Vector3(4.5, 0.0, 38.5), 4.6)

	var east_houses := [
		[Vector3(26.5, 3.75, 29.0), Vector3(8.0, 7.5, 7.0)],
		[Vector3(26.5, 4.0, 39.5), Vector3(8.0, 8.0, 7.5)],
		[Vector3(16.5, 3.5, 46.5), Vector3(8.5, 7.0, 6.5)],
	]
	for i in range(east_houses.size()):
		var h: Array = east_houses[i]
		Greybox.add_box(structures, "HouseEast_%d" % i, h[0], h[1], "house", true)

	for x_pos in [-36.0, -26.0, -10.0, 6.0, 22.0, 30.0]:
		var y_base := 0.65 if x_pos < -30.0 else (0.25 if x_pos < -20.0 else 0.0)
		Greybox.add_crystal_lantern(landmarks, "LanternN_%d" % int(x_pos), Vector3(x_pos, y_base, -5.8))
		Greybox.add_crystal_lantern(landmarks, "LanternS_%d" % int(x_pos), Vector3(x_pos, y_base, 5.8))

	var east_trees := [
		Vector3(14.5, 0.0, -32.0), Vector3(29.0, 0.0, -31.0), Vector3(29.0, 0.0, -47.0),
		Vector3(-2.5, 0.0, 28.0), Vector3(13.5, 0.0, 31.0), Vector3(14.5, 0.0, 44.0),
	]
	for i in range(east_trees.size()):
		if i % 2 == 0:
			Greybox.add_garden_tree(landmarks, "EastGardenTree_%d" % i, east_trees[i], 1.1, false)
		else:
			Greybox.add_cypress_tree(landmarks, "EastCypress_%d" % i, east_trees[i], 1.15, false)
