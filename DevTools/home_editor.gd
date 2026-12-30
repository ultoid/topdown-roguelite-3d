extends Control

const ASSET_ROOT := "res://Assets/PSX_Modular_Medieval/"
const FOLDERS := ["Building blocks", "Roofs", "Decorations", "Market"]
const CATEGORIES := ["Struktur", "Atap", "Dekorasi", "Pasar"]
const FORMAT_MARKER := "medieval_home_editor"
const ACCENT := Color("#edbd81")

var _catalog_paths: Array[String] = []
var _parts: Array[Dictionary] = []
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []
var _selected := -1
var _placing := false

var _catalog: ItemList
var _search: LineEdit
var _category: OptionButton
var _parts_list: ItemList
var _add_button: Button
var _swap_button: Button
var _part_buttons: Array[Button] = []
var _undo_button: Button
var _redo_button: Button
var _placement_button: Button
var _fields: Array[SpinBox] = []
var _snap: OptionButton
var _status: Label
var _dialog: FileDialog

var _stage: Node3D
var _selection_outline: MeshInstance3D
var _view: SubViewportContainer
var _camera: Camera3D
var _focus := Vector3(2, 1.6, -2)
var _yaw := 0.72
var _pitch := 0.48
var _zoom := 12.0


func _ready() -> void:
	get_window().title = "Home Editor"
	_build_interface()
	_build_view()
	_index_assets()
	_load_starter()
	_undo_stack.clear()
	_sync_controls()


func _build_interface() -> void:
	theme = _make_theme()
	# Draw the tool over the project's gameplay HUD.
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var background := ColorRect.new()
	background.color = Color("#10161b")
	layer.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.theme = theme
	layer.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 8)
	layout.add_child(toolbar)
	var title := _label(toolbar, "Home Editor", 26, ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(toolbar, "Kosongkan", _clear_build)
	_button(toolbar, "Contoh 4×4", _load_starter)
	_undo_button = _button(toolbar, "Undo", _undo)
	_redo_button = _button(toolbar, "Redo", _redo)
	_button(toolbar, "Buka…", _show_dialog.bind(false))
	var save := _button(toolbar, "Simpan .tscn…", _show_dialog.bind(true))
	save.add_theme_color_override("font_color", ACCENT)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 12)
	layout.add_child(columns)

	var library := _sidebar(columns, 246)
	_label(library, "Katalog modul", 19)
	_category = OptionButton.new()
	_category.add_item("Semua kategori")
	for label in CATEGORIES:
		_category.add_item(label)
	library.add_child(_category)
	_category.item_selected.connect(func(_index: int) -> void: _filter_catalog())
	_search = LineEdit.new()
	_search.placeholder_text = "Cari nama modul…"
	_search.clear_button_enabled = true
	library.add_child(_search)
	_search.text_changed.connect(func(_query: String) -> void: _filter_catalog())
	_catalog = ItemList.new()
	_catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	library.add_child(_catalog)
	_catalog.item_selected.connect(func(_index: int) -> void: _sync_controls())
	_catalog.item_activated.connect(func(_index: int) -> void: _add_from_catalog())
	_add_button = _button(library, "Tambah modul", _add_from_catalog)
	_swap_button = _button(library, "Ganti modul terpilih", _swap_from_catalog)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(center)
	_view = SubViewportContainer.new()
	_view.stretch = true
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(_view)
	_view.gui_input.connect(_viewport_input)
	var view_controls := HBoxContainer.new()
	center.add_child(view_controls)
	_placement_button = _button(view_controls, "Tempatkan di grid", _toggle_placement)
	_button(view_controls, "Reset kamera", _reset_camera)
	var instructions := _label(center, "Klik pilih  ·  Drag kanan orbit  ·  Drag tengah geser  ·  Scroll zoom", 13, Color("#a9b9c0"))
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var inspector := _sidebar(columns, 244)
	_label(inspector, "Susunan bangunan", 19)
	_parts_list = ItemList.new()
	_parts_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector.add_child(_parts_list)
	_parts_list.item_selected.connect(_select)

	_label(inspector, "Transform lokal", 16)
	var grid := GridContainer.new()
	grid.columns = 2
	inspector.add_child(grid)
	for field_name in ["Posisi X", "Posisi Y", "Posisi Z", "Rotasi Y °"]:
		_label(grid, field_name, 14)
		var field := SpinBox.new()
		field.min_value = -10000
		field.max_value = 10000
		field.step = 0.01
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.value_changed.connect(_change_transform)
		grid.add_child(field)
		_fields.append(field)
	_label(grid, "Snap grid", 14)
	_snap = OptionButton.new()
	for option in ["1 unit", "0.5 unit", "0.25 unit", "Nonaktif"]:
		_snap.add_item(option)
	grid.add_child(_snap)
	_part_buttons.append(_button(inspector, "Putar +90°", _rotate_selected))
	_part_buttons.append(_button(inspector, "Duplikat", _duplicate_selected))
	_part_buttons.append(_button(inspector, "Hapus modul", _delete_selected))

	_status = _label(layout, "", 14, Color("#b8c7ce"))
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_dialog = FileDialog.new()
	_dialog.theme = theme
	_dialog.access = FileDialog.ACCESS_RESOURCES
	_dialog.filters = PackedStringArray(["*.tscn ; Scene Godot"])
	add_child(_dialog)
	_dialog.file_selected.connect(_handle_file)


func _make_theme() -> Theme:
	var result := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Inter", "Noto Sans", "DejaVu Sans"])
	result.default_font = font
	result.default_font_size = 15
	result.set_stylebox("panel", "PanelContainer", _surface(Color("#192229"), Color("#34414a")))
	result.set_stylebox("panel", "ItemList", _surface(Color("#10181e"), Color("#34414a")))
	result.set_stylebox("selected", "ItemList", _surface(Color("#65472e")))
	result.set_stylebox("selected_focus", "ItemList", _surface(Color("#795637")))
	result.set_stylebox("normal", "LineEdit", _surface(Color("#10181e"), Color("#43525a"), 7))
	for kind in ["Button", "OptionButton"]:
		result.set_stylebox("normal", kind, _surface(Color("#26343d"), Color("#43525a"), 7))
		result.set_stylebox("hover", kind, _surface(Color("#394955"), ACCENT, 7))
		result.set_stylebox("pressed", kind, _surface(Color("#61452e"), ACCENT, 7))
		result.set_stylebox("disabled", kind, _surface(Color("#202930"), Color("#34414a"), 7))
	return result


func _surface(fill: Color, border := Color.TRANSPARENT, padding := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style


func _sidebar(parent: Control, width: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	parent.add_child(panel)
	var margin := MarginContainer.new()
	panel.add_child(margin)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 11)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	return column


func _label(parent: Control, caption: String, font_size: int, color := Color("#e7edf0")) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 32
	parent.add_child(button)
	button.pressed.connect(action)
	return button


func _build_view() -> void:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	_view.add_child(viewport)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("#273842")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#d2deed")
	environment.environment.ambient_light_energy = 0.65
	viewport.add_child(environment)

	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-56, -32, 0)
	sunlight.light_color = Color("#ffe5c4")
	sunlight.light_energy = 1.15
	sunlight.shadow_enabled = true
	viewport.add_child(sunlight)

	var grid_mesh := ImmediateMesh.new()
	grid_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _flat_material(Color("#415762")))
	for coordinate in range(-32, 33):
		grid_mesh.surface_add_vertex(Vector3(coordinate, -0.02, -32))
		grid_mesh.surface_add_vertex(Vector3(coordinate, -0.02, 32))
		grid_mesh.surface_add_vertex(Vector3(-32, -0.02, coordinate))
		grid_mesh.surface_add_vertex(Vector3(32, -0.02, coordinate))
	grid_mesh.surface_end()
	var grid := MeshInstance3D.new()
	grid.mesh = grid_mesh
	viewport.add_child(grid)

	_stage = Node3D.new()
	viewport.add_child(_stage)
	_selection_outline = MeshInstance3D.new()
	_selection_outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	viewport.add_child(_selection_outline)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	viewport.add_child(_camera)
	_camera.make_current()
	_update_camera()


func _flat_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


func _index_assets() -> void:
	for folder in FOLDERS:
		for file in ResourceLoader.list_directory(ASSET_ROOT + folder):
			if file.get_extension().to_lower() == "glb":
				_catalog_paths.append(folder + "/" + file)
	_catalog_paths.sort()
	_filter_catalog()


func _filter_catalog() -> void:
	var previous := _catalog_choice()
	_catalog.clear()
	var query := _search.text.strip_edges().to_lower().replace("_", " ")
	var folder := _category.selected - 1
	for path in _catalog_paths:
		var label := _display_name(path)
		if folder >= 0 and path.get_base_dir() != FOLDERS[folder]:
			continue
		if not query.is_empty() and not label.to_lower().contains(query):
			continue
		var index := _catalog.add_item(label)
		_catalog.set_item_metadata(index, path)
		_catalog.set_item_tooltip(index, path)
		if path == previous:
			_catalog.select(index)
	_sync_controls()


func _display_name(path: String) -> String:
	return path.get_file().get_basename().replace("_", " ")


func _catalog_choice() -> String:
	var selected_items := _catalog.get_selected_items()
	if selected_items.is_empty():
		return ""
	return _catalog.get_item_metadata(selected_items[0])


func _part(path: String, position: Vector3, yaw := 0.0) -> Dictionary:
	return {"path": path, "position": position, "yaw": yaw}


func _add_from_catalog() -> void:
	var path := _catalog_choice()
	if path.is_empty():
		return
	var position := Vector3.ZERO
	if _selected >= 0:
		position = _parts[_selected].position
	if path.get_base_dir() == "Roofs" and position.y == 0.0:
		position.y = 3.0
	var parts := _parts.duplicate()
	parts.append(_part(path, position))
	if _commit_layout(parts, parts.size() - 1):
		_status.text = "Ditambahkan · " + _display_name(path)


func _swap_from_catalog() -> void:
	var path := _catalog_choice()
	if path.is_empty() or _selected < 0 or path == _parts[_selected].path:
		return
	var parts := _parts.duplicate(true)
	parts[_selected].path = path
	if _commit_layout(parts, _selected):
		_status.text = "Diganti · " + _display_name(path)


func _duplicate_selected() -> void:
	if _selected < 0:
		return
	var parts := _parts.duplicate()
	var copy: Dictionary = _parts[_selected].duplicate()
	copy.position += Vector3.RIGHT
	parts.append(copy)
	_commit_layout(parts, parts.size() - 1)


func _delete_selected() -> void:
	if _selected < 0:
		return
	var parts := _parts.duplicate()
	parts.remove_at(_selected)
	_commit_layout(parts, mini(_selected, parts.size() - 1))


func _clear_build() -> void:
	if not _parts.is_empty() and _commit_layout([], -1):
		_status.text = "Susunan dikosongkan. Gunakan Undo untuk memulihkan."


func _load_starter() -> void:
	var parts: Array[Dictionary] = [
		_part("Building blocks/wooden_floor_4x4.glb", Vector3.ZERO),
		_part("Building blocks/plaster_wall.glb", Vector3.ZERO),
		_part("Roofs/roof_blue_square.glb", Vector3(0, 3, 0)),
		_part("Decorations/door_wood.glb", Vector3(2, 0, 0.15)),
	]
	if _commit_layout(parts, -1):
		_reset_camera()
		_status.text = "Contoh 4×4 · Pilih modul pada viewport atau daftar susunan."


func _snapshot() -> Dictionary:
	return {"parts": _parts.duplicate(true), "selection": _selected}


func _record_change(previous: Dictionary) -> void:
	_undo_stack.append(previous)
	if _undo_stack.size() > 80:
		_undo_stack.pop_front()
	_redo_stack.clear()
	_sync_controls()


func _commit_layout(parts: Array[Dictionary], selection: int) -> bool:
	var previous := _snapshot()
	if not _apply_layout(parts, selection):
		return false
	_record_change(previous)
	return true


func _undo() -> void:
	_travel_history(_undo_stack, _redo_stack)


func _redo() -> void:
	_travel_history(_redo_stack, _undo_stack)


func _travel_history(source: Array[Dictionary], destination: Array[Dictionary]) -> void:
	if source.is_empty():
		return
	var previous := _snapshot()
	var target: Dictionary = source.back()
	if _apply_layout(target.parts, target.selection):
		source.pop_back()
		destination.append(previous)
		_sync_controls()
		_status.text = "Susunan diperbarui."


func _apply_layout(parts: Array[Dictionary], selection: int) -> bool:
	var next_stage := Node3D.new()
	if not _populate(next_stage, parts):
		next_stage.free()
		return false
	var viewport := _stage.get_parent()
	viewport.remove_child(_stage)
	viewport.add_child(next_stage)
	_stage.queue_free()
	_stage = next_stage
	_parts = parts
	_parts_list.clear()
	for part in parts:
		var row := _parts_list.add_item(_display_name(part.path))
		_parts_list.set_item_tooltip(row, part.path)
	_select(selection)
	return true


func _populate(parent: Node3D, parts: Array[Dictionary]) -> bool:
	for part in parts:
		var resource := load(ASSET_ROOT + part.path) as PackedScene
		if resource == null or not resource.can_instantiate():
			_status.text = "Modul gagal dibuka · " + part.path
			return false
		var module := resource.instantiate()
		if not module is Node3D:
			module.free()
			_status.text = "Modul bukan Node3D · " + part.path
			return false
		var pivot := Node3D.new()
		pivot.name = String(part.path).get_file().get_basename()
		parent.add_child(pivot, true)
		pivot.owner = parent
		pivot.position = part.position
		pivot.rotation_degrees.y = part.yaw
		pivot.set_meta("module_path", part.path)
		pivot.add_child(module)
		module.owner = parent
	return true


func _select(index: int) -> void:
	_selected = index if index >= 0 and index < _parts.size() else -1
	_placing = false
	_parts_list.deselect_all()
	if _selected >= 0:
		_parts_list.select(_selected)
		_parts_list.ensure_current_is_visible()
	_sync_controls()
	_draw_selection()


func _sync_controls() -> void:
	var has_part := _selected >= 0
	var has_catalog := not _catalog_choice().is_empty()
	_add_button.disabled = not has_catalog
	_swap_button.disabled = not (has_part and has_catalog)
	_undo_button.disabled = _undo_stack.is_empty()
	_redo_button.disabled = _redo_stack.is_empty()
	_placement_button.disabled = not has_part
	_placement_button.text = "Batal tempatkan" if _placing else "Tempatkan di grid"
	_view.mouse_default_cursor_shape = Control.CURSOR_CROSS if _placing else Control.CURSOR_ARROW
	for field in _fields:
		field.editable = has_part
	for button in _part_buttons:
		button.disabled = not has_part
	var position: Vector3 = _parts[_selected].position if has_part else Vector3.ZERO
	for axis in 3:
		_fields[axis].set_value_no_signal(position[axis])
	_fields[3].set_value_no_signal(_parts[_selected].yaw if has_part else 0.0)


func _change_transform(_value: float) -> void:
	if _selected < 0:
		return
	var position := Vector3(_fields[0].value, _fields[1].value, _fields[2].value)
	_transform_selected(position, _fields[3].value)


func _rotate_selected() -> void:
	if _selected >= 0:
		_transform_selected(_parts[_selected].position, fposmod(_parts[_selected].yaw + 90.0, 360.0))


func _transform_selected(position: Vector3, yaw: float) -> void:
	var part := _parts[_selected]
	if part.position == position and part.yaw == yaw:
		return
	var previous := _snapshot()
	part.position = position
	part.yaw = yaw
	var node := _stage.get_child(_selected) as Node3D
	node.position = position
	node.rotation_degrees.y = yaw
	_record_change(previous)
	_draw_selection()


func _draw_selection() -> void:
	_selection_outline.hide()
	if _selected < 0:
		return
	var bounds := AABB()
	var has_bounds := false
	for child in _stage.get_child(_selected).find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var transformed := mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(transformed) if has_bounds else transformed
		has_bounds = true
	if not has_bounds:
		return
	bounds = bounds.grow(0.025)
	var outline := ImmediateMesh.new()
	outline.surface_begin(Mesh.PRIMITIVE_LINES, _flat_material(ACCENT))
	for endpoint in 8:
		for axis in [1, 2, 4]:
			if (endpoint & axis) == 0:
				outline.surface_add_vertex(bounds.get_endpoint(endpoint))
				outline.surface_add_vertex(bounds.get_endpoint(endpoint | axis))
	outline.surface_end()
	_selection_outline.mesh = outline
	_selection_outline.show()


func _update_camera() -> void:
	var forward := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	_camera.position = _focus + forward * 40.0
	_camera.look_at(_focus)
	_camera.size = _zoom


func _reset_camera() -> void:
	_focus = Vector3(2, 1.6, -2)
	_yaw = 0.72
	_pitch = 0.48
	_zoom = 12.0
	_update_camera()


func _toggle_placement() -> void:
	_placing = not _placing
	_status.text = "Klik grid untuk memindahkan modul pada tinggi Y sekarang." if _placing else "Penempatan dibatalkan."
	_sync_controls()


func _viewport_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_yaw -= event.relative.x * 0.008
			_pitch = clampf(_pitch + event.relative.y * 0.008, 0.08, 1.5)
			_update_camera()
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			var basis := _camera.global_basis
			var delta: Vector2 = event.relative * _zoom / maxf(_view.size.y, 1)
			_focus += -basis.x * delta.x + basis.y * delta.y
			_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				_zoom = clampf(_zoom * (0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 2.0, 80.0)
				_update_camera()
			MOUSE_BUTTON_LEFT:
				var origin := _camera.project_ray_origin(event.position)
				var direction := _camera.project_ray_normal(event.position)
				if _placing:
					_place_selected(origin, direction)
				else:
					_select(_pick_part(origin, direction))


func _place_selected(origin: Vector3, direction: Vector3) -> void:
	var part := _parts[_selected]
	var target: Variant = Plane(Vector3.UP, part.position.y).intersects_ray(origin, direction)
	if target == null:
		return
	var position: Vector3 = target
	var steps := [1.0, 0.5, 0.25, 0.0]
	var step: float = steps[_snap.selected]
	position.x = snappedf(position.x, step)
	position.z = snappedf(position.z, step)
	_placing = false
	_transform_selected(position, part.yaw)
	_sync_controls()
	_status.text = "Posisi modul diperbarui."


func _pick_part(origin: Vector3, direction: Vector3) -> int:
	var closest := INF
	var hit_index := -1
	for index in _stage.get_child_count():
		for child in _stage.get_child(index).find_children("*", "MeshInstance3D", true, false):
			var mesh := child as MeshInstance3D
			if mesh.mesh == null:
				continue
			var inverse := mesh.global_transform.affine_inverse()
			var start := inverse * origin
			var ray := inverse.basis * direction
			if not mesh.get_aabb().grow(0.001).intersects_ray(start, ray):
				continue
			var faces := mesh.mesh.get_faces()
			for triangle in range(0, faces.size(), 3):
				var point: Variant = Geometry3D.ray_intersects_triangle(start, ray, faces[triangle], faces[triangle + 1], faces[triangle + 2])
				if point != null:
					var distance := origin.distance_squared_to(mesh.global_transform * point)
					if distance < closest:
						closest = distance
						hit_index = index
	return hit_index


func _show_dialog(saving: bool) -> void:
	if saving and _parts.is_empty():
		_status.text = "Tambahkan modul sebelum menyimpan."
		return
	_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	_dialog.title = "Simpan bangunan" if saving else "Buka bangunan"
	_dialog.current_dir = "res://Scenes/Maps/SmallTown/Components/Buildings"
	_dialog.current_file = "rumah_medieval.tscn" if saving else ""
	_dialog.popup_centered_ratio(0.66)


func _handle_file(path: String) -> void:
	if _dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		_save_build(path)
	else:
		_open_build(path)


func _save_build(path: String) -> Error:
	var building := Node3D.new()
	building.name = path.get_file().get_basename().validate_node_name()
	building.set_meta(FORMAT_MARKER, 1)
	if not _populate(building, _parts):
		building.free()
		return ERR_CANT_CREATE
	var packed := PackedScene.new()
	var error := packed.pack(building)
	building.free()
	if error == OK:
		error = ResourceSaver.save(packed, path)
	_status.text = "Tersimpan · " + path if error == OK else "Gagal menyimpan · " + error_string(error)
	return error


func _open_build(path: String) -> bool:
	var packed := ResourceLoader.load(path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		_status.text = "Scene gagal dibaca."
		return false
	var state := packed.get_state()
	var recognized := false
	if state.get_node_count() == 0:
		_status.text = "Scene kosong."
		return false
	for property in state.get_node_property_count(0):
		if state.get_node_property_name(0, property) == "metadata/" + FORMAT_MARKER:
			recognized = state.get_node_property_value(0, property) == 1
	if not recognized:
		_status.text = "Pilih scene yang disimpan dari Home Editor."
		return false
	var parts: Array[Dictionary] = []
	for index in range(1, state.get_node_count()):
		if state.get_node_path(index, true) != NodePath("."):
			continue
		var module_path := ""
		var position := Vector3.ZERO
		var yaw := 0.0
		for property in state.get_node_property_count(index):
			var value: Variant = state.get_node_property_value(index, property)
			match state.get_node_property_name(index, property):
				"metadata/module_path":
					module_path = value
				"transform":
					position = value.origin
					yaw = rad_to_deg(value.basis.get_euler().y)
		if not _catalog_paths.has(module_path):
			_status.text = "Modul hilang atau tidak dikenal · " + module_path
			return false
		parts.append(_part(module_path, position, yaw))
	if not _commit_layout(parts, -1):
		return false
	_status.text = "Dibuka · " + path
	return true
