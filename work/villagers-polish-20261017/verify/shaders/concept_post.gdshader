shader_type canvas_item;
// Screen-space finishing for the style study: 1 = pixel art (chunky pixels, limited palette, dither),
// 2 = painterly (Kuwahara filter, brush-like flat regions).
uniform int mode = 1;
uniform float pixel = 5.0;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;

float bayer(vec2 p) {
	vec2 q = mod(floor(p), 4.0);
	float v[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return v[int(q.y) * 4 + int(q.x)] / 16.0;
}

void fragment() {
	vec2 size = vec2(textureSize(screen_tex, 0));
	if (mode == 1) {
		vec2 cell = floor(FRAGCOORD.xy / pixel);
		vec2 uv = (cell + 0.5) * pixel / size;
		vec3 c = textureLod(screen_tex, uv, 0.0).rgb;
		float d = (bayer(cell) - 0.5) * 0.12;
		c = floor((c + d) * 7.0 + 0.5) / 7.0;
		COLOR = vec4(c, 1.0);
	} else {
		vec2 px = 1.0 / size;
		const int R = 5;
		vec3 m[4]; vec3 s[4];
		for (int k = 0; k < 4; k++) { m[k] = vec3(0.0); s[k] = vec3(0.0); }
		for (int j = -R; j <= R; j++) {
			for (int i = -R; i <= R; i++) {
				vec3 c = textureLod(screen_tex, SCREEN_UV + vec2(float(i), float(j)) * px, 0.0).rgb;
				int q = (i <= 0 ? 0 : 1) + (j <= 0 ? 0 : 2);
				m[q] += c; s[q] += c * c;
			}
		}
		float n = float((R + 1) * (R + 1));
		float best = 1e9; vec3 col = vec3(0.0);
		for (int k = 0; k < 4; k++) {
			vec3 mean = m[k] / n;
			vec3 var3 = abs(s[k] / n - mean * mean);
			float v = var3.r + var3.g + var3.b;
			if (v < best) { best = v; col = mean; }
		}
		// slight canvas grain
		float g = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
		COLOR = vec4(col * 1.04 + g * 0.015, 1.0);
	}
}
