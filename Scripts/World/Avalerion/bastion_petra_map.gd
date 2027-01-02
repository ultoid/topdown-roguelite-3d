@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Base ground: northern bastion courtyard (marble) and southern Mandala plains (grass)
	Greybox.add_box(ground, "CourtyardFloor", Vector3(0.0, -0.5, -10.5), Vector3(66.0, 1.0, 33.0), "road", true)
	Greybox.add_box(ground, "SouthernPlains", Vector3(0.0, -0.5, 16.5), Vector3(66.0, 1.0, 21.0), "grass", true)

	# Out-of-bounds terrain skirts & distant vistas (West/East plains, North Quadrant South, South Mandala plains)
	Greybox.add_box(landmarks, "OuterSkirtWest", Vector3(-68.0, -0.5, 0.0), Vector3(70.0, 1.0, 130.0), "grass", false)
	Greybox.add_box(landmarks, "OuterSkirtEast", Vector3(68.0, -0.5, 0.0), Vector3(70.0, 1.0, 130.0), "grass", false)
	Greybox.add_road_buffer(landmarks, "VistaRoadNorth", Vector3(0.0, 0.0, -27.0), Vector3(0.0, 0.0, -1.0), 34.0, 11.0, 3.4, "road", 120.0)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantSouth", Vector3(0.0, 0.0, -61.0), PI)
	Greybox.add_road_buffer(landmarks, "VistaRoadSouth", Vector3(0.0, 0.0, 27.0), Vector3(0.0, 0.0, 1.0), 34.0, 11.0, 3.2, "grass", 140.0)
	Greybox.add_world_horizon_vista(landmarks, "VistaMandala", Vector3(0.0, 0.0, 61.0), 0.0, "mandala")

	# Central approach boulevard from Mandala straight through double gate to Quadrant South (4 cm layering)
	Greybox.add_box(ground, "ApproachRoad", Vector3(0.0, 0.02, 16.5), Vector3(11.0, 0.04, 21.0), "road", false)
	Greybox.add_box(ground, "CeremonialStrip", Vector3(0.0, 0.06, 0.0), Vector3(3.2, 0.04, 53.0), "ceremonial", false)

	# Southern fortified bastion curtain wall (Z = +5.5)
	Greybox.add_box(structures, "SouthWallWest", Vector3(-19.5, 4.0, 5.5), Vector3(27.0, 8.0, 3.6), "wall", true)
	Greybox.add_box(structures, "SouthWallEast", Vector3(19.5, 4.0, 5.5), Vector3(27.0, 8.0, 3.6), "wall", true)
	Greybox.add_box(structures, "SouthGateCrestW", Vector3(-7.6, 12.2, 5.5), Vector3(2.2, 1.4, 2.2), "ceremonial", false)
	Greybox.add_box(structures, "SouthGateCrestE", Vector3(7.6, 12.2, 5.5), Vector3(2.2, 1.4, 2.2), "ceremonial", false)

	# Twin gate towers + outer bastion corner towers
	Greybox.add_box(structures, "GateTowerWest", Vector3(-7.6, 5.75, 5.5), Vector3(5.2, 11.5, 5.4), "wall", true)
	Greybox.add_box(structures, "GateTowerEast", Vector3(7.6, 5.75, 5.5), Vector3(5.2, 11.5, 5.4), "wall", true)
	Greybox.add_box(structures, "CornerTowerSW", Vector3(-29.5, 6.25, 5.5), Vector3(6.5, 12.5, 6.5), "wall", true)
	Greybox.add_box(structures, "CornerTowerSE", Vector3(29.5, 6.25, 5.5), Vector3(6.5, 12.5, 6.5), "wall", true)

	# Side bastion perimeter walls enclosing courtyard (East & West)
	Greybox.add_box(structures, "SideWallWest", Vector3(-31.2, 4.25, -11.0), Vector3(3.6, 8.5, 32.0), "wall", true)
	Greybox.add_box(structures, "SideWallEast", Vector3(31.2, 4.25, -11.0), Vector3(3.6, 8.5, 32.0), "wall", true)

	# Inner north gate framing passage into Quadrant South (Z = -24.0)
	Greybox.add_box(structures, "NorthWallWest", Vector3(-19.5, 4.0, -24.0), Vector3(27.0, 8.0, 3.2), "wall", true)
	Greybox.add_box(structures, "NorthWallEast", Vector3(19.5, 4.0, -24.0), Vector3(27.0, 8.0, 3.2), "wall", true)

	# Checkpoint guard posts right inside the south gate
	Greybox.add_box(landmarks, "PosPemeriksaanBarat", Vector3(-8.2, 2.4, -1.5), Vector3(4.6, 4.8, 4.6), "landmark", true)
	Greybox.add_box(landmarks, "PosPemeriksaanTimur", Vector3(8.2, 2.4, -1.5), Vector3(4.6, 4.8, 4.6), "landmark", true)
	Greybox.add_landmark_label(landmarks, "LabelCheckpoint", "Pos Pemeriksaan Surat Izin", Vector3(0.0, 6.8, -1.5))

	# West courtyard: Ksatria Terra Shield Training Yard
	Greybox.add_box(ground, "TrainingPad", Vector3(-19.5, 0.02, -12.5), Vector3(16.0, 0.04, 15.0), "bridge", false)
	Greybox.add_cylinder(ground, "TrainingRing", Vector3(-19.5, 0.06, -12.5), 5.0, 5.0, 0.04, "ceremonial", false, 24)
	Greybox.add_box(structures, "ShieldRackA", Vector3(-26.0, 0.9, -18.0), Vector3(3.5, 1.8, 1.2), "house", true)
	Greybox.add_box(structures, "ShieldRackB", Vector3(-13.0, 0.9, -18.0), Vector3(3.5, 1.8, 1.2), "house", true)
	Greybox.add_landmark_label(landmarks, "LabelTerra", "Lapangan Latih Ksatria Terra", Vector3(-19.5, 4.2, -12.5))

	# East courtyard: Bastion Petra Command Hall & Barracks
	Greybox.add_box(landmarks, "CommandHall", Vector3(20.0, 5.0, -13.0), Vector3(12.5, 10.0, 11.0), "landmark", true)
	Greybox.add_box(landmarks, "CommandHallRoof", Vector3(20.0, 10.6, -13.0), Vector3(13.2, 1.2, 11.8), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelCommand", "Pos Komando Bastion Petra", Vector3(20.0, 12.8, -13.0))

	for z_pos in [-18.0, -10.0, -2.0, 11.0, 18.0]:
		Greybox.add_crystal_lantern(landmarks, "LanternW_%d" % int(z_pos), Vector3(-5.8, 0.0, z_pos))
		Greybox.add_crystal_lantern(landmarks, "LanternE_%d" % int(z_pos), Vector3(5.8, 0.0, z_pos))

	var petra_trees := [
		Vector3(-15.0, 0.0, 13.0), Vector3(-24.0, 0.0, 18.0), Vector3(-19.0, 0.0, 22.0),
		Vector3(15.0, 0.0, 13.0), Vector3(24.0, 0.0, 18.0), Vector3(19.0, 0.0, 22.0),
	]
	for i in range(petra_trees.size()):
		if i % 2 == 0:
			Greybox.add_cypress_tree(landmarks, "PetraCypress_%d" % i, petra_trees[i], 1.15, true)
		else:
			Greybox.add_garden_tree(landmarks, "PetraTree_%d" % i, petra_trees[i], 1.15, true)
