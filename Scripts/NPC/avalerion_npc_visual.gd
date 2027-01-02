@tool
extends Node3D
class_name AvalerionNpcVisual

const ASSET_ROOT := "res://Assets/Models/NPC/Avalerion/"
const DS_KNIGHT_ATLAS := preload("res://Assets/Models/NPC/Avalerion/Shared/ds_knight_atlas.png")
const DS_LUNA_ATLAS := preload("res://Assets/Models/NPC/Avalerion/sage_luna/ds_luna_atlas.png")
const DS_DARIUS_ATLAS := preload("res://Assets/Models/NPC/Avalerion/commander_darius/ds_darius_atlas.png")

const PROP_OWNERS := {
	"commander_wings": "commander_darius",
	"diplomat_scroll": "diplomat",
	"elder_robe": "civilian_elder",
	"girl_sash": "civilian_child_girl",
	"golden_lyre": "musician",
	"lumina_halo": "lumina_primus",
	"lumina_rune_ring_azure": "lumina_warden",
	"lumina_rune_ring_gold": "lumina_arcana",
	"luna_sash": "sage_luna",
	"maris_halberd": "bastion_maris_guard",
	"priest_hood": "priest_male",
	"scholar_stole": "scholar",
	"scripture_book_leather": "scholar",
	"scripture_book_luna": "sage_luna",
	"smith_hammer": "sacred_smith",
	"warden_mantle": "lumina_warden",
	"weapon_greatsword": "bastion_flamma_guard",
	"weapon_spear": "bastion_ventus_guard",
	"wing_feathers": "lumina_invictus",
	"wing_lantern": "light_artisan",
}

static var _prop_cache: Dictionary = {}

@export var npc_display_name: String = ""
@export var npc_role: String = ""
@export var body_texture: Texture2D
@export var body2_texture: Texture2D
@export var eye_texture: Texture2D
@export var mouth_texture: Texture2D
@export var model_scale: float = 12.5
@export var accessory_preset: String = ""
@export var has_hood: bool = false
@export var lumina_mode: bool = false
@export var lumina_color: Color = Color(1.0, 0.88, 0.52, 1.0)
@export var lumina_hover_height: float = 0.28
@export var show_nameplate: bool = false
@export var interaction_range: float = 3.0
@export var dialogue_lines: PackedStringArray = PackedStringArray()

var _time: float = 0.0
var _dialogue_idx: int = 0
var _visual_root: Node3D = null
var _spin_ring: Node3D = null
var _base_visual_y: float = 0.0


func _ready() -> void:
	_visual_root = get_node_or_null("Visuals") as Node3D
	if not _visual_root:
		_visual_root = Node3D.new()
		_visual_root.name = "Visuals"
		add_child(_visual_root)
	_base_visual_y = lumina_hover_height if lumina_mode else 0.0
	_visual_root.position.y = _base_visual_y

	_apply_materials_and_scale()
	_apply_relaxed_pose()
	_rebuild_accessories()
	_sync_nameplate()

	if not Engine.is_editor_hint() and dialogue_lines.size() > 0:
		add_to_group("Interactable")


func _apply_relaxed_pose() -> void:
	var skel := _find_skeleton()
	if not skel:
		return
	var l_arm_z := -0.78 if lumina_mode else -1.16
	var r_arm_z := 0.78 if lumina_mode else 1.16
	var arm_pitch := 0.22 if lumina_mode else 0.08
	if accessory_preset in ["bastion_maris", "bastion_ventus", "priest_staff"]:
		r_arm_z = 0.93
	if accessory_preset == "light_artisan":
		r_arm_z = 0.69
	if accessory_preset == "musician_lyre":
		l_arm_z = -0.94
	_pose_bone_euler(skel, "L_kata", Vector3(arm_pitch, 0.0, l_arm_z))
	_pose_bone_euler(skel, "R_kata", Vector3(arm_pitch, 0.0, r_arm_z))
	_pose_bone_euler(skel, "L_ude", Vector3(0.28 if lumina_mode else 0.16, 0.0, -0.10))
	_pose_bone_euler(skel, "R_ude", Vector3(0.28 if lumina_mode else 0.16, 0.0, 0.10))


func _pose_bone_euler(skel: Skeleton3D, bone_name: String, delta_euler: Vector3) -> void:
	var idx := skel.find_bone(bone_name)
	if idx == -1:
		return
	var rest_rot := skel.get_bone_rest(idx).basis.get_rotation_quaternion()
	var offset_rot := Quaternion.from_euler(delta_euler)
	skel.set_bone_pose_rotation(idx, rest_rot * offset_rot)


func _apply_materials_and_scale() -> void:
	if not _visual_root:
		return
	var model_root := _visual_root.get_node_or_null("Model") as Node3D
	if model_root:
		model_root.scale = Vector3.ONE * model_scale

	var meshes := _visual_root.find_children("*", "MeshInstance3D", true, false)
	for m in meshes:
		var mi := m as MeshInstance3D
		if not mi or not mi.mesh:
			continue
		if mi.has_meta("avalerion_accessory"):
			continue
		if mi.name == "DS_BackCape":
			mi.visible = accessory_preset not in ["paladin_standard", "bastion_petra"]
		var surf_count := mi.mesh.get_surface_count()
		for si in range(surf_count):
			var orig_mat := mi.mesh.surface_get_material(si)
			var mat_name := orig_mat.resource_name.to_lower() if orig_mat else ""
			# Sculpted pieces have their own materials and atlas UVs.
			if mat_name.begins_with("aval_"):
				_apply_sculpted_material(mi, si, orig_mat)
				continue

			var tex: Texture2D = null
			var is_face_decal := false
			if mat_name.contains("eye"):
				tex = eye_texture
				is_face_decal = true
			elif mat_name.contains("mouth"):
				tex = mouth_texture
				is_face_decal = true
			elif mat_name == "a2" or (si == 1 and body2_texture != null and not mat_name.contains("eye")):
				tex = body2_texture
			else:
				tex = body_texture

			if tex == null:
				continue

			var mat := StandardMaterial3D.new()
			mat.albedo_texture = tex
			mat.albedo_color = Color(0.84, 0.84, 0.84) if is_face_decal else Color(0.76, 0.76, 0.76)
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 0.85
			if is_face_decal:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.5
			if lumina_mode and not is_face_decal:
				mat.emission_enabled = true
				mat.emission = lumina_color
				mat.emission_energy_multiplier = 0.035
				mat.rim_enabled = true
				mat.rim = 0.24
				mat.rim_tint = 0.75
			mi.set_surface_override_material(si, mat)


func _apply_sculpted_material(mi: MeshInstance3D, surface: int, original: Material) -> void:
	if not original is BaseMaterial3D:
		return
	var mat := original.duplicate() as BaseMaterial3D
	var material_name := original.resource_name.to_lower()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.88
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if material_name.contains("knight_atlas"):
		mat.albedo_texture = DS_KNIGHT_ATLAS
	elif material_name.contains("darius_atlas"):
		mat.albedo_texture = DS_DARIUS_ATLAS
	elif material_name.contains("luna_atlas"):
		mat.albedo_texture = DS_LUNA_ATLAS
	if material_name.contains("emblem"):
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
	if material_name == "aval_diplomat_hair":
		mat.albedo_color = Color("79523d")
	if not material_name.contains("rune_glow"):
		mat.albedo_color *= Color(0.86, 0.86, 0.86)
		mat.emission_energy_multiplier = minf(mat.emission_energy_multiplier, 0.06)
	mi.set_surface_override_material(surface, mat)


func _clear_accessories() -> void:
	if not _visual_root:
		return
	for node in _visual_root.find_children("AvalAcc_*", "Node", true, false):
		if node.get_parent():
			node.get_parent().remove_child(node)
		node.queue_free()
	_spin_ring = null


func _rebuild_accessories() -> void:
	_clear_accessories()
	if accessory_preset.is_empty() or not _visual_root:
		return

	var skel := _find_skeleton()
	if not skel:
		return

	match accessory_preset:
		"civilian_child_girl":
			_wear(skel, "girl_sash")
		"civilian_elder":
			_wear(skel, "elder_robe")
		"paladin_standard", "bastion_petra":
			_wear(skel, "plate_armour")
			_wear(skel, "knight_mantle")
			_attach_sword(skel, 1.0)
			_attach_shield(skel, 1.18 if accessory_preset == "bastion_petra" else 1.0)
		"bastion_flamma":
			_wear(skel, "plate_armour")
			_wear(skel, "knight_mantle")
			_hold(skel, "weapon_greatsword", "R_te", Vector3(-0.002, 0.0, 0.004), Vector3(-0.99, 0.0, 2.74), 0.74)
		"bastion_ventus", "bastion_maris":
			_wear(skel, "plate_armour")
			var weapon := "weapon_spear" if accessory_preset == "bastion_ventus" else "maris_halberd"
			_hold(skel, weapon, "R_te", Vector3(-0.006, 0.007, 0.002), Vector3(0, 0, 0.07), 0.79)
		"commander_darius":
			_wear(skel, "commander_wings")
			_attach_sword(skel, 1.06, -0.87)
			_attach_shield(skel, 1.12)
		"priest_staff":
			_wear(skel, "priest_stole")
			if not has_hood:
				_wear(skel, "priest_hood", "atama")
			_hold(skel, "sun_staff", "R_te", Vector3(-0.005, 0.003, 0.005), Vector3(0, 0, 0.06), 1.04)
			_hold(skel, "scripture_book_ivory", "L_te", Vector3(0.004, 0.0, 0.009), Vector3(0.0, 0.2, -0.12))
		"sage_luna":
			_wear(skel, "luna_sash")
			_hold(skel, "scripture_book_luna", "L_te", Vector3(0.008, 0.004, 0.012), Vector3(0.18, -0.45, 0.0), 0.86)
		"scholar_book":
			_wear(skel, "scholar_stole")
			_hold(skel, "scripture_book_leather", "L_te", Vector3(0.005, 0.0, 0.009), Vector3(0.0, 0.25, -0.12))
		"light_artisan":
			_hold(skel, "wing_lantern", "R_te", Vector3(-0.008, -0.015, 0.012), Vector3.ZERO, 1.21)
		"sacred_smith":
			_hold(skel, "smith_hammer", "R_te", Vector3(-0.002, -0.003, 0.005), Vector3(-0.18, 0.0, 2.24), 0.92)
		"musician_lyre":
			_hold(skel, "golden_lyre", "L_te", Vector3(0.003, -0.003, 0.017), Vector3(0.0, -0.22, 0.12), 1.12)
		"diplomat_scroll":
			_hold(skel, "diplomat_scroll", "R_te", Vector3(0.0, 0.0, 0.008), Vector3(0.0, 0.0, 0.76))
		"lumina_primus":
			_wear(skel, "lumina_robe")
			var head := _bone_slot(skel, "atama", "AvalAcc_LuminaHalo")
			_spin_ring = _attach_glb(head, "SunburstHalo", "prop_lumina_halo.glb", Vector3(0.0, 0.026, -0.024))
		"lumina_arcana", "lumina_warden":
			var is_warden := accessory_preset == "lumina_warden"
			_wear(skel, "warden_mantle" if is_warden else "lumina_robe")
			var chest := _bone_slot(skel, "mune", "AvalAcc_LuminaRing")
			var ring := "prop_lumina_rune_ring_azure.glb" if is_warden else "prop_lumina_rune_ring_gold.glb"
			_spin_ring = _attach_glb(chest, "RuneRing", ring, Vector3(0.0, 0.028, -0.035))
		"lumina_invictus":
			_wear(skel, "wing_feathers")


func _find_skeleton() -> Skeleton3D:
	var skels := _visual_root.find_children("*", "Skeleton3D", true, false)
	if skels.size() > 0:
		return skels[0] as Skeleton3D
	return null


func _bone_slot(skel: Skeleton3D, bone_name: String, slot_name: String) -> Node3D:
	var idx := skel.find_bone(bone_name)
	if idx == -1:
		var fallback := Node3D.new()
		fallback.name = slot_name
		_visual_root.add_child(fallback)
		return fallback
	var att := BoneAttachment3D.new()
	att.name = slot_name
	att.bone_name = bone_name
	skel.add_child(att)
	return att


func _attach_glb(parent: Node3D, node_name: String, glb_file: String, pos: Vector3 = Vector3.ZERO) -> Node3D:
	var owner: String = PROP_OWNERS.get(glb_file.trim_prefix("prop_").trim_suffix(".glb"), "Shared")
	var full_path := ASSET_ROOT.path_join(owner).path_join(glb_file)
	var packed: PackedScene = _prop_cache.get(full_path, null) as PackedScene
	if packed == null:
		packed = load(full_path) as PackedScene
		if packed != null:
			_prop_cache[full_path] = packed
	if packed == null:
		push_warning("AvalerionNpcVisual: Missing sculpted prop %s" % full_path)
		return null
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = node_name
	inst.position = pos
	parent.add_child(inst)
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi:
			mi.set_meta("avalerion_accessory", true)
			if mi.mesh:
				for si in range(mi.mesh.get_surface_count()):
					_apply_sculpted_material(mi, si, mi.mesh.surface_get_material(si))
	return inst


func _wear(skel: Skeleton3D, asset: String, bone: String = "mune") -> void:
	var slot := _bone_slot(skel, bone, "AvalAcc_" + asset)
	_attach_glb(slot, asset, "prop_" + asset + ".glb")


func _hold(skel: Skeleton3D, asset: String, bone: String, offset: Vector3, angles: Vector3, size: float = 1.0) -> void:
	var slot := _bone_slot(skel, bone, "AvalAcc_" + asset)
	var prop := _attach_glb(slot, asset, "prop_" + asset + ".glb")
	var index := skel.find_bone(bone)
	if not prop or index < 0:
		return
	# Align in model space, then keep the grip attached as the hand moves.
	var inverse := skel.get_bone_global_pose(index).basis.orthonormalized().inverse()
	prop.position = inverse * offset
	prop.basis = (inverse * Basis.from_euler(angles)).scaled(Vector3.ONE * size)


func _attach_sword(skel: Skeleton3D, size: float, pitch: float = -0.73) -> void:
	_hold(skel, "holy_blade", "R_te", Vector3(-0.002, 0.0, 0.005), Vector3(pitch, 0.0, 2.84), 0.84 * size)


func _attach_shield(skel: Skeleton3D, size: float) -> void:
	_hold(skel, "shield_avalerion", "L_te", Vector3(0.007, 0.0, 0.018), Vector3(0.0, 0.45, 0.0), size)


func _sync_nameplate() -> void:
	var label := get_node_or_null("Nameplate") as Label3D
	if not show_nameplate or npc_display_name.is_empty():
		if label:
			label.visible = false
		return
	if not label:
		label = Label3D.new()
		label.name = "Nameplate"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 30
		label.outline_size = 7
		label.pixel_size = 0.006
		add_child(label)
	label.visible = true
	label.text = npc_display_name if npc_role.is_empty() else "%s\n[%s]" % [npc_display_name, npc_role]
	var height := 2.32
	if lumina_mode:
		height = 3.0
	elif accessory_preset in ["priest_staff", "commander_darius"]:
		height = 2.71
	elif accessory_preset in ["civilian_child_boy", "civilian_child_girl"]:
		height = 1.78
	elif accessory_preset in ["asymmetric_cape", "civilian_young_woman", "civilian_elder"]:
		height = 2.13
	elif accessory_preset in ["paladin_standard", "bastion_flamma", "bastion_petra", "bastion_maris", "bastion_ventus"]:
		height = 2.4
	label.position = Vector3(0.0, height, -0.05)


func on_interact(_player: Node) -> void:
	if dialogue_lines.is_empty():
		return
	var line := dialogue_lines[_dialogue_idx % dialogue_lines.size()]
	_dialogue_idx += 1
	var map_root := get_tree().current_scene
	if map_root and map_root.has_method("show_toast"):
		var prefix := "%s: " % npc_display_name if not npc_display_name.is_empty() else ""
		map_root.show_toast(prefix + line, 3.8)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_time += delta
	if _visual_root:
		if lumina_mode:
			_visual_root.position.y = _base_visual_y + sin(_time * 1.9) * 0.08
		else:
			_visual_root.position.y = sin(_time * 1.6) * 0.012
	if is_instance_valid(_spin_ring):
		_spin_ring.rotation.z += delta * 0.45
