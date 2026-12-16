extends Node3D

const MELEE := preload("res://Scenes/Entities/enemy.tscn")
const RANGED := preload("res://Scenes/Entities/ranged_enemy.tscn")
const BOSS := preload("res://Scenes/Entities/boss_enemy.tscn")
const TILE_SIZE := 3.0
const ROOM_SPACING := 10
const ENEMY_COUNT := 12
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
	enemies = enemies.filter(func(enemy): return is_instance_valid(enemy) and not enemy.is_queued_for_deletion())
	if enemies.is_empty():
		_open_boss_room()
	else:
		objective.text = "Kalahkan semua musuh  |  Tersisa: %d" % enemies.size()

func _world_tile(tile: Vector2i) -> Vector3:
	return Vector3(tile.x * TILE_SIZE, 0, tile.y * TILE_SIZE)

func _build_dungeon() -> void:
	# Nine rooms, joined by three-tile-wide passages. The boss has one entrance.
	for z in range(-1, 2):
		for x in range(-1, 2):
			var center := Vector2i(x, z) * ROOM_SPACING
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					floor_tiles[center + Vector2i(dx, dz)] = true
			if x < 1 and Vector2i(x, z) != BOSS_ROOM and Vector2i(x + 1, z) != BOSS_ROOM:
				for step in range(4, 7):
					for width in range(-1, 2):
						floor_tiles[center + Vector2i(step, width)] = true
			if z < 1:
				for step in range(4, 7):
					for width in range(-1, 2):
						floor_tiles[center + Vector2i(width, step)] = true

	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_texture = preload("res://Assets/Maps/Texture/Ground085_1K-PNG_Color.png")
	floor_material.albedo_color = Color(0.76, 0.69, 0.61)
	floor_material.roughness = 1.0
	floor_material.uv1_triplanar = true
	floor_material.uv1_world_triplanar = true
	floor_material.uv1_scale = Vector3(0.32, 0.32, 0.32)
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_texture = preload("res://Assets/Maps/Texture/Rock030_1K-PNG_Color.png")
	wall_material.albedo_color = Color(0.78, 0.77, 0.73)
	wall_material.roughness = 0.95
	wall_material.uv1_triplanar = true
	wall_material.uv1_world_triplanar = true
	wall_material.uv1_scale = Vector3(0.4, 0.4, 0.4)
	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(TILE_SIZE, 0.3, TILE_SIZE)
	tile_mesh.material = floor_material
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(TILE_SIZE, 3.0, TILE_SIZE)
	wall_mesh.material = wall_material
	var walls := {}
	for tile: Vector2i in floor_tiles:
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var adjacent: Vector2i = tile + direction
			if not floor_tiles.has(adjacent):
				walls[adjacent] = true
	_add_multimesh(tile_mesh, floor_tiles.keys(), -0.15)
	_add_multimesh(wall_mesh, walls.keys(), 1.5)
	var static_body := StaticBody3D.new()
	static_body.name = "DungeonCollision"
	add_child(static_body)
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(90, 0.3, 90)
	var floor_collision := CollisionShape3D.new()
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.15
	static_body.add_child(floor_collision)
	var wall_shape := BoxShape3D.new()
	wall_shape.size = wall_mesh.size
	for tile: Vector2i in walls:
		var collision := CollisionShape3D.new()
		collision.shape = wall_shape
		collision.position = _world_tile(tile) + Vector3.UP * 1.5
		static_body.add_child(collision)
	_build_gate()

func _add_multimesh(mesh: Mesh, tiles: Array, height: float) -> void:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = tiles.size()
	for i in tiles.size():
		instances.set_instance_transform(i, Transform3D(Basis.IDENTITY, _world_tile(tiles[i]) + Vector3.UP * height))
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = instances
	add_child(visual)

func _build_gate() -> void:
	boss_gate = StaticBody3D.new()
	boss_gate.name = "BossGate"
	boss_gate.position = _world_tile(Vector2i(0, -5)) + Vector3.UP * 1.5
	add_child(boss_gate)
	var gate_size := Vector3(TILE_SIZE * 3, 3, 0.5)
	var iron := StandardMaterial3D.new()
	iron.albedo_texture = preload("res://Assets/Maps/Texture/Rock030_1K-PNG_Color.png")
	iron.albedo_color = Color(0.72, 0.61, 0.5)
	iron.metallic = 0.55
	iron.roughness = 0.75
	iron.uv1_triplanar = true
	iron.uv1_scale = Vector3(1.2, 1.2, 1.2)
	# A portcullis retains the same invisible collision as the original gate.
	for i in 13:
		_add_gate_bar(Vector3(-4.2 + i * 0.7, 0, 0), Vector3(0.19, 3.0, 0.32), iron)
	for y in [-1.1, 0.0, 1.1]:
		_add_gate_bar(Vector3(0, y, 0), Vector3(9.0, 0.24, 0.42), iron)
	for x in [-4.35, 4.35]:
		_add_gate_bar(Vector3(x, 0, 0), Vector3(0.3, 3.0, 0.5), iron)
	var shape := BoxShape3D.new()
	shape.size = gate_size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	boss_gate.add_child(collision)


func _add_gate_bar(at: Vector3, bar_size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = bar_size
	mesh.material = material
	var visual := MeshInstance3D.new()
	visual.position = at
	visual.mesh = mesh
	boss_gate.add_child(visual)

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
	for i in ENEMY_COUNT:
		var room: Vector2i = rooms[i] if i < rooms.size() else rooms[random.randi_range(0, rooms.size() - 1)]
		var tile: Vector2i
		while true:
			tile = room * ROOM_SPACING + Vector2i(random.randi_range(-2, 2), random.randi_range(-2, 2))
			if not occupied.has(tile):
				break
		occupied[tile] = true
		var enemy = (MELEE if i % 2 == 0 else RANGED).instantiate()
		enemy.position = _world_tile(tile)
		if i % 2 == 0:
			enemy.exp_reward = 2
		add_child(enemy)
		enemies.append(enemy)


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
