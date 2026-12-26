// Eelheart's skin (K-52): wet and black, blue light in its seams, glassy needles, an egg one can see into. Places are (right, to the muzzle, up).
const vec2 EEL_JAW = vec2(0.4960, 0.0170);
const vec3 EEL_EYE = vec3(0.0196, 0.5330, 0.0480);

vec2 eel_turned(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

// The light that runs along it, from its tail to its jaw. at: to the muzzle, m
float eel_run(float at, vec4 life_) {
	float slow = pow(0.5 + 0.5 * sin(at * 15.0 - life_.x * 3.0), 6.0);
	float shot = life_.w * exp(-abs(at - mix(0.60, -0.40, life_.w)) * 9.0) * 5.0;
	return slow * (0.35 + 0.65 * life_.y) + shot;
}

// runs_.y: whole hundredths how much you aim
void eel_moves(inout vec3 v, inout vec3 n, inout vec3 t, inout vec3 b, float way, float much, vec4 life_, vec2 runs_, float lives, float tank_) {
	float aims = floor(runs_.y) / 100.0;
	if (tank_ > 0.5) {
		if (way > 0.5) {                                        // what is in the net still moves
			v += n * 0.0018 * sin(v.x * 60.0 + life_.x * 1.3 + v.y * 34.0) * lives * much;
		}
		return;
	}
	if (way < 0.5) {
		return;
	}
	float side = v.x < 0.0 ? -1.0 : 1.0;
	if (way > 3.5) {                                            // what hangs from its chin
		v.x += much * much * 0.016 * sin(life_.x * 1.3 - much * 2.2) * lives;
		v.y += much * much * (0.012 * sin(life_.x * 0.9 - much * 1.6) * lives + 0.030 * life_.w);
	} else if (way > 2.5) {                                     // it breathes
		float k = 0.5 + 0.5 * sin(life_.x * 1.5 - much * 1.6);
		v.x += side * 0.0026 * max(k * lives, aims);
		v.y -= 0.0020 * max(k * lives, aims);
	} else if (way > 1.5) {                                     // its jaw opens while you aim, and snaps with the shot
		float a = -(0.020 * sin(life_.x * 1.5) * lives + 0.26 * aims) * (1.0 - life_.w) + 0.06 * life_.w;
		v.yz = eel_turned(v.yz - EEL_JAW, a) + EEL_JAW;
		n.yz = eel_turned(n.yz, a);
		t.yz = eel_turned(t.yz, a);
		b.yz = eel_turned(b.yz, a);
	} else {                                                    // it holds on, and lets go a little, one part after the other
		float k = sin(much * 44.0 - life_.x * 1.9);
		float hold = smoothstep(0.62, 0.72, much) + smoothstep(0.30, 0.20, much);       // never where your cheek and your eye are
		v += n * (0.0009 * k * lives * min(hold, 1.0) + 0.0016 * life_.w * exp(-abs(much - 1.0 + life_.w) * 12.0) * min(hold, 1.0));
	}
}

// told_.w says of what: 0 skin, 1 fin, 2 seam, 3 needles, 4 eye, 5 egg, 6 silver, 7 its lure. 8 (the nest): wet rope. full_: what is in the egg
vec3 eel_skin(vec3 p, vec3 looks, vec4 told_, float fine, float speck, float broad, float ridge, float groove, float open_, float edge_on, vec4 life_, vec2 runs_, vec3 silver, vec3 skin, vec3 skin_low, vec3 blue, vec3 amber, vec3 pale, vec3 light, float lit_, float full_, float gone_, float tank_, out vec3 glows, out float bare, out float dull) {
	int what = int(told_.w / 0.006 + 0.5);
	float aims = floor(runs_.y) / 100.0;
	float run = eel_run(p.y, life_);
	glows = vec3(0.0);
	bare = 0.0;
	if (what == 0) {                                            // no scales: slime over black, spots that are only there when it turns
		float spots = smoothstep(0.52, 0.72, broad);
		vec3 c = mix(skin_low, skin, 0.25 + 0.45 * spots + 0.25 * ridge) * (0.35 + 0.65 * open_);
		vec3 oil = mix(vec3(0.02, 0.16, 0.30), vec3(0.16, 0.05, 0.34), 0.5 + 0.5 * sin(edge_on * 9.0 + broad * 5.0));
		c += oil * pow(edge_on, 2.2) * 0.55 * open_;
		dull = 0.13 + 0.16 * smoothstep(0.35, 0.75, speck) * (1.0 - spots * 0.5);
		glows = blue * pow(spots, 3.0) * smoothstep(0.62, 0.80, speck) * (0.10 + 0.8 * run + 0.6 * aims) * 0.30;      // tiny lights in its skin
		glows += blue * groove * (0.05 + 0.5 * run + 0.5 * lit_);
		return c;
	}
	if (what == 1) {                                            // thin skin: one sees through it where nothing is behind it
		dull = 0.22;
		vec3 c = mix(skin_low, blue * 0.22, ridge * 0.5 + 0.2);
		glows = blue * (0.035 + 0.22 * run + 0.4 * lit_) * (1.0 - 0.6 * aims) * (0.35 + 0.65 * pow(1.0 - edge_on, 0.7)) * (0.55 + 0.9 * ridge);
		return c;
	}
	if (what == 2) {
		dull = 0.15;
		glows = mix(blue, light, clamp(run * 0.8, 0.0, 0.9)) * (0.30 + 2.2 * run + 1.1 * aims + 1.4 * lit_) * (0.7 + 0.6 * fine) * (tank_ > 0.5 ? 1.0 - gone_ : 1.0);
		return vec3(0.01, 0.03, 0.06);
	}
	if (what == 3) {                                            // needles: clear at the point
		dull = 0.06;
		glows = pale * pow(edge_on, 2.0) * 0.10 + blue * (0.03 + 0.35 * aims + 1.2 * life_.w) * (0.3 + 0.7 * edge_on);
		return pale * (0.30 + 0.45 * open_);
	}
	if (what == 4) {
		vec3 q = p - vec3(EEL_EYE.x * sign(p.x), EEL_EYE.yz);
		vec2 d = q.yz + looks.yz * 0.0016;
		float r = length(d) / 0.0074;
		float slit = length(d * vec2(mix(2.3, 4.5, aims), 1.0)) / 0.0058;
		dull = 0.03;
		float rays = 0.75 + 0.35 * sin(atan(d.y, d.x) * 26.0 + r * 5.0);
		vec3 iris = mix(light, blue, smoothstep(0.35, 1.0, r)) * rays * smoothstep(1.25, 0.9, r);
		glows = iris * smoothstep(0.92, 1.06, slit) * (0.45 + 0.25 * life_.y + 1.1 * aims + 1.5 * life_.w);
		return vec3(0.004, 0.006, 0.010);
	}
	if (what == 5 && tank_ > 0.5) {                             // floats of blown glass
		dull = 0.05;
		glows = amber * (0.05 + 0.55 * pow(1.0 - edge_on, 0.6) * (0.4 + 0.6 * smoothstep(-0.2, 0.6, looks.z)) * (0.5 + 0.5 * life_.y)) * (1.0 - 0.8 * gone_);
		return amber * 0.06;
	}
	if (what == 5) {                                            // horn as thin as paper, light in it, and somebody curled up who isn't born yet
		dull = 0.16 + 0.12 * speck;
		vec3 q = p + looks * 0.011;
		float level = smoothstep(-0.012, 0.012, mix(-0.140, 0.012, full_) - q.z);
		vec2 d = vec2(q.y - mix(0.086, 0.106, smoothstep(-0.02, -0.12, q.z)), q.z + 0.074 + 0.003 * sin(life_.x * 0.8)) / 0.021;
		float r = length(d);
		float a = atan(d.y, d.x) + 0.25 * sin(life_.x * 1.1);
		float coil = abs(fract(a / 6.28318 + r * 1.15) - 0.5) * 2.0;
		float there = smoothstep(0.62, 0.40, coil) * smoothstep(1.35, 1.10, r) * smoothstep(0.12, 0.22, r);
		float heart = exp(-dot(d - vec2(0.55, 0.30), d - vec2(0.55, 0.30)) * 26.0) * life_.y;
		float thin = pow(1.0 - edge_on, 1.6);
		float deep_ = exp(-dot(d, d) * 0.32);                   // the light sits in its middle
		vec3 in_ = mix(amber * vec3(0.55, 0.22, 0.12), amber * 1.15, deep_ * thin) * (0.06 + 0.70 * level * (0.65 + 0.35 * life_.y)) * (0.25 + 0.85 * thin) * (0.72 + 0.56 * fine);
		in_ *= 1.0 - 0.88 * there;
		in_ += vec3(1.0, 0.10, 0.03) * heart * 1.3 * level;
		glows = in_ * (0.45 + 0.55 * open_) * (1.0 - 0.75 * ridge) * (0.55 + 0.45 * smoothstep(0.3, 0.7, broad)) + blue * lit_ * 0.2;
		return amber * 0.10 * (0.4 + 0.6 * open_) + vec3(0.05, 0.02, 0.0) * ridge;
	}
	if (what == 6) {
		bare = 1.0;
		dull = 0.22 + 0.14 * speck;
		return silver * smoothstep(0.0, 0.5, open_);
	}
	if (what == 7 && tank_ > 0.5) {                             // what lies in the net: soft, clear, and light goes round in it
		dull = 0.09;
		float slow = 0.5 + 0.25 * sin(p.x * 41.0 + 2.0 * sin(p.y * 37.0 + life_.x * 0.5) - life_.x * 0.9) + 0.25 * sin(p.z * 46.0 + 2.0 * sin(p.x * 29.0 - life_.x * 0.4));
		float deep_ = pow(1.0 - edge_on, 1.4);                  // thick in the middle, clear at its edge
		float vein = pow(1.0 - abs(sin(p.x * 52.0 + 2.6 * sin(p.y * 48.0) + 1.7 * sin(p.z * 61.0))), 9.0);
		glows = blue * (0.03 + 0.34 * slow * slow * deep_ * (0.55 + 0.45 * life_.y)) + light * (vein * 0.22 * slow + 0.55 * pow(slow, 7.0) * deep_ + 0.25 * life_.w * deep_);
		glows *= (0.30 + 0.70 * open_) * (1.0 - gone_);
		return vec3(0.004, 0.014, 0.026);
	}
	if (what == 7) {
		float bulb = tank_ > 0.5 ? 1.0 : smoothstep(-0.080, -0.084, p.z);
		dull = 0.08;
		glows = mix(blue, light, 0.6) * (0.06 + bulb * (0.9 + 0.7 * sin(life_.x * 1.9) * sin(life_.x * 0.7) + 1.2 * aims)) * (0.4 + 0.6 * pow(1.0 - edge_on, 0.6)) * (1.0 - gone_);
		return vec3(0.02, 0.05, 0.08);
	}
	// rope of an old net: hemp, green from the sea, wet
	dull = 0.30 + 0.35 * speck;
	float twist = 0.75 + 0.35 * fine;
	vec3 c = mix(vec3(0.035, 0.050, 0.036), vec3(0.26, 0.25, 0.17), smoothstep(0.15, 0.85, open_) * (0.6 + 0.4 * ridge)) * twist;
	glows = blue * (1.0 - open_) * 0.05 * (0.6 + 0.4 * sin(life_.x * 1.1 + p.x * 20.0)) * (1.0 - gone_);      // from below something shines through
	return c;
}
