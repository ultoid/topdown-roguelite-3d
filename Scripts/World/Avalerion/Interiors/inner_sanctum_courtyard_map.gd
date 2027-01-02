@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Non-overlapping sunken courtyard base (leaving South center cutout X=-3.2..+3.2, Z=+11.5..+19.5 for descending Prison stair)
	Greybox.add_box(ground, "LowerCourtyardMain", Vector3(0.0, -0.5, -2.0), Vector3(39.0, 1.0, 27.0), "marble_floor", true)
	Greybox.add_box(ground, "LowerCourtyardSouthW", Vector3(-11.35, -0.5, 15.5), Vector3(16.3, 1.0, 8.0), "marble_floor", true)
	Greybox.add_box(ground, "LowerCourtyardSouthE", Vector3(11.35, -0.5, 15.5), Vector3(16.3, 1.0, 8.0), "marble_floor", true)

	# Descending stone stair in South center leading down to Penjara (B2)
	Greybox.add_ramp(ground, "PrisonStairDown", Vector3(0.0, 0.0, 11.5), Vector3(0.0, -1.82, 16.0), 5.4, "bridge", 0.6)
	Greybox.add_box(ground, "PrisonLowerLanding", Vector3(0.0, -2.3, 17.8), Vector3(6.4, 1.0, 3.8), "cliff", true)
	Greybox.add_box(structures, "PrisonStairRailW", Vector3(-3.0, 0.5, 15.4), Vector3(0.6, 1.0, 7.6), "wall", true)
	Greybox.add_box(structures, "PrisonStairRailE", Vector3(3.0, 0.5, 15.4), Vector3(0.6, 1.0, 7.6), "wall", true)
	Greybox.add_landmark_label(landmarks, "LabelStairPrison", "Tangga Turun: Penjara (B2)", Vector3(0.0, 2.2, 16.2), Color("#E2C98A"))

	# Elevated mirror pool rim & water
	Greybox.add_cylinder(water_cliffs, "MirrorPoolRim", Vector3(0.0, 0.04, -1.0), 8.5, 8.5, 0.08, "road", false, 24)
	Greybox.add_cylinder(water_cliffs, "MirrorPoolWater", Vector3(0.0, 0.10, -1.0), 8.1, 8.1, 0.06, "pavilion", false, 24)
	# Central domed pavilion gazebo (accessible via south stone causeway)
	Greybox.add_ramp(ground, "GazeboCauseway", Vector3(0.0, 0.0, 10.0), Vector3(0.0, 0.66, 2.45), 3.8, "road", 0.4)
	Greybox.add_resonantia_pavilion(landmarks, "SanctumGazebo", Vector3(0.0, 0.0, -1.0), 4.6, true)

	# Upper Colonnaded Gallery (Y = +2.4 m, leading North up to Atrium Lucis 1F)
	Greybox.add_box(ground, "UpperGalleryNorth", Vector3(0.0, 1.2, -15.5), Vector3(39.0, 2.4, 8.0), "marble_floor", true)
	Greybox.add_box(ground, "UpperGalleryWest", Vector3(-16.0, 1.2, 0.5), Vector3(7.0, 2.4, 24.0), "marble_floor", true)
	Greybox.add_box(ground, "UpperGalleryEast", Vector3(16.0, 1.2, 0.5), Vector3(7.0, 2.4, 24.0), "marble_floor", true)

	# Twin Symmetrical Grand Stair-Ramps reaching Y=+2.4 at the StairLanding edge (Z=+0.5)
	Greybox.add_ramp(ground, "GrandStairWest", Vector3(-10.8, 0.0, 9.5), Vector3(-10.8, 2.45, 0.35), 3.6, "road", 0.6)
	Greybox.add_ramp(ground, "GrandStairEast", Vector3(10.8, 0.0, 9.5), Vector3(10.8, 2.45, 0.35), 3.6, "road", 0.6)
	# Connecting landings cleanly flush with UpperGalleryWest/East (X = ±12.5..±9.0)
	Greybox.add_box(ground, "StairLandingW", Vector3(-10.75, 1.2, -5.5), Vector3(3.5, 2.4, 12.0), "marble_floor", true)
	Greybox.add_box(ground, "StairLandingE", Vector3(10.75, 1.2, -5.5), Vector3(3.5, 2.4, 12.0), "marble_floor", true)

	# Safety balustrades along Upper Gallery overlooking the pool
	Greybox.add_box(structures, "UpperRailN", Vector3(0.0, 3.0, -11.7), Vector3(17.8, 1.2, 0.6), "road", true)
	Greybox.add_box(structures, "UpperRailW", Vector3(-12.8, 3.0, 6.5), Vector3(0.6, 1.2, 12.0), "road", true)
	Greybox.add_box(structures, "UpperRailE", Vector3(12.8, 3.0, 6.5), Vector3(0.6, 1.2, 12.0), "road", true)

	# Twin Waterfalls cascading from North Upper Gallery arches into the Mirror Pool
	Greybox.add_box(water_cliffs, "CourtyardWaterfallW", Vector3(-5.2, 1.1, -11.0), Vector3(2.8, 2.8, 1.0), "waterfall", false)
	Greybox.add_box(water_cliffs, "CourtyardWaterfallE", Vector3(5.2, 1.1, -11.0), Vector3(2.8, 2.8, 1.0), "waterfall", false)

	# Hanging Radiant Blessing Crystal on East Upper Colonnade (matching Budaya concept art)
	Greybox.add_cylinder(landmarks, "BlessingCrystal", Vector3(16.0, 5.4, 2.0), 0.75, 0.75, 2.2, "crystal", false, 8)
	Greybox.add_landmark_label(landmarks, "LabelBlessing", "Kristal Pemberkatan Prabha", Vector3(16.0, 7.6, 2.0), Color("#D9F4FF"))

	# Upper colonnade pillars & perimeter walls (South cutaway low for top-down camera)
	for x_raw in [-14.0, -7.0, 7.0, 14.0]:
		var px: float = float(x_raw)
		Greybox.add_cylinder(structures, "NorthCol_%d" % int(px), Vector3(px, 6.2, -17.6), 0.6, 0.7, 7.6, "road", false, 10)
	Greybox.add_box(structures, "NorthWallW", Vector3(-12.0, 6.2, -19.0), Vector3(15.0, 7.6, 1.2), "road", true)
	Greybox.add_box(structures, "NorthWallE", Vector3(12.0, 6.2, -19.0), Vector3(15.0, 7.6, 1.2), "road", true)
	Greybox.add_box(structures, "WestWall", Vector3(-19.0, 6.2, 0.55), Vector3(1.2, 7.6, 37.9), "road", true)
	Greybox.add_box(structures, "EastWall", Vector3(19.0, 6.2, 0.55), Vector3(1.2, 7.6, 37.9), "road", true)
	Greybox.add_box(structures, "SouthCutW", Vector3(-12.5, 0.9, 19.0), Vector3(14.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthCutE", Vector3(12.5, 0.9, 19.0), Vector3(14.0, 1.8, 1.2), "wall", true)
