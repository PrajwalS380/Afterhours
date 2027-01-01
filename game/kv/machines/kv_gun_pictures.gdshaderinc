// One picture for each stock (K-54, the looks of their own): composed, never repeated. Included by kv_gun_looks.gdshaderinc.
// q: metres on a stock 10 cm high, from the lower corner of its butt, x to the muzzle, y up. A large part near the butt, a small
// one before the wrist, quiet room between. Barrels, sights and bolts stay metal; there is one painted band on the barrel.
instance uniform vec4 canvas : instance_index(9) = vec4(9.0, 0.0, 9.0, 1.0);          // where the picture begins (to the muzzle, up), where it ends, how large
instance uniform vec4 canvas_more : instance_index(10) = vec4(0.03, 0.02, 9.0, 0.0);  // the other faces: their middle, half as high; where the band is; 1: the picture lies on steel

float box(vec2 c, vec2 half_) {
	vec2 d = abs(c) - half_;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void lay(inout vec3 c, inout float high, vec3 colour, float much, float up) {
	c = mix(c, colour, much);
	high = mix(high, up, much);
}

void picture_ferry(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	float s = q.x;
	c = mix(look_a, look_b, 0.42 + 0.22 * smoothstep(0.10, 0.03, q.y));                      // haze over the water
	vec2 smoke = q - vec2(0.050, 0.083);
	float curl = min(min(length(smoke) - 0.0052, length(smoke - vec2(-0.0125, 0.0040)) - 0.0070), length(smoke - vec2(-0.0285, 0.0058)) - 0.0090);
	lay(c, high, mix(look_a, vec3(1.0), 0.1), inside(curl, px) * 0.85, 0.3);
	lay(c, high, look_b * 0.30, inside(box(q - vec2(0.0610, 0.0690), vec2(0.0046, 0.0110)), px), 0.6);      // funnel with a red band
	lay(c, high, look_c, inside(box(q - vec2(0.0610, 0.0690), vec2(0.0046, 0.0036)), px), 0.7);
	lay(c, high, look_a, inside(box(q - vec2(0.0830, 0.0650), vec2(0.0085, 0.0046)), px), 0.7);              // bridge
	lay(c, high, look_b * 0.25, inside(box(vec2(near_zero(q.x - 0.0830, 0.0056), q.y - 0.0656), vec2(0.0018, 0.0018)), px) * step(abs(q.x - 0.0830), 0.0080), 0.4);
	lay(c, high, look_a, inside(box(q - vec2(0.0700, 0.0540), vec2(0.0270, 0.0070)), px), 0.6);              // cabin
	lay(c, high, look_b * 0.25, inside(box(vec2(near_zero(q.x - 0.0700, 0.0076), q.y - 0.0552), vec2(0.0024, 0.0027)) - 0.0005, px) * step(abs(q.x - 0.0700), 0.0240), 0.3);
	lay(c, high, look_c * 0.55, inside(box(q - vec2(0.0700, 0.0622), vec2(0.0290, 0.0008)), px), 0.8);
	float deck = 0.0470 + 0.0090 * smoothstep(0.088, 0.122, q.x) + 0.0020 * smoothstep(0.035, 0.022, q.x);
	float hull = max(max(q.y - deck, 0.0240 - q.y), max((0.0240 + (0.0470 - q.y) * 0.25) - q.x, q.x - (0.1060 + (q.y - 0.0280) * 0.62)));
	lay(c, high, look_b * 0.34, inside(hull, px), 1.0);
	lay(c, high, look_c, inside(max(hull, q.y - 0.0345), px), 1.0);
	lay(c, high, look_a, inside(max(hull, abs(q.y - deck + 0.0026) - 0.0007), px), 1.0);
	lay(c, high, look_a * 0.9, inside(max(hull, length(vec2(near_zero(q.x, 0.0120), q.y - 0.0395)) - 0.0015), px), 0.8);
	float swell = 0.0290 + 0.0022 * sin(s * 150.0 + hand) + 0.0009 * sin(s * 410.0);
	lay(c, high, look_b * 0.62, inside(q.y - swell, px), 0.5);
	float bow = exp(-pow((s - 0.1120) / 0.0090, 2.0)) * 0.0050;                                              // white water before it
	lay(c, high, look_a, inside(abs(q.y - swell - bow * 0.5) - 0.0009 - bow * 0.5, px), 0.9);
	float second = 0.0155 + 0.0018 * sin(s * 118.0 + 2.0);
	lay(c, high, look_a, line(q.y - second, 0.0007, px) * smoothstep(-0.2, 0.2, sin(s * 118.0 + 0.4)), 0.7);
	float third = 0.0050 + 0.0016 * sin(s * 96.0 + 4.0);
	lay(c, high, look_a, line(q.y - third, 0.0006, px) * smoothstep(0.0, 0.3, sin(s * 96.0 + 3.0)), 0.7);
	for (int i = 0; i < 2; i++) {                                                                            // two gulls in the empty sky
		vec2 g = (q - (i == 0 ? vec2(0.1660, 0.0800) : vec2(0.1830, 0.0880))) * (i == 0 ? 1.0 : 1.5);
		float wing = abs(g.y - 0.0032 * (1.0 - pow((abs(g.x) - 0.0045) / 0.0045, 2.0))) - 0.0008 * (1.0 - abs(g.x) / 0.0098);
		lay(c, high, look_b * 0.25, inside(max(wing, abs(g.x) - 0.0092), px), 0.5);
	}
}

void picture_lorry(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	c = look_a * 0.9;
	vec2 m = q - vec2(0.0620, 0.0360);
	float n = length(m);
	float a = atan(m.x, m.y);
	float ray = abs(fract(a / 0.3491 + 0.5) - 0.5) * 0.3491;                                                 // eighteen, like tongues
	float flame = max(n - 0.0470, 0.0190 - n);
	float above = -m.y;
	lay(c, high, look_b, inside(max(max(ray * n - 0.0042 * sin(clamp((n - 0.015) / 0.033, 0.0, 1.0) * 3.1416), flame), above), px), 0.7);
	lay(c, high, look_c, inside(max(max(ray * n - 0.0018 * sin(clamp((n - 0.018) / 0.024, 0.0, 1.0) * 3.1416), flame), above), px), 0.9);
	lay(c, high, look_b, inside(max(n - 0.0180, above), px), 0.8);
	lay(c, high, look_c, inside(max(n - 0.0150, above), px), 1.0);
	lay(c, high, mix(look_b, vec3(1.0), 0.25), inside(max(abs(n - 0.0102) - 0.0008, above), px), 1.0);
	// under it a border as on the back of a lorry: one line of shells between two cords, and nothing else
	float y = q.y - 0.0360;
	lay(c, high, look_c * 0.75, inside(y, px), 0.3);
	lay(c, high, look_b, inside(abs(y + 0.0006) - 0.0011, px), 0.9);
	vec2 k = vec2(near_zero(q.x, 0.0160), y + 0.0030);
	lay(c, high, mix(look_b, vec3(0.9, 0.85, 0.7), 0.6), inside(max(length(k) - 0.0074, k.y), px), 0.7);
	lay(c, high, look_a, inside(max(length(k) - 0.0052, k.y), px), 0.6);
	lay(c, high, look_c, inside(max(length(k) - 0.0026, k.y), px), 0.9);
	lay(c, high, look_b, inside(abs(y + 0.0135) - 0.0009, px), 0.9);
	lay(c, high, look_a * 0.55, inside(y + 0.0144, px), 0.2);
	// one marigold before the wrist
	vec2 f = q - vec2(0.1720, 0.0780);
	float r = length(f);
	float t = atan(f.y, f.x);
	lay(c, high, look_a * 2.2, inside(length(vec2(abs(f.x) - 0.0140, f.y + 0.0030) * vec2(1.0, 2.4)) - 0.0062, px), 0.5);
	lay(c, high, look_b, inside(r - 0.0088 - 0.0012 * cos(t * 11.0), px), 0.8);
	lay(c, high, look_c, inside(r - 0.0054 - 0.0010 * cos(t * 9.0), px), 1.0);
	lay(c, high, look_b, inside(r - 0.0022, px), 1.0);
}

void picture_dusk(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	float up = clamp((q.y - 0.0300 + hand * 0.006) / 0.075, 0.0, 1.0);
	c = mix(look_b, look_a, smoothstep(0.02, 0.62, up));                                                     // the last light, brushed up into the night
	c = mix(c, look_c, smoothstep(0.22, 0.0, up) * 0.55);
	float streak = soft(vec2(q.x * 9.0, q.y * 150.0)) ;
	c = mix(c, look_b * 1.1, smoothstep(0.66, 0.74, streak) * smoothstep(0.9, 0.2, up) * 0.65);
	vec2 sun = q - vec2(0.0560, 0.0455);
	lay(c, high, look_c, inside(length(sun) - 0.0150, px), 0.6);
	c = mix(c, look_b, inside(length(sun) - 0.0150, px) * step(0.55, fract(q.y / 0.0044)) * smoothstep(0.004, -0.012, sun.y));
	// roofs against it: each house its own height, one tower, one water tank, one wire
	float no = floor(q.x / 0.0135);
	float in_ = fract(q.x / 0.0135);
	float roof = 0.0300 + 0.0170 * dice(vec2(no, 3.0)) * (0.55 + 0.45 * sin(no * 1.9));
	roof += dice(vec2(no, 8.0)) > 0.5 ? 0.0045 * (1.0 - abs(in_ * 2.0 - 1.0)) : 0.0;
	float town = q.y - roof;
	town = min(town, box(q - vec2(0.0925, 0.0400), vec2(0.0036, 0.0230)));
	town = min(town, max(abs(q.x - 0.0925) - (0.0720 - q.y) * 0.45, 0.0620 - q.y));
	town = min(town, box(q - vec2(0.0240, 0.0520), vec2(0.0050, 0.0036)));
	town = min(town, max(abs(abs(q.x - 0.0240) - 0.0036) - 0.0006, abs(q.y - 0.0440) - 0.0060));
	lay(c, high, look_a * 0.22, inside(town, px), 1.0);
	float wire = q.y - 0.0560 - 0.9 * (q.x - 0.0580) * (q.x - 0.0580) * 4.0;
	c = mix(c, look_a * 0.22, line(wire, 0.0003, px) * step(0.0240, q.x) * step(q.x, 0.0925));
	vec2 w = vec2(near_zero(q.x, 0.0045), near_zero(q.y, 0.0066));
	float lit = step(0.70, dice(floor(vec2(q.x / 0.0045 + 0.5, q.y / 0.0066 + 0.5)) + 4.0));
	lay(c, high, look_c, inside(box(w, vec2(0.0008, 0.0014)), px) * lit * inside(town + 0.0030, px), 0.7);
	vec2 star = q - vec2(0.1750, 0.0850);
	lay(c, high, look_c, inside(min(abs(star.x) + abs(star.y) * 5.0, abs(star.y) + abs(star.x) * 5.0) - 0.0052, px), 0.8);
}

vec2 turn(vec2 q, float a) {
	return vec2(cos(a) * q.x + sin(a) * q.y, cos(a) * q.y - sin(a) * q.x);
}

float egg(vec2 q, vec2 r) {                                                                                  // near enough to an ellipse
	float k = length(q / r);
	return k * (k - 1.0) / max(length(q / (r * r)), 1.0);
}

float way(vec2 q, vec2 a, vec2 b) {                                                                          // distance to a straight piece
	vec2 d = b - a;
	return length(q - a - d * clamp(dot(q - a, d) / dot(d, d), 0.0, 1.0));
}

// A bus at night: its windows with heads in them, its light on the road, one street lamp far before it.
void picture_night_bus(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	c = look_a * mix(0.30, 0.62, smoothstep(0.02, 0.11, q.y));
	lay(c, high, look_a * 0.16, inside(q.y - 0.0190, px), 0.1);
	vec2 b = q - vec2(0.0600, 0.0500);
	float beam = max(abs(q.y - 0.0330 + (q.x - 0.1090) * 0.14) - (q.x - 0.1040) * 0.26, 0.1085 - q.x);
	c = mix(c, look_b, inside(beam, px) * 0.55 * smoothstep(0.1900, 0.1100, q.x));
	lay(c, high, look_c, inside(box(b, vec2(0.0440, 0.0230)) - 0.0040, px), 0.8);
	lay(c, high, look_b, inside(box(b - vec2(0.0, -0.0075), vec2(0.0480, 0.0016)), px), 0.9);
	lay(c, high, look_c * 0.35, inside(box(b - vec2(0.0, 0.0100), vec2(0.0450, 0.0088)) - 0.0010, px), 0.5);
	float no = floor((b.x + 0.0425) / 0.0142);
	vec2 w = vec2(near_zero(b.x + 0.0425 - 0.0071, 0.0142), b.y - 0.0100);
	float pane = inside(box(w, vec2(0.0052, 0.0066)) - 0.0008, px) * step(abs(b.x), 0.0430);
	lay(c, high, look_b * (no == 4.0 ? 0.55 : 1.0), pane, 0.2);
	float head = min(length(w - vec2(0.0012, -0.0004)) - 0.0027, egg(w - vec2(0.0012, -0.0072), vec2(0.0044, 0.0044)));
	lay(c, high, look_a * 0.35, inside(head, px) * pane * (no == 1.0 || no == 2.0 || no == 5.0 ? 1.0 : 0.0), 0.3);
	vec2 wheel = vec2(abs(b.x - 0.0010) - 0.0285, b.y + 0.0255);
	lay(c, high, look_a * 0.14, inside(length(wheel) - 0.0092, px), 1.0);
	lay(c, high, look_b * 0.7, inside(length(wheel) - 0.0040, px), 1.0);
	lay(c, high, look_b * 1.15, inside(length(b - vec2(0.0452, -0.0160)) - 0.0026, px), 1.0);
	float post = min(box(q - vec2(0.1760, 0.0480), vec2(0.0009, 0.0300)), box(q - vec2(0.1720, 0.0780), vec2(0.0048, 0.0008)));
	lay(c, high, look_a * 0.16, inside(post, px), 0.6);
	lay(c, high, look_b * 1.1, inside(egg(q - vec2(0.1675, 0.0755), vec2(0.0036, 0.0022)), px), 0.9);
}

// Planks with one large mango painted on them, and a leaf burnt in before the wrist.
void picture_mango(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	float plank = floor((q.y + 0.004) / 0.0270);
	float grain = soft(vec2(q.x * 14.0 + plank * 7.0, q.y * 190.0));
	c = look_a * (0.62 + 0.10 * dice(vec2(plank, 2.0)) + 0.22 * grain);
	high = 0.6;
	lay(c, high, look_c * 0.35, inside(abs(near_zero(q.y + 0.004, 0.0270)) - 0.0009, px), 0.0);
	float rubbed = smoothstep(0.10, 0.24, soft(q * vec2(40.0, 130.0) + 3.0));
	vec2 m = turn(q - vec2(0.0560, 0.0440), 0.42);
	float fruit = min(egg(m, vec2(0.0340, 0.0250)), egg(m - vec2(0.0120, 0.0050), vec2(0.0250, 0.0215)));
	lay(c, high, look_c * 0.12, inside(fruit - 0.0022, px) * rubbed, 0.8);
	lay(c, high, vec3(0.72, 0.15, 0.002), inside(fruit, px) * rubbed, 1.0);
	c = mix(c, vec3(0.50, 0.03, 0.012), inside(fruit, px) * rubbed * smoothstep(0.004, 0.034, m.x * 0.7 + m.y + 0.008));
	c = mix(c, vec3(0.85, 0.50, 0.10), inside(egg(m - vec2(-0.0110, 0.0080), vec2(0.0085, 0.0038)), px) * rubbed);
	lay(c, high, look_c * 0.6, inside(way(m, vec2(0.0330, 0.0120), vec2(0.0420, 0.0200)) - 0.0013, px) * rubbed, 1.0);
	vec2 l = turn(m - vec2(0.0530, 0.0140), -0.30);
	float leaf = max(length(l - vec2(0.0, 0.0140)) - 0.0205, length(l + vec2(0.0, 0.0140)) - 0.0205);
	lay(c, high, look_c * 0.12, inside(leaf - 0.0016, px) * rubbed, 0.9);
	lay(c, high, vec3(0.02, 0.13, 0.02), inside(leaf, px) * rubbed, 0.9);
	c = mix(c, look_a, line(l.y, 0.0004, px) * inside(leaf + 0.001, px));
	vec2 b = q - vec2(0.1720, 0.0790);
	vec2 t = turn(b, 0.7);
	float mark = min(abs(length(b) - 0.0105) - 0.0008, max(max(length(t - vec2(0.0, 0.0055)) - 0.0090, length(t + vec2(0.0, 0.0055)) - 0.0090), 0.0004 - abs(t.y)));
	lay(c, high, look_c * 0.45, inside(mark, px) * rubbed, 0.1);
}

// One kite, far up, and the string that goes down to the small one.
void picture_kite(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	c = mix(look_a, look_a * 0.52, smoothstep(0.02, 0.10, q.y + hand * 0.02));
	float string_ = q.y - 0.0300 - 0.0500 * smoothstep(0.060, 0.170, q.x) + 0.0100 * sin((q.x - 0.060) * 28.6);
	lay(c, high, look_c, line(string_, 0.00045, px) * step(0.0600, q.x) * step(q.x, 0.1690), 0.5);
	vec2 k = turn(q - vec2(0.0560, 0.0540), 0.38);
	float body = abs(k.x) * 0.72 + abs(k.y) * (k.y > 0.0 ? 1.0 : 0.72) - 0.0270;
	lay(c, high, look_c, inside(body, px), 0.9);
	lay(c, high, look_b, inside(body + 0.0024, px) * (k.x * k.y > 0.0 ? 1.0 : 0.0), 1.0);
	lay(c, high, look_a * 0.45, inside(body + 0.0024, px) * (k.x * k.y > 0.0 ? 0.0 : 1.0), 0.9);
	lay(c, high, look_c, inside(max(length(vec2(abs(k.x) - 0.0115, k.y - 0.0035)) - 0.0042, body), px), 1.0);
	lay(c, high, look_a * 0.3, inside(length(vec2(abs(k.x) - 0.0115, k.y - 0.0035)) - 0.0018, px), 1.0);
	lay(c, high, look_c, line(k.x, 0.0006, px) * inside(body, px), 1.0);
	lay(c, high, look_c, line(k.y + 0.012 * (1.0 - pow(k.x / 0.0370, 2.0)) - 0.006, 0.0005, px) * inside(body, px), 1.0);
	float tail = k.x - 0.0050 * sin(k.y * 190.0);
	lay(c, high, look_b, line(tail, 0.0005, px) * step(k.y, -0.0370) * step(-0.0700, k.y), 0.8);
	for (int i = 0; i < 2; i++) {
		vec2 t = k - vec2(0.0050 * sin((-0.0455 - 0.0110 * float(i)) * 190.0), -0.0455 - 0.0110 * float(i));
		lay(c, high, i == 0 ? look_c : look_b, inside(max(abs(t.y) - abs(t.x) * 0.62 - 0.0004, abs(t.x) - 0.0058), px), 0.9);
	}
	vec2 f = turn(q - vec2(0.1740, 0.0830), -0.5);
	float small_ = abs(f.x) * 0.8 + abs(f.y) - 0.0090;
	lay(c, high, f.x > 0.0 ? look_b : look_c, inside(small_, px), 0.9);
	lay(c, high, look_a * 0.4, line(f.x, 0.0004, px) * inside(small_, px), 0.9);
}

// Washing on a line before a blue wall; further on the same line only one sock.
void picture_washing(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	float rubbed = soft(q * 46.0);
	c = mix(look_a, look_b * 0.62, smoothstep(0.45, 0.85, rubbed) * 0.18);
	float rope = 0.0860 - 0.0180 * (1.0 - pow((q.x - 0.0850) / 0.0850, 2.0)) * step(abs(q.x - 0.0850), 0.0850);
	lay(c, high, look_c * 0.55, line(q.y - rope, 0.0006, px), 0.6);
	float d = rope - q.y;                                                                                    // how far under the line
	float sway = 0.0016 * sin(d * 120.0);
	// a shirt
	float x = q.x - 0.0330 - sway;
	float shirt = min(box(vec2(x, d - 0.0230), vec2(0.0115, 0.0225)), max(abs(d - 0.0085 - abs(x) * 0.42) - 0.0062, abs(x) - 0.0215));
	shirt = max(shirt, -(length(vec2(x, d + 0.0005)) - 0.0048));
	lay(c, high, look_c, inside(shirt, px), 0.9);
	lay(c, high, look_a, line(near_zero(x - 0.0029, 0.0058), 0.0006, px) * inside(shirt + 0.0008, px), 0.8);
	// a long cloth with two borders
	x = q.x - 0.0790 - sway * 1.6;
	float cloth = box(vec2(x, d - 0.0300), vec2(0.0140, 0.0310));
	lay(c, high, vec3(0.50, 0.10, 0.06), inside(cloth, px), 1.0);
	lay(c, high, vec3(0.80, 0.52, 0.16), inside(max(cloth, min(abs(d - 0.0550) - 0.0020, abs(d - 0.0485) - 0.0007)), px), 1.0);
	c *= 1.0 - 0.28 * inside(cloth, px) * smoothstep(0.2, 0.9, sin(x * 900.0 + d * 30.0));
	// a towel
	x = q.x - 0.1140 - sway;
	float towel = box(vec2(x, d - 0.0140), vec2(0.0100, 0.0145));
	lay(c, high, look_b, inside(towel, px), 0.9);
	lay(c, high, look_c, inside(max(towel, abs(d - 0.0225) - 0.0014), px), 0.9);
	// one sock
	x = q.x - 0.1660;
	float sock = min(box(vec2(x, d - 0.0070), vec2(0.0026, 0.0072)), box(vec2(x - 0.0024, d - 0.0140), vec2(0.0042, 0.0022)) - 0.0010);
	lay(c, high, vec3(0.80, 0.52, 0.16), inside(sock, px), 1.0);
	float pegs = 1.0;
	for (int i = 0; i < 4; i++) {
		float at = i == 0 ? 0.0330 : i == 1 ? 0.0790 : i == 2 ? 0.1140 : 0.1660;
		float apart = i == 3 ? 0.0 : 0.0085;
		pegs = min(pegs, box(vec2(abs(q.x - at) - apart, d), vec2(0.0008, 0.0028)));
	}
	lay(c, high, vec3(0.55, 0.36, 0.17), inside(pegs, px), 1.0);
}

// One large fish with all its scales, and one so small that it got away.
void picture_catch(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	c = mix(look_a * 0.55, look_a * 1.25, smoothstep(0.0, 0.10, q.y + 0.01 * sin(q.x * 60.0)));
	float ripple = near_zero(q.y + 0.0016 * sin(q.x * 90.0 + q.y * 60.0), 0.0150);
	lay(c, high, look_a * 1.7, line(ripple, 0.0004, px) * smoothstep(0.50, 0.62, soft(q * vec2(30.0, 60.0))), 0.3);
	vec2 f = turn(q - vec2(0.0640, 0.0450), 0.16);
	float body = max(length(f - vec2(0.0, -0.0340)) - 0.0540, length(f - vec2(0.0, 0.0340)) - 0.0540);
	vec2 t = f + vec2(0.0420, 0.0);
	float tail = max(max(abs(t.y) + t.x * 1.05 - 0.0030, -t.x - 0.0190), -(length(t + vec2(0.0270, 0.0)) - 0.0110));
	float fin = max(length(f - vec2(-0.0060, 0.0120)) - 0.0165, 0.0160 - f.y);
	fin = min(fin, max(length(f - vec2(-0.0120, -0.0130)) - 0.0115, f.y + 0.0160));
	lay(c, high, look_c, inside(min(tail, fin), px), 0.7);
	lay(c, high, look_c * 0.35, line(near_zero(f.x + f.y * (f.x < -0.040 ? 0.0 : 0.3), 0.0034), 0.0004, px) * inside(min(tail, fin) + 0.0006, px), 0.3);
	lay(c, high, look_b * 0.30, inside(body - 0.0010, px), 0.7);
	lay(c, high, mix(look_b, vec3(0.90, 0.90, 0.82), smoothstep(0.004, -0.016, f.y)), inside(body, px), 0.9);
	vec2 g = vec2(f.x / 0.0066, f.y / 0.0058);
	float row = floor(g.x);
	vec2 cell = vec2(fract(g.x), fract(g.y + 0.5 * mod(row, 2.0)) - 0.5);
	float scale = abs(length(vec2(cell.x - 0.10, cell.y * 1.15)) - 0.62) - 0.07;
	lay(c, high, look_a * 0.8, inside(scale * 0.0060, px) * inside(body + 0.0010, px) * step(f.x, 0.0190), 0.4);
	lay(c, high, look_a * 0.6, line(length(f - vec2(0.0080, 0.0)) - 0.0150, 0.0006, px) * step(0.0140, f.x) * inside(body, px), 0.5);
	lay(c, high, look_c, inside(length(f - vec2(0.0290, 0.0036)) - 0.0034, px), 1.0);
	lay(c, high, look_a * 0.15, inside(length(f - vec2(0.0294, 0.0036)) - 0.0019, px), 1.0);
	lay(c, high, look_a * 0.3, inside(way(f, vec2(0.0340, -0.0030), vec2(0.0400, -0.0018)) - 0.0005, px), 0.4);
	vec2 s = (q - vec2(0.1720, 0.0820)) * 1.0;
	float tiny = max(length(s - vec2(0.0, -0.0080)) - 0.0108, length(s - vec2(0.0, 0.0080)) - 0.0108);
	tiny = min(tiny, max(abs(s.y) + s.x + 0.0055, -s.x - 0.0110));
	lay(c, high, look_c, inside(tiny, px), 0.9);
	lay(c, high, look_a * 0.2, inside(length(s - vec2(0.0042, 0.0006)) - 0.0008, px), 0.9);
}

// Somebody's umbrella in the rain, seen from behind; it splashes on the road.
void picture_monsoon(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	c = mix(look_a * 0.95, look_a * 0.42, smoothstep(0.02, 0.11, q.y));
	lay(c, high, look_b * 1.1, inside(q.y - 0.0170, px), 0.1);
	vec2 u = turn(q - vec2(0.0640, 0.0520), 0.20);
	vec2 d = turn(q, 0.24);                                                                                  // rain: each streak with its own length, none under the umbrella
	float no = floor(d.x / 0.0062);
	float drop_ = fract(d.y / 0.0300 + dice(vec2(no, 4.0)) * 7.0);
	float under = step(abs(q.x - 0.0610), 0.0330) * step(q.y, 0.0560);
	float wet_ = line(near_zero(d.x - 0.0031 + 0.0016 * (dice(vec2(no, 9.0)) - 0.5), 0.0062), 0.00045, px) * step(drop_, 0.25 + 0.35 * dice(vec2(no, 6.0))) * (1.0 - under);
	lay(c, high, look_c, wet_ * 0.75 * step(0.0170, q.y), 0.7);
	// two people under one
	vec2 m = q - vec2(0.0550, 0.0160);
	float man = min(length(m - vec2(0.0, 0.0315)) - 0.0050, box(m - vec2(0.0, 0.0135), vec2(0.0058 - 0.14 * (m.y - 0.0135), 0.0128)));
	m = q - vec2(0.0690, 0.0160);
	float child = min(length(m - vec2(0.0, 0.0205)) - 0.0044, box(m - vec2(0.0, 0.0085), vec2(0.0044 - 0.20 * (m.y - 0.0085), 0.0086)));
	lay(c, high, look_b * 0.42, inside(man, px), 0.6);
	lay(c, high, vec3(0.70, 0.46, 0.14), inside(child, px), 0.7);
	lay(c, high, look_b * 0.42, inside(length(m - vec2(0.0, 0.0205)) - 0.0044, px), 0.7);
	lay(c, high, look_b * 0.5, inside(way(u, vec2(0.0, -0.0240), vec2(0.0, 0.0300)) - 0.0007, px), 0.6);
	float r = length(u - vec2(0.0, -0.0080));
	float shade = max(r - 0.0345, -(u.y + 0.0008 - 0.0050 * abs(sin((u.x + 0.0345) * 136.6 * 0.3333 * 2.0))));
	lay(c, high, vec3(0.62, 0.13, 0.08), inside(shade, px), 0.9);
	float a = atan(u.x, u.y + 0.0420);
	lay(c, high, vec3(0.28, 0.05, 0.04), line(near_zero(a * 0.05 + 0.0045, 0.0090), 0.00045, px) * inside(shade + 0.0006, px), 0.5);
	c = mix(c, look_c, inside(shade, px) * smoothstep(0.0015, 0.0, abs(r - 0.0325)) * 0.6);
	lay(c, high, look_b * 0.5, inside(way(u, vec2(0.0, 0.0260), vec2(0.0, 0.0310)) - 0.0010, px), 1.0);
	// where it falls: rings
	for (int i = 0; i < 4; i++) {
		vec2 o = q - vec2(0.0140 + 0.0480 * float(i), i % 2 == 0 ? 0.0085 : 0.0030);
		float ring_ = length(o * vec2(1.0, 2.6));
		lay(c, high, look_c, (line(ring_ - 0.0070, 0.0005, px) + line(ring_ - 0.0035, 0.0004, px)) * 0.8, 0.5);
	}
}

// Roofs of tin, one behind the other, with stones that hold them, and a cat.
void picture_tin(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	c = look_a * mix(0.34, 0.12, smoothstep(0.03, 0.10, q.y));                                               // night
	lay(c, high, vec3(0.85, 0.76, 0.52), inside(length(q - vec2(0.1430, 0.0850)) - 0.0125, px), 0.8);
	for (int i = 0; i < 3; i++) {
		vec2 o = i == 0 ? vec2(0.1000, 0.0620) : i == 1 ? vec2(0.0270, 0.0560) : vec2(0.0720, 0.0330);          // the ridge's middle, and how it falls
		float falls = i == 1 ? -0.34 : i == 2 ? -0.16 : 0.26;
		vec2 u = q - o;
		float roof = max(u.y - falls * u.x, abs(u.x) - (i == 2 ? 0.0520 : 0.0440));
		float eave = max(roof, -(u.y - falls * u.x + 0.0260));
		float wall = max(roof, abs(u.x) - (i == 2 ? 0.0480 : 0.0400));
		lay(c, high, look_c * 0.34, inside(wall, px), 0.2);
		vec3 tin = i == 0 ? look_b * 1.25 : i == 1 ? look_a * 0.75 : look_a * 1.15;
		lay(c, high, tin, inside(eave, px), 0.8);
		float rust = smoothstep(0.68, 0.76, soft(q * vec2(60.0, 40.0) + float(i) * 5.0));
		c = mix(c, look_b, rust * inside(eave, px) * (i == 0 ? 0.0 : 0.8));
		float wave = near_zero(u.x + u.y * 0.25, 0.0046);
		lay(c, high, tin * 0.42, line(wave, 0.0007, px) * inside(eave + 0.0008, px), 0.2);
		lay(c, high, tin * 1.5, line(u.y - falls * u.x + 0.0012, 0.0007, px) * inside(eave, px), 1.0);
	}
	float stones = min(egg(q - vec2(0.0480, 0.0395), vec2(0.0050, 0.0030)), egg(q - vec2(0.0960, 0.0315), vec2(0.0042, 0.0028)));
	lay(c, high, vec3(0.34, 0.31, 0.28), inside(stones, px), 1.0);
	vec2 w = q - vec2(0.0700, 0.0130);
	lay(c, high, vec3(0.90, 0.58, 0.20), inside(box(w, vec2(0.0062, 0.0060)), px), 0.4);
	lay(c, high, look_c * 0.3, inside(min(abs(w.x), abs(w.y)) - 0.0006, px) * inside(box(w, vec2(0.0062, 0.0060)), px), 0.6);
	vec2 k = q - vec2(0.1395, 0.0790);                                                                       // the cat sits on the highest one, before the moon
	float cat = min(egg(k, vec2(0.0046, 0.0070)), length(k - vec2(0.0022, 0.0082)) - 0.0035);
	cat = min(cat, max(abs(abs(k.x - 0.0022) - 0.0022) + (k.y - 0.0135) * 0.5, 0.0100 - k.y));
	cat = min(cat, abs(length(k - vec2(-0.0070, -0.0030)) - 0.0040) - 0.0009 + 10.0 * max(0.0, k.y + 0.0030) * step(-0.0070, k.x));
	lay(c, high, look_c * 0.12, inside(cat, px), 1.0);
}

// Dark lacquered wood; one chilli laid into it in red, as long as a hand, and a small one that fell beside it.
void picture_chilli(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	float grain = soft(vec2(q.x * 22.0 + 2.0 * soft(q * 9.0), q.y * 210.0));
	c = look_a * (0.55 + 0.9 * grain);
	high = 0.5;
	for (int i = 0; i < 2; i++) {
		vec2 k = i == 0 ? turn(q - vec2(0.0680, 0.0470), 0.20) : turn(q - vec2(0.1700, 0.0800), -0.55) * 3.6;
		float u = clamp((k.x + 0.0520) / 0.0980, 0.0, 1.0);                                                  // from its point to where it grew
		float mid = 0.0150 - 0.0560 * (u - 0.42) * (u - 0.42) * 1.6;
		float half_ = 0.0118 * pow(u, 0.55) * (1.0 - 0.18 * u);
		float pod = max(abs(k.y - mid) - half_, max(-0.0520 - k.x, k.x - 0.0460));
		pod = min(pod, egg(k - vec2(0.0450, mid), vec2(0.0062, half_)));
		float d = px * (i == 0 ? 1.0 : 3.6);
		lay(c, high, vec3(0.62, 0.42, 0.16), inside(pod - 0.0013, d), 0.8);
		lay(c, high, look_b, inside(pod, d), 1.0);
		c = mix(c, look_b * 0.35, inside(pod, d) * smoothstep(0.1, 0.9, (mid - k.y) / 0.0110));
		c = mix(c, vec3(0.95, 0.60, 0.42), inside(abs(k.y - mid - half_ * 0.45) - 0.0008, d) * step(0.35, u) * step(u, 0.86) * 0.8);
		float cap = max(length(k - vec2(0.0500, mid)) - 0.0112 - 0.0016 * cos(atan(k.y - mid, k.x - 0.0500) * 5.0), 0.0440 - k.x);
		lay(c, high, vec3(0.62, 0.42, 0.16), inside(cap - 0.0010, d), 0.8);
		lay(c, high, look_c, inside(cap, d), 1.0);
		float stem = abs(k.y - mid - 9.0 * (k.x - 0.0580) * (k.x - 0.0580)) - 0.0019;
		lay(c, high, look_c * 1.3, inside(max(stem, abs(k.x - 0.0690) - 0.0110), d), 1.0);
	}
}

// A coast with its depths, one large rose, the way of a ship to an anchor.
void picture_chart(vec2 q, float hand, float px, inout vec3 c, inout float high) {
	c = look_a * (0.86 + 0.14 * soft(q * 24.0));
	c = mix(c, look_a * 0.66, smoothstep(0.62, 0.78, soft(q * 13.0 + 4.0)) * 0.5);
	high = 0.5;
	float coast = q.y - 0.0160 - 0.0130 * soft(vec2(q.x * 26.0, 3.0)) - 0.0040 * soft(vec2(q.x * 95.0, 8.0)) + 0.05 * max(0.0, q.x - 0.15);
	lay(c, high, look_b * 0.85, inside(coast, px), 0.9);
	lay(c, high, look_c * 0.5, line(coast, 0.0007, px), 0.0);
	for (int i = 1; i < 4; i++) {
		c = mix(c, look_b * 0.8, line(coast - 0.0042 * float(i) - 0.0010 * float(i * i), 0.0003, px) * (0.9 - 0.2 * float(i)));
	}
	vec2 o = q - vec2(0.0520, 0.0610);
	float n = length(o);
	float a = atan(o.y, o.x) + 0.2;
	c = mix(c, look_c * 0.8, line(near_zero(a, 0.39270) * n, 0.00025, px) * step(0.0290, n) * 0.55 * smoothstep(0.1300, 0.0400, n) * inside(-coast, px));
	lay(c, high, look_c, line(n - 0.0285, 0.0005, px) + line(n - 0.0262, 0.0003, px), 0.1);
	for (int i = 0; i < 2; i++) {                                                                            // four short points under four long ones
		float every = 1.570796;
		float k = near_zero(a + (i == 0 ? 0.785398 : 0.0), every);
		float long_ = i == 0 ? 0.0170 : 0.0258;
		float star = abs(k) * n - max(0.0, (long_ - n)) * 0.20;
		star = max(star, n - long_);
		star = max(star, abs(k) * n - n * 0.72);
		lay(c, high, k > 0.0 ? look_c * 0.55 : vec3(0.58, 0.19, 0.12), inside(star, px), 0.05);
	}
	lay(c, high, look_a, inside(n - 0.0024, px), 0.6);
	float course = q.y - 0.0480 - 0.0330 * smoothstep(0.085, 0.165, q.x);
	lay(c, high, vec3(0.58, 0.19, 0.12), line(course, 0.0007, px) * step(0.45, fract(q.x / 0.0060)) * step(0.0860, q.x) * step(q.x, 0.1620), 0.1);
	vec2 k = q - vec2(0.1740, 0.0820);
	float anchor = min(box(k, vec2(0.0008, 0.0085)), box(k - vec2(0.0, 0.0052), vec2(0.0042, 0.0007)));
	anchor = min(anchor, abs(length(k - vec2(0.0, 0.0102)) - 0.0019) - 0.0005);
	anchor = min(anchor, max(abs(length(k - vec2(0.0, -0.0010)) - 0.0074) - 0.0009, k.y + 0.0030));
	lay(c, high, look_c * 0.55, inside(anchor, px), 0.0);
}

// The faces that are not the picture: one colour and one line. And the band on the barrel.
void picture_rest(float y, bool band, float px, inout vec3 c, inout float high) {
	vec3 ground = look_pattern == 40 ? look_b * 0.62 : look_pattern == 41 ? look_a * 0.9 : look_pattern == 50 ? look_a * 1.1 : look_pattern == 49 ? look_a * 0.8 : look_pattern == 51 ? look_c * 0.6 : look_a * 0.55;
	vec3 edge = look_pattern == 40 ? look_a : look_pattern == 48 || look_pattern == 46 ? look_c : look_b;
	c = band ? (look_pattern == 42 || look_pattern == 43 || look_pattern == 50 ? look_b : look_c) : ground;
	if (!band) {
		lay(c, high, edge, line(y - 0.45, 0.045, px / 0.02), 0.8);
		lay(c, high, look_c, line(y - 0.45, 0.016, px / 0.02) * (look_pattern == 41 ? 1.0 : 0.0), 1.0);
	}
}

// 0: leave it as it is, 1: painted. c and high come back.
float look_picture(vec3 r, int kind, int pattern, float px, out vec3 c, out float high) {
	c = look_a;
	high = 0.0;
	float at = -r.z;
	float hand = texture(grain_tex, vec2(at, r.y) * 5.0).b - 0.5;
	bool metal = kind == METAL;
	bool steel = canvas_more.w > 0.5;                          // then what hangs below it, magazine and grip, stays as it is
	bool on = at > canvas.x && at < canvas.z && (steel ? r.y > canvas.y - 0.022 * canvas.w : !metal);
	bool band = metal && abs(at - canvas_more.z) < 0.0055;
	if (kind == 0 || kind == GLAZE && !on && at > canvas.x || (metal && !on && !band)) {      // holes, rubber grips, and all that is steel
		return 0.0;
	}
	if (on) {
		vec2 q = (vec2(at, r.y) - canvas.xy) / canvas.w + hand * 0.0006;
		float d = px / canvas.w;
		if (look_pattern == 40) { picture_ferry(q, hand, d, c, high); }
		else if (look_pattern == 41) { picture_lorry(q, hand, d, c, high); }
		else if (look_pattern == 42) { picture_dusk(q, hand, d, c, high); }
		else if (look_pattern == 43) { picture_night_bus(q, hand, d, c, high); }
		else if (look_pattern == 44) { picture_mango(q, hand, d, c, high); }
		else if (look_pattern == 45) { picture_kite(q, hand, d, c, high); }
		else if (look_pattern == 46) { picture_washing(q, hand, d, c, high); }
		else if (look_pattern == 47) { picture_catch(q, hand, d, c, high); }
		else if (look_pattern == 48) { picture_monsoon(q, hand, d, c, high); }
		else if (look_pattern == 49) { picture_tin(q, hand, d, c, high); }
		else if (look_pattern == 50) { picture_chilli(q, hand, d, c, high); }
		else { picture_chart(q, hand, d, c, high); }
	} else {
		picture_rest((r.y - canvas_more.x) / canvas_more.y, band, px, c, high);
	}
	return 1.0;
}
