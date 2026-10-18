shader_type spatial;
// Toon-banded diffuse plus real sky/probe reflections, a fresnel rim and a hard specular glint.

uniform vec4 albedo : source_color = vec4(1.0);
uniform float metallic_amt = 0.6;
uniform float rough_amt = 0.25;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0, 0.7, 0.8);
uniform float rim_amt = 0.0;
uniform float flash = 0.0;

void fragment() {
	ALBEDO = mix(albedo.rgb, vec3(1.0), flash);
	METALLIC = metallic_amt;
	ROUGHNESS = rough_amt;
	SPECULAR = 0.8;
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = emission_color * emission_energy + rim_color * f * rim_amt + vec3(flash);
}
