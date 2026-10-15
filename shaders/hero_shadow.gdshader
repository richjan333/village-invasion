shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;

uniform float alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// Radial gradient: black at center, transparent at edges
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv * 2.0);  // 0 at center, 1 at edges (0.5 * 2.0)
	float fade = smoothstep(1.0, 0.0, dist);  // 1 at center, 0 at edges

	// Very dark shadow
	ALBEDO = vec3(0.0);
	ALPHA = fade * alpha * 0.45;  // ~45% opacity at center, fades to 0 at edges
}
