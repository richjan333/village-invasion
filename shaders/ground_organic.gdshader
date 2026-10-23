shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Hand-painted look for the field and forest floor: vertex colour (big patches) x two scales of world-space noise.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float scale_a = 0.21;
uniform float scale_b = 1.7;
uniform float strength = 0.34;
varying vec3 v_wp;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = texture(noise_tex, v_wp.xz * scale_a).r;
	float b = texture(noise_tex, v_wp.xz * scale_b + vec2(0.37, 0.71)).r;
	float n = (a - 0.5) * 1.0 + (b - 0.5) * 0.7;
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * (1.0 + n * strength * 2.0);
	ROUGHNESS = 1.0;
}
