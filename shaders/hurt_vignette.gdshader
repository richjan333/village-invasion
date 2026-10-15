shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// Create a radial vignette from edges (red) to center (transparent)
	vec2 center = vec2(0.5, 0.5);
	vec2 pos = UV - center;
	float dist = length(pos);
	// Vignette curve: subtle at edges, stronger falloff toward center
	// Using a smoother curve that starts almost invisible and ramps up at the edges
	float vignette = smoothstep(0.3, 1.0, dist);

	// Red color with vignette alpha modulated by intensity
	// Use a darker red to avoid overwhelming the HUD
	COLOR = vec4(1.0, 0.25, 0.25, vignette * intensity * 0.7);
}
