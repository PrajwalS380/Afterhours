// 3:17's skin (K-52): a watch laid open. Gilded brass with lines of blue enamel cut into it, silver, rubies with light in them, an ivory dial.
// Places are (right, to the muzzle, up). The wheels: to the muzzle, up; how large; how many teeth.
const vec4 WHEEL_A = vec4(0.0790, 0.0000, 0.0310, 30.0);
const vec4 WHEEL_B = vec4(0.1215, 0.0060, 0.0190, 18.0);
const vec4 WHEEL_C = vec4(0.1480, 0.0140, 0.0115, 12.0);
const vec4 WHEEL_D = vec4(-0.0105, 0.0245, 0.0125, 14.0);
const vec3 CASE_HINGE = vec3(0.0212, 0.0500, 0.0300);
const vec2 NEST_DIAL = vec2(-0.0830, 0.0);                      // right, back
const vec2 SPRING = vec2(-0.0705, -0.0925);

vec2 clock_turned(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

// runs_.x: how far the great wheel has turned, rad. runs_.y: whole hundredths how much you aim, behind the dot how far the case is open.
void clock_moves(inout vec3 v, inout vec3 n, inout vec3 t, inout vec3 b, float way, float much, vec4 life_, vec2 runs_, float lives, float tank_) {
	if (tank_ > 0.5) {                                          // the clock lying on its back: runs_.x says how far its hands have still to run back
		if (way > 1.5) {
			float w = (much > 0.5 ? -0.209 + runs_.x : -0.148 + runs_.x / 12.0);
			v.xy = clock_turned(v.xy - NEST_DIAL, w) + NEST_DIAL;
			n.xy = clock_turned(n.xy, w);
			t.xy = clock_turned(t.xy, w);
			b.xy = clock_turned(b.xy, w);
		}
		return;
	}
	float open_ = fract(runs_.y) / 0.9;
	float side = v.x < 0.0 ? -1.0 : 1.0;
	float a = 0.0;
	vec2 at = vec2(0.0);
	if (way > 3.5) {                                            // the chain and its key swing
		v.z += much * much * 0.006 * sin(life_.x * 2.3 - much * 2.0) * lives + much * 0.010 * life_.w;
		v.x += much * much * 0.007 * sin(life_.x * 1.7 - much * 2.5) * lives;
		return;
	} else if (way > 2.5) {                                     // the left lid of the case opens forward, like a watch
		if (side < 0.0) {
			float w = 2.05 * open_;
			vec2 q = vec2(v.x + CASE_HINGE.x, v.y - CASE_HINGE.y);
			q = clock_turned(q, -w);
			v.xy = q + vec2(-CASE_HINGE.x, CASE_HINGE.y);
			n.xy = clock_turned(n.xy, -w);
			t.xy = clock_turned(t.xy, -w);
			b.xy = clock_turned(b.xy, -w);
		}
		return;
	} else if (way > 1.5) {                                     // hands: they run back
		at = WHEEL_A.xy;
		a = much > 0.5 ? runs_.x * 2.0 : runs_.x / 6.0;
		if (side < 0.0) {                                       // the other side is a mirror, but there too it is 3:17 and runs back
			a = (much > 0.5 ? 3.5605 : 3.4383) - a;
		}
	} else if (way > 0.5) {
		int which = int(much * 8.0 + 0.5);
		if (which == 1) {
			at = WHEEL_A.xy;
			a = runs_.x;
		} else if (which == 2) {
			at = WHEEL_B.xy;
			a = -runs_.x * WHEEL_A.w / WHEEL_B.w;
		} else if (which == 3) {
			at = WHEEL_C.xy;
			a = runs_.x * WHEEL_A.w / WHEEL_C.w;
		} else {                                                // the balance: there and back
			at = WHEEL_D.xy;
			a = 2.2 * sin(life_.x * 9.0) * lives;
		}
	} else {
		return;
	}
	v.yz = clock_turned(v.yz - at, a) + at;
	n.yz = clock_turned(n.yz, a);
	t.yz = clock_turned(t.yz, a);
	b.yz = clock_turned(b.yz, a);
}

// told_.w says of what: 0 gold, 1 silver, 2 ruby, 3 blue enamel, 4 ivory, 5 blued steel
vec3 clock_skin(vec3 p, vec4 told_, float fine, float speck, float ridge, float groove, float open_, float metres, float edge_on, vec4 life_, vec2 runs_, vec3 gold, vec3 low, vec3 blue, vec3 blue_low, vec3 ruby, vec3 ivory, vec3 light, float lit_, float tank_, out vec3 glows, out float bare, out float dull) {
	int what = int(told_.w * 100.0 + 0.5);
	float aims = floor(runs_.y) / 100.0;
	float e = 0.00012 + metres * 0.00030;
	glows = vec3(0.0);
	bare = 0.0;
	if (what == 0) {
		bare = 1.0;
		float dark = (1.0 - groove * 0.95) * smoothstep(0.08, 0.65, open_);
		vec3 c = mix(low, gold, dark);
		c = mix(c, min(gold * 1.15, vec3(1.0)), ridge * 0.6);
		// brushed along, polished on its edges
		dull = mix(0.46, 0.19, dark) + 0.07 * (fine - 0.5) - 0.04 * ridge;
		c *= 0.94 + 0.12 * fine;
		return c;
	}
	if (what == 1) {
		bare = 1.0;
		dull = 0.22 + 0.08 * fine;
		return mix(vec3(0.05, 0.06, 0.09), vec3(0.86, 0.90, 0.97), (1.0 - groove * 0.8) * smoothstep(0.05, 0.6, open_));
	}
	if (what == 2) {                                            // ruby, cut: dark, and in the middle its light, which runs from the hand to the muzzle with your heart
		dull = 0.04;
		float run = pow(0.5 + 0.5 * sin(p.y * 26.0 - life_.x * 4.2), 4.0);
		float deep_ = pow(1.0 - edge_on, 3.0);
		float beat = 0.05 + 0.40 * life_.y * (0.3 + 0.7 * run) + 1.2 * aims * (0.4 + 0.6 * run) + 3.0 * life_.w + 1.0 * lit_;
		glows = ruby * (0.06 + deep_) * beat + light * pow(deep_, 5.0) * beat * 0.30;
		return ruby * mix(0.55, 0.10, edge_on) * (0.3 + 0.7 * open_);
	}
	if (what == 3) {                                            // enamel over rays cut into silver: it moves as you turn it
		dull = 0.07;
		vec2 q = mix(p.yz - SPRING, p.xy - NEST_DIAL, tank_);                  // rays from one point, each a row of small waves
		float a = atan(q.y, q.x) * 13.0;
		float r = length(q) * 620.0;
		float near_ = smoothstep(0.75, 0.30, metres);
		float rays = sin(a * 6.28318 + 1.5 * sin(r)) * near_;
		float thin = clamp(0.42 + 0.30 * rays + 0.3 * (speck - 0.5) - 0.45 * edge_on, 0.0, 1.0);
		vec3 c = mix(blue_low, blue, thin) * (0.25 + 0.75 * open_);
		c += blue * blue * pow(1.0 - edge_on, 4.0) * (0.30 + 0.45 * rays) * open_;
		glows = blue * (0.02 + 0.05 * life_.y) * (0.5 + 0.5 * rays) * open_;
		return c;
	}
	if (what == 4) {
		dull = 0.26;
		vec3 c = ivory * (0.90 + 0.14 * (fine - 0.5)) * (0.35 + 0.65 * open_);
		vec2 q = mix(p.yz - WHEEL_A.xy, (p.xy - NEST_DIAL) * 0.465, tank_);
		float r = length(q);
		float turn = atan(q.y, q.x) / 6.28318 * 60.0;
		float stroke = abs(fract(turn + 0.5) - 0.5) / 60.0 * 6.28318 * r;
		float five = step(abs(fract(turn / 5.0 + 0.5) - 0.5), 0.1);
		float ink = smoothstep(0.00016 + e, 0.00016, stroke) * step(0.0222, r) * step(r, 0.0242) * (1.0 - five);
		ink = max(ink, smoothstep(0.00012 + e, 0.00012, min(abs(r - 0.0222), abs(r - 0.0170))));
		c = mix(c, blue_low, ink * 0.9);
		glows = ivory * light * (0.015 + 0.06 * life_.y + 0.35 * aims) * open_;
		return c;
	}
	bare = 0.75;                                                // steel, blued over a flame: purple to sky
	dull = 0.16;
	glows = blue * (0.10 + 0.5 * aims);
	return mix(blue, vec3(0.30, 0.10, 0.75), 0.5 + 0.5 * sin(edge_on * 3.0 + p.y * 160.0)) * (0.5 + 0.5 * open_);
}
