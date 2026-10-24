shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Additive blinking lights of the industrial zone (scripts/part2/zones/mech_life.gd). Mesh: a unit quad, billboarded.
// INSTANCE_CUSTOM = (kind, phase, speed, unused). Kinds:
//  0 rotating orange warning beacon: the lens flashes when its beam turns to the camera, a streak sweeps sideways as it turns past
//  1 red aircraft-warning light of a tall chimney: a short flash, a long pause
// The CPU mirrors beacon_flash() for the one real light that belongs to a beacon.

varying vec4 v_cu;
varying vec2 v_uv;

void vertex() {
	v_cu = INSTANCE_CUSTOM;
	v_uv = UV;
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * size, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * size, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0),
		vec4(MODEL_MATRIX[3].xyz, 1.0));
}

void fragment() {
	int kind = int(v_cu.x + 0.5);
	float ph = fract(v_cu.y);
	vec2 q = (v_uv - 0.5) * 2.0;
	float r = length(q);
	vec3 c = vec3(0.0);
	if (kind == 0) {
		float a = TIME * v_cu.z + ph * 6.2831;
		float towards = max(sin(a), 0.0);
		float flash = 0.3 + 0.7 * pow(towards, 3.0);
		float core = (1.0 - smoothstep(0.0, 0.22, r)) * flash;
		float halo = (1.0 - smoothstep(0.0, 1.0, r)) * (1.0 - smoothstep(0.0, 1.0, r)) * 0.4 * flash;
		// the beam sweeping past in the picture plane: a streak on the side it points to
		float side = cos(a);
		float streak = (1.0 - smoothstep(0.0, 0.16, abs(q.y))) * smoothstep(0.0, 0.1, side * q.x) * (1.0 - smoothstep(0.1, 1.0, abs(q.x)));
		streak *= pow(abs(side), 3.0) * 0.9;
		c = vec3(1.0, 0.55, 0.1) * (core * 1.8 + halo + streak) + vec3(1.0, 0.85, 0.5) * core * 0.4;
	} else {
		float cyc = fract(TIME * 0.7 + ph);
		float on = smoothstep(0.0, 0.05, cyc) * (1.0 - smoothstep(0.22, 0.36, cyc));
		float core = (1.0 - smoothstep(0.0, 0.3, r));
		float halo = pow(1.0 - smoothstep(0.0, 1.0, r), 2.0);
		c = vec3(1.0, 0.1, 0.06) * (0.3 * core + on * (core * 1.6 + halo * 0.9));
	}
	ALBEDO = c;
}
