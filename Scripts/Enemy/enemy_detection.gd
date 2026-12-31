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

static func is_valid_combatant(target: Variant) -> bool:
	return is_instance_valid(target) and target is Node3D and not target.is_queued_for_deletion() \
		and target.get("is_dead") != true and target.get("is_downed") != true

static func choose_target(enemy: Node3D, primary_player: Node3D) -> Node3D:
	var status := enemy.get("status_manager") as StatusEffectManager
	if status != null and status.has_effect("taunt"):
		var caster: Variant = status.get_effect_data("taunt").get("caster")
		if is_valid_combatant(caster):
			return caster as Node3D

	var candidates: Array[Node3D] = []
	if is_valid_combatant(primary_player):
		candidates.append(primary_player)
	if enemy.is_inside_tree():
		for ally in enemy.get_tree().get_nodes_in_group("Ally"):
			if is_valid_combatant(ally) and ally not in candidates:
				candidates.append(ally as Node3D)
	if candidates.is_empty():
		return null
	if candidates.size() == 1:
		return candidates[0]

	var best: Node3D = null
	var best_dist := INF
	for candidate in candidates:
		var c_status = candidate.get("status_manager")
		if c_status and c_status.has_effect("shadow_walk"):
			continue
		var dist := enemy.global_position.distance_to(candidate.global_position)
		if dist < best_dist:
			best_dist = dist
			best = candidate
	return best if is_instance_valid(best) else candidates[0]

static func alert_from_projectile(enemy: Node) -> void:
	var target: Node3D = enemy.get("combat_target") if enemy.get("combat_target") else enemy.get("player")
	alert_from_attacker(enemy, target)

static func alert_from_attacker(enemy: Node, attacker: Node3D) -> void:
	if not is_instance_valid(enemy) or enemy.get("is_dead"):
		return
	if not is_valid_combatant(attacker):
		return
	var status = attacker.get("status_manager")
	if status and status.has_effect("shadow_walk"):
		return
	if not within_leash(enemy, attacker, enemy.spawn_position, enemy.leash_radius):
		return
	enemy.alert_distance = minf(enemy.leash_radius, maxf(enemy.lose_interest_radius, enemy.global_position.distance_to(attacker.global_position) + 2.0))
	if enemy.is_in_group("Boss"):
		enemy.chasing = true
	else:
		enemy.is_chasing = true
