extends Node3D
class_name StaffMagicAura

var _time: float = 0.0
var _energy_weight: float = 1.0
var _core: MeshInstance3D
var _nebula_back: MeshInstance3D
var _ring_outer: MeshInstance3D
var _ring_inner: MeshInstance3D
var _wisps: Array[Dictionary] = []
var _staff_node: Node3D
var _anim_player: AnimationPlayer
var _body_owner: CharacterBody3D


func _ready() -> void:
	_build_visuals()
	_cache_owner_refs()
	var active := _should_show_aura()
	_energy_weight = 1.0 if active else 0.0
	visible = active


func _cache_owner_refs() -> void:
	var curr: Node = get_parent()
	while curr != null:
		if not is_instance_valid(_staff_node):
			var slot := curr.find_child("Slot_Weapon", true, false)
			if slot:
				var staff := slot.get_node_or_null("Staff") as Node3D
				if staff:
					_staff_node = staff
		if not is_instance_valid(_anim_player):
			var ap := curr.get_node_or_null("AnimationPlayer") as AnimationPlayer
			if ap:
				_anim_player = ap
		if not is_instance_valid(_body_owner) and curr is CharacterBody3D:
			_body_owner = curr as CharacterBody3D
			break
		curr = curr.get_parent()


func _should_show_aura() -> bool:
	if not is_instance_valid(_staff_node):
		_cache_owner_refs()
	if not is_instance_valid(_staff_node) or not _staff_node.visible:
		return false
	if is_instance_valid(_body_owner):
		var vel: Vector3 = _body_owner.velocity
		if Vector2(vel.x, vel.z).length() > 0.12:
			return false
		if _body_owner.get("is_dashing") == true or _body_owner.get("is_attacking") == true or _body_owner.get("is_casting") == true or _body_owner.get("is_animating_skill") == true or _body_owner.get("is_jumping") == true or _body_owner.get("is_downed") == true or _body_owner.get("is_dead") == true:
			return false
		var sm = _body_owner.get("state_machine")
		if sm != null and sm.has_method("get_current_node"):
			var cur_state := String(sm.get_current_node()).to_lower()
			if not cur_state.is_empty():
				return "idle" in cur_state
	if is_instance_valid(_anim_player):
		var cur_anim := String(_anim_player.current_animation).to_lower()
		if not cur_anim.is_empty():
			return "idle" in cur_anim
	return true


func _build_visuals() -> void:
	# Rich translucent golden-light backing swirl (normal alpha blend so aura stays vivid even on bright daytime sky)
	var nebula_shader := Shader.new()
	nebula_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec3 color_deep : source_color = vec3(0.76, 0.48, 0.08);
uniform vec3 color_mid : source_color = vec3(1.0, 0.84, 0.34);
uniform float spin_speed = 2.2;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float spiral = sin(angle * 3.0 - r * 8.5 + TIME * spin_speed) * 0.5 + 0.5;
	float spiral2 = sin(angle * 2.0 - r * 5.0 + TIME * spin_speed * 0.65) * 0.5 + 0.5;
	float ring = smoothstep(0.98, 0.38, r) * smoothstep(0.05, 0.28, r);
	float center = smoothstep(0.45, 0.0, r);
	float mask = ring * (0.38 + 0.62 * spiral * spiral2) + center * 0.52;
	vec3 col = mix(color_deep, color_mid, clamp(spiral * 0.6 + center * 0.6, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(mask * 0.62, 0.0, 0.68);
}
"""
	var nebula_mat := ShaderMaterial.new()
	nebula_mat.shader = nebula_shader
	_nebula_back = MeshInstance3D.new()
	var q_neb := QuadMesh.new()
	q_neb.size = Vector2(0.040, 0.040)
	_nebula_back.mesh = q_neb
	_nebula_back.material_override = nebula_mat
	_nebula_back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_nebula_back)

	# Luminous arcane core sphere
	_core = MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.0038
	core_mesh.height = 0.0076
	core_mesh.radial_segments = 12
	core_mesh.rings = 6
	_core.mesh = core_mesh
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.99, 0.90, 0.96)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 0.86, 0.42)
	core_mat.emission_energy_multiplier = 2.5
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_core.material_override = core_mat
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)

	# Swirling radiant light vortex + 4-pointed star flare shader
	var vortex_shader := Shader.new()
	vortex_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec3 color_inner : source_color = vec3(1.0, 0.98, 0.88);
uniform vec3 color_outer : source_color = vec3(1.0, 0.74, 0.20);
uniform float spin_speed = 2.8;
uniform float arms = 3.0;
uniform float star_strength = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float swirl = sin(angle * arms - r * 8.0 + TIME * spin_speed) * 0.5 + 0.5;
	float swirl2 = sin(angle * (arms + 1.0) + r * 5.2 - TIME * spin_speed * 0.75) * 0.5 + 0.5;
	float ribbons = pow(swirl, 1.6) * (0.45 + 0.55 * swirl2);
	float ring = smoothstep(0.98, 0.34, r) * smoothstep(0.08, 0.30, r);
	// Crisp 4-point arcane star glint at center
	float s_ang = angle + TIME * 0.7;
	float spikes = pow(abs(cos(s_ang * 2.0)), 6.0);
	float star = smoothstep(0.52, 0.0, r) * (0.42 + 0.85 * spikes) * star_strength;
	float pattern = ring * ribbons * 1.15 + star;
	vec3 col = mix(color_outer, color_inner, clamp(star + (1.0 - r) * 0.42, 0.0, 1.0));
	ALBEDO = col * 1.35;
	ALPHA = clamp(pattern * 0.92, 0.0, 0.96);
}
"""
	var outer_mat := ShaderMaterial.new()
	outer_mat.shader = vortex_shader
	outer_mat.set_shader_parameter("spin_speed", 3.0)
	outer_mat.set_shader_parameter("arms", 3.0)
	outer_mat.set_shader_parameter("star_strength", 1.0)

	_ring_outer = MeshInstance3D.new()
	var q_outer := QuadMesh.new()
	q_outer.size = Vector2(0.038, 0.038)
	_ring_outer.mesh = q_outer
	_ring_outer.material_override = outer_mat
	_ring_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_outer)

	var inner_mat := ShaderMaterial.new()
	inner_mat.shader = vortex_shader
	inner_mat.set_shader_parameter("color_inner", Color(1.0, 0.97, 0.84))
	inner_mat.set_shader_parameter("color_outer", Color(0.98, 0.78, 0.26))
	inner_mat.set_shader_parameter("spin_speed", -3.8)
	inner_mat.set_shader_parameter("arms", 4.0)
	inner_mat.set_shader_parameter("star_strength", 0.35)

	_ring_inner = MeshInstance3D.new()
	var q_inner := QuadMesh.new()
	q_inner.size = Vector2(0.030, 0.030)
	_ring_inner.mesh = q_inner
	_ring_inner.material_override = inner_mat
	_ring_inner.rotation_degrees = Vector3(62.0, 24.0, 0.0)
	_ring_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring_inner)

	# Orbiting glowing arcane wisps
	var wisp_mesh := SphereMesh.new()
	wisp_mesh.radius = 0.0017
	wisp_mesh.height = 0.0034
	wisp_mesh.radial_segments = 6
	wisp_mesh.rings = 4
	var wisp_mat := StandardMaterial3D.new()
	wisp_mat.albedo_color = Color(1.0, 0.94, 0.68, 0.95)
	wisp_mat.emission_enabled = true
	wisp_mat.emission = Color(1.0, 0.80, 0.28)
	wisp_mat.emission_energy_multiplier = 2.4
	wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wisp_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	for i in range(7):
		var w := MeshInstance3D.new()
		w.mesh = wisp_mesh
		w.material_override = wisp_mat
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(w)
		_wisps.append({
			"node": w,
			"radius": 0.010 + float(i % 3) * 0.0034,
			"speed": 2.4 + float(i % 2) * 1.15,
			"phase": float(i) * TAU / 7.0,
			"tilt": 0.55 + float(i % 3) * 0.35,
		})


func _face_camera(node: MeshInstance3D, cam: Camera3D, spin_z: float) -> void:
	if is_instance_valid(cam) and node.global_position.distance_squared_to(cam.global_position) > 0.0001:
		var to_cam := (cam.global_position - node.global_position).normalized()
		if absf(to_cam.dot(Vector3.UP)) < 0.99:
			node.look_at(cam.global_position, Vector3.UP)
			node.rotate_object_local(Vector3.FORWARD, spin_z)
			return
	node.rotation.z = spin_z


func _process(delta: float) -> void:
	var want_show := _should_show_aura()
	var target_w := 1.0 if want_show else 0.0
	var rate := 5.5 if want_show else 14.0
	_energy_weight = move_toward(_energy_weight, target_w, delta * rate)
	visible = _energy_weight > 0.01
	if not visible:
		return
	var w_scale := maxf(0.05, _energy_weight)
	_time += delta
	var cam := get_viewport().get_camera_3d()
	var pulse := (1.0 + sin(_time * 3.8) * 0.14) * w_scale
	if is_instance_valid(_core):
		_core.scale = Vector3.ONE * pulse
	if is_instance_valid(_nebula_back):
		_face_camera(_nebula_back, cam, -_time * 0.55)
		_nebula_back.scale = Vector3.ONE * (0.95 + sin(_time * 2.2) * 0.08) * w_scale
	if is_instance_valid(_ring_outer):
		_face_camera(_ring_outer, cam, _time * 0.95)
		_ring_outer.scale = Vector3.ONE * (0.94 + sin(_time * 2.6) * 0.09) * w_scale
	if is_instance_valid(_ring_inner):
		_ring_inner.rotation.y += delta * 2.6
		_ring_inner.rotation.x = deg_to_rad(62.0 + sin(_time * 2.1) * 15.0)
		_ring_inner.scale = Vector3.ONE * w_scale
	for entry in _wisps:
		var node: MeshInstance3D = entry["node"]
		if is_instance_valid(node):
			var a: float = _time * entry["speed"] + entry["phase"]
			var r: float = entry["radius"] * w_scale
			node.position = Vector3(
				cos(a) * r,
				sin(a * 1.4 + entry["phase"]) * r * entry["tilt"],
				sin(a) * r
			)
			node.scale = Vector3.ONE * (0.75 + 0.35 * sin(a * 2.0)) * w_scale
