@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Main polished marble floor (36 x 48 m)
	Greybox.add_box(ground, "AtriumFloor", Vector3(0.0, -0.5, 0.0), Vector3(36.0, 1.0, 48.0), "marble_floor", true)
	# Ceremonial gold aisle & winged-star floor medallion (clean 4 cm layering, zero Z-fighting)
	Greybox.add_box(ground, "CeremonialAisle", Vector3(0.0, 0.02, 4.0), Vector3(5.2, 0.04, 34.0), "carpet", false)
	Greybox.add_cylinder(ground, "WingedStarMedallion", Vector3(0.0, 0.06, 6.0), 5.4, 5.4, 0.04, "ceremonial", false, 32)
	Greybox.add_landmark_label(landmarks, "LabelMedallion", "Atrium Lucis (1F)", Vector3(0.0, 4.5, 6.0))

	# Grand central stair ramp reaching Y=+2.22 right at UpperAltarDais edge (Z=-14.4)
	Greybox.add_ramp(ground, "GrandCentralStair", Vector3(0.0, 0.0, -7.2), Vector3(0.0, 2.22, -14.4), 10.5, "road", 0.7)
	Greybox.add_box(ground, "UpperAltarDais", Vector3(0.0, 1.1, -19.2), Vector3(22.0, 2.2, 9.6), "marble_floor", true)
	Greybox.add_box(ground, "DaisCarpet", Vector3(0.0, 2.23, -19.2), Vector3(6.5, 0.04, 9.2), "carpet", false)
	# Dais balustrades left & right of grand stair
	Greybox.add_box(structures, "DaisRailW", Vector3(-8.2, 2.8, -14.4), Vector3(5.6, 1.2, 0.8), "road", true)
	Greybox.add_box(structures, "DaisRailE", Vector3(8.2, 2.8, -14.4), Vector3(5.6, 1.2, 0.8), "road", true)

	# Monumental Radiant Winged Light Crest flanking Council Chamber entrance on North Dais
	Greybox.add_box(landmarks, "AltarWingW", Vector3(-4.2, 6.8, -22.8), Vector3(2.8, 6.2, 1.0), "ceremonial", false)
	Greybox.add_box(landmarks, "AltarWingE", Vector3(4.2, 6.8, -22.8), Vector3(2.8, 6.2, 1.0), "ceremonial", false)
	Greybox.add_cylinder(landmarks, "AltarLightCore", Vector3(0.0, 7.2, -22.8), 1.3, 1.3, 3.0, "crystal", false, 16)

	# Twin rows of spiral marble colonnade pillars & hanging banners
	for z_raw in [14.0, 7.0, 0.0, -7.0, -14.0]:
		var pz: float = float(z_raw)
		Greybox.add_cylinder(structures, "PillarW_%d" % int(pz), Vector3(-10.2, 5.0, pz), 0.75, 0.85, 10.0, "road", true, 12)
		Greybox.add_cylinder(structures, "PillarE_%d" % int(pz), Vector3(10.2, 5.0, pz), 0.75, 0.85, 10.0, "road", true, 12)
		Greybox.add_box(landmarks, "BannerW_%d" % int(pz), Vector3(-10.2, 5.2, pz + 1.0), Vector3(1.4, 3.4, 0.15), "ceremonial", false)
		Greybox.add_box(landmarks, "BannerE_%d" % int(pz), Vector3(10.2, 5.2, pz + 1.0), Vector3(1.4, 3.4, 0.15), "ceremonial", false)

	# Side gallery raised balcony ledges (visual framing along West & East walls)
	Greybox.add_box(structures, "GalleryBalconyW", Vector3(-15.8, 5.5, 0.0), Vector3(4.2, 0.8, 44.0), "road", false)
	Greybox.add_box(structures, "GalleryBalconyE", Vector3(15.8, 5.5, 0.0), Vector3(4.2, 0.8, 44.0), "road", false)

	# Perimeter Walls (North/West/East tall for grandeur; South cutaway low for top-down camera)
	Greybox.add_box(structures, "NorthWallW", Vector3(-11.2, 5.5, -23.5), Vector3(13.6, 11.0, 1.4), "road", true)
	Greybox.add_box(structures, "NorthWallE", Vector3(11.2, 5.5, -23.5), Vector3(13.6, 11.0, 1.4), "road", true)
	Greybox.add_box(structures, "WestWallN", Vector3(-17.5, 5.0, -18.5), Vector3(1.4, 10.0, 11.0), "road", true)
	Greybox.add_box(structures, "WestWallS", Vector3(-17.5, 5.0, 9.0), Vector3(1.4, 10.0, 30.0), "road", true)
	Greybox.add_box(structures, "EastWallN", Vector3(17.5, 5.0, -18.5), Vector3(1.4, 10.0, 11.0), "road", true)
	Greybox.add_box(structures, "EastWallS", Vector3(17.5, 5.0, 9.0), Vector3(1.4, 10.0, 30.0), "road", true)
	# Cutaway low south wall framing entrance from Porta Lucis
	Greybox.add_box(structures, "SouthWallCutW", Vector3(-11.5, 0.9, 23.5), Vector3(13.0, 1.8, 1.2), "wall", true)
	Greybox.add_box(structures, "SouthWallCutE", Vector3(11.5, 0.9, 23.5), Vector3(13.0, 1.8, 1.2), "wall", true)

	# Crystal chandeliers / lanterns
	for lz_raw in [12.0, 0.0, -12.0]:
		var lz: float = float(lz_raw)
		Greybox.add_crystal_lantern(landmarks, "LanternW_%d" % int(lz), Vector3(-6.2, 0.0, lz))
		Greybox.add_crystal_lantern(landmarks, "LanternE_%d" % int(lz), Vector3(6.2, 0.0, lz))
