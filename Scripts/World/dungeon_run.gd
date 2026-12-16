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

var enemies: Array[Node] = []
var boss: Node
var boss_gate: StaticBody3D
var boss_room_open := false
var boss_intro_started := false
var boss_intro_finished := false
var completed := false
var failed := false
var floor_tiles: Dictionary = {}
var random := RandomNumberGenerator.new()

@onready var player = $Player
@onready var objective: Label = $DungeonUI/Objective

func _ready() -> void:
	add_to_group("DungeonRun")
	random.randomize()
	_build_dungeon()
	player.position = _world_tile(START_ROOM * ROOM_SPACING)
	$DungeonUI/Minimap.setup(self, player)
	player.player_died.connect(_on_player_died)
	_spawn_enemies()

func _process(_delta: float) -> void:
	if completed or failed or player.current_health <= 0 or player.is_dead:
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
	if not OS.has_feature("debug") or completed or failed or boss_intro_started or player.is_dead:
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

func _on_player_died(_time: float, _kills: int, _level: int, _coins: int) -> void:
	if completed:
		return
	failed = true
	objective.text = "Dungeon gagal. Coba lagi."
	$DungeonUI.show_defeat()
