@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# Horizon-wide Flumen Lucis circular moat (340 x 340 m at Y = -2.0 m so water never clips to sky void)
	Greybox.add_box(water_cliffs, "FlumenLucisMoat", Vector3(0.0, -2.2, 0.0), Vector3(340.0, 0.4, 340.0), "water", false)

	# Circular cliff island base tucked cleanly below terrace (top = +1.24 m, zero Z-fighting with grass/bridges)
	Greybox.add_cylinder(water_cliffs, "IslandCliffCore", Vector3(0.0, -0.76, 0.0), 31.6, 34.8, 4.0, "cliff", false, 24)
	# Walkable green terrace ring deck (top = +1.46 m)
	Greybox.add_cylinder(ground, "RingTerraceGrass", Vector3(0.0, 1.26, 0.0), 31.0, 31.0, 0.40, "grass", true, 64)
	# Paved marble circular promenade ring on top of terrace (top = +1.50 m, cleanly 4 cm above grass)
	Greybox.add_cylinder(ground, "RingPromenade", Vector3(0.0, 1.48, 0.0), 29.4, 29.4, 0.04, "road", false, 64)
	# Inner garden ring around castle stairs (top = +1.54 m, cleanly 4 cm above promenade)
	Greybox.add_cylinder(ground, "InnerGardenRing", Vector3(0.0, 1.52, 0.0), 23.2, 23.2, 0.04, "grass", false, 64)

	# Four diagonal waterfalls (NE, SE, SW, NW) cascading from upper cliff into Flumen Lucis
	var diag_angles := [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]
	var wf_names := ["SE", "SW", "NW", "NE"]
	for i in range(4):
		var ang: float = diag_angles[i]
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var wf_pos := dir * 32.2 + Vector3(0.0, -0.2, 0.0)
		var wf := Greybox.add_box(water_cliffs, "Waterfall_%s" % wf_names[i], wf_pos, Vector3(5.2, 4.2, 1.8), "waterfall", false)
		wf.rotation.y = -ang + PI * 0.5
		wf.rotation.x = 0.28
		# Splash foam pool at river surface
		Greybox.add_cylinder(water_cliffs, "WaterfallSplash_%s" % wf_names[i], dir * 35.0 + Vector3(0.0, -1.92, 0.0), 4.2, 4.5, 0.16, "waterfall", false, 16)
		# Safety curb along diagonal cliff rim so player never slips off into moat
		var curb := Greybox.add_box(structures, "CliffCurb_%s" % wf_names[i], dir * 30.2 + Vector3(0.0, 2.2, 0.0), Vector3(24.0, 1.4, 1.0), "bridge", true)
		curb.rotation.y = -ang + PI * 0.5

	# Four Cardinal Grand Bridgeheads (N, E, S, W) cleanly meeting terrace at r = 29.4..48.0 (top = +1.50 m, zero overlap with cliff/grass)
	# South: Pons Petra
	Greybox.add_box(ground, "BridgeheadSouth", Vector3(0.0, 1.0, 38.7), Vector3(11.0, 1.0, 18.6), "bridge", true)
	Greybox.add_box(ground, "BridgeheadSouthGold", Vector3(0.0, 1.525, 38.0), Vector3(3.8, 0.05, 19.8), "ceremonial", false)
	Greybox.add_box(structures, "BridgeRailSW", Vector3(-5.2, 2.15, 39.5), Vector3(0.7, 1.3, 17.0), "road", true)
	Greybox.add_box(structures, "BridgeRailSE", Vector3(5.2, 2.15, 39.5), Vector3(0.7, 1.3, 17.0), "road", true)

	# North: Pons Flamma
	Greybox.add_box(ground, "BridgeheadNorth", Vector3(0.0, 1.0, -38.7), Vector3(11.0, 1.0, 18.6), "bridge", true)
	Greybox.add_box(ground, "BridgeheadNorthGold", Vector3(0.0, 1.525, -38.0), Vector3(3.8, 0.05, 19.8), "ceremonial", false)
	Greybox.add_box(structures, "BridgeRailNW", Vector3(-5.2, 2.15, -39.5), Vector3(0.7, 1.3, 17.0), "road", true)
	Greybox.add_box(structures, "BridgeRailNE", Vector3(5.2, 2.15, -39.5), Vector3(0.7, 1.3, 17.0), "road", true)

	# East: Pons Ventus
	Greybox.add_box(ground, "BridgeheadEast", Vector3(38.7, 1.0, 0.0), Vector3(18.6, 1.0, 11.0), "bridge", true)
	Greybox.add_box(ground, "BridgeheadEastGold", Vector3(38.0, 1.525, 0.0), Vector3(19.8, 0.05, 3.8), "ceremonial", false)
	Greybox.add_box(structures, "BridgeRailEN", Vector3(39.5, 2.15, -5.2), Vector3(17.0, 1.3, 0.7), "road", true)
	Greybox.add_box(structures, "BridgeRailES", Vector3(39.5, 2.15, 5.2), Vector3(17.0, 1.3, 0.7), "road", true)

	# West: Pons Maris
	Greybox.add_box(ground, "BridgeheadWest", Vector3(-38.7, 1.0, 0.0), Vector3(18.6, 1.0, 11.0), "bridge", true)
	Greybox.add_box(ground, "BridgeheadWestGold", Vector3(-38.0, 1.525, 0.0), Vector3(19.8, 0.05, 3.8), "ceremonial", false)
	Greybox.add_box(structures, "BridgeRailWN", Vector3(-39.5, 2.15, -5.2), Vector3(17.0, 1.3, 0.7), "road", true)
	Greybox.add_box(structures, "BridgeRailWS", Vector3(-39.5, 2.15, 5.2), Vector3(17.0, 1.3, 0.7), "road", true)

	# Out-of-bounds bridge extensions & distant Quadrant city skylines (visual-only)
	Greybox.add_bridge_buffer(landmarks, "VistaBridgeSouth", Vector3(0.0, 1.5, 48.0), Vector3(0.0, 0.0, 1.0), 34.0, 11.0, 3.8, -1.5)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantSouth", Vector3(0.0, 0.0, 82.0), 0.0)
	Greybox.add_bridge_buffer(landmarks, "VistaBridgeNorth", Vector3(0.0, 1.5, -48.0), Vector3(0.0, 0.0, -1.0), 34.0, 11.0, 3.8, -1.5)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantNorth", Vector3(0.0, 0.0, -82.0), PI)
	Greybox.add_bridge_buffer(landmarks, "VistaBridgeEast", Vector3(48.0, 1.5, 0.0), Vector3(1.0, 0.0, 0.0), 34.0, 11.0, 3.8, -1.5)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantEast", Vector3(82.0, 0.0, 0.0), PI * 0.5)
	Greybox.add_bridge_buffer(landmarks, "VistaBridgeWest", Vector3(-48.0, 1.5, 0.0), Vector3(-1.0, 0.0, 0.0), 34.0, 11.0, 3.8, -1.5)
	Greybox.add_quadrant_distant_vista(landmarks, "VistaQuadrantWest", Vector3(-82.0, 0.0, 0.0), -PI * 0.5)

	# Elevated Castle Citadel Terrace (exact vertical cylinder r = 20.5, top = +3.50 m so ramps meet flush with zero step block)
	Greybox.add_cylinder(ground, "CastleTerrace", Vector3(0.0, 2.5, 0.0), 20.5, 20.5, 2.0, "road", true, 64)
	Greybox.add_cylinder(ground, "CastleTerraceTrim", Vector3(0.0, 3.525, 0.0), 19.0, 19.0, 0.05, "ceremonial", false, 64)

	# Four wide smooth walkable ramps reaching Y=+3.52 RIGHT at CastleTerrace rim (r=20.5) so zero vertical lip blocks player
	Greybox.add_ramp(ground, "SouthGrandStair", Vector3(0.0, 1.50, 28.0), Vector3(0.0, 3.52, 20.4), 9.0, "ceremonial", 0.7)
	Greybox.add_ramp(ground, "NorthRamp", Vector3(0.0, 1.50, -28.0), Vector3(0.0, 3.52, -20.4), 6.5, "road", 0.7)
	Greybox.add_ramp(ground, "EastRamp", Vector3(28.0, 1.50, 0.0), Vector3(20.4, 3.52, 0.0), 6.5, "road", 0.7)
	Greybox.add_ramp(ground, "WestRamp", Vector3(-28.0, 1.50, 0.0), Vector3(-20.4, 3.52, 0.0), 6.5, "road", 0.7)

	# Porta Lucis — Monumental Front Gate on South Edge of Citadel Terrace (matching ArxLucis_01_Front_Gate)
	Greybox.add_box(landmarks, "PortaLucisTowerW", Vector3(-5.8, 10.5, 14.5), Vector3(4.0, 14.0, 4.2), "road", true)
	Greybox.add_box(landmarks, "PortaLucisTowerE", Vector3(5.8, 10.5, 14.5), Vector3(4.0, 14.0, 4.2), "road", true)
	Greybox.add_box(landmarks, "PortaLucisSpireW", Vector3(-5.8, 19.2, 14.5), Vector3(2.2, 3.5, 2.2), "ceremonial", false)
	Greybox.add_box(landmarks, "PortaLucisSpireE", Vector3(5.8, 19.2, 14.5), Vector3(2.2, 3.5, 2.2), "ceremonial", false)
	Greybox.add_overhead_box(landmarks, "PortaLucisArch", Vector3(0.0, 11.2, 14.5), Vector3(9.6, 3.2, 3.4), "landmark")
	Greybox.add_overhead_box(landmarks, "PortaLucisWingCrest", Vector3(0.0, 14.0, 15.2), Vector3(10.5, 2.4, 0.8), "ceremonial")
	Greybox.add_landmark_label(landmarks, "LabelPortaLucis", "Porta Lucis (Pintu Selatan)", Vector3(0.0, 17.5, 15.5))

	# Cardinal Castle Doorway Arches on North, East, and West sides leading into Atrium Lucis (1F)
	Greybox.add_box(landmarks, "NorthDoorPillarW", Vector3(-3.4, 6.5, -10.4), Vector3(1.4, 6.0, 1.4), "road", true)
	Greybox.add_box(landmarks, "NorthDoorPillarE", Vector3(3.4, 6.5, -10.4), Vector3(1.4, 6.0, 1.4), "road", true)
	Greybox.add_overhead_box(landmarks, "NorthDoorArch", Vector3(0.0, 9.2, -10.4), Vector3(8.2, 1.4, 1.6), "ceremonial")
	Greybox.add_box(landmarks, "EastDoorPillarN", Vector3(12.2, 6.5, -3.2), Vector3(1.4, 6.0, 1.4), "road", true)
	Greybox.add_box(landmarks, "EastDoorPillarS", Vector3(12.2, 6.5, 3.2), Vector3(1.4, 6.0, 1.4), "road", true)
	Greybox.add_overhead_box(landmarks, "EastDoorArch", Vector3(12.2, 9.2, 0.0), Vector3(1.6, 1.4, 7.8), "ceremonial")
	Greybox.add_box(landmarks, "WestDoorPillarN", Vector3(-12.2, 6.5, -3.2), Vector3(1.4, 6.0, 1.4), "road", true)
	Greybox.add_box(landmarks, "WestDoorPillarS", Vector3(-12.2, 6.5, 3.2), Vector3(1.4, 6.0, 1.4), "road", true)
	Greybox.add_overhead_box(landmarks, "WestDoorArch", Vector3(-12.2, 9.2, 0.0), Vector3(1.6, 1.4, 7.8), "ceremonial")

	# Arx Lucis Main Citadel Mass (stepped palace tiers + 4 flanking spires)
	Greybox.add_box(landmarks, "ArxLowerKeep", Vector3(0.0, 9.0, -0.5), Vector3(22.0, 11.0, 17.0), "landmark", true)
	Greybox.add_box(landmarks, "ArxUpperKeep", Vector3(0.0, 16.5, -1.0), Vector3(14.5, 6.5, 12.5), "roof", false)
	for sx in [-9.5, 9.5]:
		for sz in [-7.5, 6.5]:
			Greybox.add_cylinder(landmarks, "CitadelSpire_%d_%d" % [int(sx), int(sz)], Vector3(sx, 14.5, sz), 1.6, 2.0, 14.0, "road", false, 12)
			Greybox.add_cylinder(landmarks, "CitadelCap_%d_%d" % [int(sx), int(sz)], Vector3(sx, 23.0, sz), 0.15, 1.8, 3.6, "ceremonial", false, 12)
	Greybox.add_landmark_label(landmarks, "LabelArxLucis", "Arx Lucis (Kastil Agung)", Vector3(0.0, 22.0, 6.5))

	# Turris Lucis — Tallest Central Spire with Twin Golden Wings & Radiant Orb (matching ArxLucis_04_Turris_Lucis)
	Greybox.add_cylinder(landmarks, "TurrisShaft", Vector3(0.0, 20.0, -1.5), 3.0, 3.8, 25.0, "road", false, 8)
	Greybox.add_cylinder(landmarks, "TurrisBalcony", Vector3(0.0, 29.5, -1.5), 4.8, 4.2, 1.2, "ceremonial", false, 12)
	Greybox.add_box(landmarks, "TurrisWingWest", Vector3(-2.4, 33.8, -1.5), Vector3(1.1, 6.2, 1.6), "ceremonial", false)
	Greybox.add_box(landmarks, "TurrisWingEast", Vector3(2.4, 33.8, -1.5), Vector3(1.1, 6.2, 1.6), "ceremonial", false)
	Greybox.add_cylinder(landmarks, "TurrisLightOrb", Vector3(0.0, 33.5, -1.5), 1.35, 1.35, 2.4, "crystal", false, 16)
	Greybox.add_landmark_label(landmarks, "LabelTurrisLucis", "Turris Lucis", Vector3(0.0, 38.2, -1.5), Color("#D9F4FF"))

	# Twin flanking ornamental mirror pools along North terrace (keeping straight walkway clear to North Atrium door)
	Greybox.add_cylinder(ground, "NorthMirrorPoolW", Vector3(-7.4, 3.56, -14.2), 2.8, 2.8, 0.06, "pavilion", false, 18)
	Greybox.add_cylinder(ground, "NorthMirrorPoolE", Vector3(7.4, 3.56, -14.2), 2.8, 2.8, 0.06, "pavilion", false, 18)

	# Prabha Crystal lanterns on all 4 cardinal bridgeheads
	for d in [33.0, 41.0]:
		Greybox.add_crystal_lantern(landmarks, "LanternS_W_%d" % int(d), Vector3(-5.0, 1.5, d))
		Greybox.add_crystal_lantern(landmarks, "LanternS_E_%d" % int(d), Vector3(5.0, 1.5, d))
		Greybox.add_crystal_lantern(landmarks, "LanternN_W_%d" % int(d), Vector3(-5.0, 1.5, -d))
		Greybox.add_crystal_lantern(landmarks, "LanternN_E_%d" % int(d), Vector3(5.0, 1.5, -d))
		Greybox.add_crystal_lantern(landmarks, "LanternE_N_%d" % int(d), Vector3(d, 1.5, -5.0))
		Greybox.add_crystal_lantern(landmarks, "LanternE_S_%d" % int(d), Vector3(d, 1.5, 5.0))
		Greybox.add_crystal_lantern(landmarks, "LanternW_N_%d" % int(d), Vector3(-d, 1.5, -5.0))
		Greybox.add_crystal_lantern(landmarks, "LanternW_S_%d" % int(d), Vector3(-d, 1.5, 5.0))

	# Mediterranean cypress & garden trees adorning the 4 terrace garden wedges
	for i in range(8):
		var ang: float = PI * 0.125 + float(i) * (PI * 0.25)
		if i % 2 == 0:
			Greybox.add_cypress_tree(landmarks, "TerraceCypress_%d" % i, Vector3(cos(ang) * 22.8, 1.54, sin(ang) * 22.8), 1.15, false)
		else:
			Greybox.add_garden_tree(landmarks, "TerraceTree_%d" % i, Vector3(cos(ang) * 22.8, 1.54, sin(ang) * 22.8), 1.0, false)

	# Iconic Golden Translucent Protective Barrier Dome rising over Arx Lucis (matching Panorama Concept Art)
	Greybox.add_barrier_dome(landmarks, "AvalerionBarrierDome", Vector3(0.0, 1.5, 0.0), 40.5)
