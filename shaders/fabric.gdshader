shader_type spatial;
render_mode specular_disabled, cull_disabled;
// Procedural fabrics for the characters, toon-lit like the rest of the game. Picked by material name in
// scripts/art.gd ("pat|kind|#A|#B|#C|perimeter|p1,p2,p3,p4"). UV = (metres around the limb, metres along it);
// angle around the limb is t = UV.x / perimeter (0 front, 0.25 far side, 0.5 back, 0.75 camera side).

uniform int kind = 0;
uniform vec4 col_a : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 col_b : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform vec4 col_c : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform float perimeter = 1.0;
uniform vec4 prm = vec4(0.0);
uniform float flash = 0.0;
uniform float glow = 1.0;
uniform float sheen = 0.0;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;

varying vec3 lpos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec2 q = UV;
	float t = q.x / max(perimeter, 0.01);
	vec3 c = col_a.rgb;
	vec3 emit = vec3(0.0);
	float grain = vnoise(q * 90.0) - 0.5;
	if (kind == 0) {
		c *= 1.0 + grain * 0.06;
	} else if (kind == 1) {
		// knitted jumper: V-shaped stitches in vertical ribs, rows every 8 mm, with fuzz
		float colw = 0.011;
		float row = 0.0085;
		vec2 g = vec2(q.x / colw, q.y / row);
		float cx = fract(g.x) - 0.5;
		float ry = fract(g.y + 0.5 * step(0.5, fract(g.x * 0.5)));
		float vv = abs(cx) * 1.6 + ry * 0.75;
		float knit = smoothstep(0.1, 0.62, vv);
		c = mix(col_a.rgb * 1.12, col_b.rgb, knit * 0.85);
		c *= 1.0 + (hash(floor(g)) - 0.5) * 0.12 + grain * 0.07;
		// cable panels down the middle of the chest if prm.x > 0
		if (prm.x > 0.0) {
			float cab = smoothstep(0.02, 0.0, abs(fract(t * 6.0) - 0.5) - 0.12);
			c *= 1.0 - 0.1 * cab * step(0.35, q.y);
		}
	} else if (kind == 2) {
		// denim: fine diagonal twill, fade towards the knees/hems, stitching lines on the outer seam
		vec2 g = vec2(q.x + q.y, q.y - q.x * 0.0) / 0.0032;
		float tw = fract(g.x);
		float weave = mix(0.88, 1.08, step(0.5, tw));
		float fade = vnoise(q * vec2(18.0, 6.0)) * 0.5 + vnoise(q * 40.0) * 0.5;
		c = mix(col_a.rgb, col_b.rgb, fade * 0.45) * weave;
		float seam = smoothstep(0.012, 0.0, abs(t - 0.75) - 0.002) + smoothstep(0.012, 0.0, abs(t - 0.25) - 0.002);
		float stitch = step(0.5, fract(q.y / 0.012));
		c = mix(c, col_c.rgb, seam * stitch * 0.9);
	} else if (kind == 3) {
		// shell-suit nylon: smooth, a touch glossy, white stripes down both sides (width prm.x)
		float w = prm.x > 0.0 ? prm.x : 0.022;
		float st = smoothstep(w, w * 0.7, abs(t - 0.75)) + smoothstep(w, w * 0.7, abs(t - 0.25));
		float st2 = smoothstep(w * 0.45, w * 0.3, abs(abs(t - 0.75) - w * 2.2)) + smoothstep(w * 0.45, w * 0.3, abs(abs(t - 0.25) - w * 2.2));
		c = mix(c, col_b.rgb, clamp(st + st2, 0.0, 1.0));
		c *= 1.0 + grain * 0.025;
	} else if (kind == 4) {
		// colour-blocked shell jacket: a chevron band across the chest (row start prm.x, height prm.y) plus side stripes
		float chev = q.y + 0.55 * abs(t - 0.75 + 0.0) - prm.x;
		float band = step(0.0, chev) * step(chev, prm.y);
		float band2 = step(prm.y + 0.02, chev) * step(chev, prm.y + 0.045);
		c = mix(c, col_b.rgb, band);
		c = mix(c, col_c.rgb, band2);
		c *= 1.0 + grain * 0.025;
	} else if (kind == 5) {
		// flannel / gingham / checked cloth: two crossing bands (period prm.x metres)
		float s = prm.x > 0.0 ? prm.x : 0.05;
		float a = step(0.5, fract(q.x / s));
		float b = step(0.5, fract(q.y / s));
		float chk = abs(a - b);
		c = mix(col_a.rgb, col_b.rgb, 0.55 * a + 0.55 * b);
		c = mix(c, col_c.rgb, (a * b) * 0.5);
		c *= 0.96 + 0.08 * (vnoise(q * 140.0));
		c *= 1.0 - 0.04 * chk;
	} else if (kind == 6) {
		// floral print: little five-petal flowers on a staggered grid with leaves
		float cell = prm.x > 0.0 ? prm.x : 0.055;
		vec2 g = q / cell;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5;
		float jitter = hash(id);
		f += (vec2(hash(id + 3.0), hash(id + 7.0)) - 0.5) * 0.25;
		float r = length(f);
		float a = atan(f.y, f.x) + jitter * 6.0;
		float petals = step(r, 0.16 + 0.08 * cos(a * 5.0));
		float centre = step(r, 0.06);
		float leaf = step(length(vec2(f.x * 0.7 + 0.25, f.y * 1.8 - 0.1)), 0.14) * step(0.5, jitter);
		c = col_a.rgb;
		c = mix(c, col_c.rgb, leaf);
		c = mix(c, col_b.rgb, petals * step(0.15, hash(id + 1.0)));
		c = mix(c, vec3(0.97, 0.82, 0.3), centre * petals * step(0.15, hash(id + 1.0)));
		c *= 1.0 + grain * 0.04;
	} else if (kind == 7) {
		// polka dots (headscarf): dots of radius prm.y on a prm.x grid, with a thin border stripe
		float cell = prm.x > 0.0 ? prm.x : 0.042;
		vec2 g = q / cell;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		float r = length(fract(g) - 0.5);
		float rad = prm.y > 0.0 ? prm.y : 0.19;
		c = mix(col_a.rgb, col_b.rgb, smoothstep(rad, rad - 0.03, r));
		c *= 1.0 + grain * 0.05;
	} else if (kind == 8) {
		// tweed / wool coat: flecks of two other colours on a base
		float f1 = step(0.82, vnoise(q * 160.0));
		float f2 = step(0.86, vnoise(q * 210.0 + 11.0));
		c = mix(col_a.rgb, col_b.rgb, f1);
		c = mix(c, col_c.rgb, f2);
		c *= 1.0 + grain * 0.1;
	} else if (kind == 9) {
		// alien skin: dark leathery plates, bioluminescent veins following noise contours, pulsing
		float n1 = vnoise(q * 14.0 + vec2(0.0, TIME * 0.05));
		float n2 = vnoise(q * 34.0);
		float vein = smoothstep(0.045, 0.0, abs(n1 - 0.5)) * glow;
		float plate = smoothstep(0.03, 0.0, abs(n2 - 0.5)) * 0.5;
		c = mix(col_a.rgb, col_c.rgb, vnoise(q * 50.0) * 0.5);
		c *= 1.0 - plate * 0.5;
		float pulse = 0.65 + 0.35 * sin(TIME * 2.2 + q.y * 9.0);
		emit = col_b.rgb * vein * pulse * 1.6;
		c = mix(c, col_b.rgb * 0.5, vein * 0.5);
	} else if (kind == 10) {
		// corduroy: vertical wales (width ~3 mm) with a velvety sheen
		float w = fract(q.x / 0.0032);
		float wale = smoothstep(0.0, 0.35, w) * smoothstep(1.0, 0.65, w);
		c = mix(col_b.rgb, col_a.rgb, wale);
		c *= 1.0 + grain * 0.04;
	} else if (kind == 11) {
		// leather: pebbled surface and darker creases
		vec2 g = q * 120.0;
		float cell = length(fract(g) - 0.5);
		float peb = smoothstep(0.1, 0.5, cell);
		c = mix(col_a.rgb * 1.08, col_b.rgb, peb * 0.55);
		c *= 1.0 + (vnoise(q * 12.0) - 0.5) * 0.18;
	} else if (kind == 12) {
		// horizontal stripes (sailor top / scarf): prm.x stripe height in metres
		float s = prm.x > 0.0 ? prm.x : 0.05;
		c = mix(col_a.rgb, col_b.rgb, step(0.5, fract(q.y / s)));
		c *= 1.0 + grain * 0.05;
	} else if (kind == 13) {
		// cotton apron / housecoat: fine weave with a hem seam and tiny printed diamonds
		float wv = 0.5 * (step(0.5, fract(q.x / 0.004)) + step(0.5, fract(q.y / 0.004)));
		c = col_a.rgb * (0.96 + 0.06 * wv);
		vec2 g = q / 0.06;
		vec2 f = abs(fract(g) - 0.5);
		float dia = step(f.x + f.y, 0.12);
		c = mix(c, col_b.rgb, dia * 0.8);
	} else if (kind == 14) {
		// hair: fine strands running along v, with highlights
		float strand = vnoise(vec2(q.x * 260.0, q.y * 18.0));
		c = col_a.rgb * (0.78 + 0.5 * strand);
		c += col_b.rgb * smoothstep(0.78, 0.95, strand) * 0.25;
	} else if (kind == 15) {
		// skin: faint pores and warm variation
		c = col_a.rgb * (1.0 + (vnoise(q * 220.0) - 0.5) * 0.04) * mix(vec3(1.0), col_b.rgb, vnoise(q * 9.0) * 0.35);
	} else if (kind == 17) {
		// painted texture (face): sampled with the model's own 0..1 UVs, softly shaded by the toon light
		c = texture(tex, UV).rgb;
	} else if (kind == 16) {
		// armour plate / chitin: brushed highlight bands and rivets
		c = col_a.rgb * (0.85 + 0.3 * vnoise(vec2(q.x * 60.0, q.y * 4.0)));
		float rv = smoothstep(0.2, 0.1, length(fract(q / 0.07) - 0.5));
		c = mix(c, col_c.rgb, rv * 0.7);
		emit = col_b.rgb * step(0.985, vnoise(q * 30.0)) * glow;
	}
	c = mix(c, vec3(1.0), flash);
	ALBEDO = c;
	EMISSION = emit + vec3(flash);
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.06, ndl) * 0.6 + smoothstep(0.5, 0.58, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.6;
	if (sheen > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float s = pow(max(dot(NORMAL, h), 0.0), 40.0);
		SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.35, 0.5, s) * sheen * step(0.0, ndl);
	}
}
