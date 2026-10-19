shader_type spatial;
render_mode specular_disabled;
// Flat 2D-cartoon look: hard two-tone cel shading with a bright rim, a hand-inked outline pass added in code.
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
void fragment() {
	ALBEDO = albedo.rgb;
	EMISSION = emission_color * emission_energy;
	ROUGHNESS = 1.0;
}
void light() {
	float ndl = dot(NORMAL, LIGHT) * ATTENUATION;
	float lit = step(0.18, ndl);
	DIFFUSE_LIGHT += LIGHT_COLOR * mix(0.22, 1.0, lit) / PI * 1.5;
}
