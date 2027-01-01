extends Node3D

const WeaponFeedback := preload("res://Scripts/Skills/weapon_feedback.gd")
const SWORD_SOUND := preload("res://Assets/Audio/Effects/weapon_sword.res")
const IMPACT_SOUND := preload("res://Assets/Audio/Effects/weapon_impact.res")
const MANA_SOUND := preload("res://Assets/Audio/Effects/weapon_mana.res")

const ROYAL_BLUE := Color(0.24, 0.56, 1.0)
const SKY_CYAN := Color(0.58, 0.88, 1.0)
const HOLY_GOLD := Color(1.0, 0.84, 0.36)
const CORE_WHITE := Color(0.92, 0.97, 1.0)


static func spawn_vortex(level: Node, origin: Vector3, radius: float, duration: float) -> void:
	if not level:
		return
	var root := _place(level, &"ImplosionVortex", origin + Vector3.UP * 0.055)

	# Outer boundary ring showing the 5 m suction radius
	var outer := _mesh(root, _ring_mesh(radius, 0.22, ROYAL_BLUE.lerp(HOLY_GOLD, 0.25)))
	(outer.material_override as StandardMaterial3D).albedo_color.a = 0.72
	var otw := outer.create_tween()
	otw.tween_interval(maxf(0.05, duration - 0.10))
	otw.tween_property(outer.material_override, "albedo_color:a", 0.0, 0.16).set_ease(Tween.EASE_IN)

	# Three staggered contracting vacuum rings rushing inward
	for i in 3:
		var delay := float(i) * (duration * 0.24)
		var ring_dur := maxf(0.18, duration * 0.58)
		var col := ROYAL_BLUE if i % 2 == 0 else SKY_CYAN.lerp(HOLY_GOLD, 0.35)
		var wave := _mesh(root, _ring_mesh(radius, 0.42, col))
		wave.position.y = 0.02 + float(i) * 0.015
		wave.scale = Vector3(1.02, 1.0, 1.02)
		(wave.material_override as StandardMaterial3D).albedo_color.a = 0.0
		var tw := wave.create_tween().set_parallel()
		tw.tween_property(wave.material_override, "albedo_color:a", 0.92, 0.07).set_delay(delay)
		tw.tween_property(wave, "scale", Vector3(0.16, 1.0, 0.16), ring_dur).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(wave.material_override, "albedo_color:a", 0.0, 0.10).set_delay(delay + ring_dur - 0.08)

	# Swirling inward vortex crescent arms
	var swirl := Node3D.new()
	swirl.position.y = 0.06
	root.add_child(swirl)
	for i in 4:
		var arm := _mesh(swirl, _arc_mesh(radius * 0.85, 0.30, deg_to_rad(64.0), HOLY_GOLD if i % 2 == 0 else SKY_CYAN))
		arm.rotation.y = float(i) * (PI * 0.5)
	var stw := swirl.create_tween().set_parallel()
	stw.tween_property(swirl, "rotation:y", PI * 1.4, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	stw.tween_property(swirl, "scale", Vector3(0.14, 1.0, 0.14), duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for child in swirl.get_children():
		if child is MeshInstance3D:
			stw.tween_property(child.material_override, "albedo_color:a", 0.0, 0.12).set_delay(maxf(0.05, duration - 0.10))

	# Inward-sucked energy motes from perimeter toward center
	var motes := CPUParticles3D.new()
	motes.one_shot = true
	motes.explosiveness = 0.45
	motes.amount = 34
	motes.lifetime = maxf(0.25, duration * 0.85)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mbox := BoxMesh.new()
	mbox.size = Vector3(0.065, 0.065, 0.24)
	var mmat := StandardMaterial3D.new()
	mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mmat.vertex_color_use_as_albedo = true
	mbox.material = mmat
	motes.mesh = mbox
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	motes.emission_ring_axis = Vector3.UP
	motes.emission_ring_radius = radius * 0.92
	motes.emission_ring_inner_radius = radius * 0.45
	motes.emission_ring_height = 0.65
	motes.direction = Vector3.UP
	motes.spread = 20.0
	motes.initial_velocity_min = 0.2
	motes.initial_velocity_max = 0.8
	motes.gravity = Vector3.ZERO
	motes.radial_accel_min = -24.0
	motes.radial_accel_max = -16.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([Color(SKY_CYAN, 0.0), Color(ROYAL_BLUE.lerp(HOLY_GOLD, 0.35), 0.95), Color(CORE_WHITE, 0.0)])
	motes.color_ramp = grad
	motes.position.y = 0.35
	root.add_child(motes)
	motes.emitting = true

	_play_sound(root, MANA_SOUND, 1.18, -7.5)
	_expire(root, duration + 0.35)


static func spawn_pull_tether(level: Node, anchor_node: Node3D, enemy: Node3D, duration: float) -> void:
	if not level or not is_instance_valid(anchor_node) or not is_instance_valid(enemy):
		return
	var root := _place(level, &"ImplosionTether", Vector3.ZERO)
	var im := ImmediateMesh.new()
	var mat := _additive_mat(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

	var tw := root.create_tween()
	tw.tween_method(func(u: float) -> void:
		im.clear_surfaces()
		if not is_instance_valid(anchor_node) or not is_instance_valid(enemy) or enemy.get("is_dead"):
			return
		var from := anchor_node.global_position + Vector3.UP * 0.95
		var to := enemy.global_position + Vector3.UP * 0.95
		var diff := to - from
		if diff.length_squared() < 0.04:
			return
		var side := Vector3(-diff.z, 0.0, diff.x).normalized() * 0.055
		var alpha := (1.0 - smoothstep(0.75, 1.0, u)) * 0.85
		var c_start := Color(HOLY_GOLD, alpha)
		var c_end := Color(SKY_CYAN, alpha * 0.65)
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
		im.surface_set_color(c_start); im.surface_add_vertex(from - side)
		im.surface_set_color(c_start); im.surface_add_vertex(from + side)
		im.surface_set_color(c_end); im.surface_add_vertex(to + side * 0.6)
		im.surface_set_color(c_start); im.surface_add_vertex(from - side)
		im.surface_set_color(c_end); im.surface_add_vertex(to + side * 0.6)
		im.surface_set_color(c_end); im.surface_add_vertex(to - side * 0.6)
		im.surface_end()
	, 0.0, 1.0, duration)
	tw.tween_callback(root.queue_free)


static func spawn_apex_flash(level: Node, origin: Vector3) -> void:
	if not level:
		return
	var root := _place(level, &"ImplosionApexFlash", origin)
	var glow := WeaponFeedback.charge_glow(root, SKY_CYAN.lerp(HOLY_GOLD, 0.45))
	glow.scale = Vector3.ONE * 0.30
	var tw := glow.create_tween().set_parallel()
	tw.tween_property(glow, "scale", Vector3.ONE * 1.25, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(glow.material_override, "albedo_color:a", 0.0, 0.18).set_delay(0.04)
	_play_sound(root, SWORD_SOUND, 0.86, -8.5)
	_expire(root, 0.28)


static func spawn_slam_impact(level: Node, origin: Vector3, radius: float) -> void:
	if not level:
		return
	var root := _place(level, &"ImplosionSlam", origin)

	# 1. Core sacred flash sphere + halo
	var flash := MeshInstance3D.new()
	var smesh := SphereMesh.new()
	smesh.radius = 0.60
	smesh.height = 1.05
	smesh.radial_segments = 16
	smesh.rings = 8
	var smat := _additive_mat(Color(CORE_WHITE.lerp(SKY_CYAN, 0.35), 0.94))
	flash.mesh = smesh
	flash.material_override = smat
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.position.y = 0.30
	flash.scale = Vector3(0.45, 0.35, 0.45)
	root.add_child(flash)
	var ftw := flash.create_tween().set_parallel()
	ftw.tween_property(flash, "scale", Vector3(radius * 0.65, 0.85, radius * 0.65), 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ftw.tween_property(smat, "albedo_color:a", 0.0, 0.22).set_ease(Tween.EASE_IN)
	ftw.chain().tween_callback(flash.queue_free)

	var halo := WeaponFeedback.charge_glow(root, ROYAL_BLUE.lerp(HOLY_GOLD, 0.45))
	halo.position.y = 0.40
	halo.scale = Vector3.ONE * (radius * 0.72)
	var htw := halo.create_tween().set_parallel()
	htw.tween_property(halo, "scale", Vector3.ONE * (radius * 1.15), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	htw.tween_property(halo.material_override, "albedo_color:a", 0.0, 0.24).set_ease(Tween.EASE_IN)
	htw.chain().tween_callback(halo.queue_free)

	# 2. Snappy sacred light shock-pillar (vertical blue-gold burst, soft top/bottom fade)
	var pillar := MeshInstance3D.new()
	pillar.mesh = _tapered_column_mesh(0.55, 1.35, 2.75, ROYAL_BLUE.lerp(SKY_CYAN, 0.45), 0.85)
	var pmat := _additive_mat(Color.WHITE)
	pmat.vertex_color_use_as_albedo = true
	pillar.material_override = pmat
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pillar.scale = Vector3(0.45, 0.08, 0.45)
	root.add_child(pillar)
	var ptw := pillar.create_tween().set_parallel()
	ptw.tween_property(pillar, "scale", Vector3(1.12, 1.05, 1.12), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ptw.tween_property(pillar, "position:y", 0.30, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ptw.tween_property(pmat, "albedo_color:a", 0.0, 0.26).set_delay(0.08).set_ease(Tween.EASE_IN)
	ptw.chain().tween_callback(pillar.queue_free)

	# 3. Expanding sacred shockwave ring
	var wave := _mesh(root, _ring_mesh(radius, 0.56, ROYAL_BLUE.lerp(CORE_WHITE, 0.35)))
	wave.position.y = 0.075
	wave.scale = Vector3(0.16, 1.0, 0.16)
	var wtw := wave.create_tween().set_parallel()
	wtw.tween_property(wave, "scale", Vector3.ONE, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	wtw.tween_property(wave.material_override, "albedo_color:a", 0.0, 0.32).set_delay(0.05).set_ease(Tween.EASE_IN)
	wtw.chain().tween_callback(wave.queue_free)

	# 4. Tigreal-style geometric Paladin ground sigil (8-point golden-blue starburst + rim + cracks)
	_build_sacred_sigil_and_cracks(root, radius)

	# 5. Rising royal-blue & gold stun sparks
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.explosiveness = 0.94
	sparks.amount = 26
	sparks.lifetime = 0.52
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spbox := BoxMesh.new()
	spbox.size = Vector3(0.055, 0.055, 0.22)
	var spmat := StandardMaterial3D.new()
	spmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spmat.vertex_color_use_as_albedo = true
	spbox.material = spmat
	sparks.mesh = spbox
	sparks.particle_flag_align_y = true
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = radius * 0.45
	sparks.emission_ring_inner_radius = 0.15
	sparks.emission_ring_height = 0.10
	sparks.direction = Vector3.UP
	sparks.spread = 65.0
	sparks.initial_velocity_min = 3.2
	sparks.initial_velocity_max = 7.2
	sparks.gravity = Vector3(0.0, -11.0, 0.0)
	var sgrad := Gradient.new()
	sgrad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	sgrad.colors = PackedColorArray([Color(HOLY_GOLD, 1.0), Color(SKY_CYAN, 0.9), Color(ROYAL_BLUE, 0.0)])
	sparks.color_ramp = sgrad
	sparks.position.y = 0.16
	root.add_child(sparks)
	sparks.emitting = true

	# 6. Heavy sacred slam audio
	_play_sound(root, IMPACT_SOUND, 0.72, -4.5)
	_play_sound(root, MANA_SOUND, 0.74, -6.5)

	_expire(root, 1.85)


static func _build_sacred_sigil_and_cracks(root: Node3D, radius: float) -> void:
	# Outer & inner runic rings + 8-point sacred star etched on the ground
	var sigil_st := SurfaceTool.new()
	sigil_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const POINTS := 8
	var outer_r := radius * 0.90
	var inner_r := radius * 0.44
	for i in POINTS:
		var a0 := TAU * float(i) / float(POINTS)
		var a1 := TAU * float(i + 2) / float(POINTS)
		var p0 := Vector3(cos(a0) * outer_r, 0.0, sin(a0) * outer_r)
		var p1 := Vector3(cos(a1) * outer_r, 0.0, sin(a1) * outer_r)
		_add_colored_ribbon(sigil_st, p0, p1, 0.055, HOLY_GOLD.lerp(SKY_CYAN, 0.35))
		var spoke := Vector3(cos(a0) * inner_r, 0.0, sin(a0) * inner_r)
		_add_colored_ribbon(sigil_st, Vector3.ZERO, spoke, 0.065, SKY_CYAN)

	var sigil_mi := MeshInstance3D.new()
	sigil_mi.mesh = sigil_st.commit()
	var sigil_mat := _additive_mat(Color(1.0, 1.0, 1.0, 0.90))
	sigil_mat.vertex_color_use_as_albedo = true
	sigil_mi.material_override = sigil_mat
	sigil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sigil_mi.position.y = 0.048
	root.add_child(sigil_mi)

	var sigil_rim := _mesh(root, _ring_mesh(outer_r, 0.16, HOLY_GOLD))
	sigil_rim.position.y = 0.052

	# Subtle dark ground fissures radiating beneath the sigil
	var crack_st := SurfaceTool.new()
	crack_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in 10:
		var angle := TAU * float(b) / 10.0 + randf_range(-0.12, 0.12)
		var from := Vector3.ZERO
		for step in range(1, 5):
			var frac := float(step) / 4.0
			var dir := angle + randf_range(-0.15, 0.15)
			var to := Vector3(cos(dir) * outer_r * frac, 0.0, sin(dir) * outer_r * frac)
			_add_colored_ribbon(crack_st, from, to, 0.062 * (1.0 - frac * 0.65), Color(0.05, 0.06, 0.10, 0.85))
			from = to
	var cracks := MeshInstance3D.new()
	cracks.mesh = crack_st.commit()
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cmat.vertex_color_use_as_albedo = true
	cracks.material_override = cmat
	cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cracks.position.y = 0.036
	root.add_child(cracks)

	var tw := root.create_tween().set_parallel()
	tw.tween_property(sigil_mat, "albedo_color:a", 0.0, 0.78).set_delay(0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(sigil_rim.material_override, "albedo_color:a", 0.0, 0.78).set_delay(0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(cmat, "albedo_color:a", 0.0, 0.75).set_delay(0.95).set_ease(Tween.EASE_IN)


static func _add_colored_ribbon(st: SurfaceTool, from: Vector3, to: Vector3, half_width: float, color: Color) -> void:
	var seg := to - from
	if seg.length_squared() < 0.0001:
		return
	var side := Vector3(-seg.z, 0.0, seg.x).normalized() * half_width
	st.set_color(color); st.add_vertex(from + side)
	st.set_color(color); st.add_vertex(from - side)
	st.set_color(color); st.add_vertex(to + side)
	st.set_color(color); st.add_vertex(to + side)
	st.set_color(color); st.add_vertex(from - side)
	st.set_color(color); st.add_vertex(to - side)


static func _tapered_column_mesh(bottom_r: float, top_r: float, height: float, tint: Color, peak_alpha: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 24
	const RINGS := 5
	var heights := [0.0, 0.14, 0.42, 0.76, 1.0]
	var alphas := [0.0, peak_alpha, peak_alpha * 0.75, peak_alpha * 0.28, 0.0]
	for r in RINGS - 1:
		var h0: float = heights[r] * height
		var h1: float = heights[r + 1] * height
		var rad0 := lerpf(bottom_r, top_r, heights[r])
		var rad1 := lerpf(bottom_r, top_r, heights[r + 1])
		var c0 := Color(tint.lerp(Color.WHITE, 0.35 * (1.0 - heights[r])), alphas[r])
		var c1 := Color(tint.lerp(Color.WHITE, 0.35 * (1.0 - heights[r + 1])), alphas[r + 1])
		for seg in SEGMENTS:
			var a0 := TAU * float(seg) / float(SEGMENTS)
			var a1 := TAU * float(seg + 1) / float(SEGMENTS)
			var p00 := Vector3(cos(a0) * rad0, h0, sin(a0) * rad0)
			var p10 := Vector3(cos(a1) * rad0, h0, sin(a1) * rad0)
			var p01 := Vector3(cos(a0) * rad1, h1, sin(a0) * rad1)
			var p11 := Vector3(cos(a1) * rad1, h1, sin(a1) * rad1)
			st.set_color(c0); st.add_vertex(p00)
			st.set_color(c0); st.add_vertex(p10)
			st.set_color(c1); st.add_vertex(p01)
			st.set_color(c1); st.add_vertex(p01)
			st.set_color(c0); st.add_vertex(p10)
			st.set_color(c1); st.add_vertex(p11)
	return st.commit()


static func _ring_mesh(radius: float, width: float, tint: Color) -> ArrayMesh:
	return _arc_mesh(radius, width, TAU, tint)


static func _arc_mesh(radius: float, width: float, angle: float, tint: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 40
	var bands := [Color(tint, 0.0), Color(tint, 0.58), Color(tint.lerp(Color.WHITE, 0.72), 0.98), Color(tint, 0.0)]
	var offsets := [0.0, 0.42, 0.84, 1.0]
	var closed := is_equal_approx(angle, TAU)
	for seg in SEGMENTS:
		for band in bands.size() - 1:
			for pt: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
				var progress := float(seg + pt.x) / float(SEGMENTS)
				var sweep := (progress - 0.5) * angle
				var taper := 1.0 if closed else pow(maxf(0.0, sin(progress * PI)), 0.72)
				var edge := band + pt.y
				var dist: float = maxf(0.02, radius - width * taper * (1.0 - offsets[edge]))
				var col := Color(bands[edge], bands[edge].a * taper)
				st.set_color(col)
				st.add_vertex(Vector3(sin(sweep) * dist, 0.0, -cos(sweep) * dist))
	return st.commit()


static func _additive_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	return mat


static func _mesh(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := _additive_mat(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _place(level: Node, effect_name: StringName, origin: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = effect_name
	node.position = level.to_local(origin) if level is Node3D else origin
	level.add_child(node)
	return node


static func _play_sound(parent: Node3D, sound: AudioStream, pitch: float, volume_db: float) -> void:
	var audio := AudioStreamPlayer3D.new()
	audio.stream = sound
	audio.pitch_scale = pitch
	audio.volume_db = volume_db
	audio.unit_size = 7.0
	audio.max_distance = 32.0
	parent.add_child(audio)
	audio.play()


static func _expire(node: Node3D, duration: float) -> void:
	var tw := node.create_tween()
	tw.tween_interval(duration)
	tw.tween_callback(node.queue_free)
