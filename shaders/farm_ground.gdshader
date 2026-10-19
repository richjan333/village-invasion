shader_type spatial;
render_mode specular_disabled;
// Farmyard floor in world xz: trodden mud, straw, gravel, wheel ruts and wet puddles that catch the sky.
// Same banded toon light as soil.gdshader so it sits next to the other part-2 materials.

uniform vec4 mud : source_color = vec4(0.26, 0.28, 0.27, 1.0);
uniform vec4 straw : source_color = vec4(0.52, 0.46, 0.30, 1.0);
uniform vec4 wet : source_color = vec4(0.12, 0.17, 0.24, 1.0);
uniform float lane_z = -0.7;       // centre of the walking lane (concrete road is laid over it separately)

varying vec3 wpos;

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
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float broad = vnoise(p * 0.07) * 0.6 + vnoise(p * 0.23) * 0.4;
	float fine = vnoise(p * 2.1);
	vec3 c = mix(mud.rgb, straw.rgb, smoothstep(0.55, 0.8, broad) * 0.7);
	c *= 0.9 + fine * 0.22;
	// Parallel wheel ruts on both sides of the lane, broken by noise.
	float rut = 0.0;
	for (int i = 0; i < 2; i++) {
		float zc = lane_z + (i == 0 ? 3.9 : -4.6);
		float d = abs(p.y - zc - (vnoise(vec2(p.x * 0.15, float(i) * 9.0)) - 0.5) * 0.9);
		rut = max(rut, (1.0 - smoothstep(0.12, 0.42, d)) * smoothstep(0.35, 0.5, vnoise(vec2(p.x * 0.4, float(i) * 3.1))));
	}
	c = mix(c, c * 0.55, rut * 0.8);
	// Puddles gather in the ruts and the low patches.
	float pud = smoothstep(0.7, 0.76, vnoise(p * 0.45 + 31.0)) * 0.5 + rut * 0.3;
	pud = clamp(pud, 0.0, 1.0);
	// Pebbles.
	float peb = step(0.992, hash(floor(p * 5.0)));
	c = mix(c, c * 1.45, peb * 0.5);
	vec3 sky = vec3(0.30, 0.22, 0.30);   // a hint of the dusk horizon in the water
	vec3 water = mix(wet.rgb, sky, pow(1.0 - clamp(dot(normalize(VIEW), vec3(0.0, 1.0, 0.0)), 0.0, 1.0), 2.0) * 0.3);
	ALBEDO = mix(c, water, pud * 0.75);
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.06, ndl) * 0.6 + smoothstep(0.5, 0.58, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.6;
}
