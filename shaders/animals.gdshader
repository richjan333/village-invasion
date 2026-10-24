shader_type spatial;
render_mode specular_disabled;
// The animals of scripts/animals.gd: vertex colours, banded toon light like the birds and the other ambient figures.

#include "res://shaders/animals.gdshaderinc"

varying vec3 v_col;
varying float v_glow;

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	an_pose(v, n, UV, UV2, INSTANCE_CUSTOM, TIME);
	VERTEX = v;
	NORMAL = n;
	v_col = COLOR.rgb;
	v_glow = COLOR.a < 0.5 ? eye_glow : 0.0;
}

void fragment() {
	ALBEDO = v_col * 0.85;
	EMISSION = v_col * (base_glow + v_glow);      // a little glow so they stay readable at night; the owl's eyes much more
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.1, ndl) * 0.6 + smoothstep(0.45, 0.6, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.0;
}
