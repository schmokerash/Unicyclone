shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

// Inverted-hull ink outline for the cel-shaded look.
uniform vec4 outline_color : source_color = vec4(0.07, 0.03, 0.11, 1.0);
uniform float thickness = 0.022;

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	VERTEX += NORMAL * thickness / max(s, vec3(0.0001));
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
