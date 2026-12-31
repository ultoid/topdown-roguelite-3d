extends CanvasLayer

var player_ref: Node = null
var follower_ref: Node = null
var reward_notifications: VBoxContainer
var portrait_view: SubViewport
var portrait_model: Node3D
var portrait_equipment := {}
var portrait_hero := ""
var stat_labels := {}
var follower_panel: Panel
var follower_portrait_view: SubViewport
var follower_portrait_model: Node3D
var follower_portrait_hero := ""
var follower_portrait_weapon := ""
var follower_portrait_secondary := ""
var follower_name_label: Label
var follower_level_label: Label
var follower_hp_bar: ProgressBar
var follower_hp_label: Label
var follower_mp_bar: ProgressBar
var follower_mp_label: Label
var follower_switch_badge: Label

@onready var health_bar = get_node_or_null("HealthBar")
@onready var energy_bar = get_node_or_null("EnergyBar")
@onready var mana_bar = get_node_or_null("ManaBar")
@onready var exp_bar = get_node_or_null("ExpBar")
@onready var level_label = get_node_or_null("LevelLabel")

@onready var class_exp_bar = get_node_or_null("ClassExpBar")
@onready var class_level_label = get_node_or_null("ClassLevelLabel")
@onready var class_label = get_node_or_null("ClassLabel")

@onready var dash_cooldown_rect = get_node_or_null("DashIcon/DashCooldown")
@onready var heavy_cooldown_rect = get_node_or_null("HeavyIcon/HeavyCooldown")

@onready var quick_skill_labels = [
	$SkillSlot0/NameLabel,
	$SkillSlot1/NameLabel,
	$SkillSlot2/NameLabel,
	$SkillSlot3/NameLabel,
	$SkillSlot4/NameLabel,
	$SkillSlot5/NameLabel,
	$SkillSlot6/NameLabel,
	$SkillSlot7/NameLabel
]
@onready var quick_item_labels = [
	$ItemSlot0/NameLabel,
	$ItemSlot1/NameLabel,
	$ItemSlot2/NameLabel,
	$ItemSlot3/NameLabel
]

func _ready():
	_build_hud_layout()
	update_class_ui()
	_set_skill_icon("DashIcon", "dash")
	_set_skill_icon("HeavyIcon", "heavy")



func show_pickup_reward(message: String, color: Color) -> void:
	if not is_instance_valid(reward_notifications):
		reward_notifications = VBoxContainer.new()
		reward_notifications.name = "RewardNotifications"
		reward_notifications.anchor_left = 1.0
		reward_notifications.anchor_right = 1.0
		reward_notifications.offset_left = -350.0
		reward_notifications.offset_right = -20.0
		reward_notifications.offset_top = 300.0
		reward_notifications.offset_bottom = 300.0
		reward_notifications.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reward_notifications.add_theme_constant_override("separation", 4)
		add_child(reward_notifications)
	while reward_notifications.get_child_count() >= 5:
		var oldest := reward_notifications.get_child(0)
		reward_notifications.remove_child(oldest)
		oldest.queue_free()
	var label := Label.new()
	label.text = message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	label.add_theme_constant_override("outline_size", 5)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_notifications.add_child(label)
	var fade := label.create_tween()
	fade.tween_interval(2.5)
	fade.tween_property(label, "modulate:a", 0.0, 0.5)
	fade.tween_callback(label.queue_free)


func _connect_to_player():
	if not is_instance_valid(player_ref): return
	
	if not player_ref.health_changed.is_connected(_on_health_changed):
		player_ref.health_changed.connect(_on_health_changed)
		player_ref.energy_changed.connect(_on_energy_changed)
		player_ref.mana_changed.connect(_on_mana_changed)
		player_ref.exp_changed.connect(_on_exp_changed)
		
	_on_health_changed(player_ref.current_health, player_ref.max_health)
	_on_energy_changed(player_ref.current_energy, player_ref.max_energy)
	_on_mana_changed(player_ref.current_mana, player_ref.max_mana)
	_on_exp_changed(player_ref.current_exp, player_ref.max_exp, player_ref.level)
	
	if has_node("StatusIconManager") and player_ref.get("status_manager"):
		$StatusIconManager.setup(player_ref.status_manager)
		
	update_class_ui()

func _set_skill_icon(node_path: String, skill_id: String):
	var node = get_node_or_null(node_path)
	if not node: return
	
	# Hapus label text karena sudah pakai icon
	var lbl = node.get_node_or_null(node_path.replace("Icon", "Label"))
	if lbl: lbl.queue_free()
	
	# Samakan warna background dengan skill slot
	if node is ColorRect:
		node.color = Color(0.1, 0.1, 0.1, 0.8)
	
	var skill_db = get_node_or_null("/root/SkillDB")
	if not skill_db: return
	
	var tex = skill_db.get_skill_icon(skill_id)
	if not tex: return
	
	if node is TextureRect:
		node.texture = tex
	else:
		var tex_rect = node.get_node_or_null("IconRect")
		if not tex_rect:
			tex_rect = TextureRect.new()
			tex_rect.name = "IconRect"
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.anchor_right = 1.0
			tex_rect.anchor_bottom = 1.0
			tex_rect.offset_left = 2
			tex_rect.offset_top = 2
			tex_rect.offset_right = -2
			tex_rect.offset_bottom = -2
			node.add_child(tex_rect)
			node.move_child(tex_rect, 0)
		tex_rect.texture = tex




func _process(delta):
	if not is_instance_valid(player_ref):
		var players = get_tree().get_nodes_in_group("Player")
		if players.size() > 0:
			player_ref = players[0]
			_connect_to_player()
			_refresh_portrait()
			
	if is_instance_valid(player_ref):
		if Global.menu_inspect_hero.is_empty() and (portrait_equipment != Global.equipment or portrait_hero != Global.selected_hero):
			_refresh_portrait()
		_update_follower_hud()
		if dash_cooldown_rect:
			var dash_lbl = dash_cooldown_rect.get_parent().get_node_or_null("CdText")
			if not dash_lbl:
				dash_lbl = Label.new()
				dash_lbl.name = "CdText"
				dash_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
				dash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				dash_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				dash_lbl.add_theme_font_size_override("font_size", 16)
				dash_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
				dash_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
				dash_lbl.add_theme_constant_override("outline_size", 4)
				dash_cooldown_rect.get_parent().add_child(dash_lbl)
			
			if player_ref.current_dash_cooldown > 0:
				var p = player_ref.current_dash_cooldown / player_ref.dash_cooldown
				dash_cooldown_rect.size.y = p * 50.0
				dash_lbl.text = "%.1f" % player_ref.current_dash_cooldown
				dash_lbl.visible = true
			else:
				dash_cooldown_rect.size.y = 0
				dash_lbl.visible = false
				
		if heavy_cooldown_rect:
			var heavy_lbl = heavy_cooldown_rect.get_parent().get_node_or_null("CdText")
			if not heavy_lbl:
				heavy_lbl = Label.new()
				heavy_lbl.name = "CdText"
				heavy_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
				heavy_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				heavy_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				heavy_lbl.add_theme_font_size_override("font_size", 16)
				heavy_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
				heavy_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
				heavy_lbl.add_theme_constant_override("outline_size", 4)
				heavy_cooldown_rect.get_parent().add_child(heavy_lbl)
				
			if player_ref.charge_attack_cooldown > 0:
				var p = player_ref.charge_attack_cooldown / 2.0
				heavy_cooldown_rect.size.y = p * 50.0
				heavy_lbl.text = "%.1f" % player_ref.charge_attack_cooldown
				heavy_lbl.visible = true
			else:
				heavy_cooldown_rect.size.y = 0
				heavy_lbl.visible = false
				
		for i in range(8):
			var skill_id = Global.quick_skills[i]
			var slot_node = get_node_or_null("SkillSlot" + str(i))
			if slot_node:
				var cooldown_rect = slot_node.get_node_or_null("CooldownRect")
				var cd_lbl = slot_node.get_node_or_null("CdText")
				
				if skill_id != "":
					if not cooldown_rect:
						cooldown_rect = ColorRect.new()
						cooldown_rect.name = "CooldownRect"
						cooldown_rect.color = Color(0, 0, 0, 0.6)
						cooldown_rect.anchor_right = 1.0
						cooldown_rect.anchor_bottom = 1.0
						cooldown_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
						slot_node.add_child(cooldown_rect)
						
					if not cd_lbl:
						cd_lbl = Label.new()
						cd_lbl.name = "CdText"
						cd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
						cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
						cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
						cd_lbl.add_theme_font_size_override("font_size", 16)
						cd_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
						cd_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0))
						cd_lbl.add_theme_constant_override("outline_size", 4)
						slot_node.add_child(cd_lbl)
					
					var cd = player_ref.active_skill_cooldowns.get(skill_id, 0.0)
					if cd > 0:
						cooldown_rect.visible = true
						cd_lbl.text = "%.1f" % cd
						cd_lbl.visible = true
					else:
						cooldown_rect.visible = false
						cd_lbl.visible = false
				else:
					if cooldown_rect: cooldown_rect.visible = false
					if cd_lbl: cd_lbl.visible = false
	
	_update_quick_items()
	_update_quick_skills()

func _update_quick_items():
	if not get_node_or_null("/root/Global"): return
	var item_db = get_node_or_null("/root/ItemDB")
	
	for i in range(4):
		var item_id = Global.quick_items[i]
		var slot_node = get_node("ItemSlot" + str(i))
		
		var tex_rect = slot_node.get_node_or_null("IconRect")
		if not tex_rect:
			tex_rect = TextureRect.new()
			tex_rect.name = "IconRect"
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.anchor_right = 1.0
			tex_rect.anchor_bottom = 1.0
			slot_node.add_child(tex_rect)
			slot_node.move_child(tex_rect, 0)
			
		if tex_rect:
			tex_rect.offset_left = 2
			tex_rect.offset_top = 2
			tex_rect.offset_right = -2
			tex_rect.offset_bottom = -2
			
		var hotkey_lbl = slot_node.get_node_or_null("HotkeyLabel")
		if hotkey_lbl:
			hotkey_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
			hotkey_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			
		var count_lbl = quick_item_labels[i]
		if count_lbl:
			count_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			
		if item_id == "" or Global.inventory.get(item_id, 0) <= 0:
			quick_item_labels[i].text = ""
			if tex_rect: tex_rect.texture = null
		else:
			var count = Global.inventory.get(item_id, 0)
			if item_db:
				tex_rect.texture = item_db.get_item_icon(item_id)
			quick_item_labels[i].text = str(count)

func _update_quick_skills():
	if not get_node_or_null("/root/Global"): return
	var skill_db = get_node_or_null("/root/SkillDB")
	
	for i in range(8):
		var skill_id = Global.quick_skills[i]
		var slot_node = get_node_or_null("SkillSlot" + str(i))
		if not slot_node: continue
		
		var tex_rect = slot_node.get_node_or_null("IconRect")
		if not tex_rect:
			tex_rect = TextureRect.new()
			tex_rect.name = "IconRect"
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.anchor_right = 1.0
			tex_rect.anchor_bottom = 1.0
			tex_rect.offset_left = 2
			tex_rect.offset_top = 2
			tex_rect.offset_right = -2
			tex_rect.offset_bottom = -2
			slot_node.add_child(tex_rect)
			slot_node.move_child(tex_rect, 0)
			
		var hotkey_lbl = slot_node.get_node_or_null("HotkeyLabel")
		if hotkey_lbl:
			hotkey_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			hotkey_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			hotkey_lbl.offset_right = -2
			
		if skill_id == "":
			quick_skill_labels[i].text = ""
			if tex_rect: tex_rect.texture = null
		else:
			var skill_name = ""
			if skill_db:
				var tex = skill_db.get_skill_icon(skill_id)
				if tex_rect: tex_rect.texture = tex
				
				# Hanya tampilkan nama jika tidak ada icon
				if not tex:
					var data = skill_db.get_skill(skill_id)
					if data and data.has("name"):
						skill_name = data["name"].substr(0, 3)
					else:
						skill_name = skill_id.substr(0, 3).capitalize()
				
			# Cek persyaratan senjata -> gelap jika tidak terpenuhi
			const BOW_SKILLS_HUD = ["falcon_dive", "arrow_rain"]
			var weapon_locked = false
			if skill_id in BOW_SKILLS_HUD and get_node_or_null("/root/Global") and get_node_or_null("/root/ItemDB"):
				var main_w = Global.equipment.get("main_weapon", "")
				var has_bow = false
				if main_w != "":
					var w_data = ItemDB.get_item(main_w)
					if typeof(w_data) == TYPE_DICTIONARY and w_data.get("weapon_type", "None") in ["long_bow", "crossbow"]:
						has_bow = true
				weapon_locked = not has_bow
			
			if tex_rect:
				tex_rect.modulate = Color(0.3, 0.3, 0.3, 1.0) if weapon_locked else Color(1, 1, 1, 1)
			if slot_node:
				var lock_label = slot_node.get_node_or_null("LockLabel")
				if weapon_locked:
					if not lock_label:
						lock_label = Label.new()
						lock_label.name = "LockLabel"
						lock_label.text = "ðŸ”’"
						lock_label.set_anchors_preset(Control.PRESET_CENTER)
						lock_label.add_theme_font_size_override("font_size", 14)
						lock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
						slot_node.add_child(lock_label)
				else:
					if lock_label: lock_label.queue_free()
				
			quick_skill_labels[i].text = skill_name

func _on_health_changed(current: int, maximum: int):
	if health_bar:
		health_bar.max_value = maximum
		health_bar.value = current
		stat_labels.get("HP").text = "HP  %d / %d" % [current, maximum]

func _on_mana_changed(current: int, maximum: int):
	if mana_bar:
		mana_bar.max_value = maximum
		mana_bar.value = current
		stat_labels.get("MP").text = "MP  %d / %d" % [current, maximum]

func _on_energy_changed(current: float, maximum: float):
	if energy_bar:
		energy_bar.max_value = maximum
		energy_bar.value = current
		stat_labels.get("EP").text = "EP  %d / %d" % [current, maximum]


func _on_exp_changed(current: int, maximum: int, level: int):
	if exp_bar:
		exp_bar.max_value = maximum
		exp_bar.value = current
	if level_label:
		level_label.text = "Lv." + str(level)
		
	update_class_ui()

func _update_hp_mp_ep():
	if not is_instance_valid(player_ref): return
	_on_health_changed(player_ref.current_health, player_ref.max_health)
	_on_energy_changed(player_ref.current_energy, player_ref.max_energy)
	_on_mana_changed(player_ref.current_mana, player_ref.max_mana)

func update_class_ui():
	if get_node_or_null("/root/Global"):
		var cls = Global.current_class
		if cls == "":
			if class_label: class_label.text = "Tanpa kelas"
			if class_exp_bar:
				class_exp_bar.max_value = 1
				class_exp_bar.value = 0
			if class_level_label:
				class_level_label.text = "No Class"
			return
			
		if class_label:
			var hero_name := Global.get_hero_name() if Global.has_method("get_hero_name") else ""
			class_label.text = ("%s · %s" % [hero_name, cls.capitalize()]) if not hero_name.is_empty() else cls.capitalize()
		if class_exp_bar:
			class_exp_bar.max_value = Global.class_max_exp[cls]
			class_exp_bar.value = Global.class_exp[cls]
		if class_level_label:
			class_level_label.text = cls.capitalize() + " Lv." + str(Global.class_levels[cls])



func _panel_style(color: Color, border: Color, radius: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	return style

func _build_hud_layout() -> void:
	var gold := Color(0.46, 0.49, 0.54, 0.8)
	var dark := Color(0.035, 0.045, 0.065, 0.87)
	var frame := Panel.new()
	frame.name = "CharacterFrame"
	frame.offset_left = 12
	frame.offset_top = 12
	frame.offset_right = 350
	frame.offset_bottom = 111
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", _panel_style(dark, gold, 8))
	add_child(frame)
	move_child(frame, 0)
	var portrait := SubViewportContainer.new()
	portrait.name = "Portrait"
	portrait.position = Vector2(18, 18)
	portrait.size = Vector2(80, 85)
	portrait.stretch = true
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(portrait)
	portrait_view = SubViewport.new()
	portrait_view.size = Vector2i(192, 200)
	portrait_view.own_world_3d = true
	portrait_view.transparent_bg = true
	portrait_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	portrait.add_child(portrait_view)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-25, -25, 0)
	light.light_energy = 1.5
	portrait_view.add_child(light)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.52, 2.4)
	camera.fov = 28
	portrait_view.add_child(camera)
	camera.look_at(Vector3(0, 1.42, 0), Vector3.UP)
	camera.current = true
	class_label.position = Vector2(108, 18)
	class_label.size = Vector2(170, 20)
	level_label.anchor_top = 0
	level_label.anchor_bottom = 0
	level_label.position = Vector2(286, 18)
	level_label.size = Vector2(52, 20)
	for label in [class_label, level_label, class_level_label]:
		label.add_theme_font_size_override("font_size", 14)
	for entry in [[health_bar, "HP", Color(0.68, 0.14, 0.12)], [mana_bar, "MP", Color(0.16, 0.37, 0.72)], [energy_bar, "EP", Color(0.72, 0.55, 0.17)]]:
		var bar: ProgressBar = entry[0]
		var index: int = stat_labels.size()
		bar.position = Vector2(108, 41 + index * 20)
		bar.size = Vector2(228, 16)
		bar.modulate = Color.WHITE
		bar.add_theme_stylebox_override("background", _panel_style(Color(0.04, 0.04, 0.05, 0.95), gold, 3))
		bar.add_theme_stylebox_override("fill", _panel_style(entry[2], entry[2].lightened(0.25), 3))
		var label := Label.new()
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_constant_override("outline_size", 2)
		bar.add_child(label)
		stat_labels[entry[1]] = label
	$StatusIconManager.offset_top = 204
	$StatusIconManager.offset_bottom = 254
	follower_panel = Panel.new()
	follower_panel.name = "FollowerFrame"
	follower_panel.offset_left = 12
	follower_panel.offset_top = 117
	follower_panel.offset_right = 322
	follower_panel.offset_bottom = 197
	follower_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	follower_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	follower_panel.add_theme_stylebox_override("panel", _panel_style(dark, Color(0.42, 0.56, 0.62, 0.85), 8))
	follower_panel.gui_input.connect(_on_follower_frame_gui_input)
	follower_panel.visible = false
	add_child(follower_panel)

	var f_portrait := SubViewportContainer.new()
	f_portrait.name = "FollowerPortrait"
	f_portrait.position = Vector2(6, 7)
	f_portrait.size = Vector2(58, 66)
	f_portrait.stretch = true
	f_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	follower_panel.add_child(f_portrait)

	follower_portrait_view = SubViewport.new()
	follower_portrait_view.size = Vector2i(144, 160)
	follower_portrait_view.own_world_3d = true
	follower_portrait_view.transparent_bg = true
	follower_portrait_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	f_portrait.add_child(follower_portrait_view)

	var f_light := DirectionalLight3D.new()
	f_light.rotation_degrees = Vector3(-25, -25, 0)
	f_light.light_energy = 1.5
	follower_portrait_view.add_child(f_light)

	var f_cam := Camera3D.new()
	f_cam.fov = 28.0
	follower_portrait_view.add_child(f_cam)
	f_cam.look_at_from_position(Vector3(0, 1.52, 2.4), Vector3(0, 1.42, 0), Vector3.UP)
	f_cam.current = true

	follower_name_label = Label.new()
	follower_name_label.position = Vector2(72, 6)
	follower_name_label.size = Vector2(142, 18)
	follower_name_label.add_theme_font_size_override("font_size", 12)
	follower_name_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78))
	follower_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	follower_panel.add_child(follower_name_label)

	follower_level_label = Label.new()
	follower_level_label.position = Vector2(214, 6)
	follower_level_label.size = Vector2(44, 18)
	follower_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	follower_level_label.add_theme_font_size_override("font_size", 12)
	follower_level_label.add_theme_color_override("font_color", Color(0.86, 0.88, 0.92))
	follower_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	follower_panel.add_child(follower_level_label)

	follower_switch_badge = Label.new()
	follower_switch_badge.text = "[Tab]"
	follower_switch_badge.position = Vector2(262, 6)
	follower_switch_badge.size = Vector2(42, 18)
	follower_switch_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	follower_switch_badge.add_theme_font_size_override("font_size", 11)
	follower_switch_badge.add_theme_color_override("font_color", Color(0.55, 0.90, 0.98))
	follower_switch_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	follower_panel.add_child(follower_switch_badge)

	follower_hp_bar = ProgressBar.new()
	follower_hp_bar.position = Vector2(72, 29)
	follower_hp_bar.size = Vector2(228, 17)
	follower_hp_bar.show_percentage = false
	follower_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	follower_hp_bar.add_theme_stylebox_override("background", _panel_style(Color(0.04, 0.04, 0.05, 0.95), gold, 3))
	follower_hp_bar.add_theme_stylebox_override("fill", _panel_style(Color(0.18, 0.62, 0.36), Color(0.32, 0.78, 0.48), 3))
	follower_panel.add_child(follower_hp_bar)

	follower_hp_label = Label.new()
	follower_hp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	follower_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	follower_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	follower_hp_label.add_theme_font_size_override("font_size", 10)
	follower_hp_label.add_theme_constant_override("outline_size", 2)
	follower_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	follower_hp_bar.add_child(follower_hp_label)

	follower_mp_bar = ProgressBar.new()
	follower_mp_bar.position = Vector2(72, 51)
	follower_mp_bar.size = Vector2(228, 15)
	follower_mp_bar.show_percentage = false
	follower_mp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	follower_mp_bar.add_theme_stylebox_override("background", _panel_style(Color(0.04, 0.04, 0.05, 0.95), gold, 3))
	follower_mp_bar.add_theme_stylebox_override("fill", _panel_style(Color(0.16, 0.37, 0.72), Color(0.28, 0.52, 0.88), 3))
	follower_panel.add_child(follower_mp_bar)

	follower_mp_label = Label.new()
	follower_mp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	follower_mp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	follower_mp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	follower_mp_label.add_theme_font_size_override("font_size", 10)
	follower_mp_label.add_theme_constant_override("outline_size", 2)
	follower_mp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	follower_mp_bar.add_child(follower_mp_label)
	for i in range(8):
		var slot: Panel = get_node("SkillSlot%d" % i)
		var x := -287.0 + i * 45.0 if i < 4 else 112.0 + (i - 4) * 45.0
		slot.offset_left = x
		slot.offset_right = x + 40
		slot.offset_top = -70
		slot.offset_bottom = -30
		slot.add_theme_stylebox_override("panel", _panel_style(dark, gold))
		for label in [slot.get_node("HotkeyLabel"), slot.get_node("NameLabel")]:
			label.add_theme_font_size_override("font_size", 11)
			label.add_theme_constant_override("outline_size", 2)
	for i in range(4):
		var slot: Panel = get_node("ItemSlot%d" % i)
		slot.anchor_left = 0.5
		slot.anchor_right = 0.5
		slot.offset_left = 112 + i * 45
		slot.offset_right = 152 + i * 45
		slot.offset_top = -118
		slot.offset_bottom = -78
		slot.add_theme_stylebox_override("panel", _panel_style(dark, gold))
		for label in [slot.get_node("HotkeyLabel"), slot.get_node("NameLabel")]:
			label.add_theme_font_size_override("font_size", 11)
			label.add_theme_constant_override("outline_size", 2)

func _on_follower_frame_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if is_instance_valid(player_ref) and player_ref.has_method("switch_character"):
			player_ref.switch_character()

func _update_follower_hud() -> void:
	if not is_instance_valid(follower_panel):
		return
	if not is_instance_valid(follower_ref):
		var allies := get_tree().get_nodes_in_group("Ally")
		follower_ref = allies[0] if not allies.is_empty() else null
	if not is_instance_valid(follower_ref):
		follower_panel.visible = false
		return
	follower_panel.visible = true
	var f_hero: String = str(follower_ref.get("hero_id")) if follower_ref.get("hero_id") != null else ""
	var f_weapon: String = str(follower_ref.get("equipped_weapon_id")) if follower_ref.get("equipped_weapon_id") != null else ""
	var f_secondary: String = str(follower_ref.get("equipped_secondary_id")) if follower_ref.get("equipped_secondary_id") != null else ""
	if f_hero != follower_portrait_hero or f_weapon != follower_portrait_weapon or f_secondary != follower_portrait_secondary:
		_refresh_follower_portrait()
	var ally_name: String = str(follower_ref.get("display_name")) if follower_ref.get("display_name") != null else "Partner"
	var ally_cls: String = str(follower_ref.get("current_class")).capitalize() if follower_ref.get("current_class") != null else ""
	var ally_lvl: int = int(follower_ref.get("level")) if follower_ref.get("level") != null else 1
	follower_name_label.text = "%s · %s" % [ally_name, ally_cls] if not ally_cls.is_empty() else ally_name
	follower_level_label.text = "Lv.%d" % ally_lvl
	var downed: bool = follower_ref.get("is_downed") == true
	var f_port_node := follower_panel.get_node_or_null("FollowerPortrait") as Control
	if f_port_node:
		f_port_node.modulate = Color(0.55, 0.55, 0.55, 0.85) if downed else Color.WHITE
	if downed:
		var revive_left: float = float(follower_ref.get("revive_timer"))
		follower_hp_bar.max_value = maxf(1.0, float(follower_ref.get("max_health")))
		follower_hp_bar.value = 0.0
		follower_hp_label.text = "PINGSAN (%.0fd)" % ceilf(revive_left)
	else:
		var cur_hp: int = int(follower_ref.get("current_health"))
		var max_hp: int = maxi(1, int(follower_ref.get("max_health")))
		follower_hp_bar.max_value = max_hp
		follower_hp_bar.value = cur_hp
		follower_hp_label.text = "HP %d / %d" % [cur_hp, max_hp]
	var cur_mp: int = int(follower_ref.get("current_mana")) if follower_ref.get("current_mana") != null else 0
	var max_mp: int = maxi(1, int(follower_ref.get("max_mana")) if follower_ref.get("max_mana") != null else 1)
	follower_mp_bar.max_value = max_mp
	follower_mp_bar.value = cur_mp
	follower_mp_label.text = "MP %d / %d" % [cur_mp, max_mp]

func _refresh_follower_portrait() -> void:
	if not is_instance_valid(follower_ref) or not is_instance_valid(follower_portrait_view):
		return
	var f_hero: String = str(follower_ref.get("hero_id")) if follower_ref.get("hero_id") != null else "cassian"
	var f_weapon: String = str(follower_ref.get("equipped_weapon_id")) if follower_ref.get("equipped_weapon_id") != null else ""
	var f_secondary: String = str(follower_ref.get("equipped_secondary_id")) if follower_ref.get("equipped_secondary_id") != null else ""
	follower_portrait_hero = f_hero
	follower_portrait_weapon = f_weapon
	follower_portrait_secondary = f_secondary
	if is_instance_valid(follower_portrait_model):
		follower_portrait_model.queue_free()
	var visual_path := Global.get_hero_visual_path(f_hero) if Global.has_method("get_hero_visual_path") else "res://Scenes/Entities/Player/cassian_visual.tscn"
	follower_portrait_model = load(visual_path).instantiate() as Node3D
	var source := follower_ref.get_node_or_null("Visual") as Node3D
	if source:
		_sync_portrait_visibility(source, follower_portrait_model)
	follower_portrait_model.rotation = Vector3.ZERO
	follower_portrait_model.position = Vector3.ZERO
	_disable_portrait_scripts(follower_portrait_model)
	follower_portrait_view.add_child(follower_portrait_model)
	var animation := follower_portrait_model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if animation and animation.has_animation("base/idle"):
		var library := AnimationLibrary.new()
		var idle := animation.get_animation("base/idle").duplicate() as Animation
		idle.loop_mode = Animation.LOOP_LINEAR
		library.add_animation("idle", idle)
		animation.add_animation_library("portrait", library)
		animation.play("portrait/idle")

func _refresh_portrait() -> void:
	if not is_instance_valid(player_ref) or not is_instance_valid(portrait_view):
		return
	var source := player_ref.get_node_or_null("visual_player") as Node3D
	if not source:
		return
	if is_instance_valid(portrait_model):
		portrait_model.queue_free()
	portrait_equipment = Global.equipment.duplicate(true)
	portrait_hero = Global.selected_hero
	var visual_path := Global.get_hero_visual_path(portrait_hero) if Global.has_method("get_hero_visual_path") else "res://Scenes/Entities/Player/cassian_visual.tscn"
	portrait_model = load(visual_path).instantiate() as Node3D
	_sync_portrait_visibility(source, portrait_model)
	portrait_model.rotation = Vector3.ZERO
	portrait_model.position = Vector3.ZERO
	_disable_portrait_scripts(portrait_model)
	portrait_view.add_child(portrait_model)
	var animation := portrait_model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if animation and animation.has_animation("base/idle"):
		var library := AnimationLibrary.new()
		var idle := animation.get_animation("base/idle").duplicate() as Animation
		idle.loop_mode = Animation.LOOP_LINEAR
		library.add_animation("idle", idle)
		animation.add_animation_library("portrait", library)
		animation.play("portrait/idle")

func _disable_portrait_scripts(node: Node) -> void:
	if node.get_script():
		node.set_script(null)
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	for child in node.get_children():
		_disable_portrait_scripts(child)


func _sync_portrait_visibility(source: Node, target: Node) -> void:
	if source is Node3D and target is Node3D:
		target.visible = source.visible
	for child in target.get_children():
		var original := source.get_node_or_null(NodePath(str(child.name)))
		if original:
			_sync_portrait_visibility(original, child)

