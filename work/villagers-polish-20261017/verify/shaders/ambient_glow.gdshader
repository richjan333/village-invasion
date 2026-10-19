shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Additive light of the background (scripts/ambient.gd). Mesh: quad x -0.5..0.5, y 0..1.
// INSTANCE_CUSTOM = (motion mode, kind + phase, speed, range | start time). Kinds:
// 0 searchlight sweeping the sky from its foot, 1 tractor beam hanging under a saucer (follows the saucer's motion),
// 2 explosion flash (one-shot from `clock`, start in .w), 3 fire glow, 4 patrol drone's search cone.

#include "res://shaders/ambient_motion.gdshaderinc"

uniform float clock = -1000.0;

varying float v_kind;
varying float v_age;
varying vec2 v_uv;
varying float v_ph;

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	int kind = int(floor(cu.y) + 0.5);
	float ph = fract(cu.y);
	vec3 v = VERTEX;
	vec3 v0 = VERTEX;
	v_age = 0.0;
	if (kind == 0) {
		float a = sin(TIME * cu.z + ph * 6.2831) * 0.55 + (ph - 0.5) * 0.6;
		VERTEX = am_rot_z(v, a);
	} else if (kind == 1 || kind == 4) {
		// hangs down from the craft and sweeps a little; shares the craft's motion (same custom data)
		v.y = -v.y;
		float a = sin(TIME * 0.5 + ph * 6.2831) * (kind == 1 ? 0.12 : 0.3);
		v = am_rot_z(v, a);
		vec3 off;
		float yaw;
		float s;
		// .x = motion mode + 32 * (craft scale * 4): the craft moves in its own (scaled) units
		float craft = floor(cu.x / 32.0) / 4.0;
		am_motion(int(mod(cu.x, 32.0) + 0.5), ph, cu.z, cu.w, TIME, off, yaw, s);
		vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
		VERTEX = v + off * craft / sc;
	} else {
		float age = kind == 2 ? (clock - cu.w) / 0.7 : 0.5;
		float alive = kind == 2 ? step(0.0, age) * step(age, 1.0) : 1.0;
		float sc = length(MODEL_MATRIX[0].xyz);
		float flick = kind == 3 ? 0.85 + 0.15 * sin(TIME * 11.0 + ph * 40.0) * sin(TIME * 7.3 + ph * 13.0) : 1.0;
		float size = sc * alive * flick * (kind == 2 ? mix(0.4, 1.4, sqrt(max(age, 0.0))) : 1.0);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
			vec4(INV_VIEW_MATRIX[0].xyz * size, 0.0),
			vec4(INV_VIEW_MATRIX[1].xyz * size, 0.0),
			vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0),
			vec4(MODEL_MATRIX[3].xyz, 1.0));
		VERTEX = vec3(v.x, v.y - 0.5, 0.0);
		v_age = age;
	}
	v_kind = float(kind);
	v_uv = vec2(v0.x + 0.5, v0.y);
	v_ph = ph;
}

void fragment() {
	int kind = int(v_kind + 0.5);
	vec3 c = vec3(0.0);
	float depth = -VERTEX.z;
	float far_fade = mix(1.0, 0.45, smoothstep(30.0, 140.0, depth));
	if (kind == 0 || kind == 1 || kind == 4) {
		float y = v_uv.y;
		float w = kind == 0 ? mix(0.18, 0.5, y) : mix(0.2, 0.5, y);
		float d = abs(v_uv.x - 0.5) / w;
		float a = (1.0 - smoothstep(0.3, 1.0, d));
		if (kind == 0) {
			a *= (1.0 - y) * smoothstep(0.0, 0.05, y);
			c = vec3(0.75, 0.8, 1.0) * a * 0.22;
		} else if (kind == 1) {
			float dust = 0.8 + 0.2 * sin(TIME * 3.0 - y * 20.0 + v_uv.x * 6.0);
			a *= (1.0 - y * 0.55) * dust;
			c = vec3(0.45, 1.0, 0.75) * a * 0.32;
		} else {
			a *= (1.0 - y * 0.8);
			c = vec3(1.0, 0.45, 0.85) * a * 0.3;
		}
	} else {
		float d = length(v_uv * 2.0 - vec2(1.0, 1.0)) ;
		float a = 1.0 - smoothstep(0.0, 1.0, d);
		if (kind == 2) {
			float f = 1.0 - smoothstep(0.0, 1.0, v_age);
			c = mix(vec3(1.0, 0.45, 0.12), vec3(1.0, 0.95, 0.7), a * f) * a * a * f * 2.2;
		} else {
			float h = v_uv.y;
			float w = mix(0.42, 0.04, h) * (0.8 + 0.2 * sin(TIME * 13.0 + h * 9.0 + v_ph * 30.0));
			float dx = abs(v_uv.x - 0.5 + 0.06 * sin(TIME * 7.0 + h * 6.0 + v_ph * 11.0) * h);
			float flame = (1.0 - smoothstep(w * 0.45, w, dx)) * (1.0 - smoothstep(0.55, 1.0, h));
			c = mix(vec3(1.0, 0.8, 0.35), vec3(1.0, 0.28, 0.05), h) * flame * 1.3 + vec3(1.0, 0.35, 0.1) * a * a * 0.35;
		}
	}
	ALBEDO = c * far_fade;
}
