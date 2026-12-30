extends Node3D

func _ready():
	await get_tree().process_frame
	var player = $Player
	var tree: AnimationTree = player.animation_tree
	var ap: AnimationPlayer = player.animation_player
	print("ANIM libraries=", ap.get_animation_library_list())
	var root = tree.tree_root
	for machine_name in ["BaseStateMachine", "UpperStateMachine"]:
		if not root.has_node(machine_name):
			continue
		var machine = root.get_node(machine_name)
		var states = machine.get_node_list()
		print("ANIM machine=", machine_name, " states=", states.size(), " transitions=", machine.get_transition_count())
		for state in states:
			var node = machine.get_node(state)
			if node is AnimationNodeAnimation:
				var name = node.animation
				if not ap.has_animation(name):
					print("ANIM missing machine=", machine_name, " state=", state, " clip=", name)
	for name in ["base/idle", "base/walk", "base/run", "base/attack", "base/dash"]:
		if ap.has_animation(name):
			var anim = ap.get_animation(name)
			print("ANIM clip=", name, " length=", anim.length, " loop=", anim.loop_mode, " tracks=", anim.get_track_count())
			var skeleton = player.find_child("GeneralSkeleton", true, false)
			var missing = 0
			for track in range(anim.get_track_count()):
				if anim.track_get_type(track) == Animation.TYPE_BLEND_SHAPE:
					continue
				var path = anim.track_get_path(track)
				if path.get_subname_count() > 0 and skeleton.find_bone(path.get_subname(0)) < 0:
					missing += 1
					print("ANIM unresolved path=", path)
			print("ANIM unresolved_bones clip=", name, " count=", missing)
	print("ANIM attack_time_scale_node=", root.has_node("AttackTimeScale"))
	for weapon in ["practice_sword", "practice_long_sword", "practice_staff", "practice_rune", "practice_long_bow"]:
		Global.equipment["main_weapon"] = weapon
		player.play_anim("Run")
		print("ANIM fallback weapon=", weapon, " attack=", player.get_anim_state("Attack"))
	get_tree().quit()
