extends Node3D
class_name AvalerionCastle3D

var _float_islands: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _time: float = 0.0

var _marble_mat: StandardMaterial3D
var _marble_warm_mat: StandardMaterial3D
var _gold_mat: StandardMaterial3D
var _cliff_mat: StandardMaterial3D
var _grass_top_mat: StandardMaterial3D
var _mountain_mat: StandardMaterial3D
var _snow_mat: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _water_mat: StandardMaterial3D
var _cloud_mat: StandardMaterial3D
var _bird_mat: StandardMaterial3D


func _ready() -> void:
	_init_materials()
	_build_distant_mountains()
	_build_citadel_cliff_and_keep()
	_build_viaduct_bridge()
	_build_beacon_spire()
	_build_lower_city_terrace()
	_build_waterfalls()
	_build_floating_islands()
	_build_valley_clouds()
	_build_circling_birds()


func _process(delta: float) -> void:
	_time += delta
	for entry in _float_islands:
		var node: Node3D = entry["node"]
		if is_instance_valid(node):
			node.position.y = entry["base_y"] + sin(_time * entry["speed"] + entry["phase"]) * entry["amp"]
	for b in _birds:
		var bird: Node3D = b["node"]
		if is_instance_valid(bird):
			var angle: float = _time * b["speed"] + b["phase"]
			var center: Vector3 = b["center"]
			var radius: float = b["radius"]
			var next_pos := Vector3(
				center.x + cos(angle) * radius,
				center.y + sin(angle * 2.0) * 0.55,
				center.z + sin(angle) * radius * 0.55
			)
			var tangent := Vector3(-sin(angle) * radius, 0.0, cos(angle) * radius * 0.55)
			bird.position = next_pos
			if not tangent.is_zero_approx():
				bird.rotation.y = atan2(tangent.x, tangent.z)
			var flap := sin(_time * 8.5 + b["phase"] * 3.0) * 0.45
			var lw: Node3D = b["left_wing"]
			var rw: Node3D = b["right_wing"]
			if is_instance_valid(lw): lw.rotation.z = flap
			if is_instance_valid(rw): rw.rotation.z = -flap


func _init_materials() -> void:
	_marble_mat = _mat(Color(0.78, 0.76, 0.71), 0.84)
	_marble_warm_mat = _mat(Color(0.64, 0.60, 0.54), 0.88)
	_gold_mat = _mat(Color(0.85, 0.64, 0.22), 0.36, 0.52, Color(0.85, 0.62, 0.18), 0.06)
	_cliff_mat = _mat(Color(0.36, 0.34, 0.33), 0.96)
	_grass_top_mat = _mat(Color(0.24, 0.36, 0.15), 0.95)
	_mountain_mat = _mat(Color(0.38, 0.41, 0.50), 0.98)
	_snow_mat = _mat(Color(0.82, 0.81, 0.78), 0.90)
	_glow_mat = _mat(Color(0.68, 0.88, 0.98), 0.25, 0.0, Color(0.45, 0.78, 0.96), 1.15)
	_water_mat = _mat(Color(0.54, 0.76, 0.90, 0.78), 0.28, 0.0, Color(0.38, 0.62, 0.80), 0.15)
	_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_mat = _mat(Color(0.86, 0.82, 0.76, 0.52), 1.0, 0.0, Color(0.82, 0.78, 0.72), 0.05)
	_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bird_mat = _mat(Color(0.92, 0.90, 0.86), 0.75)


func _mat(col: Color, rough: float, metal: float = 0.0, emissive: Color = Color.BLACK, emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = emit_e
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _add_cyl(parent: Node3D, top_r: float, bot_r: float, height: float, segs: int, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bot_r
	mesh.height = height
	mesh.radial_segments = segs
	mesh.rings = 1
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _add_spire(parent: Node3D, pos: Vector3, radius: float, body_h: float, roof_h: float, has_crown: bool = false, has_orb: bool = false) -> Node3D:
	var tower := Node3D.new()
	tower.position = pos
	parent.add_child(tower)
	# Base plinth
	_add_cyl(tower, radius * 1.15, radius * 1.28, body_h * 0.22, 6, Vector3(0, body_h * 0.11, 0), _marble_warm_mat)
	# Main shaft
	_add_cyl(tower, radius * 0.92, radius, body_h, 6, Vector3(0, body_h * 0.5, 0), _marble_mat)
	# Golden cornice rings
	_add_cyl(tower, radius * 1.08, radius * 1.02, 0.35, 6, Vector3(0, body_h * 0.72, 0), _gold_mat)
	_add_cyl(tower, radius * 1.12, radius * 0.98, 0.42, 6, Vector3(0, body_h, 0), _gold_mat)
	# Glowing lancet window strip
	_add_box(tower, Vector3(radius * 0.36, body_h * 0.36, radius * 1.98), Vector3(0, body_h * 0.55, 0), _glow_mat)
	# Pointed low-poly spire roof
	_add_cyl(tower, 0.08, radius * 1.02, roof_h, 6, Vector3(0, body_h + roof_h * 0.5, 0), _marble_mat)
	# Gold tip finial
	_add_cyl(tower, 0.02, radius * 0.26, roof_h * 0.42, 5, Vector3(0, body_h + roof_h + roof_h * 0.16, 0), _gold_mat)
	if has_crown:
		# Iconic Avalerion twin golden wing-fins crowning the spire
		_add_box(tower, Vector3(0.28, roof_h * 0.92, radius * 0.72), Vector3(-radius * 0.72, body_h + roof_h * 0.58, 0), _gold_mat, Vector3(0, 0, 14))
		_add_box(tower, Vector3(0.28, roof_h * 0.92, radius * 0.72), Vector3(radius * 0.72, body_h + roof_h * 0.58, 0), _gold_mat, Vector3(0, 0, -14))
	if has_orb:
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radius * 0.56
		sm.height = radius * 1.12
		sm.radial_segments = 10
		sm.rings = 6
		orb.mesh = sm
		orb.material_override = _glow_mat
		orb.position = Vector3(0, body_h + roof_h * 0.58, 0)
		tower.add_child(orb)
	return tower


func _build_citadel_cliff_and_keep() -> void:
	var citadel := Node3D.new()
	citadel.name = "GrandCitadel"
	citadel.position = Vector3(-9.5, -1.5, -3.0)
	add_child(citadel)

	# Faceted rocky cliff plateau
	_add_cyl(citadel, 9.8, 12.6, 12.5, 8, Vector3(0, 2.5, 0), _cliff_mat)
	_add_cyl(citadel, 6.2, 8.4, 11.0, 7, Vector3(-7.5, 1.4, 2.2), _cliff_mat)
	_add_cyl(citadel, 5.2, 7.2, 8.5, 7, Vector3(7.4, 0.2, 3.2), _cliff_mat)
	_add_cyl(citadel, 9.4, 9.8, 0.8, 8, Vector3(0, 8.8, 0), _grass_top_mat)

	# Terraced castle base walls & grand cathedral hall
	_add_box(citadel, Vector3(13.2, 3.8, 8.4), Vector3(0, 10.8, 0), _marble_warm_mat)
	_add_box(citadel, Vector3(13.6, 0.55, 8.8), Vector3(0, 12.8, 0), _gold_mat)
	_add_box(citadel, Vector3(9.0, 4.6, 6.0), Vector3(0, 14.4, -0.4), _marble_mat)
	_add_box(citadel, Vector3(9.4, 0.45, 6.4), Vector3(0, 16.8, -0.4), _gold_mat)

	# Central soaring Avalerion Grand Spire
	_add_spire(citadel, Vector3(0, 16.6, -0.4), 2.15, 10.5, 6.8, true, true)
	# Flanking inner spires
	_add_spire(citadel, Vector3(-4.2, 13.0, 0.6), 1.35, 7.2, 4.6, false, false)
	_add_spire(citadel, Vector3(4.2, 13.0, 0.6), 1.35, 7.2, 4.6, false, false)
	# Outer curtain towers
	_add_spire(citadel, Vector3(-6.8, 10.4, 2.4), 1.1, 5.6, 3.4, false, false)
	_add_spire(citadel, Vector3(6.4, 10.2, 2.4), 1.1, 5.4, 3.4, false, false)
	# Back cathedral pinnacle
	_add_spire(citadel, Vector3(-2.1, 15.2, -2.5), 1.15, 7.8, 4.8, false, false)
	_add_spire(citadel, Vector3(2.1, 15.2, -2.5), 1.15, 7.8, 4.8, false, false)

	# Lower golden domed pavilion on the front-left terrace (from Image 2)
	var pav := Node3D.new()
	pav.position = Vector3(-4.5, 8.8, 5.6)
	citadel.add_child(pav)
	_add_cyl(pav, 2.6, 3.0, 1.4, 8, Vector3(0, 0.7, 0), _marble_warm_mat)
	for i in range(6):
		var a := float(i) * TAU / 6.0
		_add_cyl(pav, 0.18, 0.22, 2.6, 5, Vector3(cos(a) * 2.0, 2.7, sin(a) * 2.0), _marble_mat)
	_add_cyl(pav, 0.15, 2.6, 2.3, 6, Vector3(0, 5.0, 0), _gold_mat)


func _build_viaduct_bridge() -> void:
	var bridge := Node3D.new()
	bridge.name = "ViaductBridge"
	add_child(bridge)
	# Spans from Citadel (-3, 8.6, 0.5) to Beacon Tower (5.8, 7.2, 3.6)
	var start_p := Vector3(-3.2, 8.5, -0.5)
	var end_p := Vector3(5.6, 7.1, 3.2)
	var mid := (start_p + end_p) * 0.5
	var span := end_p - start_p
	var length := span.length()
	var yaw := atan2(span.x, span.z)
	var pitch := -atan2(span.y, Vector2(span.x, span.z).length())

	var deck := Node3D.new()
	deck.position = mid
	deck.rotation = Vector3(pitch, yaw, 0.0)
	bridge.add_child(deck)
	_add_box(deck, Vector3(1.8, 0.55, length), Vector3.ZERO, _marble_mat)
	_add_box(deck, Vector3(0.16, 0.48, length), Vector3(-0.85, 0.45, 0), _gold_mat)
	_add_box(deck, Vector3(0.16, 0.48, length), Vector3(0.85, 0.45, 0), _gold_mat)

	# Tall viaduct stone piers
	for i in range(1, 5):
		var t := float(i) / 5.0
		var p := start_p.lerp(end_p, t)
		_add_box(bridge, Vector3(1.2, 10.5, 1.2), Vector3(p.x, p.y - 5.4, p.z), _marble_warm_mat)

	# Distant aqueduct behind citadel leading right
	_add_box(bridge, Vector3(14.0, 0.6, 1.1), Vector3(4.5, 9.8, -6.5), _marble_warm_mat)
	for i in range(6):
		_add_box(bridge, Vector3(0.8, 8.5, 0.9), Vector3(-1.5 + float(i) * 2.4, 5.4, -6.5), _marble_warm_mat)


func _build_beacon_spire() -> void:
	var beacon := Node3D.new()
	beacon.name = "GoldenBeaconSpire"
	beacon.position = Vector3(6.2, -1.8, 3.8)
	add_child(beacon)
	_add_cyl(beacon, 3.8, 5.6, 9.4, 7, Vector3(0, 3.8, 0), _cliff_mat)
	_add_cyl(beacon, 3.4, 3.9, 1.0, 7, Vector3(0, 8.8, 0), _marble_warm_mat)
	_add_spire(beacon, Vector3(0, 9.2, 0), 1.65, 9.2, 5.4, true, true)


func _build_lower_city_terrace() -> void:
	var city := Node3D.new()
	city.name = "LowerCity"
	city.position = Vector3(13.5, 0.2, -4.5)
	add_child(city)
	_add_cyl(city, 7.5, 9.5, 7.2, 7, Vector3(0, 1.2, 0), _cliff_mat)
	_add_box(city, Vector3(10.5, 1.4, 7.5), Vector3(0, 5.2, 0), _marble_warm_mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4042026
	for i in range(14):
		var bx := rng.randf_range(-4.2, 4.2)
		var bz := rng.randf_range(-2.6, 2.6)
		var bh := rng.randf_range(1.4, 3.2)
		var bw := rng.randf_range(1.0, 1.8)
		_add_box(city, Vector3(bw, bh, bw), Vector3(bx, 5.9 + bh * 0.5, bz), _marble_mat)
		_add_cyl(city, 0.08, bw * 0.72, 0.9, 4, Vector3(bx, 5.9 + bh + 0.45, bz), _gold_mat, Vector3(0, 45, 0))
	_add_spire(city, Vector3(1.6, 6.0, -0.8), 1.05, 5.2, 3.2, false, false)


func _build_waterfalls() -> void:
	var falls := Node3D.new()
	falls.name = "Waterfalls"
	add_child(falls)
	_add_box(falls, Vector3(2.4, 11.5, 0.35), Vector3(-16.2, 1.5, 1.8), _water_mat, Vector3(8, 12, 0))
	_add_box(falls, Vector3(1.5, 9.0, 0.35), Vector3(-4.2, 0.8, 3.5), _water_mat, Vector3(6, -8, 0))


func _build_floating_islands() -> void:
	var configs := [
		{"pos": Vector3(18.5, 11.2, -1.5), "scale": 1.15, "amp": 0.45, "speed": 1.15, "phase": 0.0},
		{"pos": Vector3(23.5, 14.4, -7.2), "scale": 0.85, "amp": 0.55, "speed": 0.95, "phase": 2.1},
	]
	for cfg in configs:
		var island := Node3D.new()
		island.position = cfg["pos"]
		island.scale = Vector3.ONE * float(cfg["scale"])
		add_child(island)
		# Inverted low-poly floating rock cone
		_add_cyl(island, 2.6, 0.25, 4.2, 6, Vector3(0, -2.1, 0), _cliff_mat)
		_add_cyl(island, 2.7, 2.5, 0.55, 6, Vector3(0, 0.2, 0), _grass_top_mat)
		# Mini golden sanctuary obelisk on island
		_add_cyl(island, 0.55, 0.95, 2.1, 5, Vector3(0, 1.5, 0), _marble_mat)
		_add_cyl(island, 0.06, 0.65, 1.6, 5, Vector3(0, 3.3, 0), _gold_mat)
		_float_islands.append({
			"node": island,
			"base_y": cfg["pos"].y,
			"amp": cfg["amp"],
			"speed": cfg["speed"],
			"phase": cfg["phase"],
		})


func _build_distant_mountains() -> void:
	var peaks := [
		{"pos": Vector3(-24.0, 2.0, -22.0), "r": 14.0, "h": 24.0},
		{"pos": Vector3(16.0, 3.5, -24.0), "r": 16.5, "h": 31.0},
		{"pos": Vector3(31.0, 1.0, -18.0), "r": 13.0, "h": 21.0},
		{"pos": Vector3(-3.0, 0.5, -28.0), "r": 15.0, "h": 22.0},
	]
	for pk in peaks:
		var p: Vector3 = pk["pos"]
		var r: float = pk["r"]
		var h: float = pk["h"]
		_add_cyl(self, 0.35, r, h, 5, Vector3(p.x, p.y + h * 0.5 - 6.0, p.z), _mountain_mat)
		# Snow-lit upper peak cap
		_add_cyl(self, 0.35, r * 0.36, h * 0.34, 5, Vector3(p.x, p.y + h * 0.83 - 6.0, p.z), _snow_mat)


func _build_valley_clouds() -> void:
	var cloud_spots := [
		Vector3(-16.0, -1.6, 2.0), Vector3(-9.0, -2.0, 4.2), Vector3(-1.5, -2.2, 3.5),
		Vector3(6.5, -2.0, 4.8), Vector3(13.5, -1.6, 1.5), Vector3(20.0, -1.2, -2.5),
		Vector3(-12.5, 0.5, -4.5), Vector3(3.5, -0.5, -3.5),
	]
	var sm := SphereMesh.new()
	sm.radius = 4.2
	sm.height = 3.2
	sm.radial_segments = 8
	sm.rings = 5
	for spot in cloud_spots:
		var puff := MeshInstance3D.new()
		puff.mesh = sm
		puff.material_override = _cloud_mat
		puff.position = spot
		puff.scale = Vector3(1.85, 0.58, 1.1)
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)


func _build_circling_birds() -> void:
	var wing_mesh := BoxMesh.new()
	wing_mesh.size = Vector3(0.55, 0.05, 0.22)
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(0.14, 0.12, 0.42)
	for i in range(5):
		var bird := Node3D.new()
		var body := MeshInstance3D.new()
		body.mesh = body_mesh
		body.material_override = _bird_mat
		bird.add_child(body)

		var lw := Node3D.new()
		var lw_m := MeshInstance3D.new()
		lw_m.mesh = wing_mesh
		lw_m.material_override = _bird_mat
		lw_m.position = Vector3(-0.28, 0, 0)
		lw.add_child(lw_m)
		bird.add_child(lw)

		var rw := Node3D.new()
		var rw_m := MeshInstance3D.new()
		rw_m.mesh = wing_mesh
		rw_m.material_override = _bird_mat
		rw_m.position = Vector3(0.28, 0, 0)
		rw.add_child(rw_m)
		bird.add_child(rw)

		add_child(bird)
		_birds.append({
			"node": bird,
			"left_wing": lw,
			"right_wing": rw,
			"center": Vector3(-2.5 + float(i) * 3.0, 14.0 + float(i % 3) * 2.4, -1.0),
			"radius": 6.5 + float(i) * 1.4,
			"speed": 0.32 + float(i % 2) * 0.08,
			"phase": float(i) * 1.25,
		})
