@tool
extends AvalerionMapBase


func _build_greybox() -> void:
	var ground := get_node_or_null("Geometry/Ground") as Node3D
	var structures := get_node_or_null("Geometry/Structures") as Node3D
	var landmarks := get_node_or_null("Landmarks") as Node3D
	if not ground or not structures or not landmarks:
		return

	# Circular observation & barrier sanctum deck high atop Turris Lucis (radius 16 m)
	Greybox.add_cylinder(ground, "SanctumFloor", Vector3(0.0, -0.5, 0.0), 16.0, 16.0, 1.0, "marble_floor", true, 24)
	Greybox.add_cylinder(ground, "InnerRuneRing", Vector3(0.0, 0.02, 0.0), 11.5, 11.5, 0.04, "ceremonial", false, 24)
	Greybox.add_cylinder(ground, "CenterWalkRing", Vector3(0.0, 0.06, 0.0), 9.6, 9.6, 0.04, "marble_floor", false, 24)

	# Central Radiant Crystal Barrier Conduit Pillar (channeling the dome skyward)
	Greybox.add_cylinder(landmarks, "ConduitPedestal", Vector3(0.0, 0.8, 0.0), 3.6, 4.2, 1.6, "road", true, 12)
	Greybox.add_cylinder(landmarks, "BarrierLightBeam", Vector3(0.0, 12.0, 0.0), 1.8, 2.2, 22.0, "crystal", false, 16)
	Greybox.add_box(landmarks, "GoldenWingFrameW", Vector3(-2.6, 10.0, 0.0), Vector3(0.9, 12.0, 1.6), "ceremonial", false)
	Greybox.add_box(landmarks, "GoldenWingFrameE", Vector3(2.6, 10.0, 0.0), Vector3(0.9, 12.0, 1.6), "ceremonial", false)
	Greybox.add_landmark_label(landmarks, "LabelConduit", "Inti Kubah Cahaya (Turris Lucis)", Vector3(0.0, 14.5, 0.0), Color("#D9F4FF"))

	# Perimeter open-air arched parapet ring (16 segments, leaving only South stair opening i == 4 open)
	var segs := 16
	var ring_r := 15.6
	for i in range(segs):
		if i == 4:
			continue
		var ang := TAU * float(i) / float(segs)
		var pos := Vector3(cos(ang) * ring_r, 0.85, sin(ang) * ring_r)
		var rail := Greybox.add_box(structures, "ParapetSeg_%d" % i, pos, Vector3(6.0, 1.7, 1.0), "road", true)
		rail.rotation.y = -ang + PI * 0.5
		if i % 2 == 0:
			var col_pos := Vector3(cos(ang) * (ring_r - 0.8), 4.5, sin(ang) * (ring_r - 0.8))
			Greybox.add_cylinder(structures, "TowerColumn_%d" % i, col_pos, 0.55, 0.65, 9.0, "road", false, 10)
			Greybox.add_crystal_lantern(landmarks, "TowerCrystal_%d" % i, Vector3(cos(ang) * (ring_r - 2.2), 0.0, sin(ang) * (ring_r - 2.2)))

	# South stair framing down to Ruang Dewan (2F)
	Greybox.add_box(structures, "StairFrameW", Vector3(-3.2, 1.2, 14.2), Vector3(0.8, 2.4, 3.2), "ceremonial", true)
	Greybox.add_box(structures, "StairFrameE", Vector3(3.2, 1.2, 14.2), Vector3(0.8, 2.4, 3.2), "ceremonial", true)

	# Four Arcane Barrier Resonance Plinths around the conduit
	for ang_raw in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		var ang: float = float(ang_raw)
		var ppos := Vector3(cos(ang) * 7.8, 0.9, sin(ang) * 7.8)
		Greybox.add_box(landmarks, "ResonancePlinth_%d" % int(rad_to_deg(ang)), ppos, Vector3(1.8, 1.8, 1.8), "landmark", true)
		Greybox.add_box(landmarks, "ResonanceOrb_%d" % int(rad_to_deg(ang)), ppos + Vector3(0.0, 1.4, 0.0), Vector3(0.7, 0.9, 0.7), "crystal", false)
