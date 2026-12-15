@tool
extends EditorPlugin

const ITEM_SCENE = "res://Scenes/item_db.tscn"
const SKILL_SCENE = "res://Scenes/skill_db.tscn"
const SYSTEM_DATA = "res://Data/game_database.tres"
const CATEGORIES = ["Class", "Skill", "Item", "Weapon", "Armor", "States", "System", "Type", "Terms"]
var dock: VBoxContainer
var category_index: int = 0
var category_buttons: Array[Button] = []
var entries: ItemList
var id_input: LineEdit
var status: Label
var system_data: Resource

func _enter_tree():
	dock = VBoxContainer.new()
	dock.name = "Database"
	var heading = Label.new()
	heading.text = "DATABASE"
	dock.add_child(heading)
	for i in range(CATEGORIES.size()):
		var button = Button.new()
		button.text = CATEGORIES[i]
		button.toggle_mode = true
		button.pressed.connect(_select_category.bind(i))
		dock.add_child(button)
		category_buttons.append(button)
	entries = ItemList.new()
	entries.custom_minimum_size = Vector2(230, 180)
	entries.size_flags_vertical = Control.SIZE_EXPAND_FILL
	entries.item_selected.connect(_select_entry)
	dock.add_child(entries)
	id_input = LineEdit.new()
	id_input.placeholder_text = "ID baru: huruf_kecil"
	dock.add_child(id_input)
	var actions = HBoxContainer.new()
	dock.add_child(actions)
	for info in [["Buka", _open_database], ["Tambah", _add_entry], ["Simpan", _save_database]]:
		var button = Button.new()
		button.text = info[0]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(info[1])
		actions.add_child(button)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.text = "Pilih kategori, lalu Buka. Edit melalui Inspector."
	dock.add_child(status)
	add_control_to_dock(DOCK_SLOT_LEFT_UL, dock)
	scene_changed.connect(_scene_changed)
	_select_category(0)

func _exit_tree():
	remove_control_from_docks(dock)
	dock.queue_free()

func _select_category(index: int):
	category_index = index
	for i in range(category_buttons.size()):
		category_buttons[i].button_pressed = i == index
	entries.clear()
	id_input.editable = index in [0, 1, 2, 3, 4, 5]
	status.text = "Pilih Buka untuk menampilkan " + CATEGORIES[index] + "."

func _is_scene_category() -> bool:
	return category_index in [1, 2, 3, 4]

func _scene_path() -> String:
	return SKILL_SCENE if category_index == 1 else ITEM_SCENE

func _open_database():
	if _is_scene_category():
		EditorInterface.open_scene_from_path(_scene_path())
		call_deferred("_refresh")
		return
	system_data = load(SYSTEM_DATA)
	if system_data:
		_refresh()
		EditorInterface.inspect_object(system_data)
		status.text = "Edit grup " + CATEGORIES[category_index] + " di Inspector. Klik Simpan."

func _scene_changed(_scene: Node):
	if is_instance_valid(dock) and _is_scene_category(): call_deferred("_refresh")

func _database_root() -> Node:
	if not _is_scene_category(): return null
	var scene = EditorInterface.get_edited_scene_root()
	if not scene or scene.scene_file_path != _scene_path(): return null
	return scene

func _refresh():
	entries.clear()
	if _is_scene_category():
		var scene = _database_root()
		if scene: _collect(scene)
	else:
		if not system_data: return
		var data = {}
		match category_index:
			0: data = system_data.class_base_stats
			5: data = system_data.states
			6: data = system_data.system_settings
			7: data = system_data.types
			8: data = system_data.terms
		for key in data:
			entries.add_item(str(key))
			entries.set_item_metadata(entries.item_count - 1, key)

func _collect(parent: Node):
	for child in parent.get_children():
		var script = child.get_script()
		if script and script.resource_path in ["res://Scripts/System/item_data.gd", "res://Scripts/Skills/skill_data.gd"]:
			var include = category_index == 1
			if category_index in [2, 3, 4]:
				var is_equipment = child.get("type") == "equipment"
				var is_weapon = child.get("weapon_type") not in ["", "None"] or child.get("equipment_slot") in ["main_weapon", "secondary_weapon"]
				include = (category_index == 2 and not is_equipment) or (category_index == 3 and is_equipment and is_weapon) or (category_index == 4 and is_equipment and not is_weapon)
			if include:
				entries.add_item(str(child.name))
				entries.set_item_metadata(entries.item_count - 1, _database_root().get_path_to(child))
		else:
			_collect(child)

func _select_entry(index: int):
	if not _is_scene_category():
		if system_data: EditorInterface.inspect_object(system_data)
		return
	var scene = _database_root()
	if not scene: return
	var node = scene.get_node_or_null(entries.get_item_metadata(index))
	if node:
		EditorInterface.get_selection().clear()
		EditorInterface.get_selection().add_node(node)
		EditorInterface.edit_node(node)

func _add_entry():
	if category_index in [6, 7, 8]:
		status.text = "Edit data kategori ini di Inspector."
		return
	var id = id_input.text.strip_edges().to_lower()
	var regex = RegEx.new()
	regex.compile("^[a-z][a-z0-9_]*$")
	if not regex.search(id):
		status.text = "ID harus dimulai huruf kecil dan berisi huruf, angka, atau garis bawah."
		return
	if not _is_scene_category():
		if not system_data:
			status.text = "Buka database terlebih dahulu."
			return
		var data: Dictionary = system_data.class_base_stats if category_index == 0 else system_data.states
		if data.has(id):
			status.text = "ID sudah ada."
			return
		data[id] = {"str": 5, "agi": 5, "vit": 5, "int": 5, "dex": 5, "luk": 5} if category_index == 0 else {"name": id.capitalize(), "restriction": "none", "duration_seconds": 0.0, "traits": [], "note": ""}
		if category_index == 0:
			system_data.class_settings[id] = {"name": id.capitalize(), "exp_curve": [30, 20, 30, 30], "parameter_curves": {}, "learnable_skills": [], "traits": [], "note": ""}
		id_input.clear()
		_refresh()
		EditorInterface.inspect_object(system_data)
		status.text = "Data ditambahkan. Edit di Inspector dan klik Simpan."
		return
	var scene = _database_root()
	if not scene:
		status.text = "Buka database terlebih dahulu."
		return
	if scene.find_child(id, true, false):
		status.text = "ID sudah ada."
		return
	var node = Sprite2D.new()
	node.name = id
	node.set_script(load("res://Scripts/Skills/skill_data.gd" if category_index == 1 else "res://Scripts/System/item_data.gd"))
	if category_index in [3, 4]:
		node.set("type", "equipment")
		node.set("equipment_slot", "main_weapon" if category_index == 3 else "armor")
	if category_index == 3: node.set("weapon_type", "sword")
	var undo = get_undo_redo()
	undo.create_action("Tambah data " + id)
	undo.add_do_method(scene, "add_child", node)
	undo.add_do_property(node, "owner", scene)
	undo.add_do_reference(node)
	undo.add_undo_method(scene, "remove_child", node)
	undo.commit_action()
	id_input.clear()
	_refresh()
	EditorInterface.edit_node(node)
	status.text = "Isi data di Inspector, lalu klik Simpan."

func _save_database():
	if _is_scene_category():
		if not _database_root():
			status.text = "Buka database terlebih dahulu."
			return
		var result = EditorInterface.save_scene()
		status.text = "Database tersimpan." if result == OK else "Gagal menyimpan: " + str(result)
	elif system_data:
		var result = ResourceSaver.save(system_data, SYSTEM_DATA)
		status.text = "Database tersimpan." if result == OK else "Gagal menyimpan: " + str(result)
	else:
		status.text = "Buka database terlebih dahulu."
