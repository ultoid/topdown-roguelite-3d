shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 core_color : source_color = vec4(0.86, 0.96, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.94, 0.72, 1.0);
uniform float glow_strength = 1.65;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	float pulse = 0.92 + 0.08 * sin(TIME * 2.4);
	vec3 col = mix(core_color.rgb, rim_color.rgb, fresnel * 0.7);
	ALBEDO = col;
	ROUGHNESS = 0.10;
	METALLIC = 0.20;
	EMISSION = col * glow_strength * pulse * (0.75 + fresnel * 0.65);
}
