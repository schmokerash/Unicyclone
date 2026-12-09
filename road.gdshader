shader_type spatial;
render_mode diffuse_toon, specular_disabled;

// UV.x runs 0..1 across the road, UV.y is distance along the track in metres.
uniform float start_len = 3.0;
uniform float lanes = 3.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 asphalt = vec3(0.17, 0.14, 0.21);
	float n = hash(floor(uv * vec2(60.0, 3.0)));
	vec3 col = asphalt * (0.9 + 0.15 * n);

	// Lane dashes
	float dash = step(fract(uv.y / 6.0), 0.5);
	float lines = 0.0;
	for (int i = 1; i < 3; i++) {
		lines = max(lines, 1.0 - smoothstep(0.004, 0.009, abs(uv.x - float(i) / lanes)));
	}
	col = mix(col, vec3(0.98, 0.9, 0.7), lines * dash);

	// Red / white curbs
	float edge = clamp(step(uv.x, 0.035) + step(0.965, uv.x), 0.0, 1.0);
	float stripe = step(fract(uv.y / 4.0), 0.5);
	col = mix(col, mix(vec3(0.95, 0.93, 0.9), vec3(0.95, 0.18, 0.38), stripe), edge);

	// Start / finish checker
	float checker = mod(floor(uv.x * 14.0) + floor(uv.y * 1.0), 2.0);
	float on_line = step(uv.y, start_len) * (1.0 - edge);
	col = mix(col, mix(vec3(0.05), vec3(0.97), checker), on_line);

	ALBEDO = col;
	ROUGHNESS = 0.9;
}
