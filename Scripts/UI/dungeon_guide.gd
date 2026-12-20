extends CanvasLayer

var dungeon: Node3D
var player: Node3D
@onready var panel: PanelContainer = $ObjectivePanel
@onready var notice: Label = $ObjectivePanel/Content/Notice
@onready var help: Label = $ObjectivePanel/Content/ControlHelp
@onready var help_hint: Label = $ObjectivePanel/Content/HelpHint
var result: Label
var debug_panel: PanelContainer
var time_left := 0.0
var notice_priority := 0
var map_tip_pending := false
var attack_tip_pending := false
var map_tip_seen := false
var attack_tip_seen := false
var was_near_gate := false
var start_tile := Vector2i(0, 10)

func _ready() -> void:
	dungeon = get_parent()
	player = dungeon.get_node("Player")
	result = _create_label("Victory", 390, 270, 890, 405, 26)
	result.hide()
	for label in [notice, help, help_hint]:
		label.visibility_changed.connect(panel.reset_size, CONNECT_DEFERRED)
	if OS.has_feature("debug"):
		_build_debug_menu()

func start_run(checkpoint_notice: String) -> void:
	start_tile = $Minimap.player_tile
	var notice_text := "Gerak: %s / %s / %s / %s" % [_binding("move_up"), _binding("move_left"), _binding("move_down"), _binding("move_right")]
	if not checkpoint_notice.is_empty():
		notice_text = checkpoint_notice + "\n" + notice_text
	_show_notice(notice_text, 7.0, 1)

func _build_debug_menu() -> void:
	debug_panel = PanelContainer.new()
	debug_panel.name = "DebugMenu"
	debug_panel.set_anchors_preset(Control.PRESET_CENTER)
	debug_panel.offset_left = -190
	debug_panel.offset_right = 190
	debug_panel.offset_top = -121
	debug_panel.offset_bottom = 121
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.11, 0.07, 0.05, 0.97)
	background.set_border_width_all(2)
	background.border_color = Color(0.68, 0.48, 0.28)
	background.set_content_margin_all(16)
	debug_panel.add_theme_stylebox_override("panel", background)
	add_child(debug_panel)
	var layout := VBoxContainer.new()
	layout.name = "Options"
	layout.add_theme_constant_override("separation", 10)
	debug_panel.add_child(layout)
	var title := Label.new()
	title.text = "DEBUG DUNGEON"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(title)
	var boss_button := Button.new()
	boss_button.name = "StartBoss"
	boss_button.text = "Langsung ke Minotaur"
	boss_button.pressed.connect(_on_debug_start_boss)
	layout.add_child(boss_button)
	var skill_button := Button.new()
	skill_button.name = "UnlockAllSkills"
	skill_button.text = "Buka Semua Skill"
	skill_button.pressed.connect(_on_debug_unlock_all_skills)
	layout.add_child(skill_button)
	var class_button := Button.new()
	class_button.name = "ChangeClass"
	class_button.text = "Ganti Class"
	class_button.pressed.connect(_on_debug_change_class)
	layout.add_child(class_button)
	var close_button := Button.new()
	close_button.text = "Tutup (`)"
	close_button.pressed.connect(func(): debug_panel.hide())
	layout.add_child(close_button)
	debug_panel.hide()
	var debug_button := Button.new()
	debug_button.name = "DebugButton"
	debug_button.text = "DEBUG"
	debug_button.position = Vector2(24, 150)
	debug_button.size = Vector2(100, 32)
	debug_button.pressed.connect(func(): debug_panel.visible = not debug_panel.visible)
	add_child(debug_button)

func _on_debug_start_boss() -> void:
	debug_panel.hide()
	help.hide()
	dungeon.debug_start_boss()

func _on_debug_unlock_all_skills() -> void:
	debug_panel.hide()
	if dungeon.debug_unlock_all_skills():
		_show_notice("Semua skill Lv. maks. Tekan %s untuk memasang skill." % _binding("open_skill_menu"), 7.0, 3)

func _on_debug_change_class() -> void:
	debug_panel.hide()
	if not dungeon.debug_open_class_menu() and dungeon.run_started and not dungeon.completed and not dungeon.failed:
		_show_notice("Tunggu aksi selesai sebelum ganti class.", 4.0, 3)

func show_debug_class_changed(character_class: String) -> void:
	_show_notice("Class aktif %s. Tekan %s untuk memasang skill." % [character_class.capitalize(), _binding("open_skill_menu")], 6.0, 3)

func _create_label(node_name: String, left: float, top: float, right: float, bottom: float, font_size: int) -> Label:
	var label := Label.new()
	label.name = node_name
	label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	label.offset_left = left - 640
	label.offset_right = right - 640
	label.offset_top = top
	label.offset_bottom = bottom
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	add_child(label)
	return label

func _process(delta: float) -> void:
	if not dungeon.run_started or dungeon.completed or dungeon.failed or not is_instance_valid(player) or player.is_dead:
		return
	if time_left > 0:
		time_left -= delta
		if time_left <= 0:
			notice.hide()
			notice_priority = 0
	var minimap = get_node("Minimap")
	if not map_tip_seen and minimap.player_tile != start_tile:
		map_tip_pending = true
	if not attack_tip_seen:
		for enemy in dungeon.enemies:
			if is_instance_valid(enemy) and enemy.global_position.distance_to(player.global_position) <= 9.0:
				attack_tip_pending = true
				break
	var near_gate := false
	if is_instance_valid(dungeon.boss_gate) and not dungeon.boss_gate.is_queued_for_deletion():
		var gate_offset: Vector3 = dungeon.to_local(player.global_position) - dungeon.boss_gate.position
		near_gate = absf(gate_offset.x) <= 5.5 and absf(gate_offset.z) <= 3.0
	if near_gate and not was_near_gate:
		_show_notice("Gerbang terkunci. Kalahkan semua musuh untuk membukanya.", 4.0, 2)
	was_near_gate = near_gate
	if time_left <= 0:
		if attack_tip_pending:
			attack_tip_pending = false
			attack_tip_seen = true
			_show_notice("%s: serang  |  %s: serangan kuat" % [_binding("basic_attack"), _binding("charge_attack")], 5.0, 1)
		elif map_tip_pending:
			map_tip_pending = false
			map_tip_seen = true
			_show_notice("Peta terbuka saat dijelajahi. Titik merah: musuh.", 5.0, 1)

func _binding(action: String) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "Belum diatur"
	return events[0].as_text().trim_suffix(" (Physical)").trim_suffix(" - Physical")

func _unhandled_key_input(event: InputEvent) -> void:
	if not dungeon.run_started or dungeon.completed or dungeon.failed:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_QUOTELEFT or event.physical_keycode == KEY_QUOTELEFT) and is_instance_valid(debug_panel):
		debug_panel.visible = not debug_panel.visible
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		if help.visible:
			help.hide()
		else:
			help.text = "Gerak: %s / %s / %s / %s\nSerang: %s\nSerangan kuat: %s\nRoll: arah + %s" % [_binding("move_up"), _binding("move_left"), _binding("move_down"), _binding("move_right"), _binding("basic_attack"), _binding("charge_attack"), _binding("jump")]
			help.show()
		help_hint.text = "F1  Tutup bantuan" if help.visible else "F1  Bantuan"
		get_viewport().set_input_as_handled()

func _show_notice(message: String, seconds: float, priority: int) -> void:
	if time_left > 0 and priority < notice_priority:
		return
	notice.text = message
	notice.show()
	time_left = seconds
	notice_priority = priority

func boss_unlocked() -> void:
	_show_notice("Gerbang telah terbuka.", 6.0, 3)

func show_victory(exp_amount: int, coin_amount: int) -> void:
	_hide_guidance()
	result.text = "DUNGEON SELESAI!\nHadiah: %d EXP + %d koin" % [exp_amount, coin_amount]
	result.show()

func show_defeat() -> void:
	_hide_guidance()

func _hide_guidance() -> void:
	notice.hide()
	help.hide()
	help_hint.hide()
