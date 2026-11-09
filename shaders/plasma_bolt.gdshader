shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, specular_disabled;
// Alien plasma bolt (scripts/projectile.gd, PlasmaFx). One camera-facing quad per bolt, stretched along its flight direction:
// white-hot core, tinted plasma body, soft halo, a flickering flame tail and a few drifting embers. Mesh: unit quad; it is
// drawn HALF_LEN x HALF_WID metres (see the constants), the whole look is procedural, so a bolt is one draw call and no particles.

instance uniform vec4 tint : source_color = vec4(1.0, 0.3, 0.8, 1.0);
instance uniform vec3 dir = vec3(1.0, 0.0, 0.0);      // world-space flight direction
instance uniform float seed = 0.0;
instance uniform float fade = 1.0;                       // 1 in flight, falls to 0 when the bolt runs out of life

const float HALF_LEN = 1.0;
const float HALF_WID = 0.42;
const float HEAD = 0.4;        // head centre ahead of the quad's middle, metres (the quad is shifted back so the head sits on the node)
const float TAIL = 1.3;        // flame tail length behind the head, metres

varying vec2 v_m;      // metres in the quad's own frame (x along the flight, y across)
varying float v_foreshort;

float hash11(float n) {
	return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 view = normalize(INV_VIEW_MATRIX[3].xyz - centre);
	vec3 d = normalize(dir);
	vec3 flat_d = d - view * dot(d, view);      // the flight direction as the camera sees it
	float len = length(flat_d);
	vec3 axis = len > 0.02 ? flat_d / len : INV_VIEW_MATRIX[0].xyz;
	vec3 up = normalize(cross(axis, view));
	// flying at the camera (or away): the tail would vanish, so the bolt shrinks to a round ball
	v_foreshort = smoothstep(0.08, 0.5, len);
	float stretch = mix(0.5, 1.0, v_foreshort);
	vec2 p = UV * 2.0 - 1.0;
	v_m = vec2(p.x * HALF_LEN * stretch, p.y * HALF_WID);
	vec3 world = centre + axis * (p.x * HALF_LEN * stretch - HEAD * v_foreshort) + up * (p.y * HALF_WID);      // shifted back so the head sits on the node
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec2 m = v_m;
	float s = seed * 13.0;
	vec2 hc = vec2(HEAD * v_foreshort, 0.0);
	vec2 d = m - hc;
	float flick = 0.85 + 0.15 * sin(TIME * 31.0 + s) * sin(TIME * 17.0 + s * 1.7);

	// a boiling edge: the radius wobbles with the angle and time
	float ang = atan(d.y, d.x);
	float wob = 1.0 + 0.07 * sin(ang * 3.0 + TIME * 14.0 + s) + 0.04 * sin(ang * 5.0 - TIME * 23.0 + s * 2.0);
	float r = length(d) / wob;

	float core = smoothstep(0.11, 0.0, r);
	float body = exp(-r * r / (0.2 * 0.2));
	float halo = exp(-r * 5.0) * 0.6;

	// flame tail: it runs back from the head, thins out, licks side to side and cools towards its end
	float t = hc.x - m.x;
	float tail = 0.0;
	float heat = 0.0;
	{
		float tt = max(t, 0.0);
		float k = clamp(tt / (TAIL * mix(0.35, 1.0, v_foreshort)), 0.0, 1.0);
		float w = 0.19 * (1.0 - k * 0.85) + 0.015;
		float lick = sin(tt * 19.0 - TIME * 36.0 + s) * 0.04 + sin(tt * 8.5 - TIME * 21.0 + s * 3.0) * 0.035;
		lick *= k;
		float edge = abs(m.y - lick) / w;
		// flame: bright ribbon, broken up by tongues that run backwards along it
		float tongues = 0.82 + 0.18 * sin(tt * 15.0 - TIME * 40.0 + s + m.y * 14.0);
		tail = (smoothstep(1.0, 0.0, edge) * 0.8 + exp(-edge * edge * 1.6) * 0.45) * pow(1.0 - k, 1.3) * tongues * smoothstep(-0.08, 0.12, t);
		heat = pow(1.0 - k, 1.5);
	}

	// embers drifting off the tail
	float sparks = 0.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float ph = fract(TIME * (0.9 + 0.25 * fi) + hash11(fi + s));
		float sx = hc.x - 0.12 - ph * 1.1;
		float sy = (hash11(fi * 3.1 + s + floor(TIME * (0.9 + 0.25 * fi) + hash11(fi + s))) - 0.5) * 0.34 * (0.4 + ph);
		float dd = length(m - vec2(sx, sy));
		sparks += smoothstep(0.03, 0.0, dd) * (1.0 - ph);
	}

	vec3 col = tint.rgb;
	vec3 hot = mix(col, vec3(1.0), 0.75);
	vec3 rgb = col * (halo * 0.9 + body * 1.0 + tail * 1.25);
	rgb += hot * (core * 1.5 + tail * heat * 1.0 + sparks * 1.0);
	rgb *= flick * fade;
	float a = clamp(max(max(core, body), max(tail, max(halo, sparks))), 0.0, 1.0);
	ALBEDO = rgb;
	ALPHA = a * fade;
}
