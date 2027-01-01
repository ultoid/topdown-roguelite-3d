shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 water_tint : source_color = vec4(0.48, 0.84, 0.95, 1.0);
uniform vec4 foam_tint : source_color = vec4(0.95, 0.99, 1.0, 1.0);
uniform float flow_speed = 2.4;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(91.7, 241.3));
	p += dot(p, p + 19.2);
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
}

void fragment() {
	vec2 streak_uv = vec2(UV.x * 6.5, UV.y * 2.2 - TIME * flow_speed);
	vec2 mist_uv = vec2(UV.x * 11.0, UV.y * 4.0 - TIME * (flow_speed * 1.35));
	float s1 = vnoise(streak_uv);
	float s2 = vnoise(mist_uv);
	float foam = smoothstep(0.42, 0.82, s1 * 0.6 + s2 * 0.4);
	float splash_band = smoothstep(0.65, 1.0, UV.y) * 0.45;

	vec3 col = mix(water_tint.rgb, foam_tint.rgb, clamp(foam + splash_band, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.22;
	EMISSION = col * (0.38 + foam * 0.32);
}
