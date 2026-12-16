extends Node3D

func _ready() -> void:
 var dungeon = $HordeDungeon
 var player = dungeon.player
 var aria = dungeon.get_node("Aria")
 for enemy in dungeon.enemies: enemy.set_physics_process(false)
 await get_tree().physics_frame
 player.global_position = aria.global_position + Vector3(0, 0, 5)
 if player._get_closest_interactable() == aria:
  return _fail("NPC dapat diakses dari luar jangkauan")
 player.global_position = aria.global_position + Vector3(0, 0, 1.5)
 if player._get_closest_interactable() != aria:
  return _fail("NPC tidak terdeteksi di dekat pemain")
 var visual = aria.get_node("Visuals")
 var y: float = visual.position.y
 await get_tree().create_timer(0.25).timeout
 if absf(visual.position.y - y) < 0.001:
  return _fail("NPC tidak melayang")
 player.current_health = 1
 player.current_mana = 1
 player.current_energy = 1
 var previous_camera := get_viewport().get_camera_3d()
 var player_mode: int = player.animation_tree.process_mode
 var aria_mode: int = aria.process_mode
 player._try_interact()
 var menu = get_node_or_null("AriaServices")
 if not menu or not get_tree().paused:
  return _fail("Menu NPC tidak membuka atau menjeda game")
 if get_viewport().get_camera_3d() != menu.dialogue_camera:
  return _fail("Kamera dialog tidak aktif")
 var player_position: Vector3 = player.global_position
 var survival: float = player.survival_time
 var npc_height: float = visual.position.y
 var enemy_position: Vector3 = dungeon.enemies[0].global_position
 var anim: AnimationPlayer = aria.animation_player
 var npc_anim_position: float = anim.current_animation_position
 var player_anim_position: float = player.state_machine.get_current_play_position()
 var idle_anim = dungeon.enemies[0].animation_player
 var enemy_anim_position: float = idle_anim.current_animation_position
 await get_tree().create_timer(0.3, true).timeout
 if not get_tree().paused or player.global_position != player_position or dungeon.enemies[0].global_position != enemy_position or player.survival_time != survival:
  return _fail("Dunia masih bergerak atau waktu berjalan saat dialog")
 if absf(visual.position.y - npc_height) < 0.001 or is_equal_approx(anim.current_animation_position, npc_anim_position):
  return _fail("Animasi idle atau melayang NPC berhenti saat dialog")
 if player.animation_tree.process_mode != Node.PROCESS_MODE_ALWAYS or is_equal_approx(player.state_machine.get_current_play_position(), player_anim_position):
  return _fail("Animasi idle player tidak tetap aktif saat dialog")
 if is_equal_approx(idle_anim.current_animation_position, enemy_anim_position):
  return _fail("Animasi idle musuh tidak tetap aktif saat dialog")
 menu.get_node("Panel/Margin/VBox/Options/Heal").pressed.emit()
 if player.current_health != player.max_health or player.current_mana != player.max_mana or player.current_energy != player.max_energy:
  return _fail("Heal tidak memulihkan HP, MP, dan EP")
 if Global.current_health != player.current_health or Global.current_mana != player.current_mana or Global.current_energy != player.current_energy:
  return _fail("Heal tidak menyimpan state sesi")
 menu.get_node("Panel/Margin/VBox/Options/Info").pressed.emit()
 if not menu.back_button.visible or not "Minotaur" in menu.description.text:
  return _fail("Informasi dungeon tidak ditampilkan")
 menu.back_button.pressed.emit()
 if not menu.options.visible: return _fail("Tidak kembali ke pilihan NPC")
 Global.current_class = "fighter"
 Global.equipment["main_weapon"] = "practice_sword"
 Global.quick_skills[0] = "heavy"
 var count: int = Global.inventory.get("practice_sword", 0)
 menu.get_node("Panel/Margin/VBox/Options/Class").pressed.emit()
 var class_menu = get_node_or_null("ClassChangerMenu")
 if not class_menu or not get_tree().paused:
  return _fail("Menu class tidak terbuka atau game tidak terjeda")
 if get_viewport().get_camera_3d() != menu.dialogue_camera:
  return _fail("Kamera dialog hilang saat memilih class")
 class_menu.get_node("Panel/VBoxContainer/BtnScout").pressed.emit()
 if Global.current_class != "scout" or get_tree().paused:
  return _fail("Class Scout tidak terpilih atau game masih terjeda")
 if Global.equipment["main_weapon"] != "" or Global.inventory.get("practice_sword", 0) != count + 1 or Global.quick_skills[0] != "":
  return _fail("Equipment atau quick skill tidak diperbarui saat ganti class")
 await get_tree().process_frame
 if get_viewport().get_camera_3d() != previous_camera or player.animation_tree.process_mode != player_mode or aria.process_mode != aria_mode:
  return _fail("Kamera atau mode animasi tidak dipulihkan setelah ganti class")
 player._try_interact()
 menu = get_node_or_null("AriaServices")
 if not menu: return _fail("Menu tidak dapat dibuka kembali")
 menu.get_node("Panel/Margin/VBox/Options/Close").pressed.emit()
 if get_tree().paused: return _fail("Menutup menu tidak melanjutkan game")
 if get_viewport().get_camera_3d() != previous_camera: return _fail("Kamera tidak dipulihkan setelah menutup dialog")
 print("ARIA AUDIT PASS: range, hover, heal, info, class, equipment, close")
 get_tree().quit(0)

func _fail(message: String) -> void:
 get_tree().paused = false
 push_error("ARIA AUDIT FAIL: " + message)
 get_tree().quit(1)
