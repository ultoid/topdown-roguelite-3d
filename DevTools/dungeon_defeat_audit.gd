extends Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dungeon = $HordeDungeon
	var player = dungeon.player
	await get_tree().process_frame
	if Global.has_meta("dungeon_defeat_retry_test"):
		Global.remove_meta("dungeon_defeat_retry_test")
		if dungeon.enemies.size() != 12 or player.current_health != player.max_health or dungeon.failed or dungeon.get_node("DungeonUI/Minimap").revealed.size() != 49:
			_fail("Dungeon tidak kembali ke kondisi awal")
			return
		print("DUNGEON DEFEAT AUDIT PASS: death, game over, retry, no reward")
		get_tree().quit(0)
		return
	var coins: int = player.coins
	player.take_damage(10000)
	# Lethal damage waits briefly before the death handler runs.
	await get_tree().create_timer(0.5, true).timeout
	var hud = get_node_or_null("GameOverHUD")
	if not player.is_dead or not dungeon.failed or not hud or not hud.panel.visible or not get_tree().paused:
		_fail("Layar kalah atau status dungeon tidak aktif")
		return
	if hud.btn_restart.text != "Coba Lagi" or hud.btn_resurrect.visible:
		_fail("Pilihan ulang dungeon tidak tersedia")
		return
	dungeon._on_boss_died()
	if dungeon.completed or player.coins != coins or is_instance_valid(dungeon.boss):
		_fail("Dungeon berlanjut atau memberi hadiah setelah kalah")
		return
	Global.set_meta("dungeon_defeat_retry_test", true)
	hud.btn_restart.pressed.emit()

func _fail(message: String) -> void:
	push_error("DUNGEON DEFEAT AUDIT FAIL: " + message)
	get_tree().paused = false
	get_tree().quit(1)
