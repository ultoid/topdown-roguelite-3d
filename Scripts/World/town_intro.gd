extends Node

const Terrain := preload("res://Scripts/World/small_town_terrain.gd")

@onready var town := get_parent() as Node3D
@onready var player = town.get_node("Player")
@onready var elder: Node3D = town.get_node("Elder")
@onready var town_hud: CanvasLayer = town.get_node("TownHUD")

var follower: Node3D
var camera: Camera3D
var overlay: CanvasLayer
var dialogue: PanelContainer
var dialogue_text: Label
var continue_button: Button

func play() -> void:
	var player_mode: ProcessMode = player.process_mode
	var animation_mode: ProcessMode = player.animation_tree.process_mode
	follower = town.get_node_or_null("CompanionFollower")
	var follower_mode: ProcessMode = follower.process_mode if is_instance_valid(follower) else Node.PROCESS_MODE_INHERIT
	var follower_anim_player: AnimationPlayer = follower.get("animation_player") if is_instance_valid(follower) else null
	var follower_anim_mode: ProcessMode = follower_anim_player.process_mode if is_instance_valid(follower_anim_player) else Node.PROCESS_MODE_INHERIT
	if is_instance_valid(follower):
		follower.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(follower_anim_player):
		follower_anim_player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.animation_tree.process_mode = Node.PROCESS_MODE_ALWAYS
	_face_player(Vector3.FORWARD)
	player.state_machine.start("Idle")
	player.animation_tree.advance(0.0)
	_sync_follower_pose(Vector3.FORWARD, false)
	PlayerHUD.hide()
	town_hud.hide()
	var world_labels := _hide_floating_labels()
	if is_instance_valid(player.interaction_prompt):
		player.interaction_prompt.hide()

	overlay = CanvasLayer.new()
	overlay.layer = 25
	add_child(overlay)
	var title_card := _make_title_card()
	camera = Camera3D.new()
	camera.fov = 52.0
	add_child(camera)
	var village_center := town.to_global(Vector3(0, 0, 2))
	var aerial := town.to_global(Vector3(-13, 43, 19))
	var arrival: Vector3 = player.global_position
	var tracking_start := arrival + Vector3(-4, 3.2, 6)
	_set_camera(aerial, village_center)
	camera.make_current()

	await get_tree().create_timer(2.1).timeout
	var descent := create_tween().set_parallel(true)
	descent.tween_property(title_card, "modulate:a", 0.0, 0.65)
	descent.tween_method(
		_interpolate_camera.bind(aerial, tracking_start, village_center, arrival + Vector3(0, 1, 0)),
		0.0, 1.0, 3.7
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await descent.finished
	title_card.queue_free()

	player.play_anim("Walk")
	await _walk_to(Vector2(0, 5), 2.7)
	await _walk_to(Vector2(2.4, -1.6), 2.5)
	await _walk_to(Vector2(elder.position.x, elder.position.z + 1.8), 1.6)
	_face_player((elder.global_position - player.global_position).normalized())
	player.play_anim("Idle")
	_sync_follower_pose((elder.global_position - player.global_position).normalized(), false)

	var conversation_target: Vector3 = (player.global_position + elder.global_position) * 0.5 + Vector3.UP * 1.15
	await _move_camera(conversation_target + Vector3(-4.3, 1.2, 2.8), conversation_target, 1.1)
	_build_dialogue()
	var hero_name := Global.get_hero_name()
	var partner_name := Global.get_hero_name(Global.get_follower_hero())
	await _say("Selamat datang, %s dan %s. Aku %s. Kalian bisa beristirahat di penginapan dan membeli bekal sebelum berangkat." % [hero_name, partner_name, elder.get("display_name")], "Lanjut")
	Global.restore_resources(player)
	player.play_anim("Idle")
	PlayerHUD.update_class_ui()

	var cave: Node3D = town.get_node("CaveEntrance")
	await _move_camera(cave.global_position + Vector3(-4, 3.0, 9), cave.global_position + Vector3.UP * 1.45, 2.2)
	await _say("Itu Gua Minotaur, di utara desa. Ikuti lentera dan temui penjaga untuk masuk. Kalahkan semua musuh di dalam untuk membuka ruang Minotaur.", "Mulai bermain")

	dialogue.hide()
	var gameplay_camera: Camera3D = player._cam3d
	gameplay_camera.global_position = player.global_position + player._cam_offset
	await _move_camera(
		gameplay_camera.global_position,
		gameplay_camera.global_position - gameplay_camera.global_basis.z * 12.0,
		1.3
	)
	gameplay_camera.make_current()
	player.velocity = Vector3.ZERO
	player.animation_tree.process_mode = animation_mode
	player.process_mode = player_mode
	if is_instance_valid(follower_anim_player):
		follower_anim_player.process_mode = follower_anim_mode
	if is_instance_valid(follower):
		follower.process_mode = follower_mode
	Global.town_intro_pending = false
	for label in world_labels:
		label.visible = world_labels[label]
	town_hud.show()
	PlayerHUD.show()
	queue_free()

func _hide_floating_labels() -> Dictionary:
	var visibility := {}
	for node in town.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.billboard != BaseMaterial3D.BILLBOARD_DISABLED:
			visibility[label] = label.visible
			label.hide()
	return visibility

func _make_title_card() -> ColorRect:
	var card := ColorRect.new()
	card.name = "TitleCard"
	card.color = Color.BLACK
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(card)
	var title := Label.new()
	title.text = "Suatu tempat di Nusvanir"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(title)
	return card

func _build_dialogue() -> void:
	dialogue = PanelContainer.new()
	dialogue.name = "ElderDialogue"
	dialogue.custom_minimum_size.x = 560
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue.offset_left = -280
	dialogue.offset_right = 280
	dialogue.offset_top = -165
	dialogue.offset_bottom = -24
	dialogue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialogue.add_theme_stylebox_override("panel", _panel_style())
	overlay.add_child(dialogue)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	dialogue.add_child(layout)
	var speaker := Label.new()
	speaker.text = elder.get("display_name")
	speaker.add_theme_color_override("font_color", Color(1, 0.83, 0.53))
	speaker.add_theme_font_size_override("font_size", 20)
	layout.add_child(speaker)
	dialogue_text = Label.new()
	dialogue_text.name = "DialogueText"
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.add_theme_font_size_override("font_size", 18)
	layout.add_child(dialogue_text)
	continue_button = Button.new()
	continue_button.name = "Continue"
	continue_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	continue_button.custom_minimum_size = Vector2(112, 30)
	layout.add_child(continue_button)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.065, 0.052, 0.044, 0.96)
	style.border_color = Color(0.55, 0.43, 0.28)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	return style

func _say(message: String, button_text: String) -> void:
	dialogue_text.text = message
	continue_button.text = button_text
	dialogue.show()
	continue_button.grab_focus()
	await continue_button.pressed

func _walk_to(destination: Vector2, duration: float) -> void:
	var origin := town.to_local(player.global_position)
	var finish := Vector3(destination.x, 0, destination.y)
	_face_player((finish - Vector3(origin.x, 0, origin.z)).normalized())
	var walk := create_tween()
	walk.tween_method(_track_player, Vector2(origin.x, origin.z), destination, duration)
	await walk.finished

func _track_player(point: Vector2) -> void:
	player.global_position = town.to_global(Vector3(point.x, Terrain.height_at(point.x, point.y), point.y))
	_sync_follower_pose(player.last_direction, true)
	var position: Vector3 = player.global_position
	_set_camera(position + Vector3(-4, 3.2, 6), position + Vector3.UP)

func _sync_follower_pose(facing: Vector3, walking: bool) -> void:
	if not is_instance_valid(follower):
		return
	var dir := Vector3(facing.x, 0.0, facing.z)
	if dir.is_zero_approx():
		dir = Vector3.FORWARD
	else:
		dir = dir.normalized()
	var side := Vector3(-dir.z, 0.0, dir.x)
	var local_p := town.to_local(player.global_position)
	var target_xz := Vector2(local_p.x - dir.x * 1.65 + side.x * 1.1, local_p.z - dir.z * 1.65 + side.z * 1.1)
	follower.global_position = town.to_global(Vector3(target_xz.x, Terrain.height_at(target_xz.x, target_xz.y), target_xz.y))
	if follower.has_method("face_direction"):
		follower.face_direction(dir)
	if follower.has_method("play_cutscene_locomotion"):
		follower.play_cutscene_locomotion(walking)

func _face_player(direction: Vector3) -> void:
	player.last_direction = direction
	player.sprite.rotation.y = atan2(-direction.z, direction.x) + PI / 2.0

func _move_camera(destination: Vector3, target: Vector3, duration: float) -> void:
	var origin := camera.global_position
	var start_target := origin - camera.global_basis.z * origin.distance_to(target)
	var movement := create_tween()
	movement.tween_method(
		_interpolate_camera.bind(origin, destination, start_target, target),
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await movement.finished

func _interpolate_camera(weight: float, origin: Vector3, destination: Vector3, start_target: Vector3, target: Vector3) -> void:
	_set_camera(origin.lerp(destination, weight), start_target.lerp(target, weight))

func _set_camera(position: Vector3, target: Vector3) -> void:
	camera.global_position = position
	camera.look_at(target, Vector3.UP)
