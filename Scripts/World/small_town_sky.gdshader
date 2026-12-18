shader_type sky;

uniform vec4 zenith : source_color = vec4(0.25, 0.44, 0.67, 1.0);
uniform vec4 horizon : source_color = vec4(0.74, 0.82, 0.84, 1.0);
uniform vec4 below_horizon : source_color = vec4(0.66, 0.73, 0.76, 1.0);
uniform vec4 cloud_light : source_color = vec4(0.93, 0.95, 0.95, 1.0);
uniform vec4 cloud_shade : source_color = vec4(0.67, 0.75, 0.81, 1.0);

float cloud_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = fract(point);
	blend *= blend * (3.0 - 2.0 * blend);
	return mix(
		mix(cloud_hash(cell), cloud_hash(cell + vec2(1.0, 0.0)), blend.x),
		mix(cloud_hash(cell + vec2(0.0, 1.0)), cloud_hash(cell + vec2(1.0, 1.0)), blend.x),
		blend.y
	);
}

float cloud_density(vec2 point) {
	float large = cloud_noise(point);
	float clumps = cloud_noise(point * 2.03 + vec2(4.1, -7.4));
	float edges = cloud_noise(point * 4.09 + vec2(-3.5, 1.3));
	return large * 0.55 + clumps * 0.30 + edges * 0.15;
}

void sky() {
	vec3 direction = normalize(EYEDIR);
	float altitude = max(direction.y, 0.0);
	vec3 clear_sky = mix(horizon.rgb, zenith.rgb, pow(altitude, 0.62));
	clear_sky = mix(clear_sky, below_horizon.rgb, smoothstep(0.0, 0.13, -direction.y));

	if (direction.y > 0.022) {
		vec2 cloud_plane = direction.xz * vec2(1.95, 2.75) / (altitude + 0.18);
		float body = cloud_density(cloud_plane + vec2(8.2, 1.9));
		float wisps = cloud_noise(cloud_plane * vec2(1.7, 3.0) + vec2(-8.0, 6.0));
		float cover = smoothstep(0.52, 0.67, body + (wisps - 0.5) * 0.085);
		float cloud_fade = smoothstep(0.022, 0.18, altitude) * (1.0 - 0.30 * smoothstep(0.65, 1.0, altitude));
		vec3 cloud_color = mix(cloud_shade.rgb, cloud_light.rgb, smoothstep(0.49, 0.77, body));
		clear_sky = mix(clear_sky, cloud_color, cover * cloud_fade * 0.94);
	}

	if (LIGHT0_ENABLED) {
		float alignment = dot(direction, LIGHT0_DIRECTION);
		float halo = smoothstep(0.90, 0.9998, alignment);
		float disc = smoothstep(0.99965, 0.9999, alignment);
		clear_sky += vec3(0.23, 0.17, 0.10) * halo + vec3(1.4, 1.08, 0.72) * disc;
	}
	COLOR = clear_sky;
}
