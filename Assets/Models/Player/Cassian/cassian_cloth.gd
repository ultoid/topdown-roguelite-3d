@tool
extends Node3D

@onready var robe: MeshInstance3D = $Cassian_Robe
@onready var mantle: MeshInstance3D = $Cassian_Mantle
@onready var pouch: MeshInstance3D = $Cassian_BookPouch

var rig: Skeleton3D
var hips: int
var knees: Array[int]
var feet: Array[int]
var panels: Array[int]
var robe_stride: int
var mantle_stride: int
var pouch_forward: int


func _ready() -> void:
	rig = get_parent() as Skeleton3D
	if not rig:
		return
	hips = rig.find_bone("Hips")
	knees = [rig.find_bone("LeftLowerLeg"), rig.find_bone("RightLowerLeg")]
	feet = [rig.find_bone("LeftFoot"), rig.find_bone("RightFoot")]
	panels = [
		robe.find_blend_shape_by_name("L - forward"), robe.find_blend_shape_by_name("L - rear"),
		robe.find_blend_shape_by_name("R - forward"), robe.find_blend_shape_by_name("R - rear"),
	]
	robe_stride = robe.find_blend_shape_by_name("Running stride")
	mantle_stride = mantle.find_blend_shape_by_name("Running stride")
	pouch_forward = pouch.find_blend_shape_by_name("Forward stride")
	rig.skeleton_updated.connect(_update_cloth)
	_update_cloth()


func _update_cloth() -> void:
	var waist := rig.get_bone_global_pose(hips).origin
	var stride := 0.0
	var left_forward := 0.0
	for side in 2:
		var knee := rig.get_bone_global_pose(knees[side]).origin - waist
		var foot := rig.get_bone_global_pose(feet[side]).origin - waist
		# The Luneth skeleton faces +Z. The knee leads the front panel and the heel pulls the back.
		var forward := 0.8 * smoothstep(0.004, 0.021, knee.z + 0.35 * foot.z)
		var rear := 0.65 * smoothstep(0.005, 0.031, -foot.z - 0.35 * knee.z)
		robe.set_blend_shape_value(panels[side * 2], forward)
		robe.set_blend_shape_value(panels[side * 2 + 1], rear)
		stride = maxf(stride, smoothstep(0.018, 0.032, -foot.z))
		if side == 0:
			left_forward = forward
	# The rear panels already follow the heel, so use a smaller shared flare on the hem.
	robe.set_blend_shape_value(robe_stride, stride * 0.35)
	mantle.set_blend_shape_value(mantle_stride, stride * 0.65)
	pouch.set_blend_shape_value(pouch_forward, left_forward * 0.65)
