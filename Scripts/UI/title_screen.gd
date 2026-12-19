extends Control

const Maps := preload("res://Scripts/World/map_transfer.gd")

@onready var load_button: Button = $Menu/LoadGame
@onready var notice: Label = $Notice

func _ready() -> void:
	PlayerHUD.hide()
	var save := Global.CharacterSave.read_checkpoint(Global.character_save_path, Global)
	load_button.disabled = save.error != OK
	if save.error == ERR_FILE_UNRECOGNIZED:
		notice.text = "Versi save belum didukung."
	elif save.error != OK and save.error != ERR_FILE_NOT_FOUND:
		notice.text = "Save tidak dapat dibaca."
	$Menu/NewGame.grab_focus()

func _on_new_game() -> void:
	if Maps.go(get_tree(), Maps.TOWN) == OK:
		Global.start_new_game()
		Global.current_class = ""

func _on_load_game() -> void:
	var result := Global.load_selected_checkpoint()
	if result != OK:
		notice.text = "Save tidak dapat dimuat: %s" % error_string(result)
		load_button.disabled = true
		return
	match Global.loaded_checkpoint:
		Global.CharacterSave.CHECKPOINT_TOWN: _enter_map(Maps.TOWN)
		Global.CharacterSave.CHECKPOINT_REST: _enter_map(Maps.REST_ROOM)
		_: _enter_map(Maps.DUNGEON)

func _enter_map(destination: String) -> void:
	if Maps.go(get_tree(), destination) == OK:
		PlayerHUD.show()

func _on_exit() -> void:
	get_tree().quit()
