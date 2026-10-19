shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix, shadows_disabled;
// Smoke puffs of the background (scripts/ambient.gd): camera-facing quads that rise, swell, lean with the wind and fade.
// INSTANCE_CUSTOM = (kind, variant + phase, lifetime s, rise m | start time). Kinds: 0 chimney, 1 big fire column,
// 2 explosion (one-shot from `clock`), 3 flak puff in the sky (one-shot).

uniform float clock = -1000.0;
uniform vec3 wind = vec3(1.0, 0.0, -0.15);

varying float v_age;
varying float v_kind;
varying float v_seed;

float h1(float p) {
	return fract(sin(p * 12.9898) * 43758.5453);
}

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	int k = int(cu.x + 0.5);
	float ph = fract(cu.y);
	float life = max(cu.z, 0.1);
	float age;
	float rise;
	if (k >= 2) {
		age = (clock - cu.w) / life;
		rise = k == 2 ? 9.0 : 1.5;
	} else {
		age = fract(TIME / life + ph);
		rise = cu.w;
	}
	float alive = step(0.0, age) * step(age, 1.0);
	float sc = length(MODEL_MATRIX[0].xyz);
	float seed = floor(TIME / life + ph) + ph * 17.0;
	vec3 jitter = vec3(h1(seed) - 0.5, 0.0, h1(seed + 3.1) - 0.5) * sc * 0.6;
	vec3 center = MODEL_MATRIX[3].xyz + jitter + vec3(0.0, rise * sqrt(max(age, 0.0)), 0.0) + wind * age * age * rise * 0.35;
	if (k >= 2) {
		center += vec3(h1(ph * 31.0) - 0.5, h1(ph * 17.0) * 0.6, 0.0) * sc * 1.5 * sqrt(max(age, 0.0));
	}
	float grow = k >= 2 ? mix(0.5, 1.8, sqrt(max(age, 0.0))) : mix(0.35, 1.7, age);
	float size = sc * grow * alive;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * size, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * size, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0),
		vec4(center, 1.0));
	v_age = age;
	v_kind = float(k);
	v_seed = ph;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float wob = 0.12 * sin(atan(p.y, p.x) * 5.0 + v_seed * 20.0 + v_age * 3.0);
	float d = length(p) + wob;
	float a = 1.0 - smoothstep(0.55, 1.0, d);
	float fade = smoothstep(0.0, 0.1, v_age) * (1.0 - smoothstep(0.5, 1.0, v_age));
	vec3 light_c;
	vec3 dark_c;
	float opacity;
	if (v_kind < 0.5) {
		light_c = vec3(0.86, 0.8, 0.84); dark_c = vec3(0.55, 0.5, 0.6); opacity = 0.55;
	} else if (v_kind < 1.5) {
		light_c = vec3(0.42, 0.34, 0.38); dark_c = vec3(0.13, 0.1, 0.14); opacity = 0.8;
	} else if (v_kind < 2.5) {
		light_c = mix(vec3(1.0, 0.55, 0.2), vec3(0.4, 0.33, 0.36), smoothstep(0.0, 0.25, v_age));
		dark_c = vec3(0.12, 0.09, 0.12); opacity = 0.85;
		fade = smoothstep(0.0, 0.03, v_age) * (1.0 - smoothstep(0.45, 1.0, v_age));
	} else {
		light_c = vec3(0.25, 0.22, 0.26); dark_c = vec3(0.05, 0.04, 0.06); opacity = 0.9;
		fade = smoothstep(0.0, 0.03, v_age) * (1.0 - smoothstep(0.4, 1.0, v_age));
	}
	// lit from the low dusk sun at the top-left
	float shade = clamp(0.55 - p.y * 0.45 - p.x * 0.15, 0.0, 1.0);
	ALBEDO = mix(dark_c, light_c, shade);
	ALPHA = a * fade * opacity;
}
