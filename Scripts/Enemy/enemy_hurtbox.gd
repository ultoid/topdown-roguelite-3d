extends Area3D
class_name EnemyHurtbox

const MELEE_HALF_ANGLE := deg_to_rad(70.0)
const MELEE_HEIGHT_TOLERANCE := 0.6

enum DamageType { PHYSICAL, MAGIC }

@export var torso: CollisionShape3D
@export var skeleton: Skeleton3D
@export var torso_bone: StringName
@export var torso_height_offset := 0.0
@export_range(0.0, 1.0) var physical_damage_reduction := 0.0
@export_range(0.0, 1.0) var magic_damage_reduction := 0.0

var is_active: bool = true
var damage_multiplier: float = 1.0

var enemy: Node = null
var torso_bone_index := -1

func _ready():
	collision_layer = 4
	collision_mask = 0
	
	# Cari node yang memiliki method take_damage (parent)
	var curr = get_parent()
	while curr != null:
		if curr.has_method("take_damage"):
			enemy = curr
			break
		curr = curr.get_parent()
	if skeleton and torso:
		torso_bone_index = skeleton.find_bone(torso_bone)
	set_physics_process(torso_bone_index >= 0)
	_physics_process(0.0)

func _physics_process(_delta: float) -> void:
	if torso_bone_index >= 0:
		torso.global_position = _torso_center()

func _torso_center() -> Vector3:
	var bone_position := skeleton.get_bone_global_pose(torso_bone_index).origin
	return skeleton.to_global(bone_position) + Vector3.UP * torso_height_offset

static func melee_contacts(target: Node3D, origin: Vector3, forward: Vector3, reach: float) -> PackedVector3Array:
	var contacts := PackedVector3Array()
	var hurtbox := target.get_node_or_null("Hurtbox") as EnemyHurtbox
	if hurtbox:
		for child in hurtbox.get_children():
			if child is CollisionShape3D:
				var center: Vector3 = child.global_position
				if child == hurtbox.torso and hurtbox.torso_bone_index >= 0:
					center = hurtbox._torso_center()
				var point: Variant = _shape_contact(child, center, origin, forward, reach)
				if point != null:
					contacts.append(point)
	else:
		var collider := target.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if collider:
			var point: Variant = _shape_contact(collider, collider.global_position, origin, forward, reach)
			if point != null:
				contacts.append(point)
		else:
			var point: Variant = _contact_at_height(target.global_position + Vector3.UP, 0.0, 0.6, origin, forward, reach)
			if point != null:
				contacts.append(point)
	return contacts

static func _shape_contact(collider: CollisionShape3D, center: Vector3, origin: Vector3, forward: Vector3, reach: float) -> Variant:
	if collider.disabled or not collider.shape:
		return null
	var size := collider.global_basis.get_scale().abs()
	var shape := collider.shape
	var radius := 0.0
	var spine := 0.0
	if shape is CapsuleShape3D:
		radius = shape.radius * maxf(size.x, size.z)
		spine = maxf(0.0, shape.height * size.y * 0.5 - radius)
	elif shape is SphereShape3D:
		radius = shape.radius * maxf(size.x, size.z)
	else:
		return _contact_at_height(center, 0.0, MELEE_HEIGHT_TOLERANCE, origin, forward, reach)
	return _contact_at_height(center, radius, spine, origin, forward, reach)

static func _contact_at_height(center: Vector3, radius: float, spine: float, origin: Vector3, forward: Vector3, reach: float) -> Variant:
	# Take the widest slice of the capsule within the swing's height band.
	var spine_y := clampf(origin.y, center.y - spine, center.y + spine)
	var height_delta := spine_y - origin.y
	var contact_height := clampf(height_delta, -MELEE_HEIGHT_TOLERANCE, MELEE_HEIGHT_TOLERANCE)
	var height_gap := height_delta - contact_height
	var slice_squared := radius * radius - height_gap * height_gap
	if slice_squared < 0.0:
		return null

	var offset := Vector3(center.x - origin.x, 0.0, center.z - origin.z)
	if offset.length_squared() > (reach + sqrt(slice_squared)) ** 2 or forward.dot(offset) < 0.0:
		return null
	if offset.is_zero_approx():
		return origin + Vector3.UP * contact_height

	# Use the closest direction within the swing arc, including its two edges.
	var direction := offset.normalized()
	if not forward.is_zero_approx():
		var angle := forward.signed_angle_to(direction, Vector3.UP)
		direction = forward.rotated(Vector3.UP, clampf(angle, -MELEE_HALF_ANGLE, MELEE_HALF_ANGLE))
	var along := offset.dot(direction)
	var side_squared := maxf(0.0, offset.length_squared() - along * along)
	if side_squared > slice_squared + 0.000001:
		return null
	var entry := maxf(0.0, along - sqrt(maxf(0.0, slice_squared - side_squared)))
	if entry > reach:
		return null
	return origin + direction * entry + Vector3.UP * contact_height

## Panggil ini sebagai pengganti langsung take_damage()
func receive_hit(damage: int, source_pos: Vector3,
				 elements: Array = ["netral"], kb_force: float = 3.0,
				 damage_type: DamageType = DamageType.PHYSICAL) -> bool:
	if not is_active or not is_instance_valid(enemy) or enemy.get("is_dead"):
		return false
	var final_dmg := int(damage * damage_multiplier * _defense_multiplier(damage_type))
	enemy.take_damage(final_dmg, source_pos, elements, kb_force)
	return true

static func damage_after_defense(target: Node, damage: int, damage_type: DamageType = DamageType.PHYSICAL) -> int:
	var hurtbox := target.get_node_or_null("Hurtbox") as EnemyHurtbox
	return int(damage * hurtbox._defense_multiplier(damage_type)) if hurtbox else damage

func _defense_multiplier(damage_type: DamageType) -> float:
	var reduction := magic_damage_reduction if damage_type == DamageType.MAGIC else physical_damage_reduction
	return 1.0 - reduction

## Buat enemy invincible selama durasi (i-frame setelah kena hit)
func set_invincible(duration: float):
	is_active = false
	get_tree().create_timer(duration).timeout.connect(func(): is_active = true)

## Terapkan damage reduction dari shield
func apply_shield(reduction_multiplier: float, duration: float):
	damage_multiplier = reduction_multiplier
	get_tree().create_timer(duration).timeout.connect(func(): damage_multiplier = 1.0)
