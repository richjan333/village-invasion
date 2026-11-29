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
// Forest track (2026-11-22): needle litter, mossy edges and roots across the dirt. 0 = plain field track.
uniform float forest_floor = 0.0;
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
	// max(): a vertex colour a little below 0 (the terrain colourer on the wavy fields) made pow() NaN; the NaN slivers flashed for a
	// frame as the camera moved and the glow blew them up into the blinking "diamonds" (R1, found 2026-11-29 with tools/blink_ab.sh)
	vec3 albedo = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * (1.0 + n * strength * 2.0);
	if (path_color.a > 0.0) {
		float dz = abs(v_loc.z - path_z);
		float edge = path_half + (a - 0.5) * 0.9;
		float m = 1.0 - smoothstep(edge - 0.3, edge + 0.3, dz);
		albedo = mix(albedo, path_color.rgb * (1.0 + n * strength * 1.2), m * path_color.a);
		float r = max(1.0 - smoothstep(0.12, 0.36, abs(v_loc.z - rut_z.x)), 1.0 - smoothstep(0.12, 0.36, abs(v_loc.z - rut_z.y)));
		albedo = mix(albedo, rut_color.rgb * (1.0 + (b - 0.5) * 0.5), r * m * (0.75 + 0.25 * a));
		if (forest_floor > 0.0) {
			float c = texture(noise_tex, v_wp.xz * 4.3 + vec2(0.13, 0.57)).r;      // fine grain
			float d = texture(noise_tex, v_wp.xz * 0.55 + vec2(0.61, 0.29)).r;     // patches
			// rust-brown needle litter in drifts, darker humus between them
			vec3 needles = vec3(0.30, 0.17, 0.08) * (0.8 + c * 0.6);
			albedo = mix(albedo, needles, smoothstep(0.45, 0.7, d) * m * 0.75 * forest_floor);
			albedo *= mix(1.0, 0.72 + c * 0.45, m * forest_floor);
			// moss creeping in from the edges
			float fringe = smoothstep(edge - 1.1, edge - 0.1, dz) * (1.0 - smoothstep(edge - 0.1, edge + 0.4, dz));
			albedo = mix(albedo, vec3(0.14, 0.21, 0.09) * (0.8 + c * 0.5), fringe * smoothstep(0.35, 0.6, b) * forest_floor);
			// roots snaking across the track: thin dark bands where a slanted stripe pattern meets a patch mask
			float stripe = abs(fract(v_wp.x * 0.19 + v_loc.z * 0.07 + a * 1.4) - 0.5);
			float root = (1.0 - smoothstep(0.012, 0.03, stripe)) * smoothstep(0.58, 0.66, d);
			albedo = mix(albedo, vec3(0.11, 0.07, 0.04), root * m * forest_floor);
		}
		if (mid_color.a > 0.0) {
			float g = 1.0 - smoothstep(0.2, 0.5, abs(v_loc.z - mid_z) + (b - 0.5) * 0.25);
			albedo = mix(albedo, mid_color.rgb, g * m * 0.85);
		}
	}
	ALBEDO = clamp(albedo, vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;
}
