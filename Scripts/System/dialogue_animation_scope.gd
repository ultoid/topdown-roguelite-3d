extends Node

var _original_modes: Dictionary = {}
var _manual_mixers: Array[AnimationMixer] = []

func begin(scene: Node) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var nodes: Array[Node] = [scene]
	nodes.append_array(scene.find_children("*", "", true, false))
	var tree_players: Array[Node] = []
	for node in nodes:
		if node is AnimationTree and node.active:
			var source := node.get_node_or_null(node.anim_player)
			if source:
				tree_players.append(source)
	for node in nodes:
		if node is AnimationMixer or node is AnimatedSprite2D or node is AnimatedSprite3D:
			_original_modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_ALWAYS
			if node is AnimationMixer and node.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL and not tree_players.has(node):
				_manual_mixers.append(node)

func _process(delta: float) -> void:
	if not get_tree().paused:
		return
	for mixer in _manual_mixers:
		if is_instance_valid(mixer) and mixer.active:
			mixer.advance(delta)

func restore() -> void:
	for node in _original_modes:
		if is_instance_valid(node):
			node.process_mode = _original_modes[node]
	_original_modes.clear()
	_manual_mixers.clear()

func _exit_tree() -> void:
	restore()
