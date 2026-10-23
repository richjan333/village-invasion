shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Tripo foliage for MultiMesh: texture x per-instance tint, light wind sway that grows with height.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float sway = 0.04;        // metres of sway at the top of a unit-high model
uniform float sway_speed = 1.3;
uniform float mist = 0.0;         // optional extra darkening for far, night-forest copies
varying float v_h;

void vertex() {
	v_h = VERTEX.y;
	vec3 wp = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float ph = wp.x * 0.37 + wp.z * 0.21;
	float k = clamp(VERTEX.y, 0.0, 1.5) * sway;
	VERTEX.x += sin(TIME * sway_speed + ph) * k;
	VERTEX.z += cos(TIME * sway_speed * 0.8 + ph * 1.3) * k * 0.6;
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb * COLOR.rgb * (1.0 - mist);
	ROUGHNESS = 0.9;
}
