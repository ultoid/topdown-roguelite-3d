@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Southern fortified bastion courtyard (Z: -6..+27) and Northern rocky Arkananta pass (Z: -27..-6)
	Greybox.add_box(ground, "BastionCourtyard", Vector3(0.0, -0.5, 10.5), Vector3(66.0, 1.0, 33.0), "road", true)
	Greybox.add_box(ground, "ArkanantaPass", Vector3(0.0, -0.5, -16.5), Vector3(66.0, 1.0, 21.0), "cliff", true)

	# Out-of-bounds terrain skirts & distant vistas (West/East rocky slopes, South Quadrant North, North Arkananta peaks)
	Greybox.add_box(landmarks, "OuterSkirtWest", Vector3(-68.0, -0.5, 0.0), Vector3(70.0, 1.0, 130.0), "cliff", false)
	Greybox.add_box(landmarks, "OuterSkirtEast", Vector3(68.0, -0.5, 0.0), Vector3(70.0, 1.0, 130.0), "cliff", false)
	Greybox.add_road_buffer(landmarks, "VistaRoadSouth", Vector3(0.0, 0.0, 27.0), Vector3(0.0, 0.0, 1.0), 34.0, 11.0, 3.4, "road", 120.0)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantNorth", Vector3(0.0, 0.0, 61.0), 0.0)
	Greybox.add_road_buffer(landmarks, "VistaRoadNorth", Vector3(0.0, 0.0, -27.0), Vector3(0.0, 0.0, -1.0), 34.0, 11.0, 3.2, "cliff", 140.0)
	Greybox.add_world_horizon_vista(landmarks, "VistaArkananta", Vector3(0.0, 0.0, -61.0), PI, "arkananta")

	# North-South frontline approach road (clean 4 cm layering)
	Greybox.add_box(ground, "ApproachRoad", Vector3(0.0, 0.02, -16.5), Vector3(11.0, 0.04, 21.0), "road", false)
	Greybox.add_box(ground, "CeremonialStrip", Vector3(0.0, 0.06, 0.0), Vector3(3.2, 0.04, 53.0), "ceremonial", false)

	# Rocky Arkananta mountain crags flanking northern mountain road
	Greybox.add_box(water_cliffs, "MountainCragNW1", Vector3(-22.0, 4.5, -19.5), Vector3(16.0, 9.0, 11.0), "cliff", true)
	Greybox.add_box(water_cliffs, "MountainCragNW2", Vector3(-15.0, 2.8, -14.0), Vector3(8.0, 5.6, 7.0), "cliff", true)
	Greybox.add_box(water_cliffs, "MountainCragNE1", Vector3(22.0, 4.5, -19.5), Vector3(16.0, 9.0, 11.0), "cliff", true)
	Greybox.add_box(water_cliffs, "MountainCragNE2", Vector3(15.0, 2.8, -14.0), Vector3(8.0, 5.6, 7.0), "cliff", true)

	# Double-Layered Heavy North Wall (Z = -5.5 + outer barbican flank walls at Z = -9.5)
	Greybox.add_box(structures, "NorthWallWest", Vector3(-19.5, 5.25, -5.5), Vector3(27.0, 10.5, 4.4), "wall", true)
	Greybox.add_box(structures, "NorthWallEast", Vector3(19.5, 5.25, -5.5), Vector3(27.0, 10.5, 4.4), "wall", true)
	Greybox.add_box(structures, "OuterBarbicanW", Vector3(-18.5, 3.8, -9.5), Vector3(16.0, 7.6, 2.6), "wall", true)
	Greybox.add_box(structures, "OuterBarbicanE", Vector3(18.5, 3.8, -9.5), Vector3(16.0, 7.6, 2.6), "wall", true)
	Greybox.add_overhead_box(structures, "NorthGateLintel", Vector3(0.0, 8.8, -5.5), Vector3(12.0, 3.4, 4.6), "wall")
	Greybox.add_overhead_box(structures, "NorthGateCrest", Vector3(0.0, 11.2, -5.5), Vector3(5.2, 1.5, 1.4), "ceremonial")

	# Tall frontline watchtowers (16 m) + heavy bastion corner towers
	Greybox.add_box(structures, "WatchTowerWest", Vector3(-8.0, 8.0, -6.0), Vector3(5.6, 16.0, 6.0), "wall", true)
	Greybox.add_box(structures, "WatchTowerEast", Vector3(8.0, 8.0, -6.0), Vector3(5.6, 16.0, 6.0), "wall", true)
	Greybox.add_box(structures, "WatchBeaconW", Vector3(-8.0, 16.8, -6.0), Vector3(1.6, 1.8, 1.6), "crystal", false)
	Greybox.add_box(structures, "WatchBeaconE", Vector3(8.0, 16.8, -6.0), Vector3(1.6, 1.8, 1.6), "crystal", false)
	Greybox.add_box(structures, "CornerTowerNW", Vector3(-29.5, 7.25, -5.5), Vector3(6.8, 14.5, 6.8), "wall", true)
	Greybox.add_box(structures, "CornerTowerNE", Vector3(29.5, 7.25, -5.5), Vector3(6.8, 14.5, 6.8), "wall", true)

	# Side bastion perimeter walls
	Greybox.add_box(structures, "SideWallWest", Vector3(-31.2, 4.75, 11.0), Vector3(3.6, 9.5, 32.0), "wall", true)
	Greybox.add_box(structures, "SideWallEast", Vector3(31.2, 4.75, 11.0), Vector3(3.6, 9.5, 32.0), "wall", true)

	# Inner south gate framing passage into Quadrant North (Z = +24.0, open top for camera)
	Greybox.add_box(structures, "SouthWallWest", Vector3(-19.5, 4.0, 24.0), Vector3(27.0, 8.0, 3.2), "wall", true)
	Greybox.add_box(structures, "SouthWallEast", Vector3(19.5, 4.0, 24.0), Vector3(27.0, 8.0, 3.2), "wall", true)

	# West Courtyard: Shielded Logistics Drop-off Zone behind stone barricades
	Greybox.add_box(ground, "LogisticsPad", Vector3(-19.0, 0.03, 11.0), Vector3(17.0, 0.06, 15.0), "bridge", false)
	Greybox.add_box(structures, "BarricadeN", Vector3(-19.0, 1.3, 2.8), Vector3(15.0, 2.6, 1.5), "wall", true)
	Greybox.add_box(structures, "SupplyCrateA", Vector3(-24.5, 1.0, 8.0), Vector3(3.6, 2.0, 2.8), "house", true)
	Greybox.add_box(structures, "SupplyCrateB", Vector3(-24.5, 1.0, 14.0), Vector3(3.6, 2.0, 3.4), "house", true)
	Greybox.add_box(structures, "SupplyCrateC", Vector3(-14.5, 0.9, 15.0), Vector3(4.2, 1.8, 2.6), "house", true)
	Greybox.add_landmark_label(landmarks, "LabelLogistics", "Zona Logistik Perbekalan", Vector3(-19.0, 4.8, 11.0))

	# East Courtyard: Ksatria Solarius Frontline Command Post + Signal Spire
	Greybox.add_box(landmarks, "SolariusCommandHall", Vector3(19.5, 5.5, 11.5), Vector3(13.0, 11.0, 11.5), "landmark", true)
	Greybox.add_box(landmarks, "SolariusRoof", Vector3(19.5, 11.6, 11.5), Vector3(13.8, 1.2, 12.3), "roof", false)
	Greybox.add_cylinder(landmarks, "SolariusSignalSpire", Vector3(19.5, 14.5, 11.5), 0.7, 1.4, 5.5, "crystal", false, 12)
	Greybox.add_landmark_label(landmarks, "LabelSolarius", "Pos Komando Ksatria Solarius", Vector3(19.5, 18.6, 11.5))

	# Prabha Crystal lanterns along frontline road
	for z_pos_raw in [-18.0, -11.0, 2.0, 10.0, 18.0]:
		var z_pos: float = float(z_pos_raw)
		Greybox.add_crystal_lantern(landmarks, "LanternW_%d" % int(z_pos), Vector3(-5.8, 0.0, z_pos))
		Greybox.add_crystal_lantern(landmarks, "LanternE_%d" % int(z_pos), Vector3(5.8, 0.0, z_pos))
