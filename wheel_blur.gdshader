shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// Fake wheel spin for the combined rider+bike models, whose tyres are part of the body mesh.
// band = false: a disc on each side of the tyre; light streaks sweep around the sidewall.
// band = true:  a thin shell around the tread; streaks run over the top of the tyre.
// phase advances with speed (capped so the eye never sees it strobe backwards);
// blur 0..1 smears the streaks into motion-blur arcs as the wheel speeds up.
uniform bool band = false;
uniform float phase = 0.0;
uniform float blur = 0.0;
uniform float inner = 0.6;              // sidewall disc: inner radius (fraction of tyre radius)
uniform vec4 streak : source_color = vec4(0.52, 0.48, 0.44, 1.0);

void fragment() {
	float a;
	float edge;
	if (band) {
		a = UV.x * TAU;
		edge = smoothstep(0.0, 0.18, UV.y) * (1.0 - smoothstep(0.82, 1.0, UV.y));
	} else {
		vec2 p = UV * 2.0 - 1.0;
		float r = length(p);
		if (r > 0.96 || r < inner) {
			discard;
		}
		a = atan(p.y, p.x);
		edge = smoothstep(inner, inner + 0.06, r) * (1.0 - smoothstep(0.86, 0.96, r));
	}
	float n = band ? 14.0 : 7.0;
	float ph = band ? -phase : phase;          // the shell's UVs run the other way round
	float s = 0.5 + 0.5 * cos((a + ph) * n);
	float sharp = mix(10.0, 1.6, blur);            // sharp lugs when slow, soft arcs when fast
	float k = pow(s, sharp);
	ALBEDO = streak.rgb;
	ALPHA = k * edge * mix(0.2, 0.12, blur);
}
