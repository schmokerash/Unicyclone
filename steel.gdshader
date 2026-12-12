shader_type spatial;
render_mode diffuse_toon, specular_disabled;

// Ash's rusty riveted steel (v0.30) on cranes, the bridge, gantry, posts and the old ship.
// Box-projected in world space (picks the face the normal points along), tinted.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 3.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform bool use_color = false;      // multiply by MultiMesh instance colour too

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 a = abs(wnrm);
	vec2 uv = a.y > max(a.x, a.z) ? wpos.xz : (a.x > a.z ? wpos.zy : wpos.xy);
	vec3 col = texture(tex, uv / tile).rgb * tint;
	if (use_color) {
		col *= COLOR.rgb * 1.6;
	}
	ALBEDO = col;
}
