shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Flags and washing on the line (scripts/ambient.gd). Mesh: a subdivided 1 x 1 quad in XY facing +Z.
// INSTANCE_CUSTOM = (kind, variant + phase, wind speed, amplitude): kind 0 flag fixed on its left edge,
// kind 1 washing pegged on its top edge. Flag variants: 0 Czechoslovak, 1 plain red. Washing: 0..7 palette, 8 stripes, 9 dots, 10 sheet.

#include "res://shaders/ambient_motion.gdshaderinc"

uniform vec3 silhouette : source_color = vec3(0.17, 0.11, 0.22);

varying vec2 v_uv;
varying float v_kind;
varying float v_var;

const vec3 WASH[8] = vec3[](vec3(0.85, 0.3, 0.3), vec3(0.35, 0.5, 0.8), vec3(0.95, 0.85, 0.45), vec3(0.95, 0.95, 0.92),
	vec3(0.5, 0.75, 0.5), vec3(0.9, 0.6, 0.75), vec3(0.4, 0.4, 0.55), vec3(0.95, 0.7, 0.4));

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float ph = fract(cu.y) * 6.2831;
	float amp = cu.w;
	float sp = max(cu.z, 0.1);
	vec3 v = VERTEX;
	if (cu.x < 0.5) {
		float u = v.x + 0.5;                 // 0 at the pole
		float wave = sin(u * 7.0 - TIME * sp + ph) * amp * u;
		v.z += wave;
		v.x -= abs(wave) * 0.25;
		v.y -= u * u * 0.06;
		NORMAL = normalize(vec3(-cos(u * 7.0 - TIME * sp + ph) * amp * u * 7.0, 0.0, 1.0));
	} else if (cu.x > 1.5) {
		// a power cable: the quad is a thin strip along X; it sags and swings in the wind between two pylons
		float u = v.x + 0.5;
		float bow = 4.0 * u * (1.0 - u);
		v.y -= bow * amp;
		v.z += bow * sin(TIME * sp + ph) * amp * 0.25;
	} else {
		float h = 0.5 - v.y;                  // 0 on the line
		float sway = sin(TIME * sp + ph) * amp;
		float ripple = sin(TIME * sp * 2.3 + v.x * 5.0 + ph) * amp * 0.35;
		v.z += (sway + ripple) * h;
		v.x += sin(TIME * sp * 0.7 + ph) * amp * 0.3 * h;
	}
	VERTEX = v;
	v_uv = UV;
	v_kind = cu.x;
	v_var = floor(cu.y);
}

void fragment() {
	vec3 c;
	int vv = int(v_var + 0.5);
	vec2 uv = v_uv;
	if (v_kind > 1.5) {
		c = vec3(0.06, 0.05, 0.08);
	} else if (v_kind < 0.5) {
		if (vv == 0) {
			// white over red with the blue wedge from the hoist to the middle
			c = uv.y < 0.5 ? vec3(0.95, 0.95, 0.93) : vec3(0.8, 0.12, 0.14);
			if (uv.x < 0.5 - abs(uv.y - 0.5)) c = vec3(0.1, 0.25, 0.6);
		} else {
			c = vec3(0.82, 0.1, 0.1);     // plain red banner
		}
	} else {
		c = WASH[vv % 8];
		if (vv == 8) c = fract(uv.x * 5.0) < 0.5 ? vec3(0.4, 0.5, 0.85) : vec3(0.95, 0.95, 0.95);
		if (vv == 9) c = length(fract(uv * 4.0) - 0.5) < 0.2 ? vec3(0.95, 0.95, 0.95) : vec3(0.85, 0.2, 0.25);
		if (vv == 10) c = vec3(0.96, 0.95, 0.9);
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = am_depth_tint(c, -VERTEX.z, silhouette, 20.0, 80.0, 0.5);
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = abs(dot(NORMAL, LIGHT));
	float band = smoothstep(0.0, 0.1, ndl) * 0.6 + smoothstep(0.45, 0.6, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (0.3 + 0.7 * band) / PI * 1.6;
}
