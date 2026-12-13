shader_type canvas_item;

// Anime speed streaks around the screen edge. intensity 0..1 set from speed.
uniform float intensity = 0.0;
uniform vec2 aspect = vec2(1.78, 1.0);

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	vec2 uv = (UV - vec2(0.5, 0.55)) * aspect;
	float ang = atan(uv.y, uv.x);
	float r = length(uv);
	float seg = floor((ang + 3.14159) * 72.0 / 6.28318);
	float h = hash(seg);
	float on = step(0.8, h);
	float flick = 0.5 + 0.5 * sin(TIME * (2.0 + h * 2.0) + h * 40.0);   // soft pulse, no hard flashing
	float reach = smoothstep(0.55 - h * 0.15, 1.0, r);
	COLOR = vec4(1.0, 1.0, 1.0, on * flick * reach * intensity * 0.4);
}
