shader_type spatial;
render_mode specular_disabled;
// Toon soil: speckles, pebbles and faint horizontal bedding derived from world position.

uniform vec4 albedo : source_color = vec4(0.4, 0.25, 0.2, 1.0);
uniform float grain = 0.16;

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
	vec2 p = wpos.xy;
	float n = vnoise(p * vec2(1.6, 4.0)) * 0.6 + vnoise(p * 7.0) * 0.4;
	float speck = step(0.985, hash(floor(p * 6.0)));
	float pebble = step(0.997, hash(floor(p * 2.0 + 17.0)));
	vec3 c = albedo.rgb * (1.0 + (n - 0.5) * grain * 1.2);
	c = mix(c, c * 1.25, speck * 0.4);
	c = mix(c, c * 0.6, pebble * 0.6);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(0.0, 0.06, ndl) * 0.6 + smoothstep(0.5, 0.58, ndl) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * band / PI * 1.6;
}
