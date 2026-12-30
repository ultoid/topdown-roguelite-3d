extends Node3D

const STEEL := Color(1.0, 0.64, 0.29)
const WIND := Color(0.38, 0.91, 0.66)
const MANA := Color(0.29, 0.64, 1.0)

const SWORD_SOUND := preload("res://Assets/Audio/Effects/weapon_sword.res")
const BOW_SOUND := preload("res://Assets/Audio/Effects/weapon_bow.res")
const MANA_SOUND := preload("res://Assets/Audio/Effects/weapon_mana.res")
const IMPACT_SOUND := preload("res://Assets/Audio/Effects/weapon_impact.res")
const CHARGE_SOUND := preload("res://Assets/Audio/Effects/weapon_charge.res")

static var _halo_texture: ImageTexture

static func sword_swing_sound(level: Node, origin: Vector3, pitch: float, heavy: bool) -> void:
	var effect := _place(level, &"SwordSwingSound", origin)
	_play_sound(effect, SWORD_SOUND, pitch, -9.0 if heavy else -13.0)
	_expire(effect, 0.38)

static func charge_glow(parent: Node3D, tint: Color) -> MeshInstance3D:
	var glow := _mesh(parent, _halo())
	var material := glow.material_override as StandardMaterial3D
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = tint
	return glow

static func update_charge_glow(glow: MeshInstance3D, charge: float) -> void:
	glow.scale = Vector3.ONE * lerpf(0.24, 0.82, charge)
	var material := glow.material_override as StandardMaterial3D
	material.albedo_color.a = lerpf(0.30, 0.95, charge)

static func charge_ready(level: Node, origin: Vector3) -> void:
	var effect := _place(level, &"BowChargeReady", origin)
	_flash(effect, WIND, 1.04, 0.17)
	_play_sound(effect, CHARGE_SOUND, 1.12, -15.0)
	_expire(effect, 0.36)

static func sword_windup(level: Node, origin: Vector3) -> void:
	var effect := _place(level, &"SwordWindup", origin)
	_flash(effect, STEEL, 0.52, 0.16)
	_expire(effect, 0.18)

static func provoke_pulse(level: Node, origin: Vector3, radius: float) -> void:
	var effect := _place(level, &"ProvokePulse", origin)
	var tint := Color(1.0, 0.34, 0.12)
	var boundary := _mesh(effect, _arc(radius, 0.18, TAU, tint))
	(boundary.material_override as StandardMaterial3D).albedo_color.a = 0.56
	_fade(boundary, 0.43, 1.0)
	var wave := _mesh(effect, _arc(radius, 0.46, TAU, tint))
	wave.scale = Vector3(0.20, 1.0, 0.20)
	var sweep := wave.create_tween().set_parallel()
	sweep.tween_property(wave, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	sweep.tween_property(wave.material_override, "albedo_color:a", 0.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_play_sound(effect, SWORD_SOUND, 0.83, -11.5)
	_expire(effect, 0.46)

static func launch(level: Node, origin: Vector3, direction: Vector3, strength: float, is_bow: bool) -> void:
	var effect := _place(level, &"BowRelease" if is_bow else &"StaffRelease", origin)
	var tint := WIND if is_bow else MANA
	_flash(effect, tint, 0.76 * strength, 0.15)
	var ring := _mesh(effect, _arc(0.31 * strength, 0.075 * strength, TAU, tint))
	if not direction.is_zero_approx():
		ring.basis = Basis.looking_at(-direction, Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
	_fade(ring, 0.19, 1.65)
	_play_sound(effect, BOW_SOUND if is_bow else MANA_SOUND, 1.10 / sqrt(strength), -14.0 + strength * 2.0)
	_expire(effect, 0.37)

static func arrow_trail(arrow: Node3D, strength: float) -> void:
	var length := lerpf(0.62, 2.1, clampf((strength - 0.65) / 0.95, 0.0, 1.0))
	var width := 0.062 * strength
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for up in [Vector3.UP, Vector3.BACK]:
		surface.set_color(Color(WIND, 0.0))
		surface.add_vertex(Vector3.LEFT * length)
		surface.set_color(Color(WIND.lerp(Color.WHITE, 0.52), 0.86))
		surface.add_vertex(Vector3.RIGHT * 0.24 + up * width)
		surface.add_vertex(Vector3.RIGHT * 0.24 - up * width)
	_mesh(arrow, surface.commit())

static func impact(level: Node, origin: Vector3, direction: Vector3, tint: Color, strength: float, critical: bool, audible := true) -> void:
	var effect := _place(level, &"WeaponImpact", origin)
	var size := strength * (1.30 if critical else 1.0)
	var duration := 0.22 if critical or strength > 1.1 else 0.16
	_flash(effect, tint.lerp(Color.WHITE, 0.34), size * 0.77, duration)
	var sparks := _mesh(effect, _sparks(size, tint, 11 if critical or strength > 1.1 else 7))
	sparks.rotation.y = atan2(direction.x, direction.z)
	_fade(sparks, duration, 1.7)
	if audible:
		_play_sound(effect, IMPACT_SOUND, 1.12 / sqrt(size), -14.0 + minf(size * 3.0, 6.0))
	_expire(effect, 0.44)

static func mana_wave(level: Node, origin: Vector3, radius: float) -> Node3D:
	var effect := _place(level, &"ManaBlastWave", origin)
	var wave := Node3D.new()
	effect.add_child(wave)
	# The outer rim follows the damage radius. Inner layers leave space for the enemy silhouettes.
	_mesh(wave, _arc(radius, 0.34, TAU, MANA))
	var glyphs := _mesh(wave, _arc(radius * 0.77, 0.095, TAU, Color(0.57, 0.83, 1.0), 8))
	glyphs.rotation.y = 0.18
	_flash(effect, MANA, 2.15, 0.20)
	var plume := _mesh(effect, _sparks(1.47, MANA, 13))
	_fade(plume, 0.24, 1.52)
	_play_sound(effect, MANA_SOUND, 0.66, -8.5)
	_expire(effect, 0.55)
	return wave

static func update_mana_wave(wave: Node3D, progress: float) -> void:
	wave.scale = Vector3(progress, 1.0, progress)
	for layer: MeshInstance3D in wave.get_children():
		var material := layer.material_override as StandardMaterial3D
		material.albedo_color.a = 1.0 - smoothstep(0.56, 1.0, progress)

static func _arc(radius: float, width: float, angle: float, tint: Color, gaps := 0) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 48
	var bands := [Color(tint, 0.0), Color(tint, 0.51), Color(tint.lerp(Color.WHITE, 0.72), 0.98), Color(tint, 0.0)]
	var offsets := [0.0, 0.43, 0.83, 1.0]
	var closed := is_equal_approx(angle, TAU)
	var glyph_stride := roundi(float(SEGMENTS) / maxi(gaps, 1))
	for segment in range(SEGMENTS):
		if gaps > 0 and segment % glyph_stride > 2:
			continue
		for band in range(bands.size() - 1):
			for point: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)]:
				var progress := float(segment + point.x) / SEGMENTS
				var sweep := (progress - 0.5) * angle
				var taper := 1.0 if closed else pow(maxf(0.0, sin(progress * PI)), 0.72)
				var edge := band + point.y
				var distance: float = radius - width * taper * (1.0 - offsets[edge])
				var color := Color(bands[edge], bands[edge].a * taper)
				surface.set_color(color)
				surface.add_vertex(Vector3(sin(sweep) * distance, 0.0, -cos(sweep) * distance))
	return surface.commit()

static func _sparks(size: float, tint: Color, count: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(count):
		var angle := float(index) * 2.399963
		var direction := Vector3(cos(angle), 0.19 + (index % 3) * 0.28, sin(angle) * 0.7 + 0.33).normalized()
		var side := direction.cross(Vector3.UP).normalized() * size * (0.019 + (index % 3) * 0.012)
		var start := direction * size * (0.13 + (index % 4) * 0.079)
		var end := start + direction * size * (0.24 + (index % 5) * 0.11)
		surface.set_color(Color(tint.lerp(Color.WHITE, 0.62), 0.99))
		surface.add_vertex(start + side)
		surface.add_vertex(start - side)
		surface.set_color(Color(tint, 0.15))
		surface.add_vertex(end)
	return surface.commit()

static func _flash(effect: Node3D, tint: Color, size: float, duration: float) -> void:
	var flash := charge_glow(effect, tint)
	flash.scale = Vector3.ONE * size
	_fade(flash, duration, 1.28)

static func _halo() -> QuadMesh:
	if not is_instance_valid(_halo_texture):
		const SIZE := 32
		var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var center := Vector2.ONE * (SIZE - 1) * 0.5
		for y in SIZE:
			for x in SIZE:
				var radius := Vector2(x, y).distance_to(center) / center.x
				var glow := 1.0 - smoothstep(0.08, 0.97, radius)
				image.set_pixel(x, y, Color(glow, glow, glow, glow))
		_halo_texture = ImageTexture.create_from_image(image)
	var quad := QuadMesh.new()
	var material := _glow_material()
	material.albedo_texture = _halo_texture
	quad.material = material
	return quad

static func _glow_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	return material

static func _mesh(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mesh.surface_get_material(0) if mesh.get_surface_count() > 0 and mesh.surface_get_material(0) else _glow_material()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance

static func _place(level: Node, effect_name: StringName, origin: Vector3) -> Node3D:
	var effect := Node3D.new()
	effect.name = effect_name
	effect.position = level.to_local(origin) if level is Node3D else origin
	level.add_child(effect)
	return effect

static func _fade(mesh: MeshInstance3D, duration: float, growth: float) -> void:
	var tween := mesh.create_tween().set_parallel()
	tween.tween_property(mesh.material_override, "albedo_color:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(mesh, "scale", mesh.scale * growth, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(mesh.queue_free)

static func _play_sound(effect: Node3D, sound: AudioStream, pitch: float, loudness: float) -> void:
	var audio := AudioStreamPlayer3D.new()
	audio.stream = sound
	audio.pitch_scale = pitch
	audio.volume_db = loudness
	audio.unit_size = 6.0
	audio.max_distance = 26.0
	effect.add_child(audio)
	audio.play()

static func _expire(effect: Node3D, duration: float) -> void:
	var tween := effect.create_tween()
	tween.tween_interval(duration)
	tween.tween_callback(effect.queue_free)
