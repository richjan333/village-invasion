shader_type spatial;
render_mode unshaded, depth_test_disabled, blend_mix, cull_back;
// A faint see-through tint drawn over the hero while he hides behind a barricade, so you can still find him.

uniform vec4 color : source_color = vec4(0.45, 1.0, 0.85, 0.32);

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
