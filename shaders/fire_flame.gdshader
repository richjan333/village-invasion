shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_premul_alpha, shadows_disabled;
#include "res://shaders/wind.gdshaderinc"
// Flames, rising embers and the soft halo of one fire (scripts/fires.gd), one MultiMesh, one draw call.
// INSTANCE_CUSTOM = (kind, phase, width / ember rise, height / ember life). kind 0: flame card (upright billboard, foot at the node + offset),
// 1: ember (additive speck that rises and drifts along +X with the gust), 2: halo (round warm glow behind the flames; custom.zw unused).
// Instance scale = card size; the instance translation is the card's foot.

uniform float fade = 1.0;
uniform float flicker = 1.0;       // script-driven, 0.8..1.2
uniform vec3 core_col : source_color = vec3(1.0, 0.92, 0.55);
uniform vec3 mid_col : source_color = vec3(1.0, 0.52, 0.10);
uniform vec3 edge_col : source_color = vec3(0.85, 0.16, 0.04);

varying float v_kind;
varying float v_ph;
varying float v_a;
varying vec3 v_col;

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
	v_kind = cu.x;
	v_ph = cu.y * 6.2831;
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 sx = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 fwd = INV_VIEW_MATRIX[2].xyz;
	vec3 center = foot;
	vec2 size = sx.xy;
	v_a = fade;
	v_col = vec3(1.0);
	if (cu.x < 0.5) {
		// flame card: upright, breathing in height and swaying at the tip
		float br = 0.88 + 0.12 * sin(TIME * 7.0 + v_ph) * sin(TIME * 3.1 + v_ph * 2.0);
		size.y *= br * flicker;
		size.x *= 0.95 + 0.1 * sin(TIME * 5.3 + v_ph);
		up = vec3(0.0, 1.0, 0.0);
		center += vec3(0.0, size.y * 0.5, 0.0);
	} else if (cu.x < 1.5) {
		float age = fract(TIME / cu.w + cu.y);
		float id = floor(TIME / cu.w + cu.y) * 3.7 + cu.y * 91.0;
		float g = wind_gust(foot, TIME);
		float t = age;
		center = foot + vec3((h1(id) - 0.5) * 0.9, 0.2, (h1(id + 1.3) - 0.5) * 0.5);
		center.y += cu.z * (1.0 - pow(1.0 - t, 1.6));
		center.x += cu.z * 0.55 * t * t * (0.4 + 1.3 * g) + sin(TIME * 2.3 + id) * 0.5 * t;
		size *= (1.0 - 0.7 * t);
		float blink = 0.6 + 0.4 * sin(TIME * 17.0 + id * 5.0);
		v_a = fade * smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.55, 1.0, age)) * blink;
		v_col = mix(vec3(1.0, 0.85, 0.35), vec3(0.9, 0.18, 0.04), smoothstep(0.1, 0.8, age));
	} else {
		float pulse = flicker * (0.9 + 0.1 * sin(TIME * 4.0 + v_ph));
		size *= pulse;
		v_a = fade * pulse;
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(right * size.x, 0.0),
		vec4(up * size.y, 0.0),
		vec4(fwd, 0.0),
		vec4(center, 1.0));
}

void fragment() {
	vec2 uv = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);      // x -1..1, y 0 (foot) .. 1 (tip)
	if (v_kind < 0.5) {
		float y = uv.y;
		float t = TIME;
		float warp = (vnoise(vec2(y * 3.0 - t * 2.6, v_ph)) - 0.5) * 0.9 * y;
		warp += sin(t * 3.0 + v_ph + y * 4.0) * 0.12 * y;
		float x = uv.x + warp;
		float halfw = (1.0 - pow(y, 1.35)) * 0.85;
		float body = smoothstep(halfw, halfw * 0.35, abs(x));
		float tip = smoothstep(1.0, 0.55, y);
		float n = vnoise(vec2(x * 2.6 + v_ph, y * 3.4 - t * 3.4));
		float m = body * tip * (0.55 + 0.9 * n);
		m = clamp(m * 1.25, 0.0, 1.0);
		float heat = clamp((1.0 - abs(x) / max(halfw, 0.05)) * (1.0 - y * 0.75) * (0.6 + 0.6 * n), 0.0, 1.0);
		vec3 col = heat > 0.55 ? mix(mid_col, core_col, (heat - 0.55) / 0.45) : mix(edge_col, mid_col, heat / 0.55);
		ALBEDO = col * m * v_a * 1.05;
		ALPHA = m * v_a * 0.78;
	} else if (v_kind < 1.5) {
		float d = length(uv * vec2(1.0, 1.0) - vec2(0.0, 0.5)) * 2.0;
		float s = smoothstep(1.0, 0.2, d);
		ALBEDO = v_col * s * v_a * 1.4;
		ALPHA = 0.002;
	} else {
		float d = length(vec2(uv.x, uv.y - 0.5) * 2.0);
		float s = smoothstep(1.0, 0.0, d);
		s *= s;
		ALBEDO = vec3(1.0, 0.5, 0.16) * s * v_a * 0.32;
		ALPHA = 0.002;
	}
}
