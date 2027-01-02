@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Main dungeon stone floor (36 x 36 m)
	Greybox.add_box(ground, "PrisonFloor", Vector3(0.0, -0.5, 0.0), Vector3(36.0, 1.0, 36.0), "cliff", true)
	Greybox.add_box(ground, "CentralCorridorFlagstone", Vector3(0.0, 0.02, 2.0), Vector3(7.6, 0.04, 24.0), "bridge", false)

	# North ascending stair leading up to Inner Sanctum Courtyard (B1)
	Greybox.add_ramp(ground, "StairToCourtyard", Vector3(0.0, 0.0, -7.8), Vector3(0.0, 2.02, -13.2), 5.6, "bridge", 0.6)
	Greybox.add_box(ground, "NorthStairLanding", Vector3(0.0, 1.0, -15.5), Vector3(9.0, 2.0, 4.6), "bridge", true)
	Greybox.add_box(structures, "LandingRailW", Vector3(-4.2, 2.5, -15.5), Vector3(0.6, 1.0, 4.6), "wall", true)
	Greybox.add_box(structures, "LandingRailE", Vector3(4.2, 2.5, -15.5), Vector3(0.6, 1.0, 4.6), "wall", true)
	Greybox.add_landmark_label(landmarks, "LabelPrisonTitle", "Penjara Bawah Arx Lucis (B2)", Vector3(0.0, 4.8, 0.0), Color("#D9E6F2"))
	Greybox.add_landmark_label(landmarks, "LabelStairUp", "Tangga ke Inner Courtyard (B1)", Vector3(0.0, 4.6, -15.0), Color("#E6C87A"))

	# Guard station beside the stair foot
	Greybox.add_box(landmarks, "GuardDesk", Vector3(-6.8, 0.6, -5.5), Vector3(2.8, 1.2, 1.4), "wood", true)
	Greybox.add_box(landmarks, "GuardRack", Vector3(6.8, 1.1, -5.5), Vector3(2.2, 2.2, 0.8), "wood", true)

	# Six cell bays (3 West, 3 East) along Z = -1.0, 5.5, 12.0
	var cell_zs := [-1.0, 5.5, 12.0]
	for idx in range(cell_zs.size()):
		var cz: float = cell_zs[idx]
		# West cell dividers and front iron-style pillar bars
		Greybox.add_box(structures, "CellDivW_%d" % idx, Vector3(-11.5, 2.2, cz - 3.2), Vector3(11.0, 4.4, 0.6), "wall", true)
		Greybox.add_box(structures, "CellDivE_%d" % idx, Vector3(11.5, 2.2, cz - 3.2), Vector3(11.0, 4.4, 0.6), "wall", true)
		# Cell front walls leaving narrow barred view slits
		Greybox.add_box(structures, "CellFrontW_%d" % idx, Vector3(-6.2, 2.2, cz), Vector3(0.6, 4.4, 5.6), "cliff", true)
		Greybox.add_box(structures, "CellFrontE_%d" % idx, Vector3(6.2, 2.2, cz), Vector3(0.6, 4.4, 5.6), "cliff", true)
		# Stone cell benches inside each bay
		Greybox.add_box(landmarks, "CellBenchW_%d" % idx, Vector3(-14.2, 0.35, cz), Vector3(2.2, 0.7, 1.2), "wall", false)
		Greybox.add_box(landmarks, "CellBenchE_%d" % idx, Vector3(14.2, 0.35, cz), Vector3(2.2, 0.7, 1.2), "wall", false)

	# Dim corridor crystal sconces
	for lz_raw in [-4.0, 2.5, 9.0]:
		var lz: float = float(lz_raw)
		Greybox.add_crystal_lantern(landmarks, "PrisonLanternW_%d" % int(lz), Vector3(-4.6, 0.0, lz))
		Greybox.add_crystal_lantern(landmarks, "PrisonLanternE_%d" % int(lz), Vector3(4.6, 0.0, lz))

	# Sealed tunnel alcove on South wall (placeholder for future secret tunnel)
	Greybox.add_box(landmarks, "SealedTunnelArch", Vector3(0.0, 2.2, 16.6), Vector3(4.4, 4.4, 1.2), "cliff", true)
	Greybox.add_landmark_label(landmarks, "LabelSealedTunnel", "Dinding Terowongan (Tersegel)", Vector3(0.0, 4.2, 16.2), Color("#B8C4D0"))

	# Perimeter walls (South cutaway low for top-down visibility)
	Greybox.add_box(structures, "NorthWallW", Vector3(-11.2, 3.5, -17.5), Vector3(13.6, 7.0, 1.2), "wall", true)
	Greybox.add_box(structures, "NorthWallE", Vector3(11.2, 3.5, -17.5), Vector3(13.6, 7.0, 1.2), "wall", true)
	Greybox.add_box(structures, "WestWall", Vector3(-17.5, 3.5, 0.0), Vector3(1.2, 7.0, 36.0), "wall", true)
	Greybox.add_box(structures, "EastWall", Vector3(17.5, 3.5, 0.0), Vector3(1.2, 7.0, 36.0), "wall", true)
	Greybox.add_box(structures, "SouthWallCutW", Vector3(-11.0, 0.9, 17.5), Vector3(14.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthWallCutE", Vector3(11.0, 0.9, 17.5), Vector3(14.0, 1.8, 1.2), "wall", true)
