shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, depth_draw_opaque;
// Pond water that mirrors the world: `reflection` is the picture of the mirror camera (WaterReflect), flipped sideways, rippled by two slow noise layers.
// Without the picture (the reflection is off) it falls back to a flat tinted surface.
uniform sampler2D reflection : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 deep_color : source_color = vec4(0.06, 0.15, 0.17, 1.0);
uniform vec4 tint : source_color = vec4(0.62, 0.78, 0.8, 1.0);
uniform float mirror = 0.0;           // 0 = no picture yet, 1 = use the reflection
uniform float strength = 0.8;         // how much of the picture shows when looking down at the water
uniform float ripple = 0.012;         // sideways wobble of the picture (share of the screen)
varying vec3 v_wp;

void vertex() {
	v_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w1 = texture(noise_tex, v_wp.xz * 0.11 + vec2(TIME * 0.011, TIME * 0.007)).rr;
	vec2 w2 = texture(noise_tex, v_wp.xz * 0.23 + vec2(-TIME * 0.009, TIME * 0.013) + 0.37).rr;
	vec2 off = (vec2(w1.x - 0.5, w2.x - 0.5)) * ripple;
	vec2 uv = clamp(vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + off, vec2(0.002), vec2(0.998));
	vec3 refl = texture(reflection, uv).rgb * tint.rgb;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float k = mix(strength, 1.0, fres) * mirror;
	ALBEDO = deep_color.rgb * (1.0 - k) + vec3(0.12, 0.22, 0.26) * (1.0 - mirror);
	EMISSION = refl * k + vec3(0.14, 0.23, 0.26) * 0.5 * (1.0 - mirror);
	ROUGHNESS = 0.08;
	SPECULAR = 0.35;
}
