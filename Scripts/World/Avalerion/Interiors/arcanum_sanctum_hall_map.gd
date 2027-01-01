@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Arcanum Sanctum Grand Light Magic Lecture Hall (36 x 36 m)
	Greybox.add_box(ground, "HallFloor", Vector3(0.0, -0.5, 0.0), Vector3(36.0, 1.0, 36.0), "marble_floor", true)
	Greybox.add_cylinder(ground, "ArcaneCircleOuter", Vector3(0.0, 0.02, -1.0), 9.5, 9.5, 0.04, "ceremonial", false, 32)
	Greybox.add_cylinder(ground, "ArcaneCircleInner", Vector3(0.0, 0.06, -1.0), 7.8, 7.8, 0.04, "pavilion", false, 32)

	# Central Light-Prism Demonstration Dais & Floating Prabha Focus Crystal
	Greybox.add_cylinder(landmarks, "LectureDais", Vector3(0.0, 0.35, -1.0), 3.4, 3.8, 0.7, "road", true, 16)
	Greybox.add_cylinder(landmarks, "PrabhaFocusCrystal", Vector3(0.0, 4.0, -1.0), 1.1, 1.1, 3.6, "crystal", false, 8)
	Greybox.add_landmark_label(landmarks, "LabelArcanum", "Balai Utama Arcanum Sanctum", Vector3(0.0, 7.4, -1.0), Color("#D9F4FF"))

	# Semicircular tiered student benches around north & side arcs
	for i in range(7):
		var ang := PI * 1.1 + float(i) * (PI * 0.8 / 6.0)
		var bpos := Vector3(cos(ang) * 12.2, 0.55, -1.0 + sin(ang) * 12.2)
		var bench := Greybox.add_box(structures, "StudentDesk_%d" % i, bpos, Vector3(4.2, 1.1, 1.6), "wood", true)
		bench.rotation.y = -ang + PI * 0.5

	# Four Arcane Research Alcoves in the four corners
	var corners := [
		["AlcoveNW", Vector3(-13.5, 0.65, -13.5)],
		["AlcoveNE", Vector3(13.5, 0.65, -13.5)],
		["AlcoveSW", Vector3(-13.5, 0.65, 11.5)],
		["AlcoveSE", Vector3(13.5, 0.65, 11.5)],
	]
	for c in corners:
		var cname: String = c[0]
		var cpos: Vector3 = c[1]
		Greybox.add_box(landmarks, "%s_Desk" % cname, cpos, Vector3(3.6, 1.2, 2.2), "wood", true)
		Greybox.add_box(landmarks, "%s_Crystal" % cname, cpos + Vector3(0.0, 1.1, 0.0), Vector3(0.55, 0.85, 0.55), "crystal", false)

	# Perimeter walls (South cutaway low)
	Greybox.add_box(structures, "NorthWall", Vector3(0.0, 5.0, -17.5), Vector3(36.0, 10.0, 1.2), "road", true)
	Greybox.add_box(structures, "WestWall", Vector3(-17.5, 5.0, 0.55), Vector3(1.2, 10.0, 34.9), "road", true)
	Greybox.add_box(structures, "EastWall", Vector3(17.5, 5.0, 0.55), Vector3(1.2, 10.0, 34.9), "road", true)
	Greybox.add_box(structures, "SouthCutW", Vector3(-11.5, 0.9, 17.5), Vector3(13.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthCutE", Vector3(11.5, 0.9, 17.5), Vector3(13.0, 1.8, 1.2), "wall", true)
