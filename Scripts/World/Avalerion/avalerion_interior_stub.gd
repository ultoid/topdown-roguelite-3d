@tool
extends Area3D
class_name AvalerionInteriorStub

const MapTransfer := preload("res://Scripts/World/map_transfer.gd")
const Greybox := preload("res://Scripts/World/Avalerion/avalerion_greybox_materials.gd")

@export var stub_id: String = ""
@export var display_name: String = ""
@export_enum("interior", "world_exit") var stub_type: String = "interior"
@export var target_scene: String = ""
@export var target_spawn_id: String = ""
@export var lock_flag: String = ""
@export var locked_message: String = "Akses terkunci — butuh izin khusus (tekan F4 untuk debug)."
@export var custom_message: String = ""
@export var interaction_range: float = 3.5
@export var active: bool = true:
	set(value):
		active = value
		_sync_visuals()
@export var trigger_size: Vector3 = Vector3(3.0, 2.6, 2.0):
	set(value):
		trigger_size = value
		_sync_visuals()

var _arm_timer: float = 0.75
var _cooldown: float = 0.0
var _triggered: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = active
	monitorable = false
	if active:
		add_to_group("Interactable")
	elif is_in_group("Interactable"):
		remove_from_group("Interactable")
	_sync_visuals()
	if not Engine.is_editor_hint() and not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _arm_timer > 0.0:
		_arm_timer -= delta
	if _cooldown > 0.0:
		_cooldown -= delta


func _has_target_scene() -> bool:
	return not target_scene.is_empty()


func _sync_visuals() -> void:
	visible = active
	monitoring = active
	var is_connected_door := _has_target_scene()

	var shape_node := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node:
		var box := BoxShape3D.new()
		box.size = trigger_size
		shape_node.shape = box
		shape_node.position = Vector3(0.0, trigger_size.y * 0.5, 0.0)

	var mesh_node := get_node_or_null("Visual") as MeshInstance3D
	if mesh_node:
		var box_mesh := BoxMesh.new()
		box_mesh.size = Vector3(trigger_size.x, 0.04, trigger_size.z)
		mesh_node.mesh = box_mesh
		mesh_node.position = Vector3(0.0, 0.10, 0.0)
		mesh_node.material_override = Greybox.get_material("door_active" if is_connected_door else "stub")

	var label_node := get_node_or_null("Label3D") as Label3D
	if label_node:
		var title := display_name if not display_name.is_empty() else stub_id
		if is_connected_door:
			label_node.text = "[Masuk] %s" % title
			label_node.modulate = Color(0.75, 1.0, 0.85, 1.0)
		else:
			label_node.text = "[Stub] %s" % title
			label_node.modulate = Color(1.0, 0.85, 0.55, 1.0)
		label_node.font_size = 28
		label_node.outline_size = 8
		label_node.pixel_size = 0.010
		label_node.position = Vector3(0.0, 1.9, 0.0)


func on_interact(_player: Node) -> void:
	if not active or _triggered:
		return
	if _has_target_scene():
		_try_enter_interior()
	else:
		_show_stub_toast()


func _on_body_entered(body: Node3D) -> void:
	if not active or _triggered or _arm_timer > 0.0 or _cooldown > 0.0:
		return
	if not body.is_in_group("Player"):
		return
	if _has_target_scene():
		_triggered = true
		_try_enter_interior.call_deferred()
	else:
		_show_stub_toast()
		_cooldown = 2.0


func _try_enter_interior() -> void:
	var map_root := get_tree().current_scene
	var result: Error
	if map_root and map_root.has_method("transition_to_spawn"):
		result = map_root.transition_to_spawn(target_scene, target_spawn_id, lock_flag)
	else:
		result = MapTransfer.go_to_spawn(get_tree(), target_scene, target_spawn_id, lock_flag)
	if result == OK:
		_triggered = true
		return

	_triggered = false
	if result == ERR_UNAUTHORIZED:
		if map_root and map_root.has_method("show_toast"):
			map_root.show_toast(locked_message)
		_cooldown = 1.4
	elif result == ERR_FILE_NOT_FOUND:
		_show_stub_toast()
		_cooldown = 1.4


func _show_stub_toast() -> void:
	var msg := custom_message
	if msg.is_empty():
		var title := display_name if not display_name.is_empty() else stub_id
		if stub_type == "world_exit":
			msg = "World Map %s — Belum Dibangun" % title
		else:
			msg = "Interior %s — Belum Dibangun" % title
	var map_root := get_tree().current_scene
	if map_root and map_root.has_method("show_toast"):
		map_root.show_toast(msg)
