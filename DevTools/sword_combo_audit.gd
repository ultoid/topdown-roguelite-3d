extends Node3D

func _ready() -> void:
 await get_tree().physics_frame
 var player = $Player
 var dummy = $DummyEnemy
 $MeleeEnemy.set_physics_process(false)
 $RangedEnemy.set_physics_process(false)
 Global.equipment["main_weapon"] = "practice_sword"
 player.update_equipped_weapon()
 player.recalculate_stats()
 player.critical_chance = 0
 player.global_position = Vector3(0, 0, 1.2)
 player.last_direction = Vector3.FORWARD
 dummy.set_physics_process(false)
 var sword = player.find_child("Sword", true, false)
 if not sword or not sword.visible: return _fail("Pedang tidak terlihat saat equip")
 await get_tree().physics_frame
 # The sword can reach a target just beyond the old 1.8 m swing range.
 player.global_position = Vector3(0, 0, 2.4)
 await get_tree().physics_frame
 if not player.sword_hitbox_area.can_reach_target(dummy, player):
  return _fail("Target pada batas jangkauan pedang tidak dapat dijangkau")
 var wall := StaticBody3D.new()
 var wall_shape := CollisionShape3D.new()
 var box := BoxShape3D.new()
 box.size = Vector3(3, 3, 0.2)
 wall_shape.shape = box
 wall.add_child(wall_shape)
 add_child(wall)
 wall.global_position = Vector3(0, 1, 1.2)
 await get_tree().physics_frame
 if player.sword_hitbox_area.can_reach_target(dummy, player):
  return _fail("Pedang mengenai target di balik dinding")
 wall.queue_free()
 player.global_position = Vector3(0, 0, 1.2)
 await get_tree().physics_frame
 for i in range(1, 4):
  var hp: int = dummy.current_health
  player.attack(false)
  player.last_direction = Vector3.FORWARD
  await get_tree().create_timer(0.08).timeout
  if player.state_machine.get_current_node() != "sword_Attack%d" % i:
   return _fail("Animasi combo %d tidak diputar: %s" % [i, player.state_machine.get_current_node()])
  var position_before: float = player.state_machine.get_current_play_position()
  await get_tree().create_timer(0.12).timeout
  var position_delta: float = player.state_machine.get_current_play_position() - position_before
  var expected: float = 0.12 * player.current_attack_speed * player.current_anim_speed_ratio
  if absf(position_delta - expected) > 0.1:
   return _fail("Kecepatan animasi %d tidak sesuai timer: %.3f vs %.3f" % [i, position_delta, expected])
  var timeout := 0.0
  while player.is_attacking and timeout < 3.0:
   await get_tree().physics_frame
   timeout += 1.0 / 60.0
  if player.is_attacking or hp - dummy.current_health != player.physical_attack:
   return _fail("Serangan %d tidak mengenai target tepat sekali (%d)" % [i, hp - dummy.current_health])
 if player.combo_step != 1: return _fail("Combo tidak kembali ke awal")
 await get_tree().create_timer(0.3).timeout
 if player.state_machine.get_current_node() != "sword_Idle":
  return _fail("Idle pedang tidak aktif: %s" % player.state_machine.get_current_node())
 # A click early in each swing remains queued until the next attack begins.
 player.attack(false)
 player.last_direction = Vector3.FORWARD
 var click := InputEventAction.new()
 click.action = "basic_attack"
 click.pressed = true
 player.player_input._unhandled_input(click)
 if not player.player_input.sword_combo_queued:
  return _fail("Input combo awal tidak tersimpan")
 var elapsed := 0.0
 while player.combo_step != 3 and elapsed < 2.0:
  player.last_direction = Vector3.FORWARD
  await get_tree().physics_frame
  elapsed += 1.0 / 60.0
 if player.combo_step != 3 or not player.is_attacking:
  return _fail("Serangan kedua tidak dimulai langsung dari input tersimpan")
 player.player_input._unhandled_input(click)
 elapsed = 0.0
 while player.combo_step != 1 and elapsed < 2.0:
  player.last_direction = Vector3.FORWARD
  await get_tree().physics_frame
  elapsed += 1.0 / 60.0
 if player.combo_step != 1 or not player.is_attacking:
  return _fail("Serangan ketiga tidak dimulai langsung dari input tersimpan")
 player.player_combat.cancel_attack()
 if player.player_input.sword_combo_queued:
  return _fail("Input combo tidak dibersihkan saat serangan dibatalkan")
 Global.equipment["main_weapon"] = ""
 player.update_equipped_weapon()
 if sword.visible: return _fail("Pedang masih terlihat setelah dilepas")
 print("SWORD AUDIT PASS: equip, idle, three attacks, queued input, cancellation, one hit each, unequip")
 get_tree().quit(0)

func _fail(message: String) -> void:
 push_error("SWORD AUDIT FAIL: " + message)
 get_tree().quit(1)
