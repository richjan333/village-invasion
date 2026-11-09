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
// Conifer needles (Art.needles): fine bristles over the green crown of Tripo pines, in world space so every tree scale gets the same needle size.
uniform float needle_amount = 0.0;      // 0 = off (everything else), ~0.5 = clearly bristly
uniform float needle_density = 9.0;     // needle cells per metre (a cell is ~11 cm, strokes about as long)
varying vec3 needle_pos;
varying vec3 needle_nrm;
float nh(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// One layer of needle strokes on a plane: every cell holds a short thin stroke at a random angle; returns 0..1 coverage.
float strokes(vec2 q, float seed) {
	vec2 id = floor(q), f = fract(q) - 0.5;
	float ang = nh(id + seed) * 6.2831853;
	vec2 dir = vec2(cos(ang), sin(ang));
	vec2 off = (vec2(nh(id + seed + 7.3), nh(id + seed + 3.1)) - 0.5) * 0.35;
	vec2 d = f - off;
	float along = clamp(dot(d, dir), -0.42, 0.42);
	float dist = length(d - dir * along);
	float w = 0.085 + 0.05 * nh(id + seed + 11.0);
	return 1.0 - smoothstep(w * 0.6, w, dist);
}
// Dominant-axis projection so strokes lie flat on whichever way the surface faces (the random angles hide the seams).
vec2 needle_plane(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y > a.x && a.y > a.z) return p.xz;
	return a.x > a.z ? p.zy : p.xy;
}
void vertex() {
	needle_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	needle_nrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec3 tex_col = texture(albedo_tex, UV).rgb * base_color.rgb;
	if (needle_amount > 0.0) {
		float green = smoothstep(0.02, 0.10, tex_col.g - max(tex_col.r, tex_col.b));      // crown yes, bark no
		vec2 q = needle_plane(needle_pos, needle_nrm) * needle_density;
		float s1 = strokes(q, 0.0);
		float s2 = strokes(q * 1.9 + 31.0, 5.0);
		float clump = nh(floor(q * 0.18));      // patches of paler / darker needles
		vec3 tip = tex_col * vec3(1.45, 1.38, 0.85) * (0.9 + 0.3 * clump);
		vec3 gap = tex_col * vec3(0.66, 0.72, 0.74);
		vec3 needled = mix(gap, tip, max(s1, s2 * 0.8));
		tex_col = mix(tex_col, needled, green * needle_amount);
	}
	ALBEDO = mix(tex_col, vec3(1.0), flash * 0.85);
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
