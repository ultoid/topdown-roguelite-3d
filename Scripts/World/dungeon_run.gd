extends Node3D

const MELEE := preload("res://Scenes/Entities/enemy.tscn")
const RANGED := preload("res://Scenes/Entities/ranged_enemy.tscn")
const MAGIC := preload("res://Scenes/Entities/magic_enemy.tscn")
const BOSS := preload("res://Scenes/Entities/boss_enemy.tscn")
const TILE_SIZE := 3.0
const ROOM_SPACING := 10
const ENEMY_COUNT := 12
const BUFFED_GOBLIN_PHYSICAL_DEFENSE := 0.10
const BUFFED_GOBLIN_MAGIC_DEFENSE := 0.20
const BUFFED_GOBLIN_TINT := Color(1.0, 0.06, 0.06, 0.24)
const BUFFED_GOBLIN_GLOW := 0.08
const REWARD_EXP := 30
const REWARD_COINS := 50
const START_ROOM := Vector2i(0, 1)
const BOSS_ROOM := Vector2i(0, -1)
const Maps := preload("res://Scripts/World/map_transfer.gd")
const ENTRANCE_SPAWN := Vector3(0, 0, 34)
const SAVE_ZONE_RADIUS := 5.0

@export var story_enabled := true

var enemies: Array[Node] = []
var boss: Node
var boss_gate: StaticBody3D
var boss_room_open := false
var boss_intro_started := false
var boss_intro_finished := false
var completed := false
var failed := false
var run_started := false
var checkpoint_notice := ""
var floor_tiles: Dictionary = {}
var random := RandomNumberGenerator.new()

@onready var player = $Player
@onready var objective: Label = $DungeonUI/Objective

func _enter_tree() -> void:
	if not story_enabled:
		return
	checkpoint_notice = Global.load_dungeon_checkpoint()
	if not Global.dungeon_intro_completed:
		Global.inventory.clear()
		for slot in Global.equipment:
			Global.equipment[slot] = ""
		Global.quick_items.fill("")

func _ready() -> void:
	add_to_group("DungeonRun")
	random.randomize()
	_build_dungeon()
	player.position = ENTRANCE_SPAWN if story_enabled else _world_tile(START_ROOM * ROOM_SPACING)
	if story_enabled:
		$Aria.position = Vector3(1.8, 0, 32.5)
		$Aria.service = $Aria.Service.ENTRANCE
		var safe_zone := preload("res://Scripts/World/safe_zone_visual.gd").new()
		add_child(safe_zone)
		safe_zone.global_position = $Aria.global_position
		safe_zone.setup(SAVE_ZONE_RADIUS)
		player._cam3d.global_position = player.global_position + player._cam_offset
	$DungeonUI/Minimap.setup(self, player)
	player.player_died.connect(_on_player_died)
	if story_enabled and not Global.dungeon_intro_completed:
		$Aria.service = $Aria.Service.WELCOME
		$Aria.starter_class_selected.connect(_give_starter_kit, CONNECT_ONE_SHOT)
		$Aria.starter_dialogue_finished.connect(_resume_with_starter_kit, CONNECT_ONE_SHOT | CONNECT_DEFERRED)
		_play_entrance()
	else:
		_start_run()

func can_save_game(candidate: Node3D) -> bool:
	if not story_enabled or not run_started or completed or failed or not is_instance_valid(candidate):
		return false
	var offset: Vector3 = candidate.global_position - $Aria.global_position
	offset.y = 0.0
	return offset.length() <= SAVE_ZONE_RADIUS

func _start_run() -> void:
	run_started = true
	_spawn_enemies()
	$DungeonUI.start_run(checkpoint_notice)

func _play_entrance() -> void:
	var original_player_mode: ProcessMode = player.process_mode
	var original_animation_mode: ProcessMode = player.animation_tree.process_mode
	var hud := get_node("/root/PlayerHUD") as CanvasLayer
	var hud_was_visible := hud.visible
	$DungeonUI.hide()
	hud.hide()
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.animation_tree.process_mode = Node.PROCESS_MODE_ALWAYS
	player.last_direction = Vector3.FORWARD
	player.sprite.rotation.y = PI
	player.play_anim("Walk")
	var camera := Camera3D.new()
	camera.fov = 55.0
	add_child(camera)
	_move_entrance_shot(47.5, camera)
	camera.make_current()
	var walk := create_tween()
	walk.tween_method(_move_entrance_shot.bind(camera), 47.5, ENTRANCE_SPAWN.z, 4.2)
	await walk.finished
	player._cam3d.make_current()
	camera.queue_free()
	hud.visible = hud_was_visible
	player.animation_tree.process_mode = original_animation_mode
	player.process_mode = original_player_mode
	$Aria.on_interact(player)

func _move_entrance_shot(depth: float, camera: Camera3D) -> void:
	player.position = Vector3(0, 0, depth)
	camera.global_position = to_global(player.position + Vector3(0.9, 2.25, 3.5))
	camera.look_at(to_global(player.position + Vector3(0, 1.5, -2.5)), Vector3.UP)

func _give_starter_kit(character_class: String) -> void:
	Global.give_dungeon_starter_kit(character_class)
	$Aria.service = $Aria.Service.ENTRANCE
	player.recalculate_stats()
	player.update_equipped_weapon()
	PlayerHUD._update_quick_items()

func _resume_with_starter_kit() -> void:
	$DungeonUI.show()
	_start_run()

func _process(_delta: float) -> void:
	if not run_started or completed or failed or player.current_health <= 0 or player.is_dead:
		return
	if boss_room_open and not boss_intro_started:
		objective.text = "Ruang boss terbuka di utara"
		var local_player: Vector3 = to_local(player.global_position)
		var center: Vector3 = _world_tile(BOSS_ROOM * ROOM_SPACING)
		if absf(local_player.x - center.x) <= 9.0 and absf(local_player.z - center.z) <= 8.0:
			_start_boss_intro()
		return
	if is_instance_valid(boss):
		var hud := get_node_or_null("BossHUD") as CanvasLayer
		objective.visible = not is_instance_valid(hud) or not hud.visible
		objective.text = "Ruang boss terbuka di utara"
		return
	enemies = enemies.filter(func(enemy): return is_instance_valid(enemy) and not enemy.is_dead and not enemy.is_queued_for_deletion())
	if enemies.is_empty():
		_open_boss_room()
	else:
		objective.text = "Kalahkan semua musuh  |  Tersisa: %d" % enemies.size()

func _world_tile(tile: Vector2i) -> Vector3:
	return Vector3(tile.x * TILE_SIZE, 0, tile.y * TILE_SIZE)

func _build_dungeon() -> void:
	# Read the editable floor tiles so the minimap follows their positions.
	floor_tiles.clear()
	for tile in $DungeonLayout/Floors.get_children():
		if tile is Node3D:
			var local_pos: Vector3 = to_local(tile.global_position)
			floor_tiles[Vector2i(roundi(local_pos.x / TILE_SIZE), roundi(local_pos.z / TILE_SIZE))] = true
	boss_gate = $DungeonLayout/BossGate


func _spawn_enemies() -> void:
	var rooms: Array[Vector2i] = []
	for z in range(-1, 2):
		for x in range(-1, 2):
			var room := Vector2i(x, z)
			if room != START_ROOM and room != BOSS_ROOM:
				rooms.append(room)
	for i in range(rooms.size() - 1, 0, -1):
		var j := random.randi_range(0, i)
		var temp := rooms[i]
		rooms[i] = rooms[j]
		rooms[j] = temp
	# One enemy per room first, then fill remaining slots in randomly selected rooms.
	var occupied := {}
	var melee_enemies: Array[Node3D] = []
	for i in ENEMY_COUNT:
		var room: Vector2i = rooms[i] if i < rooms.size() else rooms[random.randi_range(0, rooms.size() - 1)]
		var tile: Vector2i
		while true:
			tile = room * ROOM_SPACING + Vector2i(random.randi_range(-2, 2), random.randi_range(-2, 2))
			if not occupied.has(tile):
				break
		occupied[tile] = true
		var enemy = [MELEE, RANGED, MAGIC][i % 3].instantiate()
		enemy.position = _world_tile(tile)
		if i % 3 == 0:
			enemy.exp_reward = 2
			melee_enemies.append(enemy)
		add_child(enemy)
		var visuals := enemy.get_node_or_null("Visuals") as Node3D
		if visuals:
			visuals.rotation.y = random.randf_range(-PI, PI)
		enemies.append(enemy)

	if not melee_enemies.is_empty():
		_apply_goblin_defense_buff(melee_enemies[random.randi_range(0, melee_enemies.size() - 1)])


func _apply_goblin_defense_buff(goblin: Node3D) -> void:
	var hurtbox := goblin.get_node("Hurtbox") as EnemyHurtbox
	hurtbox.physical_damage_reduction = BUFFED_GOBLIN_PHYSICAL_DEFENSE
	hurtbox.magic_damage_reduction = BUFFED_GOBLIN_MAGIC_DEFENSE

	for child in goblin.get_node("Visuals").find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if not mesh.mesh:
			continue
		for surface in mesh.mesh.get_surface_count():
			var base_material := mesh.get_active_material(surface) as BaseMaterial3D
			if not base_material:
				continue
			var marked_material := base_material.duplicate() as BaseMaterial3D
			var tint := BUFFED_GOBLIN_TINT
			tint.a = base_material.albedo_color.a
			marked_material.albedo_color = base_material.albedo_color.lerp(tint, BUFFED_GOBLIN_TINT.a)
			marked_material.emission_enabled = true
			marked_material.emission = tint
			marked_material.emission_energy_multiplier = BUFFED_GOBLIN_GLOW
			mesh.set_surface_override_material(surface, marked_material)


func debug_start_boss() -> bool:
	if not OS.has_feature("debug") or not run_started or completed or failed or boss_intro_started or player.is_dead:
		return false
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	if not boss_room_open:
		_open_boss_room()
	player.position = _world_tile(BOSS_ROOM * ROOM_SPACING) + Vector3(0, 0, 6)
	player.velocity = Vector3.ZERO
	if is_instance_valid(player._cam3d):
		player._cam3d.global_position = player.global_position + player._cam_offset
	_start_boss_intro()
	return true

func _open_boss_room() -> void:
	boss_room_open = true
	if is_instance_valid(boss_gate):
		boss_gate.queue_free()
	$DungeonUI.boss_unlocked()

func _start_boss_intro() -> void:
	if boss_intro_started:
		return
	boss_intro_started = true
	boss = BOSS.instantiate()
	boss.position = _world_tile(BOSS_ROOM * ROOM_SPACING)
	boss.show_reward_shop = false
	boss.collect_rewards_on_defeat = story_enabled
	boss.boss_died.connect(_on_boss_died)
	add_child(boss)
	var intro := preload("res://Scripts/World/bovian_intro.gd").new()
	intro.name = "BovianIntro"
	add_child(intro)
	intro.finished.connect(_on_boss_intro_finished)
	intro.start(self, player, boss)

func _on_boss_intro_finished() -> void:
	boss_intro_finished = true
	var hud := preload("res://Scenes/UI/boss_hud.tscn").instantiate()
	hud.name = "BossHUD"
	add_child(hud)
	hud.bind_boss(boss)

func _on_boss_died() -> void:
	if completed or failed or player.is_dead or player.current_health <= 0:
		return
	completed = true
	objective.show()
	player.add_exp(REWARD_EXP)
	player.add_coin(REWARD_COINS)
	objective.text = "DUNGEON SELESAI!  |  Hadiah: %d EXP + %d koin" % [REWARD_EXP, REWARD_COINS]
	$DungeonUI.show_victory(REWARD_EXP, REWARD_COINS)
	if story_enabled:
		player.velocity = Vector3.ZERO
		player.play_anim("Idle")
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.animation_tree.process_mode = Node.PROCESS_MODE_ALWAYS
		await get_tree().create_timer(2.0).timeout
		Maps.go(get_tree(), Maps.REST_ROOM)

func _on_player_died(_time: float, _kills: int, _level: int, _coins: int) -> void:
	if completed:
		return
	failed = true
	objective.text = "Dungeon gagal. Coba lagi."
	$DungeonUI.show_defeat()
