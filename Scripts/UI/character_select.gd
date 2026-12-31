extends Node3D

const Maps := preload("res://Scripts/World/map_transfer.gd")
const FONT := preload("res://Assets/Fonts/final-fantasy-advance-ds.otf")
const AVALERION_CASTLE := preload("res://Scripts/UI/avalerion_castle_3d.gd")
const HECTOR_VISUAL := preload("res://Scenes/Entities/Player/hector_visual.tscn")
const CASSIAN_VISUAL := preload("res://Scenes/Entities/Player/cassian_visual.tscn")

const HERO_PROFILES := {
	"hector": {
		"name": "Hector",
		"role": "Paladin · Fighter",
		"badge": "P",
		"accent": Color(0.88, 0.72, 0.34),
		"description": "Paladin pelindung Avalerion yang mahir menggunakan Silver Sword dan Silver Shield. Tangguh di garis depan untuk menahan serangan musuh sekaligus menjaga rekan seperjalanannya.",
		"atk_type": "Phys ATK jarak dekat",
		"trait": "Pertahanan tinggi & tebasan beruntun",
		"partner": "Cassian (Sihir jarak sedang)",
		"difficulty": 3,
	},
	"cassian": {
		"name": "Cassian",
		"role": "Priest · Apprentice",
		"badge": "M",
		"accent": Color(0.56, 0.76, 0.98),
		"description": "Pendeta dan sarjana pembawa Elder Tree Staff. Mengandalkan serangan sihir jarak menengah untuk menekan musuh sementara rekannya menahan garis depan.",
		"atk_type": "Mag ATK jarak sedang",
		"trait": "Daya serang sihir cepat & jangkauan aman",
		"partner": "Hector (Pedang & perisai garis depan)",
		"difficulty": 4,
	},
}

const SHOWCASE_POS := Vector3(-0.42, 0.0, 1.35)
const SHOWCASE_ROT_Y := 0.22
const STANDBY_POS := {
	"hector": Vector3(-2.15, 0.0, -0.55),
	"cassian": Vector3(1.18, 0.0, -0.55),
}
const STANDBY_ROT_Y := {
	"hector": 0.42,
	"cassian": -0.32,
}

var selected_hero: String = "hector"
var hero_anchors := {}
var hero_models := {}
var hero_anim_players := {}
var hero_colliders := {}
var selection_ring: MeshInstance3D
var showcase_camera: Camera3D

var back_button: Button
var start_button: Button
var portrait_buttons := {}
var portrait_frames := {}
var badge_panel: Panel
var badge_label: Label
var hero_name_label: Label
var hero_role_label: Label
var desc_label: Label
var details_label: Label
var stars_label: Label
var level_label: Label
var _stage_tween: Tween


func _ready() -> void:
	PlayerHUD.hide()
	_build_environment()
	_build_plain_stage()
	_build_avalerion_backdrop()
	_build_characters()
	_build_camera()
	_build_ui()
	select_hero(selected_hero, true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		select_hero("hector")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		select_hero("cassian")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pick_character_at(event.position)


func _pick_character_at(screen_pos: Vector2) -> void:
	if not is_instance_valid(showcase_camera):
		return
	var origin := showcase_camera.project_ray_origin(screen_pos)
	var direction := showcase_camera.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 25.0, 256)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider: Object = hit.collider
	for hero_id in hero_colliders:
		if hero_colliders[hero_id] == collider:
			select_hero(hero_id)
			return


func _build_environment() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.18, 0.38, 0.68)
	sky_mat.sky_horizon_color = Color(0.84, 0.72, 0.56)
	sky_mat.ground_bottom_color = Color(0.30, 0.35, 0.26)
	sky_mat.ground_horizon_color = Color(0.70, 0.64, 0.54)
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.54, 0.66)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.82
	env.tonemap_white = 4.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.72, 0.78)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.15
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -42, 0)
	sun.light_color = Color(1.0, 0.90, 0.74)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.68
	add_child(sun)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-16, 148, 0)
	rim.light_color = Color(1.0, 0.82, 0.55)
	rim.light_energy = 0.28
	add_child(rim)


func _plain_height(x: float, z: float) -> float:
	var dist_center := Vector2(x * 0.55, (z - 0.5) * 0.7).length()
	var plateau_blend := smoothstep(2.4, 8.5, dist_center)
	var rolling := sin(x * 0.22) * 0.35 + cos(z * 0.19) * 0.28 + sin((x + z) * 0.14) * 0.22
	var ridge_drop := clampf((-z - 6.0) * 0.11, 0.0, 2.2)
	return rolling * plateau_blend - ridge_drop


func _build_plain_stage() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 44
	var rows := 32
	var width := 42.0
	var depth := 28.0
	var z_offset := -6.0
	for r in range(rows):
		for c in range(cols):
			var p00 := _grid_point(c, r, cols, rows, width, depth, z_offset)
			var p10 := _grid_point(c + 1, r, cols, rows, width, depth, z_offset)
			var p01 := _grid_point(c, r + 1, cols, rows, width, depth, z_offset)
			var p11 := _grid_point(c + 1, r + 1, cols, rows, width, depth, z_offset)
			_add_plain_vertex(st, p00)
			_add_plain_vertex(st, p10)
			_add_plain_vertex(st, p11)
			_add_plain_vertex(st, p00)
			_add_plain_vertex(st, p11)
			_add_plain_vertex(st, p01)
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	var plain := MeshInstance3D.new()
	plain.name = "PlainTerrain"
	plain.mesh = st.commit()
	plain.material_override = mat
	add_child(plain)

	_scatter_meadow_details()

	selection_ring = MeshInstance3D.new()
	selection_ring.name = "SelectionRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.62
	torus.outer_radius = 0.78
	torus.rings = 32
	torus.ring_segments = 8
	selection_ring.mesh = torus
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.92, 0.76, 0.34, 0.58)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.92, 0.74, 0.28)
	ring_mat.emission_energy_multiplier = 0.48
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	selection_ring.material_override = ring_mat
	selection_ring.scale = Vector3(1.0, 0.18, 1.0)
	add_child(selection_ring)


func _grid_point(c: int, r: int, cols: int, rows: int, width: float, depth: float, z_offset: float) -> Vector3:
	var x := (float(c) / float(cols) - 0.5) * width
	var z := (float(r) / float(rows) - 0.5) * depth + z_offset
	return Vector3(x, _plain_height(x, z), z)


func _add_plain_vertex(st: SurfaceTool, pos: Vector3) -> void:
	var path_dist := Vector2((pos.x + 0.4) * 0.7, (pos.z - 0.6) * 0.85).length()
	var grass_dark := Color(0.12, 0.26, 0.09)
	var grass_sun := Color(0.24, 0.40, 0.14)
	var dirt_warm := Color(0.32, 0.25, 0.16)
	var noise := 0.5 + 0.5 * sin(pos.x * 0.9 + pos.z * 0.7)
	var grass := grass_dark.lerp(grass_sun, noise * 0.75)
	var dirt_weight := 1.0 - smoothstep(1.2, 3.6, path_dist)
	var color := grass.lerp(dirt_warm, dirt_weight * 0.45)
	st.set_color(color)
	st.add_vertex(pos)


func _scatter_meadow_details() -> void:
	var props := Node3D.new()
	props.name = "MeadowDetails"
	add_child(props)

	var grass_mat := StandardMaterial3D.new()
	grass_mat.albedo_color = Color(0.16, 0.34, 0.10)
	grass_mat.roughness = 0.94
	var flower_mat := StandardMaterial3D.new()
	flower_mat.albedo_color = Color(0.86, 0.72, 0.28)
	flower_mat.roughness = 0.82
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.34, 0.34, 0.33)
	rock_mat.roughness = 0.96

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261231
	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(0.08, 0.32, 0.08)
	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.06
	flower_mesh.height = 0.10
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.34
	rock_mesh.height = 0.44

	for i in range(64):
		var x := rng.randf_range(-9.0, 7.5)
		var z := rng.randf_range(-7.5, 3.6)
		if Vector2(x + 0.4, z - 0.9).length() < 1.8:
			continue
		var y := _plain_height(x, z)
		var tuft := Node3D.new()
		tuft.position = Vector3(x, y, z)
		tuft.rotation.y = rng.randf_range(0.0, TAU)
		props.add_child(tuft)
		for b in range(3):
			var blade := MeshInstance3D.new()
			blade.mesh = blade_mesh
			blade.material_override = grass_mat
			var s := rng.randf_range(0.7, 1.35)
			blade.scale = Vector3(s, s, s)
			blade.position = Vector3(rng.randf_range(-0.14, 0.14), 0.12 * s, rng.randf_range(-0.14, 0.14))
			blade.rotation_degrees = Vector3(rng.randf_range(-16, 16), rng.randf_range(0, 180), rng.randf_range(-16, 16))
			tuft.add_child(blade)
		if i % 5 == 0:
			var flower := MeshInstance3D.new()
			flower.mesh = flower_mesh
			flower.material_override = flower_mat
			flower.position = Vector3(0.0, 0.28, 0.0)
			tuft.add_child(flower)

	var rock_spots := [
		Vector3(-4.1, 0.0, -1.8), Vector3(-3.5, 0.0, 2.2),
		Vector3(2.8, 0.0, -2.5), Vector3(-1.3, 0.0, -4.6),
		Vector3(1.9, 0.0, 2.1), Vector3(-5.2, 0.0, 0.4),
	]
	for spot in rock_spots:
		var rock := MeshInstance3D.new()
		rock.mesh = rock_mesh
		rock.material_override = rock_mat
		var sx := rng.randf_range(0.8, 1.6)
		var sy := rng.randf_range(0.5, 1.0)
		var sz := rng.randf_range(0.8, 1.5)
		rock.scale = Vector3(sx, sy, sz)
		rock.position = Vector3(spot.x, _plain_height(spot.x, spot.z) + 0.06, spot.z)
		rock.rotation.y = rng.randf_range(0.0, TAU)
		props.add_child(rock)


func _build_avalerion_backdrop() -> void:
	var castle := AVALERION_CASTLE.new()
	castle.name = "AvalerionCastle3D"
	castle.position = Vector3(-1.8, -9.6, -64.0)
	castle.rotation_degrees = Vector3(0.0, 8.0, 0.0)
	castle.scale = Vector3(0.86, 0.86, 0.86)
	add_child(castle)


func _build_characters() -> void:
	var stage := Node3D.new()
	stage.name = "HeroStage"
	add_child(stage)

	for hero_id in ["hector", "cassian"]:
		var anchor := Node3D.new()
		anchor.name = hero_id.capitalize() + "Anchor"
		stage.add_child(anchor)
		hero_anchors[hero_id] = anchor

		var packed: PackedScene = HECTOR_VISUAL if hero_id == "hector" else CASSIAN_VISUAL
		var visual := packed.instantiate() as Node3D
		visual.name = "Visual"
		_strip_runtime_scripts(visual)
		anchor.add_child(visual)
		hero_models[hero_id] = visual
		_configure_hero_equipment(hero_id, visual)

		var anim_player := visual.get_node_or_null("AnimationPlayer") as AnimationPlayer
		hero_anim_players[hero_id] = anim_player
		_play_hero_idle(hero_id)

		var body := StaticBody3D.new()
		body.name = "ClickCollider"
		body.collision_layer = 256
		body.collision_mask = 0
		var shape_node := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.52
		capsule.height = 1.95
		shape_node.shape = capsule
		shape_node.position = Vector3(0.0, 0.96, 0.0)
		body.add_child(shape_node)
		anchor.add_child(body)
		hero_colliders[hero_id] = body


func _configure_hero_equipment(hero_id: String, visual: Node3D) -> void:
	var sword := visual.find_child("Sword", true, false) as Node3D
	var silver_sword := visual.find_child("SilverSword", true, false) as Node3D
	var staff := visual.find_child("Staff", true, false) as Node3D
	var shield := visual.find_child("SilverShield", true, false) as Node3D
	var bow := visual.find_child("LongBow", true, false) as Node3D
	if bow:
		bow.visible = false
	if hero_id == "hector":
		if silver_sword: silver_sword.visible = true
		if sword: sword.visible = false
		if staff: staff.visible = false
		if shield: shield.visible = true
	else:
		if silver_sword: silver_sword.visible = false
		if sword: sword.visible = false
		if staff: staff.visible = true
		if shield: shield.visible = false


func _play_hero_idle(hero_id: String) -> void:
	var ap: AnimationPlayer = hero_anim_players.get(hero_id)
	if not is_instance_valid(ap):
		return
	var target_anim := "base/sword_idle" if hero_id == "hector" and ap.has_animation("base/sword_idle") else ("staff/idle" if hero_id == "cassian" and ap.has_animation("staff/idle") else "base/idle")
	if not ap.has_animation(target_anim):
		return
	var loop_clip := ap.get_animation(target_anim).duplicate() as Animation
	loop_clip.loop_mode = Animation.LOOP_LINEAR
	var lib := AnimationLibrary.new()
	lib.add_animation(&"showcase_idle", loop_clip)
	if ap.has_animation_library(&"showcase"):
		ap.remove_animation_library(&"showcase")
	ap.add_animation_library(&"showcase", lib)
	ap.play(&"showcase/showcase_idle")


func _strip_runtime_scripts(node: Node) -> void:
	if node.name == "StaffMagicAura":
		return
	if node.get_script():
		node.set_script(null)
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	for child in node.get_children():
		_strip_runtime_scripts(child)


func _build_camera() -> void:
	showcase_camera = Camera3D.new()
	showcase_camera.name = "ShowcaseCamera"
	showcase_camera.fov = 38.0
	showcase_camera.position = Vector3(0.45, 1.56, 5.2)
	add_child(showcase_camera)
	showcase_camera.look_at(Vector3(0.28, 1.18, 0.0), Vector3.UP)
	showcase_camera.make_current()


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.name = "UI"
	add_child(ui)

	var root_ctrl := Control.new()
	root_ctrl.name = "Root"
	root_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root_ctrl)

	# Top-left back button (Dragon Nest style)
	var top_left := Control.new()
	top_left.name = "TopLeft"
	top_left.position = Vector2(22, 18)
	top_left.size = Vector2(140, 48)
	ui.add_child(top_left)

	back_button = Button.new()
	back_button.name = "BackButton"
	back_button.text = "<  Kembali"
	back_button.custom_minimum_size = Vector2(124, 40)
	back_button.add_theme_font_override("font", FONT)
	back_button.add_theme_font_size_override("font_size", 18)
	back_button.add_theme_color_override("font_color", Color(0.96, 0.90, 0.74))
	back_button.add_theme_stylebox_override("normal", _panel_style(Color(0.08, 0.07, 0.06, 0.82), Color(0.75, 0.63, 0.40, 0.85), 6, 2))
	back_button.add_theme_stylebox_override("hover", _panel_style(Color(0.18, 0.15, 0.11, 0.95), Color(0.98, 0.85, 0.54, 1.0), 6, 2))
	back_button.add_theme_stylebox_override("focus", _panel_style(Color(0.18, 0.15, 0.11, 0.95), Color(0.98, 0.85, 0.54, 1.0), 6, 2))
	back_button.pressed.connect(_on_back_pressed)
	top_left.add_child(back_button)

	# Bottom-left hero selector bar (Dragon Nest diamond portraits)
	var hero_bar := HBoxContainer.new()
	hero_bar.name = "HeroBar"
	hero_bar.anchor_top = 1.0
	hero_bar.anchor_bottom = 1.0
	hero_bar.offset_left = 36
	hero_bar.offset_top = -132
	hero_bar.offset_right = 330
	hero_bar.offset_bottom = -18
	hero_bar.add_theme_constant_override("separation", 26)
	ui.add_child(hero_bar)

	for hero_id in ["hector", "cassian"]:
		var slot := _create_diamond_portrait_slot(hero_id)
		hero_bar.add_child(slot)

	# Right column: Dragon Nest info card + level badge + Mulai permainan
	var right_col := VBoxContainer.new()
	right_col.name = "RightColumn"
	right_col.anchor_left = 1.0
	right_col.anchor_right = 1.0
	right_col.anchor_top = 0.0
	right_col.anchor_bottom = 1.0
	right_col.offset_left = -352
	right_col.offset_top = 28
	right_col.offset_right = -24
	right_col.offset_bottom = -22
	right_col.add_theme_constant_override("separation", 12)
	ui.add_child(right_col)

	var card := PanelContainer.new()
	card.name = "InfoCard"
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.065, 0.055, 0.88), Color(0.76, 0.64, 0.42, 0.95), 10, 2, 18))
	right_col.add_child(card)

	var card_box := VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 12)
	card.add_child(card_box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	card_box.add_child(header)

	badge_panel = Panel.new()
	badge_panel.custom_minimum_size = Vector2(52, 52)
	badge_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.24, 0.18, 0.10, 0.95), Color(0.95, 0.82, 0.50), 26, 2))
	header.add_child(badge_panel)

	badge_label = Label.new()
	badge_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_label.add_theme_font_override("font", FONT)
	badge_label.add_theme_font_size_override("font_size", 28)
	badge_panel.add_child(badge_label)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	header.add_child(title_box)

	hero_name_label = Label.new()
	hero_name_label.name = "HeroName"
	hero_name_label.add_theme_font_override("font", FONT)
	hero_name_label.add_theme_font_size_override("font_size", 34)
	hero_name_label.add_theme_color_override("font_color", Color(0.98, 0.93, 0.82))
	hero_name_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.95))
	hero_name_label.add_theme_constant_override("outline_size", 5)
	title_box.add_child(hero_name_label)

	hero_role_label = Label.new()
	hero_role_label.add_theme_font_override("font", FONT)
	hero_role_label.add_theme_font_size_override("font_size", 16)
	hero_role_label.add_theme_color_override("font_color", Color(0.86, 0.78, 0.58))
	title_box.add_child(hero_role_label)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 1)
	divider.color = Color(0.72, 0.60, 0.39, 0.55)
	card_box.add_child(divider)

	desc_label = Label.new()
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.add_theme_font_size_override("font_size", 15)
	desc_label.add_theme_color_override("font_color", Color(0.93, 0.90, 0.84))
	card_box.add_child(desc_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card_box.add_child(spacer)

	details_label = Label.new()
	details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_label.add_theme_font_size_override("font_size", 15)
	details_label.add_theme_color_override("font_color", Color(0.95, 0.91, 0.80))
	card_box.add_child(details_label)

	var diff_title := Label.new()
	diff_title.text = "Tingkat kesulitan pemakaian :"
	diff_title.add_theme_font_size_override("font_size", 14)
	diff_title.add_theme_color_override("font_color", Color(0.85, 0.80, 0.70))
	card_box.add_child(diff_title)

	stars_label = Label.new()
	stars_label.add_theme_font_size_override("font_size", 24)
	stars_label.add_theme_color_override("font_color", Color(0.98, 0.82, 0.25))
	stars_label.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.02))
	stars_label.add_theme_constant_override("outline_size", 4)
	card_box.add_child(stars_label)

	# Level status pill
	var level_panel := PanelContainer.new()
	level_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.055, 0.05, 0.86), Color(0.56, 0.48, 0.34, 0.85), 6, 1, 8))
	right_col.add_child(level_panel)

	level_label = Label.new()
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.add_theme_font_override("font", FONT)
	level_label.add_theme_font_size_override("font_size", 20)
	level_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78))
	level_panel.add_child(level_label)

	# Start button (Dragon Nest blue-gold style)
	start_button = Button.new()
	start_button.name = "StartButton"
	start_button.text = "Mulai permainan"
	start_button.custom_minimum_size = Vector2(0, 62)
	start_button.add_theme_font_override("font", FONT)
	start_button.add_theme_font_size_override("font_size", 26)
	start_button.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))
	start_button.add_theme_stylebox_override("normal", _panel_style(Color(0.19, 0.27, 0.47, 0.94), Color(0.84, 0.72, 0.46, 0.98), 8, 2))
	start_button.add_theme_stylebox_override("hover", _panel_style(Color(0.26, 0.37, 0.62, 0.98), Color(1.0, 0.88, 0.58, 1.0), 8, 2))
	start_button.add_theme_stylebox_override("focus", _panel_style(Color(0.26, 0.37, 0.62, 0.98), Color(1.0, 0.88, 0.58, 1.0), 8, 2))
	start_button.add_theme_stylebox_override("pressed", _panel_style(Color(0.14, 0.20, 0.36, 0.98), Color(0.95, 0.82, 0.50, 1.0), 8, 2))
	start_button.pressed.connect(_on_start_pressed)
	right_col.add_child(start_button)
	start_button.grab_focus()


func _create_diamond_portrait_slot(hero_id: String) -> Control:
	var holder := Control.new()
	holder.name = "Slot" + hero_id.capitalize()
	holder.custom_minimum_size = Vector2(106, 114)

	var diamond := Panel.new()
	diamond.name = "DiamondFrame"
	diamond.position = Vector2(17, 10)
	diamond.size = Vector2(72, 72)
	diamond.pivot_offset = Vector2(36, 36)
	diamond.rotation_degrees = 45.0
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diamond.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.085, 0.07, 0.92), Color(0.72, 0.60, 0.40), 6, 3))
	holder.add_child(diamond)
	portrait_frames[hero_id] = diamond

	var port_container := SubViewportContainer.new()
	port_container.position = Vector2(19, 12)
	port_container.size = Vector2(68, 68)
	port_container.stretch = true
	port_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(port_container)

	var vp := SubViewport.new()
	vp.size = Vector2i(144, 144)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	port_container.add_child(vp)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-22, -26, 0)
	light.light_energy = 1.05
	vp.add_child(light)

	var cam := Camera3D.new()
	cam.fov = 26.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.54, 2.2), Vector3(0.0, 1.44, 0.0), Vector3.UP)
	cam.current = true

	var packed: PackedScene = HECTOR_VISUAL if hero_id == "hector" else CASSIAN_VISUAL
	var head_model := packed.instantiate() as Node3D
	_strip_runtime_scripts(head_model)
	_configure_hero_equipment(hero_id, head_model)
	vp.add_child(head_model)
	var ap := head_model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap and ap.has_animation("base/idle"):
		ap.play("base/idle")

	var caption := Label.new()
	caption.text = HERO_PROFILES[hero_id]["name"]
	caption.position = Vector2(0, 88)
	caption.size = Vector2(106, 24)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", FONT)
	caption.add_theme_font_size_override("font_size", 16)
	caption.add_theme_color_override("font_color", Color(0.96, 0.91, 0.78))
	caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	caption.add_theme_constant_override("outline_size", 4)
	holder.add_child(caption)

	var btn := Button.new()
	btn.name = "Select" + hero_id.capitalize()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(select_hero.bind(hero_id))
	holder.add_child(btn)
	portrait_buttons[hero_id] = btn
	return holder


func select_hero(hero_id: String, immediate: bool = false) -> void:
	if not hero_id in HERO_PROFILES:
		return
	selected_hero = hero_id
	var profile: Dictionary = HERO_PROFILES[hero_id]

	badge_label.text = profile["badge"]
	var accent: Color = profile["accent"]
	badge_panel.add_theme_stylebox_override("panel", _panel_style(accent.darkened(0.68), accent, 26, 2))
	hero_name_label.text = profile["name"]
	hero_role_label.text = profile["role"]
	desc_label.text = profile["description"]
	details_label.text = "Jenis ATK : %s\nKarakteristik : %s\nPartner : %s" % [
		profile["atk_type"], profile["trait"], profile["partner"]
	]
	var filled: int = int(profile["difficulty"])
	stars_label.text = "★".repeat(filled) + "☆".repeat(5 - filled)
	level_label.text = "Lv.1 %s" % profile["name"]

	for id in portrait_frames:
		var frame: Panel = portrait_frames[id]
		if id == selected_hero:
			frame.add_theme_stylebox_override("panel", _panel_style(Color(0.14, 0.22, 0.28, 0.95), Color(0.45, 0.95, 0.92), 6, 4))
		else:
			frame.add_theme_stylebox_override("panel", _panel_style(Color(0.10, 0.085, 0.07, 0.88), Color(0.62, 0.52, 0.34), 6, 2))

	_arrange_stage(immediate)


func _arrange_stage(immediate: bool) -> void:
	if _stage_tween and _stage_tween.is_running():
		_stage_tween.kill()
	if not immediate:
		_stage_tween = create_tween().set_parallel(true)

	for hero_id in ["hector", "cassian"]:
		var anchor: Node3D = hero_anchors.get(hero_id)
		if not is_instance_valid(anchor):
			continue
		var is_selected: bool = hero_id == selected_hero
		var target_xz: Vector3 = SHOWCASE_POS if is_selected else STANDBY_POS[hero_id]
		var target_pos := Vector3(target_xz.x, _plain_height(target_xz.x, target_xz.z), target_xz.z)
		var target_rot_y: float = SHOWCASE_ROT_Y if is_selected else STANDBY_ROT_Y[hero_id]
		var target_scale := Vector3.ONE * (1.05 if is_selected else 0.93)
		if immediate:
			anchor.position = target_pos
			anchor.rotation.y = target_rot_y
			anchor.scale = target_scale
		else:
			_stage_tween.tween_property(anchor, "position", target_pos, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_stage_tween.tween_property(anchor, "rotation:y", target_rot_y, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_stage_tween.tween_property(anchor, "scale", target_scale, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if is_instance_valid(selection_ring):
		var ring_pos := Vector3(SHOWCASE_POS.x, _plain_height(SHOWCASE_POS.x, SHOWCASE_POS.z) + 0.03, SHOWCASE_POS.z)
		selection_ring.position = ring_pos


func _on_start_pressed() -> void:
	Global.start_hero_new_game(selected_hero)
	Maps.go(get_tree(), Maps.TOWN)


func _on_back_pressed() -> void:
	Maps.go(get_tree(), Maps.TITLE)


func _panel_style(bg: Color, border: Color, radius: int = 6, border_width: int = 1, pad: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	if pad > 0:
		style.set_content_margin_all(pad)
	return style
