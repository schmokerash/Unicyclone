shader_type spatial;
render_mode diffuse_toon, specular_disabled;

// Yellow / black hazard stripes for corner boards and barriers.
uniform vec3 stripe_a : source_color = vec3(1.0, 0.78, 0.1);
uniform vec3 stripe_b : source_color = vec3(0.06, 0.05, 0.06);
uniform float freq = 6.0;

void fragment() {
	float s = step(0.5, fract(UV.x * freq + UV.y * freq * 0.5));
	ALBEDO = mix(stripe_b, stripe_a, s);
}
