shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_disabled;

// Painted, rusty, grimy metal for the mech unicycle (built from primitives).
// Noise is in object space so the wear sticks to each part.
uniform vec3 paint : source_color = vec3(0.42, 0.45, 0.27);
uniform vec3 rust : source_color = vec3(0.5, 0.27, 0.12);
uniform float rust_amount = 0.42;
uniform float metal = 0.15;
uniform float rough = 0.55;
uniform float scale = 5.0;

varying vec3 op;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	op = VERTEX * s * scale;
}

void fragment() {
	float n = noise(op * 1.3) * 0.6 + noise(op * 3.7 + 9.0) * 0.4;
	float r = smoothstep(1.0 - rust_amount, 1.0 - rust_amount + 0.07, n);
	float speck = step(0.9, noise(op * 9.0 + 3.0));
	float streak = smoothstep(0.55, 0.9, noise(vec3(op.x * 6.0, op.y * 0.6, op.z * 6.0))) * 0.35;
	vec3 col = mix(paint, rust, r);
	col *= 1.0 - speck * 0.3;
	col = mix(col, col * vec3(0.7, 0.55, 0.4), streak);
	ALBEDO = col;
	METALLIC = metal * (1.0 - r);
	ROUGHNESS = mix(rough, 0.92, r);
}
