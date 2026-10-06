shader_type spatial;
render_mode specular_disabled;
// Inside of a sewer pipe: a barely-there ambient glow that fades to black towards the curved
// top and bottom, plus damp stains, so the half-pipe reads as round even though it is a relief.

uniform vec4 albedo : source_color = vec4(0.15, 0.18, 0.22, 1.0);
uniform vec3 glow : source_color = vec3(0.10, 0.30, 0.32);
uniform float radius = 0.35;

varying float ly;

void vertex() {
	ly = VERTEX.y;
}

void fragment() {
	float h = clamp(abs(ly) / radius, 0.0, 1.0);
	float shade = pow(1.0 - h, 1.4);
	float stain = 0.85 + 0.15 * sin(ly * 31.0 + UV.x * 40.0);
	ALBEDO = albedo.rgb * (0.25 + 0.75 * shade) * stain;
	EMISSION = glow * (0.08 + 0.3 * shade);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * max(dot(NORMAL, LIGHT), 0.0) * 0.5 / PI;
}
