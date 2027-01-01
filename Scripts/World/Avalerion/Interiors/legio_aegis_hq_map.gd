@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Legio Aegis Command & Sparring Terrace (36 x 33 m, echoing Training Terrace concept art)
	Greybox.add_box(ground, "CommandFloor", Vector3(0.0, -0.5, 0.0), Vector3(36.0, 1.0, 33.0), "marble_floor", true)
	Greybox.add_box(ground, "CommandCarpet", Vector3(0.0, 0.02, 5.5), Vector3(5.4, 0.04, 18.0), "carpet", false)

	# Central Strategic War Table (3D miniature map table of Avalerion)
	Greybox.add_box(landmarks, "WarTableBase", Vector3(0.0, 0.6, 2.5), Vector3(8.5, 1.2, 5.0), "wood", true)
	Greybox.add_cylinder(landmarks, "MiniCityRelief", Vector3(0.0, 1.35, 2.5), 1.9, 2.1, 0.3, "ceremonial", false, 16)
	Greybox.add_cylinder(landmarks, "MiniArxSpire", Vector3(0.0, 1.95, 2.5), 0.2, 0.4, 1.1, "crystal", false, 8)
	Greybox.add_landmark_label(landmarks, "LabelWarTable", "Meja Strategi Legio Aegis", Vector3(0.0, 4.2, 2.5))

	# North Open-Air Circular Sparring Terrace + Griffin Guardian Plinth (clean 4 cm layering)
	Greybox.add_cylinder(ground, "SparringRing", Vector3(0.0, 0.06, -8.5), 6.2, 6.2, 0.04, "ceremonial", false, 24)
	Greybox.add_cylinder(ground, "SparringInner", Vector3(0.0, 0.10, -8.5), 4.6, 4.6, 0.04, "bridge", false, 24)
	Greybox.add_box(landmarks, "GriffinPlinth", Vector3(11.5, 2.4, -13.0), Vector3(2.2, 4.8, 2.2), "road", true)
	Greybox.add_box(landmarks, "GriffinStatue", Vector3(11.5, 5.8, -13.0), Vector3(2.6, 2.4, 2.4), "ceremonial", false)
	Greybox.add_landmark_label(landmarks, "LabelSparring", "Teras Latih Paladin", Vector3(0.0, 4.0, -8.5))

	# West & East Armor / Shield Stands and Banner Racks
	for sz_raw in [-2.0, 4.0, 10.0]:
		var sz: float = float(sz_raw)
		Greybox.add_box(structures, "WeaponRackW_%d" % int(sz), Vector3(-14.2, 1.2, sz), Vector3(2.0, 2.4, 3.6), "house", true)
		Greybox.add_box(structures, "WeaponRackE_%d" % int(sz), Vector3(14.2, 1.2, sz), Vector3(2.0, 2.4, 3.6), "house", true)

	# Open north balustrade + tall side walls + cutaway south wall
	Greybox.add_box(structures, "NorthBalustrade", Vector3(0.0, 0.7, -15.8), Vector3(36.0, 1.4, 0.9), "road", true)
	Greybox.add_box(structures, "WestWall", Vector3(-17.5, 4.5, 0.0), Vector3(1.2, 9.0, 33.0), "road", true)
	Greybox.add_box(structures, "EastWall", Vector3(17.5, 4.5, 0.0), Vector3(1.2, 9.0, 33.0), "road", true)
	Greybox.add_box(structures, "SouthCutW", Vector3(-11.5, 0.9, 16.0), Vector3(13.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthCutE", Vector3(11.5, 0.9, 16.0), Vector3(13.0, 1.8, 1.2), "wall", true)

	for lx_raw in [-9.0, 9.0]:
		var lx: float = float(lx_raw)
		Greybox.add_crystal_lantern(landmarks, "LanternN_%d" % int(lx), Vector3(lx, 0.0, -13.5))
		Greybox.add_crystal_lantern(landmarks, "LanternS_%d" % int(lx), Vector3(lx, 0.0, 12.5))
