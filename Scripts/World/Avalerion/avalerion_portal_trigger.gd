@tool
extends Area3D
class_name AvalerionPortalTrigger

const MapTransfer := preload("res://Scripts/World/map_transfer.gd")
const Greybox := preload("res://Scripts/World/Avalerion/avalerion_greybox_materials.gd")

@export var portal_id: String = ""
@export var target_scene: String = ""
@export var target_spawn_id: String = ""
@export var lock_flag: String = ""
@export var locked_message: String = "Akses terkunci — butuh izin kastil (tekan F4 untuk debug)."
@export var display_label: String = ""
@export var trigger_size: Vector3 = Vector3(7.5, 3.0, 2.0):
	set(value):
		trigger_size = value
		_sync_visuals()

var _arm_timer: float = 0.75
var _triggered: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	_sync_visuals()
	if not Engine.is_editor_hint() and not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _arm_timer > 0.0:
		_arm_timer -= delta


func _sync_visuals() -> void:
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
		mesh_node.material_override = Greybox.get_material("portal")

	var label_node := get_node_or_null("Label3D") as Label3D
	if label_node:
		label_node.text = display_label if not display_label.is_empty() else portal_id
		label_node.font_size = 30
		label_node.outline_size = 8
		label_node.pixel_size = 0.011
		label_node.position = Vector3(0.0, 1.85, 0.0)


func _on_body_entered(body: Node3D) -> void:
	if _triggered or _arm_timer > 0.0:
		return
	if not body.is_in_group("Player"):
		return

	_triggered = true
	_enter_portal.call_deferred()


func _enter_portal() -> void:
	var map_root := get_tree().current_scene
	var result: Error
	if map_root and map_root.has_method("transition_to_spawn"):
		result = map_root.transition_to_spawn(target_scene, target_spawn_id, lock_flag)
	else:
		result = MapTransfer.go_to_spawn(get_tree(), target_scene, target_spawn_id, lock_flag)
	if result == OK:
		return

	_triggered = false
	if result == ERR_UNAUTHORIZED:
		if map_root and map_root.has_method("show_toast"):
			map_root.show_toast(locked_message)
		_arm_timer = 1.2
	elif result == ERR_FILE_NOT_FOUND:
		var dest_name := display_label if not display_label.is_empty() else target_scene.get_file()
		if map_root and map_root.has_method("show_toast"):
			map_root.show_toast("Area belum dibangun: %s" % dest_name)
		_arm_timer = 1.2
