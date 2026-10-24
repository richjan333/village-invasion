shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, blend_mix, depth_draw_opaque;
// Small signs of life on the panel blocks of the estate (scripts/part2/zones/mech_life.gd): one MultiMesh of unit quads per block,
// laid over the recessed window panes and loggias of the refined panelak models. Everything is drawn from TIME in this shader,
// the CPU never touches the instances after they are placed. Rows that are "off" are discarded, so the model's own windows show.
// INSTANCE_CUSTOM = (kind, phase, period s, share of time lit / on). Kinds:
//  0 lit room: a lamp behind curtains, now and then somebody stands up in it and sits down again
//  1 blue TV: flickering scenes, the back of a viewer's head
//  2 curtain that is pulled aside for a moment (somebody looks at the saucers), discarded otherwise
//  3 loggia door that opens and closes: a warm room behind the leaf
//  4 rug hung over the railing and beaten (swings from its top edge with the person's arms, see ambient_figure.gdshaderinc mode 19)
//  5 watering can with drops (mode 20), 6 cigarette: ember and a wisp of smoke (mode 18)

uniform vec3 lamp : source_color = vec3(1.0, 0.72, 0.4);
uniform vec3 curtain : source_color = vec3(0.86, 0.8, 0.66);

varying vec4 v_cu;
varying vec2 v_uv;
varying float v_kind;

float h1(float p) {
	return fract(sin(p * 12.9898) * 43758.5453);
}

float blob(vec2 p, vec2 c, vec2 r) {
	vec2 d = (p - c) / r;
	return 1.0 - smoothstep(0.85, 1.0, dot(d, d));
}

void vertex() {
	v_cu = INSTANCE_CUSTOM;
	v_kind = floor(INSTANCE_CUSTOM.x + 0.5);
	v_uv = vec2(UV.x, 1.0 - UV.y);
	if (v_kind > 3.5 && v_kind < 4.5) {
		// the rug: pivots about its top edge, computed in the metres of the instance
		vec2 sc = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
		float ph = fract(INSTANCE_CUSTOM.y);
		float cyc = mod(TIME * 0.5 + ph * 7.0, 1.0);
		float beat = smoothstep(0.1, 0.2, cyc) * (1.0 - smoothstep(0.7, 0.8, cyc));
		float w = sin(TIME * 7.0 + ph * 6.2831);
		float a = beat * 0.3 * w + 0.03 * sin(TIME * 1.3 + ph * 9.0);
		vec2 p = vec2(VERTEX.x * sc.x, (VERTEX.y - 0.5) * sc.y);
		p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
		VERTEX = vec3(p.x / sc.x, p.y / sc.y + 0.5, beat * w * 0.25 * (0.5 - VERTEX.y) * sc.y / sc.x);
	}
}

void fragment() {
	vec4 cu = v_cu;
	int kind = int(v_kind + 0.5);
	float ph = fract(cu.y);
	float period = max(cu.z, 0.5);
	vec2 p = v_uv;
	vec3 col = vec3(0.0);
	float alpha = 1.0;
	if (kind == 0) {
		float slot = floor(TIME / period + cu.y * 7.0);
		if (step(h1(slot * 1.37 + cu.y * 91.0), cu.w) < 0.5) {
			discard;
		}
		// lamp behind a net curtain: brighter in the middle, cream curtains hanging at both sides
		float centre = 1.0 - 0.5 * length((p - vec2(0.5, 0.55)) * vec2(1.0, 1.1));
		col = lamp * (0.8 + 0.5 * centre);
		float sway = 0.012 * sin(TIME * 0.8 + cu.y * 20.0);
		float side = max(1.0 - smoothstep(0.1 + sway, 0.16 + sway, p.x), smoothstep(0.84 - sway, 0.9 - sway, p.x));
		col = mix(col, curtain * 0.9, side * 0.75);
		// somebody in the window: stands up out of the sill, stays a while, sits down again
		float pp = period * 0.5;
		float pslot = floor(TIME / pp + cu.y * 3.0);
		float pf = fract(TIME / pp + cu.y * 3.0);
		float show = step(h1(pslot * 2.17 + cu.y * 17.0), 0.6);
		float rise = smoothstep(0.0, 0.12, pf) * (1.0 - smoothstep(0.82, 0.95, pf));
		float px = 0.3 + 0.4 * h1(pslot * 3.1 + cu.y) + 0.04 * sin(TIME * 0.5 + cu.y * 11.0);
		float lift = (1.0 - rise) * 0.55;
		float head = blob(p, vec2(px, 0.6 - lift), vec2(0.12, 0.15));
		float body = blob(p, vec2(px, 0.2 - lift), vec2(0.27, 0.27));
		float person = max(head, body) * show * step(0.02, rise);
		col = mix(col, vec3(0.13, 0.09, 0.14), person * 0.92);
	} else if (kind == 1) {
		float slot = floor(TIME / period + cu.y * 5.0);
		if (step(h1(slot * 1.91 + cu.y * 53.0), max(cu.w, 0.6)) < 0.5) {
			discard;
		}
		float cut = floor(TIME * 0.6 + cu.y * 13.0);
		float level = 0.42 + 0.36 * h1(cut * 3.3);
		float flick = 0.74 + 0.26 * h1(floor(TIME * 9.0 + cu.y * 50.0) * 1.7);
		vec3 hue = mix(vec3(0.22, 0.42, 1.0), vec3(0.5, 0.75, 1.0), h1(cut * 7.1));
		if (h1(cut * 5.3) > 0.82) {
			hue = vec3(0.95, 0.55, 0.75);
		}
		float centre = 1.0 - 0.45 * length((p - 0.5) * 1.3);
		col = hue * level * flick * (0.7 + 0.4 * centre) * 1.05;
		float hx = 0.3 + 0.4 * fract(cu.y * 3.7);
		float head = max(blob(p, vec2(hx, 0.1), vec2(0.13, 0.17)), blob(p, vec2(hx, -0.08), vec2(0.3, 0.26)));
		col = mix(col, vec3(0.05, 0.05, 0.1), head * 0.9 * step(0.35, fract(cu.y * 5.1)));
	} else if (kind == 2) {
		float cyc = mod(TIME + ph * period * 3.0, period);
		float dur = 1.9;
		float tw = cyc < dur ? sin(cyc / dur * 3.14159) : 0.0;
		if (tw < 0.03) {
			discard;
		}
		float x = fract(cu.y * 5.0) > 0.5 ? p.x : 1.0 - p.x;
		float hem = 0.04 + tw * 0.46 + 0.02 * sin(p.y * 9.0 + TIME * 5.0) * tw;
		if (x < hem) {
			col = curtain * (0.82 + 0.1 * sin(x * 70.0));
		} else if (tw > 0.45 && x < hem + 0.34) {
			// a face in the gap between the curtain and the frame
			float fx = hem + 0.17;
			float f = max(blob(vec2(x, p.y), vec2(fx, 0.52), vec2(0.13, 0.17)), blob(vec2(x, p.y), vec2(fx, 0.1), vec2(0.17, 0.22)));
			if (f < 0.5) {
				discard;
			}
			col = vec3(0.14, 0.1, 0.12);
		} else {
			discard;
		}
	} else if (kind == 3) {
		float cyc = mod(TIME + ph * period * 5.0, period);
		float u = cyc / period;
		float open = smoothstep(0.55, 0.64, u) * (1.0 - smoothstep(0.86, 0.95, u));
		if (open < 0.02) {
			discard;
		}
		// hinged on the left and opening inwards: seen from the front the leaf narrows to a sliver, the lit room shows beside it
		float lw = mix(1.0, 0.12, open);
		if (p.x < lw) {
			col = vec3(0.8, 0.75, 0.65) * (0.8 + 0.2 * p.y);
		} else {
			col = lamp * (0.7 + 0.5 * (1.0 - p.y));
		}
	} else if (kind == 4) {
		// a striped rug with a border and a fringe
		float border = step(p.x, 0.045) + step(0.955, p.x) + step(p.y, 0.04) + step(0.94, p.y);
		float stripe = step(0.5, fract(p.y * 5.0));
		vec3 a = vec3(0.62, 0.16, 0.14);
		vec3 b = vec3(0.17, 0.2, 0.42);
		col = mix(mix(a, b, stripe), vec3(0.9, 0.8, 0.55), clamp(border, 0.0, 1.0));
		if (p.y < 0.04 && fract(p.x * 14.0) > 0.55) {
			discard;
		}
	} else if (kind == 5) {
		// the can: a tilted bucket with a spout, and drops falling from the rose
		vec2 q = p - vec2(0.3, 0.55);
		float c = cos(0.5);
		float s = sin(0.5);
		vec2 r = vec2(q.x * c - q.y * s, q.x * s + q.y * c);
		float body = step(abs(r.x), 0.12) * step(abs(r.y), 0.1);
		float spout = step(abs(r.y - 0.02 + (r.x - 0.12) * 0.2), 0.025) * step(0.0, r.x - 0.1) * step(r.x, 0.34);
		float handle = step(abs(length(r - vec2(-0.12, 0.03)) - 0.09), 0.018) * step(r.x, -0.1);
		float alive = max(body, max(spout, handle));
		col = vec3(0.46, 0.6, 0.7) * (0.85 + 0.3 * r.y);
		float drops = 0.0;
		for (int i = 0; i < 4; i++) {
			float f = fract(TIME * 1.4 + float(i) * 0.25 + ph);
			vec2 d = vec2(0.64 + 0.015 * float(i % 2), 0.38 - f * 0.4);
			drops = max(drops, 1.0 - smoothstep(0.012, 0.022, length((p - d) * vec2(1.0, 0.7))));
		}
		col = mix(col, vec3(0.6, 0.8, 1.0), step(0.5, drops));
		if (max(alive, drops) < 0.5) {
			discard;
		}
	} else {
		// kind 6: the ember of a cigarette, brighter on a drag, and a thin wisp of smoke drifting right with the breeze
		float drag = pow(max(sin(TIME * 0.9 + ph * 20.0), 0.0), 3.0);
		vec2 e = p - vec2(0.2, 0.2);
		float glow = 1.0 - smoothstep(0.0, 0.16, length(e * vec2(1.0, 0.9)));
		float smoke = 0.0;
		for (int i = 0; i < 5; i++) {
			float f = fract(TIME * 0.22 + float(i) * 0.2 + ph);
			vec2 c = vec2(0.2 + f * 0.35 + 0.04 * sin(f * 9.0 + float(i)), 0.26 + f * 0.7);
			smoke = max(smoke, (1.0 - smoothstep(0.02, 0.05 + f * 0.07, length(p - c))) * (1.0 - f) * 0.5);
		}
		col = mix(vec3(0.8, 0.8, 0.84), vec3(1.0, 0.45, 0.12) * (1.6 + drag * 2.0), glow);
		alpha = max(smoke * 0.55, glow * (0.7 + 0.3 * drag));
		if (alpha < 0.03) {
			discard;
		}
	}
	ALBEDO = col;
	ALPHA = alpha;
}
