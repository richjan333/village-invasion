shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, specular_disabled;
// The splash of a plasma bolt hitting something (PlasmaFx.impact): a white flash, a ring of fire spreading out and a few
// licks of flame. Camera-facing quad, the node's scale is the size; `age` runs 0..1 over the life of the splash.

instance uniform vec4 tint : source_color = vec4(1.0, 0.3, 0.8, 1.0);
instance uniform float age = 1.0;
instance uniform float seed = 0.0;

varying vec2 v_uv;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	v_uv = UV;
}

void fragment() {
	vec2 p = v_uv * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float a = clamp(age, 0.0, 1.0);
	float out_a = 1.0 - a;

	// flash: hot and small, gone in the first third
	float flash = exp(-r * r * 8.0) * pow(1.0 - clamp(a * 2.4, 0.0, 1.0), 1.3);
	// ring: expands and thins, its edge is ragged
	float rr = 0.15 + 0.8 * (1.0 - pow(1.0 - a, 2.2));
	float rag = 1.0 + 0.07 * sin(ang * 5.0 + seed * 9.0) + 0.04 * sin(ang * 9.0 - seed * 5.0);
	float ring = smoothstep(0.3 * out_a + 0.07, 0.0, abs(r / rag - rr)) * out_a;
	// glow left behind in the middle
	float glow = exp(-r * 2.6) * out_a * out_a;
	// flame licks flying outwards
	float lick = pow(max(0.0, sin(ang * 5.0 + seed * 11.0)), 6.0) * smoothstep(rr + 0.12, rr * 0.4, r) * out_a * 0.8;

	vec3 col = tint.rgb;
	vec3 rgb = col * (ring * 1.2 + glow + lick) + mix(col, vec3(1.0), 0.8) * flash * 1.6;
	ALBEDO = rgb;
	ALPHA = clamp(max(max(ring, glow), max(flash, lick)), 0.0, 1.0);
}
