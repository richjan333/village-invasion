shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix, shadows_disabled;
#include "res://shaders/wind.gdshaderinc"
// Smoke column of one fire (scripts/fires.gd): camera-facing soft puffs that rise, swell and grey out with height.
// Pure function of TIME (no simulation): puff k of N has the phase INSTANCE_CUSTOM.x, so the column is always fully formed.
// The node stands at the fire's foot; the column leans along +X with the SAME gust as the plants (wind_gust).
// INSTANCE_CUSTOM = (phase, size factor, jitter seed, unused). Instance scale = base puff size.

uniform float life = 9.0;          // seconds from foot to fade-out
uniform float rise = 13.0;         // metres the puff climbs
uniform float lean = 0.55;         // sideways travel as a fraction of the rise at a calm 0.55 gust
uniform float growth = 3.4;        // final size / initial size
uniform float opacity = 0.62;
uniform float fade = 1.0;
uniform float tone = 1.0;          // 1 daylight, < 1 where the scene is dark (the smoke is unshaded)          // 0..1: eased on/off by the script
uniform vec3 foot_col : source_color = vec3(0.62, 0.30, 0.12);    // lit warm from the fire below
uniform vec3 low_col : source_color = vec3(0.20, 0.18, 0.19);
uniform vec3 high_col : source_color = vec3(0.46, 0.44, 0.46);

varying float v_a;
varying vec3 v_col;
varying float v_seed;

float h1(float p) {
	return fract(sin(p * 12.9898) * 43758.5453);
}

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float cyc = TIME / life + cu.x;
	float age = fract(cyc);
	float id = floor(cyc) * 7.31 + cu.z * 53.0;
	vec3 base = MODEL_MATRIX[3].xyz;
	float g = wind_gust(base + vec3(0.0, rise * age, 0.0), TIME - age * life * 0.5);
	float h = rise * pow(age, 0.82);
	float dx = lean * rise * pow(age, 1.55) * (0.25 + 1.25 * g);
	float wob = sin(TIME * 0.7 + cu.z * 31.0 + age * 5.0) * 0.5 * age;
	vec3 jit = vec3(h1(id) - 0.5, 0.0, (h1(id + 3.1) - 0.5) * 0.5) * (0.5 + 1.2 * age);
	vec3 center = base + vec3(dx + wob, h, 0.0) + jit;
	float sc = length(MODEL_MATRIX[0].xyz) * cu.y;
	float size = sc * mix(1.0, growth, pow(age, 0.7));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * size, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * size, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0),
		vec4(center, 1.0));
	float env = smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.5, 1.0, age));
	v_a = opacity * env * fade;
	float warm = (1.0 - smoothstep(0.0, 0.32, age));
	vec3 grey = mix(low_col, high_col, smoothstep(0.1, 0.9, age));
	v_col = mix(grey * tone, foot_col * mix(1.0, tone, 0.5), warm * 0.85);
	v_seed = h1(id + 9.7) * 6.2831;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a = atan(p.y, p.x);
	float lump = 1.0 + 0.18 * sin(a * 3.0 + v_seed) + 0.1 * sin(a * 5.0 - v_seed * 1.7);
	float d = length(p) / lump;
	float soft = smoothstep(1.0, 0.0, d);
	ALBEDO = v_col;
	ALPHA = v_a * soft * soft;
}
