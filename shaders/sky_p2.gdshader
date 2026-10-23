shader_type sky;
// Part 2: dusk, low red sunset, moonlit night and the narrow pre-dawn horizon.

uniform vec3 top_color : source_color = vec3(0.16, 0.10, 0.42);
uniform vec3 mid_color : source_color = vec3(0.88, 0.30, 0.34);
uniform vec3 horizon_color : source_color = vec3(1.0, 0.55, 0.12);
uniform vec3 ground_color : source_color = vec3(0.28, 0.14, 0.22);
uniform vec3 glow_color : source_color = vec3(1.0, 0.82, 0.48);
uniform vec3 sun_direction = vec3(0.30, 0.2, -1.0);
uniform float cloud_amount = 0.62;

uniform float sun_amount = 1.0;
uniform vec3 sun_disc_color : source_color = vec3(1.0, 0.96, 0.78);
uniform float night_amount = 0.0;
uniform vec3 moon_direction = vec3(-0.38, 0.53, -0.76);
uniform float star_amount = 0.0;
uniform float horizon_width = 0.22;
uniform float hill_amount = 0.0;
uniform vec3 hill_color : source_color = vec3(0.30, 0.24, 0.39);
#include "res://shaders/sky_clouds.gdshaderinc"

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
	vec3 col = mix(horizon_color, mid_color, smoothstep(0.0, horizon_width, h));
	col = mix(col, top_color, smoothstep(0.2, 0.7, h));
	col = mix(col, ground_color, smoothstep(0.0, -0.12, h));
	vec3 sd = normalize(sun_direction);
	float s = max(dot(d, sd), 0.0);
	col += sun_amount * glow_color * (pow(s, 120.0) * 1.0 + pow(s, 14.0) * 0.35 + pow(s, 2.5) * 0.08);
	col = mix(col, sun_disc_color, sun_amount * smoothstep(0.9986, 0.9990, s));
	// Fixed direction-space star field; no textures, geometry or flicker.
	if (star_amount > 0.001 && h > 0.02) {
		vec2 star_uv = vec2(atan(d.z, d.x), asin(d.y)) * 190.0;
		vec2 cell = floor(star_uv);
		vec2 center = vec2(hash(cell + 13.0), hash(cell + 71.0)) * 0.6 + 0.2;
		float point = 1.0 - smoothstep(0.025, 0.12, length(fract(star_uv) - center));
		float stars = step(0.986, hash(cell)) * point * smoothstep(0.02, 0.22, h);
		col += vec3(0.66, 0.77, 1.0) * stars * star_amount * 0.8;
	}
	float moon = max(dot(d, normalize(moon_direction)), 0.0);
	col += vec3(0.35, 0.48, 0.76) * pow(moon, 90.0) * night_amount * 0.15;
	col = mix(col, vec3(0.79, 0.86, 1.0), smoothstep(0.99960, 0.99972, moon) * night_amount);
	if (h > 0.005) {
		vec2 uv = d.xz / (h + 0.16);
		uv = uv * vec2(0.55, 1.35) + vec2(TIME * 0.006, 0.0);
		float c = fbm(uv * 1.7);
		float cover = smoothstep(1.0 - cloud_amount, 1.0 - cloud_amount + 0.28, c);
		vec3 cloud_dark = mix(ground_color * 1.25, mid_color * .68, smoothstep(0.05, 0.45, h));
		vec3 cloud_lit = mix(vec3(1.0, 0.62, 0.40), vec3(1.0, 0.86, 0.66), pow(s, 2.5));
		float lit = smoothstep(0.45, 0.85, c) * (1.0 - smoothstep(0.1, 0.5, h) * 0.55);
		vec3 ccol = mix(cloud_dark, cloud_lit, lit);
		vec3 night_cloud = mix(mid_color * 0.65, top_color * 1.3, smoothstep(0.05, 0.5, h));
		ccol = mix(ccol, night_cloud + vec3(0.06, 0.08, 0.12) * pow(moon, 8.0), night_amount);
		col = mix(col, ccol, cover * smoothstep(0.0, 0.07, h) * 0.85);
		// a lower, faster layer of ragged cloud in front (parallax), shaded like the main deck
		vec2 lo = sc_layer(d, sd, TIME, 0.10, vec2(0.8, 2.7), 0.011, cloud_amount * 0.62, 11.7, AT_CUBEMAP_PASS ? 3 : 5);
		vec3 lo_col = mix(cloud_dark * 0.85, cloud_lit * 0.92, lo.y * lo.y);
		lo_col = mix(lo_col, night_cloud * 0.8, night_amount);
		col = mix(col, lo_col, lo.x * smoothstep(0.0, 0.06, h) * 0.75);
		// alien flashes light the clouds from inside (scripts/sky_life.gd); stronger at dusk and night
		float fl = sc_flash(d) * smoothstep(0.0, 0.06, h) * (0.8 + 0.6 * night_amount);
		col += flash_color * fl * (0.15 + 1.4 * max(cover, lo.x));
	}
	// Distant field ridges live in direction space, so they have no draw calls
	// and remain behind all zone geometry during the camera turn.
	if (hill_amount > 0.001 && h > -0.07 && h < 0.05) {
		float azimuth = atan(d.z, d.x);
		float far_ridge = 0.026 + sin(azimuth * 5.0) * 0.012 + sin(azimuth * 13.0 + 0.8) * 0.006;
		float near_ridge = 0.009 + sin(azimuth * 7.0 + 1.4) * 0.009 + sin(azimuth * 19.0) * 0.003;
		float base_fade = smoothstep(-0.07, -0.01, h) * hill_amount;
		col = mix(col, mix(hill_color, horizon_color, 0.18), (1.0 - smoothstep(far_ridge - 0.001, far_ridge + 0.001, h)) * base_fade * 0.8);
		col = mix(col, hill_color, (1.0 - smoothstep(near_ridge - 0.001, near_ridge + 0.001, h)) * base_fade);
	}
	COLOR = col;
}
