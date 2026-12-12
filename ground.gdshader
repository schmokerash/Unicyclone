shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;

// Ash's painted ground textures (v0.30): projected straight down in world space, so any
// ribbon or slab can use it without UVs. Walls (steep faces) project from the side instead.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 5.0;            // metres per repeat
uniform vec3 tint : source_color = vec3(1.0);

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = abs(wnrm.y) > 0.6 ? wpos.xz : (abs(wnrm.x) > abs(wnrm.z) ? wpos.zy : wpos.xy);
	ALBEDO = texture(tex, uv / tile).rgb * tint;
}
