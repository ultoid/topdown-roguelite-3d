extends Node

const DRAW_DURATION := 0.70
const AIM_SETTLE := 0.12
const RECOIL_DURATION := 0.45
const CHARGE_DURATION := 2.0
const FULL_CHARGE_MULTIPLIER := 2.0
const HEAVY_COST := 30.0
const BOW_RANGE := 15.0

enum Phase { IDLE, DRAW, AIM, RECOIL }
var phase := Phase.IDLE
var phase_time := 0.0
var charge_time := 0.0
var charged := false
var release_requested := false
var target: Node3D
var aim_direction := Vector3.FORWARD
var shot_speed := 1.0
var held_arrow: Node3D

@onready var player: CharacterBody3D = get_parent()

func _physics_process(delta: float) -> void:
 if phase == Phase.IDLE:
  if Input.is_action_just_pressed("charge_attack") and Input.is_action_pressed("charge_attack") and _weapon_is_bow():
   start_heavy()
  return
 if player.is_dead or player.is_dashing or player.is_damaged or not player.is_attacking or not _weapon_is_bow() or (player.status_manager and not player.status_manager.can_attack()):
  cancel()
  return
 if is_instance_valid(target):
  var offset: Vector3 = target.global_position - player.global_position
  offset.y = 0.0
  if not offset.is_zero_approx():
   aim_direction = offset.normalized()
   player.last_direction = aim_direction
   if player.sprite:
    player.sprite.rotation.y = atan2(-aim_direction.z, aim_direction.x) + PI / 2.0
 else:
  player._update_aim_to_mouse(true)
  aim_direction = player.last_direction
 if phase == Phase.AIM:
  _update_held_arrow()
 phase_time += delta
 if charged and phase in [Phase.DRAW, Phase.AIM] and not Input.is_action_pressed("charge_attack"):
  release_requested = true
 match phase:
  Phase.DRAW:
   if phase_time >= DRAW_DURATION / shot_speed:
    phase = Phase.AIM
    phase_time = 0.0
    _set_animation("AttackHold", 1.0)
    _show_held_arrow()
    if charged: _show_charge_bar()
  Phase.AIM:
   if charged:
    if not release_requested:
     charge_time = minf(CHARGE_DURATION, charge_time + delta)
     if is_instance_valid(player.magic_charge_bar): player.magic_charge_bar.value = charge_time
    if release_requested: _release()
   elif phase_time >= AIM_SETTLE / shot_speed:
    _release()
  Phase.RECOIL:
   if phase_time >= RECOIL_DURATION / shot_speed:
    _finish()

func can_move_while_aiming() -> bool:
 return phase == Phase.AIM and charged and not release_requested

func _weapon_is_bow() -> bool:
 var id: String = Global.equipment.get("main_weapon", "")
 return not id.is_empty() and ItemDB.get_item(id).get("weapon_type", "") == "long_bow"

func _can_start() -> bool:
 return _weapon_is_bow() and not player.is_dead and not player.is_attacking and not player.is_casting and not player.is_dashing and not player.is_jumping and not player.is_damaged and not player.is_targeting and not player.is_farming_targeting and player.targeting_cancel_cooldown <= 0.0 and not player.charge_input_consumed and not player.is_animating_skill and not player.is_spinning and (not player.status_manager or player.status_manager.can_attack())

func start_basic() -> bool:
 if not _can_start(): return false
 _start(false)
 return true

func start_heavy() -> bool:
 if not _can_start() or player.charge_attack_cooldown > 0.0: return false
 if player.current_energy < HEAVY_COST:
  player.spawn_floating_text("EP Tidak Cukup!", Color(1, 0.5, 0))
  return false
 player.current_energy -= HEAVY_COST
 player.emit_signal("energy_changed", player.current_energy, player.max_energy)
 _start(true)
 return true

func _start(is_heavy: bool) -> void:
 charged = is_heavy
 release_requested = false
 charge_time = 0.0
 phase_time = 0.0
 phase = Phase.DRAW
 target = player.locked_target if is_instance_valid(player.locked_target) else null
 player._update_aim_to_mouse(true)
 aim_direction = player.last_direction
 player.is_attacking = true
 player.is_charge_attacking = is_heavy
 shot_speed = maxf(0.1, player.attack_speed_multiplier)
 if player.status_manager: shot_speed *= player.status_manager.get_attack_speed_multiplier()
 shot_speed = maxf(0.1, shot_speed)
 player.current_attack_speed = 1.0
 player.current_anim_speed_ratio = 1.0
 _set_animation("AttackLoad", 1.0333333 * shot_speed / DRAW_DURATION)

func _set_animation(state: String, speed: float) -> void:
 if player.animation_player: player.animation_player.speed_scale = 1.0
 if player.animation_tree: player.animation_tree.set("parameters/AttackTimeScale/scale", speed)
 player.play_anim(state)

func _bow_position() -> Vector3:
 var bow := player.find_child("LongBow", true, false) as Node3D
 if is_instance_valid(bow): return bow.global_position
 return player.global_position + Vector3.UP * 0.85

func _show_held_arrow() -> void:
 if is_instance_valid(held_arrow): return
 held_arrow = preload("res://Scenes/Skills/arrow_visual.tscn").instantiate()
 held_arrow.name = "HeldArrow"
 player.add_child(held_arrow)
 held_arrow.top_level = true
 _update_held_arrow()

func _update_held_arrow() -> void:
 if not is_instance_valid(held_arrow): return
 var direction := aim_direction.normalized()
 held_arrow.global_position = _bow_position() + direction * 0.08
 held_arrow.global_rotation = Vector3(0, atan2(-direction.z, direction.x), 0)

func _clear_held_arrow() -> void:
 if is_instance_valid(held_arrow): held_arrow.queue_free()
 held_arrow = null

func _show_charge_bar() -> void:
 player.magic_charge_bar = ProgressBar.new()
 player.magic_charge_bar.min_value = 0.0
 player.magic_charge_bar.max_value = CHARGE_DURATION
 player.magic_charge_bar.value = 0.0
 player.magic_charge_bar.show_percentage = false
 player.magic_charge_bar.custom_minimum_size = Vector2(40, 6)
 var background := StyleBoxFlat.new()
 background.bg_color = Color(0.1, 0.1, 0.1, 0.8)
 var fill := StyleBoxFlat.new()
 fill.bg_color = Color(0.2, 0.8, 1.0, 1.0)
 player.magic_charge_bar.add_theme_stylebox_override("background", background)
 player.magic_charge_bar.add_theme_stylebox_override("fill", fill)
 player._get_hud_canvas().add_child(player.magic_charge_bar)

func _release() -> void:
 if is_instance_valid(player.magic_charge_bar): player.magic_charge_bar.queue_free()
 player.magic_charge_bar = null
 phase = Phase.RECOIL
 phase_time = 0.0
 # Keep the shot on the aim line as the bow hand moves during the draw.
 var origin := player.global_position + Vector3.UP * 0.85
 var direction := aim_direction.normalized()
 var reach := maxf(0.0, (_bow_position() - origin).dot(direction))
 var launch_position := origin + direction * (reach + 0.08)
 _clear_held_arrow()
 _set_animation("AttackRelease", 0.7 * shot_speed / RECOIL_DURATION)
 var arrow := preload("res://Scenes/Skills/arrow_projectile.tscn").instantiate()
 var level := get_tree().current_scene
 if not level: level = get_parent()
 level.add_child(arrow)
 arrow.global_position = launch_position
 arrow.direction = direction
 arrow.atk_elements = player.atk_elements.duplicate()
 var damage: int = player.physical_attack
 if charged:
  var charge_fraction := charge_time / CHARGE_DURATION
  var damage_multiplier := lerpf(1.0, FULL_CHARGE_MULTIPLIER, charge_fraction)
  damage = int(round(damage * damage_multiplier))
 arrow.damage = player.player_combat.apply_hit_critical(damage, arrow.atk_elements)
 arrow.max_distance = BOW_RANGE
 arrow.rotation.y = atan2(-arrow.direction.z, arrow.direction.x)
 if charged: player.charge_attack_cooldown = 1.0

func _finish() -> void:
 cancel()
 player.play_anim("Idle")

func cancel() -> void:
 if phase == Phase.IDLE: return
 _clear_held_arrow()
 phase = Phase.IDLE
 phase_time = 0.0
 charge_time = 0.0
 target = null
 if is_instance_valid(player.magic_charge_bar): player.magic_charge_bar.queue_free()
 player.magic_charge_bar = null
 player.is_attacking = false
 player.is_charge_attacking = false
 if player.animation_tree: player.animation_tree.set("parameters/AttackTimeScale/scale", 1.0)
