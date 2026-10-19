shader_type spatial;
render_mode specular_disabled;
// Background people / dogs / hens (scripts/ambient.gd). COLOR.a picks the colour: 1 = as modelled,
// 0 = shirt from the palette (by instance variant), 0.5 = trousers from the palette.

#include "res://shaders/ambient_figure.gdshaderinc"

uniform int palette = 0;            // 0 people, 1 hens
uniform vec3 silhouette : source_color = vec3(0.16, 0.10, 0.21);
uniform vec3 backlit : source_color = vec3(0.09, 0.06, 0.11);
uniform float dim_near = 16.0;
uniform float dim_far = 70.0;
uniform float dim_amount = 0.6;

varying vec3 v_col;

const vec3 SHIRTS[8] = vec3[](vec3(0.78, 0.22, 0.2), vec3(0.25, 0.42, 0.7), vec3(0.85, 0.7, 0.3), vec3(0.35, 0.55, 0.35),
	vec3(0.9, 0.88, 0.82), vec3(0.6, 0.35, 0.6), vec3(0.85, 0.5, 0.25), vec3(0.4, 0.62, 0.7));
const vec3 TROUSERS[4] = vec3[](vec3(0.2, 0.22, 0.3), vec3(0.32, 0.25, 0.2), vec3(0.3, 0.3, 0.32), vec3(0.25, 0.3, 0.42));
const vec3 HENS[3] = vec3[](vec3(0.95, 0.93, 0.88), vec3(0.62, 0.36, 0.18), vec3(0.2, 0.17, 0.16));

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float ly;
	float cl;
	am_figure(v, n, UV, UV2, INSTANCE_CUSTOM, TIME, ly, cl);
	v_local_y = ly;
	v_clip = cl;
	VERTEX = v;
	NORMAL = n;
	int variant = int(floor(INSTANCE_CUSTOM.y));
	vec3 c = COLOR.rgb;
	if (COLOR.a < 0.25) {
		c = palette == 1 ? HENS[variant % 3] : SHIRTS[variant % 8];
	} else if (COLOR.a < 0.75) {
		c = TROUSERS[(variant / 2) % 4];
	}
	v_col = c;
}

void fragment() {
	if (v_clip > 0.5 && v_local_y < 0.0) {
		discard;
	}
	vec3 c = am_depth_tint(v_col, -VERTEX.z, silhouette, dim_near, dim_far, dim_amount);
	// people standing in a lit window read as dark shapes against the glow
	ALBEDO = mix(c, backlit, v_clip * 0.85);
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.1, ndl) * 0.6 + smoothstep(0.45, 0.6, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.6;
}
