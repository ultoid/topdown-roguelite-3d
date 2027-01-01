extends Node3D

const CAPTURE_DIR := "/home/ultoid/.gemini/antigravity/brain/1e692cc4-7a4b-4a79-927e-a33aab011137/scratch/implosion_frames"

func _ready() -> void:
	_run()

func _run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame

	# 1. Verify SkillDB entry
	var data: Dictionary = SkillDB.get_skill("implosion")
	var db_aoe: float = float(SkillDB.get_skill_val("implosion", "aoe_radiuses", 1))
	var db_dmg: int = int(SkillDB.get_skill_val("implosion", "damages", 1))
	var db_dur: float = float(SkillDB.get_skill_val("implosion", "effect_durations", 1))
	var db_ep: int = int(SkillDB.get_skill_val("implosion", "ep_costs", 1))
	print("SKILLDB implosion: type=%s aoe=%.2f dmg=%d stun=%.2fs ep=%d" % [str(data.get("type")), db_aoe, db_dmg, db_dur, db_ep])
	if data.get("type") != "instant" or not is_equal_approx(db_aoe, 5.0) or db_dmg != 60 or not is_equal_approx(db_dur, 2.5):
		push_error("SkillDB implosion values unexpected")
		get_tree().quit(1)
		return

	# 2. Configure Hector Paladin
	Global.selected_hero = "hector"
	Global.current_class = "fighter"
	Global.equipment["main_weapon"] = "silver_sword"
	Global.equipment["secondary_weapon"] = "silver_shield"
	Global.unlocked_skills["implosion"] = 1
	Global.quick_skills[0] = "implosion"

	# Lighting + Environment
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52, 32, 0)
	light.light_energy = 1.4
	add_child(light)

	var wenv := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.15, 0.21)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.60, 0.68)
	env.ambient_light_energy = 0.75
	wenv.environment = env
	add_child(wenv)

	# Solid Floor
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
	fmat.albedo_color = Color(0.22, 0.28, 0.24)
	plane.material = fmat
	floor_vis.mesh = plane
	floor_body.add_child(floor_vis)
	add_child(floor_body)

	# Solid Wall at x = -2.2 to block behind-wall enemy
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var wcol := CollisionShape3D.new()
	var wbox := BoxShape3D.new()
	wbox.size = Vector3(0.4, 3.0, 5.0)
	wcol.shape = wbox
	wcol.position = Vector3(-2.2, 1.5, 0.0)
	wall.add_child(wcol)
	var wvis := MeshInstance3D.new()
	var wmesh := BoxMesh.new()
	wmesh.size = Vector3(0.4, 3.0, 5.0)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.36, 0.35, 0.34)
	wmesh.material = wmat
	wvis.mesh = wmesh
	wvis.position = wcol.position
	wall.add_child(wvis)
	add_child(wall)

	# Spawn Player at origin
	var player: CharacterBody3D = load("res://Scenes/Entities/Player/player.tscn").instantiate()
	player.position = Vector3.ZERO
	add_child(player)
	await get_tree().process_frame
	await get_tree().process_frame
	player.last_direction = Vector3(0.0, 0.0, 1.0)
	player.sprite.rotation.y = atan2(-1.0, 0.0) + PI / 2.0
	player.current_energy = 100.0
	player.max_energy = 100.0
	player.physical_attack = 100
	player.critical_chance = 0.0

	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(6.8, 7.6, 6.8)
	cam.look_at(Vector3(0.0, 0.6, 0.0), Vector3.UP)
	cam.current = true

	# Spawn 5 enemies: 3 pullable around Hector, 1 out of 5m range, 1 behind wall
	var enemy_scene: PackedScene = load("res://Scenes/Entities/Enemies/enemy.tscn")
	var specs := [
		{"name": "NorthEnemy", "pos": Vector3(0.5, 0.0, -4.1)},
		{"name": "EastEnemy", "pos": Vector3(4.2, 0.0, 0.6)},
		{"name": "SouthEnemy", "pos": Vector3(1.2, 0.0, 4.0)},
		{"name": "FarEnemy", "pos": Vector3(6.3, 0.0, 0.0)},
		{"name": "BehindWallEnemy", "pos": Vector3(-3.3, 0.0, 0.0)},
	]
	var enemies: Dictionary = {}
	var start_hp: Dictionary = {}
	var start_dist: Dictionary = {}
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
		start_dist[sp["name"]] = Vector2(sp["pos"].x, sp["pos"].z).length()
		max_y_seen[sp["name"]] = 0.0

	await get_tree().physics_frame
	await get_tree().physics_frame

	# Cast Implosion from quick slot 0!
	player._use_skill(0)

	var capture_enabled := OS.get_environment("IMPLOSION_CAPTURE") == "1"
	if capture_enabled:
		DirAccess.make_dir_recursive_absolute(CAPTURE_DIR)
	var capture_times := [0.22, 0.48, 0.72, 0.89, 1.06, 1.50]
	var next_cap := 0
	var elapsed := 0.0
	var player_max_y := 0.0

	while elapsed < 1.75:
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
				img.save_png("%s/imp_%02d.png" % [CAPTURE_DIR, next_cap])
			next_cap += 1

	print("PLAYER: max_y=%.2f final_pos=%s ep=%.1f cd=%.1f active=%s" % [
		player_max_y, str(player.global_position.snapped(Vector3(0.01, 0.01, 0.01))),
		player.current_energy, player.active_skill_cooldowns.get("implosion", 0.0),
		str(player.player_combat.is_fighter_attack_active())
	])

	var ok := true
	if player_max_y < 1.25:
		push_error("Player did not jump vertically enough: " + str(player_max_y)); ok = false
	if player.player_combat.is_fighter_attack_active() or player.is_invincible or player.is_animating_skill:
		push_error("Player combat flags did not reset cleanly"); ok = false

	for k in ["NorthEnemy", "EastEnemy", "SouthEnemy", "FarEnemy", "BehindWallEnemy"]:
		var e: CharacterBody3D = enemies[k]
		var dmg: int = start_hp[k] - e.current_health
		var final_dist := Vector2(e.global_position.x, e.global_position.z).length()
		var stunned: bool = e.status_manager != null and e.status_manager.has_effect("stun")
		var stun_rem: float = e.status_manager.get_effect_data("stun").get("duration", 0.0) if stunned else 0.0
		print("  %-16s | start=%.2fm -> final=%.2fm | dmg=%3d | jolt_y=%.2fm | stun=%s (%.2fs left)" % [
			k, start_dist[k], final_dist, dmg, max_y_seen[k], str(stunned), stun_rem
		])
		if k in ["NorthEnemy", "EastEnemy", "SouthEnemy"]:
			if final_dist > 1.85 or final_dist < 0.85:
				push_error("%s not pulled to clean ring around player (%.2fm)" % [k, final_dist]); ok = false
			if dmg <= 0 or dmg >= 200:
				push_error("%s expected light CC damage (1..199), got %d" % [k, dmg]); ok = false
			if not stunned or stun_rem < 1.2:
				push_error("%s missing expected ~2.5s stun (rem=%.2f)" % [k, stun_rem]); ok = false
			if max_y_seen[k] < 0.20:
				push_error("%s did not jolt visibly on slam" % k); ok = false
		else:
			if dmg != 0 or stunned or absf(final_dist - start_dist[k]) > 0.25:
				push_error("%s should be unaffected by Implosion!" % k); ok = false

	# Verify Cassian visual also has implosion/implode
	player.swap_hero_visual("cassian")
	await get_tree().process_frame
	if not player.animation_player.has_animation(&"implosion/implode"):
		push_error("Cassian visual missing implosion/implode"); ok = false

	print("IMPLOSION_AUDIT=" + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
