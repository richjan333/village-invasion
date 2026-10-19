shader_type spatial;
render_mode unshaded;
// Czechoslovak TV test card ("monoskop"): circle and grid, corner discs, grey ramp and a
// rolling hum bar with a little noise, all in the local XY plane of the screen mesh.

uniform vec2 half_size = vec2(0.25, 0.19);
uniform vec2 centre = vec2(0.0);
uniform float strength = 1.0;
uniform float seed = 0.0;

varying vec2 lp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	lp = (VERTEX.xy - centre) / half_size;   // -1 .. 1 across the screen
}

void fragment() {
	vec2 p = lp;
	float aspect = half_size.x / half_size.y;
	vec2 q = vec2(p.x * aspect, p.y);
	vec3 c = vec3(0.42);
	// fine grid
	vec2 g = abs(fract(q * 3.5) - 0.5);
	c = mix(c, vec3(0.78), step(0.46, max(g.x, g.y)) * 0.8);
	// big circle with cross
	float r = length(q);
	c = mix(c, vec3(0.92), smoothstep(0.02, 0.0, abs(r - 0.78)));
	c = mix(c, vec3(0.92), step(abs(p.x), 0.012) + step(abs(p.y), 0.02));
	// corner discs
	for (int i = 0; i < 4; i++) {
		vec2 cc = vec2(i % 2 == 0 ? -0.82 : 0.82, i < 2 ? -0.78 : 0.78);
		float d = length((p - cc) * vec2(aspect, 1.0));
		c = mix(c, vec3(0.1), step(d, 0.14));
		c = mix(c, vec3(0.9), step(d, 0.07));
	}
	// grey-scale ramp at the bottom and a black/white bar at the top
	if (p.y < -0.52 && p.y > -0.72 && abs(p.x) < 0.6) {
		c = vec3(floor((p.x + 0.6) / 1.2 * 8.0) / 7.0);
	}
	if (p.y > 0.48 && p.y < 0.66 && abs(p.x) < 0.6) {
		c = vec3(step(0.5, fract((p.x + 0.6) * 5.0)));
	}
	// scanlines, rolling hum bar, noise and a gentle flicker
	c *= 0.86 + 0.14 * sin(UV.y * 260.0);
	c += 0.14 * smoothstep(0.1, 0.0, abs(fract(p.y * 0.5 + TIME * 0.15 + seed) - 0.5) - 0.18);
	c += (hash(floor(p * 90.0) + floor(TIME * 24.0)) - 0.5) * 0.12;
	c *= 0.96 + 0.04 * sin(TIME * 60.0 + seed);
	ALBEDO = c * strength;
}
