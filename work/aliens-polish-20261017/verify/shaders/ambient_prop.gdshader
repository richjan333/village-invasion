shader_type spatial;
render_mode specular_disabled;
// Background props baked into one vertex-coloured mesh each (cars, tractors, trains, saucers, cows, the far railway...).
// Motion comes from ambient_motion.gdshaderinc; COLOR.a < 1 marks lit parts (windows, lamps).

#include "res://shaders/ambient_motion.gdshaderinc"

uniform vec3 silhouette : source_color = vec3(0.17, 0.11, 0.22);
uniform float dim_near = 22.0;
uniform float dim_far = 85.0;
uniform float dim_amount = 0.5;
uniform vec3 tint : source_color = vec3(1.0);

varying float v_glow;

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	vec3 off;
	float yaw;
	float s;
	am_motion(int(cu.x + 0.5), fract(cu.y), cu.z, cu.w, TIME, off, yaw, s);
	VERTEX = am_rot_y(VERTEX, yaw) * s + off;
	NORMAL = am_rot_y(NORMAL, yaw);
	v_glow = 1.0 - COLOR.a;
}

void fragment() {
	vec3 c = COLOR.rgb * tint;
	ALBEDO = am_depth_tint(c, -VERTEX.z, silhouette, dim_near, dim_far, dim_amount);
	EMISSION = c * v_glow * 2.2;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.08, ndl) * 0.6 + smoothstep(0.45, 0.6, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.6;
}
