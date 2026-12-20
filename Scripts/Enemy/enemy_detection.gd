extends RefCounted

# Distances are measured horizontally so elevation does not change the leash.
static func within_leash(enemy: Node3D, player: Node3D, home: Vector3, leash: float) -> bool:
	var enemy_offset := enemy.global_position - home
	var player_offset := player.global_position - home
	enemy_offset.y = 0.0
	player_offset.y = 0.0
	return enemy_offset.length() <= leash and player_offset.length() <= leash

static func can_see(enemy: CollisionObject3D, player: CollisionObject3D) -> bool:
	var height := Vector3.UP * 0.8
	var ray := PhysicsRayQueryParameters3D.create(enemy.global_position + height, player.global_position + height, 1, [enemy.get_rid(), player.get_rid()])
	return enemy.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

static func is_taunted_by(enemy: Node3D, player: Node3D) -> bool:
	var status := enemy.get("status_manager") as StatusEffectManager
	return status != null and status.has_effect("taunt") and status.get_effect_data("taunt").get("caster") == player

static func alert_from_projectile(enemy: Node) -> void:
	if not is_instance_valid(enemy) or enemy.get("is_dead"):
		return
	var player: Node3D = enemy.get("player")
	if not is_instance_valid(player) or player.get("is_dead"):
		return
	var status = player.get("status_manager")
	if status and status.has_effect("shadow_walk"):
		return
	if not within_leash(enemy, player, enemy.spawn_position, enemy.leash_radius):
		return
	enemy.alert_distance = minf(enemy.leash_radius, maxf(enemy.lose_interest_radius, enemy.global_position.distance_to(player.global_position) + 2.0))
	if enemy.is_in_group("Boss"):
		enemy.chasing = true
	else:
		enemy.is_chasing = true
