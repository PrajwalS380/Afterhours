// The Tin Tiger's skin (K-51): sheets of tin, printed flat in five inks before they were pressed. Places are (right, to the muzzle, up).
const vec2 JAW = vec2(0.374, -0.012);
const vec2 KEY = vec2(-0.186, -0.004);
const vec2 TAIL = vec2(-0.352, -0.070);

vec2 turned(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

void tin_moves(inout vec3 v, inout vec3 n, inout vec3 t, inout vec3 b, float way, float much, vec4 life_, vec2 runs_, float lives, float tank_) {
	if (tank_ > 0.5) {                                          // the nest: places are (right, to the back, up)
		if (way > 2.5) {
			vec2 mid = vec2(0.0, 0.074);
			v.xy = mid + turned(v.xy - mid, life_.x * 0.9);
			n.xy = turned(n.xy, life_.x * 0.9);
			t.xy = turned(t.xy, life_.x * 0.9);
			b.xy = turned(b.xy, life_.x * 0.9);
		} else if (way > 1.5) {
			v.x += much * much * 0.022 * sin(life_.x * 2.6 - much * 1.3);
		}
	} else if (way > 3.5) {                                            // the drum and the paws that hold it
		v.y -= runs_.x * 0.084;
	} else if (way > 2.5) {                                     // the key: only the left one, its mirror folds away inside
		if (v.x > 0.0) {
			v = vec3(0.0, KEY);
		} else {
			float aims = floor(runs_.y * 0.1) * 0.01;             // aiming, it slips into the gun's side: nothing stands beside the sights
			float turns = mod(runs_.y, 10.0);
			v.yz = KEY + turned(v.yz - KEY, turns) * (1.0 - 0.80 * aims);
			v.x *= 1.0 - 0.55 * aims;
			n.yz = turned(n.yz, turns);
			t.yz = turned(t.yz, turns);
			b.yz = turned(b.yz, turns);
		}
	} else if (way > 1.5) {                                     // the tail beats, its end the furthest
		v.x += much * much * 0.045 * sin(life_.x * 2.6 - much * 1.3) * lives;
		v.z += much * much * 0.006 * sin(life_.x * 5.2) * lives;
	} else if (way > 0.5) {                                     // the jaw: shut at the end of every pump, a little breath else
		float a = 0.62 * smoothstep(0.55, 1.0, runs_.x) + 0.10 - 0.10 * life_.z + 0.03 * sin(life_.x * 1.6) * lives - 0.16 * life_.w;
		v.yz = JAW + turned(v.yz - JAW, a);
		n.yz = turned(n.yz, a);
		t.yz = turned(t.yz, a);
		b.yz = turned(b.yz, a);
	}
}

// One drop of ink: 1 inside. Soft only as far as the eye can't see it sharp.
float ink(float d, float soft) {
	return smoothstep(-soft, soft, d);
}

// The fat one that keeps what the fallen had. Same press, same inks, its own sheet.
vec3 printed_nest(vec3 p, vec4 told_, float rag, float metres, float open_, vec4 life_, vec3 skin_c, vec3 dark_c, vec3 drum_c, vec3 pale, vec3 red, vec3 light, inout vec3 glows) {
	float x = abs(p.x);
	float soft = clamp(metres * 0.03, 0.03, 0.4);
	float wild = (rag - 0.5) * 0.22;
	vec3 c = skin_c;
	float stripe = 0.0;
	float belly = 0.0;
	vec3 in_low = (p - vec3(0.0, -0.024, 0.046)) / vec3(0.0715, 0.0555, 0.0375);
	vec3 in_high = (p - vec3(0.0, -0.024, 0.046)) / vec3(0.0732, 0.0572, 0.0572);
	if (told_.z < 1.5 && (told_.z > 0.5 || p.z < 0.0455 ? dot(in_low, in_low) < 1.0 && p.z < 0.0455 || dot(in_high, in_high) < 1.0 && p.z > 0.0465 : dot(in_high, in_high) < 1.18 && x < 0.066)) {
		glows += light * 0.03 * (0.5 + life_.y);
		return red * (told_.z > 0.5 ? 0.45 : 0.75);             // its mouth
	}
	if (told_.z > 1.5) {                                        // tail
		stripe = ink(0.27 - abs(fract(p.z * 62.0) - 0.5) + wild * 0.1, soft);
		stripe = max(stripe, step(p.y, 0.069) * step(0.13, p.z));
	} else if (told_.z > 0.5) {                                 // the head: from its nose outwards
		vec2 r = vec2(x, p.z - 0.072);
		float far = length(vec3(r, (p.y + 0.082) * 0.8));
		float a = atan(r.y, r.x);
		float wide_ = smoothstep(0.036, 0.085, far) * 0.36;
		stripe = ink(wide_ - abs(fract(a * 1.75 + wild * 0.4 + 0.12) - 0.5), soft) * step(0.036, far);
		stripe = max(stripe, ink(0.21 - abs(fract((p.z + p.y * 0.6) * 105.0) - 0.5), soft) * step(x, 0.0125) * step(0.094, p.z) * step(p.y, -0.020));
		float eye = length(vec2(x - 0.0290, p.z - 0.0820));
		float pad = 1.0 - smoothstep(0.0225, 0.0240, length(vec2(x - 0.019, (p.z - 0.0610) * 1.15)));
		pad *= step(p.y, -0.060);
		float ear = (1.0 - smoothstep(0.0125, 0.0138, length(vec2(x - 0.0485, p.z - 0.1025)))) * step(p.y, -0.014);
		belly = max(max(pad, ear), (1.0 - smoothstep(0.0185, 0.0198, eye)) * step(p.y, -0.040));
		stripe *= 1.0 - belly;
		stripe = max(stripe, ink(0.0010 - abs(eye - 0.0194), 0.0003 + metres * 0.0002) * step(p.y, -0.040));
		for (int i = 0; i < 3; i++) {
			vec2 dot_ = vec2(0.0165 + 0.0068 * float(i), 0.0640 - 0.0045 * float(i % 2));
			stripe = max(stripe, ink((0.0012 - length(vec2(x, p.z) - dot_)) * 1000.0, 0.4) * step(p.y, -0.070));
		}
		if (p.z < 0.0475) {
			return vec3(0.93, 0.88, 0.74);                      // teeth
		}
	} else {
		if (p.z > 0.0455 && p.y < -0.020 && x < 0.060) {
			return vec3(0.93, 0.88, 0.74);
		}
		vec2 f = vec2(p.y - 0.050, p.z - 0.040);
		float q = length(f) / 0.026;
		float a = p.y * 62.0 + x * 9.0 + wild * 0.5 + sin(p.z * 60.0) * 0.12;
		stripe = ink(0.34 * smoothstep(0.012, 0.075, p.z) - abs(fract(a) - 0.5), soft) * step(0.0, p.y);
		bool chin = p.y < -0.020 && x < 0.070;
		belly = chin ? ink((0.034 - p.z) * 200.0, 0.4) : ink((-0.054 - p.y) * 300.0, 0.4) + ink((0.016 - p.y) * 300.0, 0.4) * step(0.0, p.y) * step(p.z, 0.028);
		if (!chin && p.y < 0.0 && p.y > -0.054) {
			stripe = ink(0.20 - abs(fract(p.y * 75.0) - 0.5), soft);
		}
		if (x > 0.080 && p.z > 0.012) {
			float leafs = 0.72 + 0.26 * cos(atan(f.y, f.x) * 8.0);
			float on_ = ink((1.10 - q) * 8.0, soft * 2.0);
			stripe *= 1.0 - on_;
			c = mix(c, drum_c, on_);
			c = mix(c, pale, ink((leafs - q) * 5.0, soft * 2.0));
			c = mix(c, red, ink((0.40 - q) * 8.0, soft * 2.0));
		}
		stripe *= 1.0 - clamp(belly, 0.0, 1.0);
	}
	c = mix(c, pale, clamp(belly, 0.0, 1.0));
	return mix(c, dark_c, stripe) * (0.92 + 0.16 * rag);
}

vec3 printed(vec3 p, vec4 told_, float rag, float line_, float ridge, float groove, float open_, float metres, vec4 life_, vec3 skin_c, vec3 dark_c, vec3 drum_c, vec3 pale, vec3 red, vec3 light, float tank_, out vec3 glows, out float bare) {
	float sheet = told_.w * 100.0;                             // 0 tiger, 1 drum, 2 red, 3 eye
	float x = abs(p.x);
	float s = p.y;
	float u = p.z;
	float soft = clamp(metres * 0.10, 0.03, 0.5);              // how fine a line may be from here
	glows = light * groove * (0.03 + 0.22 * life_.y) * open_;   // a lamp among the works: it shines through every seam
	bare = smoothstep(0.35, 0.8, ridge) * smoothstep(0.52, 0.60, rag) * 0.8 + smoothstep(0.70, 0.74, line_) * smoothstep(0.50, 0.60, rag) * 0.35;      // worn on edges, scratched here and there
	if (sheet > 2.5) {                                          // the eye: amber glass, a slit, a lamp behind it
		vec3 d = normalize(vec3(x, s, u) - (tank_ > 0.5 ? vec3(0.0290, -0.0700, 0.0815) : vec3(0.0310, 0.4070, 0.0300)));
		vec3 to = normalize(tank_ > 0.5 ? vec3(0.10, -0.95, 0.16) : vec3(0.62, 0.76, 0.02));
		float a = acos(clamp(dot(d, to), -1.0, 1.0));
		vec2 q = vec2(dot(d, normalize(cross(to, vec3(0.0, 0.0, 1.0)))), d.z);
		float slit = ink(1.0 - length(q / vec2(0.10 + 0.10 * life_.w, 0.46)), 0.10);
		float iris = ink(0.86 - a, 0.05);
		vec3 c = mix(vec3(0.86, 0.84, 0.74), mix(skin_c * vec3(1.0, 1.25, 0.6), light, 0.5 - 0.5 * a), iris);
		c = mix(c, dark_c * 0.4, ink(0.09 - abs(a - 0.86), 0.04));
		c = mix(c, vec3(0.004), slit);
		glows = light * iris * (1.0 - slit) * (0.35 + 0.55 * life_.y + 2.0 * life_.w) * (1.0 - 0.6 * a);
		bare = 0.0;
		return c;
	}
	if (sheet > 1.5) {                                          // candy red
		return red * (0.8 + 0.25 * rag);
	}
	if (sheet > 0.5) {                                          // the drum: green, a row of teeth at each rim, a wave of pale leaves between
		float a = atan(p.x, u - 0.005) * 2.5465;                // 16 round it
		float tooth = abs(fract(a) - 0.5) * 2.0;
		float at_ = (s - 0.268) / 0.060;
		vec3 c = mix(drum_c * 0.75, drum_c * 1.15, 0.5 - 0.5 * at_ * at_);
		c = mix(c, pale, ink(abs(at_) - 1.02 + 0.30 * (1.0 - tooth), soft * 0.6) );
		c = mix(c, red, ink(abs(at_) - 1.04, soft * 0.3));
		vec2 leaf = vec2(fract(a * 0.5 + 0.25 * sin(at_ * 6.0)) - 0.5, at_ * 0.7);
		c = mix(c, skin_c, ink(0.20 - length(leaf * vec2(1.0, 0.9)), soft * 0.3));
		c = mix(c, pale, ink(0.09 - length(leaf), soft * 0.3));
		return c;
	}
	if (tank_ > 0.5) {
		return printed_nest(p, told_, rag, metres, open_, life_, skin_c, dark_c, drum_c, pale, red, light, glows);
	}
	bool tail = told_.z > 1.5 && told_.z < 2.5;
	bool paw = told_.z > 3.5;
	bool head = s > 0.300 && !paw && !tail;
	float wild = (rag - 0.5) * 0.22;                           // a printer's edge: clean, a little uneven
	vec3 c = skin_c;
	float stripe = 0.0;
	float belly = 0.0;
	if (tail) {
		vec2 r = vec2(s + 0.285, u + 0.105);
		float a = atan(r.y, r.x) * 3.2;
		stripe = ink(0.30 - abs(fract(a) - 0.5) + wild * 0.1, soft * 0.5);
		float tip = 1.0 - smoothstep(0.018, 0.021, length(vec2(s + 0.160, u + 0.226)));
		stripe = max(stripe, tip);
	} else if (paw) {
		stripe = ink(0.20 - abs(fract((s + u) * 60.0) - 0.5), soft * 0.6) * step(0.337, s);
		belly = ink((0.318 - s) * 200.0, 0.4);
	} else if (head) {
		vec2 r = vec2(s - 0.420, u - 0.012);
		float far = length(r);
		float a = atan(r.y, -r.x);
		float width = smoothstep(0.034, 0.066, far) * 0.34 + smoothstep(0.066, 0.10, far) * 0.10;
		stripe = ink(width - abs(fract(a * 2.55 + wild * 0.35 + 0.3) - 0.5) * 1.0, soft * 0.45) * smoothstep(0.030, 0.036, far);
		float brow = ink(0.22 - abs(fract(s * 95.0 + x * 20.0) - 0.5), soft * 0.5) * smoothstep(0.050, 0.054, u) * step(s, 0.432) * step(x, 0.030);
		stripe = max(stripe, brow);
		float pad = 1.0 - smoothstep(0.0195, 0.0215, length(vec2(s - 0.437, u - 0.027)) + wild * 0.002);
		float round_eye = 1.0 - smoothstep(0.0170, 0.0185, length(vec2(s - 0.405, (u - 0.030) * 1.05)));
		float chin = told_.z > 0.5 ? 1.0 - smoothstep(-0.046, -0.042, u - (s - 0.42) * 0.3) : 0.0;
		float ear = 1.0 - smoothstep(0.0100, 0.0115, length(vec2(s - 0.357, u - 0.062)));
		belly = max(max(pad, chin), max(round_eye, ear) * smoothstep(0.030, 0.034, x));
		float tooth = told_.z > 0.5 ? step(-0.0405, u) * step(0.4125, s) * step(0.004, x) : (1.0 - smoothstep(0.0100, 0.0120, u)) * step(0.420, s) * step(-0.012, u);
		if (tooth > 0.5) {
			return vec3(0.93, 0.88, 0.74);
		}
		float throat = (1.0 - smoothstep(0.30, 0.55, open_)) * step(0.385, s) * step(x, 0.026);
		c = mix(c, red * 0.6, throat);
		glows += light * throat * (0.10 + 0.25 * life_.y + 5.0 * life_.w);
		stripe *= (1.0 - belly) * (1.0 - throat);
		float ring = ink(0.0013 - abs(length(vec2(s - 0.405, (u - 0.030) * 1.05)) - 0.0180), 0.0003 + metres * 0.0004) * smoothstep(0.028, 0.032, x);
		stripe = max(stripe, ring);
		float dots = 0.0011 - min(min(length(vec2(s - 0.4385, u - 0.0335)), length(vec2(s - 0.447, u - 0.036))), min(length(vec2(s - 0.4515, u - 0.027)), length(vec2(s - 0.443, u - 0.0235))));
		stripe = max(stripe, ink(dots * 1000.0, 0.3) * pad);
	} else {
		float mid = s > -0.10 ? 0.027 : 0.027 + (s + 0.10) * 0.27;
		float high = s > -0.10 ? 0.030 : mix(0.030, 0.054, smoothstep(-0.12, -0.30, s));
		float h = (u - mid) / high;                              // 1 its back, -1 its belly
		float a = s * 31.0 + sin(h * 1.9 + s * 40.0) * 0.20 + wild * 0.5;
		float up_ = fract(a * 0.5) < 0.5 ? 1.0 : 0.62;            // long ones and short ones
		float wide_ = 0.36 * smoothstep(-0.75, 0.9, h * up_ + (up_ - 1.0) * 0.4);
		stripe = ink(wide_ - abs(fract(a) - 0.5) * 1.0, soft * 0.45) * step(0.02, wide_);
		belly = ink((-0.72 - h) * 6.0 + wild * 2.0, 0.3) * step(-1.25, h);
		if (h < -1.10 && s < -0.17) {                              // the leg: bands round it, pale toes
			stripe = ink(0.20 - abs(fract(u * 62.0 + s * 12.0) - 0.5), soft * 0.5) * step(-0.112, u);
			belly = ink((s + 0.206) * 300.0, 0.4);
		}
		// flowers by hand of somebody who made ten thousand of them: one on the haunch, one on the shoulder
		for (int i = 0; i < 2; i++) {
			vec2 f = vec2(s, u) - (i == 0 ? vec2(-0.258, -0.038) : vec2(0.092, 0.022));
			float size = i == 0 ? 0.030 : 0.0185;
			float q = length(f) / size;
			float leafs = 0.72 + 0.26 * cos(atan(f.y, f.x) * 8.0);
			float in_ = ink((leafs - q) * 5.0, soft * 2.0);
			stripe *= 1.0 - ink((1.12 - q) * 6.0, soft * 2.0);
			c = mix(c, drum_c, ink((1.10 - q) * 8.0, soft * 2.0));
			c = mix(c, pale, in_);
			c = mix(c, red, ink((0.40 - q) * 8.0, soft * 2.0));
			belly *= 1.0 - ink((1.12 - q) * 6.0, soft * 2.0);
		}
		c = mix(c, c * vec3(0.78, 0.55, 0.45), smoothstep(0.1, 1.0, h) * 0.55 * step(-1.1, h));      // darker towards its back
	}
	c = mix(c, pale, belly);
	c = mix(c, dark_c, stripe);
	// seen near: the dots the press made
	float near_ = 1.0 - smoothstep(0.25, 0.8, metres);
	if (near_ > 0.01) {
		vec2 g = fract(turned(vec2(s, u + x * 0.7), 0.5) * 900.0) - 0.5;
		c *= 1.0 - near_ * 0.16 * smoothstep(0.36, 0.26, length(g)) * (1.0 - stripe);
	}
	return c * (0.92 + 0.16 * rag);
}
