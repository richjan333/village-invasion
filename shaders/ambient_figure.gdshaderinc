// Little people, dogs and hens of the background (scripts/ambient.gd), animated per body part on the GPU.
// Mesh: forward +X, right +Z. UV.x = part (0 body, 1 left arm/wing, 2 right arm/wing, 3 + 4 legs, 5 tail, 6 head),
// UV.y = pivot x, UV2 = pivot (y, z). INSTANCE_CUSTOM = (mode, variant + phase, speed, range).
// Figure modes on top of the motion modes: 10 wave, 11 panic in place, 12 peek from a window (ducks, clipped at the sill),
// 13 fiddle with the TV aerial, 14 hang washing, 15 binoculars, 16 peck, 17 queue; part 2 balconies (mech_life.gd):
// 18 smoke over the railing, 19 beat a rug, 20 water the pots.

#include "res://shaders/ambient_motion.gdshaderinc"

varying float v_local_y;
varying float v_clip;

vec3 am_part_rotate(vec3 v, vec3 piv, float ax, float az, float ay) {
	vec3 p = v - piv;
	p = am_rot_x(p, ax);
	p = am_rot_z(p, az);
	p = am_rot_y(p, ay);
	return p + piv;
}

void am_figure(inout vec3 vtx, inout vec3 nrm, vec2 uv, vec2 uv2, vec4 cu, float time, out float local_y, out float clip) {
	int m = int(cu.x + 0.5);
	float ph = fract(cu.y);
	vec3 off;
	float yaw;
	float s;
	am_motion(m, ph, cu.z, cu.w, time, off, yaw, s);
	bool moving = (m == 1 || m == 3 || m == 9);
	float gait = moving ? (2.4 * cu.z + 3.0) : 1.6;
	float t = time * gait + ph * 6.2831;
	int part = int(uv.x + 0.5);
	vec3 piv = vec3(uv.y, uv2.x, uv2.y);
	float ax = 0.0;   // sideways raise (about X)
	float az = 0.0;   // forward / back swing (about Z)
	float ay = 0.0;
	float side = piv.z < 0.0 ? -1.0 : 1.0;
	float body_lean = 0.0;
	float bob = 0.0;
	float twist = 0.0;
	if (m == 5) {
		// birds: flap, then glide for a moment
		float f = sin(time * 12.0 + ph * 40.0) * (0.25 + 0.75 * step(0.35, fract(time * 0.23 + ph * 3.0)));
		if (part == 1) ax = 0.75 * f;
		if (part == 2) ax = -0.75 * f;
	} else if (moving) {
		float sw = sin(t);
		if (part == 1) az = -0.8 * sw;
		if (part == 2) az = 0.8 * sw;
		if (part == 3) az = 0.85 * sw;
		if (part == 4) az = -0.85 * sw;
		if (part == 5) ay = sin(t * 2.0) * 0.6;
		bob = abs(sw) * 0.07;
		body_lean = -0.14;
		if (m == 9) {
			// panic: arms flung up (hens flap their wings)
			if (part == 1) { ax = 2.5 + 0.4 * sin(t * 2.0); az = 0.0; }
			if (part == 2) { ax = -2.5 - 0.4 * sin(t * 2.0); az = 0.0; }
		}
	} else if (m == 10) {
		if (part == 2) ax = -2.55 - 0.35 * sin(time * 7.0 + ph * 6.2831);
		if (part == 1) az = 0.1;
		twist = sin(time * 1.3 + ph * 4.0) * 0.12;
	} else if (m == 11) {
		float w = sin(time * 9.0 + ph * 6.2831);
		if (part == 1) ax = 2.6 + 0.35 * w;
		if (part == 2) ax = -2.6 + 0.35 * w;
		bob = abs(sin(time * 4.5 + ph * 6.2831)) * 0.18;
	} else if (m == 12) {
		// leans out, ducks back in now and then (only the part above the sill is drawn)
		float cyc = mod(time * 0.16 + ph * 7.0, 1.0);
		float duck = smoothstep(0.55, 0.62, cyc) * (1.0 - smoothstep(0.86, 0.93, cyc));
		off.y += -0.95 - duck * 1.15;
		if (fract(cu.y * 3.7) > 0.5 && part == 2) ax = -2.4 - 0.4 * sin(time * 6.0 + ph * 6.2831);
		twist = sin(time * 0.7 + ph * 5.0) * 0.4;
	} else if (m == 13) {
		float w = sin(time * 1.1 + ph * 6.2831);
		if (part == 1 || part == 2) az = 1.75 + 0.25 * w;
		if (part == 1) ax = 0.25;
		if (part == 2) ax = -0.25;
		twist = 0.35 * w;
	} else if (m == 14) {
		float w = sin(time * 1.4 + ph * 6.2831);
		if (part == 1) az = 2.5 + 0.25 * w;
		if (part == 2) az = 2.5 - 0.25 * w;
		bob = max(w, 0.0) * 0.05;
	} else if (m == 15) {
		if (part == 1 || part == 2) az = 2.35;
		if (part == 1) ax = 0.35;
		if (part == 2) ax = -0.35;
		twist = sin(time * 0.35 + ph * 6.2831) * 0.6;
	} else if (m == 16) {
		float pk = max(sin(time * 3.2 + ph * 6.2831), 0.0);
		if (part == 6) az = -1.1 * pk * pk;
		twist = sin(time * 0.4 + ph * 9.0) * 0.8;
	} else if (m == 17) {
		if (part == 1) az = -0.15 + 0.05 * sin(time * 0.8 + ph * 6.0);
		if (part == 2) az = -0.15 + 0.05 * sin(time * 0.7 + ph * 7.0);
		twist = sin(time * 0.3 + ph * 6.2831) * 0.25;
		bob = 0.015 * sin(time * 1.1 + ph * 6.0);
	} else if (m == 18) {
		// leans on a railing in profile with a cigarette in the near hand held out over it (shaders/mech_window.gdshader kind 6 draws the ember)
		if (part == 2) az = 0.85 + 0.05 * sin(time * 0.9 + ph * 20.0);
		if (part == 1) az = 0.25;
		body_lean = -0.1;
		twist = sin(time * 0.35 + ph * 6.0) * 0.12;
	} else if (m == 19) {
		// beats a rug over the railing for a while, then rests (the rug swings with the same envelope, mech_window.gdshader kind 4)
		float cyc = mod(time * 0.5 + ph * 7.0, 1.0);
		float beat = smoothstep(0.1, 0.2, cyc) * (1.0 - smoothstep(0.7, 0.8, cyc));
		float w = sin(time * 7.0 + ph * 6.2831);
		if (part == 1 || part == 2) az = mix(0.08, 2.0, beat) + beat * 0.45 * w;
		bob = beat * 0.03 * abs(w);
		body_lean = -0.1 * beat;
	} else if (m == 20) {
		// waters the flower pots, profile, the can in the near hand (kind 5)
		if (part == 2) az = 1.15 + 0.04 * sin(time * 0.6 + ph * 9.0);
		if (part == 1) az = 0.15;
		body_lean = -0.07;
		twist = sin(time * 0.3 + ph * 7.0) * 0.06;
	} else {
		if (part == 1) az = 0.05 * sin(time * 1.3 + ph * 6.0);
		if (part == 2) az = -0.05 * sin(time * 1.3 + ph * 6.0);
	}
	vec3 v = am_part_rotate(vtx, piv, ax, az, ay);
	vec3 n = am_part_rotate(nrm, vec3(0.0), ax, az, ay);
	v = am_rot_z(v, body_lean);
	n = am_rot_z(n, body_lean);
	v = am_rot_y(v, yaw + twist);
	n = am_rot_y(n, yaw + twist);
	v = v * s + off + vec3(0.0, bob, 0.0);
	local_y = v.y;
	clip = (m == 12) ? 1.0 : 0.0;
	vtx = v;
	nrm = n;
}
