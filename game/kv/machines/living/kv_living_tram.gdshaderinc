// Last Tram's skin (K-52): cream and red paint on riveted plates, brass, oiled iron, folded leather, windows with light in them, a lamp.
// Places are (right, to the muzzle, up).
const vec2 TRAM_WHEEL_A = vec2(0.2830, -0.0190);
const vec2 TRAM_WHEEL_B = vec2(0.3930, -0.0190);
const vec2 TRAM_LAMP = vec2(0.4480, 0.0110);
const vec2 TRAM_NEST_LAMP = vec2(-0.0950, 0.0360);
const vec2 TRAM_BELL = vec2(-0.1100, -0.0640);

vec2 tram_turned(vec2 v, float a) {
	return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

// runs_.x: how far its wheels have turned, rad. runs_.y: whole hundredths how much you aim, behind the dot how far its doors are open.
void tram_moves(inout vec3 v, inout vec3 n, inout vec3 t, inout vec3 b, float way, float much, vec4 life_, vec2 runs_, float lives, float tank_) {
	if (tank_ > 0.5 || way < 0.5) {
		return;
	}
	float side = v.x < 0.0 ? -1.0 : 1.0;
	float doors = fract(runs_.y) / 0.9;
	vec2 at;
	float a;
	if (way > 3.5) {                                            // the bell swings, and jumps with a shot
		at = TRAM_BELL;
		a = 0.10 * sin(life_.x * 2.1) * lives + 0.35 * life_.w * sin(life_.w * 16.0);
	} else if (way > 2.5) {                                     // the folds between the cars breathe
		float k = much * (1.0 - much) * 4.0;
		v.y += 0.0016 * sin(much * 21.0 - life_.x * 1.6) * k * lives - 0.0035 * life_.w * k;
		v.x *= 1.0 + 0.030 * sin(life_.x * 1.6 + much * 9.0) * k * lives;
		return;
	} else if (way > 1.5) {                                     // two leaves fold away to their own side
		float o = much < 0.5 ? -1.0 : 1.0;
		float edge = o < 0.0 ? 0.0000 : 0.0400;                 // where its hinge is
		float w = 1.45 * doors * o * side;
		vec2 q = tram_turned(vec2(v.x - side * 0.0246, v.y - edge), w);
		v.xy = vec2(q.x + side * 0.0246, q.y + edge);
		n.xy = tram_turned(n.xy, w);
		t.xy = tram_turned(t.xy, w);
		b.xy = tram_turned(b.xy, w);
		return;
	} else {                                                    // wheels
		at = much < 0.5 ? TRAM_WHEEL_A : TRAM_WHEEL_B;
		a = -runs_.x;
	}
	v.yz = tram_turned(v.yz - at, a) + at;
	n.yz = tram_turned(n.yz, a);
	t.yz = tram_turned(t.yz, a);
	b.yz = tram_turned(b.yz, a);
}

// What one sees through a window: a small lit room with benches, lamps under its roof and windows on its other side. d: which way one looks.
vec3 tram_room(vec3 p, vec3 d, float tank_, float run) {
	vec3 lo = tank_ > 0.5 ? vec3(-0.100, -0.060, 0.022) : vec3(-0.0265, 0.238, 0.0125);
	vec3 hi = tank_ > 0.5 ? vec3(0.100, 0.070, 0.072) : vec3(0.0265, 0.436, 0.0450);
	vec3 size = tank_ > 0.5 ? vec3(0.040, 0.043, 0.050) : vec3(0.0265, 0.0345, 0.0325);
	p = clamp(p, lo, hi);
	vec3 way = max((mix(lo, hi, step(0.0, d)) - p) / (sign(d) * max(abs(d), vec3(0.0001))), vec3(0.0));
	float far_ = min(way.x, min(way.y, way.z));
	vec3 q = p + d * far_;
	vec3 u = (q - lo) / size;
	vec3 wood = vec3(0.34, 0.15, 0.055);
	vec3 c;
	float bulb;
	vec2 b;
	if (far_ == way.z) {                                        // its roof with a row of lamps, or its floor
		if (d.z > 0.0) {
			b = vec2((q.x) / size.x, abs(fract(u.y) - 0.5)) * vec2(1.0, size.y / size.x);
			bulb = exp(-dot(b, b) * 40.0);
			c = vec3(0.80, 0.62, 0.38) * (0.45 + 0.9 * exp(-dot(b, b) * 4.0)) + vec3(5.0, 4.0, 2.6) * bulb;
		} else {
			c = wood * 0.55 * (0.7 + 0.3 * step(0.12, fract(u.x * 6.0)));
		}
	} else {                                                    // the wall over there: benches, windows on the night, a strap
		float along = far_ == way.x ? fract(u.y) : fract(u.x);
		float win = smoothstep(0.12, 0.16, along) * smoothstep(0.88, 0.84, along) * smoothstep(0.34, 0.38, u.z) * smoothstep(0.86, 0.82, u.z);
		c = mix(wood * (0.8 + 0.5 * u.z), vec3(0.016, 0.026, 0.055), win);
		float bench = smoothstep(0.32, 0.29, u.z) * step(0.1, abs(along - 0.5) * 2.0);
		c = mix(c, vec3(0.20, 0.035, 0.03) * (0.6 + 1.4 * u.z), bench);
		c *= 0.55 + 0.9 * smoothstep(0.1, 0.95, u.z);
	}
	return c * exp(-far_ * (tank_ > 0.5 ? 3.0 : 12.0)) * (0.75 + 0.5 * run);
}

// told_.w says of what: 0 cream, 1 red, 2 brass, 3 iron, 4 windows, 5 leather, 6 the lamp, 7 somebody in it. full_: what is in it. gone_: the nest is empty
vec3 tram_skin(vec3 p, vec3 looks, vec4 told_, float fine, float speck, float ridge, float groove, float open_, float edge_on, vec4 life_, vec2 runs_, vec3 brass, vec3 low, vec3 red, vec3 red_low, vec3 leather, vec3 cream, vec3 light, float lit_, float full_, float gone_, float tank_, out vec3 glows, out float bare, out float dull) {
	int what = int(told_.w / 0.007 + 0.5);
	float aims = floor(runs_.y) / 100.0;
	float on_ = (0.10 + 0.90 * full_) * (1.0 - gone_) * (0.86 + 0.14 * life_.y);
	// its lamp shines on what stands round it
	vec3 to_lamp = p - (tank_ > 0.5 ? vec3(0.0, TRAM_NEST_LAMP) : vec3(0.0, TRAM_LAMP));
	float near_ = 0.00016 / (dot(to_lamp, to_lamp) + 0.00022) * on_ * open_;
	glows = vec3(0.0);
	bare = 0.0;
	if (what == 0 || what == 1) {                               // paint, many coats of it: thin on the edges, dark in the seams, and it has seen rain
		vec3 c = what == 0 ? cream : red;
		float shade = smoothstep(0.05, 0.75, open_);
		c = mix(what == 0 ? cream * vec3(0.30, 0.20, 0.12) : red_low, c, shade * (1.0 - 0.75 * groove));
		c *= 0.93 + 0.14 * fine;
		float drips = smoothstep(0.62, 0.90, fine) * smoothstep(0.75, 0.25, open_);
		c = mix(c, vec3(0.16, 0.08, 0.04), drips * 0.35);
		float worn = smoothstep(0.74, 1.05, ridge + (speck - 0.5) * 0.7);
		bare = worn * 0.6;
		c = mix(c, vec3(0.42, 0.38, 0.33), worn * 0.7);
		dull = 0.16 + 0.16 * speck * (1.0 - shade) + 0.30 * worn;
		glows = c * light * near_ * 1.3 + c * lit_ * 0.25 * light;
		return c;
	}
	if (what == 2) {
		bare = 1.0;
		float shade = smoothstep(0.06, 0.65, open_) * (1.0 - 0.9 * groove);
		dull = mix(0.45, 0.17, shade) + 0.08 * (fine - 0.5);
		vec3 c = mix(low, brass, shade);
		glows = c * light * near_ * 2.0 + brass * light * lit_ * 0.35 * open_;
		return mix(c, min(brass * 1.15, vec3(1.0)), ridge * 0.6) * (0.92 + 0.16 * fine);
	}
	if (what == 3) {
		bare = 0.55;
		dull = 0.34 + 0.22 * speck;
		return mix(vec3(0.008, 0.009, 0.012), vec3(0.060, 0.064, 0.078), smoothstep(0.1, 0.8, open_)) + vec3(0.14) * ridge * ridge;
	}
	if (what == 4) {                                            // behind the windows it is warm. Light runs from the last to the first with your heart
		dull = 0.06;
		float run = pow(0.5 + 0.5 * sin(p.y * 17.0 - life_.x * 3.4), 3.0);
		float much = (0.70 + 0.50 * run * life_.y + 0.9 * aims + 2.0 * life_.w + 0.9 * lit_) * mix(on_, 1.0, 0.30 * (1.0 - gone_));
		glows = tram_room(p, looks, tank_, run) * light * much * 2.4 * (0.40 + 0.60 * open_) * (0.85 + 0.3 * fine);
		return vec3(0.012);
	}
	if (what == 5) {                                            // oxblood leather: matt, light on its folds
		dull = 0.52 + 0.16 * speck;
		vec3 c = mix(leather * 0.06, leather * 0.8, smoothstep(0.30, 0.95, open_)) * (0.8 + 0.4 * speck);
		return mix(c, leather * 1.4 + vec3(0.015), ridge * 0.25);
	}
	if (what == 7) {                                            // two of them are still on their way home: dark against the light
		dull = 0.9;
		return vec3(0.010, 0.008, 0.009);
	}
	// the lamp: cut glass, a hot wire in the middle
	dull = 0.05;
	vec2 q = tank_ > 0.5 ? vec2(p.x, p.z - TRAM_NEST_LAMP.y) * 0.80 : vec2(p.x, p.z - TRAM_LAMP.y);
	float r = length(q) / 0.0112;
	float cut_ = 0.80 + 0.20 * cos(q.x * 4200.0);
	float hot = exp(-r * r * 9.0);
	float much = on_ * (0.9 + 0.5 * life_.y + 1.4 * aims) + 2.5 * life_.w + 0.6 * lit_;
	glows = light * (0.55 * cut_ * smoothstep(1.1, 0.6, r) + 3.2 * hot) * much;
	return vec3(0.35, 0.36, 0.38);
}
