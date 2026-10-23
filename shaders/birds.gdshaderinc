// Close-up birds (scripts/birds.gd): the pose comes from the CPU through INSTANCE_CUSTOM = (wing angle, head pitch, wing fold, 0).
// Mesh: forward +X, right +Z. UV.x = part (0 body, 1 left wing (z < 0), 2 right wing, 6 head + beak), UV.y = pivot x, UV2 = pivot (y, z).
// Wing angle: radians above the horizontal (the flap); fold 1 tucks the wing against the flank. Head pitch: radians, positive = beak down.

vec3 bd_rot_x(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
}

vec3 bd_rot_z(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z);
}

void bd_pose(inout vec3 v, inout vec3 n, vec2 uv, vec2 uv2, vec4 cu) {
	int part = int(uv.x + 0.5);
	vec3 piv = vec3(uv.y, uv2.x, uv2.y);
	if (part == 1 || part == 2) {
		float ang = mix(cu.x, -1.3, cu.z);
		if (part == 2) {
			ang = -ang;
		}
		vec3 p = v - piv;
		p.z *= mix(1.0, 0.4, cu.z);
		v = bd_rot_x(p, ang) + piv;
		n = bd_rot_x(n, ang);
	} else if (part == 6) {
		v = bd_rot_z(v - piv, -cu.y) + piv;
		n = bd_rot_z(n, -cu.y);
	}
}
