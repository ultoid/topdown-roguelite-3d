extends Area3D
class_name ArrowProjectile

@export var speed: float = 75.0 # 270 km/h = 75 m/s
@export var damage: int = 10
@export var max_distance: float = 10.0

var direction: Vector3 = Vector3.ZERO
var roll_critical: Callable
var atk_elements: Array = ["netral"]
var distance_traveled: float = 0.0

@onready var sweep: ShapeCast3D = $Sweep

func _ready():
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	for player in get_tree().get_nodes_in_group("Player"):
		if player is CollisionObject3D:
			sweep.add_exception(player)

func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	var step := (direction * speed * delta).limit_length(maxf(0.0, max_distance - distance_traveled))
	# Sweep the full travel step so a fast arrow cannot skip a narrow hurtbox.
	sweep.target_position = sweep.to_local(sweep.global_position + step)
	sweep.force_shapecast_update()
	var target: Node
	for i in sweep.get_collision_count():
		var collider := sweep.get_collider(i) as Node
		if not collider:
			continue
		if collider is StaticBody3D or collider is GridMap or collider is CSGShape3D:
			queue_free()
			return
		if collider is EnemyHurtbox:
			target = collider.enemy
		elif collider.is_in_group("Enemy"):
			target = collider
	if is_instance_valid(target):
		_deal_damage(target)
		return
	global_position += step
	distance_traveled += step.length()
	
	if distance_traveled >= max_distance:
		queue_free()

func _on_body_entered(body):
	if body.is_in_group("Enemy"):
		_deal_damage(body)
	elif body is GridMap or body is StaticBody3D or body is CSGShape3D:
		queue_free()

func _on_area_entered(area):
	var parent = area.get_parent()
	if parent and parent.is_in_group("Enemy"):
		_deal_damage(parent)

func _deal_damage(enemy_node):
	if not is_queued_for_deletion() and enemy_node.has_method("take_damage"):
		queue_free()
		var hit_elements := atk_elements.duplicate()
		var hit_damage: int = roll_critical.call(damage, hit_elements) if roll_critical.is_valid() else damage
		var hurtbox := enemy_node.get_node_or_null("Hurtbox") as EnemyHurtbox
		if hurtbox:
			if not hurtbox.receive_hit(hit_damage, global_position, hit_elements):
				return
		else:
			enemy_node.take_damage(hit_damage, global_position, hit_elements)
		
		preload("res://Scripts/Enemy/enemy_detection.gd").alert_from_projectile(enemy_node)
		var players = get_tree().get_nodes_in_group("Player")
		if players.size() > 0:
			var player = players[0]
			if player.has_method("apply_camera_shake"):
				player.apply_camera_shake(2.0, 0.1)
