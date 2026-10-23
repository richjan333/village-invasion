// One breeze for every plant in the game (part 1 gardens, part 2 fields / forest / JZD, MultiMesh or not).
// A pure function of world position and TIME: no script, no global uniform, so grass, bushes and trees that
// stand next to each other always lean together, and gusts roll across the scene along +X (screen right).
//
// Usage in vertex():   VERTEX += wind_local(MODEL_MATRIX, VERTEX, flex, TIME);
//   flex ~ 1.0 grass tufts / reeds, 0.5 bushes and hedges, 0.25 tree crowns; trunks skip the call.
// `h` is the height above the instance origin (for a mesh baked at the world origin: above the ground, y = 0),
// so put a plant's origin at its foot. At the strongest gust a tip leans about flex * 15 % of its height,
// less for tall plants: grass ~15 %, a 1 m bush ~7 cm, a 10 m crown ~17 cm.

float wind_gust(vec3 wp, float t) {
	float g = 0.55 + 0.25 * sin(wp.x * 0.045 - t * 0.9) + 0.20 * sin(wp.x * 0.11 + wp.z * 0.07 - t * 1.7);
	return clamp(g, 0.0, 1.0);
}

// World-space offset of a point `wp`, `h` metres above its plant's foot at `anchor`: the whole plant shares
// the gust and sway of its anchor (no twisting), only the leaf shiver varies point by point.
vec3 wind_offset(vec3 wp, vec3 anchor, float h, float flex, float t) {
	float hh = clamp(h, 0.0, 14.0);
	float g = wind_gust(anchor, t);
	float sway = 0.6 * sin(t * 1.6 + anchor.x * 0.35 + anchor.z * 0.21) + 0.25 * sin(t * 2.7 + anchor.x * 0.9 + anchor.z * 0.4);
	float flutter = sin(t * 9.0 + dot(wp, vec3(3.1, 2.3, 4.7)));
	float rel = flex * 0.15 / (1.0 + 0.12 * hh);           // taller plants are relatively stiffer
	float reach = hh * rel * (hh / (hh + 0.04));           // the very root stays put
	vec3 off = vec3(0.0);
	off.x = reach * g * (0.5 + 0.5 * sway);               // the breeze blows towards +X
	off.z = reach * g * 0.18 * sway;
	off += vec3(0.6, 0.3, 0.6) * flutter * 0.08 * reach * g;   // leaves and blades shiver
	off.y = -0.5 * off.x * off.x / max(hh, 0.05);         // keep the length: tips dip a little as they lean
	return off;
}

vec3 wind_local(mat4 model, vec3 v, float flex, float t) {
	vec3 wp = (model * vec4(v, 1.0)).xyz;
	vec3 foot = model[3].xyz;
	vec3 anchor = dot(foot, foot) > 1e-4 ? foot : vec3(wp.x, 0.0, wp.z);   // baked at the world origin: per point
	vec3 off = wind_offset(wp, anchor, wp.y - foot.y, flex, t);
	return inverse(mat3(model)) * off;
}
