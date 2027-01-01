shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float core_ratio : hint_range(0.1, 0.8) = 0.35;
uniform float locked : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_time = 0.0;

void fragment() {
	vec2 centered = (UV - vec2(0.5)) * 2.0;
	float r = length(centered);
	if (r > 1.0) {
		discard;
	}
	float angle = atan(centered.y, centered.x);

	// Outer AoE boundary ring (4.0 m)
	float outer_ring = 1.0 - smoothstep(0.018, 0.045, abs(r - 0.965));
	float outer_glow = (1.0 - smoothstep(0.0, 0.12, abs(r - 0.965))) * 0.42;

	// Inner 100%-damage epicenter core ring (35% radius = 1.4 m)
	float core_ring = 1.0 - smoothstep(0.016, 0.042, abs(r - core_ratio));
	float core_fill = 1.0 - smoothstep(core_ratio - 0.03, core_ratio + 0.02, r);

	// Rotating subtle tick marks on the core ring for clear readability
	float tick_wave = step(0.55, sin(angle * 8.0 + pulse_time * 3.0));
	float core_ticks = (1.0 - smoothstep(0.0, 0.06, abs(r - (core_ratio + 0.055)))) * tick_wave * 0.65;

	// Center crosshair dot
	float cross_x = (1.0 - smoothstep(0.008, 0.022, abs(centered.x))) * step(r, 0.13);
	float cross_y = (1.0 - smoothstep(0.008, 0.022, abs(centered.y))) * step(r, 0.13);
	float center_mark = max(cross_x, cross_y) * 0.85;

	// Radial gradient fill (stronger toward epicenter to communicate proximity damage)
	float radial_fill = mix(0.26, 0.07, smoothstep(0.0, 1.0, r));
	float pulse = 0.88 + 0.12 * sin(pulse_time * 6.5);

	vec3 outer_tint = vec3(1.0, 0.48, 0.12);
	vec3 core_tint = vec3(1.0, 0.86, 0.34);
	vec3 locked_tint = vec3(1.0, 0.95, 0.72);

	vec3 col = mix(outer_tint, core_tint, max(core_fill * 0.75, max(core_ring, center_mark)));
	col = mix(col, locked_tint, locked * 0.45);

	float lines = max(max(outer_ring, core_ring), max(core_ticks, center_mark));
	float alpha = max(max(lines * 0.95, outer_glow), radial_fill + core_fill * 0.14);
	alpha *= mix(pulse, 1.15, locked);

	ALBEDO = col;
	ALPHA = clamp(alpha, 0.0, 0.96);
}
