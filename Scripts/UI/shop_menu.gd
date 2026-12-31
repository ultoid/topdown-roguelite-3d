extends CanvasLayer

const PartyTabs := preload("res://Scripts/UI/party_tab_bar.gd")

@onready var btn_buy = $Panel/TopBar/BtnBuy
@onready var btn_sell = $Panel/TopBar/BtnSell
@onready var btn_cancel = $Panel/TopBar/BtnCancel

@onready var item_vbox = $Panel/HBox/LeftPanel/ScrollContainer/VBoxContainer
@onready var lbl_coins = $Panel/HBox/RightPanel/LblCoins
@onready var lbl_possession = $Panel/HBox/RightPanel/LblPossession

var current_mode = "BUY"
var shop_items: Array[String] = ["potion", "ether"]
var shop_title := "Toko"
var party_tabs: PartyTabs

func setup(items: Array[String]):
	if items.size() > 0:
		shop_items = items
	_update_ui()

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	$Panel/Heading.text = shop_title
	var old_backdrop := get_node_or_null("Backdrop") as Control
	if old_backdrop:
		old_backdrop.hide()
	if get_node_or_null("/root/Global"):
		var p := get_tree().get_first_node_in_group("Player")
		Global.begin_menu_inspect(Global.selected_hero, p)
		party_tabs = PartyTabs.attach(self, Global.get_inspected_hero(), "shop", p, false)
		party_tabs.hero_selected.connect(_on_party_hero_selected)
		party_tabs.close_requested.connect(_close_menu)

		var shop_frame := Panel.new()
		shop_frame.name = "ShopFrame"
		add_child(shop_frame)
		move_child(shop_frame, 1)
		party_tabs.frame_content_panel(shop_frame)

		var content := $Panel as Control
		content.anchor_left = 0.0
		content.anchor_top = 0.0
		content.anchor_right = 1.0
		content.anchor_bottom = 1.0
		content.offset_left = 294.0
		content.offset_top = 80.0
		content.offset_right = -34.0
		content.offset_bottom = -32.0
		content.grow_horizontal = Control.GROW_DIRECTION_BOTH
		content.grow_vertical = Control.GROW_DIRECTION_BOTH
		item_vbox.add_theme_constant_override("separation", 8)
		$Panel/Heading.add_theme_color_override("font_color", Color(0.96, 0.87, 0.64))
		lbl_coins.add_theme_color_override("font_color", Color(0.98, 0.85, 0.38))
		lbl_possession.add_theme_color_override("font_color", Color(0.88, 0.88, 0.90))
		lbl_possession.add_theme_font_size_override("font_size", 15)
	
	btn_buy.pressed.connect(func(): _set_mode("BUY"))
	btn_sell.pressed.connect(func(): _set_mode("SELL"))
	btn_cancel.pressed.connect(_close_menu)
	
	_set_mode("BUY")

func _on_party_hero_selected(hero_id: String) -> void:
	if get_node_or_null("/root/Global"):
		var p := get_tree().get_first_node_in_group("Player")
		Global.begin_menu_inspect(hero_id, p)
	_update_ui()
	if is_instance_valid(party_tabs):
		party_tabs.refresh()

func _set_mode(mode: String):
	current_mode = mode
	_style_mode_button(btn_buy, mode == "BUY")
	_style_mode_button(btn_sell, mode == "SELL")
	_update_ui()

func _style_mode_button(btn: Button, active: bool) -> void:
	if not is_instance_valid(btn):
		return
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.28, 0.21, 0.10, 0.98) if active else Color(0.10, 0.11, 0.14, 0.92)
	st.border_color = Color(0.96, 0.82, 0.44, 1.0) if active else Color(0.45, 0.42, 0.36, 0.75)
	st.set_border_width_all(2 if active else 1)
	st.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)
	btn.add_theme_stylebox_override("pressed", st)
	btn.add_theme_stylebox_override("focus", st)
	btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80) if active else Color(0.76, 0.76, 0.80))

func _update_ui():
	# Bersihkan list
	for child in item_vbox.get_children():
		item_vbox.remove_child(child)
		child.queue_free()
		
	if not get_node_or_null("/root/ItemDB"): return
	
	for item_id in shop_items:
		var item_data = ItemDB.get_item(item_id)
		if item_data.is_empty(): continue
		
		var btn = Button.new()
		var price = item_data.get("price", 0)
		var sell_price = int(price / 2)
		var item_name = item_data.get("name", "Unknown")
		
		if current_mode == "BUY":
			btn.text = "%s - %d Koin" % [item_name, price]
			if get_node_or_null("/root/Global") and Global.coins < price:
				btn.disabled = true
			btn.pressed.connect(func(id=item_id): _on_item_pressed(id))
		elif current_mode == "SELL":
			btn.text = "Jual %s - %d Koin" % [item_name, sell_price]
			if get_node_or_null("/root/Global") and Global.inventory.get(item_id, 0) <= 0:
				btn.disabled = true
			btn.pressed.connect(func(id=item_id): _on_item_pressed(id))
			
		var tex = ItemDB.get_item_icon(item_id)
		if tex:
			btn.icon = tex
			btn.expand_icon = true
			# Assuming a horizontal layout in the shop list
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			
		var rarity_color = Color(0.55, 0.58, 0.65, 0.9)
		if item_data.has("rarity"):
			rarity_color = ItemDB.get_rarity_color(item_data["rarity"])
		
		var normal_style := StyleBoxFlat.new()
		normal_style.bg_color = Color(0.11, 0.13, 0.17, 0.95)
		normal_style.border_color = rarity_color
		normal_style.border_width_left = 4
		normal_style.border_width_top = 1
		normal_style.border_width_right = 1
		normal_style.border_width_bottom = 1
		normal_style.set_corner_radius_all(5)
		normal_style.content_margin_left = 10
		normal_style.content_margin_right = 10

		var hover_style := normal_style.duplicate() as StyleBoxFlat
		hover_style.bg_color = Color(0.18, 0.20, 0.26, 0.98)
		hover_style.border_color = rarity_color.lightened(0.25)

		var disabled_style := normal_style.duplicate() as StyleBoxFlat
		disabled_style.bg_color = Color(0.08, 0.09, 0.11, 0.82)
		disabled_style.border_color = Color(0.32, 0.33, 0.36, 0.6)

		btn.add_theme_stylebox_override("normal", normal_style)
		btn.add_theme_stylebox_override("hover", hover_style)
		btn.add_theme_stylebox_override("focus", hover_style)
		btn.add_theme_stylebox_override("pressed", hover_style)
		btn.add_theme_stylebox_override("disabled", disabled_style)
		btn.add_theme_color_override("font_color", Color(0.95, 0.94, 0.90))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.86))
		btn.add_theme_color_override("font_disabled_color", Color(0.56, 0.57, 0.60))
		btn.add_theme_font_size_override("font_size", 16)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size.y = 46.0
			
		item_vbox.add_child(btn)
	
	if get_node_or_null("/root/Global"):
		$Panel/Heading.text = shop_title
		lbl_coins.text = "Koin Party: %d G" % Global.coins
		if is_instance_valid(party_tabs):
			party_tabs.refresh()
		var possession_texts = []
		for item_id in shop_items:
			var item_data = ItemDB.get_item(item_id)
			if item_data.is_empty(): continue
			var item_name = item_data.get("name", item_id)
			var count = Global.inventory.get(item_id, 0)
			possession_texts.append("• %s: %d" % [item_name, count])
			
		lbl_possession.text = "Isi Tas Party:\n%s" % "\n".join(possession_texts)

func _on_item_pressed(item_id: String):
	if not get_node_or_null("/root/Global") or not get_node_or_null("/root/ItemDB"): return
	
	var item_data = ItemDB.get_item(item_id)
	if item_id not in shop_items or item_data.is_empty(): return
	var price = item_data.get("price", 0)
	if price <= 0: return
	var sell_price = int(price / 2)
	
	if current_mode == "BUY":
		if Global.coins >= price:
			Global.coins -= price
			Global.inventory[item_id] = Global.inventory.get(item_id, 0) + 1
			_sync_player_coins()
	elif current_mode == "SELL":
		if Global.inventory.get(item_id, 0) > 0:
			var remaining: int = Global.inventory[item_id] - 1
			if remaining > 0:
				Global.inventory[item_id] = remaining
			else:
				Global.inventory.erase(item_id)
			Global.coins += sell_price
			_sync_player_coins()
			
	_update_ui()

func _sync_player_coins():
	var players = get_tree().get_nodes_in_group("Player")
	if players.size() > 0:
		players[0].coins = Global.coins
		players[0].emit_signal("coin_changed", Global.coins)

func _exit_tree():
	if get_node_or_null("/root/Global") and not Global.menu_inspect_hero.is_empty():
		var p := get_tree().get_first_node_in_group("Player")
		Global.end_menu_inspect(p)

func _close_menu():
	if get_node_or_null("/root/Global"):
		var p := get_tree().get_first_node_in_group("Player")
		Global.end_menu_inspect(p)
	get_tree().paused = false
	queue_free()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_menu()
