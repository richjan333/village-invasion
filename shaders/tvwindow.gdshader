shader_type spatial;
render_mode unshaded;
// Lit window panes: every window in the village shows the same emergency broadcast, so they all flicker in sync
// (a slow cold flash on the beat of the siren plus TV noise); there is no per-window seed on purpose.

uniform vec3 warm : source_color = vec3(1.0, 0.58, 0.24);
uniform vec3 cool : source_color = vec3(0.62, 0.82, 1.0);
uniform float strength = 1.15;
uniform float calm = 0.0;      // 1 = steady glow, no flashing (toggle with F)

float hash(float p) {
	return fract(sin(p * 12.9898) * 43758.5453);
}

void fragment() {
	float beat = step(0.5, fract(TIME * 0.9));
	float noise = hash(floor(TIME * 20.0));
	float dip = step(0.93, hash(floor(TIME * 6.0) + 7.0));   // a brief signal drop-out
	float lum = (0.5 + 0.22 * beat + 0.12 * noise) * (1.0 - 0.5 * dip);
	lum = mix(lum, 0.62, calm);
	vec3 c = mix(warm, cool, mix(0.3 + 0.4 * beat, 0.45, calm));
	ALBEDO = c * lum * strength;
}
