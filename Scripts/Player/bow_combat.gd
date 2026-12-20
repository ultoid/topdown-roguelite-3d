extends Node

const DRAW_DURATION := 0.70
const AIM_SETTLE := 0.12
const RECOIL_DURATION := 0.45
const CHARGE_DURATION := 2.0
const FULL_CHARGE_MULTIPLIER := 2.0
const HEAVY_COST := 30.0
const BOW_RANGE := 15.0
const FULL_CHARGE_RANGE_MULTIPLIER := 1.5
const WeaponFeedback := preload("res://Scripts/Skills/weapon_feedback.gd")
const BowAimIndicator := preload("res://Scripts/Skills/bow_aim_indicator.gd")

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
var charge_glow: MeshInstance3D
var aim_indicator: BowAimIndicator

@onready var player: CharacterBody3D = get_parent()

func _ready() -> void:
 # Follow the bow after this frame's animation updates the hand attachment.
 process_priority = 10

func _process(_delta: float) -> void:
 _update_held_arrow()
 _update_aim_indicator()

func _physics_process(delta: float) -> void:
 if phase == Phase.IDLE:
  if Input.is_action_just_pressed("charge_attack") and Input.is_action_pressed("charge_attack") and _weapon_is_bow():
   start_heavy()
  return
 if player.is_dead or player.is_dashing or player.is_damaged or not player.is_attacking or not _weapon_is_bow() or (player.status_manager and not player.status_manager.can_attack()):
  cancel()
  return
 if not release_requested or phase == Phase.RECOIL:
  _update_aim()
 phase_time += delta
 if charged and phase in [Phase.DRAW, Phase.AIM] and not release_requested:
  if Input.is_action_pressed("charge_attack"):
   _advance_charge(delta)
  else:
   release_requested = true
   _clear_charge_display()
 match phase:
  Phase.DRAW:
   if phase_time >= DRAW_DURATION / shot_speed:
    phase = Phase.AIM
    phase_time = 0.0
    _set_animation("AttackHold", 1.0)
    _show_held_arrow()
  Phase.AIM:
   if charged:
    if release_requested: _release()
   elif phase_time >= AIM_SETTLE / shot_speed:
    _release()
  Phase.RECOIL:
   if phase_time >= RECOIL_DURATION / shot_speed:
    _finish()

func _update_aim() -> void:
 if player.target_lock_enabled or not player.is_live_target(target):
  player._update_aim_to_mouse(true)
  aim_direction = player.last_direction
  return
 var offset: Vector3 = target.global_position - player.global_position
 offset.y = 0.0
 if not offset.is_zero_approx():
  aim_direction = offset.normalized()
  player.last_direction = aim_direction
  if player.sprite:
   player.sprite.rotation.y = atan2(-aim_direction.z, aim_direction.x) + PI / 2.0

func _advance_charge(delta: float) -> void:
 var was_full := charge_time >= CHARGE_DURATION
 charge_time = minf(CHARGE_DURATION, charge_time + delta)
 var charge_fraction := _charge_fraction()
 if is_instance_valid(player.magic_charge_bar):
  player.magic_charge_bar.value = charge_time
 if is_instance_valid(charge_glow):
  WeaponFeedback.update_charge_glow(charge_glow, charge_fraction)
 if not was_full and charge_time >= CHARGE_DURATION and get_tree().current_scene:
  WeaponFeedback.charge_ready(get_tree().current_scene, _arrow_launch_position())

func _charge_fraction() -> float:
 return clampf(charge_time / CHARGE_DURATION, 0.0, 1.0)

func _charged_range(charge_fraction: float) -> float:
 return BOW_RANGE * lerpf(1.0, FULL_CHARGE_RANGE_MULTIPLIER, charge_fraction)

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
 target = player.locked_target if not player.target_lock_enabled and player.is_live_target(player.locked_target) else null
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
 if charged:
  _show_charge_bar()
  aim_indicator = BowAimIndicator.new()
  aim_indicator.name = "BowAimIndicator"
  aim_indicator.top_level = true
  player.add_child(aim_indicator)
  _update_aim_indicator()

func _set_animation(state: String, speed: float) -> void:
 if player.animation_player: player.animation_player.speed_scale = 1.0
 if player.animation_tree: player.animation_tree.set("parameters/AttackTimeScale/scale", speed)
 player.play_anim(state)

func _bow_position() -> Vector3:
 var bow := player.find_child("LongBow", true, false) as Node3D
 if is_instance_valid(bow):
  var hand := bow.get_parent() as BoneAttachment3D
  var skeleton: Skeleton3D = player.general_skeleton
  if hand and skeleton and hand.bone_idx >= 0:
   return skeleton.to_global(skeleton.get_bone_global_pose(hand.bone_idx) * bow.position)
  return bow.global_position
 return player.global_position + Vector3.UP * 0.85

func _arrow_direction() -> Vector3:
 var direction := Vector3(aim_direction.x, 0.0, aim_direction.z).normalized()
 return Vector3.FORWARD if direction.is_zero_approx() else direction

func _arrow_launch_position() -> Vector3:
 return _bow_position() + _arrow_direction() * 0.08

func _update_aim_indicator() -> void:
 if is_instance_valid(aim_indicator):
  var charge_fraction := _charge_fraction()
  aim_indicator.point_along(_arrow_launch_position(), _arrow_direction(), _charged_range(charge_fraction), charge_fraction)

func _show_held_arrow() -> void:
 if is_instance_valid(held_arrow): return
 held_arrow = preload("res://Scenes/Skills/arrow_visual.tscn").instantiate()
 held_arrow.name = "HeldArrow"
 player.add_child(held_arrow)
 held_arrow.top_level = true
 _update_held_arrow()
 if charged:
  charge_glow = WeaponFeedback.charge_glow(held_arrow, WeaponFeedback.WIND)
  charge_glow.position.x = 0.33
  WeaponFeedback.update_charge_glow(charge_glow, _charge_fraction())

func _update_held_arrow() -> void:
 if not is_instance_valid(held_arrow): return
 var direction := _arrow_direction()
 held_arrow.global_position = _arrow_launch_position()
 held_arrow.global_rotation = Vector3(0, atan2(-direction.z, direction.x), 0)

func _clear_held_arrow() -> void:
 if is_instance_valid(held_arrow): held_arrow.queue_free()
 held_arrow = null
 charge_glow = null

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

func _clear_charge_display() -> void:
 if is_instance_valid(aim_indicator):
  aim_indicator.hide()
  aim_indicator.queue_free()
 aim_indicator = null
 if is_instance_valid(player.magic_charge_bar): player.magic_charge_bar.queue_free()
 player.magic_charge_bar = null

func _release() -> void:
 _clear_charge_display()
 phase = Phase.RECOIL
 phase_time = 0.0
 var launch_position := _arrow_launch_position()
 _clear_held_arrow()
 _set_animation("AttackRelease", 0.7 * shot_speed / RECOIL_DURATION)
 var arrow := preload("res://Scenes/Skills/arrow_projectile.tscn").instantiate() as ArrowProjectile
 var level := get_tree().current_scene
 if not level: level = get_parent()
 arrow.direction = _arrow_direction()
 arrow.atk_elements = player.atk_elements.duplicate()
 var damage: int = player.physical_attack
 var charge_fraction := _charge_fraction()
 if charged:
  var damage_multiplier := lerpf(1.0, FULL_CHARGE_MULTIPLIER, charge_fraction)
  damage = int(round(damage * damage_multiplier))
 arrow.damage = player.player_combat.apply_hit_critical(damage, arrow.atk_elements)
 arrow.max_distance = _charged_range(charge_fraction) if charged else BOW_RANGE
 arrow.feedback_strength = lerpf(0.98, 1.66, charge_fraction) if charged else 0.72
 arrow.position = level.to_local(launch_position) if level is Node3D else launch_position
 arrow.rotation.y = atan2(-arrow.direction.z, arrow.direction.x)
 level.add_child(arrow)
 WeaponFeedback.launch(level, launch_position, arrow.direction, arrow.feedback_strength, true)
 if charged:
  player.apply_camera_shake(arrow.feedback_strength * 1.7, 0.07)
  player.charge_attack_cooldown = 1.0

func _finish() -> void:
 cancel()
 player.play_anim("Idle")

func cancel() -> void:
 if phase == Phase.IDLE: return
 _clear_held_arrow()
 _clear_charge_display()
 phase = Phase.IDLE
 phase_time = 0.0
 charge_time = 0.0
 target = null
 player.is_attacking = false
 player.is_charge_attacking = false
 if player.animation_tree: player.animation_tree.set("parameters/AttackTimeScale/scale", 1.0)
