// What clothes are made of (K-32). `m` = metres on the cloth, y down. The same on a body, on a hook and folded.
uniform int weave = 0;                    // KvWardrobe: waxed, plastic, wool, quilt, tarpaulin, cotton, rubber, knit, straw, hard, storm
uniform vec3 second : source_color = vec3(0.1);
uniform float check = 0.0;                // m from one stripe to the next, 0 = one colour

struct Weave {
	vec3 colour;
	float rough;                          // when dry
	vec2 rise;                            // slope
	float drinks;                         // 0: water stands on it in drops and it shines. 1: it soaks, darkens and hangs
};

float weave_line(float at, float every, float thick) {
	float soft = max(fwidth(at), 0.0004);
	float q = abs(fract(at / every + 0.5) - 0.5) * every;
	return (1.0 - smoothstep(thick - soft, thick + soft, q)) * clamp(1.5 - soft * 2.0 / every, 0.0, 1.0);
}

// The Rainkeeper's coat (K-54): silver thread. Rain falls in broken lines, thicker the lower; from the hem three rows of waves rise and roll
// over, each in the gaps of the one before. `m.y` = metres below the neck.
float storm_thread(vec2 m) {
	float thread = 0.0;
	float col = floor(m.x / 0.017);
	float r = coat_hash(vec2(col, 3.0));
	float x = (fract(m.x / 0.017) - 0.5) * 0.017 + (r - 0.5) * 0.009;
	float seg = m.y / (0.10 + 0.10 * r) + r * 7.0;
	float here = step(0.33, m.y) * step(coat_hash(vec2(col, floor(seg))), 0.10 + 0.50 * smoothstep(0.35, 1.0, m.y)) * smoothstep(0.02, 0.10, fract(seg)) * smoothstep(0.85, 0.75, fract(seg));
	float soft = max(fwidth(m.x), 0.0004);
	thread = (1.0 - smoothstep(0.0006, 0.0006 + soft, abs(x))) * here * clamp(0.0022 / soft, 0.25, 1.0);
	for (int i = 0; i < 3; i++) {                                         // the lowest row lies on top
		float every = 0.170 - 0.022 * float(i);
		float base = 0.955 + 0.082 * float(i);
		float gx = m.x / every + 0.5 * float(i);
		vec2 p = vec2((fract(gx) - 0.5) * every, m.y - base);
		float big = (0.030 + 0.026 * coat_hash(vec2(floor(gx), float(i)))) * (1.0 + 0.12 * float(i));
		p.y += 0.010 * coat_hash(vec2(floor(gx), 9.0 + float(i)));
		float far = length(p);
		float swell = 0.020 + 0.040 * smoothstep(0.03, 0.075, abs(p.x));  // where the heads stand, and the water between them
		bool in_head = far < big;
		if (in_head || p.y > swell * 0.6) {
			float turn = atan(p.y, p.x) / 6.28318;
			float w = in_head ? far / 0.0098 - turn * (coat_hash(vec2(floor(gx), 5.0)) > 0.5 ? 1.0 : -1.0) : (far - big) / 0.0098 + 0.5;
			float q = abs(fract(w + 0.5) - 0.5) * 0.0098;
			float s2 = max(fwidth(m.x) + fwidth(m.y), 0.0005) * 0.7;
			float lines = (1.0 - smoothstep(0.0006, 0.0006 + s2, q)) * clamp(0.0016 / s2, 0.30, 0.85);
			lines = max(lines, 1.0 - smoothstep(0.0011, 0.0011 + s2, abs(far - big)));
			thread = lines;
		}
	}
	return thread;
}

Weave weave_at(vec2 m, float near, vec3 dye_) {
	float worn = coat_noise(m * 23.0) * 0.6 + coat_noise(m * 90.0) * 0.4;
	Weave w = Weave(dye_ * mix(0.82, 1.22, worn), mix(0.80, 0.68, worn), vec2((coat_noise(m * 34.0) - 0.5) * 0.28), 0.0);
	if (check > 0.0) {                                                    // woven stripes both ways: where they cross it is full colour
		vec2 s = vec2(weave_line(m.x, check, check * 0.16), weave_line(m.y, check, check * 0.16));
		vec2 fine = vec2(weave_line(m.x + check * 0.5, check, check * 0.03), weave_line(m.y + check * 0.5, check, check * 0.03));
		w.colour = mix(w.colour, second * mix(0.85, 1.15, worn), clamp((s.x + s.y) * 0.5 + (fine.x + fine.y) * 0.45, 0.0, 1.0));
	}
	if (weave == 1) {                                                     // plastic: small hard creases that catch every lamp
		vec2 q = m * vec2(13.0, 17.0);
		float a = coat_noise(q), b = coat_noise(q + vec2(0.35, 0.0)), c = coat_noise(q + vec2(0.0, 0.35));
		w.rise = vec2(a - b, a - c) * 1.5;
		w.colour = dye_ * mix(0.88, 1.12, a);
		w.rough = 0.26;
	} else if (weave == 2) {                                              // wool: matt, a hair on everything, twill close by
		float twill = weave_line(m.x + m.y, 0.0042, 0.0009) * near;
		w.colour *= mix(1.0, 0.80, twill) * mix(0.86, 1.10, coat_noise(m * 260.0));
		w.rough = 0.97;
		w.rise *= 0.8;
		w.drinks = 0.75;
	} else if (weave == 3) {                                              // quilt: fat tubes, tight at the seams
		float t = fract(m.y / 0.078);
		float fat = sin(3.14159 * t);
		w.colour *= mix(0.42, 1.06, sqrt(fat));
		w.rise += vec2((coat_noise(m * vec2(38.0, 12.0)) - 0.5) * 0.7 * (1.0 - fat), -cos(3.14159 * t) * 0.85);
		w.rough = 0.72;
		w.drinks = 0.6;
	} else if (weave == 4) {                                              // tarpaulin: woven ribbons under plastic, old folds in squares
		float grid = max(weave_line(m.x, 0.0052, 0.0007), weave_line(m.y, 0.0052, 0.0007)) * near;
		float old = max(weave_line(m.x + 0.11, 0.31, 0.004), weave_line(m.y + 0.07, 0.27, 0.004));
		w.colour = mix(w.colour * (1.0 - 0.25 * grid), vec3(dot(w.colour, vec3(0.4))) + 0.10, old * 0.7);
		w.rise = vec2(weave_line(m.x + 0.11, 0.31, 0.012), weave_line(m.y + 0.07, 0.27, 0.012)) * 0.5 + (coat_noise(m * 15.0) - 0.5) * 0.35;
		w.rough = 0.42;
	} else if (weave == 5) {                                              // cotton
		w.colour *= mix(1.0, 0.90, max(weave_line(m.x, 0.0024, 0.0004), weave_line(m.y, 0.0024, 0.0004)) * near);
		w.rough = 0.92;
		w.rise *= 0.7;
		w.drinks = 1.0;
	} else if (weave == 6) {                                              // rubber: smooth, dusty in the folds
		w.colour = dye_ * mix(0.92, 1.10, worn) + 0.012 * worn;
		w.rough = mix(0.46, 0.34, worn);
		w.rise *= 0.5;
	} else if (weave == 7) {                                              // knit: ribs with stitches, stripes in the second colour
		float rib = abs(fract(m.x / 0.0105) - 0.5) * 2.0;
		float stitch = abs(fract(m.y / 0.0062 + rib * 0.5) - 0.5) * 2.0;
		w.colour *= mix(0.55, 1.10, sqrt(rib)) * mix(1.0, 0.85, stitch * near);
		w.rise = vec2(sign(fract(m.x / 0.0105) - 0.5) * (1.0 - rib) * 0.9, (stitch - 0.5) * 0.5 * near);
		w.rough = 0.98;
		w.drinks = 0.8;
	} else if (weave == 8) {                                              // straw, plaited
		vec2 g = floor(m / 0.0075);
		float over = mod(g.x + g.y, 2.0);
		vec2 f = fract(m / 0.0075) - 0.5;
		w.colour *= mix(0.72, 1.12, over) * mix(0.80, 1.15, coat_hash(g)) * mix(1.0, 0.6, smoothstep(0.36, 0.5, max(abs(f.x), abs(f.y))));
		w.rise = mix(vec2(f.x, 0.0), vec2(0.0, f.y), over) * 1.3 * near;
		w.rough = 0.78;
		w.drinks = 0.4;
	} else if (weave == 9) {                                              // a helmet's shell, scratched
		w.colour = dye_ * mix(0.94, 1.05, worn) * (1.0 - 0.35 * smoothstep(0.70, 0.86, coat_noise(m * vec2(150.0, 31.0))));
		w.rough = 0.30;
		w.rise *= 0.15;
	} else if (weave == 10) {                                             // oiled hide, sewn with silver thread
		float fold = coat_noise(m * vec2(7.0, 5.0));
		w.colour = dye_ * mix(0.70, 1.25, fold) * mix(0.88, 1.10, coat_noise(m * 190.0));
		w.rough = mix(0.62, 0.46, fold);
		float t = storm_thread(m) * smoothstep(0.12, 0.42, coat_noise(m * vec2(31.0, 23.0)) + 0.18);      // rubbed off here and there
		float twist = 0.80 + 0.35 * sin((m.x + m.y) * 2600.0) * near;
		w.colour = mix(w.colour, second * twist, t);
		w.rough = mix(w.rough, 0.34, t);
		w.rise = mix(w.rise, vec2(0.0), t);
	}
	return w;
}
