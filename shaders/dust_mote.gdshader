shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, blend_add, shadows_disabled, fog_disabled;
// Floating fluff / pollen / dust specks catching the light (scripts/dust.gd): tiny additive camera-facing dots with a bright core.
// Instance scale = size, instance colour = tint (rgb) and brightness (a).

void vertex() {
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(sc.x, 0.0, 0.0, 0.0), vec4(0.0, sc.y, 0.0, 0.0), vec4(0.0, 0.0, sc.z, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float d = length((UV - 0.5) * 2.0);
	float core = smoothstep(1.0, 0.0, d);
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * (core * core * 0.7 + smoothstep(0.35, 0.0, d) * 0.6);
}
