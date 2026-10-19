shader_type spatial;
render_mode specular_disabled;
// Procedural wallpaper / flooring in world space. mode: 0 stripes, 1 checker, 2 floorboards,
// 3 diamond wallpaper, 4 glazed tiles, 5 patchwork rug. cell = size of one pattern cell in metres.

uniform vec4 color_a : source_color = vec4(0.8, 0.7, 0.6, 1.0);
uniform vec4 color_b : source_color = vec4(0.6, 0.5, 0.4, 1.0);
uniform int mode = 0;
uniform float cell = 0.4;
uniform bool use_xz = false;
uniform float seed = 0.0;
uniform vec2 origin = vec2(0.0);   // modes 6: lower-left corner of the carpet (world metres)
uniform vec2 extent = vec2(1.0);   // modes 6: carpet size in metres

varying vec3 wp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (use_xz ? wp.xz : wp.xy) / cell;
	vec3 c = color_a.rgb;
	vec3 emit = vec3(0.0);
	if (mode == 0) {
		c = mix(color_a.rgb, color_b.rgb, step(0.5, fract(p.x)));
	} else if (mode == 1) {
		c = mix(color_a.rgb, color_b.rgb, mod(floor(p.x) + floor(p.y), 2.0));
	} else if (mode == 2) {
		float row = floor(p.y * 2.0);
		float x = p.x * 0.5 + hash(vec2(row, 3.0)) * 7.0;
		float id = floor(x);
		c = mix(color_a.rgb, color_b.rgb, hash(vec2(id, row)));
		float g = max(step(0.94, fract(p.y * 2.0)), step(0.97, fract(x)));
		c *= 1.0 - 0.35 * g;
	} else if (mode == 3) {
		vec2 q = abs(fract(p) - 0.5);
		float d = q.x + q.y;
		c = mix(color_a.rgb, color_b.rgb, step(0.32, d) * 0.55 + step(0.46, d) * 0.45);
	} else if (mode == 9) {
		// paving slabs: light stone with slight per-slab tone and dark joints, offset rows
		vec2 q = vec2(p.x + 0.5 * floor(p.y), p.y);
		vec2 f = fract(q);
		float joint = max(step(0.95, f.x), step(0.94, f.y));
		c = mix(mix(color_a.rgb, color_b.rgb, hash(floor(q)) * 0.6), color_b.rgb * 0.55, joint);
	} else if (mode == 4) {
		vec2 f = fract(p);
		float grout = max(step(0.93, f.x), step(0.93, f.y));
		c = mix(mix(color_a.rgb, color_b.rgb, hash(floor(p)) * 0.5), vec3(0.8), grout);
	} else if (mode == 6) {
		// hanging oriental carpet: fringe, gold and red borders, lattice field, central medallion
		vec2 w = (use_xz ? wp.xz : wp.xy) - origin;
		float md = min(min(w.x, extent.x - w.x), min(w.y, extent.y - w.y));
		vec2 q = fract(w / 0.32) - 0.5;
		float lat = step(abs(q.x) + abs(q.y), 0.3);
		vec2 m = (w - extent * 0.5) / (extent * 0.5);
		float med = step(length(m * vec2(1.0, 1.3)), 0.55);
		float ring = step(0.42, length(m * vec2(1.0, 1.3))) * med;
		c = mix(color_a.rgb, color_b.rgb, lat * 0.7);
		c = mix(c, vec3(0.1, 0.12, 0.3), med);
		c = mix(c, color_b.rgb, ring);
		c = mix(c, color_a.rgb * 0.7, step(md, 0.28) * step(0.18, md));
		c = mix(c, color_b.rgb, step(md, 0.18) * step(0.1, md));
		c = mix(c, vec3(0.88, 0.8, 0.62), step(md, 0.06) * step(0.0, md) * step(fract(w.x * 26.0), 0.5));
		c = mix(c, vec3(0.12, 0.08, 0.06), step(md, 0.0));
	} else if (mode == 7) {
		// 1980s floral wallpaper
		vec2 g = p * 1.0;
		g.x += step(1.0, mod(floor(g.y), 2.0)) * 0.5;
		vec2 f = fract(g) - 0.5;
		float r = length(f);
		float a = atan(f.y, f.x);
		float petals = step(r, 0.2 + 0.1 * cos(a * 5.0));
		c = color_a.rgb;
		c = mix(c, color_b.rgb, petals);
		c = mix(c, vec3(0.95, 0.8, 0.3), step(r, 0.06));
		c = mix(c, color_b.rgb * 0.7, step(0.4, abs(f.x)) * 0.4);
	} else if (mode == 8) {
		// prefab apartment block: concrete panels with a grid of windows, some lit
		vec2 q = vec2(p.x, p.y / 1.75);
		vec2 f = fract(q);
		float win = step(0.2, f.x) * step(f.x, 0.8) * step(0.28, f.y) * step(f.y, 0.78);
		float lit = step(0.62, hash(floor(q) + seed));
		vec3 wcol = mix(vec3(0.07, 0.09, 0.16), vec3(1.0, 0.78, 0.4), lit);
		float seam = max(step(0.97, f.x), step(0.985, fract(q.y / 3.0)));
		c = mix(color_a.rgb, color_b.rgb, hash(floor(q / vec2(2.0, 3.0))) * 0.5);
		c *= 1.0 - 0.3 * seam;
		c = mix(c, wcol, win);
		emit = wcol * win * lit * 1.1;
		float balc = step(0.78, f.y) * step(0.1, f.x) * step(f.x, 0.9) * step(0.55, hash(floor(q) + 9.0));
		c = mix(c, color_a.rgb * 0.55, balc);
	} else {
		vec2 f = fract(p);
		float band = step(0.5, fract(p.x * 0.5 + 0.1)) * 0.6 + step(0.5, fract(p.y * 0.5)) * 0.4;
		c = mix(color_a.rgb, color_b.rgb, band);
		c *= 1.0 - 0.25 * max(step(0.9, f.x), step(0.9, f.y));
	}
	ALBEDO = c;
	EMISSION = emit;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.06, ndl) * 0.6 + smoothstep(0.5, 0.58, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.6;
}
