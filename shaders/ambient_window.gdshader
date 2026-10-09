shader_type spatial;
render_mode unshaded, shadows_disabled;
// Window panes of the far rows switching on and off on their own (scripts/ambient.gd). Mesh: a quad facing +Z.
// INSTANCE_CUSTOM = (kind, phase, period s, share of time lit). Kind 0 = blackout blind over a glowing TV pane
// (drawn only while the room is "dark"), kind 1 = a warm lamp in a prefab block (drawn only while lit).

uniform vec3 dark_pane : source_color = vec3(0.10, 0.08, 0.15);
uniform vec3 lamp : source_color = vec3(1.0, 0.7, 0.38);

varying float v_on;
varying float v_kind;
varying vec2 v_uv;

float h1(float p) {
	return fract(sin(p * 12.9898) * 43758.5453);
}

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float period = max(cu.z, 0.5);
	float slot = floor(TIME / period + cu.y * 7.0);
	v_on = step(h1(slot * 1.37 + cu.y * 91.0), cu.w);
	v_kind = cu.x;
	v_uv = UV;
}

void fragment() {
	if (v_kind < 0.5) {
		if (v_on > 0.5) {
			discard;
		}
		// a drawn blind: dark with a faint lighter fold line
		ALBEDO = dark_pane + vec3(0.04) * step(0.92, fract(v_uv.y * 4.0));
	} else {
		if (v_on < 0.5) {
			discard;
		}
		vec2 p = abs(v_uv - 0.5);
		float edge = 1.0 - smoothstep(0.3, 0.5, max(p.x, p.y));
		ALBEDO = lamp * (0.75 + 0.25 * edge) * 1.4;
	}
}
