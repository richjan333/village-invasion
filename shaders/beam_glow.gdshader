shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled, specular_disabled;
// Billboard glows of scripts/beams.gd. Mesh: unit quad, size comes from the node's scale.
// mode 0: soft lamp / lens glow, 1: illumination flare (hot core, halo, thin star spikes, flicker), 2: wide sky halo (lights the clouds).

instance uniform vec3 glow_tint : source_color = vec3(1.0);
instance uniform float glow_power = 0.0;
instance uniform float glow_mode = 0.0;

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
	float d = length(p);
	float edge = clamp(1.0 - d, 0.0, 1.0);
	float a;
	if (glow_mode < 0.5) {
		a = pow(edge, 2.4);
	} else if (glow_mode < 1.5) {
		float flick = 0.88 + 0.12 * sin(TIME * 17.0) * sin(TIME * 9.3 + 1.7);
		float core = exp(-d * d * 60.0) * 1.7;
		float halo = pow(edge, 3.0) * 0.45;
		float spikes = (exp(-abs(p.x) * 55.0) * exp(-abs(p.y) * 2.6) + exp(-abs(p.y) * 55.0) * exp(-abs(p.x) * 2.6)) * 0.35 * edge;
		a = (core + halo + spikes) * flick;
	} else {
		a = pow(edge, 1.7);
	}
	ALBEDO = glow_tint * a * glow_power;
}
