shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float scan_strength = 0.045;
uniform float vignette = 0.38;
uniform float grain = 0.035;
uniform float aberration = 0.0011;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float r = texture(screen_tex, uv + vec2(aberration, 0.0)).r;
	float g = texture(screen_tex, uv).g;
	float b = texture(screen_tex, uv - vec2(aberration, 0.0)).b;
	vec3 c = vec3(r, g, b);
	float scan = 1.0 - scan_strength * (0.5 + 0.5 * sin(FRAGCOORD.y * 3.14159));
	c *= scan;
	vec2 d = uv - 0.5;
	c *= 1.0 - vignette * dot(d, d) * 2.2;
	c += (hash(FRAGCOORD.xy + fract(TIME) * 100.0) - 0.5) * grain;
	COLOR = vec4(c, 1.0);
}
