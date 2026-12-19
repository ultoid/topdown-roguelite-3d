shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	float rim = smoothstep(0.96, 0.985, radius);
	float halo = smoothstep(0.7, 1.0, radius);
	ALBEDO = mix(vec3(0.17, 0.63, 0.87), vec3(0.42, 0.9, 1.0), rim);
	ALPHA = 0.09 + halo * 0.11 + rim * 0.58;
}
