@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Non-overlapping marble floor slabs leaving a recessed stairwell pocket in NW bay (X=-14.5..-7.5, Z=-20.0..-5.5)
	Greybox.add_box(ground, "AtriumFloorSouth", Vector3(0.0, -0.5, 9.25), Vector3(36.0, 1.0, 29.5), "marble_floor", true)
	Greybox.add_box(ground, "AtriumFloorNorthCenterEast", Vector3(5.25, -0.5, -14.75), Vector3(25.5, 1.0, 18.5), "marble_floor", true)
	Greybox.add_box(ground, "AtriumFloorNWEdge", Vector3(-16.25, -0.5, -14.75), Vector3(3.5, 1.0, 18.5), "marble_floor", true)
	Greybox.add_box(ground, "AtriumFloorNWBack", Vector3(-11.0, -0.5, -22.0), Vector3(7.0, 1.0, 4.0), "marble_floor", true)

	# Cross-axis ceremonial gold aisles connecting all 4 cardinal exterior doors (N, S, E, W)
	Greybox.add_box(ground, "CeremonialAisleNS", Vector3(0.0, 0.02, 0.0), Vector3(5.2, 0.04, 44.0), "carpet", false)
	Greybox.add_box(ground, "CeremonialAisleEW", Vector3(0.0, 0.02, 0.0), Vector3(32.0, 0.04, 4.8), "carpet", false)
	Greybox.add_cylinder(ground, "WingedStarMedallion", Vector3(0.0, 0.06, 0.0), 5.2, 5.2, 0.04, "ceremonial", false, 32)
	Greybox.add_landmark_label(landmarks, "LabelMedallion", "Atrium Lucis (1F)", Vector3(0.0, 4.8, 0.0))

	# NE Bay: Ascending Grand Stair to Council Chamber (2F)
	Greybox.add_ramp(ground, "StairUpCouncil", Vector3(11.0, 0.0, -5.5), Vector3(11.0, 2.42, -13.5), 5.6, "ceremonial", 0.7)
	Greybox.add_box(ground, "CouncilUpperLanding", Vector3(11.0, 1.2, -16.8), Vector3(6.8, 2.4, 6.6), "marble_floor", true)
	Greybox.add_box(structures, "CouncilLandingRailW", Vector3(7.7, 2.9, -16.8), Vector3(0.6, 1.0, 6.6), "road", true)
	Greybox.add_box(structures, "CouncilStairRailW", Vector3(7.7, 1.4, -9.5), Vector3(0.6, 2.8, 8.0), "road", true)
	Greybox.add_box(landmarks, "CouncilWingW", Vector3(8.4, 5.6, -19.8), Vector3(1.6, 4.2, 0.8), "ceremonial", false)
	Greybox.add_box(landmarks, "CouncilWingE", Vector3(13.6, 5.6, -19.8), Vector3(1.6, 4.2, 0.8), "ceremonial", false)
	Greybox.add_landmark_label(landmarks, "LabelStairCouncil", "Tangga Naik: Ruang Dewan (2F)", Vector3(11.0, 5.6, -16.5), Color("#FFEFA8"))

	# NW Bay: Recessed Descending Stair to Inner Sanctum Courtyard (B1)
	Greybox.add_ramp(ground, "StairDownCourtyard", Vector3(-11.0, 0.0, -5.5), Vector3(-11.0, -2.2, -13.5), 5.6, "road", 0.7)
	Greybox.add_box(ground, "CourtyardLowerLanding", Vector3(-11.0, -2.7, -16.8), Vector3(7.0, 1.0, 6.6), "marble_floor", true)
	Greybox.add_box(structures, "CourtyardWellRailE", Vector3(-7.3, 0.6, -12.8), Vector3(0.6, 1.2, 14.6), "road", true)
	Greybox.add_box(structures, "CourtyardWellRailW", Vector3(-14.7, 0.6, -12.8), Vector3(0.6, 1.2, 14.6), "road", true)
	Greybox.add_box(structures, "CourtyardWellBack", Vector3(-11.0, -0.6, -20.0), Vector3(7.6, 3.6, 0.6), "road", true)
	Greybox.add_landmark_label(landmarks, "LabelStairCourtyard", "Tangga Turun: Inner Courtyard (B1)", Vector3(-11.0, 2.8, -16.5), Color("#D9F4FF"))

	# Colonnade pillars framing central cross hall
	for px_raw in [-5.8, 5.8]:
		for pz_raw in [-14.0, -6.5, 6.5, 14.0]:
			var px: float = float(px_raw)
			var pz: float = float(pz_raw)
			Greybox.add_cylinder(structures, "Pillar_%d_%d" % [int(px), int(pz)], Vector3(px, 5.0, pz), 0.7, 0.8, 10.0, "road", true, 12)
			Greybox.add_box(landmarks, "Banner_%d_%d" % [int(px), int(pz)], Vector3(px, 5.2, pz + 0.9), Vector3(1.2, 3.0, 0.15), "ceremonial", false)

	# Perimeter walls with clean cardinal openings at N, S, E, W (South cutaway low for top-down camera)
	Greybox.add_box(structures, "NorthWallW", Vector3(-11.5, 5.5, -23.5), Vector3(13.0, 11.0, 1.4), "road", true)
	Greybox.add_box(structures, "NorthWallE", Vector3(11.5, 5.5, -23.5), Vector3(13.0, 11.0, 1.4), "road", true)
	Greybox.add_box(structures, "WestWallN", Vector3(-17.5, 5.0, -14.0), Vector3(1.4, 10.0, 20.0), "road", true)
	Greybox.add_box(structures, "WestWallS", Vector3(-17.5, 5.0, 14.0), Vector3(1.4, 10.0, 20.0), "road", true)
	Greybox.add_box(structures, "EastWallN", Vector3(17.5, 5.0, -14.0), Vector3(1.4, 10.0, 20.0), "road", true)
	Greybox.add_box(structures, "EastWallS", Vector3(17.5, 5.0, 14.0), Vector3(1.4, 10.0, 20.0), "road", true)
	Greybox.add_box(structures, "SouthWallCutW", Vector3(-11.5, 0.9, 23.5), Vector3(13.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthWallCutE", Vector3(11.5, 0.9, 23.5), Vector3(13.0, 1.8, 1.2), "wall", true)

	# Crystal lanterns flanking cardinal axes
	for lz_raw in [12.0, -12.0]:
		var lz: float = float(lz_raw)
		Greybox.add_crystal_lantern(landmarks, "LanternW_%d" % int(lz), Vector3(-4.2, 0.0, lz))
		Greybox.add_crystal_lantern(landmarks, "LanternE_%d" % int(lz), Vector3(4.2, 0.0, lz))
