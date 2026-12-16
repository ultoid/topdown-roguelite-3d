extends CanvasLayer

@onready var health_bar: ProgressBar = $BossHealthBar
@onready var name_label: Label = $BossNameLabel

var boss_ref: Node3D
var player: Node3D
var engaged := false

func _ready() -> void:
	visible = false
	var bosses := get_tree().get_nodes_in_group("Boss")
	if not bosses.is_empty():
		bind_boss(bosses[0])

func bind_boss(boss: Node3D) -> void:
	if boss_ref == boss:
		return
	if is_instance_valid(boss_ref) and boss_ref.health_changed.is_connected(_on_boss_health_changed):
		boss_ref.health_changed.disconnect(_on_boss_health_changed)
		if boss_ref.boss_died.is_connected(_on_boss_died):
			boss_ref.boss_died.disconnect(_on_boss_died)
	boss_ref = boss
	engaged = false
	visible = false
	if not is_instance_valid(boss_ref):
		return
	boss_ref.health_changed.connect(_on_boss_health_changed)
	boss_ref.boss_died.connect(_on_boss_died, CONNECT_ONE_SHOT)
	_on_boss_health_changed(boss_ref.current_health, boss_ref.max_health)
	name_label.text = boss_ref.boss_name

func _process(_delta: float) -> void:
	if not is_instance_valid(boss_ref) or boss_ref.is_dead:
		visible = false
		return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("Player") as Node3D
	if not engaged and is_instance_valid(player) and player.global_position.distance_to(boss_ref.global_position) <= boss_ref.chase_radius:
		engaged = true
	visible = engaged

func _on_boss_health_changed(current: int, maximum: int) -> void:
	health_bar.max_value = maximum
	health_bar.value = clampi(current, 0, maximum)

func _on_boss_died() -> void:
	visible = false
