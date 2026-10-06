shader_type spatial;
render_mode unshaded, cull_front;

uniform float width = 0.028;
uniform vec4 color : source_color = vec4(0.07, 0.04, 0.12, 1.0);

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = color.rgb;
}
