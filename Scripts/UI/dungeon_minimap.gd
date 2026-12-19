extends Control

const TILE_PIXELS := 4.5
const MAP_MIN := Vector2i(-13, -13)
const MAP_SIZE := 27
const PADDING := Vector2(8, 22)

var dungeon: Node3D
var player: Node3D
var revealed: Dictionary = {}
var player_tile := Vector2i(9999, 9999)
var gate_locked := true
var marker_refresh := 0.0

func setup(dungeon_node: Node3D, player_node: Node3D) -> void:
	dungeon = dungeon_node
	player = player_node
	_update_player_tile()

func _process(delta: float) -> void:
	if not is_instance_valid(dungeon) or not is_instance_valid(player):
		return
	_update_player_tile()
	var locked: bool = is_instance_valid(dungeon.boss_gate) and not dungeon.boss_gate.is_queued_for_deletion()
	if gate_locked != locked:
		gate_locked = locked
		queue_redraw()
	marker_refresh -= delta
	if marker_refresh <= 0.0:
		marker_refresh = 0.1
		queue_redraw()

func _tile_for(node: Node3D) -> Vector2i:
	var local_position: Vector3 = dungeon.to_local(node.global_position)
	return Vector2i(roundi(local_position.x / dungeon.TILE_SIZE), roundi(local_position.z / dungeon.TILE_SIZE))

func _is_enemy_visible(enemy: Node) -> bool:
	return is_instance_valid(enemy) and enemy is Node3D and not enemy.is_queued_for_deletion() and enemy.get("current_health") > 0 and revealed.has(_tile_for(enemy))

func _marker_position(node: Node3D) -> Vector2:
	var local_position: Vector3 = dungeon.to_local(node.global_position)
	return PADDING + (Vector2(local_position.x, local_position.z) / dungeon.TILE_SIZE - Vector2(MAP_MIN) + Vector2(0.5, 0.5)) * TILE_PIXELS

func _update_player_tile() -> void:
	var position_in_dungeon: Vector3 = dungeon.to_local(player.global_position)
	var tile := Vector2i(roundi(position_in_dungeon.x / dungeon.TILE_SIZE), roundi(position_in_dungeon.z / dungeon.TILE_SIZE))
	if tile == player_tile:
		return
	player_tile = tile
	if dungeon.floor_tiles.has(tile):
		_reveal_at(tile)
	queue_redraw()

func _reveal_at(tile: Vector2i) -> void:
	for room_z in range(-1, 2):
		for room_x in range(-1, 2):
			var center: Vector2i = Vector2i(room_x, room_z) * dungeon.ROOM_SPACING
			var offset: Vector2i = tile - center
			if absi(offset.x) <= 3 and absi(offset.y) <= 3:
				for z in range(-3, 4):
					for x in range(-3, 4):
						revealed[center + Vector2i(x, z)] = true
				return
	# Reveal the corridor's full width at the player's position.
	for offset in range(-1, 2):
		for candidate in [tile + Vector2i(offset, 0), tile + Vector2i(0, offset)]:
			if dungeon.floor_tiles.has(candidate):
				revealed[candidate] = true

func _draw() -> void:
	var map_extent := Vector2.ONE * MAP_SIZE * TILE_PIXELS
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.045, 0.065, 0.90))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.46, 0.49, 0.54, 0.8), false, 1.0)
	draw_string(get_theme_font("font", "Label"), Vector2(8, 15), "PETA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.87, 0.72))
	draw_rect(Rect2(PADDING, map_extent), Color(0.07, 0.08, 0.1, 0.9))
	for tile: Vector2i in revealed:
		var at := PADDING + Vector2(tile - MAP_MIN) * TILE_PIXELS
		draw_rect(Rect2(at, Vector2.ONE * TILE_PIXELS), Color(0.68, 0.7, 0.68, 0.14))
		var edge := Color(0.92, 0.95, 0.88, 0.95)
		if not dungeon.floor_tiles.has(tile + Vector2i.UP):
			draw_line(at, at + Vector2(TILE_PIXELS, 0), edge, 1.4)
		if not dungeon.floor_tiles.has(tile + Vector2i.DOWN):
			draw_line(at + Vector2(0, TILE_PIXELS), at + Vector2(TILE_PIXELS, TILE_PIXELS), edge, 1.4)
		if not dungeon.floor_tiles.has(tile + Vector2i.LEFT):
			draw_line(at, at + Vector2(0, TILE_PIXELS), edge, 1.4)
		if not dungeon.floor_tiles.has(tile + Vector2i.RIGHT):
			draw_line(at + Vector2(TILE_PIXELS, 0), at + Vector2(TILE_PIXELS, TILE_PIXELS), edge, 1.4)
	var gate_tile := Vector2i(0, -5)
	if gate_locked and revealed.has(gate_tile):
		var gate_at := PADDING + Vector2(gate_tile - MAP_MIN) * TILE_PIXELS
		draw_rect(Rect2(gate_at, Vector2.ONE * TILE_PIXELS), Color(0.95, 0.5, 0.15))
	if dungeon.boss_room_open and not dungeon.completed:
		var destination := PADDING + (Vector2(Vector2i(0, -10) - MAP_MIN) + Vector2(0.5, 0.5)) * TILE_PIXELS
		draw_colored_polygon(PackedVector2Array([destination + Vector2(0, -5), destination + Vector2(4, 3), destination + Vector2(-4, 3)]), Color(1.0, 0.75, 0.2))
	for enemy in dungeon.enemies:
		if is_instance_valid(enemy) and _is_enemy_visible(enemy):
			draw_circle(_marker_position(enemy), 2.7, Color(1.0, 0.25, 0.2))
	if is_instance_valid(dungeon.boss) and _is_enemy_visible(dungeon.boss):
		var at := _marker_position(dungeon.boss)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)]), Color(0.8, 0.35, 1.0))
	if revealed.has(player_tile):
		var marker := _marker_position(player)
		draw_circle(marker, 3.0, Color(1.0, 0.85, 0.2))
