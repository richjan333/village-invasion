// Shared by the part-1 and part-2 skies (shaders/visual/sky.gdshader, shaders/sky_p2.gdshader):
// layered clouds that drift right with the breeze (shaders/wind.gdshaderinc) and alien flashes that light them
// from inside. The flash is driven by scripts/sky_life.gd: `flash` 0..1 is its brightness this frame,
// `flash_dir` the direction it comes from (world space, unit vector), so the scene light can pulse with it.

uniform float flash = 0.0;
uniform vec3 flash_dir = vec3(0.3, 0.12, -1.0);
uniform vec3 flash_color : source_color = vec3(0.62, 0.42, 1.0);

float sc_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float sc_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(sc_hash(i), sc_hash(i + vec2(1, 0)), f.x), mix(sc_hash(i + vec2(0, 1)), sc_hash(i + vec2(1, 1)), f.x), f.y);
}

float sc_fbm(vec2 p, int oct) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		if (i >= oct) break;
		v += a * sc_noise(p);
		p = p * 2.03 + vec2(7.3, 1.7);
		a *= 0.5;
	}
	return v;
}

// Cloud cover (0..1) of one layer at sky-plane position `uv`; `amount` 0 clear .. 1 overcast.
float sc_cover(vec2 uv, float amount, int oct) {
	float c = sc_fbm(uv, oct);
	return smoothstep(1.0 - amount, 1.0 - amount + 0.26, c);
}

// One drifting layer seen along `d`: x = cover, y = 0 (shadowed side) .. 1 (side facing the sun).
// `height` spreads the layer on the sky plane (bigger = lower, flatter clouds), `speed` in plane units / s.
vec2 sc_layer(vec3 d, vec3 sun, float t, float height, vec2 stretch, float speed, float amount, float seed, int oct) {
	float h = max(d.y, 0.0);
	vec2 uv = d.xz / (h + height) * stretch + vec2(seed - t * speed, seed * 0.37 + sin(t * speed * 0.7) * 0.6);
	amount += 0.14 * (1.0 - smoothstep(0.02, 0.2, h));     // the low sky over the skyline is the part people see
	float cov = sc_cover(uv, amount, oct);
	// self-shadow: thicker towards the sun means this side is in the cloud's own shade
	vec2 toward = normalize(sun.xz + vec2(1e-4)) * 0.18;
	float behind = sc_cover(uv + toward, amount, max(oct - 2, 1));
	float lit = clamp(0.42 + (cov - behind) * 2.4 - (cov - 0.5) * 0.5, 0.0, 1.0);   // dense cores darker
	return vec2(cov, lit);
}

// How strongly the current flash lights a point of the sky in direction `d` (0..1, before the cover).
float sc_flash(vec3 d) {
	if (flash <= 0.001) return 0.0;
	float a = max(dot(d, normalize(flash_dir)), 0.0);
	return flash * (pow(a, 18.0) * 1.4 + pow(a, 4.0) * 0.35);
}
