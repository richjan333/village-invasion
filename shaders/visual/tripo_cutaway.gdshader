shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// tripo_character.gdshader plus a box in mesh space that is cut out of the surface: the Zetor's solid Tripo cab gets a side window,
// and the back faces behind it show the inside of the cab (cull_disabled), so Kája can be seen sitting in it. Parameters are the same as the skin shader's.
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
uniform float min_roughness = 0.35;
uniform float specular_amount = 0.5;
uniform float rim_amount = 0.15;
uniform vec3 hole_min = vec3(0.0);
uniform vec3 hole_max = vec3(0.0);
varying vec3 mesh_pos;
void vertex() {
	mesh_pos = VERTEX;
}
void fragment() {
	if (all(greaterThan(mesh_pos, hole_min)) && all(lessThan(mesh_pos, hole_max))) {
		discard;
	}
	ALBEDO = mix(texture(albedo_tex, UV).rgb * base_color.rgb, vec3(1.0), flash * 0.85);
	ROUGHNESS = clamp(roughness_value * (texture(roughness_tex, UV).g * float(use_roughness) + float(!use_roughness)), min_roughness, 1.0);
	SPECULAR = specular_amount;
	METALLIC = metallic_value * (texture(metallic_tex, UV).b * float(use_metallic) + float(!use_metallic));
	if (use_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	RIM = rim_amount;
	RIM_TINT = 0.25;
}
