shader_type sky;

// Painted smoggy-sunset panorama (harbour_sky.jpg) wrapped around the sky.
// The image is a flat 2:1 picture, not a true equirectangular capture, so the horizon sits at
// horizon_v instead of the middle, and elevation is remapped linearly above and below it.
// The panorama is turned so its painted sun (sun_u) always lines up with the scene's sun light.
// Static (no TIME) so the radiance map is only rendered once, which is cheap on phones.
uniform sampler2D pano : source_color, filter_linear, repeat_enable;
uniform float horizon_v = 0.665;   // image row of the horizon (0 = top, 1 = bottom)
uniform float sun_u = 0.251;      // image column of the painted sun
uniform float energy = 1.0;

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 s = LIGHT0_DIRECTION;
	float az = atan(d.x, -d.z);
	float sun_az = atan(s.x, -s.z);
	float u = fract(sun_u + (az - sun_az) / TAU);
	float e = asin(clamp(d.y, -1.0, 1.0)) / (PI * 0.5);
	float v = e >= 0.0 ? horizon_v * (1.0 - e) : horizon_v + (1.0 - horizon_v) * (-e);
	COLOR = textureLod(pano, vec2(u, v), 0.0).rgb * energy;
}
