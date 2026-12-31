extends CanvasLayer

const CONFIG_PATH := "user://control_settings.cfg"
const LABELS := {
	"move_up": "Maju", "move_down": "Mundur", "move_left": "Kiri", "move_right": "Kanan",
	"run": "Lari", "jump": "Lompat / roll", "basic_attack": "Serangan dasar", "charge_attack": "Serangan berat",
	"toggle_target_lock": "Target lock", "switch_character": "Ganti karakter"
}

var panel: Control
var status_label: Label
var binding_buttons: Dictionary = {}
var awaiting_action := ""
var was_paused := false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_load_settings()
	_build_ui()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F10:
		_set_open(not Global.controls_open)
		get_viewport().set_input_as_handled()
		return
	if not Global.controls_open or awaiting_action.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			awaiting_action = ""
			status_label.text = "Penggantian tombol dibatalkan."
			return
		var mapped := InputEventKey.new()
		mapped.physical_keycode = event.physical_keycode
		_set_binding(awaiting_action, mapped)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		var mapped := InputEventMouseButton.new()
		mapped.button_index = event.button_index
		_set_binding(awaiting_action, mapped)
		get_viewport().set_input_as_handled()

func _set_open(open: bool):
	if open:
		was_paused = get_tree().paused
		get_tree().paused = true
	else:
		get_tree().paused = was_paused
		awaiting_action = ""
	Global.controls_open = open
	panel.visible = open

func _set_binding(action: String, event: InputEvent):
	for other in InputMap.get_actions():
		if other == action or str(other).begins_with("ui_"): continue
		for existing in InputMap.action_get_events(other):
			if existing.is_match(event):
				status_label.text = "Tombol sudah digunakan untuk " + str(LABELS.get(other, other)) + "."
				awaiting_action = ""
				return
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	awaiting_action = ""
	_update_buttons()
	_save_settings()
	status_label.text = "Kontrol tersimpan."

func _load_settings():
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK: return
	Global.sprint_toggle_enabled = cfg.get_value("controls", "sprint_toggle", false)
	for action in LABELS:
		var event = cfg.get_value("bindings", action, null)
		if event is InputEventKey or event is InputEventMouseButton:
			InputMap.action_erase_events(action)
			InputMap.action_add_event(action, event)
	# Preserve saved controls if they already use the new lock binding.
	for lock_event in InputMap.action_get_events("toggle_target_lock"):
		for action in LABELS:
			if action != "toggle_target_lock" and InputMap.event_is_action(lock_event, action, true):
				InputMap.action_erase_event("toggle_target_lock", lock_event)
				break

func _save_settings():
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "sprint_toggle", Global.sprint_toggle_enabled)
	for action in LABELS:
		var events = InputMap.action_get_events(action)
		if not events.is_empty(): cfg.set_value("bindings", action, events[0])
	var result = cfg.save(CONFIG_PATH)
	if result != OK: push_warning("Gagal menyimpan pengaturan kontrol: %s" % result)

func _build_ui():
	panel = Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.visible = false
	add_child(panel)
	var background := ColorRect.new()
	background.color = Color(0.0, 0.0, 0.0, 0.72)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(background)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(420, 0)
	center.add_child(box)
	var heading := Label.new()
	heading.text = "Pengaturan kontrol"
	heading.add_theme_font_size_override("font_size", 26)
	box.add_child(heading)
	for action in LABELS:
		var row := HBoxContainer.new()
		box.add_child(row)
		var label := Label.new()
		label.text = LABELS[action]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button := Button.new()
		button.custom_minimum_size.x = 180
		button.pressed.connect(_begin_binding.bind(action))
		row.add_child(button)
		binding_buttons[action] = button
	var toggle := CheckBox.new()
	toggle.text = "Tekan sekali untuk mengaktifkan lari"
	toggle.button_pressed = Global.sprint_toggle_enabled
	toggle.toggled.connect(_on_sprint_toggled)
	box.add_child(toggle)
	status_label = Label.new()
	status_label.text = "Klik kontrol untuk mengganti tombol. F10 menutup menu."
	box.add_child(status_label)
	var close_button := Button.new()
	close_button.text = "Tutup"
	close_button.pressed.connect(_set_open.bind(false))
	box.add_child(close_button)
	_update_buttons()

func _begin_binding(action: String):
	awaiting_action = action
	status_label.text = "Tekan tombol baru untuk " + LABELS[action] + ", atau Esc untuk batal."

func _on_sprint_toggled(enabled: bool):
	Global.sprint_toggle_enabled = enabled
	_save_settings()

func _update_buttons():
	for action in binding_buttons:
		var events = InputMap.action_get_events(action)
		binding_buttons[action].text = events[0].as_text() if not events.is_empty() else "Belum diatur"
