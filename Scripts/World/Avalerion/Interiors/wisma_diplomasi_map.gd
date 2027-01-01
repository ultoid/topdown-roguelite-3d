@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Diplomatic Reception Hall (30 x 30 m)
	Greybox.add_box(ground, "Floor", Vector3(0.0, -0.5, 0.0), Vector3(30.0, 1.0, 30.0), "marble_floor", true)
	Greybox.add_box(ground, "MainCarpet", Vector3(0.0, 0.02, 1.5), Vector3(5.0, 0.04, 22.0), "carpet", false)

	# Long Envoy Conference Table at north center
	Greybox.add_box(landmarks, "EnvoyTable", Vector3(0.0, 0.65, -4.5), Vector3(11.0, 1.1, 3.6), "wood", true)
	Greybox.add_box(landmarks, "EnvoyTableTrim", Vector3(0.0, 1.23, -4.5), Vector3(10.4, 0.08, 3.0), "ceremonial", false)
	for cx_raw in [-4.0, -1.4, 1.4, 4.0]:
		var cx: float = float(cx_raw)
		Greybox.add_box(structures, "ChairN_%d" % int(cx * 10.0), Vector3(cx, 0.55, -7.2), Vector3(1.1, 1.1, 1.0), "house", true)
		Greybox.add_box(structures, "ChairS_%d" % int(cx * 10.0), Vector3(cx, 0.55, -1.8), Vector3(1.1, 1.1, 1.0), "house", true)
	Greybox.add_landmark_label(landmarks, "LabelEnvoy", "Meja Diplomasi Antar-Kerajaan", Vector3(0.0, 3.6, -4.5))

	# West Envoy Reception Desk & Permit Seal Counter
	Greybox.add_box(landmarks, "ReceptionDesk", Vector3(-9.5, 0.6, 5.5), Vector3(2.2, 1.2, 7.5), "wood", true)
	Greybox.add_landmark_label(landmarks, "LabelDesk", "Meja Registrasi Utusan", Vector3(-9.5, 3.2, 5.5))

	# East Envoy Lounge Seating
	Greybox.add_box(structures, "LoungeRug", Vector3(9.5, 0.03, 5.5), Vector3(6.5, 0.04, 8.0), "carpet", false)
	Greybox.add_box(structures, "LoungeSofaN", Vector3(9.5, 0.55, 2.5), Vector3(4.5, 1.1, 1.4), "house", true)
	Greybox.add_box(structures, "LoungeSofaS", Vector3(9.5, 0.55, 8.5), Vector3(4.5, 1.1, 1.4), "house", true)
	Greybox.add_box(structures, "LoungeTable", Vector3(9.5, 0.45, 5.5), Vector3(2.6, 0.8, 2.0), "wood", true)

	# Perimeter walls (South cutaway low)
	Greybox.add_box(structures, "NorthWall", Vector3(0.0, 4.0, -14.5), Vector3(30.0, 8.0, 1.2), "road", true)
	Greybox.add_box(structures, "WestWall", Vector3(-14.5, 4.0, 0.55), Vector3(1.2, 8.0, 28.9), "road", true)
	Greybox.add_box(structures, "EastWall", Vector3(14.5, 4.0, 0.55), Vector3(1.2, 8.0, 28.9), "road", true)
	Greybox.add_box(structures, "SouthCutW", Vector3(-9.5, 0.9, 14.5), Vector3(11.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthCutE", Vector3(9.5, 0.9, 14.5), Vector3(11.0, 1.8, 1.2), "wall", true)

	for lx_raw in [-6.5, 6.5]:
		var lx: float = float(lx_raw)
		Greybox.add_crystal_lantern(landmarks, "LanternN_%d" % int(lx), Vector3(lx, 0.0, -11.5))
		Greybox.add_crystal_lantern(landmarks, "LanternS_%d" % int(lx), Vector3(lx, 0.0, 11.0))
