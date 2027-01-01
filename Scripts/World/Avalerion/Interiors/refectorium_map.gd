@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Sunlit open-air colonnaded Refectorium overlooking Flumen Lucis (36 x 27 m, matching Refectorium concept art)
	Greybox.add_box(water_cliffs, "RiverOverlook", Vector3(0.0, -2.2, -16.5), Vector3(44.0, 0.4, 14.0), "water", false)
	Greybox.add_box(ground, "DiningFloor", Vector3(0.0, -0.5, 2.0), Vector3(36.0, 1.0, 23.0), "marble_floor", true)

	# Open arched north colonnade balcony overlooking river
	Greybox.add_box(structures, "NorthBalustrade", Vector3(0.0, 0.65, -9.2), Vector3(36.0, 1.3, 0.8), "road", true)
	for px_raw in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		var px: float = float(px_raw)
		Greybox.add_cylinder(structures, "ArcadePillar_%d" % int(px), Vector3(px, 4.2, -9.2), 0.55, 0.65, 8.4, "road", true, 10)
		Greybox.add_box(landmarks, "ArcadeBanner_%d" % int(px), Vector3(px, 5.2, -8.5), Vector3(1.2, 2.8, 0.14), "ceremonial", false)

	# Six long communal wooden & marble dining tables with benches (2 rows x 3 columns)
	for tx_raw in [-10.0, 0.0, 10.0]:
		var tx: float = float(tx_raw)
		for tz_raw in [-3.5, 4.5]:
			var tz: float = float(tz_raw)
			var tag := "%d_%d" % [int(tx), int(tz)]
			Greybox.add_box(landmarks, "Table_%s" % tag, Vector3(tx, 0.6, tz), Vector3(6.4, 0.95, 2.2), "marble_floor", true)
			Greybox.add_box(structures, "BenchN_%s" % tag, Vector3(tx, 0.35, tz - 1.65), Vector3(6.0, 0.55, 0.75), "wood", true)
			Greybox.add_box(structures, "BenchS_%s" % tag, Vector3(tx, 0.35, tz + 1.65), Vector3(6.0, 0.55, 0.75), "wood", true)
	Greybox.add_landmark_label(landmarks, "LabelDining", "Balai Jamuan Umum Refectorium", Vector3(0.0, 4.2, -3.5))

	# East Kitchen & Bread/Stew Serving Counter
	Greybox.add_box(landmarks, "ServingCounter", Vector3(15.2, 0.65, 1.0), Vector3(2.4, 1.3, 14.0), "wood", true)
	Greybox.add_landmark_label(landmarks, "LabelKitchen", "Meja Hidangan Umum", Vector3(15.2, 3.2, 1.0))

	# Side walls & cutaway south entrance wall
	Greybox.add_box(structures, "WestWall", Vector3(-17.5, 4.2, 2.0), Vector3(1.2, 8.4, 23.0), "road", true)
	Greybox.add_box(structures, "EastWall", Vector3(17.5, 4.2, 2.0), Vector3(1.2, 8.4, 23.0), "road", true)
	Greybox.add_box(structures, "SouthCutW", Vector3(-11.5, 0.9, 13.0), Vector3(13.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthCutE", Vector3(11.5, 0.9, 13.0), Vector3(13.0, 1.8, 1.2), "wall", true)

	for lx_raw in [-11.0, 11.0]:
		var lx: float = float(lx_raw)
		Greybox.add_crystal_lantern(landmarks, "Lantern_%d" % int(lx), Vector3(lx, 0.0, 10.0))
