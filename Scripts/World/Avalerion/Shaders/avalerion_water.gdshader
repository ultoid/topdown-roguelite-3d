shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.08, 0.36, 0.54, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.18, 0.58, 0.72, 1.0);
uniform vec4 foam_color : source_color = vec4(0.84, 0.95, 1.0, 1.0);
uniform float wave_speed = 0.55;
uniform float wave_scale = 0.38;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ripple = sin(world_pos.x * 0.55 + TIME * 1.6) * cos(world_pos.z * 0.48 - TIME * 1.3);
	VERTEX.y += ripple * 0.045;
}

void fragment() {
	vec2 uv1 = world_pos.xz * wave_scale + vec2(TIME * wave_speed * 0.25, TIME * wave_speed * 0.18);
	vec2 uv2 = world_pos.xz * (wave_scale * 1.85) + vec2(-TIME * wave_speed * 0.22, TIME * wave_speed * 0.31);

	float w1 = vnoise(uv1);
	float w2 = vnoise(uv2);
	float caustic = smoothstep(0.50, 0.84, (w1 + w2) * 0.5);
	float crest = smoothstep(0.72, 0.90, w1 * 0.55 + w2 * 0.45);

	vec3 col = mix(deep_color.rgb, shallow_color.rgb, clamp(w1 * 0.55 + caustic * 0.55, 0.0, 1.0));
	col = mix(col, foam_color.rgb, crest * 0.65);

	ALBEDO = col;
	ROUGHNESS = mix(0.22, 0.08, caustic);
	METALLIC = 0.08;
	SPECULAR = 0.72;
}
