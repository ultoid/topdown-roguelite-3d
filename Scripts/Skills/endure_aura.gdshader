shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform float intensity : hint_range(0.0, 2.0) = 1.0;
uniform float elapsed = 0.0;
varying vec3 shell_position;

void vertex() {
	shell_position = VERTEX;
	float angle = atan(VERTEX.z, VERTEX.x);
	float ripple = sin(angle * 9.0 - VERTEX.y * 16.0 + elapsed * 8.0);
	VERTEX.xz *= 1.0 + 0.045 * ripple;
}

void fragment() {
	float height = shell_position.y + 0.5;
	float angle = atan(shell_position.z, shell_position.x);
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.1);
	float curl = angle * 11.0 + height * 5.0 + sin(height * 17.0 - elapsed * 6.0 + angle * 3.0);
	float streams = smoothstep(0.55, 0.98, sin(curl + elapsed * 2.6));
	float bands = smoothstep(0.1, 0.92, sin(height * 33.0 - elapsed * 18.0 + sin(angle * 6.0) * 1.5));
	float fade = smoothstep(0.02, 0.22, height) * (1.0 - smoothstep(0.68, 0.99, height));
	float sparks = streams * bands;
	ALBEDO = mix(vec3(1.0, 0.34, 0.035), vec3(1.0, 0.83, 0.39), sparks * 0.75 + edge * 0.25);
	ALPHA = clamp(intensity * fade * (edge * (0.10 + 0.59 * streams) + sparks * 0.27 + 0.02), 0.0, 1.0);
}
