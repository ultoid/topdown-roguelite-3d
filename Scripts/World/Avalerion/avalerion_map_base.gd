@tool
extends Node3D
class_name AvalerionMapBase

const Follower := preload("res://Scripts/Player/companion_follower.gd")
const Greybox := preload("res://Scripts/World/Avalerion/avalerion_greybox_materials.gd")
const MapTransfer := preload("res://Scripts/World/map_transfer.gd")

@export var map_id: String = ""
@export var map_title: String = "Avalerion Greybox"
@export var default_spawn_id: String = ""
@export var grid_size: Vector2i = Vector2i(64, 64)
@export var cell_size: float = 1.5
@export var attach_companion: bool = false

var _debug_layer: CanvasLayer = null
var _debug_panel: PanelContainer = null
var _debug_label: Label = null
var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _toast_timer: float = 0.0
var _player_ref: CharacterBody3D = null
var _is_transitioning: bool = false


func _ready() -> void:
	_clear_generated_nodes()
	_enhance_environment()
	_build_greybox()
	_build_perimeter_bounds()

	if Engine.is_editor_hint():
		return

	_setup_player_spawn()
	_setup_debug_hud()
	_play_fade_in()

	if attach_companion and _player_ref:
		Follower.attach_to_scene(self, _player_ref)


func _enhance_environment() -> void:
	var world_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if not world_env or not world_env.environment:
		return
	var env := world_env.environment
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.86
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.26
	env.glow_strength = 0.75
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.25
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT


func _build_greybox() -> void:
	# Override in each map script to populate Geometry/* and Landmarks.
	pass


func _clear_generated_nodes() -> void:
	for path in ["Geometry/Ground", "Geometry/WaterAndCliffs", "Geometry/Structures", "Landmarks", "Bounds"]:
		var container := get_node_or_null(path)
		if not container:
			continue
		for child in container.get_children():
			if child.owner == null:
				container.remove_child(child)
				child.queue_free()


func _build_perimeter_bounds() -> void:
	var bounds := get_node_or_null("Bounds")
	if not bounds:
		return
	var half_x := float(grid_size.x) * cell_size * 0.5
	var half_z := float(grid_size.y) * cell_size * 0.5
	var wall_h := 16.0
	var wall_t := 2.0

	_add_bound_shape(bounds, "NorthWall", Vector3(0.0, wall_h * 0.5 - 2.0, -half_z - wall_t * 0.5), Vector3(half_x * 2.0 + wall_t * 2.0, wall_h, wall_t))
	_add_bound_shape(bounds, "SouthWall", Vector3(0.0, wall_h * 0.5 - 2.0, half_z + wall_t * 0.5), Vector3(half_x * 2.0 + wall_t * 2.0, wall_h, wall_t))
	_add_bound_shape(bounds, "WestWall", Vector3(-half_x - wall_t * 0.5, wall_h * 0.5 - 2.0, 0.0), Vector3(wall_t, wall_h, half_z * 2.0 + wall_t * 2.0))
	_add_bound_shape(bounds, "EastWall", Vector3(half_x + wall_t * 0.5, wall_h * 0.5 - 2.0, 0.0), Vector3(wall_t, wall_h, half_z * 2.0 + wall_t * 2.0))


func _add_bound_shape(bounds: Node, shape_name: String, pos: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	shape.name = shape_name
	shape.position = pos
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	bounds.add_child(shape)


func _setup_player_spawn() -> void:
	_player_ref = get_node_or_null("Player") as CharacterBody3D
	if not _player_ref:
		return

	var global_node := get_node_or_null("/root/Global")
	var requested_spawn := ""
	if global_node and "pending_spawn_id" in global_node:
		requested_spawn = str(global_node.pending_spawn_id)
		global_node.pending_spawn_id = ""

	var spawn_marker := _resolve_spawn_marker(requested_spawn)
	if spawn_marker:
		_player_ref.global_position = spawn_marker.global_position
		var forward := -spawn_marker.global_transform.basis.z
		forward.y = 0.0
		if forward.length_squared() > 0.001 and "last_direction" in _player_ref:
			_player_ref.last_direction = forward.normalized()
		var visual := _player_ref.get_node_or_null("visual_player") as Node3D
		if visual:
			visual.rotation.y = spawn_marker.rotation.y + PI

	var cam := _player_ref.get_node_or_null("Camera3D") as Camera3D
	if cam:
		cam.current = true
		var cam_offset: Vector3 = _player_ref.get("_cam_offset")
		if cam_offset != Vector3.ZERO:
			cam.global_position = _player_ref.global_position + cam_offset


func _resolve_spawn_marker(requested_id: String) -> Marker3D:
	var spawns := get_node_or_null("Spawns")
	if not spawns:
		return null
	if not requested_id.is_empty():
		var direct := spawns.get_node_or_null(requested_id) as Marker3D
		if direct:
			return direct
	if not default_spawn_id.is_empty():
		var fallback := spawns.get_node_or_null(default_spawn_id) as Marker3D
		if fallback:
			return fallback
	for child in spawns.get_children():
		if child is Marker3D:
			return child
	return null


func _setup_debug_hud() -> void:
	_debug_layer = CanvasLayer.new()
	_debug_layer.name = "AvalerionGreyboxHUD"
	_debug_layer.layer = 10
	add_child(_debug_layer)

	_debug_panel = PanelContainer.new()
	_debug_panel.position = Vector2(16, 16)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.12, 0.78)
	style.border_color = Color("#E2C98A")
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	_debug_panel.add_theme_stylebox_override("panel", style)
	_debug_layer.add_child(_debug_panel)

	_debug_label = Label.new()
	_debug_label.add_theme_font_size_override("font_size", 14)
	_debug_label.add_theme_color_override("font_color", Color(0.95, 0.94, 0.88, 1.0))
	_debug_panel.add_child(_debug_label)

	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -260
	_toast_panel.offset_right = 260
	_toast_panel.offset_top = 20
	_toast_panel.offset_bottom = 66
	var toast_style := StyleBoxFlat.new()
	toast_style.bg_color = Color(0.11, 0.09, 0.06, 0.88)
	toast_style.border_color = Color("#FF9800")
	toast_style.set_border_width_all(2)
	toast_style.set_corner_radius_all(6)
	toast_style.set_content_margin_all(10)
	_toast_panel.add_theme_stylebox_override("panel", toast_style)
	_toast_panel.visible = false
	_debug_layer.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 16)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82, 1.0))
	_toast_panel.add_child(_toast_label)


func _play_fade_in() -> void:
	if not _debug_layer:
		return
	var fade := ColorRect.new()
	fade.color = Color(0.03, 0.04, 0.06, 1.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_debug_layer.add_child(fade)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 0.0, 0.22)
	tween.tween_callback(fade.queue_free)


func transition_to_spawn(target_scene: String, target_spawn_id: String, lock_flag: String = "") -> Error:
	var global_node := get_node_or_null("/root/Global")
	if not lock_flag.is_empty() and global_node and global_node.has_method("get_avalerion_flag"):
		if not global_node.get_avalerion_flag(lock_flag):
			return ERR_UNAUTHORIZED
	if not ResourceLoader.exists(target_scene):
		return ERR_FILE_NOT_FOUND
	if _is_transitioning:
		return OK

	_is_transitioning = true
	if is_instance_valid(_debug_layer):
		var fade := ColorRect.new()
		fade.color = Color(0.03, 0.04, 0.06, 0.0)
		fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_debug_layer.add_child(fade)
		var tween := create_tween()
		tween.tween_property(fade, "color:a", 1.0, 0.18)
		tween.tween_callback(func() -> void:
			MapTransfer.go_to_spawn(get_tree(), target_scene, target_spawn_id, lock_flag)
		)
	else:
		MapTransfer.go_to_spawn(get_tree(), target_scene, target_spawn_id, lock_flag)
	return OK


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and is_instance_valid(_toast_panel):
			_toast_panel.visible = false

	if is_instance_valid(_debug_label) and _debug_panel.visible:
		var pos := _player_ref.global_position if is_instance_valid(_player_ref) else Vector3.ZERO
		var cell_x := int(floor(pos.x / cell_size))
		var cell_z := int(floor(pos.z / cell_size))
		var permit := false
		var global_node := get_node_or_null("/root/Global")
		if global_node and global_node.has_method("get_avalerion_flag"):
			permit = global_node.get_avalerion_flag("has_castle_permit")
		_debug_label.text = "%s (%s)\nCell: (%d, %d) | Pos: (%.1f, %.1f, %.1f) m\nIzin Kastil: %s | [F3] HUD · [F4] Toggle Izin · [Q] Stub" % [
			map_title, map_id, cell_x, cell_z, pos.x, pos.y, pos.z,
			"AKTIF" if permit else "NONAKTIF"
		]


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F3 and is_instance_valid(_debug_panel):
			_debug_panel.visible = not _debug_panel.visible
		elif event.keycode == KEY_F4:
			var global_node := get_node_or_null("/root/Global")
			if global_node and global_node.has_method("get_avalerion_flag"):
				var next_val: bool = not global_node.get_avalerion_flag("has_castle_permit")
				global_node.set_avalerion_flag("has_castle_permit", next_val)
				show_toast("Debug Flag has_castle_permit: %s" % ("AKTIF" if next_val else "NONAKTIF"))


func show_toast(message: String, duration: float = 2.6) -> void:
	if not is_instance_valid(_toast_panel) or not is_instance_valid(_toast_label):
		return
	_toast_label.text = message
	_toast_panel.visible = true
	_toast_timer = duration
