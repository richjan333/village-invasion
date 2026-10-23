shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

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

uniform float wind_flex = 0.0;           // > 0: batched grass / reeds lean in the shared breeze
#include "res://shaders/wind.gdshaderinc"

void vertex() {
	if (wind_flex > 0.0) VERTEX += wind_local(MODEL_MATRIX, VERTEX, wind_flex, TIME);
}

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
	EMISSION = emission_color * emission_energy + vec3(flash) + rim_color * rim_f * rim * 0.25;
	ROUGHNESS = 0.85;
}
