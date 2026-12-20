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
 for manual_run in [false, true]:
  if not await _verify_locked_basic_attack(player, dummy, manual_run):
   return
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
 print("TARGET LEAP AUDIT PASS: run, EP, 3 m leap, target lock, wall, animation timing")
 get_tree().quit(0)

func _verify_locked_basic_attack(player, dummy, manual_run: bool) -> bool:
 player.velocity = Vector3.ZERO
 player.global_position = dummy.global_position + Vector3(0, 0, 5.5)
 await get_tree().create_timer(0.2).timeout
 player.locked_target = dummy
 player.target_lock_enabled = true
 var original_hp: int = dummy.current_health
 var sequence: int = player.player_combat._attack_seq
 await get_tree().create_timer(0.15).timeout
 if player.player_combat._attack_seq != sequence:
  _fail("Target lock memulai serangan tanpa input")
  return false

 if manual_run:
  Global.sprint_toggle_enabled = false
  Input.action_press(&"run")
  Input.action_press(&"move_up")
  await get_tree().create_timer(0.12).timeout

 var press := InputEventAction.new()
 press.action = &"basic_attack"
 press.pressed = true
 Input.parse_input_event(press)
 await get_tree().physics_frame
 var release := press.duplicate() as InputEventAction
 release.pressed = false
 Input.parse_input_event(release)
 if player.is_attacking:
  Input.action_release(&"move_up")
  Input.action_release(&"run")
  _fail("Basic attack mengayun sebelum masuk radius saat target lock aktif")
  return false

 var started := false
 for frame in range(120):
  await get_tree().physics_frame
  if not player.is_attacking:
   continue
  var distance: float = player.global_position.distance_to(dummy.global_position)
  started = distance <= 3.0 and distance > 2.6 and player.velocity.y > 0.0
  break
 Input.action_release(&"move_up")
 Input.action_release(&"run")
 if not started:
  _fail("Basic attack tidak langsung melompat saat target terkunci masuk radius")
  return false

 await get_tree().create_timer(0.9).timeout
 if dummy.current_health >= original_hp or player.player_combat._attack_seq != sequence + 1:
  _fail("Satu klik dengan target lock harus menghasilkan satu serangan yang mengenai musuh")
  return false
 if not player.target_lock_enabled or player.locked_target != dummy:
  _fail("Target lock terlepas setelah basic attack")
  return false
 player.unlock_target()
 return true

func _fail(message: String) -> void:
 push_error("TARGET LEAP AUDIT FAIL: " + message)
 get_tree().quit(1)
