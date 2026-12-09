shader_type sky;

// Bright anime daytime sky with crisp, cel-shaded cumulus clouds. Static (no TIME) so the
// radiance map is only rendered once — cheap on phones.
uniform vec3 top_color : source_color = vec3(0.22, 0.47, 0.86);
uniform vec3 horizon_color : source_color = vec3(0.78, 0.87, 0.95);
uniform vec3 below_color : source_color = vec3(0.45, 0.52, 0.58);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.99, 0.96);
uniform vec3 cloud_mid : source_color = vec3(0.84, 0.86, 0.93);
uniform vec3 cloud_dark : source_color = vec3(0.6, 0.65, 0.78);
uniform float cover = 0.52;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(11.3, 7.1);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon_color, top_color, pow(h, 0.55));
	if (d.y < 0.0) {
		col = mix(horizon_color, below_color, clamp(-d.y * 4.0, 0.0, 1.0));
	} else {
		vec2 uv = d.xz / (d.y + 0.12) * 0.9;
		float n = fbm(uv);
		float body = smoothstep(cover, cover + 0.025, n);
		// Light from the sun side: sample a little towards the sun
		vec2 sun_off = normalize(LIGHT0_DIRECTION.xz + vec2(0.0001)) * 0.12;
		float lit = fbm(uv + sun_off);
		vec3 cc = cloud_dark;
		cc = mix(cc, cloud_mid, step(cover + 0.04, lit));
		cc = mix(cc, cloud_lit, step(cover + 0.1, lit));
		float fade = smoothstep(0.0, 0.1, d.y);
		col = mix(col, cc, body * fade);
	}
	float sd = max(dot(d, LIGHT0_DIRECTION), 0.0);
	col += LIGHT0_COLOR * (pow(sd, 900.0) * 6.0 + pow(sd, 12.0) * 0.12);
	COLOR = col;
}
