// Looks of guns (K-49, chapter 65), drawn by formula: no picture is stored. Included by kv_gun.gdshader when KV_LOOK is set.
// A pattern gives two masks. Painted: colour a, b where the first is, c where the second is. Carved: the first is cut into the
// surface, the second is metal laid into it. Where a thing lies on the gun is CUSTOM1: its place at rest, so nothing swims
// when a slide or a magazine moves.
uniform int look_grade = 0;                 // 1 painted, 2 carved, 4 turning (chapter 67 has the Living ones: bodies of their own)
uniform int look_pattern = 0;
uniform vec3 look_a : source_color = vec3(0.1, 0.2, 0.4);
uniform vec3 look_b : source_color = vec3(0.8, 0.7, 0.5);
uniform vec3 look_c : source_color = vec3(0.6, 0.1, 0.05);
uniform float look_scale = 1.0;
uniform float look_rough = 0.5;
uniform vec3 look_on = vec3(1.0);           // how much of it on steel, on wood and leather, on rubber and plastic
uniform float look_deep = 0.0006;           // m: how deep it is cut, how thick it lies
uniform int look_turns = 0;                // 1 salt, 2 moss, 3 gold seams, 4 cinder
instance uniform float deed : hint_range(0.0, 1.0), instance_index(7) = 0.0;      // the turning ones: how much was done tonight

varying vec3 rest;

vec2 dice2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// 1 inside, 0 outside, as sharp as a dot of the screen allows
float inside(float d, float px) {
	return 1.0 - smoothstep(-px, px, d);
}

float line(float d, float half_wide, float px) {
	return inside(abs(d) - half_wide, px) * min(1.0, half_wide / px + 0.15);
}

float soft(vec2 p) {                              // hills without any small stones: for lines that must be calm
	vec2 at = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(dice(at), dice(at + vec2(1.0, 0.0)), f.x), mix(dice(at + vec2(0.0, 1.0)), dice(at + vec2(1.0, 1.0)), f.x), f.y);
}

float near_zero(float x, float every) {         // distance to the nearest multiple
	return abs(fract(x / every + 0.5) - 0.5) * every;
}

// x: to the nearest crack, y: which piece
vec2 broken(vec2 p) {
	vec2 at = floor(p);
	vec2 f = fract(p);
	vec2 best = vec2(8.0);
	vec2 home = vec2(0.0);
	vec2 who = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			vec2 r = o + dice2(at + o) * 0.86 - f;
			float d = dot(r, r);
			if (d < best.x) {
				best.x = d;
				home = r;
				who = at + o;
			}
		}
	}
	float edge = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 o = vec2(float(i), float(j));
			vec2 r = o + dice2(at + o) * 0.86 - f;
			vec2 between = r - home;
			if (dot(between, between) > 0.0001) {
				edge = min(edge, dot(0.5 * (home + r), normalize(between)));
			}
		}
	}
	return vec2(edge, fract(sin(dot(who, vec2(12.9, 78.2))) * 43758.5));
}

// to the arm of a snail's line, `pitch` from turn to turn
float snail(vec2 c, float pitch) {
	return near_zero(length(c) - atan(c.y, c.x) / 6.2832 * pitch, pitch);
}

// 23 and on (K-54): since then no two looks share a pattern
vec2 look_masks_more(vec2 q, float hand, float px) {
	float l1 = 0.0;
	float l2 = 0.0;
	if (look_pattern == 23) {                    // a night bus: lit windows, somebody's head in some of them, lamps along the edge
		float y = (fract((q.y - 0.038) / 0.050 + 0.5) - 0.5) * 0.050 + hand * 0.0008;
		float no = floor(q.x / 0.030);
		vec2 c = vec2((fract(q.x / 0.030) - 0.5) * 0.030, y);
		vec2 w = abs(c) - vec2(0.0118, 0.0078) + 0.0028;
		l1 = inside(length(max(w, 0.0)) + min(max(w.x, w.y), 0.0) - 0.0028, px);
		vec2 h = c - vec2((dice(vec2(no, 2.0)) - 0.5) * 0.011, -0.0004 - 0.002 * dice(vec2(no, 6.0)));
		float who = min(length(h * vec2(1.12, 1.0)) - 0.0031, length((h + vec2(0.0, 0.0082)) * vec2(0.72, 1.0)) - 0.0046);
		l1 *= 1.0 - inside(who, px) * step(0.42, dice(vec2(no, 11.0)));
		l1 *= 1.0 - line(c.x - 0.0004, 0.0004, px) * step(dice(vec2(no, 11.0)), 0.42);
		l2 = max(line(y + 0.0128, 0.0013, px), line(y + 0.0158, 0.0004, px));
		l2 = max(l2, inside(length(vec2(near_zero(q.x, 0.0100), y - 0.0128)) - 0.0014, px));
	} else if (look_pattern == 24) {             // a ferry's side: portholes and rivets, below them the sea with its crests
		float sea = q.y - 0.0290 - 0.0022 * sin(q.x * 210.0) - 0.0010 * sin(q.x * 93.0 + 1.0) + hand * 0.0015;
		l1 = inside(sea, px);
		l1 *= 1.0 - line(near_zero(sea + 0.0065, 0.0130), 0.0008, px) * step(sea, -0.003);
		vec2 c = vec2(near_zero(q.x, 0.0300), q.y - 0.0440);
		float n = length(c);
		l2 = inside(abs(n - 0.0058) - 0.0013, px);
		l1 = max(l1, inside(n - 0.0045, px));
		l2 = max(l2, inside(length(vec2(near_zero(q.x + 0.0050, 0.0100), q.y - 0.0345)) - 0.0009, px) * step(0.004, sea));
		l2 = max(l2, line(q.y - 0.0545, 0.0012, px));
	} else if (look_pattern == 25) {             // a shoal: all swim one way, only a golden one turned round
		vec2 k = q / vec2(0.0270, 0.0116);
		float row = floor(k.y);
		k.x += mod(row, 2.0) * 0.5 + 0.18 * dice(vec2(row, 1.0));
		vec2 at = vec2(floor(k.x), row);
		vec2 c = (fract(k) - 0.5) * vec2(0.0270, 0.0116);
		float gold = step(0.86, dice(at + 5.0));
		c.x *= gold > 0.5 ? -1.0 : 1.0;
		c.y += 0.0012 * sin(c.x * 260.0) + (dice(at + 2.0) - 0.5) * 0.0016;
		float u = clamp((c.x + 0.0060) / 0.0165, 0.0, 1.0);              // 0 where the tail begins, 1 at the mouth
		float body = max(abs(c.y) - 0.0044 * sqrt(max(u * (1.0 - u * u * 0.96), 0.0)) * 1.30, abs(c.x - 0.00225) - 0.00825);
		float tail = max(abs(abs(c.y) - (-0.0052 - c.x) * 0.62) - 0.0011, abs(c.x + 0.0078) - 0.0030);
		float fish = max(inside(body, px), inside(tail, px));
		fish *= 1.0 - line(length(c - vec2(0.0092, 0.0)) - 0.0040, 0.0003, px) * step(c.x, 0.0092);
		fish *= 1.0 - inside(length(c - vec2(0.0075, 0.0010)) - 0.0007, px);
		l1 = fish * (1.0 - gold);
		l2 = fish * gold;
	} else if (look_pattern == 26) {             // a sun that rises again and again over a scalloped edge
		float y = (fract((q.y - 0.040) / 0.046 + 0.5) - 0.5) * 0.046;
		vec2 c = vec2(q.x - floor(q.x / 0.052 + 0.5) * 0.052, y + 0.0165);
		float n = length(c);
		float a = atan(c.x, c.y);
		float ray = abs(fract(a / 0.2618 + 0.5) - 0.5) * 0.2618 * n;               // twenty-four, every second one long
		float long_ = mod(floor(a / 0.2618 + 0.5), 2.0) < 0.5 ? 0.0310 : 0.0245;
		l1 = inside(ray - 0.0022 * (long_ - n) / 0.020, px) * inside(0.0098 - n, px) * step(0.0, c.y);
		l2 = inside(n - 0.0078, px) * step(0.0, c.y);
		l1 = max(l1, line(n - 0.0050, 0.0006, px) * step(0.0, c.y));
		vec2 b = vec2(near_zero(q.x, 0.0104), c.y + 0.0004);
		float edge = length(b) - 0.0048;
		l1 = max(l1 * step(0.0, c.y), inside(edge, px) * step(c.y, 0.0));
		l2 = max(l2 * (1.0 - line(n - 0.0050, 0.0006, px)), inside(length(b + vec2(0.0, 0.0016)) - 0.0014, px) * step(c.y, 0.0));
	} else if (look_pattern == 27) {             // chillies spread out to dry
		for (int i = 0; i < 2; i++) {
			vec2 k = q / 0.0170 + float(i) * vec2(0.5, 0.47);
			vec2 at = floor(k);
			vec2 c = (fract(k) - 0.5) * 0.0170;
			float way = (dice(at + float(i) * 17.0) - 0.5) * 2.4 + 0.5 + 3.1416 * step(0.5, dice(at + 3.0 + float(i)));
			c = vec2(c.x * cos(way) + c.y * sin(way), c.y * cos(way) - c.x * sin(way));
			float u = (c.x + 0.0070) / 0.0145;
			float bend = c.y - 0.0052 * (u - 0.45) * (u - 0.45) * 2.0 + 0.0008;
			float w = 0.0025 * sqrt(clamp(1.0 - u, 0.0, 1.0)) * smoothstep(-0.02, 0.10, u);
			float pod = inside(max(abs(bend) - w, abs(u - 0.5) * 0.0145 - 0.00725), px);
			float stem = inside(max(abs(bend - 0.0004) - 0.0007, abs(u + 0.10) * 0.0145 - 0.0020), px);
			float shine = line(bend - w * 0.35, 0.0002, px) * step(0.15, u) * step(u, 0.6);
			l1 = max(l1 * (1.0 - stem), pod * (1.0 - shine * 0.6));
			l2 = max(l2 * (1.0 - pod), stem);
		}
	} else if (look_pattern == 28) {             // a sailor's chart: roses with their lines, and a coast
		vec2 c = vec2(q.x - floor(q.x / 0.105 + 0.5) * 0.105, q.y - 0.036);
		vec2 o = vec2(q.x - (floor(q.x / 0.105) + 0.5) * 0.105, q.y - 0.018);
		float n = length(c);
		float a = atan(c.y, c.x);
		float lines = min(near_zero(a, 0.3927) * n, near_zero(atan(o.y, o.x) + 0.1, 0.3927) * length(o));
		float land = soft(q * vec2(21.0, 30.0) + 11.0) * 0.75 + soft(q * vec2(75.0, 90.0)) * 0.25 - 0.60;
		float steep = max(length(vec2(dFdx(land), dFdy(land))), 1e-5);
		float coast = 1.0 - smoothstep(1.0, 2.4, abs(land) / steep);
		l1 = line(lines, 0.00028, px) * step(0.0075, n) * step(land, 0.0) * 0.8;
		l1 = max(l1, line(near_zero(q.x + q.y, 0.0024), 0.0003, px) * step(0.0, land) * step(land, 0.05));
		float four = min(abs(c.x) + abs(c.y) * 4.0, abs(c.y) + abs(c.x) * 4.0) - 0.0095;
		l2 = max(coast, max(inside(four, px) * (0.35 + 0.65 * step(c.x * c.y, 0.0)), line(n - 0.0072, 0.0004, px)));
	} else if (look_pattern == 29) {             // breakers that roll in, one behind the other
		vec2 c = vec2((fract(q.x / 0.0235) - 0.5) * 0.0235, (fract((q.y - 0.037) / 0.0300 + 0.5) - 0.5) * 0.0300);
		float n = length(c);
		float d = snail(c, 0.0044);
		l1 = inside(d - 0.0010, px) * inside(n - 0.0098, px);
		l2 = line(d, 0.0005, px) * inside(n - 0.0094, px);
		float swell = c.y + 0.0125 - 0.0125 * pow(clamp((c.x + 0.0118) / 0.0215, 0.0, 1.0), 3.0);      // its back rises to the next crest
		l1 = max(l1, line(swell / 1.35, 0.0010, px) * step(0.0098, n));
		l2 = max(l2, line(swell / 1.35, 0.0005, px) * step(0.0098, n));
		l1 = max(l1, line(near_zero(c.y + 0.0132, 0.0300), 0.0008, px));
		l2 = max(l2, line(near_zero(c.y + 0.0132, 0.0300), 0.0004, px));
	} else if (look_pattern == 30) {             // a net of six corners, a knot in each
		vec2 k = (q + vec2(0.0, 0.0014 * cos(q.x * 175.0))) / 0.0150;
		vec2 s = vec2(1.0, 1.7320508);
		vec2 h1 = k - (floor(k / s) + 0.5) * s;
		vec2 k2 = k - s * 0.5;
		vec2 h2 = k2 - (floor(k2 / s) + 0.5) * s;
		vec2 h = abs(dot(h1, h1) < dot(h2, h2) ? h1 : h2);
		float edge = (0.5 - max(dot(h, s * 0.5), h.x)) * 0.0150;
		l1 = line(edge, 0.0010, px);
		float knot = min(length(h - vec2(0.5, 0.28868)), length(h - vec2(0.0, 0.57735))) * 0.0150;
		l2 = inside(knot - 0.0021, px);
	} else if (look_pattern == 31) {             // young ferns, still rolled up
		float no = floor(q.x / 0.0250);
		float turn = mod(no, 2.0) * 2.0 - 1.0;
		vec2 c = vec2((fract(q.x / 0.0250) - 0.5) * 0.0250, (fract((q.y - 0.036) / 0.0500 + 0.5) - 0.5) * 0.0500);
		c *= turn;
		vec2 e = c - vec2(-0.0010, 0.0065);
		float n = length(e);
		float a = atan(e.y, e.x);
		float d = snail(e, 0.0047);
		float leaf = 0.5 + 0.5 * cos(a * 14.0 + n * 600.0);
		l1 = inside(d - 0.0007 - 0.0010 * leaf, px) * inside(n - 0.0096, px);
		l2 = line(d, 0.0003, px) * inside(n - 0.0090, px);
		float sx = c.x + 0.0104 - 0.0060 * smoothstep(0.004, -0.024, c.y) ;                       // its stem, with short leaves to both sides
		float down = step(c.y, 0.0070);
		float out_ = abs(sx) / 0.0056;
		float twig = near_zero(c.y - abs(sx) * 0.75, 0.0040);
		l1 = max(l1, inside(twig - 0.0011 * sqrt(max(out_ * (1.0 - out_), 0.0)) * 2.0, px) * step(out_, 1.0) * down * step(0.0100, n));
		l1 = max(l1, line(sx, 0.0007, px) * down * step(0.0096, n));
		l2 = max(l2, line(sx, 0.0004, px) * down * step(0.0096, n));
	} else if (look_pattern == 32) {             // what the tide leaves on the sand: one edge over the other, each with its foam
		float y = q.y + 0.0040 * sin(q.x * 74.0) + 0.0022 * sin(q.x * 171.0 + 2.0);
		float no = floor(y / 0.0125);
		float edge = (fract(y / 0.0125) - 0.35 - 0.22 * sin(q.x * (52.0 + 21.0 * dice(vec2(no, 1.0))) + no * 2.3)) * 0.0125;
		l1 = line(edge, 0.0008, px);
		l1 = max(l1, line(edge - 0.0024, 0.0003, px));
		vec2 f = vec2(near_zero(q.x + no * 0.0017, 0.0046), edge + 0.0024);
		l2 = inside(length(f) - 0.0005 - 0.0007 * dice(vec2(floor((q.x + no * 0.0017) / 0.0046 + 0.5), no)), px);
	}
	return vec2(l1, l2);
}

// r: metres, x right, y up, z back. p: metres on the side one looks at, x to the muzzle
vec2 look_masks(vec3 r, vec2 p, float px) {
	float s = look_scale;
	vec2 q = p / s;
	px /= s;
	float hand = texture(grain_tex, p * 5.0).b - 0.5;      // no brush goes quite straight
	float l1 = 0.0;
	float l2 = 0.0;
	if (look_pattern == 1) {                     // a night bus: a pale band with two thin lines, and small windows in the band
		float y = r.y / s - 0.036 + hand * 0.0012;
		l1 = inside(abs(y) - 0.0085, px);
		l2 = max(line(y - 0.0118, 0.0010, px), line(y + 0.0118, 0.0010, px));
		vec2 w = vec2(near_zero(q.x, 0.034) - 0.0105, abs(y) - 0.0042);
		l1 *= 1.0 - inside(max(w.x, w.y), px);
	} else if (look_pattern == 2) {              // a fruit crate: boards with gaps, a round stamp with a leaf on every second
		float b = near_zero(q.y + hand * 0.002, 0.021);
		l2 = line(b, 0.0007, px);
		vec2 c = vec2(q.x - floor(q.x / 0.062 + 0.5) * 0.062, (fract((q.y - 0.036) / 0.050 + 0.5) - 0.5) * 0.050);
		c.x += hand * 0.002;
		float fruit = length(c * vec2(1.0, 1.0 + c.x * 14.0) + vec2(0.0, 0.001)) - 0.0088;
		vec2 leaf = c - vec2(0.004, 0.0105);
		float lf = length(vec2(leaf.x * 0.8 + leaf.y * 0.6, (leaf.y * 0.8 - leaf.x * 0.6) * 2.6)) - 0.0052;
		l1 = max(inside(abs(length(c) - 0.0165) - 0.0009, px), max(inside(fruit, px), inside(lf, px)));
		l1 *= 0.72 + 0.6 * smoothstep(-0.10, 0.12, hand + 0.06);      // a stamp never takes everywhere
	} else if (look_pattern == 3) {              // stripes of a ferry, one wide and one thin
		float d = q.x + r.y / s * 0.75 + hand * 0.0015;
		l1 = inside(near_zero(d, 0.058) - 0.0135, px);
		l2 = line(near_zero(d + 0.029, 0.058), 0.0018, px);
	} else if (look_pattern == 4) {              // paper kites
		vec2 k = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * q / 0.024;
		vec2 at = floor(k);
		vec2 f = abs(fract(k) - 0.5);
		float edge = (0.5 - max(f.x, f.y)) * 0.024;
		l1 = mod(at.x + at.y, 2.0) * inside(0.0004 - edge, px);
		vec2 g = fract(k) - 0.5;
		l2 = step(0.5, dice(at + 3.0)) * max(line((g.x - g.y) * 0.017, 0.0005, px), line((g.x + g.y - 4.0 * g.x * g.y) * 0.017, 0.0005, px)) * step(edge, 1.0) * inside(0.0009 - edge, px);
	} else if (look_pattern == 5) {              // checked cloth from the line
		float u = near_zero(q.x + hand * 0.001, 0.030);
		float v = near_zero(q.y + hand * 0.001 + 0.006, 0.030);
		l1 = 0.5 * inside(u - 0.0065, px) + 0.5 * inside(v - 0.0065, px);
		l2 = max(line(u - 0.0110, 0.0006, px), line(v - 0.0110, 0.0006, px));
	} else if (look_pattern == 6) {              // scales of a fish
		vec2 k = q / vec2(0.0105, 0.0088);
		float d = 9.0;
		vec2 who = vec2(0.0);
		for (int i = 0; i < 3; i++) {
			float row = floor(k.x) - float(i) + 1.0;
			float off = mod(row, 2.0) * 0.5;
			vec2 c = vec2(row, floor(k.y - off + 0.5) + off);
			float e = length((k - c) * vec2(0.62, 1.0));
			if (e < 0.72 && k.x > c.x - 0.2) {
				d = e;
				who = c;
				break;
			}
		}
		l1 = smoothstep(0.30, 0.70, d) * 0.85;
		l2 = step(0.80, dice(who)) * inside((d - 0.50) * 0.01, px);
	} else if (look_pattern == 7) {              // flowers and a dotted border, as lorries wear them
		float y = (fract((q.y - 0.036) / 0.042 + 0.5) - 0.5) * 0.042;
		vec2 c = vec2(q.x - floor(q.x / 0.040 + 0.5) * 0.040, y);
		float a = atan(c.y, c.x);
		float n = length(c);
		float petal = 0.0088 + 0.0042 * cos(a * 6.0);
		l1 = inside(n - petal, px) * (1.0 - line((n - petal * 0.55), 0.0005, px) * 0.6);
		vec2 half_ = vec2(q.x - (floor(q.x / 0.040) + 0.5) * 0.040, y);
		float leaf = length(half_ * vec2(1.0, 0.45 + 14.0 * abs(half_.x))) - 0.0042;
		l2 = max(inside(n - 0.0030, px), inside(leaf, px));
		vec2 b = vec2(near_zero(q.x, 0.0065), abs(y) - 0.0185);
		l2 = max(l2, inside(length(b) - 0.0015, px));
	} else if (look_pattern == 8) {              // rain that ran down a wall
		float run = floor(q.x / 0.0052);
		float x = fract(q.x / 0.0052) - 0.5 + hand * 0.35;
		float ends = mix(-0.055, 0.052, dice(vec2(run, 4.0)));
		float wide = mix(0.16, 0.42, dice(vec2(run, 9.0)));
		float tip = r.y / s - ends;
		float dr = tip > 0.0 ? abs(x) * 0.0052 - wide * 0.0052 * (0.72 + 0.28 * exp(-tip * 90.0)) : length(vec2(x * 0.0052, tip)) - wide * 0.0052;
		l1 = inside(dr, px);
		l2 = l1 * inside(length(vec2(x * 0.0052 + 0.0004, tip + 0.0001)) - wide * 0.0024, px);
	} else if (look_pattern == 9) {              // a tin roof that was painted twice
		float n = texture(grain_tex, p * 1.7 / s).b * 0.55 + texture(grain_tex, p * 7.0 / s).b * 0.45;
		l1 = smoothstep(0.50, 0.52, n);
		float st = texture(grain_tex, vec2(q.x * 22.0, q.y * 1.1)).b;
		l2 = smoothstep(0.55, 0.70, st) * (1.0 - l1) * smoothstep(0.42, 0.50, n);
	} else if (look_pattern == 10) {             // waves: rings behind rings
		vec2 k = q / vec2(0.034, 0.0125);
		float d = 9.0;
		for (int i = 0; i < 3; i++) {
			float row = floor(k.y) - float(1 - i) + 0.0;
			row = floor(k.y) + float(i) - 1.0;
			float off = mod(row, 2.0) * 0.5;
			vec2 c = vec2((floor(k.x - off + 0.5) + off) * 0.034, row * 0.0125);
			float e = length(q - c);
			if (e < 0.0170) {
				d = e;
				break;
			}
		}
		l1 = d > 1.0 ? 0.0 : max(line(d - 0.0113, 0.0008, px), line(d - 0.0060, 0.0008, px));
		l2 = d > 1.0 ? 0.0 : inside(abs(d - 0.0160) - 0.0010, px);
	} else if (look_pattern == 11) {             // a tiger, seen only in stripes that begin at the back and end in a point
		float n = soft(q * vec2(24.0, 17.0)) - 0.5;
		float m = soft(q * vec2(70.0, 46.0) + 9.0) - 0.5;
		float up = r.y / s;
		float x = q.x + n * 0.016 + m * 0.005 + up * 0.22;
		float no = floor(x / 0.0150 + 0.5);
		float top = mod(no, 2.0) * 2.0 - 1.0;                    // one from above, one from below
		float point = clamp(0.5 + top * (up - 0.030 + 0.016 * (dice(vec2(no, 3.0)) - 0.5)) / 0.046, 0.0, 1.0);
		float thick = 0.0056 * sqrt(point) * (0.75 + 0.5 * dice(vec2(no, 8.0))) - 0.0006;
		float d = near_zero(x, 0.0150) - thick;
		float gap = abs(near_zero(x, 0.0150)) - thick * 0.34;                 // the thick ones are open in the middle
		l1 = inside(d, px) * (1.0 - inside(max(gap, 0.40 - point) , px) * step(0.55, dice(vec2(no, 5.0))) * step(0.55, point));
	} else if (look_pattern == 12) {             // a net, heavy with its own weight
		vec2 k = vec2(q.x, q.y + 0.0018 * cos(q.x / 0.018 * 6.283));
		float u = near_zero(k.x + k.y, 0.018);
		float v = near_zero(k.x - k.y, 0.018);
		l1 = max(line(u, 0.0009, px), line(v, 0.0009, px));
		l2 = inside(length(vec2(u, v)) - 0.0021, px);
	} else if (look_pattern == 13) {             // rope laid round it
		float d = q.x + q.y * 0.9;
		float u = fract(d / 0.0072) - 0.5;
		l1 = smoothstep(0.30, 0.50, abs(u));
		l2 = 0.0;
	} else if (look_pattern == 14) {             // a fern along its whole length
		float mid = 0.032 + 0.006 * sin(q.x * 46.0);
		float y = (fract((q.y - mid) / 0.040 + 0.5) - 0.5) * 0.040;
		l1 = line(y, 0.0008, px);
		float side = sign(y);
		float x = q.x - abs(y) * 0.95 + (side > 0.0 ? 0.0 : 0.0045);
		float n = floor(x / 0.0090 + 0.5);
		float u = x - n * 0.0090;
		float far = abs(y) / (0.0165 * (0.75 + 0.35 * dice(vec2(n, side))));
		float w = 0.0036 * sqrt(max(far * (1.0 - far), 0.0)) * 1.9;
		float leaf = far < 1.0 ? inside(abs(u) - w, px) : 0.0;
		l1 = max(l1, leaf * (1.0 - line(u, 0.0003, px)));
		l2 = line(y, 0.0005, px);
	} else if (look_pattern == 15) {             // ice that broke and froze again
		vec2 b = broken(q / 0.026 + hand * 0.12);
		vec2 f = broken(q / 0.0088 + 7.0);
		l1 = max(line(b.x * 0.026, 0.0008, px), line(f.x * 0.0088, 0.00025, px) * step(0.55, b.y));
		l2 = line(b.x * 0.026, 0.0005, px) * step(b.y, 0.45);
	} else if (look_pattern == 16) {             // stars of a sea map
		vec2 c = (fract(vec2(q.x, q.y - 0.036) / 0.036 + 0.5) - 0.5) * 0.036;
		vec2 h = (fract(vec2(q.x, q.y - 0.036) / 0.036) - 0.5) * 0.036;
		float a = abs(c.x);
		float b = abs(c.y);
		float four = min(a + b * 4.2, b + a * 4.2) - 0.0135;
		vec2 t = vec2(abs(c.x + c.y), abs(c.x - c.y)) * 0.7071;
		float eight = min(t.x + t.y * 3.4, t.y + t.x * 3.4) - 0.0085;
		l1 = max(inside(min(four, eight), px), line(length(c) - 0.0105, 0.0004, px));
		l2 = max(inside(four, px) * step(c.x * c.y, 0.0), inside(length(h) - 0.0012, px));
	} else if (look_pattern == 17) {             // lines of equal depth, as on a chart
		float n = soft(q * vec2(17.0, 26.0) + 3.0) * 0.72 + soft(q * vec2(43.0, 58.0)) * 0.28;
		float steep = max(length(vec2(dFdx(n), dFdy(n))), 1e-5);
		float k = near_zero(n, 0.040) / steep;           // in dots of the screen: a line has the same width everywhere
		float five = near_zero(n, 0.16) / steep;
		float w = max(0.0006 / px, 0.6);
		l1 = 1.0 - smoothstep(w, w + 1.2, k);
		l2 = 1.0 - smoothstep(w * 1.5, w * 1.5 + 1.2, five);
	} else if (look_pattern == 18) {             // a quilt: filled squares with stitches
		float u = near_zero(q.x + q.y, 0.017);
		float v = near_zero(q.x - q.y, 0.017);
		l1 = exp(-min(u, v) * 900.0);
		float st = step(0.35, fract((u < v ? q.x - q.y : q.x + q.y) / 0.0026));
		l2 = line(min(u, v), 0.0004, px) * st;
	} else if (look_pattern == 19) {             // a strip of film
		float y = q.y - 0.034;
		l1 = inside(abs(y) - 0.0085, px) * (1.0 - line(near_zero(q.x, 0.020), 0.0007, px));
		vec2 h = vec2(near_zero(q.x, 0.0050) - 0.0013, abs(abs(y) - 0.0125) - 0.0014);
		l2 = inside(max(h.x, h.y), px);
	} else if (look_pattern == 20) {             // splashes from a brush that was shaken
		for (int i = 0; i < 2; i++) {
			float big = i == 0 ? 0.017 : 0.0062;
			vec2 k = q / big + float(i) * 5.3;
			vec2 at = floor(k);
			vec2 c = fract(k) - 0.5 - (dice2(at) - 0.5) * 0.5;
			float size = (0.08 + 0.24 * dice(at + 7.0)) * step(0.35, dice(at + 2.0));
			float dot_ = inside((length(c) + hand * 0.10 - size) * big, px) * step(0.01, size);
			if (dice(at + 13.0) > 0.35) { l1 = max(l1, dot_); } else { l2 = max(l2, dot_); }
		}
	}
	else if (look_pattern == 21) {               // turned on a lathe: rings beside rings, as inside a watch
		vec2 c = vec2(near_zero(q.x, 0.0110), near_zero(q.y - 0.036, 0.0110) );
		float d = length(c);
		l1 = 0.75 * (0.5 + 0.5 * cos(d / 0.0011 * 6.283)) * (1.0 - smoothstep(0.0002, 0.0006, px));
		l2 = line(q.y - 0.0275, 0.0004, px);
	} else if (look_pattern == 22) {             // wires of a set, soldered at their ends
		vec2 k = q / 0.0085;
		vec2 at = floor(k);
		vec2 f = fract(k) - 0.5;
		float way = dice(at);
		float d = way < 0.34 ? abs(f.y) : way < 0.52 ? abs(f.x) : way < 0.76 ? abs(length(f - vec2(0.5, 0.5)) - 0.5) : abs(length(f + vec2(0.5, 0.5)) - 0.5);
		l1 = line(d * 0.0085, 0.00045, px);
		l2 = step(0.80, dice(at + 31.0)) * inside((length(f) - 0.17) * 0.0085, px);
	}
	else if (look_pattern >= 23) {
		return clamp(look_masks_more(q, hand, px), vec2(0.0), vec2(1.0));
	}
	return clamp(vec2(l1, l2), vec2(0.0), vec2(1.0));
}

float look_share(int kind, int pattern) {        // what it lies on. Bare steel, brass and glass stay what they are: they must move
	if (kind == METAL) { return pattern == 9 ? look_on.x : 0.0; }
	if (kind == PAINT) { return look_on.x; }
	if (kind == WOOD || kind == LEATHER || kind == WOVEN || kind == CLOTH) { return look_on.y; }
	return kind == GLAZE ? 0.0 : look_on.z;
}

#include "res://game/kv/machines/kv_gun_pictures.gdshaderinc"

// Mikkelsen's way: what is higher or lower bends the light, whatever way the skin was cut
vec3 look_bent(vec3 n, vec3 at, float h) {
	vec3 dx = dFdx(at);
	vec3 dy = dFdy(at);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	return normalize(abs(det) * n - grad);
}

// Turning: what `deed` (0 … 1, instance uniform) changes, and others see it.
void look_lives(inout vec3 c, inout float rough, inout float metal, inout float porous, inout float high, inout vec3 glow, inout vec2 slope, float share, vec2 p, float px,
		float g, float fine, float tiny, float wide, float edge, float touch, float hollow, float near, float close) {
	float along = clamp((rest.z - reach.x) / (reach.y - reach.x), 0.0, 1.0);      // 0 at the butt, 1 at the mouth
	if (look_turns == 1) {                     // salt: every fall in this night lets it climb on from the butt
		float front = deed * 1.10 - 0.02 + (wide - 0.5) * 0.16 + (g - 0.5) * 0.12;
		float k = smoothstep(0.0, 0.03, front - along);
		float thick = clamp((front - along) * 2.2, 0.0, 1.0);
		vec2 b = broken(p / 0.0026 + 3.0);
		vec2 b2 = broken(p / 0.0010);
		float grown = smoothstep(0.64 - thick * 0.30, 0.76 - thick * 0.30, fine * 0.5 + g * 0.3 + hollow * 0.35 + edge * 0.10 - touch * 0.12 + 0.12);
		k *= grown * step(rest.y, reach.z);
		float bright = 0.50 + 0.26 * b.y + 0.12 * b2.y + 0.2 * grown * thick;
		c = mix(c, vec3(0.33, 0.345, 0.34) * bright, k * (0.70 + 0.22 * thick));
		metal *= 1.0 - k;
		porous *= 1.0 - k;
		rough = mix(rough, 0.24 + 0.5 * step(0.35, b2.y), k);
		slope = mix(slope, (vec2(b.y, fract(b.y * 7.3)) - 0.5) * 1.1 * near + (vec2(b2.y, fract(b2.y * 5.1)) - 0.5) * 0.7 * close, k);
		high = k * (0.0005 + 0.0006 * min(b.x * 2.0, 1.0));
		float rim = smoothstep(0.045, 0.0, abs(front - along)) * (1.0 - k);      // the wet line before it
		c *= 1.0 - rim * 0.45;
		rough = mix(rough, 0.22, rim * 0.6);
	} else if (look_turns == 2) {              // moss: every minute out there
		float up = smoothstep(-0.3, 0.9, facing.y);
		float want = hollow * 0.55 + up * 0.38 + (wide - 0.5) * 0.9 + (g - 0.5) * 0.7 - touch * 0.75 - edge * 0.05;
		float k = smoothstep(0.0, 0.10, want - 0.86 + deed * 0.98) * step(0.001, deed) * step(rest.y, reach.z);
		vec2 tuft = broken(p / 0.0034);
		float leaf = texture(grain_tex, p * 90.0).b;
		vec3 green = mix(vec3(0.030, 0.062, 0.012), vec3(0.115, 0.170, 0.030), clamp(tuft.x * 1.8 * 0.6 + leaf * 0.5, 0.0, 1.0));
		green = mix(green, vec3(0.150, 0.125, 0.030), smoothstep(0.52, 0.66, wide) * 0.6);
		c = mix(c, green, k);
		metal *= 1.0 - k;
		rough = mix(rough, 0.95, k);
		porous = mix(porous, 0.5, k);
		slope = mix(slope, vec2(leaf - 0.5, fine - 0.5) * 1.3 * near, k);
		high = k * (0.0010 * min(tuft.x * 2.2, 1.0) + 0.0008);
		vec2 q = p / 0.0125;
		vec2 at = floor(q);
		vec2 r = (fract(q) - 0.5 - (dice2(at) - 0.5) * 0.5) * 0.0125;
		float n = length(r);
		float petal = inside(n - 0.0021 - 0.0008 * cos(atan(r.y, r.x) * 5.0), px) * step(1.0 - smoothstep(0.55, 1.0, deed) * 0.55, dice(at + 21.0)) * step(0.6, k);
		c = mix(c, mix(vec3(0.60, 0.58, 0.52), vec3(0.62, 0.36, 0.03), inside(n - 0.0008, px)), petal);
		high += petal * 0.0005;
	} else if (look_turns == 3) {              // mended with gold: every wound that was bound, yours or somebody else's
		vec2 b = broken(p / 0.034 + (texture(grain_tex, p * 6.0).rg - 0.5) * 0.55);
		float d = b.x * 0.034;
		float mended = step(b.y * 0.96 + 0.02, deed);
		float hair = line(d, 0.00022, px);
		float seam = line(d, 0.00090 + 0.0004 * (fine - 0.5), px) * mended * share;
		c = mix(c, c * 0.35, hair * share * (1.0 - mended));
		c = mix(c, vec3(0.78, 0.50, 0.14) * (0.85 + 0.3 * g), seam);
		rough = mix(rough, 0.26 + 0.14 * fine, seam);
		metal = mix(metal, 0.95, seam);
		high = seam * 0.0005 - hair * share * (1.0 - mended) * 0.0003;
	} else if (look_turns == 4) {              // cinder: every shot wakes it, from the mouth backwards
		vec2 b = broken(vec2(p.x / 0.0150, p.y / 0.0085) + (g - 0.5) * 0.3);
		float d = b.x * 0.010;
		float gap = (1.0 - smoothstep(0.0003, 0.0013, d)) * share;
		c = mix(c, mix(vec3(0.010), vec3(0.055, 0.053, 0.050), smoothstep(0.3, 0.7, fine)) , share * 0.88);
		float ash = smoothstep(0.52, 0.70, fine * 0.6 + wide * 0.4) * share * (0.3 + 0.7 * deed);
		c = mix(c, vec3(0.20, 0.195, 0.19), ash * 0.55 * (1.0 - gap));
		c *= 1.0 - gap * 0.7;
		rough = mix(rough, 0.80 - 0.35 * smoothstep(0.55, 0.65, tiny), share);
		metal *= 1.0 - share * 0.8;
		high = -gap * 0.0007;
		float hot = smoothstep(1.02 - deed * 1.05, 1.12 - deed * 0.75, along + (g - 0.5) * 0.25);
		float breath = 0.72 + 0.28 * sin(TIME * 1.7 + b.y * 6.28);
		glow = mix(vec3(0.45, 0.035, 0.002), vec3(0.90, 0.22, 0.02), gap * hot) * gap * hot * breath * 0.55 * step(0.001, deed);
	}
}
