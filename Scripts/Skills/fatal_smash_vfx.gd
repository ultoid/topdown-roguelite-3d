extends Node3D

const WeaponFeedback := preload("res://Scripts/Skills/weapon_feedback.gd")
const SWORD_SOUND := preload("res://Assets/Audio/Effects/weapon_sword.res")
const IMPACT_SOUND := preload("res://Assets/Audio/Effects/weapon_impact.res")
const MANA_SOUND := preload("res://Assets/Audio/Effects/weapon_mana.res")

const GOLD_CORE := Color(1.0, 0.94, 0.68)
const GOLD_FIRE := Color(1.0, 0.62, 0.16)
const SHOCK_CYAN := Color(0.76, 0.92, 1.0)
const DUST_WARM := Color(0.78, 0.67, 0.50)
const ROCK_DARK := Color(0.28, 0.24, 0.20)

static var _soft_disc_tex: ImageTexture


static func spawn_takeoff(level: Node, origin: Vector3, direction: Vector3) -> void:
	if not level:
		return
	var root := _place(level, &"FatalSmashTakeoff", origin + Vector3.UP * 0.06)

	var ring := _mesh(root, _ring_mesh(1.15, 0.26, GOLD_CORE))
	ring.scale = Vector3(0.28, 1.0, 0.28)
	var ring_tw := ring.create_tween().set_parallel()
	ring_tw.tween_property(ring, "scale", Vector3(1.15, 1.0, 1.15), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	ring_tw.tween_property(ring.material_override, "albedo_color:a", 0.0, 0.22).set_ease(Tween.EASE_IN)

	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.explosiveness = 0.92
	dust.amount = 14
	dust.lifetime = 0.34
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var puff := SphereMesh.new()
	puff.radius = 0.14
	puff.height = 0.22
	puff.radial_segments = 8
	puff.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.vertex_color_use_as_albedo = true
	puff.material = pmat
	dust.mesh = puff
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 0.48
	dust.emission_ring_inner_radius = 0.15
	dust.emission_ring_height = 0.05
	var back := (-direction if not direction.is_zero_approx() else Vector3.BACK) + Vector3.UP * 0.65
	dust.direction = back.normalized()
	dust.spread = 48.0
	dust.initial_velocity_min = 1.4
	dust.initial_velocity_max = 3.2
	dust.gravity = Vector3(0.0, -3.5, 0.0)
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.35
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	grad.colors = PackedColorArray([Color(DUST_WARM, 0.65), Color(DUST_WARM, 0.42), Color(DUST_WARM, 0.0)])
	dust.color_ramp = grad
	root.add_child(dust)
	dust.emitting = true

	_play_sound(root, SWORD_SOUND, 1.24, -9.5)
	_expire(root, 0.48)


static func spawn_blade_charge(level: Node, origin: Vector3) -> void:
	if not level:
		return
	var root := _place(level, &"FatalSmashCharge", origin)
	var glow := WeaponFeedback.charge_glow(root, GOLD_FIRE.lerp(Color.WHITE, 0.35))
	glow.scale = Vector3.ONE * 0.25
	var tw := glow.create_tween().set_parallel()
	tw.tween_property(glow, "scale", Vector3.ONE * 1.15, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(glow.material_override, "albedo_color:a", 0.0, 0.22).set_delay(0.06)
	_play_sound(root, SWORD_SOUND, 0.78, -8.5)
	_expire(root, 0.35)


static func spawn_impact(level: Node, origin: Vector3, radius: float, core_radius: float, direction: Vector3) -> void:
	if not level:
		return
	var root := _place(level, &"FatalSmashImpact", origin)
	if not direction.is_zero_approx():
		root.rotation.y = atan2(direction.x, direction.z)

	# 1. Blinding epicenter flash sphere + billboard halo
	var flash_sphere := MeshInstance3D.new()
	var smesh := SphereMesh.new()
	smesh.radius = 0.65
	smesh.height = 1.1
	smesh.radial_segments = 16
	smesh.rings = 8
	var smat := _additive_mat(Color(GOLD_CORE, 0.95))
	flash_sphere.mesh = smesh
	flash_sphere.material_override = smat
	flash_sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash_sphere.position.y = 0.28
	flash_sphere.scale = Vector3(0.45, 0.35, 0.45)
	root.add_child(flash_sphere)
	var ftw := flash_sphere.create_tween().set_parallel()
	ftw.tween_property(flash_sphere, "scale", Vector3(core_radius * 1.45, 0.95, core_radius * 1.45), 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ftw.tween_property(smat, "albedo_color:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	ftw.chain().tween_callback(flash_sphere.queue_free)

	var halo := WeaponFeedback.charge_glow(root, GOLD_FIRE.lerp(Color.WHITE, 0.45))
	halo.position.y = 0.45
	halo.scale = Vector3.ONE * (core_radius * 2.1)
	var htw := halo.create_tween().set_parallel()
	htw.tween_property(halo, "scale", Vector3.ONE * (radius * 1.15), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	htw.tween_property(halo.material_override, "albedo_color:a", 0.0, 0.26).set_ease(Tween.EASE_IN)
	htw.chain().tween_callback(halo.queue_free)

	# 2. Signature Circle Break vertical energy & dust eruption pillar
	_build_eruption_pillar(root, core_radius)

	# 3. Inner epicenter zone ring (shows the 100% damage core) + expanding outer shockwave + crescent arcs
	var core_ring := _mesh(root, _ring_mesh(core_radius, 0.28, GOLD_FIRE.lerp(Color.WHITE, 0.35)))
	core_ring.position.y = 0.065
	core_ring.scale = Vector3(0.35, 1.0, 0.35)
	var ctw := core_ring.create_tween().set_parallel()
	ctw.tween_property(core_ring, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	ctw.tween_property(core_ring.material_override, "albedo_color:a", 0.0, 0.42).set_delay(0.18).set_ease(Tween.EASE_IN)
	ctw.chain().tween_callback(core_ring.queue_free)

	var outer_wave := _mesh(root, _ring_mesh(radius, 0.65, GOLD_CORE))
	outer_wave.position.y = 0.08
	outer_wave.scale = Vector3(0.14, 1.0, 0.14)
	var otw := outer_wave.create_tween().set_parallel()
	otw.tween_property(outer_wave, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	otw.tween_property(outer_wave.material_override, "albedo_color:a", 0.0, 0.34).set_delay(0.06).set_ease(Tween.EASE_IN)
	otw.chain().tween_callback(outer_wave.queue_free)

	# Expanding crescent flare accents (white-gold & crisp pale-cyan edge like Circle Break)
	var flares := Node3D.new()
	flares.position.y = 0.14
	root.add_child(flares)
	for i in 4:
		var flare := _mesh(flares, _crescent_flare_mesh(radius * 0.95, 0.52, deg_to_rad(68.0), SHOCK_CYAN if i % 2 == 1 else GOLD_CORE))
		flare.rotation.y = i * (PI * 0.5) + 0.35
	flares.scale = Vector3(0.18, 1.0, 0.18)
	var fltw := flares.create_tween().set_parallel()
	fltw.tween_property(flares, "scale", Vector3(1.12, 1.0, 1.12), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	fltw.tween_property(flares, "rotation:y", 0.28, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for child in flares.get_children():
		if child is MeshInstance3D:
			fltw.tween_property(child.material_override, "albedo_color:a", 0.0, 0.36).set_delay(0.08).set_ease(Tween.EASE_IN)
	fltw.chain().tween_callback(flares.queue_free)

	# 4. Persistent area impact: dark shattered ground cracks + hot glowing inner fissures + scorched crater disc
	_build_ground_crater(root, radius, core_radius)

	# 5. Flying rock/earth shards in parabolic arcs + burst sparks + billowing ground dust
	_build_debris_and_particles(root, radius, core_radius)

	# 6. Heavy layered slam audio
	_play_sound(root, IMPACT_SOUND, 0.62, -3.5)
	_play_sound(root, MANA_SOUND, 0.52, -6.5)

	_expire(root, 2.65)


static func spawn_enemy_launch_dust(level: Node, origin: Vector3) -> void:
	if not level:
		return
	var root := _place(level, &"SmashEnemyLandDust", origin + Vector3.UP * 0.06)
	var ring := _mesh(root, _ring_mesh(0.82, 0.22, DUST_WARM))
	var mat := ring.material_override as StandardMaterial3D
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.albedo_color.a = 0.7
	ring.scale = Vector3(0.3, 1.0, 0.3)
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector3(1.15, 1.0, 1.15), 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.25).set_ease(Tween.EASE_IN)
	_expire(root, 0.30)


static func _build_eruption_pillar(root: Node3D, core_radius: float) -> void:
	# Bright golden energy burst column with soft alpha fade at top and bottom
	var energy := MeshInstance3D.new()
	energy.mesh = _tapered_column_mesh(core_radius * 0.44, core_radius * 0.88, 3.1, GOLD_FIRE.lerp(GOLD_CORE, 0.55), 0.92)
	var emat := _additive_mat(Color.WHITE)
	emat.vertex_color_use_as_albedo = true
	energy.material_override = emat
	energy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	energy.scale = Vector3(0.45, 0.08, 0.45)
	root.add_child(energy)

	var etw := energy.create_tween().set_parallel()
	etw.tween_property(energy, "scale", Vector3(1.08, 1.05, 1.08), 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	etw.tween_property(energy, "position:y", 0.35, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	etw.tween_property(emat, "albedo_color:a", 0.0, 0.30).set_delay(0.10).set_ease(Tween.EASE_IN)
	etw.chain().tween_callback(energy.queue_free)

	# Outer wispy warm dust plume column (soft feathered top & bottom, no hard cylinder rim)
	var dust_col := MeshInstance3D.new()
	dust_col.mesh = _tapered_column_mesh(core_radius * 0.58, core_radius * 1.05, 3.4, DUST_WARM, 0.58)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dmat.vertex_color_use_as_albedo = true
	dust_col.material_override = dmat
	dust_col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust_col.scale = Vector3(0.55, 0.10, 0.55)
	root.add_child(dust_col)

	var dtw := dust_col.create_tween().set_parallel()
	dtw.tween_property(dust_col, "scale", Vector3(1.20, 1.08, 1.20), 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	dtw.tween_property(dust_col, "position:y", 0.45, 0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	dtw.tween_property(dmat, "albedo_color:a", 0.0, 0.42).set_delay(0.16).set_ease(Tween.EASE_IN)
	dtw.chain().tween_callback(dust_col.queue_free)


static func _tapered_column_mesh(bottom_r: float, top_r: float, height: float, tint: Color, peak_alpha: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 24
	const RINGS := 5
	var heights := [0.0, 0.12, 0.40, 0.74, 1.0]
	var alphas := [0.0, peak_alpha, peak_alpha * 0.78, peak_alpha * 0.30, 0.0]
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


static func _build_ground_crater(root: Node3D, radius: float, core_radius: float) -> void:
	# Soft scorched/impacted earth decal disc at epicenter
	var disc := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(radius * 1.45, radius * 1.45)
	quad.orientation = PlaneMesh.FACE_Y
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_texture = _get_soft_disc_texture()
	dmat.albedo_color = Color(0.08, 0.055, 0.035, 0.72)
	disc.mesh = quad
	disc.material_override = dmat
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disc.position.y = 0.025
	root.add_child(disc)

	# Jagged radial shattered earth cracks (dark base + glowing magma inner layer)
	var dark_mat := StandardMaterial3D.new()
	dark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark_mat.albedo_color = Color(0.06, 0.035, 0.02, 0.92)

	var glow_mat := _additive_mat(Color(GOLD_FIRE, 0.95))

	var dark_st := SurfaceTool.new()
	dark_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow_st := SurfaceTool.new()
	glow_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	const BRANCHES := 12
	for b in BRANCHES:
		var base_angle := TAU * float(b) / float(BRANCHES) + randf_range(-0.14, 0.14)
		var max_len := radius * randf_range(0.72, 0.96)
		var from := Vector3.ZERO
		for step in range(1, 6):
			var frac := float(step) / 5.0
			var angle := base_angle + randf_range(-0.18, 0.18)
			var to := Vector3(cos(angle) * max_len * frac, 0.0, sin(angle) * max_len * frac)
			var width := 0.085 * (1.0 - frac * 0.72)
			_add_ribbon_quad(dark_st, from, to, width)
			if step <= 3:
				_add_ribbon_quad(glow_st, from, to, width * 0.52)
			# Small side fork at step 2 or 3
			if step == 2 and b % 2 == 0:
				var fork_dir := angle + (0.48 if b % 4 == 0 else -0.48)
				var fork_to := to + Vector3(cos(fork_dir), 0.0, sin(fork_dir)) * (radius * 0.24)
				_add_ribbon_quad(dark_st, to, fork_to, width * 0.58)
				_add_ribbon_quad(glow_st, to, fork_to, width * 0.30)
			from = to

	var dark_cracks := MeshInstance3D.new()
	dark_cracks.mesh = dark_st.commit()
	dark_cracks.material_override = dark_mat
	dark_cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dark_cracks.position.y = 0.036
	root.add_child(dark_cracks)

	var glow_cracks := MeshInstance3D.new()
	glow_cracks.mesh = glow_st.commit()
	glow_cracks.material_override = glow_mat
	glow_cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow_cracks.position.y = 0.044
	root.add_child(glow_cracks)

	# Crater rim broken earth ring at core_radius
	var tw := root.create_tween().set_parallel()
	tw.tween_property(glow_mat, "albedo_color:a", 0.0, 0.78).set_delay(0.18).set_ease(Tween.EASE_IN)
	tw.tween_property(dark_mat, "albedo_color:a", 0.0, 0.95).set_delay(1.45).set_ease(Tween.EASE_IN)
	tw.tween_property(dmat, "albedo_color:a", 0.0, 0.95).set_delay(1.45).set_ease(Tween.EASE_IN)


static func _build_debris_and_particles(root: Node3D, radius: float, core_radius: float) -> void:
	# 16 flying earth/rock shards with parabolic arcs and bounce
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = ROCK_DARK
	rock_mat.roughness = 0.95
	for i in 16:
		var shard := MeshInstance3D.new()
		var box := BoxMesh.new()
		var sx := randf_range(0.10, 0.24)
		var sy := randf_range(0.08, 0.19)
		var sz := randf_range(0.10, 0.22)
		box.size = Vector3(sx, sy, sz)
		shard.mesh = box
		shard.material_override = rock_mat
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle := TAU * float(i) / 16.0 + randf_range(-0.18, 0.18)
		var start_r := randf_range(0.15, core_radius * 0.55)
		var end_r := randf_range(radius * 0.42, radius * 1.04)
		var dir_xz := Vector3(cos(angle), 0.0, sin(angle))
		var start_pos := dir_xz * start_r + Vector3.UP * 0.12
		var end_pos := dir_xz * end_r + Vector3.UP * (sy * 0.45)
		var peak_h := randf_range(0.75, 1.85)
		var flight_dur := randf_range(0.36, 0.56)
		shard.position = start_pos
		shard.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		root.add_child(shard)

		var spin := Vector3(randf_range(-9.0, 9.0), randf_range(-9.0, 9.0), randf_range(-9.0, 9.0))
		var tw := shard.create_tween()
		tw.tween_method(func(u: float) -> void:
			var p := start_pos.lerp(end_pos, u)
			p.y += 4.0 * peak_h * u * (1.0 - u)
			shard.position = p
			shard.rotation += spin * 0.016
		, 0.0, 1.0, flight_dur)
		# Small bounce on landing
		var bounce_end := end_pos + dir_xz * 0.28
		tw.tween_method(func(u: float) -> void:
			var p := end_pos.lerp(bounce_end, u)
			p.y += 4.0 * (peak_h * 0.18) * u * (1.0 - u)
			shard.position = p
		, 0.0, 1.0, 0.16)
		tw.tween_interval(0.55)
		tw.tween_property(shard, "scale", Vector3.ZERO, 0.30).set_ease(Tween.EASE_IN)

	# Fiery sparks burst
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.explosiveness = 0.96
	sparks.amount = 28
	sparks.lifetime = 0.55
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.055, 0.055, 0.24)
	var spmat := StandardMaterial3D.new()
	spmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spmat.vertex_color_use_as_albedo = true
	spark_mesh.material = spmat
	sparks.mesh = spark_mesh
	sparks.particle_flag_align_y = true
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	sparks.emission_ring_axis = Vector3.UP
	sparks.emission_ring_radius = core_radius * 0.65
	sparks.emission_ring_inner_radius = 0.1
	sparks.emission_ring_height = 0.12
	sparks.direction = Vector3.UP
	sparks.spread = 78.0
	sparks.initial_velocity_min = 4.2
	sparks.initial_velocity_max = 9.2
	sparks.gravity = Vector3(0.0, -14.0, 0.0)
	var sgrad := Gradient.new()
	sgrad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	sgrad.colors = PackedColorArray([Color(GOLD_CORE, 1.0), Color(GOLD_FIRE, 0.9), Color(GOLD_FIRE, 0.0)])
	sparks.color_ramp = sgrad
	sparks.position.y = 0.16
	root.add_child(sparks)
	sparks.emitting = true

	# Expanding ground dust cloud ring
	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.amount = 24
	dust.lifetime = 0.68
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var puff := SphereMesh.new()
	puff.radius = 0.24
	puff.height = 0.34
	puff.radial_segments = 8
	puff.rings = 4
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.vertex_color_use_as_albedo = true
	puff.material = dmat
	dust.mesh = puff
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = core_radius * 0.95
	dust.emission_ring_inner_radius = core_radius * 0.4
	dust.emission_ring_height = 0.08
	dust.direction = Vector3.UP
	dust.spread = 86.0
	dust.radial_accel_min = 3.5
	dust.radial_accel_max = 6.5
	dust.initial_velocity_min = 1.6
	dust.initial_velocity_max = 3.4
	dust.gravity = Vector3(0.0, -1.8, 0.0)
	dust.scale_amount_min = 0.7
	dust.scale_amount_max = 1.75
	var dgrad := Gradient.new()
	dgrad.offsets = PackedFloat32Array([0.0, 0.28, 1.0])
	dgrad.colors = PackedColorArray([Color(GOLD_CORE.lerp(DUST_WARM, 0.45), 0.72), Color(DUST_WARM, 0.50), Color(DUST_WARM, 0.0)])
	dust.color_ramp = dgrad
	dust.position.y = 0.14
	root.add_child(dust)
	dust.emitting = true


static func _add_ribbon_quad(st: SurfaceTool, from: Vector3, to: Vector3, half_width: float) -> void:
	var seg := to - from
	if seg.length_squared() < 0.0001:
		return
	var side := Vector3(-seg.z, 0.0, seg.x).normalized() * half_width
	st.add_vertex(from + side)
	st.add_vertex(from - side)
	st.add_vertex(to + side)
	st.add_vertex(to + side)
	st.add_vertex(from - side)
	st.add_vertex(to - side)


static func _ring_mesh(radius: float, width: float, tint: Color) -> ArrayMesh:
	return _crescent_flare_mesh(radius, width, TAU, tint)


static func _crescent_flare_mesh(radius: float, width: float, angle: float, tint: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 40
	var bands := [Color(tint, 0.0), Color(tint, 0.58), Color(tint.lerp(Color.WHITE, 0.75), 0.98), Color(tint, 0.0)]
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


static func _get_soft_disc_texture() -> ImageTexture:
	if is_instance_valid(_soft_disc_tex):
		return _soft_disc_tex
	const SIZE := 64
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var center := Vector2.ONE * (SIZE - 1) * 0.5
	for y in SIZE:
		for x in SIZE:
			var r := Vector2(x, y).distance_to(center) / center.x
			var alpha := 1.0 - smoothstep(0.18, 1.0, r)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	_soft_disc_tex = ImageTexture.create_from_image(img)
	return _soft_disc_tex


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
