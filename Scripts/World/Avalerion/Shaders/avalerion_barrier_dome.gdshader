shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 dome_color : source_color = vec4(1.0, 0.90, 0.58, 1.0);
uniform float base_alpha : hint_range(0.0, 0.5) = 0.03;
uniform float rim_alpha : hint_range(0.0, 0.9) = 0.28;
uniform float lattice_alpha : hint_range(0.0, 0.5) = 0.10;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	// Start dome shimmer high above gameplay camera so top-down view stays crystal clear
	float height_fade = smoothstep(14.0, 24.0, local_pos.y);
	if (height_fade <= 0.001) {
		discard;
	}
	float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.6);
	float meridians = abs(sin(atan(local_pos.z, local_pos.x) * 12.0));
	float parallels = abs(sin(local_pos.y * 0.42 - TIME * 0.12));
	float grid = smoothstep(0.95, 1.0, meridians) + smoothstep(0.96, 1.0, parallels);
	float pulse = 0.9 + 0.1 * sin(TIME * 1.3);

	float alpha = (base_alpha + fresnel * rim_alpha + clamp(grid, 0.0, 1.0) * lattice_alpha) * pulse * height_fade;
	ALBEDO = dome_color.rgb;
	ALPHA = clamp(alpha, 0.0, 0.42);
}
