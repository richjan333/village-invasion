shader_type spatial;
render_mode specular_disabled;
// Sparrows, pigeons, swallows, starlings and finches of scripts/birds.gd: vertex colours, banded toon light like the other ambient figures.

#include "res://shaders/birds.gdshaderinc"

varying vec3 v_col;

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	bd_pose(v, n, UV, UV2, INSTANCE_CUSTOM);
	VERTEX = v;
	NORMAL = n;
	v_col = COLOR.rgb;
}

void fragment() {
	ALBEDO = v_col * 0.8;
	EMISSION = v_col * 0.1;      // a little glow so they stay readable at night
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.1, ndl) * 0.6 + smoothstep(0.45, 0.6, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.0;
}
