extends Node3D

func _ready() -> void:
 var dungeon = $HordeDungeon
 var witch = dungeon.enemies[2]
 if not witch.animation_player or witch.animation_player.current_animation != "anim0":
  return _fail("Animasi idle Witch tidak aktif")
 for enemy in dungeon.enemies:
  if enemy != witch: enemy.set_physics_process(false)
 var player = dungeon.player
 player.set_physics_process(false)
 var original_luk: int = player.stat_luk
 player.stat_luk = 200
 player.recalculate_stats()
 if player.critical_chance != 100.0:
  return _fail("Critical chance melebihi 100 persen")
 player.stat_luk = -200
 player.recalculate_stats()
 if player.critical_chance != 0.0:
  return _fail("Critical chance di bawah nol")
 player.stat_luk = original_luk
 player.recalculate_stats()
 player.global_position = Vector3(0, 0, 30)
 witch.global_position = Vector3(2.5, 0, 30)
 witch.shoot_timer = 10.0
 await get_tree().create_timer(0.6).timeout
 if witch.global_position.x < 2.9:
  return _fail("Witch tidak menjauh")
 witch.global_position = player.global_position + Vector3(5, 0, 0)
 witch.shoot_timer = 0.0
 await get_tree().create_timer(0.2).timeout
 if witch.animation_player.current_animation != "anim1":
  return _fail("Animasi serangan Witch tidak aktif")
 if not witch.cast_released or witch.animation_player.current_animation_position < witch.RELEASE_PHASE:
  return _fail("Proyektil tidak dilepas saat animasi mengayun")
 await get_tree().create_timer(0.4).timeout
 var fired := false
 for child in get_children():
  if child.scene_file_path == "res://Scenes/Skills/magic_enemy_projectile.tscn": fired = true
 if not fired:
  return _fail("Witch tidak menembakkan proyektil")
 witch.set_physics_process(false)
 for child in get_children():
  if child.scene_file_path == "res://Scenes/Skills/magic_enemy_projectile.tscn": child.queue_free()
 player.physical_defense = 0
 player.magic_defense = 8
 player.current_health = player.max_health
 var before: int = player.current_health
 player.take_damage(12, Vector3.ZERO, "netral", 0.0, "magic")
 if before - player.current_health != 4:
  return _fail("Magic defense tidak digunakan")
 player.current_health = before
 player.take_damage(12, Vector3.ZERO, "netral", 0.0)
 if before - player.current_health != 12:
  return _fail("Physical defense berubah")
 player.current_health = before
 var projectile = preload("res://Scenes/Skills/magic_enemy_projectile.tscn").instantiate()
 add_child(projectile)
 projectile.launch(player.global_position + Vector3(0, 0.9, 4), player.global_position + Vector3.UP * 0.9, witch, 12, "netral")
 await get_tree().create_timer(0.8).timeout
 if before - player.current_health != 4 or is_instance_valid(projectile):
  return _fail("Proyektil magic tidak mengenai pemain")
 print("WITCH AUDIT PASS: retreat, projectile, physical and magic defense")
 get_tree().quit(0)

func _fail(message: String) -> void:
 push_error("WITCH AUDIT FAIL: " + message)
 get_tree().quit(1)
