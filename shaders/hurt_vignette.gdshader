shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// Create a radial vignette from edges (red) to center (transparent)
	vec2 center = vec2(0.5, 0.5);
	vec2 pos = UV - center;
	float dist = length(pos);

	// Vignette gradient: fade from center (0) to edges (1)
	// smoothstep creates smooth transition from inner (0.2) to outer (0.8) radius
	float vignette = smoothstep(0.2, 0.85, dist);

	// Bright red with vignette alpha modulated by intensity
	// At intensity 0.6 and vignette 1.0 at edges: alpha = 0.6 (visible)
	COLOR = vec4(1.0, 0.3, 0.3, vignette * intensity);
}
