shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.93, 0.91, 0.86, 1.0);
uniform vec4 vein_color : source_color = vec4(0.82, 0.76, 0.64, 1.0);
uniform vec4 grout_color : source_color = vec4(0.72, 0.68, 0.60, 1.0);
uniform float tile_scale = 0.5;
uniform float grout_strength : hint_range(0.0, 1.0) = 0.25;
uniform float vein_strength : hint_range(0.0, 1.0) = 0.28;
uniform float cornice_bands : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_val : hint_range(0.05, 1.0) = 0.72;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.05;
uniform bool use_texture = false;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float tex_scale = 0.22;
uniform float tex_blend : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_pos;
varying vec3 world_nrm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 sample_triplanar(vec3 pos, vec3 nrm, float scale) {
	vec3 w = abs(nrm);
	w = pow(w, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 cx = texture(albedo_tex, pos.zy * scale).rgb;
	vec3 cy = texture(albedo_tex, pos.xz * scale).rgb;
	vec3 cz = texture(albedo_tex, pos.xy * scale).rgb;
	return cx * w.x + cy * w.y + cz * w.z;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_nrm);
	vec2 uv_plane = (n.y > 0.6) ? world_pos.xz : ((n.x > n.z) ? world_pos.zy : world_pos.xy);

	// Soft marble / stone veining
	float n1 = noise2d(uv_plane * 0.35);
	float n2 = noise2d(uv_plane * 0.95 + vec2(n1 * 1.4, -n1 * 0.8));
	float vein = smoothstep(0.42, 0.78, sin((uv_plane.x + uv_plane.y) * 0.65 + n2 * 4.2) * 0.5 + 0.5);
	vec3 col = mix(base_color.rgb, vein_color.rgb, vein * vein_strength);

	// Subtle carved flagstone / masonry lines
	if (grout_strength > 0.001) {
		vec2 cell_uv = fract(uv_plane * tile_scale);
		float edge_x = min(cell_uv.x, 1.0 - cell_uv.x);
		float edge_y = min(cell_uv.y, 1.0 - cell_uv.y);
		float line = 1.0 - smoothstep(0.015, 0.045, min(edge_x, edge_y));
		col = mix(col, grout_color.rgb, line * grout_strength);
	}

	// Architectural multi-story cornice & arched window bands on vertical building walls
	if (cornice_bands > 0.001 && n.y < 0.45) {
		float story_y = fract(world_pos.y * 0.32);
		float cornice = 1.0 - smoothstep(0.0, 0.07, abs(story_y - 0.94));
		float win_y = smoothstep(0.24, 0.30, story_y) * (1.0 - smoothstep(0.68, 0.74, story_y));
		float horiz = (n.x > n.z) ? world_pos.z : world_pos.x;
		float bay_x = fract(horiz * 0.42);
		float win_x = smoothstep(0.28, 0.34, bay_x) * (1.0 - smoothstep(0.66, 0.72, bay_x));
		float window_mask = win_y * win_x;
		col = mix(col, vec3(0.48, 0.56, 0.64), window_mask * 0.48 * cornice_bands);
		col = mix(col, vec3(0.88, 0.77, 0.50), cornice * 0.45 * cornice_bands);
	}

	// Blend real project texture via triplanar projection
	if (use_texture) {
		vec3 tex_col = sample_triplanar(world_pos, world_nrm, tex_scale);
		col = mix(col, col * mix(vec3(0.72), tex_col * 1.35, 0.85), tex_blend);
	}

	ALBEDO = col;
	ROUGHNESS = roughness_val;
	METALLIC = metallic_val;
}
