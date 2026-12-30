extends Node3D

func _ready() -> void:
 var player = $Player
 var target = $DummyEnemy
 $MeleeEnemy.set_physics_process(false)
 $RangedEnemy.set_physics_process(false)
 $BossEnemy.set_physics_process(false)
 target.set_physics_process(false)
 player.global_position = Vector3(0, 0, 4)
 target.global_position = Vector3.ZERO
 Global.current_class = "scout"
 Global.equipment["main_weapon"] = "practice_long_bow"
 player.update_equipped_weapon()
 player.recalculate_stats()
 player.critical_chance = 0.0
 await get_tree().create_timer(0.15).timeout
 var bow = player.find_child("LongBow", true, false)
 var sword = player.find_child("Sword", true, false)
 if not bow.visible or sword.visible: return _fail("Visual equip busur tidak sesuai")
 if not bow.scale.is_equal_approx(Vector3.ONE * 0.75) or not is_equal_approx(bow.rotation.z, -PI / 2.0):
  return _fail("Ukuran atau orientasi busur tidak sesuai")
 var mesh = bow.find_child("w0812", true, false) as MeshInstance3D
 var material := mesh.material_override as StandardMaterial3D
 if not material or not material.albedo_texture or material.emission_enabled:
  return _fail("Tekstur busur tidak terpasang")
 var base_damage: int = player.physical_attack
 var hp: int = target.current_health
 player.locked_target = target
 if not player.bow_combat.start_basic(): return _fail("Basic tidak dimulai")
 if is_instance_valid(player.bow_combat.aim_indicator): return _fail("Basic memunculkan indikator heavy")
 if not is_equal_approx(player.bow_combat.shot_speed, 1.4): return _fail("Attack speed dasar Scout tidak dipakai")
 player.locked_target = null
 target.global_position.x = 1.0
 Input.action_press("move_right")
 await get_tree().create_timer(0.1).timeout
 if Vector2(player.velocity.x, player.velocity.z).length() > 0.05:
  return _fail("Pemain bergerak saat basic draw")
 Input.action_release("move_right")
 var dir: Vector3 = (target.global_position - player.global_position).normalized()
 var expected_angle: float = atan2(-dir.z, dir.x) + PI / 2.0
 if absf(angle_difference(player.sprite.rotation.y, expected_angle)) > 0.05:
  return _fail("Karakter tidak menghadap target yang bergerak")
 target.global_position.x = 0.0
 await get_tree().create_timer(0.3).timeout
 if player.bow_combat.phase != player.bow_combat.Phase.DRAW or player.state_machine.get_current_node() != "longbow_AttackLoad":
  return _fail("Animasi draw basic tidak aktif")
 var reached_aim := false
 for i in 120:
  if player.bow_combat.phase == player.bow_combat.Phase.AIM:
   reached_aim = true
   break
  await get_tree().physics_frame
 if not reached_aim or player.get_anim_state("AttackHold") != "longbow_AttackHold":
  return _fail("Animasi aim basic tidak aktif")
 await get_tree().create_timer(0.8).timeout
 if hp - target.current_health != base_damage or player.is_attacking:
  return _fail("Basic gagal memberi satu hit: %d expected %d" % [hp - target.current_health, base_damage])
 player.critical_chance = 100.0
 hp = target.current_health
 player.locked_target = target
 if not player.bow_combat.start_basic(): return _fail("Uji critical basic tidak dimulai")
 player.locked_target = null
 await get_tree().create_timer(1.4).timeout
 if hp - target.current_health != int(base_damage * player.critical_damage_multiplier):
  return _fail("Basic tidak memakai pengali critical")
 player.charge_attack_cooldown = 0.0
 player.current_energy = player.max_energy
 player.locked_target = target
 Input.action_press("charge_attack")
 var ep: float = player.current_energy
 if not player.bow_combat.start_heavy(): return _fail("Heavy tidak dimulai")
 player.locked_target = null
 if ep - player.current_energy != 30.0: return _fail("Biaya heavy bukan 30 EP")
 var indicator: Node3D = player.bow_combat.aim_indicator
 if not is_instance_valid(indicator) or not is_equal_approx(indicator.global_basis.z.length(), 15.0):
  return _fail("Indikator draw tidak mulai dari 15 meter")
 hp = target.current_health
 await get_tree().create_timer(0.2).timeout
 if player.bow_combat.phase != player.bow_combat.Phase.DRAW or indicator.global_basis.z.length() <= 15.0:
  return _fail("Indikator tidak memanjang saat tombol ditahan dari awal draw")
 await get_tree().create_timer(0.9).timeout
 if player.bow_combat.phase != player.bow_combat.Phase.AIM or not is_instance_valid(player.magic_charge_bar):
  return _fail("Bar charge dan aim tidak aktif")
 if target.current_health != hp: return _fail("Panah keluar saat tombol masih ditahan")
 if not is_instance_valid(player.bow_combat.held_arrow): return _fail("Panah tidak terlihat saat aim")
 if player.bow_combat.held_arrow.global_position.distance_to(bow.global_position) > 0.2:
  return _fail("Panah aim tidak berada di busur")
 var before_move: Vector3 = player.global_position
 Input.action_press("move_right")
 await get_tree().create_timer(0.15).timeout
 var horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
 if absf(horizontal_speed - player.walk_speed * 0.5) > 0.1 or player.global_position.distance_to(before_move) < 0.05:
  return _fail("Gerak saat aim tidak memakai 50 persen kecepatan jalan")
 Input.action_release("move_right")
 var expected_range := lerpf(15.0, 22.5, player.bow_combat.charge_time / 2.0)
 if not is_equal_approx(indicator.global_basis.z.length(), expected_range):
  return _fail("Panjang indikator tidak sesuai charge")
 var origin_error: float = indicator.global_position.distance_to(player.bow_combat._arrow_launch_position())
 if origin_error > 0.05 or not (-indicator.global_basis.z.normalized()).is_equal_approx(player.bow_combat._arrow_direction()):
  return _fail("Indikator tidak mengikuti posisi dan arah bidikan (selisih posisi %.3f m)" % origin_error)
 await get_tree().create_timer(2.1).timeout
 if not is_equal_approx(player.bow_combat.charge_time, 2.0): return _fail("Charge tidak dibatasi pada penuh")
 if not is_equal_approx(indicator.global_basis.z.length(), 22.5): return _fail("Indikator penuh tidak berhenti di 22,5 meter")
 Input.action_release("charge_attack")
 await get_tree().create_timer(0.8).timeout
 var critical_full_charge := int(base_damage * 2 * player.critical_damage_multiplier)
 if hp - target.current_health != critical_full_charge:
  return _fail("Damage critical charge penuh salah: %d expected %d" % [hp - target.current_health, critical_full_charge])
 if player.is_attacking or is_instance_valid(player.magic_charge_bar) or is_instance_valid(player.bow_combat.held_arrow) or is_instance_valid(player.bow_combat.aim_indicator):
  return _fail("State charge atau panah aim tidak dibersihkan")
 # Intermediate charge damage follows the bar proportion.
 player.critical_chance = 0.0
 player.charge_attack_cooldown = 0.0
 player.current_energy = player.max_energy
 player.locked_target = target
 Input.action_press("charge_attack")
 if not player.bow_combat.start_heavy(): return _fail("Heavy charge sebagian tidak dimulai")
 player.locked_target = null
 hp = target.current_health
 await get_tree().create_timer(1.0).timeout
 var partial_charge: float = player.bow_combat.charge_time
 var expected_damage := int(round(base_damage * (1.0 + partial_charge / 2.0)))
 Input.action_release("charge_attack")
 await get_tree().create_timer(0.8).timeout
 if partial_charge < 0.7 or partial_charge > 1.3 or hp - target.current_health != expected_damage:
  return _fail("Damage charge sebagian tidak sesuai isi bar")
 # Releasing during draw retains only the charge accumulated before release.
 player.charge_attack_cooldown = 0.0
 player.current_energy = player.max_energy
 player.locked_target = target
 Input.action_press("charge_attack")
 if not player.bow_combat.start_heavy(): return _fail("Heavy pelepasan awal tidak dimulai")
 player.locked_target = null
 hp = target.current_health
 await get_tree().create_timer(0.2).timeout
 var quick_charge: float = player.bow_combat.charge_time
 var quick_damage := roundi(base_damage * (1.0 + quick_charge / 2.0))
 Input.action_release("charge_attack")
 await get_tree().create_timer(0.08).timeout
 if is_instance_valid(player.bow_combat.aim_indicator) or not is_equal_approx(player.bow_combat.charge_time, quick_charge):
  return _fail("Lepas saat draw tidak mengunci charge dan menyembunyikan indikator")
 await get_tree().create_timer(1.3).timeout
 if quick_charge <= 0.0 or hp - target.current_health != quick_damage:
  return _fail("Damage lepas awal tidak memakai charge saat tombol dilepas")
 # Arrow collision prevents damage through walls.
 var wall := StaticBody3D.new()
 var collision := CollisionShape3D.new()
 var box := BoxShape3D.new()
 box.size = Vector3(4, 3, 0.2)
 collision.shape = box
 wall.add_child(collision)
 add_child(wall)
 wall.global_position = Vector3(0, 1, 2)
 await get_tree().physics_frame
 hp = target.current_health
 player.locked_target = target
 if not player.bow_combat.start_basic(): return _fail("Basic kedua tidak dimulai")
 player.locked_target = null
 await get_tree().create_timer(1.5).timeout
 if target.current_health != hp: return _fail("Panah menembus dinding")
 wall.queue_free()
 player.charge_attack_cooldown = 0.0
 player.current_energy = 0
 if player.bow_combat.start_heavy(): return _fail("Heavy dimulai tanpa EP")
 player.current_energy = player.max_energy
 player.locked_target = target
 Input.action_press("charge_attack")
 if not player.bow_combat.start_heavy(): return _fail("Heavy kedua tidak dimulai")
 player.locked_target = null
 player.player_combat.cancel_attack()
 Input.action_release("charge_attack")
 hp = target.current_health
 await get_tree().create_timer(1.1).timeout
 if target.current_health != hp or player.bow_combat.phase != player.bow_combat.Phase.IDLE or is_instance_valid(player.bow_combat.aim_indicator):
  return _fail("Heavy yang dibatalkan tetap menembak")
 # The moving projectile starts exactly where the held arrow was placed.
 player.charge_attack_cooldown = 0.0
 player.current_energy = player.max_energy
 player.locked_target = target
 Input.action_press("charge_attack")
 if not player.bow_combat.start_heavy(): return _fail("Uji posisi panah tidak dimulai")
 player.locked_target = null
 for i in 120:
  if player.bow_combat.phase == player.bow_combat.Phase.AIM: break
  await get_tree().physics_frame
 player.bow_combat._update_held_arrow()
 var expected_origin: Vector3 = player.bow_combat.held_arrow.global_position
 player.bow_combat.charge_time = 2.0
 player.bow_combat._release()
 var projectile: ArrowProjectile = null
 for child in get_children():
  if child.scene_file_path == "res://Scenes/Skills/arrow_projectile.tscn": projectile = child
 if not projectile or projectile.global_position.distance_to(expected_origin) > 0.001:
  return _fail("Proyektil tidak dimulai dari panah di busur")
 if projectile.damage != base_damage * 2 or "CRITICAL" in projectile.atk_elements:
  return _fail("Damage charge penuh tanpa critical harus 2x")
 if not is_equal_approx(projectile.max_distance, 22.5):
  return _fail("Proyektil charge penuh harus punya jangkauan 22,5 meter")
 projectile.queue_free()
 Input.action_release("charge_attack")
 player.player_combat.cancel_attack()
 await get_tree().create_timer(0.1).timeout
 # The charged arrow can reach an enemy beyond the basic arrow's travel limit.
 player.global_position = Vector3(3.5, 0, 7.0)
 target.global_position = Vector3(3.5, 0, -13.0)
 await get_tree().create_timer(0.15).timeout
 hp = target.current_health
 player.locked_target = target
 if not player.bow_combat.start_basic(): return _fail("Uji batas jangkauan basic tidak dimulai")
 player.locked_target = null
 await get_tree().create_timer(1.4).timeout
 if target.current_health != hp: return _fail("Basic mencapai target pada jarak 20 meter")
 player.charge_attack_cooldown = 0.0
 player.current_energy = player.max_energy
 player.locked_target = target
 Input.action_press("charge_attack")
 if not player.bow_combat.start_heavy(): return _fail("Uji jangkauan charge penuh tidak dimulai")
 player.locked_target = null
 await get_tree().create_timer(2.1).timeout
 Input.action_release("charge_attack")
 await get_tree().create_timer(0.85).timeout
 if hp - target.current_health != base_damage * 2: return _fail("Heavy charge penuh tidak mengenai target pada jarak 20 meter")
 # The heavy input is detected by the bow controller itself.
 player.charge_attack_cooldown = 0.0
 player.current_energy = player.max_energy
 Input.action_press("charge_attack")
 player.bow_combat._physics_process(0.0)
 if player.bow_combat.phase != player.bow_combat.Phase.DRAW:
  return _fail("Input klik kanan tidak memulai draw: phase=%s can=%s pressed=%s just=%s cooldown=%s" % [player.bow_combat.phase, player.bow_combat._can_start(), Input.is_action_pressed("charge_attack"), Input.is_action_just_pressed("charge_attack"), player.charge_attack_cooldown])
 Input.action_release("charge_attack")
 player.player_combat.cancel_attack()
 Global.equipment["main_weapon"] = ""
 player.update_equipped_weapon()
 if bow.visible: return _fail("Busur tetap terlihat setelah dilepas")
 print("BOW AUDIT PASS: equip, draw, aim movement, charge indicator, 22.5 m range, 2x damage, critical and cancellation")
 get_tree().quit(0)

func _fail(message: String) -> void:
 push_error("BOW AUDIT FAIL: " + message)
 get_tree().quit(1)
