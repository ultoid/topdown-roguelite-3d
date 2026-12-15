extends Node3D

func _enter_tree() -> void:
	# This scene is launched in a fresh game process for the progression playtest.
	Global.inventory = {"leather_armor": 1}
