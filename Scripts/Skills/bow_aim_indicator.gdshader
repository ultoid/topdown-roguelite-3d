shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float range_meters = 15.0;
uniform float charge_level : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float lateral = abs(UV.x - 0.5) * 1.12;
	float distance_along = UV.y * range_meters;
	float distance_to_tip = range_meters - distance_along;
	float in_head = 1.0 - step(1.18, distance_to_tip);
	float edge = mix(0.29, 0.43 * distance_to_tip / 1.18, in_head);
	float outline_distance = abs(lateral - edge);
	float rail = 1.0 - smoothstep(0.022, 0.055, outline_distance);
	float rim = 1.0 - smoothstep(0.057, 0.087, outline_distance);
	float fill = 1.0 - smoothstep(edge - 0.030, edge + 0.025, lateral);
	float shoulder = (1.0 - smoothstep(0.025, 0.062, abs(distance_to_tip - 1.18)))
		* smoothstep(0.24, 0.30, lateral) * (1.0 - smoothstep(0.42, 0.48, lateral));
	float dash = 1.0 - smoothstep(0.035, 0.10, abs(fract((distance_along + lateral * 1.9) / 1.8) - 0.54));
	dash *= (1.0 - in_head) * (1.0 - smoothstep(0.16, 0.23, lateral));
	float highlight = max(max(rail, shoulder), dash * 0.6);
	vec3 tint = mix(vec3(0.12, 0.78, 1.0), vec3(0.37, 1.0, 0.79), charge_level);
	ALBEDO = mix(vec3(0.025, 0.16, 0.20), tint, max(highlight, fill * 0.70));
	ALPHA = max(max(rim * 0.62, highlight * 0.94), fill * (0.17 + charge_level * 0.13));
	ALPHA *= smoothstep(0.20, 0.70, distance_along);
}
