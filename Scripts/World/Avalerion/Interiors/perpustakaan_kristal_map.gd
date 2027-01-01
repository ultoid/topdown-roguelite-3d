@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Crystal-Domed Library (36 x 36 m)
	Greybox.add_box(ground, "LibraryFloor", Vector3(0.0, -0.5, 0.0), Vector3(36.0, 1.0, 36.0), "marble_floor", true)
	Greybox.add_box(ground, "CentralCarpet", Vector3(0.0, 0.02, 0.0), Vector3(5.6, 0.04, 30.0), "carpet", false)

	# Central Crystal Archive Obelisk (illuminating the domed reading room)
	Greybox.add_cylinder(landmarks, "ArchivePedestal", Vector3(0.0, 0.5, 0.0), 2.8, 3.2, 1.0, "road", true, 8)
	Greybox.add_cylinder(landmarks, "ArchivePrism", Vector3(0.0, 4.4, 0.0), 1.0, 1.4, 6.8, "crystal", false, 8)
	Greybox.add_landmark_label(landmarks, "LabelLibrary", "Arsip Kristal Avalerion", Vector3(0.0, 9.0, 0.0), Color("#D9F4FF"))

	# Eight tall marble-and-wood bookshelf stacks flanking West & East wings (4 per side)
	for side_raw in [-1.0, 1.0]:
		var side: float = float(side_raw)
		for sz_raw in [-11.0, -5.0, 5.0, 11.0]:
			var sz: float = float(sz_raw)
			var tag := "%s_%d" % ["W" if side < 0.0 else "E", int(sz)]
			Greybox.add_box(structures, "Bookshelf_%s" % tag, Vector3(side * 10.5, 2.2, sz), Vector3(8.5, 4.4, 1.5), "wood", true)
			Greybox.add_box(landmarks, "ShelfGoldCap_%s" % tag, Vector3(side * 10.5, 4.5, sz), Vector3(8.8, 0.25, 1.7), "ceremonial", false)

	# Reading desks in the middle aisles
	for side_raw in [-1.0, 1.0]:
		var side: float = float(side_raw)
		Greybox.add_box(landmarks, "ReadingDesk_%s" % ("W" if side < 0.0 else "E"), Vector3(side * 10.5, 0.6, 0.0), Vector3(6.5, 1.1, 2.4), "wood", true)

	# Elevated North Scholar Gallery + Ramp
	Greybox.add_box(ground, "NorthGallery", Vector3(0.0, 0.9, -15.2), Vector3(34.0, 1.8, 4.6), "road", true)
	Greybox.add_ramp(ground, "NorthGalleryRamp", Vector3(0.0, 0.0, -7.5), Vector3(0.0, 1.82, -12.9), 5.0, "carpet", 0.5)
	Greybox.add_landmark_label(landmarks, "LabelArchive", "Rak Naskah Kuno", Vector3(0.0, 4.4, -15.2))

	# Perimeter walls (South cutaway low)
	Greybox.add_box(structures, "NorthWall", Vector3(0.0, 5.0, -17.5), Vector3(36.0, 10.0, 1.2), "road", true)
	Greybox.add_box(structures, "WestWall", Vector3(-17.5, 5.0, 0.55), Vector3(1.2, 10.0, 34.9), "road", true)
	Greybox.add_box(structures, "EastWall", Vector3(17.5, 5.0, 0.55), Vector3(1.2, 10.0, 34.9), "road", true)
	Greybox.add_box(structures, "SouthCutW", Vector3(-11.5, 0.9, 17.5), Vector3(13.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthCutE", Vector3(11.5, 0.9, 17.5), Vector3(13.0, 1.8, 1.2), "wall", true)
