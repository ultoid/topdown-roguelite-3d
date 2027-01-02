@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# West bastion marble courtyard (X: -27..+6) and East Astradipa forest edge (X: +6..+27)
	Greybox.add_box(ground, "BastionCourtyard", Vector3(-10.5, -0.5, 0.0), Vector3(33.0, 1.0, 66.0), "road", true)
	Greybox.add_box(ground, "AstradipaEdge", Vector3(16.5, -0.5, 0.0), Vector3(21.0, 1.0, 66.0), "grass", true)

	# Out-of-bounds terrain skirts & distant vistas (North/South meadows, West Quadrant East, East Astradipa forest)
	Greybox.add_box(landmarks, "OuterSkirtNorth", Vector3(0.0, -0.5, -68.0), Vector3(130.0, 1.0, 70.0), "grass", false)
	Greybox.add_box(landmarks, "OuterSkirtSouth", Vector3(0.0, -0.5, 68.0), Vector3(130.0, 1.0, 70.0), "grass", false)
	Greybox.add_road_buffer(landmarks, "VistaRoadWest", Vector3(-27.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), 34.0, 11.0, 3.4, "road", 120.0)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantEast", Vector3(-61.0, 0.0, 0.0), -PI * 0.5)
	Greybox.add_road_buffer(landmarks, "VistaRoadEast", Vector3(27.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0), 34.0, 11.0, 3.2, "grass", 140.0)
	Greybox.add_world_horizon_vista(landmarks, "VistaAstradipa", Vector3(61.0, 0.0, 0.0), PI * 0.5, "astradipa")

	# East-West ceremonial approach road from Astradipa straight to Quadrant East (4 cm layering)
	Greybox.add_box(ground, "ApproachRoad", Vector3(16.5, 0.02, 0.0), Vector3(21.0, 0.04, 11.0), "road", false)
	Greybox.add_box(ground, "CeremonialStrip", Vector3(0.0, 0.06, 0.0), Vector3(53.0, 0.04, 3.2), "ceremonial", false)

	# Vertical North-South Curtain Wall (X = +5.5) with East Gate opening (Z: -5..+5)
	Greybox.add_box(structures, "EastWallNorth", Vector3(5.5, 4.5, -19.5), Vector3(3.6, 9.0, 27.0), "wall", true)
	Greybox.add_box(structures, "EastWallSouth", Vector3(5.5, 4.5, 19.5), Vector3(3.6, 9.0, 27.0), "wall", true)
	Greybox.add_overhead_box(structures, "EastGateLintel", Vector3(5.5, 8.0, 0.0), Vector3(3.8, 3.0, 12.0), "wall")
	Greybox.add_overhead_box(structures, "EastGateCrest", Vector3(5.5, 10.1, 0.0), Vector3(1.2, 1.4, 5.0), "ceremonial")

	# Twin gate towers + corner towers
	Greybox.add_box(structures, "GateTowerN", Vector3(5.5, 6.75, -7.6), Vector3(5.4, 13.5, 5.2), "wall", true)
	Greybox.add_box(structures, "GateTowerS", Vector3(5.5, 6.75, 7.6), Vector3(5.4, 13.5, 5.2), "wall", true)
	Greybox.add_box(structures, "CornerTowerNE", Vector3(5.5, 6.25, -29.5), Vector3(6.5, 12.5, 6.5), "wall", true)
	Greybox.add_box(structures, "CornerTowerSE", Vector3(5.5, 6.25, 29.5), Vector3(6.5, 12.5, 6.5), "wall", true)

	# North & South perimeter walls enclosing bastion courtyard
	Greybox.add_box(structures, "SideWallNorth", Vector3(-8.7, 4.25, -31.2), Vector3(27.4, 8.5, 3.6), "wall", true)
	Greybox.add_box(structures, "SideWallSouth", Vector3(-8.7, 4.25, 31.2), Vector3(27.4, 8.5, 3.6), "wall", true)

	# West inner gate framing passage into Quadrant East (X = -24.0)
	Greybox.add_box(structures, "WestWallNorth", Vector3(-24.0, 4.25, -19.5), Vector3(3.2, 8.5, 27.0), "wall", true)
	Greybox.add_box(structures, "WestWallSouth", Vector3(-24.0, 4.25, 19.5), Vector3(3.2, 8.5, 27.0), "wall", true)
	Greybox.add_overhead_box(structures, "WestGateLintel", Vector3(-24.0, 7.8, 0.0), Vector3(3.4, 2.8, 12.0), "wall")

	# North Courtyard: Octagonal Griffin Landing Pad
	Greybox.add_cylinder(ground, "GriffinPadBase", Vector3(-10.0, 0.3, -17.5), 8.2, 8.2, 0.6, "bridge", true, 8)
	Greybox.add_cylinder(ground, "GriffinPadRing", Vector3(-10.0, 0.625, -17.5), 6.2, 6.2, 0.05, "ceremonial", false, 8)
	Greybox.add_ramp(ground, "GriffinPadRamp", Vector3(-10.0, 0.0, -6.3), Vector3(-10.0, 0.62, -9.3), 5.0, "road", 0.5)
	for i in range(4):
		var ang := PI * 0.25 + float(i) * PI * 0.5
		var beacon_pos := Vector3(-10.0 + cos(ang) * 7.4, 0.6, -17.5 + sin(ang) * 7.4)
		Greybox.add_crystal_lantern(landmarks, "GriffinBeacon_%d" % i, beacon_pos)
	Greybox.add_landmark_label(landmarks, "LabelGriffinPad", "Landasan Griffin Ksatria Zephyrus", Vector3(-10.0, 5.2, -17.5))

	# South Courtyard: Wind-Sheltered Courier Seal Checkpoint & Zephyrus Command Hall
	Greybox.add_box(landmarks, "WindBreakWallW", Vector3(-18.5, 2.5, 17.5), Vector3(1.4, 5.0, 14.0), "wall", true)
	Greybox.add_box(landmarks, "WindBreakWallS", Vector3(-9.4, 2.5, 24.5), Vector3(16.8, 5.0, 1.4), "wall", true)
	Greybox.add_box(landmarks, "CourierCheckpoint", Vector3(-12.5, 2.8, 12.5), Vector3(6.5, 5.6, 5.0), "house", true)
	Greybox.add_box(landmarks, "VentusCommandHall", Vector3(-6.0, 5.0, 19.5), Vector3(10.0, 10.0, 9.0), "landmark", true)
	Greybox.add_box(landmarks, "VentusCommandRoof", Vector3(-6.0, 10.6, 19.5), Vector3(10.8, 1.2, 9.8), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelCourier", "Pos Segel Kurir & Komando Ventus", Vector3(-8.5, 12.8, 18.0))

	# Stylized Astradipa forest canopy trees outside East Wall
	var tree_spots := [
		Vector3(14.5, 0.0, -14.0), Vector3(21.0, 0.0, -21.0), Vector3(15.0, 0.0, -26.0),
		Vector3(14.5, 0.0, 14.0), Vector3(21.0, 0.0, 21.0), Vector3(15.0, 0.0, 26.0),
	]
	for i in range(tree_spots.size()):
		var tp: Vector3 = tree_spots[i]
		if i % 2 == 0:
			Greybox.add_garden_tree(structures, "AstradipaTree_%d" % i, tp, 1.3, true)
		else:
			Greybox.add_cypress_tree(structures, "AstradipaCypress_%d" % i, tp, 1.25, true)

	for x_pos in [-18.0, -10.0, -2.0, 11.0, 18.0]:
		Greybox.add_crystal_lantern(landmarks, "LanternN_%d" % int(x_pos), Vector3(x_pos, 0.0, -5.8))
		Greybox.add_crystal_lantern(landmarks, "LanternS_%d" % int(x_pos), Vector3(x_pos, 0.0, 5.8))
