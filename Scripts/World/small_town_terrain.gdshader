shader_type spatial;

uniform sampler2D ground_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 grass_tint : source_color = vec4(0.45, 0.62, 0.34, 1.0);
uniform vec4 dirt_tint : source_color = vec4(0.80, 0.65, 0.48, 1.0);
uniform vec4 stone_tint : source_color = vec4(0.78, 0.78, 0.62, 1.0);
uniform vec4 distant_tint : source_color = vec4(0.30, 0.40, 0.35, 1.0);

varying vec3 terrain_position;
varying vec3 terrain_normal;

float hash_point(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float grid_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(
		mix(hash_point(cell), hash_point(cell + vec2(1.0, 0.0)), blend.x),
		mix(hash_point(cell + vec2(0.0, 1.0)), hash_point(cell + vec2(1.0, 1.0)), blend.x),
		blend.y
	);
}

void vertex() {
	terrain_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	terrain_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 point = terrain_position.xz;
	vec3 grain = texture(ground_texture, point * 0.68).rgb;
	vec3 stone = texture(stone_texture, point * 0.52).rgb;
	float patches = grid_noise(point * 0.27);
	float fine_noise = grid_noise(point * 2.35);
	float worn_edge = 0.16 * (grid_noise(point * 0.93) - 0.5) + 0.105 * (fine_noise - 0.5);
	float road = 1.0 - smoothstep(0.437, 0.578, COLOR.r + worn_edge);
	vec3 grass = grass_tint.rgb * grain * mix(0.74, 1.32, patches);
	vec3 dirt = dirt_tint.rgb * grain * mix(0.76, 1.24, patches);
	float slope = 1.0 - normalize(terrain_normal).y;
	float stone_patch = smoothstep(0.022, 0.137, slope + (patches - 0.54) * 0.085);
	vec3 hillside = mix(grass, stone_tint.rgb * stone * 0.78, stone_patch * 0.58);
	float distant_patches = grid_noise(point * 0.075) * 0.55 + grid_noise(point * 0.18) * 0.45;
	vec3 distant_hillside = distant_tint.rgb * mix(0.65, 1.14, distant_patches);
	ALBEDO = mix(mix(hillside, dirt, road), distant_hillside, COLOR.g);
	ROUGHNESS = mix(0.98, 0.90, road);
	SPECULAR = 0.12;
}
