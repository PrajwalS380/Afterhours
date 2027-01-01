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

// The faces that are not the picture: one colour and one line. And the band on the barrel.
void picture_rest(float y, bool band, float px, inout vec3 c, inout float high) {
	vec3 ground = look_pattern == 40 ? look_b * 0.62 : look_pattern == 41 ? look_a * 0.9 : look_a * 0.55;
	vec3 edge = look_pattern == 40 ? look_a : look_b;
	c = band ? (look_pattern == 42 ? look_b : look_c) : ground;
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
		else { picture_dusk(q, hand, d, c, high); }
	} else {
		picture_rest((r.y - canvas_more.x) / canvas_more.y, band, px, c, high);
	}
	return 1.0;
}
