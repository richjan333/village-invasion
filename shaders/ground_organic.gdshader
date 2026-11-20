shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Hand-painted look for the field and forest floor: vertex colour (big patches) x two scales of world-space noise.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float scale_a = 0.21;
uniform float scale_b = 1.7;
uniform float strength = 0.34;
// Dirt track painted on the lane (local z, so it follows the frame): path_color.a = 0 turns it off.
uniform vec4 path_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float path_z = 0.0;
uniform float path_half = 2.4;
uniform vec2 rut_z = vec2(-1.35, 1.05);
uniform vec4 rut_color : source_color = vec4(0.3, 0.25, 0.2, 1.0);
uniform vec4 mid_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float mid_z = -0.15;
// The pond's mirror camera sits below the waterline: terrain under the water would hide the world above it, so that camera cuts it away (the main camera is always above clip_y).
uniform float clip_y = -1000.0;
varying vec3 v_wp;
varying vec3 v_loc;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_loc = VERTEX;
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < clip_y && v_wp.y < clip_y) {
		discard;
	}
	float a = texture(noise_tex, v_wp.xz * scale_a).r;
	float b = texture(noise_tex, v_wp.xz * scale_b + vec2(0.37, 0.71)).r;
	float n = (a - 0.5) * 1.0 + (b - 0.5) * 0.7;
	vec3 albedo = pow(COLOR.rgb, vec3(2.2)) * (1.0 + n * strength * 2.0);
	if (path_color.a > 0.0) {
		float dz = abs(v_loc.z - path_z);
		float edge = path_half + (a - 0.5) * 0.9;
		float m = 1.0 - smoothstep(edge - 0.3, edge + 0.3, dz);
		albedo = mix(albedo, path_color.rgb * (1.0 + n * strength * 1.2), m * path_color.a);
		float r = max(1.0 - smoothstep(0.12, 0.36, abs(v_loc.z - rut_z.x)), 1.0 - smoothstep(0.12, 0.36, abs(v_loc.z - rut_z.y)));
		albedo = mix(albedo, rut_color.rgb * (1.0 + (b - 0.5) * 0.5), r * m * (0.75 + 0.25 * a));
		if (mid_color.a > 0.0) {
			float g = 1.0 - smoothstep(0.2, 0.5, abs(v_loc.z - mid_z) + (b - 0.5) * 0.25);
			albedo = mix(albedo, mid_color.rgb, g * m * 0.85);
		}
	}
	ALBEDO = albedo;
	ROUGHNESS = 1.0;
}
