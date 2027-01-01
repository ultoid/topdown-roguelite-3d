@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Western Sea surrounding the entire island bastion (66 x 66 m at Y = -2.0 m)
	Greybox.add_box(water_cliffs, "WesternSea", Vector3(0.0, -2.2, 0.0), Vector3(66.0, 0.4, 66.0), "water", false)

	# Central Sea-Fortress Island Deck (X: -19..+17, Z: -18..+18, Y = 0.0 m)
	Greybox.add_box(water_cliffs, "IslandRockBase", Vector3(-1.0, -1.5, 0.0), Vector3(38.0, 2.2, 38.0), "cliff", false)
	Greybox.add_box(ground, "IslandFortDeck", Vector3(-1.0, -0.5, 0.0), Vector3(36.0, 1.0, 36.0), "road", true)

	# East Causeway (exact X: +17..+33 span, edge-to-edge with IslandFortDeck)
	Greybox.add_box(ground, "EastCauseway", Vector3(25.0, -0.45, 0.0), Vector3(16.0, 0.9, 12.0), "bridge", true)
	Greybox.add_box(structures, "EastCausewayRailN", Vector3(25.0, 0.65, -5.7), Vector3(16.0, 1.3, 0.7), "road", true)
	Greybox.add_box(structures, "EastCausewayRailS", Vector3(25.0, 0.65, 5.7), Vector3(16.0, 1.3, 0.7), "road", true)

	# West Sea-Gate Logistics Jetty (exact X: -33..-19 span, edge-to-edge with IslandFortDeck)
	Greybox.add_box(ground, "WestJetty", Vector3(-26.0, -0.45, 0.0), Vector3(14.0, 0.9, 10.0), "bridge", true)
	Greybox.add_box(structures, "WestJettyRailN", Vector3(-26.0, 0.65, -4.7), Vector3(14.0, 1.3, 0.7), "road", true)
	Greybox.add_box(structures, "WestJettyRailS", Vector3(-26.0, 0.65, 4.7), Vector3(14.0, 1.3, 0.7), "road", true)

	# Central East-West Ceremonial Harbor Strip
	Greybox.add_box(ground, "HarborAxisGold", Vector3(0.0, 0.03, 0.0), Vector3(64.0, 0.04, 3.4), "ceremonial", false)

	# Fortress Perimeter Walls & 4 Corner Sea-Bastion Towers enclosing the Island
	# North & South sea walls (Z = ±17.2)
	Greybox.add_box(structures, "FortWallNorth", Vector3(-1.0, 4.25, -17.2), Vector3(36.0, 8.5, 2.8), "wall", true)
	Greybox.add_box(structures, "FortWallSouth", Vector3(-1.0, 4.25, 17.2), Vector3(36.0, 8.5, 2.8), "wall", true)
	# East wall with harbor gate opening (Z: -5.5..+5.5)
	Greybox.add_box(structures, "FortWallEastN", Vector3(16.2, 4.25, -10.65), Vector3(2.8, 8.5, 10.3), "wall", true)
	Greybox.add_box(structures, "FortWallEastS", Vector3(16.2, 4.25, 10.65), Vector3(2.8, 8.5, 10.3), "wall", true)
	Greybox.add_overhead_box(structures, "FortEastGateTop", Vector3(16.2, 7.6, 0.0), Vector3(3.2, 2.8, 12.0), "wall")
	# West sea-wall with jetty gate opening (Z: -4.8..+4.8)
	Greybox.add_box(structures, "FortWallWestN", Vector3(-18.2, 4.25, -10.65), Vector3(2.8, 8.5, 10.3), "wall", true)
	Greybox.add_box(structures, "FortWallWestS", Vector3(-18.2, 4.25, 10.65), Vector3(2.8, 8.5, 10.3), "wall", true)
	Greybox.add_overhead_box(structures, "FortWestGateTop", Vector3(-18.2, 7.6, 0.0), Vector3(3.2, 2.8, 11.0), "wall")
	# 4 Corner Fortress Towers
	for cx_raw in [-17.5, 15.5]:
		var cx: float = float(cx_raw)
		for cz_raw in [-16.5, 16.5]:
			var cz: float = float(cz_raw)
			Greybox.add_box(structures, "CornerTower_%d_%d" % [int(cx), int(cz)], Vector3(cx, 6.5, cz), Vector3(5.2, 13.0, 5.2), "wall", true)

	# Two Curved/Angled Breakwater Arms with Crystal Lighthouses (matching Map & Panorama Concept Art!)
	for side_raw in [-1.0, 1.0]:
		var side: float = float(side_raw)
		var stag := "North" if side < 0.0 else "South"
		# Outer breakwater mole extending west into the sea
		Greybox.add_box(structures, "BreakwaterArm_%s" % stag, Vector3(2.0, -0.5, side * 27.5), Vector3(48.0, 3.2, 4.2), "wall", false)
		var tip_arm := Greybox.add_box(structures, "BreakwaterTip_%s" % stag, Vector3(-24.0, -0.44, side * 22.0), Vector3(4.2, 3.2, 13.0), "wall", false)
		tip_arm.rotation.y = side * 0.45
		# Crystal Lighthouse (Mercusuar Kristal) at tip of each breakwater arm
		var lh_pos := Vector3(-26.5, 0.0, side * 16.5)
		Greybox.add_cylinder(landmarks, "LighthouseBase_%s" % stag, lh_pos + Vector3(0.0, 7.5, 0.0), 2.0, 2.8, 15.0, "road", false, 12)
		Greybox.add_cylinder(landmarks, "LighthouseBeacon_%s" % stag, lh_pos + Vector3(0.0, 16.5, 0.0), 1.6, 1.6, 3.0, "crystal", false, 12)
		Greybox.add_cylinder(landmarks, "LighthouseCap_%s" % stag, lh_pos + Vector3(0.0, 19.0, 0.0), 0.2, 2.0, 2.2, "ceremonial", false, 12)
		Greybox.add_landmark_label(landmarks, "LabelLighthouse_%s" % stag, "Mercusuar Kristal (%s)" % stag, lh_pos + Vector3(0.0, 21.8, 0.0), Color("#D9F4FF"))

		# Moored logistics ship sheltered inside breakwater channel
		Greybox.add_box(landmarks, "HarborShipHull_%s" % stag, Vector3(4.0, -1.3, side * 22.5), Vector3(9.0, 1.5, 3.2), "house", false)
		Greybox.add_box(landmarks, "HarborShipSail_%s" % stag, Vector3(4.0, 2.2, side * 22.5), Vector3(0.25, 3.8, 3.6), "crystal", false)

	# Inside Island Fortress: North = Pos Pengawas Ksatria Aqua | South = Tambatan Kapal Logistik
	Greybox.add_box(landmarks, "AquaCommandKeep", Vector3(-1.5, 5.0, -10.5), Vector3(14.0, 10.0, 8.5), "landmark", true)
	Greybox.add_box(landmarks, "AquaCommandRoof", Vector3(-1.5, 10.6, -10.5), Vector3(14.8, 1.2, 9.3), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelAqua", "Pos Pengawas Ksatria Aqua", Vector3(-1.5, 13.0, -10.5))

	Greybox.add_box(ground, "LogisticsBerthPad", Vector3(-1.5, 0.03, 10.0), Vector3(20.0, 0.06, 9.5), "bridge", false)
	Greybox.add_box(structures, "PortCrateA", Vector3(-9.0, 1.0, 11.5), Vector3(3.8, 2.0, 3.0), "house", true)
	Greybox.add_box(structures, "PortCrateB", Vector3(6.0, 1.0, 11.5), Vector3(4.2, 2.0, 3.2), "house", true)
	Greybox.add_landmark_label(landmarks, "LabelBerth", "Tambatan Kapal Logistik", Vector3(-1.5, 4.4, 10.0))

	# Prabha Crystal lanterns along island axis and causeways
	for x_pos_raw in [-26.0, -12.0, 0.0, 10.0, 22.0, 29.0]:
		var x_pos: float = float(x_pos_raw)
		Greybox.add_crystal_lantern(landmarks, "LanternN_%d" % int(x_pos), Vector3(x_pos, 0.0, -4.4))
		Greybox.add_crystal_lantern(landmarks, "LanternS_%d" % int(x_pos), Vector3(x_pos, 0.0, 4.4))
