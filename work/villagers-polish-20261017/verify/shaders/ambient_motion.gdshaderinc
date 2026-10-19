// Shared by the background-life shaders (scripts/ambient.gd). Everything moves on the GPU from TIME, so the
// CPU never touches these instances after the level is built.
// MultiMesh INSTANCE_CUSTOM = (motion mode, variant + phase, speed, range); the mesh "forward" is local +X.

float am_hash(float p) {
	return fract(sin(p * 12.9898) * 43758.5453);
}

vec3 am_rot_x(vec3 v, float a) {
	float c = cos(a); float s = sin(a);
	return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c);
}
vec3 am_rot_y(vec3 v, float a) {
	float c = cos(a); float s = sin(a);
	return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
}
vec3 am_rot_z(vec3 v, float a) {
	float c = cos(a); float s = sin(a);
	return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z);
}

// Motion modes:
//  0 static            1 loop along +X over `range` (shrinks at both ends, where it wraps)
//  2 scared car: creeps forward, brakes, reverses away fast, waits out of sight
//  3 / 9 back and forth along +X, turning round at the ends (9 = panic, same path)
//  4 hover and drift   5 orbit (ellipse, flat in depth)   6 abducted: rises, hangs, gets dropped
//  8 graze (slow yaw wobble)
void am_motion(int m, float ph, float speed, float range, float t, out vec3 off, out float yaw, out float s) {
	off = vec3(0.0);
	yaw = 0.0;
	s = 1.0;
	float r = max(range, 0.001);
	float sp = max(speed, 0.001);
	if (m == 1) {
		float u = fract(t * sp / r + ph);
		off.x = u * r;
		s = smoothstep(0.0, 0.012, u) * (1.0 - smoothstep(0.988, 1.0, u));
	} else if (m == 2) {
		float t1 = r / sp;
		float t2 = 2.2;
		float t3 = t1 * 0.32;
		float t4 = 6.0;
		float T = t1 + t2 + t3 + t4;
		float c = mod(t + ph * T, T);
		if (c < t1) {
			off.x = r * sin(c / t1 * 1.5707963);
		} else if (c < t1 + t2) {
			off.x = r;
			off.y = 0.03 * sin((c - t1) * 9.0) * exp(-(c - t1) * 2.5);   // nose dips on the brakes
		} else if (c < t1 + t2 + t3) {
			off.x = r * (1.0 - smoothstep(0.0, 1.0, (c - t1 - t2) / t3));
		}
	} else if (m == 3 || m == 9) {
		float T = 2.0 * r / sp;
		float c = mod(t + ph * T, T);
		if (c < T * 0.5) {
			off.x = c * sp;
		} else {
			off.x = r - (c - T * 0.5) * sp;
			yaw = 3.14159265;
		}
	} else if (m == 4) {
		off.x = sin(t * sp * 0.05 + ph * 6.2831) * r;
		off.y = sin(t * 0.9 + ph * 6.2831) * 0.35;
	} else if (m == 5) {
		float a = t * sp + ph * 6.2831;
		off = vec3(cos(a) * r, sin(a * 1.7) * 0.6, sin(a) * r * 0.35);
		yaw = atan(-cos(a) * 0.35, -sin(a));      // nose along the path (birds); drones do not care
	} else if (m == 6) {
		float T = 17.0;
		float c = mod(t + ph * T, T);
		if (c < 10.0) {
			off.y = r * smoothstep(0.0, 10.0, c);
			yaw = c * 0.5;
		} else if (c < 12.0) {
			off.y = r;
			yaw = 5.0 + (c - 10.0) * 2.0;
		} else if (c < 13.0) {
			float k = c - 12.0;
			off.y = r * (1.0 - k * k);
			yaw = 9.0;
		} else {
			off.y = abs(sin((c - 13.0) * 7.0)) * 0.5 * exp(-(c - 13.0) * 3.0);
			yaw = 9.0;
		}
	} else if (m == 8) {
		yaw = sin(t * 0.25 + ph * 6.2831) * 0.35;
		off.y = 0.0;
	}
}

// Farther things go darker and flatter (the depth fog then pulls them into the dusk).
vec3 am_depth_tint(vec3 c, float depth, vec3 silhouette, float near_d, float far_d, float amount) {
	float k = smoothstep(near_d, far_d, depth) * amount;
	float grey = dot(c, vec3(0.3, 0.5, 0.2));
	vec3 flat_c = mix(c, vec3(grey), k * 0.5);
	return mix(flat_c, silhouette, k);
}
