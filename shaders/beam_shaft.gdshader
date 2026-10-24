shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, specular_disabled;
// A searchlight shaft seen through haze (scripts/beams.gd). Mesh: open cone, apex at y = 0, base at y = 1, UV.x around, UV.y along.
// Soft by construction: the brightness follows the chord length through the cone (full in the middle, nothing at the silhouette),
// drifts with slow dust noise along the shaft, fades towards the far end and wherever the shaft meets a surface (scene depth).
// Pure additive, no depth write, so the daylight is never darkened and the sky behind shows through.

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float soft_dist = 1.6;

instance uniform vec3 beam_tint : source_color = vec3(0.7, 0.95, 1.0);
instance uniform float beam_power = 0.0;
instance uniform float beam_seed = 0.0;

varying vec2 v_uv;
varying vec3 v_rad;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// value noise, periodic in x with an integer period (the cone wraps round)
float vn(vec2 p, float period) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, period);
	float x1 = mod(i.x + 1.0, period);
	float a = h21(vec2(x0, i.y));
	float b = h21(vec2(x1, i.y));
	float c = h21(vec2(x0, i.y + 1.0));
	float d = h21(vec2(x1, i.y + 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_uv = UV;
	float a = UV.x * 6.2831853;
	v_rad = (MODELVIEW_MATRIX * vec4(cos(a), 0.0, sin(a), 0.0)).xyz;
}

void fragment() {
	float t = v_uv.y;
	float facing = abs(dot(normalize(v_rad), normalize(VERTEX)));
	float prof = pow(clamp(facing, 0.0, 1.0), 2.2);
	float along = smoothstep(0.0, 0.05, t) * mix(1.0, 0.72, t) * (1.0 - smoothstep(0.8, 1.0, t));
	float n1 = vn(vec2(v_uv.x * 7.0, t * 8.0 - TIME * 0.45 + beam_seed * 17.0), 7.0);
	float n2 = vn(vec2(v_uv.x * 15.0, t * 21.0 - TIME * 1.1 + beam_seed * 5.0), 15.0);
	float dust = 0.55 + 0.45 * (n1 * 0.6 + n2 * 0.4);
	// fade where the shaft runs into a wall, a roof or the ground
	float dz = texture(depth_tex, SCREEN_UV).x;
	vec4 pv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
	float scene_d = abs(pv.w) < 1e-6 ? 1.0e6 : -pv.z / pv.w;
	float soft = clamp((scene_d - (-VERTEX.z)) / soft_dist, 0.0, 1.0);
	float a = prof * along * dust * soft * beam_power;
	ALBEDO = beam_tint * a;
}
