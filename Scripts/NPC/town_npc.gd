extends Node3D

enum Role { TALK, INN, CLASS_CHANGE, GENERAL_SHOP, EQUIPMENT_SHOP, DUNGEON_GUARD }

const DIALOGUE_LIGHT_MASK := 1 << 18
const IDLE_ANIMATION := "town/anim0"
const WALK_ANIMATION := "town/anim25"
const Maps := preload("res://Scripts/World/map_transfer.gd")
const CLASS_MENU := preload("res://Scenes/UI/class_changer_menu.tscn")
const SHOP_MENU := preload("res://Scenes/UI/shop_menu.tscn")
const GENERAL_GOODS: Array[String] = ["potion", "ether", "energy_drink"]
const EQUIPMENT: Array[String] = [
	"practice_sword", "practice_staff", "practice_long_bow", "iron_sword",
	"leather_helmet", "leather_armor", "leather_boots",
]

@export var display_name := ""
@export_multiline var dialogue := ""
@export var role := Role.TALK
@export var interaction_range := 2.7
@export var wander_offset := Vector3.ZERO
@export var wander_speed := 0.65
@export_range(0.05, 3.0, 0.01, "or_greater", "suffix:m") var walk_cycle_distance := 1.0

var _animation_player: AnimationPlayer
var _wander_start: Vector3
var _wander_target: Vector3
var _wander_wait := 3.0
var _going_out := true
var _walking := false
var _dialogue_camera: Camera3D
var _previous_camera: Camera3D
var _dialogue_visual_rotation := Vector3.ZERO
var _dialogue_visual: Node3D
var _dialogue_mesh_layers: Dictionary = {}
var _dialogue_animations: Node
var _dialogue_player: Node3D
var _player_animation_speed := 1.0
var _original_weapon_id := ""
var _weapon_visibility: Dictionary = {}
var _hidden_hud: CanvasLayer
var _hud_was_visible := false

func _ready() -> void:
	_wander_start = position
	_wander_target = _wander_start + wander_offset
	var visuals := get_node_or_null("Visuals")
	if not visuals:
		return
	_animation_player = visuals.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not _animation_player:
		return
	# Imported clips have padded durations; use their final animated key as the loop boundary.
	var library := AnimationLibrary.new()
	for clip in ["anim0", "anim25"]:
		if not _animation_player.has_animation(clip):
			continue
		var animation := _animation_player.get_animation(clip).duplicate() as Animation
		var end_time := 0.0
		for track in animation.get_track_count():
			var keys := animation.track_get_key_count(track)
			if keys > 1:
				end_time = maxf(end_time, animation.track_get_key_time(track, keys - 1))
		if end_time > 0.0:
			animation.length = end_time
		animation.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(clip, animation)
	_animation_player.add_animation_library("town", library)
	if not wander_offset.is_zero_approx():
		_animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_play_town_animation(IDLE_ANIMATION)

func _process(delta: float) -> void:
	if wander_offset.is_zero_approx() or not _animation_player:
		return
	if _wander_wait > 0.0 or wander_speed <= 0.0:
		_wander_wait = maxf(_wander_wait - delta, 0.0)
		if _walking:
			_walking = false
			_play_town_animation(IDLE_ANIMATION)
		_animation_player.advance(delta)
		return

	var direction := _wander_target - position
	if not _walking:
		_walking = true
		if _animation_player.has_animation(WALK_ANIMATION):
			var cycle_time := _animation_player.get_animation(WALK_ANIMATION).length
			_play_town_animation(WALK_ANIMATION, cycle_time / maxf(walk_cycle_distance, 0.05))
			_animation_player.advance(0.0)

	var old_position := position
	position = position.move_toward(_wander_target, wander_speed * delta)
	var horizontal_motion := Vector2(position.x - old_position.x, position.z - old_position.z)
	if not horizontal_motion.is_zero_approx():
		$Visuals.rotation.y = atan2(direction.x, direction.z)
	# A full walk cycle consumes one stride's worth of horizontal travel.
	_animation_player.advance(horizontal_motion.length())
	if position == _wander_target:
		_going_out = not _going_out
		_wander_target = _wander_start + wander_offset if _going_out else _wander_start
		_wander_wait = 3.0
		_walking = false
		_play_town_animation(IDLE_ANIMATION)

func _play_town_animation(animation_name: String, speed := 1.0) -> void:
	if _animation_player.has_animation(animation_name):
		_animation_player.play(animation_name, 0.15, speed)

func on_interact(player: Node3D) -> void:
	var tree := get_tree()
	if tree.paused or not is_instance_valid(player) or player.is_dead:
		return
	if global_position.distance_to(player.global_position) > interaction_range:
		return
	_begin_dialogue_camera(player)
	match role:
		Role.INN:
			_show_dialogue("Istirahat", func():
				Global.restore_resources(player)
				_show_message("HP, MP, dan EP sudah pulih.")
			)
		Role.CLASS_CHANGE:
			var menu := CLASS_MENU.instantiate()
			menu.class_selected.connect(_equip_owned_starter.bind(player))
			tree.current_scene.add_child(menu)
			menu.tree_exiting.connect(_end_dialogue_camera, CONNECT_ONE_SHOT)
			tree.paused = true
			menu.btn_fighter.grab_focus()
		Role.GENERAL_SHOP:
			_open_shop(GENERAL_GOODS)
		Role.EQUIPMENT_SHOP:
			_open_shop(EQUIPMENT)
		Role.DUNGEON_GUARD:
			_show_dialogue("Masuk dungeon", func():
				if Maps.enter_dungeon(tree) != OK:
					_show_message("Jalan menuju dungeon belum bisa dibuka.")
			)
		_:
			_show_message(dialogue)

func _equip_owned_starter(character_class: String, player: Node3D) -> void:
	var weapon: String = Global.STARTER_WEAPONS[character_class]
	var owned: int = Global.inventory.get(weapon, 0)
	if Global.equipment["main_weapon"] != "" or owned == 0:
		return
	if owned == 1:
		Global.inventory.erase(weapon)
	else:
		Global.inventory[weapon] = owned - 1
	Global.equipment["main_weapon"] = weapon
	player.recalculate_stats()
	player.update_equipped_weapon()

func _open_shop(items: Array[String]) -> void:
	var tree := get_tree()
	var menu := SHOP_MENU.instantiate()
	menu.shop_items = items
	menu.shop_title = display_name
	tree.current_scene.add_child(menu)
	menu.tree_exiting.connect(_end_dialogue_camera, CONNECT_ONE_SHOT)
	tree.paused = true

func _show_dialogue(confirm_text: String, action: Callable) -> void:
	var window := ConfirmationDialog.new()
	window.dialog_text = dialogue
	window.ok_button_text = confirm_text
	window.cancel_button_text = "Batal"
	_open_dialog(window)
	window.confirmed.connect(func():
		_close_dialog(window, true)
		action.call()
	)

func _show_message(message: String) -> void:
	var window := AcceptDialog.new()
	window.dialog_text = message
	window.ok_button_text = "Tutup"
	_open_dialog(window)
	window.confirmed.connect(_close_dialog.bind(window))

func _open_dialog(window: AcceptDialog) -> void:
	window.title = display_name
	window.dialog_autowrap = true
	window.process_mode = Node.PROCESS_MODE_ALWAYS
	window.theme = preload("res://Assets/Themes/wooden_theme.tres")
	add_child(window)
	window.canceled.connect(_close_dialog.bind(window))
	get_tree().paused = true
	window.min_size = Vector2i(420, 155)
	window.popup(Rect2i(Vector2i(20, 0), Vector2i(420, 155)))
	_position_dialog(window)
	get_viewport().size_changed.connect(_position_dialog.bind(window), CONNECT_REFERENCE_COUNTED)
	window.tree_exiting.connect(_disconnect_dialog_resize.bind(window), CONNECT_ONE_SHOT)

func _position_dialog(window: AcceptDialog) -> void:
	if not is_instance_valid(window):
		return
	var viewport_size := Vector2i(get_viewport().get_visible_rect().size)
	window.position = Vector2i(20, maxi(20, viewport_size.y - window.size.y - 24))

func _disconnect_dialog_resize(window: AcceptDialog) -> void:
	var callback := _position_dialog.bind(window)
	if get_viewport().size_changed.is_connected(callback):
		get_viewport().size_changed.disconnect(callback)
func _close_dialog(window: AcceptDialog, keep_camera := false) -> void:
	if not keep_camera:
		_end_dialogue_camera()
	get_tree().paused = false
	window.hide()
	window.queue_free()

func _begin_dialogue_camera(player: Node3D) -> void:
	if is_instance_valid(_dialogue_camera):
		return
	if _walking:
		_walking = false
		_play_town_animation(IDLE_ANIMATION)
	_dialogue_animations = preload("res://Scripts/System/dialogue_animation_scope.gd").new()
	add_child(_dialogue_animations)
	_dialogue_animations.begin(get_tree().current_scene)
	_previous_camera = get_viewport().get_camera_3d()
	var forward := global_position - player.global_position
	forward.y = 0.0
	if forward.length_squared() < 0.01:
		forward = -player.global_basis.z
	forward = forward.normalized()
	var right := forward.cross(Vector3.UP).normalized()
	if player is CharacterBody3D:
		player.velocity = Vector3.ZERO
	_dialogue_player = player
	player.last_direction = forward
	if player.sprite:
		player.sprite.rotation.y = atan2(-forward.z, forward.x) + PI / 2.0
	if player.animation_player:
		_player_animation_speed = player.animation_player.speed_scale
		player.animation_player.speed_scale = 1.0
	_original_weapon_id = Global.equipment.get("main_weapon", "")
	for weapon_name in ["Sword", "Staff", "LongBow"]:
		var weapon := player.find_child(weapon_name, true, false) as Node3D
		if weapon:
			_weapon_visibility[weapon] = weapon.visible
			weapon.visible = false
	if player.state_machine:
		player.state_machine.start("Idle", true)
	else:
		player.play_anim("Idle")
	_dialogue_visual = get_node_or_null("Visuals") as Node3D
	if _dialogue_visual:
		_dialogue_visual_rotation = _dialogue_visual.rotation
		var facing := player.global_position - global_position
		facing.y = 0.0
		if not facing.is_zero_approx():
			_dialogue_visual.look_at(_dialogue_visual.global_position + facing, Vector3.UP, true)
	_hidden_hud = get_node_or_null("/root/PlayerHUD") as CanvasLayer
	if _hidden_hud:
		_hud_was_visible = _hidden_hud.visible
		_hidden_hud.visible = false
	_dialogue_camera = Camera3D.new()
	_dialogue_camera.name = "TownDialogueCamera"
	_dialogue_camera.process_mode = Node.PROCESS_MODE_ALWAYS
	_dialogue_camera.fov = 46.0
	add_child(_dialogue_camera)
	var camera_origin := player.global_position - forward * 1.8 + right * 1.35 + Vector3.UP * 1.55
	var focus := global_position + Vector3.UP * 1.25 - right * 0.5
	var exclusions: Array[RID] = []
	if player is CollisionObject3D:
		exclusions.append(player.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.35, camera_origin, 1, exclusions)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		camera_origin = hit.position + hit.normal * 0.2
	_dialogue_camera.global_position = camera_origin
	_dialogue_camera.look_at(focus, Vector3.UP)
	_dialogue_camera.make_current()
	if _dialogue_visual:
		for mesh in _dialogue_visual.find_children("*", "MeshInstance3D", true, false):
			_dialogue_mesh_layers[mesh] = mesh.layers
			mesh.layers |= DIALOGUE_LIGHT_MASK
		var face_light := OmniLight3D.new()
		face_light.name = "TownDialogueFaceLight"
		face_light.light_cull_mask = DIALOGUE_LIGHT_MASK
		face_light.light_energy = 0.9
		face_light.light_specular = 0.0
		face_light.shadow_enabled = false
		face_light.omni_range = 3.2
		_dialogue_camera.add_child(face_light)
		face_light.global_position = global_position - forward * 1.25 + right * 0.45 + Vector3.UP * 1.65

func _end_dialogue_camera() -> void:
	if is_instance_valid(_dialogue_player):
		if is_instance_valid(_dialogue_player.animation_player):
			_dialogue_player.animation_player.speed_scale = _player_animation_speed
		if Global.equipment.get("main_weapon", "") == _original_weapon_id:
			for weapon in _weapon_visibility:
				if is_instance_valid(weapon):
					weapon.visible = _weapon_visibility[weapon]
		elif _dialogue_player.has_method("update_equipped_weapon"):
			_dialogue_player.update_equipped_weapon()
	_dialogue_player = null
	_weapon_visibility.clear()
	for mesh in _dialogue_mesh_layers:
		if is_instance_valid(mesh):
			mesh.layers = _dialogue_mesh_layers[mesh]
	_dialogue_mesh_layers.clear()
	if is_instance_valid(_dialogue_animations):
		_dialogue_animations.restore()
		_dialogue_animations.queue_free()
	_dialogue_animations = null
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	_previous_camera = null
	if is_instance_valid(_dialogue_camera):
		_dialogue_camera.queue_free()
	_dialogue_camera = null
	if is_instance_valid(_dialogue_visual):
		_dialogue_visual.rotation = _dialogue_visual_rotation
	_dialogue_visual = null
	if is_instance_valid(_hidden_hud):
		_hidden_hud.visible = _hud_was_visible
	_hidden_hud = null

func _exit_tree() -> void:
	_end_dialogue_camera()
