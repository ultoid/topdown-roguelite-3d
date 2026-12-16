extends Node3D

func _ready() -> void:
	var boss = $BossEnemy
	var player = $Player
	boss.set_physics_process(false)
	$MeleeEnemy.set_physics_process(false)
	$RangedEnemy.set_physics_process(false)
	await get_tree().physics_frame
	player.global_position = boss.global_position + Vector3(0, 0, 8)
	boss.jump_target = boss.global_position
	var health: int = player.current_health
	boss._land()
	if not get_node_or_null("BovianImpact") or player.current_health != health:
		_fail("Miss did not produce an effect or caused damage")
		return
	await get_tree().create_timer(1.4).timeout
	if get_node_or_null("BovianImpact"):
		_fail("Impact did not clean itself up")
		return
	player.global_position = boss.global_position + Vector3(0, 0, 1.5)
	boss.jump_target = player.global_position
	boss._land()
	if not get_node_or_null("BovianImpact") or player.current_health >= health:
		_fail("Hit did not produce an effect and damage")
		return
	print("BOVIAN IMPACT AUDIT PASS: miss, hit, impact and cleanup")
	get_tree().quit(0)

func _fail(message: String) -> void:
	push_error("BOVIAN IMPACT AUDIT FAIL: " + message)
	get_tree().quit(1)
