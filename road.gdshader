shader_type spatial;
render_mode diffuse_toon, specular_schlick_ggx;

// UV.x runs 0..1 across the road, UV.y is distance along the track in metres.
uniform vec3 asphalt : source_color = vec3(0.17, 0.14, 0.21);
uniform sampler2D asphalt_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_tex = false;     // Ash's painted cracked asphalt (v0.30)
uniform float tex_tile = 8.0;     // metres per repeat
uniform vec3 line_color : source_color = vec3(0.98, 0.9, 0.7);
uniform vec3 curb_a : source_color = vec3(0.95, 0.93, 0.9);
uniform vec3 curb_b : source_color = vec3(0.95, 0.18, 0.38);
uniform float puddles = 0.0;      // 0 = dry, 1 = soaked
uniform float start_len = 3.0;
uniform float road_width = 14.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float n = hash(floor(uv * vec2(60.0, 3.0)));
	vec3 col = asphalt * (0.9 + 0.15 * n);
	if (use_tex) {
		col = texture(asphalt_tex, vec2(uv.x * road_width, uv.y) / tex_tile).rgb * 1.05;
	}

	// Lane dashes
	float dash = step(fract(uv.y / 6.0), 0.5);
	float lines = 0.0;
	for (int i = 1; i < 3; i++) {
		lines = max(lines, 1.0 - smoothstep(0.004, 0.009, abs(uv.x - float(i) / 3.0)));
	}
	col = mix(col, line_color, lines * dash);

	// Curbs
	float edge = clamp(step(uv.x, 0.035) + step(0.965, uv.x), 0.0, 1.0);
	float stripe = step(fract(uv.y / 4.0), 0.5);
	col = mix(col, mix(curb_a, curb_b, stripe), edge);

	// Start / finish checker
	float checker = mod(floor(uv.x * 14.0) + floor(uv.y), 2.0);
	float on_line = step(uv.y, start_len) * (1.0 - edge);
	col = mix(col, mix(vec3(0.05), vec3(0.97), checker), on_line);

	// Puddles (metre-space noise)
	vec2 m = vec2(uv.x * road_width, uv.y);
	float p = vnoise(m * 0.16) * 0.65 + vnoise(m * 0.55 + 17.0) * 0.35;
	float th = 0.66 - puddles * 0.2;
	float wet = smoothstep(th, th + 0.03, p) * step(0.001, puddles) * (1.0 - edge);
	col = mix(col, col * 0.45 + vec3(0.02, 0.03, 0.05), wet);

	ALBEDO = col;
	ROUGHNESS = mix(mix(0.9, 0.45, puddles), 0.03, wet);
	SPECULAR = mix(0.3, 1.0, max(wet, puddles * 0.4));
	METALLIC = 0.0;
}
