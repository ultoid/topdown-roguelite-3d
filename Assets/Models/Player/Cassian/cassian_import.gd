@tool
extends EditorScenePostImport

const BONE_NAMES := {
	"trans": "Hips", "hara": "Spine", "mune": "Chest", "kubi": "Neck", "atama": "Head",
	"L_momo": "LeftUpperLeg", "L_hiza": "LeftLowerLeg", "L_asi": "LeftFoot",
	"R_momo": "RightUpperLeg", "R_hiza": "RightLowerLeg", "R_asi": "RightFoot",
	"L_sakotu": "LeftShoulder", "L_kata": "LeftUpperArm", "L_ude": "LeftLowerArm", "L_te": "LeftHand",
	"R_sakotu": "RightShoulder", "R_kata": "RightUpperArm", "R_ude": "RightLowerArm", "R_te": "RightHand",
}
const TEXTURES := {
	"a": preload("res://Assets/Models/Player/Cassian/cassian_atlas.png"),
	"Cassian_Cloth": preload("res://Assets/Models/Player/Cassian/cassian_atlas.png"),
	"eye": preload("res://Assets/Models/Player/Cassian/eye.png"),
	"mouth": preload("res://Assets/Models/Player/Cassian/mouth.png"),
}

func _post_import(scene: Node) -> Object:
	var model := scene.get_node("Armature") as Node3D
	var skeleton := model.get_node("Skeleton3D") as Skeleton3D
	var model_meshes := Node3D.new()
	model_meshes.name = "Cassian"
	model_meshes.set_script(preload("res://Assets/Models/Player/Cassian/cassian_cloth.gd"))
	for mesh in skeleton.find_children("*", "MeshInstance3D", true, false):
		skeleton.remove_child(mesh)
		model_meshes.add_child(mesh)
		mesh.owner = model_meshes
		mesh.skeleton = NodePath("../..")

		if mesh.skin:
			for index in mesh.skin.get_bind_count():
				var bone: StringName = mesh.skin.get_bind_name(index)
				if BONE_NAMES.has(bone):
					mesh.skin.set_bind_name(index, BONE_NAMES[bone])
		for index in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			material.albedo_texture = TEXTURES[material.resource_name]
			material.vertex_color_use_as_albedo = false
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if material.resource_name in ["eye", "mouth"] else BaseMaterial3D.TRANSPARENCY_DISABLED
			material.alpha_scissor_threshold = 0.5

	scene.free()
	return model_meshes
