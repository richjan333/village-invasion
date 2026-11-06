shader_type sky;
// The flight's sky: the day gradient of FlightLevel, which from the clouds on gives way to space (dark gradient, stars, the planet's limb below).
uniform vec3 top_color : source_color = vec3(0.36, 0.55, 0.82);
uniform vec3 horizon_color : source_color = vec3(0.86, 0.8, 0.72);
uniform vec3 ground_color : source_color = vec3(0.7, 0.68, 0.6);
uniform float space : hint_range(0.0, 1.0) = 0.0;
uniform vec3 planet_dir = vec3(0.0, -1.0, -0.3);
uniform float planet_size = 0.95;      // angular radius, radians

float h13(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h13(i), h13(i + vec3(1, 0, 0)), f.x), mix(h13(i + vec3(0, 1, 0)), h13(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h13(i + vec3(0, 0, 1)), h13(i + vec3(1, 0, 1)), f.x), mix(h13(i + vec3(0, 1, 1)), h13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = d.y;
	vec3 day = up > 0.0 ? mix(horizon_color, top_color, pow(clamp(up, 0.0, 1.0), 0.5)) : mix(horizon_color, ground_color, smoothstep(0.0, 0.4, -up));
	vec3 dark = mix(vec3(0.02, 0.03, 0.08), vec3(0.003, 0.005, 0.016), smoothstep(-0.3, 0.7, up));
	vec3 col = mix(day, dark, space);
	// stars: a hashed grid, each cell has at most one, twinkling a little
	vec3 sd = d * 220.0;
	vec3 cell = floor(sd);
	float r = h13(cell);
	vec3 fr = fract(sd) - 0.5;
	float star = step(0.975, r) * smoothstep(0.32, 0.0, length(fr)) * (0.55 + 0.45 * sin(TIME * (1.0 + r * 4.0) + r * 40.0));
	float far = step(0.99, h13(cell + 7.0)) * smoothstep(0.5, 0.0, length(fr));
	col += vec3(0.85, 0.9, 1.0) * (star + far * 0.6) * space;
	// the planet below
	vec3 pc = normalize(planet_dir);
	float c = dot(d, pc);
	float ang = acos(clamp(c, -1.0, 1.0));
	if (space > 0.001) {
		if (ang < planet_size) {
			vec3 t = d - pc * c;
			vec3 right = normalize(cross(pc, vec3(0.0, 1.0, 0.0)));
			vec3 upv = cross(right, pc);
			vec2 q = vec2(dot(t, right), dot(t, upv)) / sin(planet_size);
			float z = sqrt(max(1.0 - dot(q, q), 0.0));
			vec3 p = vec3(q.x, q.y, z) * 3.2 + vec3(TIME * 0.015, 0.0, 0.0);
			float n = vnoise(p) * 0.6 + vnoise(p * 2.3) * 0.3 + vnoise(p * 5.1) * 0.1;
			vec3 land = mix(vec3(0.05, 0.2, 0.5), vec3(0.2, 0.42, 0.2), smoothstep(0.5, 0.56, n));
			float cl = vnoise(p * 2.6 + vec3(7.0)) * 0.7 + vnoise(p * 6.0) * 0.3;
			land = mix(land, vec3(0.95), smoothstep(0.55, 0.78, cl) * 0.8);
			float fres = pow(1.0 - z, 2.2);
			vec3 planet = land * (0.55 + 0.45 * z) + vec3(0.25, 0.55, 1.0) * fres * 0.8;
			col = mix(col, planet, space);
		} else {
			// the thin blue haze of the atmosphere just outside the limb
			float glow = exp(-(ang - planet_size) * 26.0);
			col += vec3(0.2, 0.5, 1.0) * glow * 0.9 * space;
		}
	}
	COLOR = col;
}
