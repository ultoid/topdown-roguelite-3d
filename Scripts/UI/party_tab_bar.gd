extends Control
class_name PartyTabBar

signal hero_selected(hero_id: String)
signal section_requested(section: String)
signal close_requested

const FONT := preload("res://Assets/Fonts/final-fantasy-advance-ds.otf")
const HECTOR_VISUAL := preload("res://Scenes/Entities/Player/hector_visual.tscn")
const CASSIAN_VISUAL := preload("res://Scenes/Entities/Player/cassian_visual.tscn")

var buttons := {}
var section_buttons := {}
var current_hero: String = "hector"
var current_section: String = "status"
var show_section_tabs: bool = true
var host_player: Node3D = null

var _cards := {}
var _coins_label: Label
var _switch_leader_btn: Button
var _leader_hint: Label


static func attach(host: Node, selected_hero_id: String = "", section: String = "status", player_node: Node3D = null, with_sections: bool = true) -> PartyTabBar:
	var chrome := PartyTabBar.new()
	chrome.name = "PartyTabBar"
	chrome.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chrome.current_section = section
	chrome.show_section_tabs = with_sections
	chrome.host_player = player_node
	var globals := host.get_node_or_null("/root/Global")
	if not selected_hero_id.is_empty():
		chrome.current_hero = selected_hero_id
	elif globals:
		chrome.current_hero = globals.get_inspected_hero()
	host.add_child(chrome)
	host.move_child(chrome, 0)
	chrome._build()
	return chrome


func frame_content_panel(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 274.0
	panel.offset_top = 62.0
	panel.offset_right = -14.0
	panel.offset_bottom = -14.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	if panel is Panel or panel is PanelContainer:
		panel.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.062, 0.082, 0.96), Color(0.72, 0.59, 0.36, 0.92), 8, 2))


func _build() -> void:
	# Full-screen dark RPG backdrop
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.015, 0.02, 0.032, 0.82)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	# Top RPG Header Bar
	var top_bar := Panel.new()
	top_bar.name = "TopHeaderBar"
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 14
	top_bar.offset_top = 8
	top_bar.offset_right = -14
	top_bar.offset_bottom = 54
	top_bar.add_theme_stylebox_override("panel", _panel_style(Color(0.045, 0.052, 0.072, 0.97), Color(0.75, 0.62, 0.38, 0.95), 8, 2))
	add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_row.offset_left = 14
	top_row.offset_right = -12
	top_row.offset_top = 4
	top_row.offset_bottom = -4
	top_row.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_row)

	var title_lbl := Label.new()
	title_lbl.text = "PARTY MENU" if show_section_tabs else "TOKO PARTY"
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.custom_minimum_size = Vector2(180, 0)
	title_lbl.add_theme_font_override("font", FONT)
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.60))
	top_row.add_child(title_lbl)

	if show_section_tabs:
		var nav_box := HBoxContainer.new()
		nav_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav_box.alignment = BoxContainer.ALIGNMENT_CENTER
		nav_box.add_theme_constant_override("separation", 8)
		top_row.add_child(nav_box)

		for entry in [
			["status", "Status & Equip [C]"],
			["inventory", "Inventory [B]"],
			["skill", "Skill [K]"],
			["main", "System [Esc]"],
		]:
			var sec_id: String = entry[0]
			var btn := Button.new()
			btn.name = "Nav_" + sec_id
			btn.text = entry[1]
			btn.custom_minimum_size = Vector2(158, 34)
			btn.add_theme_font_size_override("font_size", 14)
			btn.pressed.connect(_on_section_pressed.bind(sec_id))
			nav_box.add_child(btn)
			section_buttons[sec_id] = btn
	else:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(spacer)

	_coins_label = Label.new()
	_coins_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_coins_label.add_theme_font_size_override("font_size", 15)
	_coins_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
	top_row.add_child(_coins_label)

	var close_btn := Button.new()
	close_btn.name = "TopClose"
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(36, 32)
	close_btn.add_theme_stylebox_override("normal", _panel_style(Color(0.28, 0.10, 0.10, 0.92), Color(0.85, 0.45, 0.40), 5, 1))
	close_btn.add_theme_stylebox_override("hover", _panel_style(Color(0.45, 0.14, 0.14, 0.98), Color(1.0, 0.65, 0.55), 5, 1))
	close_btn.pressed.connect(func(): close_requested.emit())
	top_row.add_child(close_btn)

	# Left Party Roster Sidebar (Classic JRPG Party Panel)
	var sidebar := PanelContainer.new()
	sidebar.name = "PartyRosterSidebar"
	sidebar.anchor_top = 0.0
	sidebar.anchor_bottom = 1.0
	sidebar.offset_left = 14
	sidebar.offset_top = 62
	sidebar.offset_right = 262
	sidebar.offset_bottom = -14
	sidebar.add_theme_stylebox_override("panel", _panel_style(Color(0.048, 0.055, 0.075, 0.97), Color(0.72, 0.59, 0.36, 0.92), 8, 2, 10))
	add_child(sidebar)

	var side_col := VBoxContainer.new()
	side_col.add_theme_constant_override("separation", 10)
	sidebar.add_child(side_col)

	var roster_title := Label.new()
	roster_title.text = "ANGGOTA PARTY"
	roster_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roster_title.add_theme_font_override("font", FONT)
	roster_title.add_theme_font_size_override("font_size", 19)
	roster_title.add_theme_color_override("font_color", Color(0.95, 0.85, 0.62))
	side_col.add_child(roster_title)

	var roster_hint := Label.new()
	roster_hint.text = "Pilih karakter untuk edit (Q/E)"
	roster_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	roster_hint.add_theme_font_size_override("font_size", 11)
	roster_hint.add_theme_color_override("font_color", Color(0.72, 0.74, 0.78))
	side_col.add_child(roster_hint)

	for hero_id in ["hector", "cassian"]:
		var card := _create_member_card(hero_id)
		side_col.add_child(card)

	var side_spacer := Control.new()
	side_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_col.add_child(side_spacer)

	_leader_hint = Label.new()
	_leader_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_leader_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_leader_hint.add_theme_font_size_override("font_size", 12)
	_leader_hint.add_theme_color_override("font_color", Color(0.84, 0.82, 0.76))
	side_col.add_child(_leader_hint)

	if show_section_tabs:
		_switch_leader_btn = Button.new()
		_switch_leader_btn.name = "BtnSwitchLeader"
		_switch_leader_btn.text = "Jadikan Kontrol Aktif"
		_switch_leader_btn.custom_minimum_size = Vector2(0, 36)
		_switch_leader_btn.add_theme_font_size_override("font_size", 13)
		_switch_leader_btn.add_theme_stylebox_override("normal", _panel_style(Color(0.14, 0.24, 0.36, 0.94), Color(0.55, 0.80, 0.95), 6, 1))
		_switch_leader_btn.add_theme_stylebox_override("hover", _panel_style(Color(0.20, 0.34, 0.50, 0.98), Color(0.75, 0.92, 1.0), 6, 1))
		_switch_leader_btn.pressed.connect(_on_switch_leader_pressed)
		side_col.add_child(_switch_leader_btn)

	refresh(current_hero)


func _create_member_card(hero_id: String) -> Control:
	var card := Panel.new()
	card.name = "Card_" + hero_id
	card.custom_minimum_size = Vector2(224, 122)

	var port_box := SubViewportContainer.new()
	port_box.position = Vector2(8, 12)
	port_box.size = Vector2(56, 66)
	port_box.stretch = true
	port_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(port_box)

	var vp := SubViewport.new()
	vp.size = Vector2i(128, 144)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	port_box.add_child(vp)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-24, -24, 0)
	light.light_energy = 1.55
	vp.add_child(light)

	var cam := Camera3D.new()
	cam.fov = 27.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.52, 2.3), Vector3(0.0, 1.42, 0.0), Vector3.UP)
	cam.current = true

	var packed: PackedScene = HECTOR_VISUAL if hero_id == "hector" else CASSIAN_VISUAL
	var model := packed.instantiate() as Node3D
	_strip_preview_scripts(model)
	var sword := model.find_child("Sword", true, false) as Node3D
	var silver_sword := model.find_child("SilverSword", true, false) as Node3D
	var staff := model.find_child("Staff", true, false) as Node3D
	var shield := model.find_child("SilverShield", true, false) as Node3D
	var bow := model.find_child("LongBow", true, false) as Node3D
	if bow: bow.visible = false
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
	vp.add_child(model)
	var ap := model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap and ap.has_animation("base/idle"):
		ap.play("base/idle")

	var name_lbl := Label.new()
	name_lbl.position = Vector2(70, 8)
	name_lbl.size = Vector2(92, 20)
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(name_lbl)

	var role_badge := Label.new()
	role_badge.position = Vector2(158, 9)
	role_badge.size = Vector2(58, 18)
	role_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	role_badge.add_theme_font_size_override("font_size", 11)
	role_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(role_badge)

	var sub_lbl := Label.new()
	sub_lbl.position = Vector2(70, 29)
	sub_lbl.size = Vector2(146, 17)
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", Color(0.78, 0.80, 0.84))
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(sub_lbl)

	var hp_bar := ProgressBar.new()
	hp_bar.position = Vector2(70, 50)
	hp_bar.size = Vector2(144, 15)
	hp_bar.show_percentage = false
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_theme_stylebox_override("background", _panel_style(Color(0.04, 0.04, 0.05, 0.95), Color(0.45, 0.45, 0.48), 3, 1))
	hp_bar.add_theme_stylebox_override("fill", _panel_style(Color(0.18, 0.64, 0.36), Color(0.32, 0.80, 0.48), 3, 1))
	card.add_child(hp_bar)

	var hp_lbl := Label.new()
	hp_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_lbl.add_theme_font_size_override("font_size", 10)
	hp_lbl.add_theme_constant_override("outline_size", 2)
	hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_child(hp_lbl)

	var mp_bar := ProgressBar.new()
	mp_bar.position = Vector2(70, 70)
	mp_bar.size = Vector2(144, 14)
	mp_bar.show_percentage = false
	mp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mp_bar.add_theme_stylebox_override("background", _panel_style(Color(0.04, 0.04, 0.05, 0.95), Color(0.45, 0.45, 0.48), 3, 1))
	mp_bar.add_theme_stylebox_override("fill", _panel_style(Color(0.16, 0.39, 0.76), Color(0.30, 0.56, 0.90), 3, 1))
	card.add_child(mp_bar)

	var mp_lbl := Label.new()
	mp_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mp_lbl.add_theme_font_size_override("font_size", 10)
	mp_lbl.add_theme_constant_override("outline_size", 2)
	mp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mp_bar.add_child(mp_lbl)

	var alert_lbl := Label.new()
	alert_lbl.position = Vector2(10, 94)
	alert_lbl.size = Vector2(204, 20)
	alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alert_lbl.add_theme_font_size_override("font_size", 11)
	alert_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.34))
	alert_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(alert_lbl)

	var click_btn := Button.new()
	click_btn.name = "Tab" + hero_id.capitalize()
	click_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	click_btn.flat = true
	click_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	click_btn.pressed.connect(_on_pressed.bind(hero_id))
	card.add_child(click_btn)

	buttons[hero_id] = click_btn
	_cards[hero_id] = {
		"panel": card,
		"name": name_lbl,
		"badge": role_badge,
		"sub": sub_lbl,
		"hp_bar": hp_bar,
		"hp_lbl": hp_lbl,
		"mp_bar": mp_bar,
		"mp_lbl": mp_lbl,
		"alert": alert_lbl,
	}
	return card


func _strip_preview_scripts(node: Node) -> void:
	if node.get_script():
		node.set_script(null)
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	for child in node.get_children():
		_strip_preview_scripts(child)


func refresh(active_tab_hero: String = "") -> void:
	if not active_tab_hero.is_empty():
		current_hero = active_tab_hero
	var globals := get_node_or_null("/root/Global")
	var controlled: String = globals.selected_hero if globals else "hector"
	if is_instance_valid(_coins_label) and globals:
		_coins_label.text = "Koin: %d G" % globals.coins

	for sec_id in section_buttons:
		var sbtn: Button = section_buttons[sec_id]
		var active_sec: bool = sec_id == current_section
		sbtn.add_theme_stylebox_override("normal", _panel_style(
			Color(0.24, 0.19, 0.10, 0.98) if active_sec else Color(0.08, 0.09, 0.12, 0.92),
			Color(0.96, 0.82, 0.44, 1.0) if active_sec else Color(0.45, 0.42, 0.36, 0.75),
			6, 2 if active_sec else 1
		))
		sbtn.add_theme_stylebox_override("hover", _panel_style(
			Color(0.30, 0.24, 0.13, 0.98), Color(1.0, 0.88, 0.54, 1.0), 6, 2
		))
		sbtn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82) if active_sec else Color(0.78, 0.78, 0.80))

	for hero_id in _cards:
		var info: Dictionary = _cards[hero_id]
		var hero_name: String = globals.get_hero_name(hero_id) if globals else hero_id.capitalize()
		var hstate: Dictionary = globals.get_hero_state(hero_id) if globals and globals.has_method("get_hero_state") else {}
		var derived: Dictionary = globals.compute_hero_derived_stats(hero_id) if globals and globals.has_method("compute_hero_derived_stats") else {}
		var cls: String = str(derived.get("current_class", hstate.get("current_class", "fighter")))
		var lvl: int = int(hstate.get("level", 1))
		var max_hp: int = maxi(1, int(derived.get("max_health", 100)))
		var max_mp: int = maxi(1, int(derived.get("max_mana", 40)))
		var saved_hp: float = float(hstate.get("current_health", -1.0))
		var saved_mp: float = float(hstate.get("current_mana", -1.0))
		var cur_hp: int = clampi(int(saved_hp), 0, max_hp) if saved_hp >= 0.0 else max_hp
		var cur_mp: int = clampi(int(saved_mp), 0, max_mp) if saved_mp >= 0.0 else max_mp
		var stat_pts: int = int(hstate.get("stat_points", 0))
		var c_sp: Dictionary = hstate.get("class_skill_points", {})
		var skill_pts: int = int(c_sp.get(cls, 0))

		var selected: bool = hero_id == current_hero
		var is_active: bool = hero_id == controlled
		var panel: Panel = info["panel"]
		panel.add_theme_stylebox_override("panel", _panel_style(
			Color(0.18, 0.14, 0.09, 0.98) if selected else Color(0.065, 0.072, 0.095, 0.92),
			Color(0.98, 0.82, 0.40, 1.0) if selected else Color(0.36, 0.36, 0.40, 0.8),
			7, 2 if selected else 1
		))
		var name_lbl: Label = info["name"]
		name_lbl.text = ("▶ " + hero_name) if selected else hero_name
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74) if selected else Color(0.88, 0.88, 0.90))

		var badge: Label = info["badge"]
		badge.text = "AKTIF" if is_active else "PARTNER"
		badge.add_theme_color_override("font_color", Color(0.98, 0.84, 0.38) if is_active else Color(0.50, 0.88, 0.96))

		var sub_lbl: Label = info["sub"]
		sub_lbl.text = "%s · Lv.%d" % [cls.capitalize(), lvl]

		var hp_bar: ProgressBar = info["hp_bar"]
		hp_bar.max_value = max_hp
		hp_bar.value = cur_hp
		var hp_lbl: Label = info["hp_lbl"]
		hp_lbl.text = "HP %d / %d" % [cur_hp, max_hp]

		var mp_bar: ProgressBar = info["mp_bar"]
		mp_bar.max_value = max_mp
		mp_bar.value = cur_mp
		var mp_lbl: Label = info["mp_lbl"]
		mp_lbl.text = "MP %d / %d" % [cur_mp, max_mp]

		var alerts: Array[String] = []
		if stat_pts > 0:
			alerts.append("+%d Stat" % stat_pts)
		if skill_pts > 0:
			alerts.append("+%d SP" % skill_pts)
		var alert_lbl: Label = info["alert"]
		alert_lbl.text = " · ".join(alerts) if not alerts.is_empty() else ("Sedang diedit" if selected else "Klik untuk edit")
		alert_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.32) if not alerts.is_empty() else Color(0.62, 0.66, 0.72))

	if is_instance_valid(_leader_hint) and globals:
		_leader_hint.text = "Kontrol lapangan: %s\nEdit menu: %s" % [globals.get_hero_name(controlled), globals.get_hero_name(current_hero)]
	if is_instance_valid(_switch_leader_btn) and globals:
		_switch_leader_btn.disabled = current_hero == controlled or not is_instance_valid(host_player)
		_switch_leader_btn.text = "Sudah Kontrol Aktif" if current_hero == controlled else ("Kontrol %s" % globals.get_hero_name(current_hero))


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event is InputEventKey:
		if event.physical_keycode == KEY_Q or event.physical_keycode == KEY_E or event.physical_keycode == KEY_BRACKETLEFT or event.physical_keycode == KEY_BRACKETRIGHT:
			var next_hero := "cassian" if current_hero == "hector" else "hector"
			_on_pressed(next_hero)
			get_viewport().set_input_as_handled()


func _on_pressed(hero_id: String) -> void:
	if hero_id == current_hero:
		return
	current_hero = hero_id
	hero_selected.emit(hero_id)
	refresh(hero_id)


func _on_section_pressed(sec_id: String) -> void:
	if sec_id == current_section:
		return
	section_requested.emit(sec_id)


func _on_switch_leader_pressed() -> void:
	var globals := get_node_or_null("/root/Global")
	if not globals or not is_instance_valid(host_player) or current_hero == globals.selected_hero:
		return
	var target_hero := current_hero
	var was_paused := get_tree().paused
	globals.end_menu_inspect(host_player)
	get_tree().paused = false
	var switched := false
	if host_player.has_method("switch_character"):
		switched = host_player.switch_character()
	get_tree().paused = was_paused
	globals.begin_menu_inspect(target_hero, host_player)
	hero_selected.emit(target_hero)
	refresh(target_hero)


func _panel_style(bg: Color, border: Color, radius: int = 6, border_w: int = 1, pad: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	if pad > 0:
		s.set_content_margin_all(pad)
	return s
