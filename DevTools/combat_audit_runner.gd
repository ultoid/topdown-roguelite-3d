extends Node3D

# Runs only in the dedicated audit scene, in a separate game process.
func _ready():
	await get_tree().process_frame
	var player = $Player
	var dummy = $DummyEnemy
	$MeleeEnemy.set_physics_process(false)
	$RangedEnemy.set_physics_process(false)
	player.set_physics_process(false)
	var combat = player.player_combat
	print("AUDIT setup class=", Global.current_class, " weapon=", Global.equipment.get("main_weapon"), " hitbox=", player.sword_hitbox_area)

	var before = dummy.current_health
	dummy.take_damage(20, Vector3.ZERO, ["netral"], 0.0)
	print("AUDIT dummy_damage expected=20 actual=", before - dummy.current_health)

	player.current_health = player.max_health
	player.is_dashing = false
	player.is_invincible = false
	player.take_damage(player.physical_defense + 20, Vector3.ZERO, "netral", 0.0)
	print("AUDIT player_damage expected=20 actual=", player.max_health - player.current_health)

	player.current_health = player.max_health
	player.is_dashing = true
	player.dash_timer = player.dash_duration / maxf(player.global_movement_scale, 0.001) * 0.5
	player.take_damage(player.physical_defense + 20, Vector3.ZERO, "netral", 0.0)
	print("AUDIT roll_middle_damage expected=0 actual=", player.max_health - player.current_health)
	player.is_dashing = false

	player.current_health = player.max_health
	player.is_invincible = true
	player.take_damage(player.physical_defense + 20, Vector3.ZERO, "netral", 0.0)
	print("AUDIT invincible_damage expected=0 actual=", player.max_health - player.current_health)
	player.is_invincible = false

	Global.current_class = "apprentice"
	Global.unlocked_skills["soul_drain"] = 1
	Global.quick_skills[0] = "soul_drain"
	dummy.status_manager.apply_effect("curse", 10.0)
	player.is_damaged = false
	player.is_casting = false
	player.is_animating_skill = false
	player.current_mana = player.max_mana
	player.current_energy = player.max_energy
	before = dummy.current_health
	combat._use_skill(0)
	await get_tree().create_timer(2.0).timeout
	print("AUDIT soul_drain cursed=", dummy.status_manager.has_effect("curse"), " damage=", before - dummy.current_health, " cooldown=", player.active_skill_cooldowns.get("soul_drain", 0.0))

	Global.unlocked_skills["heal"] = 1
	Global.quick_skills[0] = "heal"
	player.current_health = int(player.max_health / 2)
	player.current_mana = player.max_mana
	player.is_casting = false
	player.is_animating_skill = false
	var hp_before = player.current_health
	var mana_before = player.current_mana
	combat._use_skill(0)
	await get_tree().create_timer(3.0).timeout
	print("AUDIT heal hp_before=", hp_before, " hp_after=", player.current_health, " mana_before=", mana_before, " mana_after=", player.current_mana, " cooldown=", player.active_skill_cooldowns.get("heal", 0.0))
	var mana_after_heal = player.current_mana
	player.is_animating_skill = false
	combat._use_skill(0)
	await get_tree().process_frame
	print("AUDIT heal_cooldown mana_before=", mana_after_heal, " mana_after=", player.current_mana, " casting=", player.is_casting)

	Global.current_class = "fighter"
	player.is_damaged = false
	player.is_attacking = false
	player.is_casting = false
	player.is_animating_skill = false
	player.global_position = Vector3(0, 0, 1.5)
	before = dummy.current_health
	combat.attack(false)
	await get_tree().create_timer(1.5).timeout
	print("AUDIT basic_attack damage=", before - dummy.current_health, " attack_damage=", player.current_attack_damage, " hitbox=", player.sword_hitbox_area)
	player.is_attacking = false
	player.is_damaged = false
	player.global_position = Vector3(0, 0, 12)
	before = dummy.current_health
	combat.attack(false)
	await get_tree().create_timer(1.5).timeout
	print("AUDIT out_of_range expected=0 actual=", before - dummy.current_health)
	print("AUDIT done")
	get_tree().quit()
