shader_type spatial;
render_mode specular_schlick_ggx, cull_disabled;

// Stylised harbour water: rolling normals, sky reflections and toon glints.
uniform vec3 deep : source_color = vec3(0.1, 0.27, 0.33);
uniform vec3 shallow : source_color = vec3(0.2, 0.42, 0.47);
uniform vec3 glint : source_color = vec3(0.85, 0.95, 1.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float t = TIME;
	vec2 d1 = vec2(0.8, 0.3);
	vec2 d2 = vec2(-0.4, 0.9);
	vec2 d3 = vec2(0.6, -0.7);
	float w1 = dot(p, d1) * 0.35 + t * 1.1;
	float w2 = dot(p, d2) * 0.55 + t * 1.6;
	float w3 = dot(p, d3) * 1.3 + t * 2.3;
	vec2 grad = d1 * cos(w1) * 0.35 + d2 * cos(w2) * 0.22 + d3 * cos(w3) * 0.12;
	vec3 nw = normalize(vec3(-grad.x * 0.3, 1.0, -grad.y * 0.3));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	float crest = sin(w1) * 0.5 + sin(w2) * 0.35 + sin(w3) * 0.15;
	vec3 col = mix(deep, shallow, 0.5 + 0.5 * sin(p.x * 0.013 + p.y * 0.011));
	col = mix(col, glint, step(0.86, crest) * 0.55);
	ALBEDO = col;
	ROUGHNESS = 0.07;
	SPECULAR = 0.7;
}
