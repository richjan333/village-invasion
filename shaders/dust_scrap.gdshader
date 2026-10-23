shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Dry leaves and paper scraps skittering along the street (scripts/dust.gd): flat cut-out quads, tumbling in the gusts.
// INSTANCE_CUSTOM.x = shape (0 leaf, 1 paper scrap, 2 curled crisp bag). The colour flickers a little with the facing (a poor man's sun).

varying float v_shade;
varying float v_kind;

void vertex() {
	vec3 n = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	v_kind = INSTANCE_CUSTOM.x;
	v_shade = 0.72 + 0.28 * abs(n.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float k = v_kind;
	float inside;
	if (k < 0.5) {
		// leaf: a pointed oval with a lighter midrib
		float w = 1.0 - abs(p.x) * 0.9;
		inside = step(abs(p.y), 0.5 * (1.0 - p.x * p.x) * 1.6 * max(w, 0.0)) * step(abs(p.x), 1.0);
		ALBEDO = COLOR.rgb * (1.0 - 0.25 * step(abs(p.y), 0.07));
	} else if (k < 1.5) {
		inside = step(abs(p.x), 0.95) * step(abs(p.y), 0.6);
		ALBEDO = COLOR.rgb * (1.0 - 0.12 * step(0.0, sin(p.y * 40.0)) * 0.5);
	} else {
		float r = length(p * vec2(1.0, 1.4));
		inside = step(r, 0.95);
		ALBEDO = COLOR.rgb * (0.85 + 0.15 * sin(p.x * 14.0));
	}
	ALBEDO *= v_shade;
	ALPHA = inside;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
