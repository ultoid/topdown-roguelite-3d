extends Node3D

func _ready() -> void:
 var player = $Player
 var dummy = $DummyEnemy
 $MeleeEnemy.set_physics_process(false)
 $RangedEnemy.set_physics_process(false)
 dummy.set_physics_process(false)
 Global.equipment["main_weapon"] = "practice_sword"
 player.update_equipped_weapon()
 player.global_position = Vector3(0, 0, 6)
 await get_tree().create_timer(0.2).timeout
 if player.player_combat._find_leap_target(3.0) != null:
  return _fail("Target di luar 3 meter dipilih")
 var original_hp: int = dummy.current_health
 var energy: float = player.current_energy
 player.locked_target = dummy
 await get_tree().create_timer(0.25).timeout
 if not player.player_movement.auto_target_running or player.velocity.length() < player.walk_speed * 1.4:
  return _fail("Pemain tidak berlari menuju target")
 if player.current_energy >= energy:
  return _fail("Lari otomatis tidak mengonsumsi EP")
 var max_height: float = player.global_position.y
 var attack_started := false
 var elapsed := 0.0
 while elapsed < 2.0:
  await get_tree().physics_frame
  elapsed += 1.0 / 60.0
  max_height = maxf(max_height, player.global_position.y)
  if player.is_attacking: attack_started = true
  if attack_started and not player.is_attacking: break
 if not attack_started or max_height < 0.04:
  return _fail("Lompatan basic attack tidak terjadi pada target")
 if dummy.current_health >= original_hp:
  return _fail("Lompatan tidak menghasilkan hit pada target")
 player.player_combat.cancel_attack()
 player.locked_target = null
 player.velocity = Vector3.ZERO
 player.global_position = Vector3(0, 0, 2.8)
 await get_tree().create_timer(0.2).timeout
 var wall := StaticBody3D.new()
 var shape := CollisionShape3D.new()
 var box := BoxShape3D.new()
 box.size = Vector3(3, 3, 0.2)
 shape.shape = box
 wall.add_child(shape)
 add_child(wall)
 wall.global_position = Vector3(0, 1, 1.4)
 await get_tree().physics_frame
 if player.player_combat._find_leap_target(3.0) != null:
  return _fail("Lompatan menargetkan musuh di balik dinding")
 wall.queue_free()
 await get_tree().physics_frame
 player.global_position = Vector3(0, 0, 1.0)
 player.velocity = Vector3.ZERO
 await get_tree().create_timer(0.2).timeout
 player.attack(false)
 await get_tree().create_timer(0.16).timeout
 var elapsed_anim: float = player.state_machine.get_current_play_position()
 var expected: float = 0.16 * player.current_attack_speed * player.current_anim_speed_ratio
 if absf(elapsed_anim - expected) > 0.12:
  return _fail("Kecepatan animasi tidak sesuai timer: %.3f vs %.3f" % [elapsed_anim, expected])
 print("TARGET LEAP AUDIT PASS: run, EP, 3 m leap, wall, animation timing")
 get_tree().quit(0)

func _fail(message: String) -> void:
 push_error("TARGET LEAP AUDIT FAIL: " + message)
 get_tree().quit(1)
