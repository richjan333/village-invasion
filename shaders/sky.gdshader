shader_type sky;
// Dusk sky: warm horizon, magenta middle, indigo top, a low sun with a glow and long streaky clouds lit from below.

uniform vec3 top_color : source_color = vec3(0.13, 0.10, 0.34);
uniform vec3 mid_color : source_color = vec3(0.74, 0.30, 0.50);
uniform vec3 horizon_color : source_color = vec3(1.0, 0.60, 0.28);
uniform vec3 ground_color : source_color = vec3(0.28, 0.14, 0.22);
uniform vec3 glow_color : source_color = vec3(1.0, 0.82, 0.48);
uniform vec3 sun_direction = vec3(0.30, 0.085, -1.0);
uniform float cloud_amount = 0.62;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(7.3, 1.7);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 col = mix(horizon_color, mid_color, smoothstep(0.0, 0.2, h));
	col = mix(col, top_color, smoothstep(0.16, 0.8, h));
	col = mix(col, ground_color, smoothstep(0.0, -0.12, h));
	vec3 sd = normalize(sun_direction);
	float s = max(dot(d, sd), 0.0);
	col += glow_color * (pow(s, 90.0) * 0.8 + pow(s, 9.0) * 0.28 + pow(s, 2.0) * 0.06);
	col = mix(col, vec3(1.0, 0.96, 0.78), smoothstep(0.99935, 0.99965, s));
	if (h > 0.005) {
		vec2 uv = d.xz / (h + 0.16);
		uv = uv * vec2(0.55, 1.35) + vec2(TIME * 0.006, 0.0);
		float c = fbm(uv * 1.7);
		float cover = smoothstep(1.0 - cloud_amount, 1.0 - cloud_amount + 0.28, c);
		vec3 cloud_dark = mix(vec3(0.55, 0.22, 0.42), vec3(0.34, 0.2, 0.46), smoothstep(0.05, 0.45, h));
		vec3 cloud_lit = mix(vec3(1.0, 0.62, 0.40), vec3(1.0, 0.86, 0.66), pow(s, 2.5));
		float lit = smoothstep(0.45, 0.85, c) * (1.0 - smoothstep(0.1, 0.5, h) * 0.55);
		vec3 ccol = mix(cloud_dark, cloud_lit, lit);
		col = mix(col, ccol, cover * smoothstep(0.0, 0.07, h) * 0.85);
	}
	COLOR = col;
}
