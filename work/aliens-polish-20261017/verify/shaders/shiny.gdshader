shader_type spatial;
// Toon-banded diffuse plus real sky/probe reflections, a fresnel rim and a hard specular glint.

uniform vec4 albedo : source_color = vec4(1.0);
uniform float metallic_amt = 0.6;
uniform float rough_amt = 0.25;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.7, 0.8);
uniform float rim_amt = 0.35;
uniform float flash = 0.0;

void fragment() {
	ALBEDO = mix(albedo.rgb, vec3(1.0), flash);
	METALLIC = metallic_amt;
	ROUGHNESS = rough_amt;
	SPECULAR = 0.8;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = emission_color * emission_energy + rim_color * f * rim_amt + vec3(flash);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.06, ndl) * 0.6 + smoothstep(0.5, 0.58, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.6;
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(max(dot(NORMAL, h), 0.0), mix(180.0, 24.0, rough_amt));
	SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.35, 0.5, s) * 0.9 * step(0.0, ndl);
}
