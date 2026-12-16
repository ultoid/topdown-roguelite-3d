extends Node3D

const DISPLAY_SECONDS := 4.0

var hp_bar: ProgressBar
var trail_bar: ProgressBar
var sprite: Sprite3D
var remaining := 0.0
var trail_tween: Tween

func configure(height: float, maximum: int) -> void:
	position.y = height
	var viewport := SubViewport.new()
	viewport.size = Vector2i(100, 14)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(viewport)
	trail_bar = _make_bar(Color(1.0, 0.72, 0.46), maximum)
	viewport.add_child(trail_bar)
	hp_bar = _make_bar(Color(0.8, 0.12, 0.1), maximum)
	var transparent := StyleBoxEmpty.new()
	hp_bar.add_theme_stylebox_override("background", transparent)
	viewport.add_child(hp_bar)
	sprite = Sprite3D.new()
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture = viewport.get_texture()
	sprite.no_depth_test = false
	sprite.pixel_size = 0.01
	sprite.visible = false
	add_child(sprite)

func _make_bar(color: Color, maximum: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.size = Vector2(100, 14)
	bar.max_value = maximum
	bar.value = maximum
	bar.show_percentage = false
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.08, 0.055, 0.045, 0.95)
	background.border_width_left = 1
	background.border_width_right = 1
	background.border_width_top = 1
	background.border_width_bottom = 1
	background.border_color = Color(0.85, 0.77, 0.64)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	return bar

func show_damage(current: int, maximum: int) -> void:
	if current <= 0:
		sprite.hide()
		remaining = 0.0
		return
	hp_bar.max_value = maximum
	trail_bar.max_value = maximum
	hp_bar.value = current
	remaining = DISPLAY_SECONDS
	if trail_tween:
		trail_tween.kill()
	trail_tween = create_tween()
	trail_tween.tween_property(trail_bar, "value", float(current), 0.3).set_delay(0.12)

func _process(delta: float) -> void:
	if not sprite:
		return
	remaining = maxf(0.0, remaining - delta)
	var enemy := get_parent()
	var player := get_tree().get_first_node_in_group("Player")
	var targeted: bool = is_instance_valid(player) and player.get("locked_target") == enemy
	sprite.visible = enemy.get("current_health") > 0 and (remaining > 0.0 or targeted)
