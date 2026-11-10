shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The "solid" look of the background batches (same as toon.gdshader with vertex colours) plus matte tile grain picked from the vertex colour:
// the colour says what the surface is (grey = concrete, red = roof, brown = timber, ...), TileArray holds the textures. Laid on in world space on the
// dominant axis (one fetch), divided by each texture's mean colour, so the colours of the level stay as they were.
uniform sampler2DArray tiles : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tile_means[16];
uniform float tile_metres_arr[16];
uniform float tile_amount = 0.0;
uniform float tile_scale = 2.2;      // background pieces are seen from far: bigger repeats keep the grain readable instead of mipping to flat
uniform float flash = 0.0;
uniform float wind_flex = 0.0;
#include "res://shaders/wind.gdshaderinc"
varying vec3 w_pos;
varying vec3 w_nrm;

void vertex() {
	if (wind_flex > 0.0) VERTEX += wind_local(MODEL_MATRIX, VERTEX, wind_flex, TIME);
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
}

// Palette of the authored combine, tractors and seeder (including face shading).
// A whitelist keeps saturated signs, lamps and hazard stripes out of this rule.
bool paint_match(vec3 c, vec3 paint) {
	return distance(c, paint) < 0.004 || distance(c, paint * 0.9) < 0.004 ||
		distance(c, paint * 0.8) < 0.004 || distance(c, paint * 0.72) < 0.004 ||
		distance(c, mix(paint, vec3(1.0), 0.06)) < 0.004;
}

// -> x: texture layer (-1 = leave flat), y: strength 0..1
vec2 pick_layer(vec3 vc) {
	vec3 hsv = rgb2hsv(vc);
	float h = hsv.x, s = hsv.y, v = hsv.z;
	if (paint_match(vc, vec3(184.0, 66.0, 58.0) / 255.0) ||
		paint_match(vc, vec3(168.0, 68.0, 58.0) / 255.0) ||
		paint_match(vc, vec3(63.0, 111.0, 143.0) / 255.0) ||
		paint_match(vc, vec3(75.0, 107.0, 138.0) / 255.0)) return vec2(12.0, 0.32);
	if (v < 0.1 || s > 0.62) return vec2(-1.0, 0.0);          // black, paint, signs
	if (h > 0.18 && h < 0.46) return vec2(9.0, 0.75);           // greens: grass, crowns
	// Roof slopes above ground; horizontal yards retain concrete. No geometry changes.
	if (s < 0.23 && v < 0.65 && w_pos.y > 2.5 && abs(w_nrm.y) > 0.5) return vec2(13.0, 0.38);
	if (h >= 0.07 && h < 0.17 && s >= 0.06 && s <= 0.4 && v >= 0.55) return vec2(15.0, 0.32);
	if (s < 0.22) return v > 0.5 ? vec2(0.0, 1.0) : (v > 0.28 ? vec2(5.0, 0.9) : vec2(10.0, 0.9));   // greys: concrete / sheet metal / dark steel
	if (h < 0.045 || h > 0.96) return vec2(s > 0.3 ? 3.0 : 2.0, 1.0);   // brick / roof red
	if (h < 0.13 && s > 0.28 && v < 0.62) return abs(w_nrm.y) < 0.65 ? vec2(14.0, 0.38) : vec2(8.0, 0.7); // vertical barn boards / horizontal soil
	if (h < 0.17 && v >= 0.6) return vec2(s > 0.45 ? 6.0 : 1.0, 1.0);   // straw (strong yellow) / plaster (pale warm)
	if (v < 0.5) return vec2(8.0, 0.9);                          // dark brown: soil
	return vec2(7.0, 0.8);                                       // the rest: gravel
}

void fragment() {
	vec3 vc = COLOR.rgb;
	vec3 base_col = pow(vc, vec3(2.2));
	if (tile_amount > 0.0) {
		vec2 pk = pick_layer(vc);
		if (pk.x >= 0.0) {
			int layer = int(pk.x + 0.5);
			vec3 w = pow(abs(w_nrm), vec3(6.0));
			vec2 uv = w.x > max(w.y, w.z) ? vec2(w_pos.z, -w_pos.y) : (w.y > w.z ? vec2(w_pos.x, w_pos.z) : vec2(w_pos.x, -w_pos.y));
			vec3 t = texture(tiles, vec3(uv / (tile_metres_arr[layer] * tile_scale), float(layer))).rgb;
			vec3 d = clamp(t / max(tile_means[layer], vec3(0.05)), vec3(0.35), vec3(2.0));
			base_col *= max(mix(vec3(1.0), d, tile_amount * pk.y), vec3(0.3));
		}
	}
	ALBEDO = mix(base_col, vec3(1.0), flash);
	EMISSION = vec3(flash);
	ROUGHNESS = 0.88;
}
