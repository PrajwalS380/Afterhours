// The Kite Cutter's skin (K-51): tissue paper pasted together, split bamboo, string with ground glass on it. Places are (right, to the muzzle, up).
const vec2 WING_AT = vec2(0.0165, 0.0155);
const vec3 CANDLE = vec3(0.0, 0.112, 0.004);

vec2 kite_turned(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

// runs_.x: how far the slide is back. runs_.y: whole hundredths how much you aim, behind the dot how fast you run.
void kite_moves(inout vec3 v, inout vec3 n, inout vec3 t, inout vec3 b, float way, float much, vec4 life_, vec2 runs_, float lives, float tank_) {
	if (tank_ > 0.5) {                                          // the bundle: places are (right, to the back, up)
		v.z += much * 0.0022 * sin(life_.x * 5.0 + v.x * 50.0 + v.y * 30.0) + much * 0.006 * life_.w;
		return;
	}
	float fast = fract(runs_.y) / 0.9;
	float aims = floor(runs_.y) / 100.0;
	float side = v.x < 0.0 ? -1.0 : 1.0;
	if (way > 3.5) {                                            // string and skin of the slide
		v.y -= runs_.x * 0.043;
	} else if (way > 2.5) {                                     // the wings: half shut, they open and beat
		float a = 0.42 * life_.z + 0.05 * sin(life_.x * 3.1) * lives + 0.16 * fast * sin(life_.x * 17.0) - 0.30 * life_.w - 0.12 * aims;
		vec2 at = vec2(abs(v.x), v.z) - WING_AT;
		at = WING_AT + kite_turned(at, a);
		v = vec3(at.x * side, v.y - much * 0.030 * fast, at.y + much * (0.0040 + 0.010 * fast) * sin(life_.x * 6.0 - much * 4.0 + side) * lives);
		n.xz = kite_turned(n.xz, a * side);
		t.xz = kite_turned(t.xz, a * side);
		b.xz = kite_turned(b.xz, a * side);
	} else if (way > 1.5) {                                     // tail and strips: a wave runs down them; as you run they stream behind you
		float w = life_.x * 4.6 - much * 5.0;
		v.x += much * (0.008 + 0.012 * fast) * sin(w) * lives;
		v.z += much * ((0.003 + 0.008 * fast) * sin(w * 1.7 + 1.0) * lives + 0.050 * fast);
		v.y -= much * 0.045 * fast;
	} else if (way > 0.5) {                                     // the great sheets shiver, and swell with every shot
		float shiver = sin(life_.x * 11.0 + v.y * 70.0 + v.z * 40.0 + side) * 0.0009 * lives + sin(life_.x * 29.0 + v.y * 120.0 - v.z * 90.0) * 0.0024 * fast;
		v.x += side * much * ((shiver + 0.004 * life_.z + 0.006 * life_.w) * (1.0 - 0.7 * aims));
	}
}

// told_.w says the sheet: 0 pink, 1 lime, 2 turquoise, 3 bamboo, 4 string
vec3 kite_skin(vec3 p, vec4 told_, float fibre, float speck, float ridge, float groove, float open_, float metres, float edge_on, vec4 life_, vec2 runs_, vec3 one, vec3 two, vec3 three, vec3 dark, vec3 wood, vec3 light, float tank_, float lid_, out vec3 glows, out float bare, out float dull) {
	int sheet = int(told_.w * 100.0 + 0.5);
	float x = abs(p.x);
	float e = 0.00025 + metres * 0.00035;                       // edges of what is pasted: as sharp as the eye can see
	float aims = floor(runs_.y) / 100.0;
	bare = 0.0;
	dull = 0.72;
	glows = vec3(0.0);
	if (sheet == 3) {                                           // bamboo: pale skin, darker at its knots, scorched here and there
		vec3 c = mix(wood, wood * vec3(0.80, 0.62, 0.36), smoothstep(0.3, 0.75, fibre));
		c = mix(c, dark, smoothstep(0.62, 0.85, ridge) * 0.35 + groove * 0.55);
		dull = 0.34;
		return c * (0.35 + 0.65 * open_);
	}
	if (sheet == 4) {                                           // string, rolled in colour and ground glass
		float grit = smoothstep(0.80, 0.93, speck);
		vec3 c = one * one * mix(0.75, 1.15, ridge);
		float run = pow(0.5 + 0.5 * sin(p.y * 90.0 + p.z * 60.0 - life_.x * (6.0 + 0.0 * aims)), 6.0);
		glows = light * (grit * (0.10 + 0.55 * run * (0.3 + 0.7 * life_.y) + 1.4 * aims * run) + 0.06 * aims) * open_;
		dull = mix(0.45, 0.12, grit);
		return c * (0.35 + 0.65 * open_);
	}
	vec3 c = sheet == 0 ? one : sheet == 1 ? two : three;
	float seam = 0.0;                                           // where two sheets lie on each other their colour is deeper
	if (tank_ > 0.5) {
		vec2 q = vec2(x, p.y);
		e *= 0.3;
		if (lid_ > 0.5) {                                       // the one that flies: a gold moon in its middle, turquoise ends
			float ends = max(abs(q.y + 0.010) * 0.85 + x * 0.35, x) - 0.047;
			c = mix(c, three, smoothstep(-e, e, ends) * (sheet == 0 ? 1.0 : 0.0));
			seam = smoothstep(0.0012 + e, 0.0012, abs(ends + 0.0012));
			float moon = max(length(q - vec2(0.0, 0.004)) - 0.0215, 0.0190 - length(q - vec2(0.0, -0.0045)));
			bare = smoothstep(e, -e, moon) * (sheet == 0 ? 1.0 : 0.0);
		} else {
			float r = length(q);
			float band = r - (sheet == 2 ? 0.088 : 0.070);
			c = mix(c, sheet == 0 ? three : sheet == 1 ? one : two, smoothstep(-e, e, band));
			seam = smoothstep(0.0012 + e, 0.0012, abs(band + 0.0012));
		}
	} else if (sheet == 0) {
		vec2 q = p.yz;
		float nose = q.x - 0.176 + abs(q.y - 0.008) * 0.5;
		c = mix(c, two, smoothstep(-e, e, nose));
		seam = max(seam, smoothstep(0.0016 + e, 0.0016, abs(nose + 0.0016)));
		float heel = 0.078 - q.x - abs(q.y - 0.006) * 0.35;
		c = mix(c, three, smoothstep(-e, e, heel));
		seam = max(seam, smoothstep(0.0016 + e, 0.0016, abs(heel + 0.0016)));
		float moon = length(q - vec2(0.112, -0.0200)) - 0.0165;  // a moon of gold foil, a bite out of it
		moon = max(moon, 0.0145 - length(q - vec2(0.1185, -0.0150)));
		bare = smoothstep(e, -e, moon);
		float eye = length(q - vec2(0.1665, 0.0185));            // it looks where you shoot
		c = mix(c, vec3(0.96, 0.93, 0.84), smoothstep(0.0098 + e, 0.0098, eye));
		c = mix(c, three, smoothstep(0.0072 + e, 0.0072, eye));
		c = mix(c, dark, smoothstep(0.0042 + e, 0.0042, length(q - vec2(0.1680, 0.0185))));
		c = mix(c, vec3(1.0), smoothstep(0.0014 + e, 0.0014, length(q - vec2(0.1695, 0.0205))));
	} else if (sheet == 1 && p.y > 0.070 && x < 0.010) {        // the small one below: quarters
		vec2 q = p.yz - vec2(0.103, -0.068);
		float a = dot(q, vec2(0.49, 0.87));
		float b = dot(q, vec2(0.87, -0.49));
		float quarter = a * b;
		c = mix(c, one, smoothstep(-e * 0.01, e * 0.01, quarter) * step(-0.105, p.z));
		seam = smoothstep(0.0012 + e, 0.0012, min(abs(a), abs(b)));
	} else if (sheet == 2 && x > 0.017 && p.y > 0.050) {        // wings: a lime tip, three pale moons
		float tip = x - 0.053;
		c = mix(c, two, smoothstep(-e, e, tip));
		seam = smoothstep(0.0014 + e, 0.0014, abs(tip + 0.0014));
		for (int i = 0; i < 3; i++) {
			c = mix(c, vec3(0.96, 0.93, 0.84), smoothstep(0.0030 + e, 0.0030, length(vec2(x, p.y) - vec2(0.030 + 0.0085 * float(i), 0.106 - 0.0060 * float(i)))));
		}
	} else if (sheet == 2 && x < 0.0165 && p.y > -0.03 && p.y < 0.09 && p.z > 0.017) {      // the slide's skin: slanting strips
		float strip = fract((p.y + p.z * 0.6) * 38.0);
		c = mix(c, one, smoothstep(0.62 - e * 38.0, 0.62, strip) * smoothstep(1.0, 1.0 - e * 38.0, strip));
	}
	// tissue: long fibres, creases, and light from the candle that hangs inside
	float thin = (0.82 + 0.30 * (fibre - 0.5)) * (1.0 - 0.30 * seam) + 0.10 * ridge;
	vec3 d = (p - mix(CANDLE, vec3(0.0, 0.0, 0.018), tank_)) * vec3(1.0, 0.75, 1.0);
	float near_ = exp(-dot(d, d) * 420.0);
	float beat = 0.25 + 0.75 * life_.y + 1.5 * life_.w + 0.6 * life_.z + 0.9 * tank_;
	vec3 through = c * c * mix(light, vec3(1.0), 0.35);
	glows = through * thin * (0.030 + (0.10 + 0.42 * near_) * beat) * (1.0 - bare) * (1.0 - 0.45 * groove) * (0.4 + 0.6 * open_);
	glows += through * 0.05 * pow(edge_on, 2.0);
	return c * thin * (0.45 + 0.55 * open_);
}
