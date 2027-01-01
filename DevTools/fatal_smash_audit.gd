extends Node3D

const CAPTURE_DIR := "/home/ultoid/.gemini/antigravity/brain/1e692cc4-7a4b-4a79-927e-a33aab011137/scratch/targeting_frames"

func _ready() -> void:
	_run()

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

	# 1. Verify SkillDB entry
	var data: Dictionary = SkillDB.get_skill("fatal_smash")
	var db_aoe: float = float(SkillDB.get_skill_val("fatal_smash", "aoe_radiuses", 1))
	var db_range: float = float(SkillDB.get_skill_val("fatal_smash", "ranges", 1))
	var db_dmg: int = int(SkillDB.get_skill_val("fatal_smash", "damages", 1))
	print("SKILLDB fatal_smash: type=%s aoe=%.2f range=%.2f dmg=%d" % [str(data.get("type")), db_aoe, db_range, db_dmg])
	if data.get("type") != "target_aoe" or not is_equal_approx(db_aoe, 4.0) or not is_equal_approx(db_range, 5.0):
		push_error("SkillDB fatal_smash values unexpected")
		get_tree().quit(1)
		return

	# 2. Verify mathematical proximity falloff curve
	var m_core := PlayerCombat.fatal_smash_damage_multiplier(0.5, 4.0)
	var m_core_edge := PlayerCombat.fatal_smash_damage_multiplier(1.4, 4.0)
	var m_mid := PlayerCombat.fatal_smash_damage_multiplier(2.7, 4.0)
	var m_outer := PlayerCombat.fatal_smash_damage_multiplier(3.9, 4.0)
	print("FALLOFF: d=0.5->%.3f d=1.4->%.3f d=2.7->%.3f d=3.9->%.3f" % [m_core, m_core_edge, m_mid, m_outer])
	if not (is_equal_approx(m_core, 1.0) and is_equal_approx(m_core_edge, 1.0) and m_mid < m_core and m_outer < m_mid and m_outer >= 0.45):
		push_error("Proximity damage falloff invalid")
		get_tree().quit(1)
		return

	# 3. Configure Hector Fighter with Silver Sword + Silver Shield
	Global.selected_hero = "hector"
	Global.current_class = "fighter"
	Global.equipment["main_weapon"] = "silver_sword"
	Global.equipment["secondary_weapon"] = "silver_shield"
	Global.unlocked_skills["fatal_smash"] = 1
	Global.quick_skills[0] = "fatal_smash"

	# Lighting + Environment
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, 32, 0)
	light.light_energy = 1.4
	add_child(light)

	var wenv := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.14, 0.17, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.60, 0.68)
	env.ambient_light_energy = 0.75
	wenv.environment = env
	add_child(wenv)

	# Solid Floor (layer 1)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40, 1, 40)
	floor_col.shape = floor_box
	floor_col.position.y = -0.5
	floor_body.add_child(floor_col)
	var floor_vis := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.24, 0.30, 0.22)
	plane.material = fmat
	floor_vis.mesh = plane
	floor_body.add_child(floor_vis)
	add_child(floor_body)

	# Solid Wall on left side (x = -1.6) to verify wall-clamping and blast LOS blocking
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var wcol := CollisionShape3D.new()
	var wbox := BoxShape3D.new()
	wbox.size = Vector3(0.4, 3.0, 6.0)
	wcol.shape = wbox
	wcol.position = Vector3(-1.6, 1.5, 4.6)
	wall.add_child(wcol)
	var wvis := MeshInstance3D.new()
	var wmesh := BoxMesh.new()
	wmesh.size = Vector3(0.4, 3.0, 6.0)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.38, 0.36, 0.34)
	wmesh.material = wmat
	wvis.mesh = wmesh
	wvis.position = wcol.position
	wall.add_child(wvis)
	add_child(wall)

	# Spawn Player (Hector) at origin facing +Z
	var player: CharacterBody3D = load("res://Scenes/Entities/Player/player.tscn").instantiate()
	player.position = Vector3(0.0, 0.0, 0.0)
	add_child(player)
	await get_tree().process_frame
	await get_tree().process_frame
	player.last_direction = Vector3(0.0, 0.0, 1.0)
	player.sprite.rotation.y = atan2(-player.last_direction.z, player.last_direction.x) + PI / 2.0
	player.current_energy = 100.0
	player.max_energy = 100.0
	player.physical_attack = 100

	# Top-down action camera viewing range ring, target circle, leap arc, and enemies
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(7.4, 8.2, 8.4)
	cam.look_at(Vector3(0.0, 0.5, 3.4), Vector3.UP)
	cam.current = true

	# Place 5 test enemies around target point (0, 0, 4.6)
	var enemy_scene: PackedScene = load("res://Scenes/Entities/Enemies/enemy.tscn")
	var specs := [
		{"name": "CoreEnemy", "pos": Vector3(0.45, 0.0, 4.75)},
		{"name": "MidEnemy", "pos": Vector3(2.4, 0.0, 4.6)},
		{"name": "OuterEnemy", "pos": Vector3(3.55, 0.0, 4.6)},
		{"name": "FarEnemy", "pos": Vector3(5.2, 0.0, 4.6)},
		{"name": "BehindWallEnemy", "pos": Vector3(-2.5, 0.0, 4.6)}
	]
	var enemies: Dictionary = {}
	var start_hp: Dictionary = {}
	var start_pos: Dictionary = {}
	var max_y_seen: Dictionary = {}
	for sp in specs:
		var e: CharacterBody3D = enemy_scene.instantiate()
		e.name = sp["name"]
		e.max_health = 5000
		e.position = sp["pos"]
		e.chase_radius = 0.0
		add_child(e)
		enemies[sp["name"]] = e
		start_hp[sp["name"]] = 5000
		start_pos[sp["name"]] = sp["pos"]
		max_y_seen[sp["name"]] = 0.0

	await get_tree().physics_frame
	await get_tree().physics_frame

	var ok := true
	var capture_enabled := OS.get_environment("FATAL_SMASH_CAPTURE") == "1"
	if capture_enabled:
		DirAccess.make_dir_recursive_absolute(CAPTURE_DIR)

	# --- TEST A: Activate targeting -> verify slow-mo, indicator, range & wall clamp, then CANCEL ---
	player._use_skill(0)
	await get_tree().process_frame
	print("TARGETING_OPEN: is_targeting=%s time_scale=%.2f indicator=%s" % [
		str(player.is_targeting), Engine.time_scale, str(player.target_indicator_node)
	])
	if not player.is_targeting or not is_equal_approx(Engine.time_scale, 0.25) or not is_instance_valid(player.target_indicator_node):
		push_error("Fatal Smash targeting did not enter 0.25x slow-mo with indicator"); ok = false

	# Verify 5.0 m range clamp and wall clamp on indicator resolver
	var ind: Node = player.target_indicator_node
	var clamped_far: Vector3 = ind.resolve_ground_target(Vector3.ZERO, Vector3(0.0, 0.0, 12.0))
	var clamped_wall: Vector3 = ind.resolve_ground_target(Vector3(0.0, 0.0, 4.6), Vector3(-4.0, 0.0, 4.6))
	print("CLAMP_CHECK: far_z=%.2f (max 5.0) wall_x=%.2f (wall at -1.4)" % [clamped_far.z, clamped_wall.x])
	if clamped_far.z > 5.02 or clamped_far.z < 4.95:
		push_error("Range clamp failed: " + str(clamped_far)); ok = false
	if clamped_wall.x < -1.4:
		push_error("Wall clamp failed: " + str(clamped_wall)); ok = false

	# Position visual preview cleanly at (0, 0, 4.6) and capture targeting indicator screenshot
	if capture_enabled and is_instance_valid(ind):
		ind.frozen = true
		ind.global_target_pos = Vector3(0.0, 0.0, 4.6)
		ind._update_visuals()
		await get_tree().process_frame
		await get_tree().process_frame
		var img_aim := get_viewport().get_texture().get_image()
		if img_aim:
			img_aim.save_png("%s/step_00_aim.png" % CAPTURE_DIR)
		ind.frozen = false

	# Test cancel via toggle / cancel_targeting -> restores time_scale=1.0, keeps EP=100, no cooldown
	player.player_input.cancel_targeting()
	await get_tree().process_frame
	print("TARGETING_CANCEL: is_targeting=%s time_scale=%.2f ep=%.1f cd=%.1f" % [
		str(player.is_targeting), Engine.time_scale, player.current_energy, player.active_skill_cooldowns.get("fatal_smash", 0.0)
	])
	if player.is_targeting or not is_equal_approx(Engine.time_scale, 1.0) or player.current_energy < 99.0 or player.active_skill_cooldowns.get("fatal_smash", 0.0) > 0.0:
		push_error("Cancel targeting did not cleanly restore state"); ok = false

	# --- TEST B: Activate targeting -> confirm target at (0, 0, 4.6) -> verify instant time restore & exact leap/impact ---
	player._use_skill(0)
	await get_tree().process_frame
	var confirm_target := Vector3(0.0, 0.0, 4.6)
	player.target_pos = confirm_target
	# Use deterministic non-crit for exact proximity damage verification by overriding critical_chance after confirm
	player.player_input._end_targeting(true)
	await get_tree().process_frame

	print("TARGETING_CONFIRM: is_targeting=%s time_scale=%.2f is_smashing=%s ep=%.1f cd=%.1f ind_alive=%s" % [
		str(player.is_targeting), Engine.time_scale, str(player.is_smashing),
		player.current_energy, player.active_skill_cooldowns.get("fatal_smash", 0.0),
		str(is_instance_valid(player.player_combat._fatal_smash_indicator))
	])
	if player.is_targeting or not is_equal_approx(Engine.time_scale, 1.0) or not player.is_smashing:
		push_error("Confirming target did not restore time_scale=1.0 and launch Fatal Smash"); ok = false
	if player.current_energy > 0.1 or player.active_skill_cooldowns.get("fatal_smash", 0.0) < 25.0:
		push_error("EP or cooldown not applied on confirm"); ok = false
	if not is_instance_valid(player.player_combat._fatal_smash_indicator):
		push_error("Locked target indicator should stay visible until slam impact"); ok = false

	# Capture frames during leap, impact, and aftermath
	var capture_times := [0.28, 0.56, 0.72, 0.90, 1.45]
	var next_cap := 0
	var elapsed := 0.0
	var player_max_y := 0.0
	while elapsed < 1.85:
		await get_tree().physics_frame
		elapsed += 1.0 / Engine.physics_ticks_per_second
		player_max_y = maxf(player_max_y, player.global_position.y)
		for k in enemies.keys():
			var e: CharacterBody3D = enemies[k]
			if is_instance_valid(e):
				max_y_seen[k] = maxf(max_y_seen[k], e.global_position.y)
		if capture_enabled and next_cap < capture_times.size() and elapsed >= capture_times[next_cap]:
			await get_tree().process_frame
			var img := get_viewport().get_texture().get_image()
			if img:
				img.save_png("%s/step_%02d.png" % [CAPTURE_DIR, next_cap + 1])
			next_cap += 1

	# Expect player feet to land at z ~= 4.6 - 0.85 = 3.75 so blade hits dead-center at z = 4.6
	print("PLAYER: max_y=%.2f final_pos=%s is_smashing=%s ind_alive=%s" % [
		player_max_y, str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01))),
		str(player.is_smashing), str(is_instance_valid(player.player_combat._fatal_smash_indicator))
	])
	if player_max_y < 1.6:
		push_error("Player leap height too low: " + str(player_max_y)); ok = false
	if absf(player.global_position.z - 3.75) > 0.25:
		push_error("Player landing feet did not align sword tip to chosen target (z=%.2f, expected ~3.75)" % player.global_position.z); ok = false
	if is_instance_valid(player.player_combat._fatal_smash_indicator):
		push_error("Locked indicator was not freed after impact"); ok = false

	var dmg_taken: Dictionary = {}
	var dist_moved: Dictionary = {}
	for k in ["CoreEnemy", "MidEnemy", "OuterEnemy", "FarEnemy", "BehindWallEnemy"]:
		var e: CharacterBody3D = enemies[k]
		dmg_taken[k] = start_hp[k] - e.current_health
		var delta_xz := Vector2(e.global_position.x - start_pos[k].x, e.global_position.z - start_pos[k].z).length()
		dist_moved[k] = delta_xz
		print("  %-16s | dmg=%4d | moved=%.2fm | max_y=%.2fm" % [k, dmg_taken[k], delta_xz, max_y_seen[k]])

	if dmg_taken["CoreEnemy"] <= 0 or dmg_taken["MidEnemy"] <= 0 or dmg_taken["OuterEnemy"] <= 0:
		push_error("Targets inside 4.0m circle around (0,0,4.6) did not take damage: " + str(dmg_taken)); ok = false
	if dmg_taken["FarEnemy"] != 0 or dmg_taken["BehindWallEnemy"] != 0:
		push_error("Out-of-range or behind-wall enemy took damage"); ok = false
	if dist_moved["CoreEnemy"] < 2.8 or max_y_seen["CoreEnemy"] < 0.9:
		push_error("CoreEnemy did not launch strongly enough"); ok = false
	if dist_moved["CoreEnemy"] <= dist_moved["OuterEnemy"]:
		push_error("CoreEnemy should launch farther than OuterEnemy"); ok = false

	print("FATAL_SMASH_TARGETING_AUDIT=" + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
