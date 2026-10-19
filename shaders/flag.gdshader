shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Cloth that waves in the wind: the edge at the pole (UV.x = 0) stays put, the free end flutters.

uniform vec4 tint : source_color = vec4(0.72, 0.12, 0.1, 1.0);
uniform vec4 shade : source_color = vec4(0.35, 0.04, 0.05, 1.0);
uniform float wind = 0.6;
uniform float length_m = 1.6;

varying float fold;

void vertex() {
	float k = UV.x;
	float phase = TIME * (3.0 + wind * 4.0) - k * 6.0 + UV.y * 1.5;
	fold = sin(phase);
	VERTEX.z += fold * k * 0.22 * (0.4 + wind);
	VERTEX.y += cos(phase * 0.7) * k * 0.05;
	VERTEX.x -= abs(fold) * k * 0.05 * length_m;
}

void fragment() {
	ALBEDO = mix(tint.rgb, shade.rgb, fold * 0.5 + 0.5) * (0.65 + 0.35 * UV.y);
}
