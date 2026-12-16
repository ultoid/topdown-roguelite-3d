extends Node

func _ready() -> void:
	var dungeon = $HordeDungeon
	await get_tree().process_frame
	var guide = dungeon.get_node("DungeonUI")
	var key := InputEventKey.new()
	key.keycode = KEY_QUOTELEFT
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().process_frame
	if not guide.debug_panel.visible:
		_fail("Menu ` tidak terbuka")
		return
	guide.get_node("DebugButton").pressed.emit()
	if guide.debug_panel.visible:
		_fail("Tombol debug tidak menutup menu")
		return
	guide.get_node("DebugButton").pressed.emit()
	if not guide.debug_panel.visible:
		_fail("Tombol debug tidak membuka menu")
		return
	var coins: int = dungeon.player.coins
	var exp_value: int = dungeon.player.current_exp
	guide.debug_panel.get_node("Options/StartBoss").pressed.emit()
	if guide.debug_panel.visible or not dungeon.boss_intro_started or not dungeon.boss_room_open or not dungeon.enemies.is_empty():
		_fail("Tombol debug tidak memulai boss")
		return
	if dungeon.player.coins != coins or dungeon.player.current_exp != exp_value:
		_fail("Melompati musuh memberi hadiah")
		return
	var intro = dungeon.get_node("BovianIntro")
	await intro.finished
	if not dungeon.boss_intro_finished or not is_instance_valid(dungeon.boss) or dungeon.player.process_mode == Node.PROCESS_MODE_DISABLED:
		_fail("Kontrol tidak kembali setelah cutscene")
		return
	if dungeon.debug_start_boss():
		_fail("Debug memunculkan boss kedua")
		return
	print("BOSS DEBUG AUDIT PASS: `, boss intro, no skipped rewards, control restored")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error("BOSS DEBUG AUDIT FAIL: " + message)
	get_tree().quit(1)
