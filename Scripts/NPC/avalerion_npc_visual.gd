@tool
extends Node3D
class_name AvalerionNpcVisual

const SILVER_SWORD_MESH := preload("res://Assets/Models/Weapons/SilverSword/silver_sword.res")
const SILVER_SHIELD_MESH := preload("res://Assets/Models/Weapons/SilverShield/silver_shield.res")
const CASSIAN_STAFF_SCENE := preload("res://Assets/Models/Player/Cassian/cassian_staff.tscn")

const PROP_DIR := "res://Assets/Models/NPC/Avalerion/Props/"
const DS_KNIGHT_ATLAS := preload("res://Assets/Models/NPC/Avalerion/Props/ds_knight_atlas.png")
const DS_DARIUS_ATLAS := preload("res://Assets/Models/NPC/Avalerion/commander_darius/ds_darius_atlas.png")

static var _prop_cache: Dictionary = {}

@export var npc_display_name: String = ""
@export var npc_role: String = ""
@export var body_texture: Texture2D
@export var body2_texture: Texture2D
@export var eye_texture: Texture2D
@export var mouth_texture: Texture2D
@export var model_scale: float = 12.5
@export var accessory_preset: String = ""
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
		var surf_count := mi.mesh.get_surface_count()
		for si in range(surf_count):
			var orig_mat := mi.mesh.surface_get_material(si)
			var mat_name := orig_mat.resource_name.to_lower() if orig_mat else ""
			# Preserve Blender-sculpted Avalerion hair, veil, gold trim, circlet, and DS pixel-art knight atlas materials
			if mat_name.begins_with("aval_"):
				if orig_mat is BaseMaterial3D:
					var bm := orig_mat as BaseMaterial3D
					bm.cull_mode = BaseMaterial3D.CULL_DISABLED
					if mat_name.contains("ds_"):
						bm.albedo_color = Color.WHITE
						bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
						bm.roughness = 0.88
						bm.metallic = 0.0
						if mat_name.contains("knight_atlas"):
							bm.albedo_texture = DS_KNIGHT_ATLAS
						elif mat_name.contains("darius_atlas"):
							bm.albedo_texture = DS_DARIUS_ATLAS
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
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.roughness = 0.85
			if is_face_decal:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.5
			if lumina_mode:
				mat.emission_enabled = true
				mat.emission = lumina_color
				mat.emission_energy_multiplier = 0.16 if not is_face_decal else 0.10
				if not is_face_decal:
					mat.rim_enabled = true
					mat.rim = 0.65
					mat.rim_tint = 0.75
			mi.set_surface_override_material(si, mat)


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
		"asymmetric_cape":
			var chest := _bone_slot(skel, "mune", "AvalAcc_Chest")
			_attach_glb(chest, "CapeAsym", "prop_cape_asymmetric.glb")
		"paladin_standard":
			_attach_sword(skel, 1.0)
			_attach_shield(skel, 1.0)
		"bastion_flamma":
			var rhand := _bone_slot(skel, "R_te", "AvalAcc_Greatsword")
			_attach_glb(rhand, "SolarGreatsword", "prop_weapon_greatsword.glb", Vector3(-0.004, 0.0, 0.006), Vector3(0.32, 0.0, -1.16))
		"bastion_ventus":
			var rhand := _bone_slot(skel, "R_te", "AvalAcc_Spear")
			_attach_glb(rhand, "WingedSpear", "prop_weapon_spear.glb", Vector3(-0.004, 0.006, 0.006), Vector3(0.18, 0.0, -1.18))
		"bastion_petra":
			_attach_sword(skel, 0.98)
			_attach_shield(skel, 1.18)
		"bastion_maris":
			var rhand := _bone_slot(skel, "R_te", "AvalAcc_Halberd")
			_attach_glb(rhand, "MaritimeHalberd", "prop_weapon_halberd.glb", Vector3(-0.004, 0.006, 0.006), Vector3(0.16, 0.0, -1.18))
		"commander_darius":
			var rhand := _bone_slot(skel, "R_te", "AvalAcc_Greatsword")
			_attach_glb(rhand, "DariusHolySword", "prop_weapon_greatsword.glb", Vector3(-0.004, 0.0, 0.006), Vector3(0.32, 0.0, -1.16), Vector3.ONE * 0.92)
			_attach_shield(skel, 1.12)
		"priest_staff":
			_attach_staff(skel)
			var lhand := _bone_slot(skel, "L_te", "AvalAcc_Book")
			_attach_glb(lhand, "ScriptureBook", "prop_scripture_book_ivory.glb", Vector3(0.006, 0.0, 0.008), Vector3(0.20, -0.35, 1.18))
		"sage_luna":
			var lhand := _bone_slot(skel, "L_te", "AvalAcc_Book")
			var relic := _attach_glb(lhand, "LunaScriptureRelic", "prop_scripture_book_luna.glb", Vector3(0.006, -0.004, 0.012), Vector3.ZERO, Vector3.ONE)
			if relic:
				var bidx := skel.find_bone("L_te")
				if bidx != -1:
					var bone_basis := skel.get_bone_global_pose(bidx).basis.orthonormalized()
					relic.basis = bone_basis.inverse() * Basis.from_euler(Vector3(0.18, -0.45, 0.0))
		"scholar_book":
			var lhand := _bone_slot(skel, "L_te", "AvalAcc_Book")
			_attach_glb(lhand, "ScholarTome", "prop_scripture_book_leather.glb", Vector3(0.006, 0.0, 0.008), Vector3(0.20, -0.35, 1.18))
		"light_artisan":
			var rhand := _bone_slot(skel, "R_te", "AvalAcc_Lantern")
			_attach_glb(rhand, "PrabhaCrystalLantern", "prop_crystal_lantern.glb", Vector3(-0.002, -0.004, 0.008), Vector3(0.0, 0.0, -1.20))
		"sacred_smith":
			var rhand := _bone_slot(skel, "R_te", "AvalAcc_Hammer")
			_attach_glb(rhand, "SacredHammer", "prop_smith_hammer.glb", Vector3(-0.004, 0.0, 0.008), Vector3(0.35, 0.0, -1.16))
		"musician_lyre":
			var lhand := _bone_slot(skel, "L_te", "AvalAcc_Lyre")
			_attach_glb(lhand, "GoldenLyre", "prop_golden_lyre.glb", Vector3(0.008, -0.002, 0.012), Vector3(0.15, -0.35, 1.18))
		"diplomat_scroll":
			var rhand := _bone_slot(skel, "R_te", "AvalAcc_ScrollHand")
			_attach_glb(rhand, "DiplomatScroll", "prop_diplomat_scroll.glb", Vector3(-0.004, 0.0, 0.008), Vector3(0.35, 0.0, -1.15))
		"lumina_primus":
			var head := _bone_slot(skel, "atama", "AvalAcc_LuminaHalo")
			_spin_ring = _attach_glb(head, "SunburstHalo", "prop_lumina_halo.glb", Vector3(0.0, 0.028, -0.024))
		"lumina_arcana":
			var chest := _bone_slot(skel, "mune", "AvalAcc_LuminaRing")
			_spin_ring = _attach_glb(chest, "ArcanaRuneRing", "prop_lumina_rune_ring_gold.glb", Vector3(0.0, 0.016, -0.030))
		"lumina_invictus":
			var chest := _bone_slot(skel, "mune", "AvalAcc_LuminaWings")
			_attach_glb(chest, "InvictusLightWings", "prop_lumina_wings.glb")
		"lumina_warden":
			var chest := _bone_slot(skel, "mune", "AvalAcc_LuminaRing")
			_spin_ring = _attach_glb(chest, "WardenRuneRing", "prop_lumina_rune_ring_azure.glb", Vector3(0.0, 0.016, -0.030))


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


func _attach_glb(parent: Node3D, node_name: String, glb_file: String, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> Node3D:
	var full_path := PROP_DIR + glb_file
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
	inst.rotation = rot
	inst.scale = scl
	parent.add_child(inst)
	for child in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi:
			mi.set_meta("avalerion_accessory", true)
			if mi.mesh:
				for si in range(mi.mesh.get_surface_count()):
					var smat := mi.mesh.surface_get_material(si)
					if smat is BaseMaterial3D:
						var bm := smat as BaseMaterial3D
						bm.cull_mode = BaseMaterial3D.CULL_DISABLED
						if bm.resource_name.to_lower().contains("ds_"):
							bm.albedo_color = Color.WHITE
							bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
							bm.roughness = 0.88
							bm.metallic = 0.0
							if bm.resource_name.to_lower().contains("knight_atlas"):
								bm.albedo_texture = DS_KNIGHT_ATLAS
							elif bm.resource_name.to_lower().contains("darius_atlas"):
								bm.albedo_texture = DS_DARIUS_ATLAS
							if bm.resource_name.to_lower().contains("emblem"):
								bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
								bm.alpha_scissor_threshold = 0.5
	return inst


func _attach_sword(skel: Skeleton3D, s: float) -> void:
	var rhand := _bone_slot(skel, "R_te", "AvalAcc_Sword")
	var mi := MeshInstance3D.new()
	mi.name = "SilverSword"
	mi.mesh = SILVER_SWORD_MESH
	mi.scale = Vector3.ONE * (0.092 * s)
	mi.position = Vector3(-0.006, -0.002, 0.006)
	mi.rotation = Vector3(0.0, 0.0, -0.85)
	mi.set_meta("avalerion_accessory", true)
	rhand.add_child(mi)


func _attach_shield(skel: Skeleton3D, s: float) -> void:
	var lhand := _bone_slot(skel, "L_te", "AvalAcc_Shield")
	var inst := _attach_glb(lhand, "AvalerionKiteShield", "prop_shield_avalerion.glb", Vector3(0.004, -0.004, 0.014), Vector3.ZERO, Vector3.ONE * s)
	if inst:
		var bidx := skel.find_bone("L_te")
		if bidx != -1:
			var bone_basis := skel.get_bone_global_pose(bidx).basis.orthonormalized()
			var desired_basis := Basis.from_euler(Vector3(0.0, 0.45, 0.0))
			inst.basis = (bone_basis.inverse() * desired_basis).scaled(Vector3.ONE * s)


func _attach_staff(skel: Skeleton3D) -> void:
	var rhand := _bone_slot(skel, "R_te", "AvalAcc_Staff")
	var staff := CASSIAN_STAFF_SCENE.instantiate() as Node3D
	if staff:
		staff.name = "AksuaraStaff"
		staff.position = Vector3(-0.005, -0.002, 0.004)
		staff.rotation = Vector3(0.15, 0.0, -0.82)
		staff.scale = Vector3.ONE * 0.92
		rhand.add_child(staff)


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
	label.position = Vector3(0.0, 2.35 if not lumina_mode else 2.65, 0.0)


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
