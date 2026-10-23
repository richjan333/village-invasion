shader_type spatial;
render_mode unshaded, cull_front;
// Outline pass for birds.gdshader: the same pose, inflated along the normal (like ambient_figure_outline.gdshader).

#include "res://shaders/birds.gdshaderinc"

uniform float width = 0.012;
uniform vec4 color : source_color = vec4(0.07, 0.04, 0.12, 1.0);

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	bd_pose(v, n, UV, UV2, INSTANCE_CUSTOM);
	VERTEX = v + n * width;
	NORMAL = n;
}

void fragment() {
	ALBEDO = color.rgb;
}
