extends Node

func _ready() -> void:
	var dungeon = $HordeDungeon
	await get_tree().process_frame
	var minimap = dungeon.get_node("DungeonUI/Minimap")
	var guide = dungeon.get_node("DungeonUI")
	if not guide.notice.visible or not "BERSIHKAN DUNGEON" in guide.notice.text:
		_fail("Instruksi masuk tidak tampil")
		return
	var help_key := InputEventKey.new()
	help_key.keycode = KEY_F1
	help_key.pressed = true
	guide._unhandled_key_input(help_key)
	if not guide.help.visible or not guide._binding("basic_attack") in guide.help.text:
		_fail("Bantuan tidak menampilkan tombol aktif")
		return
	guide._unhandled_key_input(help_key)
	if guide.help.visible:
		_fail("Bantuan tidak dapat ditutup")
		return
	var saved_position: Vector3 = dungeon.player.position
	dungeon.player.position = dungeon._world_tile(Vector2i(0, -4))
	guide._process(0.0)
	if not "Gerbang terkunci" in guide.notice.text:
		_fail("Pesan gerbang tidak tampil")
		return
	dungeon.player.position = saved_position
	if minimap.revealed.size() != 49 or not minimap.revealed.has(Vector2i(0, 10)) or minimap.revealed.has(Vector2i(0, 0)):
		_fail("Minimap tidak membuka ruangan awal dengan benar")
		return
	var start_position: Vector3 = dungeon.player.position
	dungeon.player.position = dungeon._world_tile(Vector2i(0, 6))
	minimap._update_player_tile()
	if not minimap.revealed.has(Vector2i(0, 6)) or not minimap.revealed.has(Vector2i(1, 6)) or minimap.revealed.has(Vector2i(0, 0)):
		_fail("Minimap tidak membuka koridor dengan benar")
		return
	var explored_count: int = minimap.revealed.size()
	dungeon.player.position = start_position
	minimap._update_player_tile()
	if minimap.revealed.size() != explored_count or minimap.player_tile != Vector2i(0, 10):
		_fail("Minimap tidak menyimpan petak yang sudah dijelajahi")
		return
	if dungeon.enemies.size() != 12 or not is_instance_valid(dungeon.boss_gate) or is_instance_valid(dungeon.boss):
		_fail("Musuh atau gerbang awal tidak sesuai")
		return
	var types := {}
	var positions := {}
	var facings := {}
	var buffed_goblin: Node3D
	for enemy in dungeon.enemies:
		types[enemy.scene_file_path] = true
		positions[enemy.position] = true
		facings[snappedf(enemy.get_node("Visuals").rotation.y, 0.001)] = true
		var hurtbox := enemy.get_node_or_null("Hurtbox") as EnemyHurtbox
		if not hurtbox or (hurtbox.physical_damage_reduction == 0.0 and hurtbox.magic_damage_reduction == 0.0):
			continue
		if buffed_goblin or enemy.scene_file_path != "res://Scenes/Entities/Enemies/enemy.tscn":
			_fail("Buff defense hanya boleh diberikan ke satu Goblin melee")
			return
		if not is_equal_approx(hurtbox.physical_damage_reduction, 0.10) or not is_equal_approx(hurtbox.magic_damage_reduction, 0.20):
			_fail("Defense Goblin buff salah")
			return
		buffed_goblin = enemy
	if types.size() != 3 or positions.size() != 12 or facings.size() < 2:
		_fail("Jenis, posisi, atau arah awal musuh tidak sesuai")
		return
	if not buffed_goblin:
		_fail("Goblin dengan buff defense tidak ditemukan")
		return
	var marked_mesh := buffed_goblin.get_node("Visuals").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var tint := marked_mesh.get_surface_override_material(0) as BaseMaterial3D
	if not tint or not tint.emission_enabled or not is_equal_approx(tint.emission_energy_multiplier, 0.08):
		_fail("Tint merah tipis Goblin buff tidak aktif")
		return
	var before_buff_hit: int = buffed_goblin.current_health
	var buffed_hurtbox := buffed_goblin.get_node("Hurtbox") as EnemyHurtbox
	buffed_hurtbox.receive_hit(10, Vector3.ZERO)
	buffed_hurtbox.receive_hit(10, Vector3.ZERO, ["netral"], 3.0, EnemyHurtbox.DamageType.MAGIC)
	if before_buff_hit - buffed_goblin.current_health != 17:
		_fail("Defense Goblin buff tidak mengurangi damage fisik dan sihir")
		return
	buffed_goblin.current_health = before_buff_hit
	print("DUNGEON DEFENSE BUFF PASS: Goblin slot ", dungeon.enemies.find(buffed_goblin))
	var test_enemy = dungeon.enemies[0]
	var enemy_position: Vector3 = test_enemy.position
	if minimap._is_enemy_visible(test_enemy):
		_fail("Musuh di ruangan belum dijelajahi terlihat di minimap")
		return
	test_enemy.position = dungeon._world_tile(Vector2i(1, 10))
	if not minimap._is_enemy_visible(test_enemy):
		_fail("Musuh di ruangan yang dijelajahi tidak terlihat")
		return
	test_enemy.position = enemy_position
	# Check that all floor tiles form one connected map.
	var visited := {Vector2i(0, 10): true}
	var pending: Array[Vector2i] = [Vector2i(0, 10)]
	while not pending.is_empty():
		var tile: Vector2i = pending.pop_back()
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = tile + direction
			if dungeon.floor_tiles.has(next) and not visited.has(next):
				visited[next] = true
				pending.append(next)
	if visited.size() != dungeon.floor_tiles.size():
		_fail("Sebagian lantai tidak terhubung")
		return
	var defeated: Array = dungeon.enemies.duplicate()
	var spear_goblin: CharacterBody3D
	for enemy in defeated:
		enemy.set_physics_process(false)
		if enemy.scene_file_path == "res://Scenes/Entities/Enemies/ranged_enemy.tscn" and not spear_goblin:
			spear_goblin = enemy
	if not spear_goblin:
		_fail("Spear Goblin tidak ditemukan di dungeon")
		return
	if not await _audit_spear(dungeon, spear_goblin):
		return
	var kills_before: int = dungeon.player.enemies_killed
	var spear_position := spear_goblin.global_position
	var before_spear_drops := _count_drops_near(spear_position, "res://Scenes/Items/exp_gem.tscn")
	var before_spear_coins := _count_drops_near(spear_position, "res://Scenes/Items/coin.tscn")
	spear_goblin.take_damage(10000)
	spear_goblin.take_damage(10000)
	await get_tree().process_frame
	if dungeon.player.enemies_killed != kills_before + 1 or _count_drops_near(spear_position, "res://Scenes/Items/exp_gem.tscn") != before_spear_drops + 1:
		_fail("Spear Goblin tidak memberi tepat satu kill dan satu drop EXP")
		return
	if _count_drops_near(spear_position, "res://Scenes/Items/coin.tscn") > before_spear_coins + 1:
		_fail("Spear Goblin memberi lebih dari satu drop koin")
		return
	print("SPEAR GOBLIN AUDIT PASS: aim, damage, wall, kill and XP drop")
	for enemy in defeated:
		enemy.take_damage(10000)
		if not enemy.is_dead or enemy.is_queued_for_deletion() or enemy.is_in_group("Enemy") or enemy.is_physics_processing() or enemy.health_display.visible:
			_fail("Musuh tidak langsung nonaktif atau visualnya langsung dihapus")
			return
		enemy.take_damage(10000)
	if dungeon.player.enemies_killed != kills_before + defeated.size():
		_fail("Kill tidak tercatat tepat sekali per musuh")
		return
	await get_tree().create_timer(0.4).timeout
	for enemy in defeated:
		if not is_instance_valid(enemy) or enemy.collision_layer != 0 or enemy.get_node("Hurtbox").monitorable:
			_fail("Musuh belum menonaktifkan collision saat tumbang")
			return
		var visuals: Node3D = enemy.get_node("Visuals")
		var mesh := visuals.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		if visuals.global_basis.y.normalized().dot(Vector3.UP) > 0.9 or not is_zero_approx(mesh.transparency):
			_fail("Musuh harus tumbang sebelum mulai fade")
			return
	if not dungeon.boss_room_open or is_instance_valid(dungeon.boss_gate) or is_instance_valid(dungeon.boss):
		_fail("Gerbang gagal terbuka atau boss muncul terlalu awal")
		return
	if not "RUANG BOSS TERBUKA" in guide.notice.text:
		_fail("Pemberitahuan boss tidak tampil")
		return
	await get_tree().create_timer(0.68).timeout
	for enemy in defeated:
		if not is_instance_valid(enemy):
			_fail("Musuh dihapus sebelum fade selesai")
			return
		var mesh := enemy.get_node("Visuals").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		if mesh.transparency <= 0.0 or mesh.transparency >= 1.0:
			_fail("Fade musuh tidak berjalan bertahap")
			return
	await get_tree().create_timer(0.65).timeout
	for enemy in defeated:
		if is_instance_valid(enemy):
			_fail("Musuh masih ada setelah fade selesai")
			return
	var original_camera := get_viewport().get_camera_3d()
	dungeon.player.position = dungeon._world_tile(Vector2i(0, -8))
	await get_tree().process_frame
	await get_tree().process_frame
	if not dungeon.boss_intro_started or not is_instance_valid(dungeon.boss) or dungeon.player.process_mode != Node.PROCESS_MODE_DISABLED:
		_fail("Cutscene tidak dimulai saat masuk ruangan")
		return
	var intro_hp: int = dungeon.boss.current_health
	dungeon.boss.take_damage(10)
	if dungeon.boss.current_health != intro_hp or get_viewport().get_camera_3d() == original_camera:
		_fail("Proteksi atau kamera cutscene gagal")
		return
	var intro = dungeon.get_node("BovianIntro")
	await get_tree().create_timer(2.7).timeout
	if not is_instance_valid(intro) or not is_instance_valid(intro.roar_skeleton):
		_fail("Pose auman tidak dimulai")
		return
	var shoulder: int = intro.roar_skeleton.find_bone("L_kata")
	if shoulder < 0 or not intro.roar_original.has(shoulder) or intro.roar_skeleton.get_bone_pose_rotation(shoulder).angle_to(intro.roar_original[shoulder]) < 0.3:
		_fail("Lengan tidak bergerak saat auman")
		return
	await intro.finished
	if not dungeon.boss_intro_finished or dungeon.player.process_mode == Node.PROCESS_MODE_DISABLED or get_viewport().get_camera_3d() != original_camera:
		_fail("Cutscene tidak mengembalikan kamera dan kontrol")
		return
	dungeon.boss.set_physics_process(false)
	if dungeon.boss.global_position.distance_to(dungeon.to_global(dungeon._world_tile(Vector2i(0, -10)))) > 0.5:
		_fail("Boss tidak mendarat di tengah ruangan")
		return
	minimap._reveal_at(minimap._tile_for(dungeon.boss))
	if not minimap._is_enemy_visible(dungeon.boss):
		_fail("Boss tidak terlihat setelah ruangannya dijelajahi")
		return
	if not await _audit_minotaur(dungeon.player, dungeon.boss):
		return
	var player = dungeon.player
	player.position = saved_position
	player.velocity = Vector3.ZERO
	var coins: int = player.coins
	var class_exp: int = Global.class_exp[Global.current_class]
	var class_level: int = Global.class_levels[Global.current_class]
	var boss_position: Vector3 = dungeon.boss.global_position
	var original_time_scale := Engine.time_scale
	dungeon.boss.take_damage(10000)
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_equal_approx(Engine.time_scale, original_time_scale * 0.25):
		_fail("Slow motion tidak dimulai")
		return
	await get_tree().create_timer(0.85, true, false, true).timeout
	if not is_equal_approx(Engine.time_scale, original_time_scale):
		_fail("Kecepatan game tidak dipulihkan")
		return
	if not is_instance_valid(dungeon.boss) or dungeon.completed:
		_fail("Boss menghilang sebelum animasi tumbang")
		return
	await get_tree().create_timer(1.05).timeout
	if not is_instance_valid(dungeon.boss) or dungeon.completed or dungeon.boss.visuals.rotation.x < 1.2:
		_fail("Boss belum tumbang sebelum menghilang")
		return
	var body := dungeon.boss.get_node("Visuals/Bovian/Skeleton3D/Body") as GeometryInstance3D
	if body.transparency <= 0.05 or body.transparency >= 1.0:
		_fail("Boss tidak memudar secara bertahap")
		return
	await get_tree().create_timer(1.0).timeout
	var boss_drops := 0
	for child in get_children():
		if child.scene_file_path in ["res://Scenes/Items/coin.tscn", "res://Scenes/Items/exp_gem.tscn"] and child.global_position.distance_to(boss_position) < 3.0:
			boss_drops += 1
	if boss_drops != 8:
		_fail("Drop boss tidak tetap dekat posisi kematian")
		return
	if not dungeon.completed or player.coins != coins + 50:
		_fail("Dungeon atau hadiah koin gagal")
		return
	if not guide.result.visible or not "30 EXP + 50 koin" in guide.result.text:
		_fail("Hasil kemenangan tidak menampilkan hadiah")
		return
	if Global.class_exp[Global.current_class] == class_exp and Global.class_levels[Global.current_class] == class_level:
		_fail("Hadiah EXP tidak diberikan")
		return
	var rewarded_class_exp: int = Global.class_exp[Global.current_class]
	var rewarded_class_level: int = Global.class_levels[Global.current_class]
	dungeon._on_boss_died()
	if player.coins != coins + 50 or Global.class_exp[Global.current_class] != rewarded_class_exp or Global.class_levels[Global.current_class] != rewarded_class_level:
		_fail("Hadiah diberikan lebih dari sekali")
		return
	print("DUNGEON AUDIT PASS: connected rooms, three enemy types, gate, boss and rewards")
	get_tree().quit(0)

func _audit_spear(dungeon, enemy) -> bool:
	var player = dungeon.player
	var saved_position: Vector3 = player.global_position
	var health: int = player.current_health
	var center: Vector3 = dungeon.to_global(dungeon._world_tile(Vector2i(0, 10)))
	player.set_physics_process(false)
	player.global_position = center + Vector3.RIGHT * 3.0
	enemy.global_position = center + Vector3.LEFT * 3.0
	enemy.spawn_position = enemy.global_position
	var wall := StaticBody3D.new()
	var wall_collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.2, 4, 4)
	wall_collision.shape = shape
	wall.add_child(wall_collision)
	add_child(wall)
	wall.global_position = center + Vector3.UP * 2.0
	await get_tree().physics_frame
	enemy.set_physics_process(true)
	await get_tree().create_timer(0.2, false, true).timeout
	if enemy.is_chasing or enemy.throwing:
		_fail("Spear Goblin mendeteksi pemain melalui dinding")
		return false
	wall_collision.disabled = true
	if not await _wait_for(func(): return enemy.throwing):
		_fail("Spear Goblin tidak melempar saat jalur terbuka")
		return false
	var spear = await _wait_for_spear()
	if not is_instance_valid(spear) or spear.direction.dot(spear.origin.direction_to(enemy.throw_target)) < 0.999:
		_fail("Arah lemparan Spear Goblin meleset dari target")
		return false
	var first_spear: WeakRef = weakref(spear)
	if not await _wait_for(func(): return first_spear.get_ref() == null):
		_fail("Tombak tidak hilang setelah mengenai pemain")
		return false
	var expected := maxi(1, enemy.damage - player.physical_defense)
	if health - player.current_health != expected:
		_fail("Damage tombak pada pemain salah: %s, seharusnya %s" % [health - player.current_health, expected])
		return false
	var after_hit: int = player.current_health
	if not await _wait_for(func(): return enemy.throwing and not enemy.spear_released):
		_fail("Spear Goblin tidak memulai lemparan kedua")
		return false
	wall_collision.disabled = false
	spear = await _wait_for_spear()
	if not is_instance_valid(spear):
		_fail("Tombak kedua tidak dilepas")
		return false
	for frame in range(45):
		if not is_instance_valid(spear):
			break
		if spear.global_position.x > wall.global_position.x + 0.15:
			_fail("Tombak menembus dinding")
			return false
		await get_tree().physics_frame
	if is_instance_valid(spear) or player.current_health != after_hit:
		_fail("Tombak terhalang tidak hilang atau tetap memberi damage")
		return false
	wall.queue_free()
	enemy.set_physics_process(false)
	player.current_health = health
	player.global_position = saved_position
	player.knockback_velocity = Vector3.ZERO
	player.set_physics_process(true)
	return true

func _wait_for_spear() -> Node3D:
	for frame in range(180):
		for child in get_children():
			if child.scene_file_path == "res://Scenes/Skills/spear_projectile.tscn":
				return child
		await get_tree().physics_frame
	return null

func _count_drops_near(position: Vector3, scene_path: String) -> int:
	var count := 0
	for child in get_children():
		if child.scene_file_path == scene_path and child.global_position.distance_to(position) < 3.0:
			count += 1
	return count

func _audit_minotaur(player, boss) -> bool:
	var health: int = player.current_health
	player.set_physics_process(false)
	player.global_position = boss.global_position + Vector3.RIGHT * 2.5
	boss.set_physics_process(true)
	if not await _wait_for(func(): return boss.state == boss.State.SWING):
		_fail("Minotaur tidak mengayun saat pemain dalam jangkauan")
		return false
	player.global_position = boss.global_position + Vector3.RIGHT * (boss.melee_range + 1.0)
	if not await _wait_for(func(): return boss.state != boss.State.SWING) or player.current_health != health:
		_fail("Ayunan Minotaur mengenai pemain di luar jangkauan")
		return false
	player.global_position = boss.global_position + Vector3.RIGHT * 2.5
	if not await _wait_for(func(): return boss.state == boss.State.SWING):
		_fail("Minotaur tidak kembali mengayun setelah pemain mendekat")
		return false
	if not await _wait_for(func(): return boss.state != boss.State.SWING) or health - player.current_health != maxi(1, boss.damage - player.physical_defense):
		_fail("Ayunan Minotaur tidak memberi damage tepat sekali")
		return false
	player.current_health = health
	player.global_position = boss.global_position + Vector3.RIGHT * 5.0
	if not await _wait_for(func(): return boss.state == boss.State.JUMP_WINDUP) or not boss.landing_zone.visible:
		_fail("Minotaur tidak menandai area lompatan")
		return false
	if not await _wait_for(func(): return boss.state == boss.State.LANDING) or health - player.current_health != maxi(1, roundi(boss.damage * 1.5) - player.physical_defense):
		_fail("Pendaratan Minotaur tidak memberi damage tepat sekali")
		return false
	boss.set_physics_process(false)
	player.current_health = health
	player.knockback_velocity = Vector3.ZERO
	player.set_physics_process(true)
	print("MINOTAUR COMBAT AUDIT PASS: swing hit and miss, jump warning and landing damage")
	return true

func _wait_for(condition: Callable) -> bool:
	for frame in range(300):
		if condition.call():
			return true
		await get_tree().physics_frame
	return false

func _fail(message: String) -> void:
	push_error("DUNGEON AUDIT FAIL: " + message)
	get_tree().quit(1)
