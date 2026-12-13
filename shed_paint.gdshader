shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;

// Ash's painted warehouse walls (v0.45). Long walls repeat one painted bay as many whole times
// as fit the wall (so bays never stretch much); gable ends show the end art once.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bay_aspect = 1.0;     // bay width / wall height
uniform bool tiled = true;

varying float nb;

void vertex() {
	float w = length(MODEL_MATRIX[2].xyz);
	float h = length(MODEL_MATRIX[1].xyz);
	nb = tiled ? max(1.0, round(w / (h * bay_aspect))) : 1.0;
}

void fragment() {
	vec2 uv = vec2(UV.x * nb, clamp(UV.y, 0.003, 0.997));
	ALBEDO = texture(tex, uv).rgb * (0.88 + 0.24 * COLOR.r);
}
