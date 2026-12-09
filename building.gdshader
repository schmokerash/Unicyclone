shader_type spatial;
render_mode diffuse_toon, specular_disabled;

// Toon buildings with lit windows. Used on a MultiMesh of unit cubes; colour comes from the instance colour.
uniform vec3 window_color : source_color = vec3(1.0, 0.78, 0.45);
uniform float window_energy = 1.6;
uniform float lit_ratio = 0.45;

varying vec3 local_pos;
varying vec3 scale_v;
varying vec3 local_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	scale_v = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local_pos = VERTEX * scale_v;
	local_normal = NORMAL;
}

void fragment() {
	vec3 base = COLOR.rgb;
	ALBEDO = base;
	if (abs(local_normal.y) < 0.5) {
		float h = abs(local_normal.x) > 0.5 ? local_pos.z : local_pos.x;
		float y = local_pos.y + scale_v.y * 0.5;
		vec2 cell = vec2(h / 3.0, y / 3.6);
		vec2 f = fract(cell);
		float win = step(0.22, f.x) * step(f.x, 0.78) * step(0.28, f.y) * step(f.y, 0.78);
		win *= step(1.0, cell.y); // no windows at street level
		float lit = step(1.0 - lit_ratio, hash(floor(cell) + COLOR.rg * 41.0 + COLOR.b * 7.0));
		ALBEDO = mix(base, base * 0.3, win);
		EMISSION = win * lit * window_color * window_energy;
		// Darker band at roof line
		ALBEDO *= mix(1.0, 0.7, step(scale_v.y - 0.8, y));
	}
}
