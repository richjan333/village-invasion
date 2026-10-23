shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_mix, shadows_disabled;
// Soft dust wisps and step puffs (scripts/dust.gd): camera-facing quads whose size comes from the instance scale (x wide, y tall),
// whose colour and opacity come from the instance colour. The rim is lumpy (a few sine bumps seeded by the position) so a puff is
// not a perfect disc. Drawn without depth writes; the script keeps the quads above the ground so they do not cut into it.

varying float v_seed;

void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	v_seed = fract(dot(MODEL_MATRIX[3].xyz, vec3(12.9898, 78.233, 37.719)) * 0.01) * 6.2831;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(sc.x, 0.0, 0.0, 0.0), vec4(0.0, sc.y, 0.0, 0.0), vec4(0.0, 0.0, sc.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float a = atan(p.y, p.x);
	float lump = 1.0 + 0.16 * sin(a * 3.0 + v_seed) + 0.09 * sin(a * 5.0 - v_seed * 1.7);
	float d = length(p) / lump;
	float soft = smoothstep(1.0, 0.05, d);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * soft * soft;
}
