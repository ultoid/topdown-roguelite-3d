extends Node3D

@export var speed := 8.0
@export var max_distance := 8.0
var direction := Vector3.ZERO
var origin := Vector3.ZERO
var remaining := 0.0
var damage := 0
var element := "kegelapan"
var sweep := PhysicsRayQueryParameters3D.new()

func launch(from: Vector3, target: Vector3, shooter: CharacterBody3D, amount: int, attack_element: String) -> void:
 global_position = from
 origin = from
 direction = from.direction_to(target)
 damage = amount
 element = attack_element
 remaining = max_distance
 sweep.collision_mask = 1
 sweep.exclude = [shooter.get_rid()]
 sweep.hit_from_inside = true
 if direction.is_zero_approx(): queue_free()

func _physics_process(delta: float) -> void:
 var distance := minf(speed * delta, remaining)
 sweep.from = global_position
 sweep.to = global_position + direction * distance
 var hit := get_world_3d().direct_space_state.intersect_ray(sweep)
 if not hit.is_empty():
  var body := hit.collider as Node
  if body and (body.is_in_group("Player") or body.is_in_group("Ally")) and not body.get("is_dead") and body.has_method("take_damage"):
   body.take_damage(damage, origin, element, 100.0, "magic")
  queue_free()
  return
 global_position = sweep.to
 remaining -= distance
 if remaining <= 0.0: queue_free()
