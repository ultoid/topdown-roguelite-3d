extends CanvasLayer

const PartyTabs := preload("res://Scripts/UI/party_tab_bar.gd")
const HECTOR_VISUAL := preload("res://Scenes/Entities/Player/hector_visual.tscn")
const CASSIAN_VISUAL := preload("res://Scenes/Entities/Player/cassian_visual.tscn")

var player: Node3D
var party_tabs: PartyTabs
var preview_vp: SubViewport
var preview_cam: Camera3D
var preview_model: Node3D
var _preview_dragging: bool = false
var _preview_yaw: float = 0.28
var _preview_cam_dist: float = 4.1
var _switching_section: bool = false

var temp_points: int = 0
var temp_stats = {
	"STR": 0, "VIT": 0, "INT": 0, "LUK": 0, "AGI": 0, "DEX": 0
}

var lbl_points: Label
@onready var btn_confirm = $Panel/MainVBox/BtnConfirm
@onready var btn_close = $Panel/BtnClose

var ui_stats = {}
var ui_details = {}

var elem_atk_container: HBoxContainer
var elem_def_container: VBoxContainer

var equip_btns = {}
var equip_inv_grid: GridContainer
var equip_inv_title: Label
var current_selected_equip_slot: String = ""

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Node bisa dicari secara dinamis karena strukturnya rumit
	var stats_grid = find_child("StatsGrid", true, false)
	if stats_grid:
		for stat in ["STR", "VIT", "INT", "LUK", "AGI", "DEX"]:
			var btn_up = stats_grid.get_node("BtnUp" + stat)
			var btn_dn = stats_grid.get_node("BtnDn" + stat)
			var lbl_val = stats_grid.get_node("Val" + stat)
			
			ui_stats[stat] = {
				"btn_up": btn_up,
				"btn_dn": btn_dn,
				"lbl_val": lbl_val
			}
			
			btn_up.pressed.connect(func(): _change_stat(stat, 1))
			btn_dn.pressed.connect(func(): _change_stat(stat, -1))
			
	var detail_grid = find_child("DetailGrid", true, false)
	if detail_grid:
		for d in ["MaxHP", "MaxMP", "Atk", "Matk", "Def", "Mdef", "CDmg", "DashCd", "Critical", "Aspd"]:
			ui_details[d] = detail_grid.get_node("Detail" + d)
			
		var elem_vbox = VBoxContainer.new()
		elem_vbox.name = "ElementVBox"
		elem_vbox.custom_minimum_size = Vector2(140, 0)
		
		var title = Label.new()
		title.text = "--- Elemen & Resist ---"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		elem_vbox.add_child(title)
		
		var atk_title = Label.new()
		atk_title.text = "Serangan:"
		elem_vbox.add_child(atk_title)
		
		elem_atk_container = HBoxContainer.new()
		elem_vbox.add_child(elem_atk_container)
		
		var def_title = Label.new()
		def_title.text = "Pertahanan:"
		elem_vbox.add_child(def_title)
		
		elem_def_container = VBoxContainer.new()
		elem_vbox.add_child(elem_def_container)
		
		detail_grid.get_parent().add_child(elem_vbox)
			
	equip_inv_grid = find_child("EquipInvGrid", true, false)
	equip_inv_title = find_child("EquipInvTitle", true, false)
	
	var slot_ids = ["main_weapon", "helm", "armor", "boots", "secondary_weapon", "artifact", "accessory1", "accessory2"]
	for s_id in slot_ids:
		var btn = find_child("Btn" + s_id, true, false)
		if btn:
			btn.pressed.connect(_on_slot_clicked.bind(s_id))
			equip_btns[s_id] = btn
	# Perbaiki LblPoints yang lokasinya di StatHeader
	var stat_header = find_child("LblPoints", true, false)
	if stat_header:
		lbl_points = stat_header
		
	if btn_confirm: btn_confirm.pressed.connect(_confirm_stats)
	if btn_close: btn_close.pressed.connect(_close_menu)

func setup(player_node: Node3D):
	player = player_node
	layer = 20
	var initial_hero := "hector"
	if get_node_or_null("/root/Global"):
		initial_hero = Global.menu_preferred_hero if not Global.menu_preferred_hero.is_empty() else Global.selected_hero
		Global.begin_menu_inspect(initial_hero, player)
	party_tabs = PartyTabs.attach(self, initial_hero, "status", player, true)
	party_tabs.hero_selected.connect(_on_party_hero_selected)
	party_tabs.section_requested.connect(_on_section_requested)
	party_tabs.close_requested.connect(_close_menu)
	var panel := get_node_or_null("Panel") as Control
	if panel:
		panel.custom_minimum_size = Vector2.ZERO
		party_tabs.frame_content_panel(panel)
	for s_btn in equip_btns.values():
		s_btn.custom_minimum_size = Vector2(132, 38)
	var equip_scroll := find_child("EquipScroll", true, false) as Control
	if equip_scroll:
		equip_scroll.custom_minimum_size = Vector2(175, 0)
	if equip_inv_grid:
		equip_inv_grid.columns = 2
	var stats_grid_node := find_child("StatsGrid", true, false) as Control
	if stats_grid_node:
		stats_grid_node.size_flags_stretch_ratio = 0.75
	if btn_close:
		btn_close.hide()
	_setup_hero_preview()
	_load_inspected_stats()

func _setup_hero_preview() -> void:
	var preview_rect := find_child("Preview", true, false) as Control
	if not preview_rect:
		return
	preview_rect.custom_minimum_size = Vector2(225, 220)
	preview_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	preview_rect.mouse_default_cursor_shape = Control.CURSOR_DRAG
	if not preview_rect.gui_input.is_connected(_on_preview_gui_input):
		preview_rect.gui_input.connect(_on_preview_gui_input)
	for c in preview_rect.get_children():
		c.queue_free()

	var border := Panel.new()
	border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.09, 0.12, 0.85)
	st.border_color = Color(0.62, 0.52, 0.34, 0.85)
	st.set_border_width_all(1)
	st.set_corner_radius_all(6)
	border.add_theme_stylebox_override("panel", st)
	preview_rect.add_child(border)

	var svc := SubViewportContainer.new()
	svc.name = "HeroPreviewContainer"
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_rect.add_child(svc)

	preview_vp = SubViewport.new()
	preview_vp.size = Vector2i(360, 340)
	preview_vp.own_world_3d = true
	preview_vp.transparent_bg = true
	preview_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(preview_vp)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-24, -30, 0)
	key_light.light_energy = 1.25
	preview_vp.add_child(key_light)

	var back_light := DirectionalLight3D.new()
	back_light.rotation_degrees = Vector3(-18, 145, 0)
	back_light.light_color = Color(0.84, 0.90, 1.0)
	back_light.light_energy = 0.65
	preview_vp.add_child(back_light)

	preview_cam = Camera3D.new()
	preview_cam.fov = 34.0
	preview_vp.add_child(preview_cam)
	_update_preview_camera()
	preview_cam.current = true

	var hint := Label.new()
	hint.text = "Seret untuk putar · Scroll zoom"
	hint.anchor_left = 0.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -18
	hint.offset_bottom = -2
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.76, 0.74, 0.68, 0.85))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_rect.add_child(hint)

func _update_preview_camera() -> void:
	if is_instance_valid(preview_cam):
		preview_cam.look_at_from_position(Vector3(0.0, 1.04, _preview_cam_dist), Vector3(0.0, 0.94, 0.0), Vector3.UP)

func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_preview_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_preview_cam_dist = clampf(_preview_cam_dist - 0.25, 2.7, 5.2)
			_update_preview_camera()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_preview_cam_dist = clampf(_preview_cam_dist + 0.25, 2.7, 5.2)
			_update_preview_camera()
	elif event is InputEventMouseMotion and _preview_dragging:
		_preview_yaw += event.relative.x * 0.015
		if is_instance_valid(preview_model):
			preview_model.rotation.y = _preview_yaw

func _refresh_hero_preview() -> void:
	if not is_instance_valid(preview_vp):
		return
	if is_instance_valid(preview_model):
		preview_model.queue_free()
	var hero_id: String = Global.get_inspected_hero() if get_node_or_null("/root/Global") else "cassian"
	var packed: PackedScene = HECTOR_VISUAL if hero_id == "hector" else CASSIAN_VISUAL
	preview_model = packed.instantiate() as Node3D
	_strip_preview_scripts(preview_model)
	var weapon_id: String = Global.equipment.get("main_weapon", "") if get_node_or_null("/root/Global") else ""
	var secondary_id: String = Global.equipment.get("secondary_weapon", "") if get_node_or_null("/root/Global") else ""
	var weapon_type := ""
	if not weapon_id.is_empty() and get_node_or_null("/root/ItemDB"):
		weapon_type = str(ItemDB.get_item(weapon_id).get("weapon_type", ""))
	var sword := preview_model.find_child("Sword", true, false) as Node3D
	var silver_sword := preview_model.find_child("SilverSword", true, false) as Node3D
	var staff := preview_model.find_child("Staff", true, false) as Node3D
	var shield := preview_model.find_child("SilverShield", true, false) as Node3D
	var bow := preview_model.find_child("LongBow", true, false) as Node3D
	if silver_sword: silver_sword.visible = weapon_id == "silver_sword"
	if sword: sword.visible = weapon_type == "sword" and weapon_id != "silver_sword"
	if staff: staff.visible = weapon_type == "staff"
	if bow: bow.visible = weapon_type == "long_bow"
	if shield: shield.visible = secondary_id == "silver_shield"
	preview_model.rotation.y = _preview_yaw
	preview_vp.add_child(preview_model)
	var ap := preview_model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap:
		var clip := "base/sword_idle" if weapon_type == "sword" and ap.has_animation("base/sword_idle") else ("staff/idle" if weapon_type == "staff" and ap.has_animation("staff/idle") else "base/idle")
		if ap.has_animation(clip):
			var anim := ap.get_animation(clip).duplicate() as Animation
			anim.loop_mode = Animation.LOOP_LINEAR
			var lib := AnimationLibrary.new()
			lib.add_animation(&"idle", anim)
			ap.add_animation_library(&"prev", lib)
			ap.play(&"prev/idle")

func _strip_preview_scripts(node: Node) -> void:
	if node.name == "StaffMagicAura":
		return
	if node.get_script():
		node.set_script(null)
	if node is CollisionObject3D:
		node.collision_layer = 0
		node.collision_mask = 0
	for child in node.get_children():
		_strip_preview_scripts(child)

func _on_section_requested(section: String) -> void:
	if not is_instance_valid(player):
		return
	var keep_hero: String = Global.get_inspected_hero() if get_node_or_null("/root/Global") else ""
	_switching_section = true
	if get_node_or_null("/root/Global"):
		Global.end_menu_inspect(player)
		Global.menu_preferred_hero = keep_hero
	queue_free()
	match section:
		"inventory":
			get_tree().paused = false
			player.player_ui_manager._open_inventory()
		"skill":
			get_tree().paused = false
			player.player_ui_manager._open_skill_menu()
		"main":
			get_tree().paused = false
			player.player_ui_manager.open_main_menu()

func _on_party_hero_selected(hero_id: String) -> void:
	_preview_yaw = 0.28
	_preview_dragging = false
	if get_node_or_null("/root/Global"):
		Global.begin_menu_inspect(hero_id, player)
	current_selected_equip_slot = ""
	if equip_inv_grid:
		for c in equip_inv_grid.get_children():
			c.queue_free()
	if equip_inv_title:
		equip_inv_title.text = "Pilih slot equipment"
	_load_inspected_stats()

func _load_inspected_stats() -> void:
	if get_node_or_null("/root/Global") and Global.is_inspecting_partner():
		temp_points = Global.stat_points
		temp_stats["STR"] = Global.perm_stat_str
		temp_stats["VIT"] = Global.perm_stat_vit
		temp_stats["INT"] = Global.perm_stat_int
		temp_stats["LUK"] = Global.perm_stat_luk
		temp_stats["AGI"] = Global.perm_stat_agi
		temp_stats["DEX"] = Global.perm_stat_dex
	else:
		temp_points = player.stat_points
		temp_stats["STR"] = player.stat_str
		temp_stats["VIT"] = player.stat_vit
		temp_stats["INT"] = player.stat_int
		temp_stats["LUK"] = player.stat_luk
		temp_stats["AGI"] = player.stat_agi
		temp_stats["DEX"] = player.stat_dex
	var title_equip := find_child("TitleEquip", true, false) as Label
	if title_equip and get_node_or_null("/root/Global"):
		var h_id := Global.get_inspected_hero()
		var tag := "Aktif" if h_id == Global.selected_hero else "Partner"
		title_equip.text = "Equipment & Status — %s (%s · %s)" % [Global.get_hero_name(h_id), Global.current_class.capitalize(), tag]
	_update_ui()
	_update_equipment_ui()
	_refresh_hero_preview()
	if is_instance_valid(party_tabs):
		party_tabs.refresh()

func _base_allocated_stat(stat_name: String) -> int:
	if get_node_or_null("/root/Global") and Global.is_inspecting_partner():
		return int(Global.get("perm_stat_" + stat_name.to_lower()))
	return int(player.get("stat_" + stat_name.to_lower()))

func _base_stat_points() -> int:
	if get_node_or_null("/root/Global") and Global.is_inspecting_partner():
		return Global.stat_points
	return player.stat_points

func _apply_live_equipment_change() -> void:
	if get_node_or_null("/root/Global") and Global.is_inspecting_partner():
		Global.sync_active_to_party(null)
		for ally in get_tree().get_nodes_in_group("Ally"):
			if ally.has_method("sync_stats_from_party"):
				ally.sync_stats_from_party()
		_refresh_hero_preview()
		if is_instance_valid(party_tabs):
			party_tabs.refresh()
		return
	if player.has_method("recalculate_stats"):
		player.recalculate_stats()
		var hud = get_node_or_null("/root/PlayerHUD")
		if hud:
			hud._update_hp_mp_ep()
	if player.has_method("update_equipped_weapon"):
		player.update_equipped_weapon()
	elif player.has_method("update_visual_equipment"):
		player.update_visual_equipment()
	_refresh_hero_preview()
	if is_instance_valid(party_tabs):
		party_tabs.refresh()



func _update_equipment_ui():
	var item_db = get_node_or_null("/root/ItemDB")
	
	var main_is_2h = false
	var main_id = Global.equipment.get("main_weapon", "")
	if main_id != "" and item_db:
		var main_data = item_db.get_item(main_id)
		if main_data.get("weapon_type") in ["long_sword", "lance", "staff", "long_bow", "gloves"]:
			main_is_2h = true
			
	for slot in equip_btns.keys():
		var btn = equip_btns[slot]
		var item_id = Global.equipment.get(slot, "")
		
		var is_shadowing_2h = false
		if slot == "secondary_weapon" and main_is_2h:
			item_id = main_id
			is_shadowing_2h = true
		
		if slot == current_selected_equip_slot:
			btn.modulate = Color(1.5, 1.5, 0.5)
		else:
			btn.modulate = Color(1, 1, 1)
			
		if is_shadowing_2h:
			btn.modulate = Color(0.6, 0.6, 0.6) # Dim it a bit to show it's occupied by main
			
		if item_id == "":
			btn.text = "Kosong"
			btn.icon = null
			btn.tooltip_text = ""
		else:
			if item_db:
				var data = item_db.get_item(item_id)
				btn.text = data.get("name", item_id.capitalize())
				
				var rarity_desc = "Common"
				var rarity_color = Color(0.2, 0.2, 0.2, 0.8)
				if data.has("rarity"):
					rarity_desc = data["rarity"].capitalize()
					rarity_color = item_db.get_rarity_color(data["rarity"])
				
				var type_desc = data.get("type", "equipment").capitalize()
				if type_desc == "Equipment" and data.has("equipment_slot"):
					type_desc = "Equipment (" + data["equipment_slot"].capitalize().replace("_", " ") + ")"
				var item_desc = data.get("description", "")
				btn.tooltip_text = btn.text + "\n[" + type_desc + " - " + rarity_desc + "]\n" + item_desc
				
				var tex = item_db.get_item_icon(item_id)
				if tex:
					btn.icon = tex
					btn.expand_icon = true
					
				var style = StyleBoxFlat.new()
				style.bg_color = rarity_color
				style.set_corner_radius_all(4)
				btn.add_theme_stylebox_override("normal", style)
				btn.add_theme_stylebox_override("hover", style)
				btn.add_theme_stylebox_override("pressed", style)
			else:
				btn.text = item_id

func _on_slot_clicked(slot: String):
	current_selected_equip_slot = slot
	_update_equipment_ui()
	_populate_equip_inventory(slot)

func _populate_equip_inventory(slot: String):
	if not equip_inv_grid: return
	
	for c in equip_inv_grid.get_children():
		c.queue_free()
		
	if equip_inv_title:
		equip_inv_title.text = "Pilih " + slot.capitalize().replace("_", " ")
		
	var has_item = Global.equipment.get(slot, "") != ""
	if slot == "secondary_weapon":
		var main_id = Global.equipment.get("main_weapon", "")
		if main_id != "":
			var item_db_tmp = get_node_or_null("/root/ItemDB")
			if item_db_tmp:
				var m_data = item_db_tmp.get_item(main_id)
				if m_data.get("weapon_type") in ["long_sword", "lance", "staff", "long_bow", "gloves"]:
					has_item = true
		
	if has_item:
		var btn_lepas = Button.new()
		btn_lepas.custom_minimum_size = Vector2(80, 80)
		btn_lepas.text = "Lepas"
		btn_lepas.pressed.connect(_unequip_item.bind(slot))
		equip_inv_grid.add_child(btn_lepas)
		
	var item_db = get_node_or_null("/root/ItemDB")
	
	for item_id in Global.inventory.keys():
		var count = Global.inventory[item_id]
		if count <= 0: continue
		
		if item_db:
			var data = item_db.get_item(item_id)
			var target_slot = slot
			if slot.begins_with("accessory"): target_slot = "accessory"
			
			var w_type = data.get("weapon_type", "None")
			var cls = Global.current_class if get_node_or_null("/root/Global") else "fighter"
			var allowed_weapons = []
			match cls:
				"fighter": allowed_weapons = ["long_sword", "sword", "gloves", "lance"]
				"apprentice": allowed_weapons = ["staff", "rune"]
				"scout": allowed_weapons = ["long_bow", "crossbow", "dagger"]
				
			if w_type != "None" and not w_type in allowed_weapons:
				continue # Skip this weapon if it doesn't match the class
			
			var is_valid_slot = false
			if data.get("equipment_slot") == target_slot:
				is_valid_slot = true
			elif target_slot == "secondary_weapon" and w_type == "dagger":
				is_valid_slot = true
				
			if data.get("type") == "equipment" and is_valid_slot:
				var btn = Button.new()
				btn.custom_minimum_size = Vector2(80, 80)
				
				var tex = item_db.get_item_icon(item_id)
				if tex:
					btn.icon = tex
					btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
					btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
					btn.expand_icon = true
					
				var item_name = data.get("name", item_id.capitalize())
				
				var rarity_desc = "Common"
				var rarity_color = Color(0.2, 0.2, 0.2, 0.8)
				if data.has("rarity"):
					rarity_desc = data["rarity"].capitalize()
					rarity_color = item_db.get_rarity_color(data["rarity"])
					
				var type_desc = data.get("type", "equipment").capitalize()
				if type_desc == "Equipment" and data.has("equipment_slot"):
					type_desc = "Equipment (" + data["equipment_slot"].capitalize().replace("_", " ") + ")"
				var item_desc = data.get("description", "")
				
				var tooltip = item_name + " x" + str(count) + "\n[" + type_desc + " - " + rarity_desc + "]\n" + item_desc
				btn.tooltip_text = tooltip
				
				var style = StyleBoxFlat.new()
				style.bg_color = rarity_color
				style.set_corner_radius_all(4)
				btn.add_theme_stylebox_override("normal", style)
				btn.add_theme_stylebox_override("hover", style)
				btn.add_theme_stylebox_override("pressed", style)
				
				btn.pressed.connect(_equip_item.bind(slot, item_id))
				equip_inv_grid.add_child(btn)

func _equip_item(slot: String, item_id: String):
	var item_db = get_node_or_null("/root/ItemDB")
	
	if item_db:
		var w_data = item_db.get_item(item_id)
		var w_type = w_data.get("weapon_type", "None")
		
		# If equipping a 2-handed weapon into main_weapon
		if slot == "main_weapon" and w_type in ["long_sword", "lance", "staff", "long_bow", "gloves"]:
			if Global.equipment.get("secondary_weapon", "") != "":
				_unequip_item("secondary_weapon")
				
		# If equipping a secondary weapon, and main weapon is 2-handed
		if slot == "secondary_weapon":
			var main_id = Global.equipment.get("main_weapon", "")
			if main_id != "":
				var main_data = item_db.get_item(main_id)
				var main_w_type = main_data.get("weapon_type", "None")
				if main_w_type in ["long_sword", "lance", "staff", "long_bow", "gloves"]:
					_unequip_item("main_weapon")

	var old_equip = Global.equipment.get(slot, "")
	if old_equip != "":
		if not Global.inventory.has(old_equip):
			Global.inventory[old_equip] = 0
		Global.inventory[old_equip] += 1
		
	Global.equipment[slot] = item_id
	Global.inventory[item_id] -= 1
	if Global.inventory[item_id] <= 0:
		Global.inventory.erase(item_id)
		
	_apply_live_equipment_change()
			
	_update_equipment_ui()
	_update_ui()
	_populate_equip_inventory(slot)

func _unequip_item(slot: String):
	var item_id = Global.equipment.get(slot, "")
	
	if slot == "secondary_weapon" and item_id == "":
		var item_db = get_node_or_null("/root/ItemDB")
		var main_id = Global.equipment.get("main_weapon", "")
		if main_id != "" and item_db:
			var main_data = item_db.get_item(main_id)
			if main_data.get("weapon_type") in ["long_sword", "lance", "staff", "long_bow", "gloves"]:
				_unequip_item("main_weapon")
				return
				
	if item_id == "": return
	
	Global.equipment[slot] = ""
	if not Global.inventory.has(item_id):
		Global.inventory[item_id] = 0
	Global.inventory[item_id] += 1
	
	_apply_live_equipment_change()
			
	_update_equipment_ui()
	_update_ui()
	if current_selected_equip_slot == slot:
		_populate_equip_inventory(slot)

func _update_ui():
	if lbl_points: lbl_points.text = "Sisa Stat Point: %02d" % temp_points
	
	var bonuses: Dictionary = player.get_equipment_bonuses()
	var base_stats: Dictionary = player.player_stats.get_base_stats()

	for stat in temp_stats.keys():
		var bns = bonuses.get(stat.to_lower(), 0)
		var base_val = base_stats[stat.to_lower()]
		var total_val = base_val + temp_stats[stat] + bns
		
		ui_stats[stat]["lbl_val"].text = str(total_val)
		ui_stats[stat]["lbl_val"].tooltip_text = "Base Stat: %d\nStat Level Up: %d\nEquipment: %d" % [base_val, temp_stats[stat], bns]
		ui_stats[stat]["lbl_val"].mouse_filter = Control.MOUSE_FILTER_STOP # Ensure tooltip works
		
		ui_stats[stat]["btn_up"].disabled = temp_points <= 0
		ui_stats[stat]["btn_dn"].disabled = temp_stats[stat] <= _base_allocated_stat(stat)
		
	var stats: Dictionary = player.player_stats.calculate_derived_stats(temp_stats, bonuses)
	var dash_cooldown: float = player.player_stats.get_dash_cooldown(temp_stats["AGI"])

	if ui_details.has("MaxHP"): ui_details["MaxHP"].text = str(stats["max_health"])
	if ui_details.has("MaxMP"): ui_details["MaxMP"].text = str(stats["max_mana"])
	if ui_details.has("Atk"): ui_details["Atk"].text = str(stats["physical_attack"])
	if ui_details.has("Matk"): ui_details["Matk"].text = str(stats["magic_attack"])
	if ui_details.has("Def"): ui_details["Def"].text = str(stats["physical_defense"])
	if ui_details.has("Mdef"): ui_details["Mdef"].text = str(stats["magic_defense"])
	if ui_details.has("CDmg"): ui_details["CDmg"].text = "%.0f%%" % (stats["critical_damage_multiplier"] * 100.0)
	if ui_details.has("DashCd"): ui_details["DashCd"].text = "%.2fs" % dash_cooldown
	if ui_details.has("Critical"):
		ui_details["Critical"].text = "%.1f%%" % stats["critical_chance"]
		ui_details["Critical"].tooltip_text = "Peluang critical untuk basic dan heavy attack pedang, longbow, dan staff."
		ui_details["Critical"].mouse_filter = Control.MOUSE_FILTER_STOP
	if ui_details.has("Aspd"): ui_details["Aspd"].text = "%.1f%%" % (stats["attack_speed_multiplier"] * 100.0)

	# Update Elemental Icons
	if elem_atk_container and player and "atk_elements" in player:
		for c in elem_atk_container.get_children():
			c.queue_free()
		var elem_db = get_node_or_null("/root/ElementDB")
		for el in player.atk_elements:
			var hbox = HBoxContainer.new()
			var icon = TextureRect.new()
			if elem_db:
				icon.texture = elem_db.get_element_icon(el)
				if icon.texture:
					icon.custom_minimum_size = Vector2(24, 24)
					icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			var lbl = Label.new()
			lbl.text = el.capitalize()
			if icon.texture: hbox.add_child(icon)
			hbox.add_child(lbl)
			elem_atk_container.add_child(hbox)
			
	if elem_def_container and player and "def_resistances" in player:
		for c in elem_def_container.get_children():
			c.queue_free()
		var elem_db = get_node_or_null("/root/ElementDB")
		
		if "def_element" in player:
			var hbox_def = HBoxContainer.new()
			var icon_def = TextureRect.new()
			if elem_db:
				icon_def.texture = elem_db.get_element_icon(player.def_element)
				if icon_def.texture:
					icon_def.custom_minimum_size = Vector2(24, 24)
					icon_def.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			var lbl_def = Label.new()
			lbl_def.text = "Dasar: " + player.def_element.capitalize()
			if icon_def.texture: hbox_def.add_child(icon_def)
			hbox_def.add_child(lbl_def)
			elem_def_container.add_child(hbox_def)
			
		if not player.def_resistances.is_empty():
			for el in player.def_resistances.keys():
				var hbox = HBoxContainer.new()
				var icon = TextureRect.new()
				if elem_db:
					icon.texture = elem_db.get_element_icon(el)
					if icon.texture:
						icon.custom_minimum_size = Vector2(24, 24)
						icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				var lbl = Label.new()
				lbl.text = el.capitalize() + " (" + str(player.def_resistances[el]) + "%)"
				if icon.texture: hbox.add_child(icon)
				hbox.add_child(lbl)
				elem_def_container.add_child(hbox)
				
	if btn_confirm: btn_confirm.disabled = temp_points == _base_stat_points()
	

func _change_stat(stat_name: String, amount: int):
	if amount > 0 and temp_points <= 0: return
	
	var current_base = _base_allocated_stat(stat_name)
	if amount < 0 and temp_stats[stat_name] <= current_base: return
	
	temp_stats[stat_name] += amount
	temp_points -= amount
	_update_ui()

func _confirm_stats():
	if get_node_or_null("/root/Global") and Global.is_inspecting_partner():
		Global.perm_stat_str = temp_stats["STR"]
		Global.perm_stat_vit = temp_stats["VIT"]
		Global.perm_stat_int = temp_stats["INT"]
		Global.perm_stat_luk = temp_stats["LUK"]
		Global.perm_stat_agi = temp_stats["AGI"]
		Global.perm_stat_dex = temp_stats["DEX"]
		Global.stat_points = temp_points
		Global.sync_active_to_party(null)
		for ally in get_tree().get_nodes_in_group("Ally"):
			if ally.has_method("sync_stats_from_party"):
				ally.sync_stats_from_party()
	else:
		player.stat_str = temp_stats["STR"]
		player.stat_vit = temp_stats["VIT"]
		player.stat_int = temp_stats["INT"]
		player.stat_luk = temp_stats["LUK"]
		player.stat_agi = temp_stats["AGI"]
		player.stat_dex = temp_stats["DEX"]
		player.stat_points = temp_points
		Global.stat_points = temp_points
		player.recalculate_stats()
		if Global.has_method("sync_active_to_party"):
			Global.sync_active_to_party(player)
	_update_ui()
	if is_instance_valid(party_tabs):
		party_tabs.refresh()

func _exit_tree():
	if get_node_or_null("/root/Global") and not _switching_section:
		if not Global.menu_inspect_hero.is_empty():
			Global.end_menu_inspect(player)
		Global.menu_preferred_hero = ""

func _close_menu():
	if get_node_or_null("/root/Global"):
		Global.end_menu_inspect(player)
		Global.menu_preferred_hero = ""
	get_tree().paused = false
	queue_free()

func _unhandled_key_input(event):
	if event.is_action_pressed("open_menu") or event.is_action_pressed("ui_cancel"):
		_close_menu()
		get_viewport().set_input_as_handled()
