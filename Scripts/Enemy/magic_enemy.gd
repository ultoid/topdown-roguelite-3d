extends CharacterBody3D

const Detection := preload("res://Scripts/Enemy/enemy_detection.gd")

@export var speed := 1.6
@export var max_health := 30
@export var damage := 12
@export var element := "kegelapan"
@export var chase_radius := 10.0
@export var lose_interest_radius := 16.0
var alert_distance := 0.0
@export var leash_radius := 23.0
@export var ideal_min_dist := 3.5
@export var ideal_max_dist := 7.0
@export var attack_interval := 2.2

const CAST_DURATION := 0.45
const RELEASE_PHASE := 0.4
const Defeat := preload("res://Scripts/Enemy/enemy_defeat.gd")

var current_health: int
var is_dead := false
var player: Node3D
var combat_target: Node3D
var status_manager: StatusEffectManager
var knockback_velocity := Vector3.ZERO
var shoot_timer := 0.7
var cast_timer := 0.0
var cast_released := false
var spawn_position := Vector3.ZERO
var is_chasing := false
var hover_time := 0.0
var health_display: Node3D
var animation_player: AnimationPlayer

@onready var visuals: Node3D = $Visuals

func _ready() -> void:
 current_health = max_health
 spawn_position = global_position
 add_to_group("Enemy")
 status_manager = StatusEffectManager.new()
 add_child(status_manager)
 status_manager.setup(self)
 health_display = preload("res://Scripts/UI/enemy_health_bar.gd").new()
 add_child(health_display)
 health_display.configure(2.1, max_health)
 var players := get_tree().get_nodes_in_group("Player")
 if not players.is_empty(): player = players[0]
 animation_player = _find_animation(visuals)
 if animation_player: animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 if animation_player and animation_player.has_animation("anim0"):
  animation_player.get_animation("anim0").loop_mode = Animation.LOOP_LINEAR
  animation_player.play("anim0")

func _find_animation(node: Node) -> AnimationPlayer:
 if node is AnimationPlayer: return node
 for child in node.get_children():
  var found := _find_animation(child)
  if found: return found
 return null

func _play_idle() -> void:
 if animation_player and animation_player.has_animation("anim0"):
  animation_player.play("anim0", 0.12)

func _physics_process(delta: float) -> void:
 if is_dead: return
 hover_time += delta
 visuals.position.y = 0.25 + sin(hover_time * 2.5) * 0.1
 shoot_timer = maxf(0.0, shoot_timer - delta)
 var direction := Vector3.ZERO
 combat_target = Detection.choose_target(self, player)
 var target_valid: bool = is_instance_valid(combat_target)
 if target_valid:
  var target := combat_target
  var offset: Vector3 = target.global_position - global_position
  offset.y = 0.0
  var distance := offset.length()
  var radius := chase_radius * (0.2 if status_manager.has_effect("blind") else 1.0)
  if not is_chasing: alert_distance = 0.0
  if Detection.is_taunted_by(self, target):
   is_chasing = true
  elif Detection.within_leash(self, target, spawn_position, leash_radius) and not (target.get("status_manager") and target.status_manager.has_effect("shadow_walk")):
   is_chasing = distance <= maxf(lose_interest_radius, alert_distance) if is_chasing else distance <= radius and Detection.can_see(self, target)
  else:
   is_chasing = false
  if is_chasing:
   var forward := offset.normalized()
   if not forward.is_zero_approx(): visuals.look_at(visuals.global_position + forward, Vector3.UP)
   if distance < ideal_min_dist: direction = -forward
   elif distance > ideal_max_dist: direction = forward
   if distance <= ideal_max_dist and shoot_timer <= 0.0 and cast_timer <= 0.0 and status_manager.can_attack() and status_manager.can_cast():
    cast_timer = CAST_DURATION
    cast_released = false
    if animation_player and animation_player.has_animation("anim1"):
     animation_player.play("anim1")
    shoot_timer = attack_interval / status_manager.get_attack_speed_multiplier()
 if not is_chasing:
  var home := spawn_position - global_position
  home.y = 0.0
  if home.length() > 0.5: direction = home.normalized()
 if cast_timer > 0.0:
  if not target_valid or not status_manager.can_attack() or not status_manager.can_cast():
   cast_timer = 0.0
   if animation_player: animation_player.speed_scale = 1.0
   _play_idle()
  else:
   cast_timer = maxf(0.0, cast_timer - delta)
   var phase := 1.0 - cast_timer / CAST_DURATION
   if animation_player and animation_player.has_animation("anim1"):
    animation_player.seek(phase * animation_player.get_animation("anim1").length, true)
   if not cast_released and phase >= RELEASE_PHASE:
    cast_released = true
    _fire()
   if cast_timer <= 0.0:
    _play_idle()
 elif animation_player:
  animation_player.advance(delta)
 if not status_manager.can_move(): direction = Vector3.ZERO
 direction = status_manager.get_override_movement(direction)
 var movement := direction * speed * status_manager.get_speed_multiplier() + knockback_velocity
 velocity.x = movement.x
 velocity.z = movement.z
 velocity.y = 0.0 if is_on_floor() else velocity.y - 20.0 * delta
 knockback_velocity = knockback_velocity.move_toward(Vector3.ZERO, delta * 8.0)
 move_and_slide()

func _fire() -> void:
 var target := combat_target if is_instance_valid(combat_target) else player
 if not is_instance_valid(target): return
 var projectile := preload("res://Scenes/Skills/magic_enemy_projectile.tscn").instantiate()
 var level := get_tree().current_scene
 if not level: level = get_parent()
 level.add_child(projectile)
 var launch_position := global_position + Vector3.UP * 1.25
 var skeleton := visuals.find_child("Skeleton3D", true, false) as Skeleton3D
 if skeleton:
  var hand := skeleton.find_bone("R_te")
  if hand >= 0:
   skeleton.force_update_all_bone_transforms()
   launch_position = skeleton.to_global(skeleton.get_bone_global_pose(hand).origin)
 projectile.launch(launch_position, target.global_position + Vector3.UP * 0.9, self, damage, element)

func take_damage(amount: int, source: Vector3 = Vector3.ZERO, elements: Array = ["netral"], _force: float = 3.0) -> void:
 if is_dead: return
 var multiplier: float = Global.get_element_multiplier(elements, element)
 var final_damage := int(amount * multiplier * status_manager.get_damage_taken_multiplier())
 if final_damage <= 0:
  _damage_text("Immune!", Color.GRAY)
  return
 status_manager.handle_damage_taken()
 current_health -= final_damage
 health_display.show_damage(current_health, max_health)
 _damage_text(str(final_damage), Color(1, 0.1, 0.1) if "CRITICAL" in elements else Color.WHITE)
 cast_timer = 0.0
 if animation_player: animation_player.speed_scale = 1.0
 _play_idle()
 if source != Vector3.ZERO:
  var away := global_position - source
  away.y = 0.0
  knockback_velocity = away.normalized() * 2.0
 if current_health <= 0:
  is_dead = true
  if is_instance_valid(player) and not player.is_dead: player.enemies_killed += 1
  _drop_loot()
  Defeat.play(self, visuals, animation_player, health_display, status_manager, source)

func _drop_loot() -> void:
 var level := get_tree().current_scene
 if not level: return
 var drop_pos: Vector3 = level.to_local(global_position) if level is Node3D else global_position
 for path in ["res://Scenes/Items/exp_gem.tscn", "res://Scenes/Items/coin.tscn"]:
  if path.contains("coin") and randf() <= 0.5: continue
  var item = load(path).instantiate()
  item.position = drop_pos
  level.call_deferred("add_child", item)

func _damage_text(value: String, color: Color) -> void:
 var level := get_tree().current_scene
 if not level: return
 var label := Label3D.new()
 label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 label.no_depth_test = true
 label.pixel_size = 0.05
 label.text = value
 label.modulate = color
 level.add_child(label)
 label.global_position = global_position + Vector3.UP * 2.0
 var tween := label.create_tween()
 tween.tween_property(label, "global_position", label.global_position + Vector3.UP * 2.0, 0.6)
 tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6)
 tween.tween_callback(label.queue_free)
