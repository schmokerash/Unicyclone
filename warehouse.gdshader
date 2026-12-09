shader_type spatial;
render_mode diffuse_toon, specular_disabled;

// Corrugated warehouses and shipping containers on a MultiMesh of unit cubes.
// Colour comes from the instance colour.
uniform bool doors = true;
uniform float rib = 1.4;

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
	vec3 col = base;
	if (abs(local_normal.y) < 0.5) {
		float h = abs(local_normal.x) > 0.5 ? local_pos.z : local_pos.x;
		float y = local_pos.y + scale_v.y * 0.5;
		col *= 0.84 + 0.16 * step(0.5, fract(h * rib));
		float streak = hash(vec2(floor(h * 1.5), floor(base.r * 31.0 + base.g * 17.0)));
		float run = smoothstep(scale_v.y * 0.3, scale_v.y, y);
		col = mix(col, col * vec3(0.7, 0.5, 0.36), step(0.78, streak) * run * 0.7);
		if (doors) {
			float bay = fract(h / 9.0 + 0.5);
			float door = step(0.22, bay) * step(bay, 0.72) * step(y, 4.6);
			vec3 dc = vec3(0.34, 0.33, 0.33) * (0.82 + 0.18 * step(0.5, fract(y * 2.5)));
			col = mix(col, dc, door);
			float wy = step(scale_v.y - 2.8, y) * step(y, scale_v.y - 1.5) * step(7.0, scale_v.y);
			float wx = step(0.3, fract(h / 3.0)) * step(fract(h / 3.0), 0.7);
			col = mix(col, vec3(0.2, 0.26, 0.32), wy * wx);
		}
		col *= mix(1.0, 0.62, step(scale_v.y - 0.45, y));
	} else {
		col *= 0.78;
	}
	ALBEDO = col;
}
