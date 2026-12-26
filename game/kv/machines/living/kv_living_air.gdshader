shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// What leaves a Living gun (K-51): a cloud that climbs out of it when you aim, and its shot. One drawing for both, gone when neither is there.
// UV: over the card. UV2: x 0 a puff, 1 a bolt; y its own number 0…1. VERTEX: its root; NORMAL: which way it goes; CUSTOM0.x its size, m.
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 storm_c : source_color = vec3(0.10, 0.38, 0.46);
uniform vec3 light_c : source_color = vec3(0.55, 0.92, 1.0);
uniform vec3 paint_c : source_color = vec3(0.7, 0.02, 0.05);
uniform vec3 enamel_c : source_color = vec3(1.0, 0.3, 0.02);
uniform int who = 0;                                            // 0 Cloudburst, 1 Tin Tiger, 2 Kite Cutter, 3 3:17, 4 Last Tram, 5 Eelheart, 6 Atlas Moth, 7 Stepwell
instance uniform vec4 life : instance_index(1) = vec4(0.0);      // as in kv_living: seconds, heart, open, fire

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying float strong;
varying flat float kind;
varying flat float seed;
varying highp vec3 place;

varying float hole;

void vertex() {
	kind = UV2.x;
	seed = UV2.y;
	vec3 at = VERTEX;
	vec2 q = UV - 0.5;
	if (kind < 0.5) {
		float age = fract(life.x * 0.42 + seed);
		float size = CUSTOM0.x * (0.55 + 0.75 * age) * length(MODEL_MATRIX[0].xyz);
		at += NORMAL * (0.004 + 0.030 * age) + vec3(0.0, -0.030 * age, 0.0);
		strong = smoothstep(0.0, 0.25, age) * smoothstep(1.0, 0.45, age) * life.z;
		vec3 mid = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
		float turn = seed * 6.283 + life.x * 0.3;
		mat2 r = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
		VERTEX = mid + vec3(r * q * size * step(0.001, strong), 0.0);
		place = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	} else if (kind > 2.5) {                                    // a pop: flat, looks at the eye
		vec3 mid = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
		strong = life.w;
		hole = smoothstep(1.4, 1.1, -mid.z);                    // from your own eye it is smaller and open in the middle, so what you aim at stays seen
		float size = CUSTOM0.x * (1.25 - 0.55 * life.w) * step(0.02, life.w) * (1.0 - 0.70 * hole) * step(0.5 * hole, life.w);      // and gone after 60 ms
		float turn = floor(life.x * 9.0) * 1.7;
		VERTEX = mid + vec3(mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * q * size, 0.0);
		place = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	} else {                                                    // stretched along its way, turned to the eye
		vec3 a = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
		vec3 way = normalize(mat3(MODELVIEW_MATRIX) * NORMAL);
		vec3 side = normalize(cross(way, normalize(a)) + vec3(1e-4));
		strong = life.w;
		VERTEX = a + (way * UV.y + side * q.x * (kind > 1.5 ? 0.010 : 0.34)) * CUSTOM0.x * length(MODEL_MATRIX[0].xyz) * step(0.02, life.w);
		place = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 q = UV - 0.5;
	if (kind < 0.5) {
		float n = textureLod(grain_tex, UV * 0.13 + seed * 7.0 + life.x * 0.004, 3.0).b * 0.6 + textureLod(grain_tex, UV * 0.31 + seed * 3.0, 2.5).b * 0.4;
		float r = length(q) * 2.0;
		float body = smoothstep(1.0, 0.15, r + (n - 0.5) * 2.6);
		float a = body * strong * 0.60;
		vec3 c = mix(storm_c * 0.45, light_c * 0.75, clamp(0.5 + (n - 0.5) * 3.0 - q.y, 0.0, 1.0) * 0.6) * (0.45 + 0.35 * life.y);
		c += light_c * life.w * 0.8;
		ALBEDO = c * a;
		ALPHA = a;
	} else if (kind > 2.5 && who == 2) {                        // a windmill of folded paper: eight blades, each lit on one half
		float r = length(q) * 2.0;
		float a = atan(q.y, q.x) / 6.28318 + 0.5 - r * 0.10;
		float blade = fract(a * 8.0);
		int n = int(floor(a * 8.0)) % 4;
		float out_ = 0.96 * (0.52 + 0.48 * (1.0 - blade));
		vec3 c = n == 0 ? enamel_c : n == 1 ? storm_c : n == 2 ? paint_c : light_c;
		c *= blade < 0.42 ? 1.15 : 0.55;                        // the fold
		c = mix(c, vec3(3.0), smoothstep(0.34, 0.10, r));
		float on_ = smoothstep(out_, out_ - 0.03, r) * smoothstep(0.0, 0.35, strong);
		on_ *= mix(1.0, smoothstep(0.40, 0.52, r), hole);
		ALBEDO = c * on_ * (0.8 + 1.0 * strong);
		ALPHA = on_ * 0.9;
	} else if (kind > 2.5 && who == 3) {                        // the hands of a clock for a blink: a thin ring, twelve strokes, 3:17
		float r = length(q) * 2.0;
		float a = atan(-q.y, q.x);
		float hour = abs(fract(a / 6.28318 * 12.0 + 0.5) - 0.5) / 12.0 * 6.28318 * r;
		float ring = smoothstep(0.022, 0.006, abs(r - 0.90)) + smoothstep(0.018, 0.005, hour) * step(0.74, r) * step(r, 0.88);
		float run = (1.0 - strong) * 2.6;                       // they run back while it fades
		vec2 h = vec2(cos(-0.148 + run * 0.2), sin(-0.148 + run * 0.2));
		vec2 m = vec2(cos(-0.209 + run), sin(-0.209 + run));
		vec2 u = vec2(q.x, -q.y) * 2.0;
		float hd = abs(u.x * h.y - u.y * h.x) + step(dot(u, h), 0.0) + step(0.52, dot(u, h));
		float md = abs(u.x * m.y - u.y * m.x) + step(dot(u, m), 0.0) + step(0.80, dot(u, m));
		float on_ = max(ring, max(smoothstep(0.050, 0.030, hd), smoothstep(0.030, 0.014, md)));
		on_ += exp(-r * r * 26.0) * 0.8 + exp(-abs(r - 0.90) * 16.0) * 0.18;
		on_ *= smoothstep(0.0, 0.5, strong) * smoothstep(1.0, 0.96, r) * mix(1.0, smoothstep(0.55, 0.75, r), hole);
		ALBEDO = mix(light_c, paint_c * 1.6, smoothstep(0.050, 0.030, hd) * 0.8) * on_ * 2.2 * strong;
		ALPHA = 0.0;
	} else if (kind > 2.5 && who == 7) {                        // a crown of water, lit from inside
		float r = length(q) * 2.0;
		float a = atan(q.y, q.x);
		float age = 1.0 - strong;
		float ring = 0.22 + 0.55 * sqrt(age);
		float tooth_ = 0.5 + 0.5 * cos(a * 11.0 + seed * 9.0);
		float on_ = exp(-r * r * 30.0) * 2.0 * strong;
		on_ += smoothstep(0.07, 0.0, abs(r - ring - 0.10 * tooth_ * tooth_)) * 0.9 + smoothstep(0.05, 0.0, abs(r - ring * 0.62)) * 0.4;
		vec2 d = vec2((fract(a * 1.7507 + seed) - 0.5) * r * 0.57, r - ring - 0.24 - 0.08 * sin(floor(a * 1.7507 + seed) * 2.3));
		on_ += smoothstep(0.040, 0.012, length(d)) * 1.2 * smoothstep(0.0, 0.2, age);
		on_ *= smoothstep(0.0, 0.4, strong) * smoothstep(1.0, 0.92, r) * mix(1.0, smoothstep(0.40, 0.60, r), hole);
		ALBEDO = mix(storm_c * 1.4, light_c * 1.6, smoothstep(0.4, 1.4, on_)) * on_ * (0.5 + 0.9 * strong);
		ALPHA = 0.0;
	} else if (kind > 2.5 && who == 6) {                        // a breath of gold: four soft lobes like wings, dust that flies out of them
		float r = length(q) * 2.0;
		float a = atan(q.y, q.x);
		float age = 1.0 - strong;
		float lobe = 0.40 + 0.55 * pow(abs(cos(a * 2.0 + 0.4)), 0.7) * sqrt(0.25 + age);
		float g = texture(grain_tex, q * (2.6 - 1.2 * age) + seed).b;
		float grains = smoothstep(0.60, 0.80, g);
		float on_ = exp(-r * r * 26.0) * 2.0 * strong + smoothstep(lobe, lobe * 0.35, r) * (0.10 + 1.3 * grains) * (0.4 + 0.6 * strong);
		on_ += smoothstep(0.06, 0.0, abs(r - lobe)) * 0.35 * strong + grains * smoothstep(1.0, 0.6, r) * 0.5 * age;
		on_ *= smoothstep(0.0, 0.4, strong) * smoothstep(1.0, 0.92, r) * mix(1.0, smoothstep(0.40, 0.60, r), hole);
		ALBEDO = mix(paint_c * 1.1, light_c * 1.6, smoothstep(0.4, 1.5, on_)) * on_ * (0.5 + 1.0 * strong);
		ALPHA = 0.0;
	} else if (kind > 2.5 && who == 5) {                        // it spits: a blue ring that opens, and sparks that swim off in curls
		float r = length(q) * 2.0;
		float a = atan(q.y, q.x);
		float age = 1.0 - strong;
		float on_ = exp(-r * r * 34.0) * 2.2 * strong + exp(-r * 5.0) * 0.25;
		float ring = 0.25 + 0.62 * sqrt(age);
		on_ += smoothstep(0.075, 0.0, abs(r - ring - 0.030 * sin(a * 9.0 + life.x * 20.0))) * 0.85 * strong;
		for (int i = 0; i < 8; i++) {
			float f = float(i);
			float way = f * 0.785 + 0.5 * sin(f * 5.1) + 0.55 * sin(r * 8.0 - age * 9.0 + f) * r;
			float d = abs(sin((a - way) * 0.5)) * 2.0 * r;
			float far_ = 0.30 + 0.62 * sqrt(age);
			on_ += (smoothstep(0.034, 0.004, d) + 0.25 * smoothstep(0.12, 0.0, d)) * smoothstep(far_, far_ - 0.04, r) * smoothstep(far_ - 0.45, far_ - 0.10, r);
		}
		on_ *= smoothstep(0.0, 0.4, strong) * smoothstep(1.0, 0.92, r) * mix(1.0, smoothstep(0.40, 0.60, r), hole);
		ALBEDO = mix(storm_c * 1.5, light_c * 1.6, smoothstep(0.5, 1.6, on_)) * on_ * (0.6 + 1.0 * strong);
		ALPHA = 0.0;
	} else if (kind > 2.5 && who == 4) {                        // sparks of the wire: a white heart, thin arcs that break off, drops that fall
		float r = length(q) * 2.0;
		float a = atan(q.y, q.x);
		float age = 1.0 - strong;
		float on_ = exp(-r * r * 40.0) * 2.4 + exp(-r * 5.0) * 0.30;
		for (int i = 0; i < 9; i++) {
			float f = float(i);
			float way = f * 0.698 + 0.5 * sin(f * 7.3) + 0.12 * sin(r * 21.0 + f * 5.0) * r + 0.10 * sin(r * 47.0 + f * 3.0 + floor(age * 9.0) * 2.4);
			float d = abs(sin((a - way) * 0.5)) * 2.0 * r;
			float far_ = 0.50 + 0.46 * fract(sin(f * 12.9) * 43.7);
			on_ += smoothstep(0.030, 0.004, d) * smoothstep(far_, far_ - 0.15, r) * step(cos(a - way), 1.1) * (0.5 + 0.7 * step(0.35, fract(f * 0.37 + age * 6.0)));
		}
		vec3 c = mix(storm_c * 1.3, vec3(1.6), smoothstep(0.5, 1.4, on_));
		for (int i = 0; i < 10; i++) {
			float f = float(i);
			vec2 at = vec2(cos(f * 2.4), sin(f * 2.4)) * (0.10 + 0.40 * fract(f * 0.618)) * (0.35 + 0.65 * sqrt(age)) + vec2(0.0, 0.26 * age * age);
			c += light_c * 2.4 * smoothstep(0.014, 0.004, length((q - at) * vec2(1.0, 0.7)));
			on_ += smoothstep(0.014, 0.004, length((q - at) * vec2(1.0, 0.7)));
		}
		on_ *= smoothstep(0.0, 0.4, strong) * smoothstep(1.0, 0.9, r) * mix(1.0, smoothstep(0.40, 0.60, r), hole);
		ALBEDO = c * on_ * (0.6 + 1.2 * strong);
		ALPHA = 0.0;
	} else if (kind > 2.5) {                                    // as printed on the box: a jagged star in four inks, the middle burnt out
		float r = length(q) * 2.0;
		float a = atan(q.y, q.x) / 6.28318;
		float tip = abs(fract(a * 11.0) - 0.5) * 2.0;
		float jag = mix(0.56, 0.98, tip) * (0.86 + 0.14 * sin(floor(a * 11.0 + 0.5) * 2.4));
		float d = r / jag;
		vec3 c = mix(paint_c, enamel_c, step(d, 0.86));
		c = mix(c, light_c * 1.6, step(d, 0.66));
		c = mix(c, vec3(3.0), smoothstep(0.50, 0.30, d));
		float on_ = smoothstep(1.0, 0.96, d) * smoothstep(0.0, 0.35, strong);
		float burnt = smoothstep(0.55, 0.0, strong) * step(d, 0.75);  // it burns away from the middle
		on_ *= (1.0 - burnt) * mix(1.0, smoothstep(0.40, 0.52, r), hole);
		ALBEDO = c * on_ * (0.7 + 1.3 * strong);
		ALPHA = on_ * 0.9;
	} else if (who == 2) {                                      // the string that ran out behind the shot: thin, tight, glass glints on it
		float glint = smoothstep(0.90, 1.0, sin(UV.y * 140.0 + life.w * 9.0) * sin(UV.y * 47.0));
		float a = smoothstep(0.5, 0.15, abs(q.x)) * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = (enamel_c * 0.9 + light_c * glint * 2.5) * a;
		ALPHA = 0.0;
	} else if (who == 7) {                                      // a thread of water that breaks into drops
		float beads = smoothstep(0.35, 0.10, length(vec2(q.x * 4.0, (fract(UV.y * 16.0) - 0.5) * 1.3)));
		float a = mix(beads, smoothstep(0.07, 0.01, abs(q.x)), smoothstep(0.35, 0.9, strong)) * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = mix(storm_c * 1.3, light_c, beads) * a * 1.6;
		ALPHA = 0.0;
	} else if (who == 6) {                                      // where it flew: dust that hangs
		float g = texture(grain_tex, vec2(q.x * 0.8, UV.y * 5.0) + seed).b;
		float a = smoothstep(0.62, 0.82, g) * smoothstep(0.45, 0.10, abs(q.x + 0.12 * sin(UV.y * 17.0))) * strong * smoothstep(1.0, 0.7, UV.y);
		a += smoothstep(0.05, 0.0, abs(q.x)) * strong * strong * 0.5 * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = mix(paint_c, light_c, g) * a * 1.6;
		ALPHA = 0.0;
	} else if (who == 5) {                                      // where it swam: a thread that still waves
		float bow = 0.26 * sin(UV.y * 38.0 - strong * 9.0) * smoothstep(0.0, 0.15, UV.y);
		float d = abs(q.x - bow);
		float a = (smoothstep(0.12, 0.02, d) + 0.35 * smoothstep(0.32, 0.0, d)) * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = mix(storm_c * 1.4, light_c, smoothstep(0.08, 0.0, d)) * a * 1.7;
		ALPHA = 0.0;
	} else if (who == 4) {                                      // the wire it ran along: thin, and small arcs jump on it
		float y = UV.y * 26.0;
		float jump = step(0.72, fract(sin(floor(y) * 12.9 + floor(strong * 7.0) * 4.1) * 43.7));
		float bow = 0.34 * sin(fract(y) * 3.1416) * jump;
		float a = (smoothstep(0.09, 0.02, abs(q.x)) + jump * smoothstep(0.10, 0.02, abs(q.x - bow)) * 1.6) * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = mix(storm_c, vec3(1.3), jump * 0.5) * a * 1.7;
		ALPHA = 0.0;
	} else if (who == 3) {                                      // seconds: short strokes across, one line through them
		float y = fract(UV.y * 40.0);
		float a = (smoothstep(0.5, 0.35, abs(q.x)) * smoothstep(0.16, 0.05, abs(y - 0.5)) + smoothstep(0.10, 0.02, abs(q.x)) * 0.8) * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = light_c * a * 1.8;
		ALPHA = 0.0;
	} else if (who == 1) {                                      // where the shot flew: short dashes, straight
		float dash = step(0.45, fract(UV.y * 22.0 - life.w * 3.0));
		float a = smoothstep(0.5, 0.05, abs(q.x)) * dash * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = mix(enamel_c, light_c, a) * a * 1.6;
		ALPHA = 0.0;
	} else {
		float cut = floor(life.x * 60.0) * 0.37 + seed * 9.0;      // another zigzag each time
		float y = UV.y * (kind > 1.5 ? 26.0 : 7.0);
		float i = floor(y);
		float a0 = fract(sin((i + cut) * 12.9898) * 43758.5453) - 0.5;
		float a1 = fract(sin((i + 1.0 + cut) * 12.9898) * 43758.5453) - 0.5;
		float line = mix(a0 * step(0.5, i), a1, fract(y)) * 0.55;
		float d = abs(q.x - line);
		float thin = (0.030 + 0.018 * life.w) * (1.15 - UV.y);
		float core = smoothstep(thin, thin * 0.3, d);
		float halo = exp(-d * 16.0) * (kind > 1.5 ? 0.12 : 0.30);
		float a = (core + halo) * strong * smoothstep(1.0, 0.7, UV.y);
		ALBEDO = mix(light_c, vec3(1.0), core) * a * 2.4;
		ALPHA = core * strong * 0.6;
	}
	FOG = vec4(0.0);
}
