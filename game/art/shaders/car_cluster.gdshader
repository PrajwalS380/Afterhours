// D-1605: the lit things on a car's dashboard, one mesh and one draw: a speedometer and a rev counter whose needles
// move, the speed in figures between them, and the radio's display with the station and the clock.
// UV = metres from the middle of its panel; COLOR.r = which panel (0 instruments, 1 radio).
shader_type spatial;
render_mode cull_back;

instance uniform float kmh = 0.0;
instance uniform float revs = 0.0;       // 0..1
instance uniform float lit = 0.0;        // ignition on
uniform float clock = 147.0;             // 1:47

float bar(vec2 p, vec2 a, vec2 b, float w) {      // a line from a to b, w wide
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	float d = length(p - a - ab * t) - w * 0.5;
	return 1.0 - smoothstep(-fwidth(d) * 0.5, fwidth(d) * 0.5 + 0.00001, d);
}

// One seven-segment figure, 1 unit high, 0.56 wide, its middle at the origin.
float digit(vec2 p, int n) {
	int m[10] = int[10](119, 36, 93, 109, 46, 107, 123, 37, 127, 111);   // bits: top, up-left, up-right, middle, low-left, low-right, bottom
	int s = m[n];
	float w = 0.13;
	float x = 0.23;
	float r = 0.0;
	if ((s & 1) != 0) r = max(r, bar(p, vec2(-x + 0.1, 0.44), vec2(x - 0.1, 0.44), w));
	if ((s & 2) != 0) r = max(r, bar(p, vec2(-x, 0.36), vec2(-x, 0.08), w));
	if ((s & 4) != 0) r = max(r, bar(p, vec2(x, 0.36), vec2(x, 0.08), w));
	if ((s & 8) != 0) r = max(r, bar(p, vec2(-x + 0.1, 0.0), vec2(x - 0.1, 0.0), w));
	if ((s & 16) != 0) r = max(r, bar(p, vec2(-x, -0.08), vec2(-x, -0.36), w));
	if ((s & 32) != 0) r = max(r, bar(p, vec2(x, -0.08), vec2(x, -0.36), w));
	if ((s & 64) != 0) r = max(r, bar(p, vec2(-x + 0.1, -0.44), vec2(x - 0.1, -0.44), w));
	return r;
}

float number(vec2 p, float size, int v, int places, int least) {   // right-aligned at p's origin
	p /= size;
	float r = 0.0;
	for (int i = 0; i < places; i++) {
		if (v > 0 || i < least) {
			r = max(r, digit(p + vec2(0.36 + float(i) * 0.72, 0.0), v % 10));
		}
		v /= 10;
	}
	return r;
}

// A dial: x = ticks and figures' marks, y = needle, z = the red zone, w = inside the face
vec4 dial(vec2 p, float r, float value, float red_from) {
	float d = length(p);
	float a = atan(p.x, p.y);                      // 0 at the top, clockwise
	float start = -2.356;
	float t = (a - start) / 4.712;                 // 0..1 along the scale
	float aa = fwidth(d);
	float on_scale = step(0.0, t) * step(t, 1.0);
	float q = t * 12.0;
	float near = abs(fract(q + 0.5) - 0.5) / 12.0 * 4.712 * d;
	float major = 1.0 - step(0.5, mod(floor(q + 0.5), 2.0));
	float inner = mix(r * 0.84, r * 0.74, major);
	float tick = (1.0 - smoothstep(0.0006, 0.0006 + aa, near)) * step(inner, d) * step(d, r * 0.93) * on_scale;
	float zone = step(red_from, t) * on_scale * step(r * 0.88, d) * step(d, r * 0.94);
	float na = start + clamp(value, 0.0, 1.02) * 4.712;
	vec2 dir = vec2(sin(na), cos(na));
	float needle = bar(p, -dir * r * 0.16, dir * r * 0.8, 0.0017);
	float hub = 1.0 - smoothstep(r * 0.13 - aa, r * 0.13 + aa, d);
	return vec4(tick, max(needle * (1.0 - hub), 0.0), zone, step(d, r) * (1.0 - hub * 0.6));
}

void fragment() {
	vec2 p = UV;
	vec3 base = vec3(0.012, 0.012, 0.014);
	vec3 glow = vec3(0.0);
	if (COLOR.r < 0.5) {
		vec4 s = dial(p - vec2(-0.068, 0.0), 0.0405, kmh / 180.0, 2.0);
		vec4 v = dial(p - vec2(0.068, 0.0), 0.0405, revs, 0.82);
		float tick = max(s.x, v.x);
		float needle = max(s.y, v.y);
		float zone = max(s.z, v.z);
		vec3 white = vec3(0.86, 0.93, 1.0);
		base += tick * 0.5 * white + needle * vec3(0.75, 0.12, 0.03) + zone * vec3(0.35, 0.03, 0.02);
		glow += (tick * white * 0.9 + needle * vec3(1.6, 0.32, 0.08) + zone * vec3(0.6, 0.05, 0.03)) * lit;
		glow += vec3(0.01, 0.016, 0.03) * max(s.w, v.w) * lit;                    // the faces' own faint light
		float fig = number(p - vec2(0.0165, 0.012), 0.017, int(kmh + 0.5), 3, 1);
		float km = bar(p, vec2(-0.008, -0.004), vec2(0.008, -0.004), 0.0009);
		glow += (fig * 1.1 + km * 0.3) * white * lit;
		float lamps = 0.0;
		for (int i = 0; i < 4; i++) {
			lamps = max(lamps, (i == 1 ? 1.0 : 0.0) * (1.0 - smoothstep(0.0024, 0.0029, length(p - vec2(-0.012 + float(i) * 0.008, -0.02)))));
		}
		glow += lamps * vec3(0.15, 0.9, 0.25) * lit;                             // headlamps on: the green lamp
	} else {
		vec3 teal = vec3(0.3, 0.95, 0.85);
		float t = number(p - vec2(0.004, 0.0), 0.021, 983, 3, 3);
		t = max(t, 1.0 - smoothstep(0.0011, 0.0016, length(p - vec2(-0.0115, -0.0095))));
		t = max(t, number(p - vec2(0.058, 0.0035), 0.011, int(clock), 3, 3));
		t = max(t, 1.0 - smoothstep(0.0006, 0.001, min(length(p - vec2(0.0422, 0.0055)), length(p - vec2(0.0422, 0.0015)))));
		for (int i = 0; i < 9; i++) {                                              // level bars, dancing
			float h = 0.002 + 0.0065 * abs(sin(TIME * (2.1 + float(i) * 0.37) + float(i) * 1.7));
			vec2 q = p - vec2(0.034 + float(i) * 0.003, -0.0105);
			t = max(t, step(abs(q.x), 0.001) * step(0.0, q.y) * step(q.y, h) * lit * 0.6);
		}
		base = vec3(0.01, 0.02, 0.022);
		glow = (t * teal * 0.9 + vec3(0.004, 0.02, 0.02)) * lit;
		base += t * 0.03;
	}
	ALBEDO = base;
	EMISSION = glow;
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
}
