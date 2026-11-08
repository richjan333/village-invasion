shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Keep the generated baked maps; share the game's hit-flash interface.
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 base_color : source_color = vec4(1.0);
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D roughness_tex : filter_linear_mipmap_anisotropic;
uniform bool use_normal = false;
uniform bool use_roughness = false;
uniform float roughness_value = 0.65;
uniform float metallic_value = 0.0;
uniform sampler2D metallic_tex : filter_linear_mipmap_anisotropic;
uniform bool use_metallic = false;
uniform float flash = 0.0;
uniform float min_roughness = 0.35;      // matte props (trees, animals, wood: Art.MATTE_TRIPO) raise this so they never shine
uniform float metal_min_roughness = 0.3;      // roughness floor where the baked metal map says metal (Art.METAL_TRIPO); everything else keeps min_roughness
uniform float specular_amount = 0.5;
uniform float rim_amount = 0.15;
void fragment() {
	ALBEDO = mix(texture(albedo_tex, UV).rgb * base_color.rgb, vec3(1.0), flash * 0.85);
	float rough_raw = roughness_value * (texture(roughness_tex, UV).g * float(use_roughness) + float(!use_roughness));
	float metal = metallic_value * (texture(metallic_tex, UV).b * float(use_metallic) + float(!use_metallic));
	ROUGHNESS = clamp(rough_raw, mix(min_roughness, metal_min_roughness, metal), 1.0);
	SPECULAR = specular_amount;
	METALLIC = metal;
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	RIM = rim_amount;
	RIM_TINT = 0.25;
}
