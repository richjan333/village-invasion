shader_type spatial;
render_mode unshaded, cull_front;
// Outline pass for ambient_figure.gdshader: same animation, inflated along the normal (like outline.gdshader).

#include "res://shaders/ambient_figure.gdshaderinc"

uniform float width = 0.012;
uniform vec4 color : source_color = vec4(0.07, 0.04, 0.12, 1.0);

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float ly;
	float cl;
	am_figure(v, n, UV, UV2, INSTANCE_CUSTOM, TIME, ly, cl);
	v_local_y = ly;
	v_clip = cl;
	VERTEX = v + n * width;
	NORMAL = n;
}

void fragment() {
	if (v_clip > 0.5 && v_local_y < 0.0) {
		discard;
	}
	ALBEDO = color.rgb;
}
