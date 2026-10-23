shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Tripo foliage for MultiMesh: texture x per-instance tint, light wind sway that grows with height.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float sway = 0.04;        // metres of sway at the top of a unit-high model
uniform float mist = 0.0;         // optional extra darkening for far, night-forest copies
varying float v_h;

#include "res://shaders/wind.gdshaderinc"

void vertex() {
	v_h = VERTEX.y;
	// The shared breeze (same gusts as part 1 gardens and the sky); `sway` 0.09 grass .. 0.02 crowns maps to its flex.
	if (sway > 0.0) VERTEX += wind_local(MODEL_MATRIX, VERTEX, clamp(sway * 12.0, 0.0, 1.2), TIME);
}

void fragment() {
	vec4 t = texture(albedo_tex, UV);
	ALBEDO = t.rgb * COLOR.rgb * (1.0 - mist);
	ROUGHNESS = 0.9;
}
