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
	var class_points: Dictionary = Global.class_skill_points.duplicate()
	var quick_slots: Array = Global.quick_skills.duplicate()
	var enemies_before: Array = dungeon.enemies.duplicate()
	var attack_before: int = dungeon.player.physical_attack
	guide.debug_panel.get_node("Options/UnlockAllSkills").pressed.emit()
	if guide.debug_panel.visible or dungeon.boss_intro_started or dungeon.enemies != enemies_before:
		_fail("Buka Semua Skill mengganggu alur dungeon")
		return
	for skill_id in SkillDB.skills:
		if Global.unlocked_skills.get(skill_id, 0) != SkillDB.skills[skill_id]["max_level"]:
			_fail("Skill %s belum mencapai level maksimum" % skill_id)
			return
	if dungeon.player.physical_attack <= attack_before or Global.class_skill_points != class_points or Global.quick_skills != quick_slots:
		_fail("Buka Semua Skill gagal memperbarui pasif atau mengubah progres lain")
		return
	guide.get_node("DebugButton").pressed.emit()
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
	print("BOSS DEBUG AUDIT PASS: unlock all skills, boss intro, no skipped rewards, control restored")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error("BOSS DEBUG AUDIT FAIL: " + message)
	get_tree().quit(1)
