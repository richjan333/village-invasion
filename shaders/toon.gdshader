shader_type spatial;
render_mode specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform float flash = 0.0;
uniform bool use_vertex_color = false;   // foliage from the Blender kit carries its tones in vertex colours
uniform bool vertex_srgb = false;
// Characters only (Art.toon with an outline width): soft vinyl shading + a warm rim that lifts them off the dusk background.
uniform float rim = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.62, 0.55);
uniform float band_soft = 0.06;

void fragment() {
	vec3 base_col = albedo.rgb;
	if (use_vertex_color) {
		vec3 vc = COLOR.rgb;
		if (vertex_srgb) {
			vc = pow(vc, vec3(2.2));
		}
		base_col *= vc;
	}
	ALBEDO = mix(base_col, vec3(1.0), flash);
	float rim_f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	EMISSION = emission_color * emission_energy + vec3(flash) + rim_color * rim_f * rim;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, band_soft, ndl) * 0.6 + smoothstep(0.5 - band_soft * 0.5, 0.5 + band_soft * 1.5, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.6;
}
