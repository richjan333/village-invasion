shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// A distant silhouette layer (hills or a housing estate with a TV tower) drawn on a huge quad far behind the scene.
// Fixed in the world, so it slides slower than the near things when the camera moves: parallax with aerial perspective.

uniform int kind = 0;                 // 0 hills, 1 housing estate
uniform vec4 color : source_color = vec4(0.4, 0.25, 0.4, 1.0);
uniform vec3 haze : source_color = vec3(1.0, 0.62, 0.45);
uniform float haze_amount = 0.4;
uniform float max_height = 40.0;      // world metres above the base of the quad
uniform float seed = 0.0;
uniform vec2 tower = vec2(-1000.0, 0.0);   // x of a TV tower (and its height), x < -900 = none
uniform vec3 window_color : source_color = vec3(1.0, 0.82, 0.45);

varying vec2 wp;

float hash(float p) {
	return fract(sin(p * 12.9898 + seed) * 43758.5453);
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(i), hash(i + 1.0), f);
}

void vertex() {
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0);
	wp = w.xy;
}

void fragment() {
	float x = wp.x;
	float y = wp.y;
	float top = 0.0;
	vec3 base = color.rgb;
	float emit = 0.0;
	if (kind == 0) {
		top = max_height * (0.35 + 0.65 * (0.55 * noise1(x * 0.011) + 0.3 * noise1(x * 0.035 + 11.0) + 0.15 * noise1(x * 0.09 + 3.0)));
		top = max(top - 0.0, 0.0);
	} else {
		float cell = floor(x / 9.0);
		float hh = hash(cell);
		float w = 0.78 + 0.2 * hash(cell + 40.0);
		float inside = step(fract(x / 9.0), w);
		top = inside * max_height * (0.28 + 0.72 * hh * hh);
		// stairwell towers and chimneys on some blocks
		top += inside * step(0.85, hash(cell + 7.0)) * 4.0 * step(fract(x / 9.0), 0.2);
		float tx = x - tower.x;
		if (tower.x > -900.0) {
			float stem = step(abs(tx), 0.7) * tower.y;
			float pod1 = step(length(vec2(tx, y - tower.y * 0.68)), 5.5) * tower.y;
			float pod2 = step(length(vec2(tx, y - tower.y * 0.84)), 3.6) * tower.y;
			float spike = step(abs(tx), 0.18) * (tower.y + 14.0);
			top = max(top, max(max(stem, pod1), max(pod2, spike)));
		}
		// lit windows
		vec2 g = vec2(x / 2.1, y / 3.0);
		float lit = step(0.62, hash(floor(g.x) * 7.0 + floor(g.y) * 131.0 + cell));
		float inwin = step(0.3, fract(g.x)) * step(fract(g.x), 0.7) * step(0.3, fract(g.y)) * step(fract(g.y), 0.7);
		emit = lit * inwin * step(y, top - 2.0) * step(3.0, y);
	}
	float edge = fwidth(y) * 1.2;
	float a = smoothstep(top + edge, top - edge, y);
	vec3 c = mix(base, haze, haze_amount);
	c += window_color * emit * 0.8;
	ALBEDO = c;
	ALPHA = a * color.a;
}
