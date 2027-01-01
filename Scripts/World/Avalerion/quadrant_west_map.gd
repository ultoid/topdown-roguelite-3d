@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var water_cliffs := get_node_or_null("Geometry/WaterAndCliffs") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not water_cliffs or not structures or not landmarks:
		return

	# East edge Flumen Lucis circular moat (X: +20..+42, Z: -54..+54, Y = -2.0 m)
	Greybox.add_box(water_cliffs, "FlumenLucisEast", Vector3(31.0, -2.2, 0.0), Vector3(22.0, 0.4, 108.0), "water", false)
	# West edge Inner Harbor Basin (X: -42..-26, Z: -54..+54, Y = -2.0 m)
	Greybox.add_box(water_cliffs, "InnerHarborBasin", Vector3(-34.0, -2.2, 0.0), Vector3(16.0, 0.4, 108.0), "water", false)

	# Two Westward Estuary Canals connecting Flumen Lucis to Inner Harbor Basin
	# North Canal: Z = -26..-18 | South Canal: Z = +18..+26
	Greybox.add_box(water_cliffs, "NorthCanalWater", Vector3(-3.0, -2.2, -22.0), Vector3(46.0, 0.4, 8.0), "water", false)
	Greybox.add_box(water_cliffs, "SouthCanalWater", Vector3(-3.0, -2.2, 22.0), Vector3(46.0, 0.4, 8.0), "water", false)

	# Three coastal land decks split by the two canals (X: -26..+20, Y = 0.0 m):
	# North Deck (Z: -54..-26), Center Harbor Axis Deck (Z: -18..+18), South Deck (Z: +26..+54)
	Greybox.add_box(ground, "NorthCoastalDeck", Vector3(-3.0, -0.5, -40.0), Vector3(46.0, 1.0, 28.0), "road", true)
	Greybox.add_box(ground, "CenterHarborDeck", Vector3(-3.0, -0.5, 0.0), Vector3(46.0, 1.0, 36.0), "road", true)
	Greybox.add_box(ground, "SouthCoastalDeck", Vector3(-3.0, -0.5, 40.0), Vector3(46.0, 1.0, 28.0), "road", true)

	# East quay walls & safety parapets along Flumen Lucis (X = +20.0)
	# Leaves openings for Pons Maris (Z: -6..+6) and both canals (Z: -26..-18, +18..+26)
	for seg_data in [
		["ENorth", -40.0, 28.0],
		["EMidN", -12.0, 12.0],
		["EMidS", 12.0, 12.0],
		["ESouth", 40.0, 28.0],
	]:
		var seg_name: String = seg_data[0]
		var seg_z: float = float(seg_data[1])
		var seg_len: float = float(seg_data[2])
		Greybox.add_box(water_cliffs, "Quay_%s" % seg_name, Vector3(20.0, -1.15, seg_z), Vector3(1.4, 2.2, seg_len), "cliff", true)
		Greybox.add_box(structures, "Para_%s" % seg_name, Vector3(19.8, 0.65, seg_z), Vector3(0.7, 1.3, seg_len), "bridge", true)

	# West harbor seawalls & safety parapets along Inner Harbor Basin (X = -26.0)
	# Leaves openings for Harbor Causeway (Z: -6..+6) and both canals
	for seg_data in [
		["WNorth", -40.0, 28.0],
		["WMidN", -12.0, 12.0],
		["WMidS", 12.0, 12.0],
		["WSouth", 40.0, 28.0],
	]:
		var seg_name: String = seg_data[0]
		var seg_z: float = float(seg_data[1])
		var seg_len: float = float(seg_data[2])
		Greybox.add_box(water_cliffs, "HarborWall_%s" % seg_name, Vector3(-26.0, -1.15, seg_z), Vector3(1.4, 2.2, seg_len), "cliff", true)
		Greybox.add_box(structures, "HarborPara_%s" % seg_name, Vector3(-25.8, 0.65, seg_z), Vector3(0.7, 1.3, seg_len), "bridge", true)

	# Canal banks & safety parapets along all 4 canal edges (Z = -26, -18, +18, +26)
	# Leaves clean bridge openings at Outer Promenade (X: -23..-15) and Inner Ring Road (X: +5.5..+14.5)
	for bank_info in [
		["NC_N", -26.0, -26.25],
		["NC_S", -18.0, -17.75],
		["SC_N", 18.0, 17.75],
		["SC_S", 26.0, 26.25],
	]:
		var tag: String = bank_info[0]
		var bz: float = float(bank_info[1])
		var pz: float = float(bank_info[2])
		# West stub (-26..-23)
		Greybox.add_box(water_cliffs, "BankW_%s" % tag, Vector3(-24.15, -1.15, bz), Vector3(2.3, 2.2, 1.0), "cliff", true)
		Greybox.add_box(structures, "ParaW_%s" % tag, Vector3(-24.225, 0.65, pz), Vector3(2.45, 1.3, 0.6), "bridge", true)
		# Middle bank (-15..+5.5)
		Greybox.add_box(water_cliffs, "BankM_%s" % tag, Vector3(-4.75, -1.15, bz), Vector3(20.5, 2.2, 1.0), "cliff", true)
		Greybox.add_box(structures, "ParaM_%s" % tag, Vector3(-4.75, 0.65, pz), Vector3(20.5, 1.3, 0.6), "bridge", true)
		# East stub (+14.5..+20)
		Greybox.add_box(water_cliffs, "BankE_%s" % tag, Vector3(16.9, -1.15, bz), Vector3(4.8, 2.2, 1.0), "cliff", true)
		Greybox.add_box(structures, "ParaE_%s" % tag, Vector3(16.975, 0.65, pz), Vector3(4.95, 1.3, 0.6), "bridge", true)

	# Four Walkable Canal Bridges (exact Z = 8.0 m canal span, zero overlap with land decks)
	for canal_z_raw in [-22.0, 22.0]:
		var cz: float = float(canal_z_raw)
		var ctag := "North" if cz < 0.0 else "South"
		Greybox.add_box(ground, "InnerCanalBridge_%s" % ctag, Vector3(10.0, -0.35, cz), Vector3(9.0, 0.7, 8.0), "bridge", true)
		Greybox.add_box(structures, "InnerCanalRailW_%s" % ctag, Vector3(5.8, 0.65, cz), Vector3(0.6, 1.3, 8.0), "road", true)
		Greybox.add_box(structures, "InnerCanalRailE_%s" % ctag, Vector3(14.2, 0.65, cz), Vector3(0.6, 1.3, 8.0), "road", true)

		Greybox.add_box(ground, "OuterCanalBridge_%s" % ctag, Vector3(-19.0, -0.35, cz), Vector3(8.0, 0.7, 8.0), "bridge", true)
		Greybox.add_box(structures, "OuterCanalRailW_%s" % ctag, Vector3(-22.7, 0.65, cz), Vector3(0.6, 1.3, 8.0), "road", true)
		Greybox.add_box(structures, "OuterCanalRailE_%s" % ctag, Vector3(-15.3, 0.65, cz), Vector3(0.6, 1.3, 8.0), "road", true)

	# Poros Pelabuhan Causeway (exact X: -42..-26 span, edge-to-edge with CenterHarborDeck)
	Greybox.add_box(ground, "HarborCauseway", Vector3(-34.0, -0.45, 0.0), Vector3(16.0, 0.9, 12.0), "bridge", true)
	Greybox.add_box(ground, "HarborCausewayGold", Vector3(-34.0, 0.02, 0.0), Vector3(16.0, 0.04, 4.2), "ceremonial", false)
	Greybox.add_box(structures, "CausewayRailN", Vector3(-34.275, 0.65, -5.7), Vector3(15.45, 1.3, 0.7), "road", true)
	Greybox.add_box(structures, "CausewayRailS", Vector3(-34.275, 0.65, 5.7), Vector3(15.45, 1.3, 0.7), "road", true)
	Greybox.add_landmark_label(landmarks, "LabelPorosPelabuhan", "Poros Pelabuhan Barat", Vector3(-34.0, 4.2, 0.0))

	# Pons Maris Grand Bridge (X: +20..+42, Z: -6..+6, sloped deck + sloped gold inlay)
	Greybox.add_ramp(ground, "PonsMarisDeck", Vector3(20.0, 0.0, 0.0), Vector3(42.0, 0.9, 0.0), 12.0, "bridge", 0.9)
	Greybox.add_ramp(ground, "PonsMarisGold", Vector3(20.0, 0.04, 0.0), Vector3(42.0, 0.94, 0.0), 4.0, "ceremonial", 0.04, false)
	Greybox.add_ramp(structures, "PonsMarisRailN", Vector3(20.0, 1.15, -5.7), Vector3(42.0, 2.05, -5.7), 0.7, "road", 1.3)
	Greybox.add_ramp(structures, "PonsMarisRailS", Vector3(20.0, 1.15, 5.7), Vector3(42.0, 2.05, 5.7), 0.7, "road", 1.3)
	for pier_x_raw in [26.0, 34.0]:
		var pier_x: float = float(pier_x_raw)
		Greybox.add_box(structures, "PonsPierN_%d" % int(pier_x), Vector3(pier_x, -1.2, -5.2), Vector3(2.2, 3.0, 1.8), "wall", false)
		Greybox.add_box(structures, "PonsPierS_%d" % int(pier_x), Vector3(pier_x, -1.2, 5.2), Vector3(2.2, 3.0, 1.8), "wall", false)
	Greybox.add_box(landmarks, "BridgeArchN", Vector3(31.0, 1.8, -5.6), Vector3(2.4, 2.8, 1.8), "road", false)
	Greybox.add_overhead_box(landmarks, "BridgeArchNUpper", Vector3(31.0, 5.8, -5.6), Vector3(2.4, 5.2, 1.8), "road")
	Greybox.add_box(landmarks, "BridgeArchS", Vector3(31.0, 1.8, 5.6), Vector3(2.4, 2.8, 1.8), "road", false)
	Greybox.add_overhead_box(landmarks, "BridgeArchSUpper", Vector3(31.0, 5.8, 5.6), Vector3(2.4, 5.2, 1.8), "road")
	Greybox.add_overhead_box(landmarks, "BridgeArchTop", Vector3(31.0, 8.2, 0.0), Vector3(2.6, 1.6, 13.0), "ceremonial")
	Greybox.add_box(landmarks, "WingedStatueN", Vector3(22.2, 3.4, -6.8), Vector3(2.4, 6.8, 2.4), "ceremonial", true)
	Greybox.add_box(landmarks, "WingedStatueS", Vector3(22.2, 3.4, 6.8), Vector3(2.4, 6.8, 2.4), "ceremonial", true)
	Greybox.add_landmark_label(landmarks, "LabelPonsMaris", "Pons Maris", Vector3(31.0, 10.2, 0.0))

	# Central West-East Harbor Axis Road & Plaza (clean 4 cm layering, edge-to-edge with causeway)
	Greybox.add_box(ground, "HarborAxisGold", Vector3(-3.0, 0.02, 0.0), Vector3(46.0, 0.04, 4.2), "ceremonial", false)
	Greybox.add_cylinder(ground, "HarborPlazaMedallion", Vector3(-4.0, 0.06, 0.0), 5.6, 5.6, 0.04, "ceremonial", false, 24)

	# North Harbor District: Galangan Kapal Berlayar Cahaya + Moored Light-Sail Ship Silhouettes
	Greybox.add_box(landmarks, "GalanganKapal", Vector3(-7.0, 5.25, -38.0), Vector3(15.0, 10.5, 13.0), "landmark", true)
	Greybox.add_box(landmarks, "GalanganRoof", Vector3(-7.0, 11.2, -38.0), Vector3(15.8, 1.4, 13.8), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelGalangan", "Galangan Kapal Cahaya", Vector3(-7.0, 13.8, -38.0))

	# Wooden/marble harbor finger piers + 3 moored ship silhouettes in western harbor basin
	for ship_z_raw in [-44.0, -34.0, 36.0]:
		var sz: float = float(ship_z_raw)
		Greybox.add_box(structures, "FingerPier_%d" % int(sz), Vector3(-29.5, -0.8, sz + 3.2), Vector3(7.0, 1.4, 1.8), "bridge", false)
		# Stylized hull + glowing light-sail mast
		Greybox.add_box(landmarks, "ShipHull_%d" % int(sz), Vector3(-34.0, -1.3, sz), Vector3(8.5, 1.4, 3.0), "house", false)
		Greybox.add_cylinder(landmarks, "ShipMast_%d" % int(sz), Vector3(-34.0, 1.6, sz), 0.16, 0.2, 5.2, "road", false, 8)
		Greybox.add_box(landmarks, "ShipLightSail_%d" % int(sz), Vector3(-34.0, 2.2, sz), Vector3(0.25, 3.8, 3.6), "crystal", false)

	# Estuary Waterfall Park (Taman Air Terjun Muara) & Canal Residences North of Axis
	Greybox.add_box(ground, "TamanMuaraGrass", Vector3(-4.0, 0.02, -12.0), Vector3(20.0, 0.05, 10.0), "grass", false)
	Greybox.add_box(water_cliffs, "EstuarySpill", Vector3(2.0, -0.9, -18.2), Vector3(4.5, 2.2, 1.4), "waterfall", false)
	Greybox.add_landmark_label(landmarks, "LabelTamanMuara", "Taman Air Terjun Muara", Vector3(-2.0, 4.0, -12.0), Color("#D9F4FF"))
	Greybox.add_box(structures, "HouseCanalN1", Vector3(-11.0, 3.75, -12.0), Vector3(7.5, 7.5, 7.0), "house", true)
	Greybox.add_box(structures, "HouseCanalN2", Vector3(-4.0, 3.75, -49.5), Vector3(12.0, 7.5, 6.5), "house", true)

	# South Harbor District: Gudang Perbekalan, Paviliun Air Barat & Permukiman Pesisir Berkanal
	Greybox.add_box(landmarks, "GudangPelabuhan", Vector3(-6.5, 4.5, 12.0), Vector3(15.0, 9.0, 8.5), "landmark", true)
	Greybox.add_box(landmarks, "GudangRoof", Vector3(-6.5, 9.6, 12.0), Vector3(15.8, 1.2, 9.3), "roof", false)
	Greybox.add_landmark_label(landmarks, "LabelGudangLaut", "Gudang Logistik Laut", Vector3(-6.5, 11.8, 12.0))

	Greybox.add_box(ground, "GardenWestSouth", Vector3(-4.5, 0.02, 36.5), Vector3(21.0, 0.05, 18.0), "grass", false)
	Greybox.add_resonantia_pavilion(landmarks, "PaviliunBarat", Vector3(-4.5, 0.0, 36.5), 4.0)

	var coastal_houses := [
		[Vector3(-12.5, 3.75, 47.5), Vector3(9.5, 7.5, 7.0)],
		[Vector3(-1.5, 4.0, 47.5), Vector3(9.0, 8.0, 7.0)],
		[Vector3(-13.5, 3.5, 31.0), Vector3(6.5, 7.0, 6.5)],
	]
	for i in range(coastal_houses.size()):
		var h: Array = coastal_houses[i]
		Greybox.add_box(structures, "HouseCoastal_%d" % i, h[0], h[1], "house", true)

	# Prabha Crystal lanterns along Poros Pelabuhan and Pons Maris
	for x_pos_raw in [-36.0, -28.0, -10.0, 6.0, 26.0, 36.0]:
		var x_pos: float = float(x_pos_raw)
		var y_base: float = 0.65 if x_pos > 30.0 else (0.25 if x_pos > 20.0 else 0.0)
		Greybox.add_crystal_lantern(landmarks, "LanternN_%d" % int(x_pos), Vector3(x_pos, y_base, -5.8))
		Greybox.add_crystal_lantern(landmarks, "LanternS_%d" % int(x_pos), Vector3(x_pos, y_base, 5.8))

	# Coastal cypresses & estuary park trees
	Greybox.add_garden_tree(landmarks, "EstuaryTreeA", Vector3(-3.0, 0.0, -14.0), 1.05, false)
	Greybox.add_cypress_tree(landmarks, "EstuaryCypress", Vector3(3.5, 0.0, -9.5), 1.1, false)
	Greybox.add_cypress_tree(landmarks, "WestGardenCypressA", Vector3(-12.5, 0.0, 39.0), 1.1, false)
	Greybox.add_garden_tree(landmarks, "WestGardenTreeB", Vector3(3.5, 0.0, 39.0), 1.05, false)
