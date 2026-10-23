shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix, shadows_disabled;
// Low smoke that drifts across the scene (scripts/fires.gd): wide, thin bands at mid depth, rolling slowly along +X and
// looping inside their patch. They catch light: up to 6 lights near the hero (fires, street lamps) are passed in
// `lt_pos` (xyz, energy) / `lt_col` and tint and thicken the haze around them, so lamps and fires read through it.
// INSTANCE_CUSTOM = (phase, speed (patches/s), travel (m), seed). Instance transform = band centre and size (x length, y height).

uniform vec4 lt_pos[6];
uniform vec4 lt_col[6];
uniform float fade = 1.0;
uniform float opacity = 0.3;
uniform vec3 base_col : source_color = vec3(0.50, 0.44, 0.42);

varying vec3 v_wp;
varying float v_env;
varying float v_seed;

float h1(float p) {
	return fract(sin(p * 12.9898) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = h1(i.x * 1.7 + i.y * 57.3);
	float b = h1((i.x + 1.0) * 1.7 + i.y * 57.3);
	float c = h1(i.x * 1.7 + (i.y + 1.0) * 57.3);
	float d = h1((i.x + 1.0) * 1.7 + (i.y + 1.0) * 57.3);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float u = fract(TIME * cu.y + cu.x);
	float lx = max(length(MODEL_MATRIX[0].xyz), 0.001);
	VERTEX.x += (u - 0.5) * cu.z / lx;
	v_env = smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.7, 1.0, u));
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_seed = cu.w;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float ell = smoothstep(1.0, 0.0, length(p * vec2(0.9, 1.0)));
	float n = vnoise(vec2(v_wp.x * 0.22 - TIME * 0.35, v_wp.y * 1.1 + v_seed * 9.0));
	n = 0.5 * n + 0.5 * vnoise(vec2(v_wp.x * 0.6 - TIME * 0.5, v_wp.y * 2.3 + v_seed * 4.0));
	float a = ell * ell * (0.15 + 1.1 * n) * v_env;
	vec3 col = base_col;
	float glow = 0.0;
	for (int i = 0; i < 6; i++) {
		vec3 d = v_wp - lt_pos[i].xyz;
		float k = lt_pos[i].w / (1.0 + dot(d, d) * 0.045);
		col += lt_col[i].rgb * k * 0.9;
		glow += k;
	}
	a *= opacity * (1.0 + 0.9 * clamp(glow, 0.0, 1.0)) * fade;
	ALBEDO = clamp(col, 0.0, 1.4);
	ALPHA = clamp(a, 0.0, 0.8);
}
