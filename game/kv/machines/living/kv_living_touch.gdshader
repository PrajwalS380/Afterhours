shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Where a round of a Living gun lands (K-51): a puddle of light that runs apart in rings, thin lightning crawling out of it. No lamp.
uniform vec3 light_c : source_color = vec3(0.55, 0.92, 1.0);
uniform vec3 paint_c : source_color = vec3(0.7, 0.02, 0.05);
uniform vec3 drum_c : source_color = vec3(0.02, 0.4, 0.08);
uniform int who = 0;                                            // 0 Cloudburst, 1 Tin Tiger, 2 Kite Cutter, 3 3:17, 4 Last Tram, 5 Eelheart, 6 Atlas Moth, 7 Stepwell
uniform vec3 one_c : source_color = vec3(1.0, 0.02, 0.25);
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
instance uniform vec2 told : instance_index(0) = vec2(0.0);      // how old 0 … 1, its own number

#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/machines/living/kv_moth.gdshaderinc"

varying highp vec3 place;

float some(float i) {
	return fract(sin(i * 12.9898 + told.y * 78.233) * 43758.5453);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Small tin stars that jump off, turn, catch the light and fall. Added light only, so nothing is covered.
vec3 stars(vec2 q, float age) {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 11; i++) {
		float f = float(i);
		float a = (f + 0.7 * some(f)) * 0.5712;
		float fast = 0.45 + 0.55 * some(f + 20.0);
		vec2 at = vec2(cos(a), sin(a)) * fast * (1.0 - exp(-age * 3.6)) + vec2(0.0, 0.42 * age * age);
		vec2 d = q - at;
		float turn = age * (6.0 + 9.0 * some(f + 40.0)) + f;
		d = vec2(d.x * cos(turn) - d.y * sin(turn), d.x * sin(turn) + d.y * cos(turn));
		d.x /= max(abs(cos(age * 17.0 * fast + f)), 0.18);      // it tumbles: now a star, now an edge
		float size = (0.070 + 0.050 * some(f + 60.0)) * (1.0 - 0.45 * age);
		float w = atan(d.y, d.x) * 5.0 + 3.14159;
		float tip = abs(fract(w / 6.28318) - 0.5) * 2.0;           // five straight points
		float edge = size / (1.0 + 1.35 * (1.0 - tip));
		float in_ = smoothstep(edge, edge * 0.72, length(d));
		vec3 ink_ = i % 3 == 0 ? light_c : i % 3 == 1 ? paint_c * 1.4 : drum_c * 1.6;
		c += ink_ * in_ * (0.45 + 1.4 * pow(abs(sin(age * 17.0 * fast + f)), 8.0));
	}
	return c * smoothstep(1.0, 0.7, age) + light_c * exp(-dot(q, q) * 45.0) * smoothstep(0.22, 0.0, age) * 1.8;
}

// Strips of coloured paper: each curls round itself, one side bright, the other in shade, and floats down slower than it flew.
vec3 strips(vec2 q, float age) {
	vec3 c = vec3(0.0);
	for (int i = 0; i < 7; i++) {
		float f = float(i);
		float a = (f + 0.8 * some(f)) * 0.8976;
		vec2 at = vec2(cos(a), sin(a)) * (0.35 + 0.45 * some(f + 20.0)) * (1.0 - exp(-age * 4.2)) + vec2(0.0, 0.22 * age * age);
		vec2 d = q - at;
		float turn = a + age * (4.0 + 5.0 * some(f + 40.0)) * (some(f + 50.0) > 0.5 ? 1.0 : -1.0);
		d = vec2(d.x * cos(turn) + d.y * sin(turn), -d.x * sin(turn) + d.y * cos(turn));
		float half_ = 0.13 + 0.09 * some(f + 60.0);
		d.y += 0.030 * sin(d.x * 16.0 + age * 14.0 + f);
		float twist = cos(d.x * 20.0 + age * 22.0 + f * 2.0);
		float wide = 0.030 * max(abs(twist), 0.14);
		float in_ = smoothstep(wide, wide * 0.7, abs(d.y)) * smoothstep(half_, half_ * 0.94, abs(d.x));
		vec3 ink_ = i % 3 == 0 ? one_c : i % 3 == 1 ? drum_c : paint_c;
		c += ink_ * in_ * (twist > 0.0 ? 1.5 : 0.55);
	}
	return c * smoothstep(1.0, 0.65, age) + light_c * exp(-dot(q, q) * 60.0) * smoothstep(0.18, 0.0, age) * 1.6;
}

// As if every wall were water: rings go out, each a little step lower than the last, light runs over them, drops jump and fall.
vec3 ripples(vec2 q, float age) {
	float r = length(q);
	float a = atan(q.y, q.x);
	float far_ = 0.86 * (1.0 - exp(-age * 2.6));
	vec3 c = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float f = float(i);
		float at = far_ * (1.0 - 0.235 * f) + 0.010 * sin(a * (5.0 + f) + told.y * 20.0 + f) + 0.006 * sin(a * 13.0 - age * 9.0);
		if (at < 0.05) {
			continue;
		}
		float d = r - at;
		float crest = smoothstep(0.020, 0.0, abs(d)) + 0.45 * smoothstep(0.09, 0.0, abs(d + 0.035));
		float shines = 0.35 + 0.65 * pow(0.5 + 0.5 * cos(a - 2.1 + 0.4 * f), 2.0) + 0.35 * pow(0.5 + 0.5 * cos(a + 1.0), 6.0);      // light comes from one side
		c += (drum_c * crest * 0.9 + light_c * smoothstep(0.010, 0.0, abs(d - 0.004)) * 1.2) * shines * (1.0 - 0.18 * f);
	}
	float w = pow(1.0 - abs(sin(q.x * 21.0 + 2.0 * sin(q.y * 17.0 + age * 9.0)) + sin(q.y * 24.0 + 2.0 * sin(q.x * 15.0 - age * 8.0))) * 0.5, 6.0);
	c += mix(drum_c, light_c, 0.4) * w * smoothstep(far_, far_ * 0.55, r) * 0.55;      // the light under it
	for (int i = 0; i < 10; i++) {
		float f = float(i);
		float way = f * 0.628 + 0.5 * some(f);
		float fast = 0.35 + 0.55 * some(f + 9.0);
		vec2 p = vec2(cos(way), sin(way)) * fast * (1.0 - exp(-age * 5.0)) - vec2(0.0, -0.75) * age * age;
		vec2 d = q - p;
		c += light_c * smoothstep(0.024, 0.008, length(d * vec2(1.0, 0.7))) * smoothstep(0.75, 0.4, age) * 1.5;
	}
	return c * smoothstep(1.0, 0.45, age) + mix(drum_c, light_c, 0.7) * exp(-r * r * 60.0) * smoothstep(0.20, 0.0, age) * 2.2;
}

// As when a moth has flown against a pane: its print in gold dust, which hangs a moment, comes loose from below and drifts away.
vec3 powder(vec2 q, float age) {
	float turn = (some(3.0) - 0.5) * 1.4;
	q = vec2(q.x * cos(turn) + q.y * sin(turn), -q.x * sin(turn) + q.y * cos(turn));
	float loose = smoothstep(0.25, 1.0, age);
	vec2 drift = vec2(0.10 * sin(q.y * 9.0 + age * 5.0), 0.30) * loose * loose;
	vec2 p = (q + drift) / (0.62 + 0.30 * (1.0 - exp(-age * 9.0)));
	vec3 w = moth_wings(p);
	float in_ = smoothstep(1.0 + 0.25 * loose, 0.97 - 0.2 * loose, w.x);
	float drawn = 0.22 + 1.0 * smoothstep(0.07, 0.02, abs(w.x - 0.76)) + 0.7 * smoothstep(0.06, 0.02, abs(w.x - 0.42)) + 0.9 * smoothstep(0.88, 0.96, w.x) + 1.3 * w.z;
	float body = smoothstep(1.0, 0.5, length(vec2(p.x / 0.07, (p.y + 0.08) / 0.40)));
	float here = drawn * in_ + body * 1.2;
	vec3 c = paint_c * here * 0.16 * (1.0 - loose);
	float r = length(q);
	for (int i = 0; i < 3; i++) {                               // grains of three sizes, each lets go when it likes
		float much = 34.0 + 21.0 * float(i);
		vec2 g = (q + drift * (0.6 + 0.4 * float(i))) * much + told.y * 7.0;
		vec2 cell = floor(g);
		float own_ = fract(sin(dot(cell, vec2(127.1, 311.7)) + float(i) * 9.1) * 43758.5453);
		float other = fract(own_ * 57.31);
		vec2 d = fract(g) - 0.5 - 0.30 * vec2(cos(own_ * 40.0), sin(own_ * 40.0));
		float stays = smoothstep(0.0, 0.15, own_ * 1.15 - loose);
		float shines = 0.45 + 0.9 * pow(0.5 + 0.5 * sin(age * 26.0 + other * 40.0), 4.0);
		c += mix(paint_c, light_c, other) * smoothstep(0.24, 0.06, length(d)) * stays * shines * (here * step(other, 0.20 + 0.45 * here) + 0.5 * exp(-r * 2.6) * step(other, 0.12) * smoothstep(0.0, 0.2, age)) * 1.25;
	}
	c *= smoothstep(1.0, 0.75, age);
	return c + light_c * exp(-r * r * 60.0) * smoothstep(0.22, 0.0, age) * 2.2;
}

// Blue sparks that crawl: they look for a way over the wall like small eels, each with a bright head, slower and slower, and go out one by one.
vec3 crawls(vec2 q, float age) {
	float r = length(q);
	vec3 c = vec3(0.0);
	float grown = 1.0 - exp(-age * 3.4);
	for (int i = 0; i < 9; i++) {
		float f = float(i);
		float way = f * 0.698 + 0.6 * some(f);
		float far_ = (0.36 + 0.56 * some(f + 11.0)) * grown;
		vec2 d = vec2(q.x * cos(way) + q.y * sin(way), -q.x * sin(way) + q.y * cos(way));
		float bend = 0.085 * sin(d.x * (11.0 + 7.0 * some(f + 5.0)) - age * 13.0 + f * 2.0) * smoothstep(0.0, 0.22, d.x) + 0.05 * sin(d.x * 5.0 + f);
		float off = abs(d.y - bend);
		float tail = max(far_ - (0.20 + 0.34 * (1.0 - age)), 0.0);
		float on_ = smoothstep(tail, tail + 0.10, d.x) * smoothstep(far_ + 0.004, far_ - 0.012, d.x);
		float lives = smoothstep(1.0, 0.72, age + 0.28 * some(f + 31.0)) * (0.75 + 0.25 * step(0.3, some(f + floor(age * 22.0))));
		c += (drum_c * (smoothstep(0.030, 0.006, off) * 1.3 + 0.35 * exp(-off * 26.0)) + light_c * smoothstep(0.010, 0.002, off) * 1.3) * on_ * lives;
		float hd = length(vec2(d.x - far_, d.y - (0.085 * sin(far_ * (11.0 + 7.0 * some(f + 5.0)) - age * 13.0 + f * 2.0) * smoothstep(0.0, 0.22, far_) + 0.05 * sin(far_ * 5.0 + f))));
		c += (light_c * smoothstep(0.026, 0.010, hd) * 2.0 + drum_c * exp(-hd * 34.0) * 0.8) * lives;
	}
	c += drum_c * smoothstep(0.05, 0.0, abs(r - 0.75 * grown)) * smoothstep(0.35, 0.0, age) * 0.8;
	return c + mix(drum_c, light_c, 0.6) * exp(-r * r * 40.0) * smoothstep(0.30, 0.0, age) * 2.4;
}

// As when the arm jumps off the wire: a white heart, arcs that look for a way over the wall and break, hot drops that fall and go from white to red.
vec3 short_cut(vec2 q, float age) {
	float r = length(q);
	float a = atan(q.y, q.x);
	float step_ = floor(age * 16.0);
	float live = smoothstep(0.62, 0.30, age);
	float arcs = 0.0;
	for (int i = 0; i < 7; i++) {
		float f = float(i);
		float way = f * 0.8976 + 0.7 * some(f) + (some(f + step_ * 3.0) - 0.5) * 0.5 + 0.22 * sin(r * 19.0 + f * 5.0 + step_) + 0.14 * sin(r * 43.0 + f * 2.0 - step_ * 1.7);
		float d = abs(sin((a - way) * 0.5)) * 2.0 * r;
		float far_ = (0.28 + 0.52 * some(f + step_ + 9.0)) * smoothstep(0.0, 0.10, age);
		arcs += (smoothstep(0.016, 0.003, d) + 0.16 * smoothstep(0.075, 0.0, d)) * smoothstep(far_, far_ * 0.7, r) * step(0.30, some(f * 1.7 + step_ * 2.3));
	}
	vec3 c = mix(drum_c, vec3(1.5), clamp(arcs - 0.55, 0.0, 1.0)) * arcs * live * 1.5;
	for (int i = 0; i < 14; i++) {                              // drops
		float f = float(i);
		float b = f * 2.399 + some(f);
		float fast = 0.25 + 0.60 * some(f + 20.0);
		float t = age * (0.8 + 0.4 * some(f + 33.0));
		vec2 at = vec2(cos(b), sin(b)) * fast * (1.0 - exp(-t * 4.0)) + vec2(0.0, 0.95 * t * t);
		vec2 v = normalize(vec2(cos(b), sin(b)) * fast * 4.0 * exp(-t * 4.0) + vec2(0.0, 1.9 * t + 0.01));
		vec2 d = q - at;
		d = vec2(dot(d, v), d.x * v.y - d.y * v.x);
		float in_ = smoothstep(0.020, 0.006, length(d * vec2(0.35, 1.0)));
		c += mix(vec3(1.0, 0.26, 0.05), light_c * 1.8, smoothstep(0.7, 0.1, t)) * in_ * smoothstep(1.0, 0.75, t);
	}
	c += mix(drum_c, vec3(1.0), 0.6) * exp(-r * r * 46.0) * smoothstep(0.22, 0.0, age) * 2.2;
	return c + light_c * exp(-r * r * 90.0) * smoothstep(0.9, 0.2, age) * 0.5;      // the spot stays hot a moment
}

// A dial for a blink: rim, twelve strokes, two hands that run back and stop at 3:17, and small wheels that jump out and roll away.
vec3 dial(vec2 q, float age) {
	float r = length(q);
	float there = smoothstep(0.0, 0.06, age) * smoothstep(1.0, 0.55, age);
	float R = 0.52 * (0.7 + 0.3 * smoothstep(0.0, 0.12, age));
	float a = atan(-q.y, q.x);
	float w = 0.014;
	float ring = smoothstep(w, w * 0.3, abs(r - R)) + 0.5 * smoothstep(w * 0.6, 0.0, abs(r - R * 0.78));
	float stroke = abs(fract(a / 6.28318 * 12.0 + 0.5) - 0.5) / 12.0 * 6.28318 * r;
	ring += smoothstep(0.014, 0.004, stroke) * step(R * 0.82, r) * step(r, R * 0.95);
	float run = pow(max(1.0 - age * 2.2, 0.0), 2.0) * 9.0;
	vec2 u = vec2(q.x, -q.y);
	vec2 h = vec2(cos(-0.148 + run / 12.0), sin(-0.148 + run / 12.0));
	vec2 m = vec2(cos(-0.209 + run), sin(-0.209 + run));
	float hd = abs(u.x * h.y - u.y * h.x) + step(dot(u, h), -0.04) + step(R * 0.50, dot(u, h));
	float md = abs(u.x * m.y - u.y * m.x) + step(dot(u, m), -0.04) + step(R * 0.76, dot(u, m));
	float hands = max(smoothstep(0.026, 0.012, hd), smoothstep(0.016, 0.006, md));
	vec3 c = light_c * ring * 0.9 * there + mix(light_c, one_c * 2.0, 0.6) * hands * 1.6 * there;
	for (int i = 0; i < 6; i++) {                               // wheels
		float f = float(i);
		float b = (f + 0.8 * some(f)) * 1.0472;
		vec2 at = vec2(cos(b), sin(b)) * (0.30 + 0.55 * some(f + 20.0)) * (1.0 - exp(-age * 4.5)) + vec2(0.0, 0.35 * age * age);
		vec2 d = q - at;
		float size = 0.045 + 0.035 * some(f + 60.0);
		d.x /= max(abs(cos(age * 11.0 + f * 2.0)), 0.25);
		float t = atan(d.y, d.x) + age * 14.0;
		float l = length(d);
		float edge = size * (1.0 + 0.16 * step(0.0, sin(t * 10.0)));
		float in_ = smoothstep(edge, edge * 0.86, l) * (smoothstep(size * 0.55, size * 0.68, l) + smoothstep(size * 0.26, size * 0.18, l) + step(0.93, abs(cos(t * 2.0))));
		c += (i % 2 == 0 ? light_c : drum_c) * min(in_, 1.0) * smoothstep(1.0, 0.6, age);
	}
	return c + light_c * exp(-r * r * 60.0) * smoothstep(0.16, 0.0, age) * 1.6;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	if (who == 7) {
		ALBEDO = ripples(q, told.x) * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	} else if (who == 6) {
		ALBEDO = powder(q, told.x) * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	} else if (who == 5) {
		ALBEDO = crawls(q, told.x) * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	} else if (who == 4) {
		ALBEDO = short_cut(q, told.x) * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	} else if (who == 3) {
		ALBEDO = dial(q, told.x) * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	} else
	if (who == 2) {
		ALBEDO = strips(q, told.x) * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	} else
	if (who == 1) {
		ALBEDO = stars(q, told.x) * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	} else {
		float r = length(q);
		float turn = atan(q.y, q.x) / 6.28318 + 0.5;
		float age = told.x;
		float edge = 0.18 + 0.75 * sqrt(age);
		edge *= 1.0 + 0.035 * sin(turn * 18.85 + told.y * 9.0) + 0.025 * sin(turn * 43.98 + told.y * 5.0);
		// a crest is sharp outside and soft inside, and torn: water, not a drawn line
		float n = textureLod(grain_tex, UV * 0.9 + told.y * 3.0, 1.0).b;
		float torn = smoothstep(0.36, 0.62, n + 0.25 * sin(turn * 12.566 + told.y * 7.0));
		float out_ = r - edge;
		float ring = exp(-max(out_, 0.0) * 60.0) * exp(-max(-out_, 0.0) * 9.0) * (0.12 + 0.75 * torn);
		float two = r - edge * 0.52;
		ring += exp(-max(two, 0.0) * 50.0) * exp(-max(-two, 0.0) * 10.0) * (0.10 + 0.45 * (1.0 - torn));
		ring *= 0.8 - 0.4 * age;
		float pool = pow(smoothstep(edge, 0.0, r), 1.5) * 0.35 * (0.5 + n);
		float arms = 0.0;
		float i = floor(turn * 7.0);
		float in_ = fract(turn * 7.0) - 0.5;
		float y = r * 6.0;
		float a0 = some(floor(y) + i * 17.0) - 0.5;
		float a1 = some(floor(y) + 1.0 + i * 17.0) - 0.5;
		float line = mix(a0 * step(0.5, floor(y)), a1, fract(y)) * 0.55;
		arms = smoothstep(0.034, 0.008, abs(in_ - line) * r) * step(r, 0.35 + 0.55 * some(i)) * smoothstep(0.55, 0.10, age);
		float core = exp(-r * r * 60.0) * smoothstep(0.4, 0.0, age) * 2.0;
		float fade = smoothstep(1.0, 0.25, age) * smoothstep(1.0, 0.85, r);
		ALBEDO = (light_c * (ring + pool) + mix(light_c, vec3(1.0), 0.6) * (arms * 1.6 + core)) * fade * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	}
}
