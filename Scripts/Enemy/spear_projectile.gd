extends Node3D

@export var speed := 14.0
@export var lifetime := 1.8
@export_flags_3d_physics var collision_mask := 1

var direction := Vector3.ZERO
var origin := Vector3.ZERO
var time_left := 0.0
var damage := 0
var element := "netral"
var tip_offset := 0.0
var sweep := PhysicsRayQueryParameters3D.new()

@onready var spear_mesh: MeshInstance3D = $Spear

func launch(from: Vector3, target: Vector3, shooter: CharacterBody3D, amount: int, attack_element: String) -> void:
	global_position = from
	origin = from
	direction = from.direction_to(target)
	damage = amount
	element = attack_element
	time_left = lifetime
	tip_offset = spear_mesh.mesh.get_aabb().end.z * spear_mesh.scale.z
	sweep.from = from
	sweep.collision_mask = collision_mask
	sweep.hit_from_inside = true
	sweep.exclude = [shooter.get_rid()]
	if direction.is_zero_approx():
		queue_free()
		return
	var up := Vector3.RIGHT if absf(direction.dot(Vector3.UP)) > 0.99 else Vector3.UP
	look_at(from + direction, up, true)

func _physics_process(delta: float) -> void:
	var travel := direction * speed * minf(delta, time_left)
	# Sweep from the hand on release, then from the previous spear tip in flight.
	sweep.to = global_position + travel + direction * tip_offset
	var impact := get_world_3d().direct_space_state.intersect_ray(sweep)
	if not impact.is_empty():
		var body := impact.collider as Node
		if body and (body.is_in_group("Player") or body.is_in_group("Ally")) and not body.get("is_dead") and body.has_method("take_damage"):
			body.take_damage(damage, origin, element, 100.0)
		queue_free()
		return

	global_position += travel
	sweep.from = sweep.to
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
