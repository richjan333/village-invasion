shader_type spatial;
// Additive light shaft: a soft cone that widens and fades towards the bottom of the quad.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float strength = 0.55;

void fragment() {
	float w = mix(0.14, 0.5, UV.y);
	float d = abs(UV.x - 0.5) / w;
	float a = (1.0 - smoothstep(0.35, 1.0, d)) * (1.0 - UV.y * 0.75);
	float dust = 0.85 + 0.15 * sin(TIME * 1.7 + UV.y * 9.0 + UV.x * 5.0);
	ALBEDO = color.rgb * a * strength * dust;
}
