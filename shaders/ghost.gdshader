shader_type spatial;
render_mode unshaded, depth_test_disabled, blend_mix, cull_back;
// A see-through rim-lit silhouette drawn over the hero while he hides behind a barricade: a faint fill and a bright edge, so he is easy to find
// crouched behind the pile.

uniform vec4 color : source_color = vec4(0.45, 1.0, 0.85, 0.3);
uniform float rim_power = 2.2;

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	ALBEDO = mix(color.rgb, vec3(0.85, 1.0, 0.95), rim);
	ALPHA = clamp(color.a + rim * 0.55, 0.0, 0.9);
}
