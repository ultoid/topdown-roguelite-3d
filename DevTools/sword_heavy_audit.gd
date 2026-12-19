extends Node3D

func _ready() -> void:
 var player = $Player
 var front = $DummyEnemy
 $MeleeEnemy.set_physics_process(false)
 $RangedEnemy.set_physics_process(false)
 $BossEnemy.set_physics_process(false)
 Global.equipment["main_weapon"] = "practice_sword"
 player.update_equipped_weapon()
 player.recalculate_stats()
 player.critical_chance = 0.0
 player.global_position = Vector3(0, 0, 0)
 front.global_position = Vector3(0, 0, -1.5)
 front.set_physics_process(false)
 front.collision_layer = 0
 var side = preload("res://Scenes/Entities/Enemies/dummy_enemy.tscn").instantiate()
 var behind = preload("res://Scenes/Entities/Enemies/dummy_enemy.tscn").instantiate()
 add_child(side)
 add_child(behind)
 side.global_position = Vector3(1.4, 0, 0)
 behind.global_position = Vector3(0, 0, 1.3)
 side.set_physics_process(false)
 behind.set_physics_process(false)
 side.collision_layer = 0
 behind.collision_layer = 0
 await get_tree().create_timer(0.15).timeout
 var start: Vector3 = player.global_position
 var initial = [front.current_health, side.current_health, behind.current_health]
 player.attack(true)
 player.last_direction = Vector3.FORWARD
 await get_tree().create_timer(0.15).timeout
 if player.state_machine.get_current_node() != "sword_HeavyAttack":
  return _fail("Animasi heavy pedang tidak aktif")
 await get_tree().create_timer(1.5).timeout
 if player.global_position.distance_to(start) < 1.5:
  return _fail("Heavy attack tidak menerjang")
 for i in 3:
  var dummy = [front, side, behind][i]
  if initial[i] - dummy.current_health != player.physical_attack * 2:
   return _fail("Target %d tidak menerima tepat satu hit area: %d" % [i, initial[i] - dummy.current_health])
 # An obstacle must prevent both forward motion and area damage across it.
 player.global_position = Vector3(0, 0, 0)
 player.velocity = Vector3.ZERO
 front.global_position = Vector3(0, 0, -2.0)
 side.global_position = Vector3(10, 0, 0)
 behind.global_position = Vector3(10, 0, 1)
 var wall := StaticBody3D.new()
 var collision := CollisionShape3D.new()
 var box := BoxShape3D.new()
 box.size = Vector3(6, 3, 0.2)
 collision.shape = box
 wall.add_child(collision)
 add_child(wall)
 wall.global_position = Vector3(0, 1, -0.8)
 await get_tree().create_timer(0.2).timeout
 var hp: int = front.current_health
 player.attack(true)
 player.last_direction = Vector3.FORWARD
 await get_tree().create_timer(1.5).timeout
 if front.current_health != hp or player.global_position.z < -0.85:
  return _fail("Serangan atau gerakan menembus dinding")
 wall.queue_free()
 player.global_position = Vector3(0, 0, 0)
 player.velocity = Vector3.ZERO
 player.knockback_velocity = Vector3.ZERO
 front.global_position = Vector3(0, 0, -1.5)
 player.current_energy = player.max_energy
 player.charge_attack_cooldown = 0.0
 await get_tree().create_timer(0.15).timeout
 var before_ep: float = player.current_energy
 Input.action_press("charge_attack")
 player.player_movement._physics_process(1.0 / 60.0)
 if not player.is_attacking or not player.is_charge_attacking or player.current_energy > before_ep - 29.0:
  return _fail("Input heavy attack: attacking=%s charge=%s EP=%s before=%s pressed=%s" % [player.is_attacking, player.is_charge_attacking, player.current_energy, before_ep, Input.is_action_just_pressed("charge_attack")])
 var before_cancel_hp: int = front.current_health
 player.player_combat.cancel_attack()
 Input.action_release("charge_attack")
 await get_tree().create_timer(0.5).timeout
 if player.is_attacking or player.is_charge_attacking or front.current_health != before_cancel_hp:
  return _fail("Serangan yang dibatalkan masih aktif atau memberi damage")
 player.global_position = Vector3.ZERO
 player.velocity = Vector3.ZERO
 front.global_position = Vector3(0, 0, -1.5)
 player.critical_chance = 100.0
 await get_tree().physics_frame
 hp = front.current_health
 player.attack(true)
 player.last_direction = Vector3.FORWARD
 await get_tree().create_timer(1.5).timeout
 if hp - front.current_health != int(player.physical_attack * 2 * player.critical_damage_multiplier):
  return _fail("Heavy pedang tidak memakai pengali critical")
 print("SWORD HEAVY AUDIT PASS: animation, forward movement, area hit once, critical, wall, EP and cancel")
 get_tree().quit(0)

func _fail(message: String) -> void:
 push_error("SWORD HEAVY AUDIT FAIL: " + message)
 get_tree().quit(1)
