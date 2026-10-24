// Cats, dogs, hares, deer, squirrels and owls (scripts/animals.gd): the pose comes from the CPU through INSTANCE_CUSTOM =
// (gait phase, swing amplitude, head pitch, aux). Mesh: forward +X, up +Y, right +Z, feet at the origin.
// UV.x = part: 0 body (static), 1 head (+ neck), 2 tail, 3 / 4 front legs (left z < 0 / right z > 0), 5 / 6 hind legs,
// 7 hare ears, 8 jaw (dogs) or the washing paw (sitting cat). UV.y = pivot x, UV2 = pivot (y, z).
// Head pitch: radians, positive = nose down. aux: tail raise (kind 0, positive = down), paw lift (kind 2), head yaw (kind 3).

uniform int kind = 0;               // 0 quadruped, 1 hare, 2 sitting cat, 3 owl, 9 static (no pose)
uniform float gallop = 0.0;         // 0 diagonal legs (walk, trot) .. 1 legs in pairs (bounding hare / cat)
uniform float wag = 0.2;            // tail sway (radians) and its speed
uniform float wag_speed = 3.0;
uniform float base_glow = 0.12;     // self-lit share of the colour (the night forest needs more)
uniform float eye_glow = 0.0;       // parts of the mesh with vertex alpha < 0.5 glow (the owl's eyes)

vec3 an_rot_y(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
}

vec3 an_rot_z(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z);
}

void an_pose(inout vec3 v, inout vec3 n, vec2 uv, vec2 uv2, vec4 cu, float time) {
	if (kind == 9) {
		return;
	}
	int part = int(uv.x + 0.5);
	if (part == 0) {
		return;
	}
	vec3 piv = vec3(uv.y, uv2.x, uv2.y);
	float az = 0.0;
	float ay = 0.0;
	if (part >= 3 && part <= 6) {
		float off = 0.0;
		if (part == 4) off = 3.14159 * (1.0 - gallop);
		if (part == 5) off = mix(3.14159, 2.5, gallop);
		if (part == 6) off = mix(0.0, 2.5, gallop);
		az = cu.y * sin(cu.x + off);
		if (part >= 5) az *= 0.9;
	} else if (part == 1) {
		az = -cu.z;
		if (kind == 3) {
			ay = cu.w;
		}
	} else if (part == 2) {
		if (kind == 0) {
			az = cu.w;
			ay = wag * sin(time * wag_speed + piv.x * 5.0);
		}
	} else if (part == 7) {
		az = 0.1 * sin(time * 3.1 + piv.z * 9.0);
		if (kind == 1) {
			az += 1.25 * smoothstep(0.25, 0.7, cu.y);
		}
	} else if (part == 8) {
		if (kind == 2) {
			az = cu.w;
		} else {
			az = -clamp((-cu.z - 0.1) * 3.0, 0.0, 0.7);
		}
	}
	vec3 p = v - piv;
	p = an_rot_z(p, az);
	p = an_rot_y(p, ay);
	v = p + piv;
	n = an_rot_y(an_rot_z(n, az), ay);
}
