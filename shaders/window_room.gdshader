shader_type spatial;
render_mode unshaded, cull_disabled;
// "Interior mapping": a quad in an open window that shows a small room behind it. The room is a box behind the quad
// (local -Z), traced per pixel so it shifts with the camera. The TV in the room flickers in sync with the other
// windows (the emergency broadcast), like tvwindow.gdshader.

uniform vec2 half_size = vec2(0.575, 0.725);
uniform float depth = 2.6;
uniform vec3 wall_a : source_color = vec3(0.78, 0.62, 0.44);
uniform vec3 wall_b : source_color = vec3(0.66, 0.5, 0.36);
uniform vec3 floor_col : source_color = vec3(0.34, 0.21, 0.13);
uniform vec3 ceil_col : source_color = vec3(0.86, 0.8, 0.68);
uniform float seed = 0.0;

varying vec3 pos_l;
varying vec3 cam_l;

float hash(float p) {
	return fract(sin(p * 12.9898) * 43758.5453);
}

void vertex() {
	pos_l = VERTEX;
	cam_l = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 o = pos_l;
	vec3 d = normalize(pos_l - cam_l);
	// distances to the five walls of the box x in [-hx,hx], y in [-hy,hy], z in [-depth,0]
	float tz = (-depth - o.z) / d.z;
	float tx = d.x > 0.0 ? (half_size.x - o.x) / d.x : (-half_size.x - o.x) / d.x;
	float ty = d.y > 0.0 ? (half_size.y - o.y) / d.y : (-half_size.y - o.y) / d.y;
	float t = min(tz, min(tx, ty));
	vec3 h = o + d * t;
	vec3 col;
	float beat = step(0.5, fract(TIME * 0.9));
	float noise = hash(floor(TIME * 20.0));
	float tv = (0.5 + 0.28 * beat + 0.22 * noise);
	vec3 tvcol = mix(vec3(1.0, 0.6, 0.3), vec3(0.62, 0.82, 1.0), 0.3 + 0.45 * beat) * tv;
	if (t == tz) {
		// back wall: striped wallpaper, a shelf line, a small picture and a flickering TV glow
		float stripe = step(0.5, fract((h.x + seed) * 6.0));
		col = mix(wall_a, wall_b, stripe);
		col *= 1.0 - 0.45 * smoothstep(0.03, 0.0, abs(h.y - 0.1));
		float pic = step(abs(h.x + 0.2), 0.13) * step(abs(h.y - 0.28), 0.1);
		col = mix(col, vec3(0.3, 0.25, 0.22), pic * 0.8);
		float tvbox = step(abs(h.x - 0.15), 0.18) * step(abs(h.y + 0.12), 0.14);
		col = mix(col, tvcol * 1.3, tvbox);
		col += tvcol * 0.18 * smoothstep(0.6, 0.0, length(h.xy - vec2(0.15, -0.12)));
	} else if (t == ty) {
		col = d.y > 0.0 ? ceil_col : floor_col;
		col *= 0.9 + 0.1 * step(0.5, fract(h.x * 5.0 + h.z * 0.5));
		col += tvcol * 0.1;
	} else {
		col = mix(wall_a, wall_b, 0.5) * 0.72;
		col += tvcol * 0.1;
	}
	// depth falloff so the room reads as dim
	col *= 1.0 - 0.45 * clamp(-h.z / depth, 0.0, 1.0);
	ALBEDO = col * 0.5;
}
