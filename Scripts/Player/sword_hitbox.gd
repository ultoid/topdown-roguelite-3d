extends Area3D

@export var manual_hit_radius: float = 0.0

var hit_enemies = []
var is_active: bool = false
var debug_radius_mesh: MeshInstance3D = null

func _ready():
	# Memastikan Area3D ini bisa mendeteksi tabrakan
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	# Sembunyikan bola debug secara default (jika ada)
	var debug_sphere = get_node_or_null("DebugSphere")
	if is_instance_valid(debug_sphere):
		debug_sphere.visible = false

func _physics_process(_delta: float) -> void:
	if is_active:
		_check_hits()

func _check_hits() -> void:
	if manual_hit_radius > 0.0:
		for enemy_node in get_tree().get_nodes_in_group("Enemy"):
			_deal_damage(enemy_node)
		return
	for body in get_overlapping_bodies():
		_on_body_entered(body)
	for area in get_overlapping_areas():
		_on_area_entered(area)

func clear_hit_list() -> void:
	hit_enemies.clear()
	is_active = true

	# Tampilkan bola merah debug saat hitbox aktif
	var debug_sphere = get_node_or_null("DebugSphere")
	if is_instance_valid(debug_sphere):
		debug_sphere.visible = true
	if is_instance_valid(debug_radius_mesh):
		debug_radius_mesh.visible = false
		if debug_radius_mesh.material_override:
			debug_radius_mesh.material_override.albedo_color = Color(1.0, 0.0, 0.0, 0.35)

	# Periksa juga saat jendela hit dibuka, termasuk target yang sudah ada dalam jangkauan.
	_check_hits()

func deactivate() -> void:
	is_active = false

	# Sembunyikan bola merah debug saat hitbox tidak aktif
	var debug_sphere = get_node_or_null("DebugSphere")
	if is_instance_valid(debug_sphere):
		debug_sphere.visible = false
	if is_instance_valid(debug_radius_mesh):
		debug_radius_mesh.visible = false
		if debug_radius_mesh.material_override:
			debug_radius_mesh.material_override.albedo_color = Color(1.0, 1.0, 1.0, 0.2)

func _on_body_entered(body: Node3D) -> void:
	if is_active and manual_hit_radius <= 0.0 and body.is_in_group("Enemy"):
		_deal_damage(body)

func _on_area_entered(area: Area3D) -> void:
	if is_active and manual_hit_radius <= 0.0 and area is EnemyHurtbox and is_instance_valid(area.enemy):
		_deal_damage(area.enemy)

func can_reach_target(target: Node3D, attacker: CharacterBody3D, reach := -1.0) -> bool:
	if reach < 0.0:
		var weapon_type := ""
		var weapon: String = Global.equipment.get("main_weapon", "")
		var item_db := get_node_or_null("/root/ItemDB")
		if not weapon.is_empty() and item_db:
			var data = item_db.get_item(weapon)
			if data:
				weapon_type = data.get("weapon_type", "")
		reach = _weapon_hit_radius(weapon_type)
		if reach <= 0.0:
			reach = 1.5
	var offset := target.global_position - attacker.global_position
	var forward := Vector3(offset.x, 0.0, offset.z).normalized()
	return _clear_contact(target, attacker, forward, reach) != null

func _clear_contact(target: Node3D, attacker: CharacterBody3D, forward: Vector3, reach: float) -> Variant:
	var origin := attacker.global_position + Vector3.UP
	var contacts := EnemyHurtbox.melee_contacts(target, origin, forward, reach)
	if contacts.is_empty():
		return null

	# Bodies belonging to other enemies or party allies cannot shield the target from a melee swing.
	var excluded: Array[RID] = [attacker.get_rid()]
	for unit_node in get_tree().get_nodes_in_group("Enemy") + get_tree().get_nodes_in_group("Ally"):
		if unit_node is CollisionObject3D:
			excluded.append(unit_node.get_rid())
	var ray := PhysicsRayQueryParameters3D.create(origin, origin, 1, excluded)
	for contact in contacts:
		if origin.is_equal_approx(contact):
			return contact
		ray.to = contact
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			return contact
	return null

func _deal_damage(enemy_node: Node3D) -> void:
	if not is_instance_valid(enemy_node) or enemy_node in hit_enemies or not enemy_node.has_method("take_damage"):
		return
	if enemy_node.get("is_dead") or enemy_node.is_queued_for_deletion():
		return
	var attacker := get_tree().get_first_node_in_group("Player") as CharacterBody3D
	if not attacker:
		return
	var aim: Vector3 = attacker.last_direction
	var forward := Vector3(aim.x, 0.0, aim.z).normalized()
	var weapon_id: String = Global.equipment.get("main_weapon", "")
	var is_sword: bool = not weapon_id.is_empty() and ItemDB.get_item(weapon_id).get("weapon_type", "") == "sword"
	if attacker.is_charge_attacking and is_sword:
		forward = Vector3.ZERO
	var reach := manual_hit_radius if manual_hit_radius > 0.0 else INF
	var contact: Variant = _clear_contact(enemy_node, attacker, forward, reach)
	if contact == null:
		return
	hit_enemies.append(enemy_node)

	var current_damage: int = attacker.current_attack_damage if "current_attack_damage" in attacker else 10
	var elements: Array = attacker.atk_elements.duplicate() if "atk_elements" in attacker else ["netral"]
	if attacker.get("status_manager"):
		var override: String = attacker.status_manager.get_override_element()
		if not override.is_empty():
			elements = [override]
	if attacker.get("is_current_attack_critical"):
		elements.append("CRITICAL")

	var item_db := get_node_or_null("/root/ItemDB")
	var kb_force := 3.464
	if weapon_id.is_empty() and attacker.is_charge_attacking:
		kb_force = 5.0
	elif not weapon_id.is_empty() and item_db:
		var data = item_db.get_item(weapon_id)
		if data and data.get("weapon_type", "") == "long_sword":
			# Kombo pertama long sword punya knockback lebih besar.
			kb_force = 6.0 if attacker.get("combo_step") == 1 else 3.0

	var source := attacker.global_position + Vector3.UP
	var health_before: int = enemy_node.current_health
	var hurtbox := enemy_node.get_node_or_null("Hurtbox") as EnemyHurtbox
	if hurtbox:
		if not hurtbox.receive_hit(current_damage, source, elements, kb_force):
			return
	else:
		enemy_node.take_damage(current_damage, source, elements, kb_force)

	if is_sword:
		if enemy_node.current_health < health_before:
			var impact_direction: Vector3 = source.direction_to(contact)
			attacker.player_combat.play_sword_impact(contact, impact_direction, "CRITICAL" in elements)
		return

	if attacker.has_method("apply_camera_shake"):
		if attacker.get("is_charge_attacking"):
			var shake := 10.0 if weapon_id.is_empty() else 8.0
			attacker.apply_camera_shake(shake, 0.2)
		else:
			attacker.apply_camera_shake(3.0, 0.1)

func set_radius_by_weapon(w_type: String):
	manual_hit_radius = _weapon_hit_radius(w_type)
	_update_debug_radius()

func _weapon_hit_radius(w_type: String) -> float:
	match w_type:
		"sword": return 2.1
		"long_sword": return 2.5
		"dagger": return 1.4
		"lance": return 3.0
		"gloves": return 1.2
		"rune": return 0.0 # Rune pakai projectile
		_: return 1.5

func _update_debug_radius():
	if manual_hit_radius <= 0.0:
		if is_instance_valid(debug_radius_mesh): debug_radius_mesh.visible = false
		return
		
	var player_node = get_tree().get_first_node_in_group("Player")
	if not is_instance_valid(player_node): return
	
	if not is_instance_valid(debug_radius_mesh):
		debug_radius_mesh = MeshInstance3D.new()
		var cyl = CylinderMesh.new()
		cyl.height = 0.02
		debug_radius_mesh.mesh = cyl
		
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.0, 0.0, 0.35) if is_active else Color(1.0, 1.0, 1.0, 0.2)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		debug_radius_mesh.material_override = mat
		
		player_node.add_child(debug_radius_mesh)
		debug_radius_mesh.position = Vector3(0, 0.05, 0) # Sedikit di atas tanah agar tidak z-fighting
		
	# Update radius
	debug_radius_mesh.mesh.top_radius = manual_hit_radius
	debug_radius_mesh.mesh.bottom_radius = manual_hit_radius
	debug_radius_mesh.visible = false
