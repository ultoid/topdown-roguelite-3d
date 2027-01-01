@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Sacred Forge Hall (36 x 30 m, matching Balai Tempa Suci concept art)
	Greybox.add_box(ground, "ForgeFloor", Vector3(0.0, -0.5, 0.0), Vector3(36.0, 1.0, 30.0), "marble_floor", true)
	Greybox.add_box(ground, "WorkPadWest", Vector3(-8.5, 0.02, -1.5), Vector3(13.0, 0.04, 16.0), "bridge", false)
	Greybox.add_box(ground, "WorkPadEast", Vector3(8.5, 0.02, -1.5), Vector3(13.0, 0.04, 16.0), "road", false)

	# North Wall Twin Sacred Hearths (white marble chimneys with glowing ember cores)
	for hx_raw in [-9.5, 0.0]:
		var hx: float = float(hx_raw)
		Greybox.add_box(landmarks, "HearthChimney_%d" % int(hx), Vector3(hx, 3.8, -12.6), Vector3(5.2, 7.6, 3.2), "road", true)
		Greybox.add_box(landmarks, "HearthFire_%d" % int(hx), Vector3(hx, 1.4, -11.0), Vector3(2.8, 2.2, 0.6), "hearth", false)

	# West Forge Station: Radiant Crystal Anvil + Quench Trough + Shield/Armor Stand
	Greybox.add_box(landmarks, "CrystalAnvilBase", Vector3(-8.5, 0.45, -1.5), Vector3(1.8, 0.9, 1.6), "road", true)
	Greybox.add_box(landmarks, "CrystalAnvilTop", Vector3(-8.5, 1.15, -1.5), Vector3(2.4, 0.6, 1.3), "crystal", false)
	Greybox.add_box(structures, "QuenchTrough", Vector3(-13.5, 0.55, -5.0), Vector3(2.4, 1.1, 1.8), "pavilion", true)
	Greybox.add_box(structures, "ArmorStand", Vector3(-14.2, 1.1, 4.5), Vector3(2.2, 2.2, 4.2), "house", true)
	Greybox.add_landmark_label(landmarks, "LabelAnvil", "Paron Kristal Suci (Tempa & Upgrade)", Vector3(-8.5, 3.8, -1.5), Color("#D9F4FF"))

	# East Station: Prabha Lantern & Rune Enchanting Workbench + Crystal Reagent Racks
	Greybox.add_box(landmarks, "EnchantWorkbench", Vector3(8.5, 0.6, -1.5), Vector3(7.5, 1.2, 2.8), "wood", true)
	Greybox.add_box(landmarks, "WorkbenchLantern", Vector3(8.5, 1.65, -1.5), Vector3(0.9, 1.1, 0.9), "crystal", false)
	Greybox.add_box(structures, "IngotTable", Vector3(10.5, 0.55, 5.5), Vector3(5.2, 1.1, 2.2), "wood", true)
	Greybox.add_box(structures, "ReagentShelf", Vector3(15.2, 1.6, -3.5), Vector3(1.6, 3.2, 9.0), "wood", true)
	Greybox.add_landmark_label(landmarks, "LabelEnchant", "Meja Lentera & Synthesis Kristal", Vector3(8.5, 3.8, -1.5))

	# Vaulted colonnade pillars & perimeter walls (South cutaway low)
	for px_raw in [-15.5, 15.5]:
		var px: float = float(px_raw)
		for pz_raw in [-8.0, 0.0, 8.0]:
			var pz: float = float(pz_raw)
			Greybox.add_cylinder(structures, "ForgePillar_%d_%d" % [int(px), int(pz)], Vector3(px, 4.5, pz), 0.6, 0.7, 9.0, "road", true, 10)
	Greybox.add_box(structures, "NorthWall", Vector3(0.0, 4.5, -14.5), Vector3(36.0, 9.0, 1.2), "road", true)
	Greybox.add_box(structures, "WestWall", Vector3(-17.5, 4.5, 0.55), Vector3(1.2, 9.0, 28.9), "road", true)
	Greybox.add_box(structures, "EastWall", Vector3(17.5, 4.5, 0.55), Vector3(1.2, 9.0, 28.9), "road", true)
	Greybox.add_box(structures, "SouthCutW", Vector3(-11.5, 0.9, 14.5), Vector3(13.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthCutE", Vector3(11.5, 0.9, 14.5), Vector3(13.0, 1.8, 1.2), "wall", true)
