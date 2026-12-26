// Atlas Moth's skin (K-52): powder on bronze wings, panes of amber, fur, silk. Places are (right, to the muzzle, up).
const vec2 MOTH_ROOT = vec2(0.0205, 0.1320);                    // where the upper wings turn: right, to the muzzle
const vec2 MOTH_ROOT2 = vec2(0.0130, -0.1560);
const vec2 MOTH_CURL = vec2(0.6350, 0.0030);                    // its rolled tongue

vec2 moth_turned(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

// runs_.y: whole hundredths how much you aim
void moth_moves(inout vec3 v, inout vec3 n, inout vec3 t, inout vec3 b, float way, float much, vec4 life_, vec2 runs_, float lives, float tank_) {
	if (tank_ > 0.5 || way < 0.5) {
		return;
	}
	float aims = floor(runs_.y) / 100.0;
	float side = v.x < 0.0 ? -1.0 : 1.0;
	if (way > 4.5) {                                            // it breathes, ring after ring
		v += n * 0.0010 * much * (0.5 + 0.5 * sin(life_.x * 1.6 - much * 7.0)) * lives;
	} else if (way > 3.5) {                                     // its tongue: springs open with the shot
		v.yz = MOTH_CURL + (v.yz - MOTH_CURL) * (1.0 + 0.05 * sin(life_.x * 1.2) * lives + 0.22 * life_.w * much);
	} else if (way > 2.5) {                                     // feelers feel
		v.x += side * much * much * 0.0050 * sin(life_.x * 1.7 + side * 0.9 + much * 2.0) * lives;
		v.z -= much * much * 0.0040 * max(sin(life_.x * 1.1 + side), 0.0) * lives;
	} else {                                                    // wings: shiver, open when you hold your breath, beat once with the shot
		bool upper = way < 1.5;
		vec2 root = upper ? MOTH_ROOT : MOTH_ROOT2;
		float shiver = (0.006 * sin(life_.x * 31.0) * smoothstep(0.55, 0.95, sin(life_.x * 0.7)) + 0.014 * (0.5 + 0.5 * sin(life_.x * 1.3))) * lives * (1.0 - aims);
		float a = (shiver + (upper ? 0.27 : 0.20) * aims + 0.10 * life_.w * (1.0 - 0.5 * aims)) * smoothstep(0.0, 0.42, much);
		a *= side;
		v.xy = moth_turned(v.xy - root * vec2(side, 1.0), a) + root * vec2(side, 1.0);
		n.xy = moth_turned(n.xy, a);
		t.xy = moth_turned(t.xy, a);
		b.xy = moth_turned(b.xy, a);
		v.z -= (upper ? 0.040 : 0.016) * aims * much * much;    // and down, out of your sight
	}
}

float moth_line(float x, float at, float wide, float soft) {
	return smoothstep(wide + soft, wide, abs(x - at));
}

// told_.w says of what: 0 wing, 1 fur, 2 amber, 3 bronze, 4 eye, 5 silk, 6 gold, 7 its rings
vec3 moth_skin(vec3 p, vec3 looks, vec4 told_, float fine, float speck, float broad, float ridge, float groove, float open_, float edge_on, vec4 life_, vec2 runs_, vec3 bronze, vec3 bronze_low, vec3 rust, vec3 rust_low, vec3 rose, vec3 amber, vec3 pale, vec3 light, float lit_, float full_, float gone_, float tank_, out vec3 glows, out float bare, out float dull) {
	int what = int(told_.w / 0.006 + 0.5);
	float aims = floor(runs_.y) / 100.0;
	float run = life_.w * exp(-abs(told_.y - 1.1 + life_.w) * 5.0) * 3.0;      // with a shot light runs out through its veins
	glows = vec3(0.0);
	bare = 0.0;
	if (what == 0) {                                            // powder: every grain a small mirror, drawn in bands
		bool upper = told_.z < 1.5;
		float k = told_.y;
		vec2 q = p.yz;
		float wave = 0.010 * sin(q.y * 190.0 + 1.6 * sin(q.x * 70.0)) + 0.012 * sin(q.x * 40.0 + q.y * 55.0);
		float u = k + wave * (upper ? 1.0 : 1.6);
		float border = upper ? 0.855 : 0.84;
		vec3 c = mix(rust_low, rust, smoothstep(0.10, 0.46, u) * (0.65 + 0.35 * broad));
		c = mix(c, rust_low * 0.7, moth_line(u, 0.42, 0.010, 0.012));
		c = mix(c, pale * 0.80, moth_line(u, 0.445, 0.007, 0.006) * 0.9);
		c = mix(c, mix(rust, bronze, 0.45), smoothstep(0.46, 0.60, u) * (1.0 - smoothstep(0.70, 0.76, u)) * 0.8);
		c = mix(c, rust_low * 0.5, moth_line(u, 0.752, 0.012, 0.008));
		c = mix(c, pale * 0.85, moth_line(u, 0.772, 0.008, 0.005));
		c = mix(c, rose, smoothstep(0.778, 0.800, u) * (1.0 - smoothstep(0.81, border, u)) * 0.85);
		float zig = abs(fract(q.y * (upper ? 62.0 : 44.0) + q.x * 21.0) - 0.5) * 0.050;
		c = mix(c, amber * 0.62, smoothstep(border, border + 0.02, u));
		c = mix(c, rust_low * 0.4, moth_line(u + zig, border + 0.055, 0.006, 0.005) * step(border, u));
		if (upper) {                                            // the tip looks like a head, to frighten birds
			float d = length((q - vec2(-0.3720, -0.0300)) * vec2(1.0, 0.8));
			c = mix(c, rose * 1.1, smoothstep(0.018, 0.010, d) * 0.7);
			c = mix(c, rust_low * 0.2, smoothstep(0.0062, 0.0050, d));
			c = mix(c, pale, smoothstep(0.0022, 0.0014, length(q - vec2(-0.3705, -0.0275))));
		}
		c *= (0.45 + 0.50 * fine + 0.35 * speck) * (0.40 + 0.60 * open_) * (1.0 + 0.35 * ridge);
		float grain_ = smoothstep(0.62, 0.80, speck);
		bare = 0.35 + 0.35 * grain_;
		dull = mix(0.50, 0.24, grain_);
		vec3 sheen = mix(vec3(0.95, 0.42, 0.20), vec3(0.42, 0.30, 0.95), 0.5 + 0.5 * sin(edge_on * 7.0 + u * 9.0));
		glows = sheen * pow(edge_on, 2.0) * 0.16 * open_ + amber * (0.10 * aims + 0.5 * lit_ + run * 0.4) * (0.2 + ridge) * 0.5;
		return c;
	}
	if (what == 1 && tank_ > 0.5) {                             // the twig: bark
		dull = 0.8;
		return mix(vec3(0.030, 0.022, 0.018), vec3(0.17, 0.12, 0.085), fine * (0.4 + 0.6 * open_) + 0.3 * ridge);
	}
	if (what == 1) {                                            // fur: light at its points
		dull = 0.78;
		vec3 c = mix(rust_low * 0.6, mix(pale, rust, 0.20 + 0.35 * smoothstep(0.62, 0.35, broad)), smoothstep(0.15, 0.85, open_ * (0.55 + 0.6 * ridge + 0.25 * fine)));
		c = mix(c, rust * 0.8, moth_line(p.y, 0.300, 0.012, 0.014) * 0.8);            // a collar
		glows = pale * pow(edge_on, 3.0) * 0.10 * open_ + light * lit_ * 0.10 * ridge;
		return c;
	}
	if (what == 2) {                                            // amber: cut thin, light in it, small things that were caught
		dull = 0.06;
		vec2 q = p.yz + looks.yz * 0.010;                       // clouds deeper in it than its skin
		float inner = 0.5 + 0.25 * sin(q.x * 150.0 + 2.2 * sin(q.y * 110.0)) + 0.25 * sin(q.y * 190.0 + 2.0 * sin(q.x * 90.0));
		float caught = smoothstep(0.70, 0.78, speck) * 0.6;
		float thin = pow(1.0 - edge_on, 0.6);
		glows = mix(amber, light, 0.25 * life_.y + 0.4 * aims) * (0.16 + 0.24 * life_.y + 0.95 * aims + 1.1 * run + 0.8 * lit_) * (0.25 + 1.1 * smoothstep(0.30, 0.70, inner)) * thin * (1.0 - caught);
		return amber * (0.10 + 0.16 * inner);
	}
	if (what == 3) {
		bare = 1.0;
		dull = 0.26 + 0.18 * speck;
		glows = light * (run + 0.5 * lit_) * 0.35;
		return mix(bronze_low, bronze, smoothstep(0.1, 0.7, open_) * (0.6 + 0.6 * ridge));
	}
	if (what == 4) {                                            // an eye of a thousand eyes
		vec2 h = vec2(p.y, p.z + p.x * 0.4) * 900.0;
		vec2 cell = vec2(h.x + h.y * 0.577, h.y * 1.155);
		vec2 f = fract(cell) - 0.5;
		dull = 0.05 + 0.10 * smoothstep(0.35, 0.5, max(abs(f.x), abs(f.y)));
		float deep_ = pow(1.0 - edge_on, 3.0);
		glows = mix(amber, light, deep_) * (0.35 * deep_ + (0.35 * aims + 1.2 * life_.w + 0.05 * life_.y) * pow(1.0 - edge_on, 1.5)) * (1.0 - 0.6 * smoothstep(0.35, 0.5, max(abs(f.x), abs(f.y))));
		return vec3(0.012, 0.007, 0.010);
	}
	if (what == 5) {                                            // silk: threads over threads, somebody's light behind them
		dull = 0.42;
		float weave = fine * 0.6 + speck * 0.4;
		vec3 c = pale * (0.18 + 0.34 * open_ + 0.30 * weave) * mix(vec3(1.0, 0.84, 0.62), vec3(1.0), open_);
		if (tank_ > 0.5) {
			vec2 h = vec2(p.x / 0.112, (p.y + 0.008) / 0.056);      // how far in its middle: inside it is a room with walls of thread
			float in_ = smoothstep(0.62, 0.30, open_);
			float web = pow(1.0 - abs(sin(p.x * 210.0 + 3.0 * sin(p.y * 90.0) + p.z * 130.0)), 6.0) + pow(1.0 - abs(sin(p.x * 130.0 - p.y * 240.0 + 2.0 * sin(p.x * 60.0))), 7.0);
			glows = mix(amber * 0.6, light, 0.25 * web) * in_ * (0.05 + 0.24 * exp(-dot(h, h) * 2.2) * (0.6 + 0.4 * life_.y) + 0.10 * web) * (1.0 - gone_) + light * life_.w * in_ * 0.25;
			glows += amber * groove * (1.0 - in_) * (0.05 + 0.10 * life_.y) * (1.0 - gone_);      // between the threads it shines through
			return pale * (0.09 + 0.54 * open_ * (0.45 + 0.75 * ridge + 0.30 * weave)) * (1.0 - 0.6 * gone_);
		}
		float level = smoothstep(-0.010, 0.010, mix(-0.112, 0.012, full_) - p.z);
		vec2 d = vec2(p.y - 0.080, p.z + 0.055) / vec2(0.024, 0.042);      // who sleeps in it
		float who_ = smoothstep(1.05, 0.75, length(d)) * (0.65 + 0.35 * smoothstep(0.2, 0.5, abs(fract(p.z * 95.0) - 0.5)));
		float thin = pow(1.0 - edge_on, 1.2);
		glows = mix(amber, light, 0.35 * level) * level * (0.36 + 0.20 * life_.y) * thin * (0.45 + 0.75 * weave) * (1.0 - 0.85 * who_) * (0.5 + 0.5 * open_);
		return c * 0.24 * (1.0 - 0.45 * who_ * level);
	}
	if (what == 6) {
		bare = 1.0;
		dull = 0.20 + 0.16 * speck;
		glows = light * (0.30 * run + 0.25 * lit_);
		return mix(bronze, vec3(1.0, 0.62, 0.22), 0.55) * smoothstep(0.0, 0.5, open_);
	}
	if (tank_ > 0.5) {                                          // the leaf it was rolled in
		dull = 0.45;
		return mix(vec3(0.030, 0.045, 0.012), vec3(0.20, 0.22, 0.06), 0.35 * broad + 0.5 * ridge + 0.2 * fine) * (0.4 + 0.6 * open_);
	}
	// its hind body: polished rings, short hair between them
	float ring = smoothstep(0.35, 0.75, open_);
	dull = mix(0.7, 0.25, ring);
	glows = amber * groove * step(0.01, told_.y + tank_) * (0.10 + 0.25 * life_.y + 0.9 * run + 0.8 * lit_ + 0.3 * aims) * 0.5;
	return mix(pale * 0.35, mix(rust_low, rust * 0.8, 0.4 + 0.4 * broad + 0.3 * ridge), ring);
}
