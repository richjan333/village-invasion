shader_type spatial;
render_mode unshaded, cull_front;
// Outline pass for animals.gdshader: the same pose, inflated along the normal (like birds_outline.gdshader).

#include "res://shaders/animals.gdshaderinc"

uniform float width = 0.012;
uniform vec4 color : source_color = vec4(0.07, 0.04, 0.12, 1.0);

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	an_pose(v, n, UV, UV2, INSTANCE_CUSTOM, TIME);
	VERTEX = v + n * width;
	NORMAL = n;
}

void fragment() {
	ALBEDO = color.rgb;
}
