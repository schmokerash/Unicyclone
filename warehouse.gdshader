shader_type spatial;
render_mode diffuse_toon, specular_disabled;

// Warehouses and shipping containers on a MultiMesh of unit cubes, wrapped in Ash's painted
// textures (v0.30). The wall texture is light grey paint, so it is tinted by the instance
// colour (tint = 1); brick sheds use tint = 0 to keep the brick's own colour.
uniform sampler2D wall_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D door_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roof_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 4.0;         // metres per texture repeat on the walls
uniform float tint = 1.0;
uniform bool doors = true;

varying vec3 local_pos;
varying vec3 scale_v;
varying vec3 local_normal;

void vertex() {
	scale_v = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	local_pos = VERTEX * scale_v;
	local_normal = NORMAL;
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 shade = mix(vec3(1.0), base * 1.55, tint);
	vec3 col;
	if (abs(local_normal.y) < 0.5) {
		float h = abs(local_normal.x) > 0.5 ? local_pos.z : local_pos.x;
		float y = local_pos.y + scale_v.y * 0.5;
		// offset each building's texture by its colour so neighbours don't line up
		float off = fract(base.r * 7.3 + base.g * 3.1);
		col = texture(wall_tex, vec2(h / tile + off, 1.0 - y / tile)).rgb * shade;
		if (doors) {
			float bay = fract(h / 9.0 + 0.5);
			float door = step(0.22, bay) * step(bay, 0.72) * step(y, 4.6);
			vec3 dc = texture(door_tex, vec2((bay - 0.22) / 0.5, 1.0 - y / 4.6)).rgb;
			col = mix(col, dc, door);
			float wy = step(scale_v.y - 2.8, y) * step(y, scale_v.y - 1.5) * step(7.0, scale_v.y);
			float wx = step(0.3, fract(h / 3.0)) * step(fract(h / 3.0), 0.7);
			col = mix(col, vec3(0.2, 0.24, 0.28), wy * wx);
		}
		col *= mix(1.0, 0.7, step(scale_v.y - 0.45, y));      // darker parapet strip
	} else {
		col = texture(roof_tex, local_pos.xz / tile).rgb * shade * 0.8;
	}
	ALBEDO = col;
}
