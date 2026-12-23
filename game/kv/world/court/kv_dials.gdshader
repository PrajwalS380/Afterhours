shader_type spatial;
render_mode cull_back;
// Sixty dials with their hands, and the pendulums below them, in one draw (K-20). Every clock has a line in `clocks`:
// x = seconds it is ahead, y = the second it stands at (below 0: it goes), z = how far its pendulum swings.
// UV2.x = which clock. UV2.y = its face: 0 bars, 1 Roman, 2 radium dots, 3 a small watch, 10 + n: a pendulum that needs n seconds.
#include "res://game/kv/light/kv_fog.gdshaderinc"
uniform vec4 clocks[60];
uniform highp float now;                                 // seconds since twelve
uniform float share : hint_range(0.0, 1.0) = 1.0;
varying flat vec4 mine;
varying flat float face;
varying highp vec3 place;

const ivec4 ROMAN[12] = {ivec4(3, 1, 1, 0), ivec4(1, 0, 0, 0), ivec4(1, 1, 0, 0), ivec4(1, 1, 1, 0), ivec4(1, 1, 1, 1), ivec4(2, 0, 0, 0),
	ivec4(2, 1, 0, 0), ivec4(2, 1, 1, 0), ivec4(2, 1, 1, 1), ivec4(1, 3, 0, 0), ivec4(3, 0, 0, 0), ivec4(3, 1, 0, 0)};

void vertex() {
	mine = clocks[int(UV2.x + 0.5)];
	face = UV2.y;
	if (face > 9.5) {                                    // UV: metres from where it hangs
		float a = (face > 11.5 ? 0.07 : 0.15) * mine.z * sin(TAU * fract(now / (face - 10.0)) + UV2.x);
		vec2 q = vec2(UV.x * cos(a) - UV.y * sin(a), UV.x * sin(a) + UV.y * cos(a)) - UV;
		VERTEX += TANGENT * q.x + BINORMAL * q.y;
	}
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float stroke(vec2 p, vec2 a, vec2 b, float half_wide, float soft) {
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return 1.0 - smoothstep(half_wide - soft, half_wide + soft, length(p - a - d * t));
}

// A hand that points at `turn` (0 … 1 round the dial), from behind the middle to its tip.
float hand(vec2 p, float turn, float back, float tip, float wide, float soft) {
	float a = turn * TAU;
	vec2 way = vec2(sin(a), cos(a));
	float along = dot(p, way);
	return stroke(p, way * -back, way * tip, wide * (1.0 - 0.45 * clamp(along / tip, 0.0, 1.0)), soft);
}

float numeral(int hour, vec2 q, float soft) {
	ivec4 n = ROMAN[hour];
	float wide = 0.0;
	for (int i = 0; i < 4; i++) {
		wide += n[i] == 0 ? 0.0 : n[i] == 1 ? 0.62 : 1.25;
	}
	float x = q.x + wide * 0.5;
	float ink = 0.0;
	for (int i = 0; i < 4; i++) {
		if (n[i] == 0) {
			break;
		}
		float w = n[i] == 1 ? 0.62 : 1.25;
		vec2 p = vec2(x - w * 0.5, q.y);
		if (n[i] == 1) {
			ink = max(ink, stroke(p, vec2(0.0, -0.9), vec2(0.0, 0.9), 0.13, soft));
		} else if (n[i] == 2) {
			ink = max(ink, max(stroke(p, vec2(-0.42, 0.9), vec2(0.0, -0.9), 0.14, soft), stroke(p, vec2(0.42, 0.9), vec2(0.0, -0.9), 0.05, soft)));
		} else {
			ink = max(ink, max(stroke(p, vec2(-0.42, 0.9), vec2(0.42, -0.9), 0.14, soft), stroke(p, vec2(0.42, 0.9), vec2(-0.42, -0.9), 0.05, soft)));
		}
		x -= w;
	}
	float bars = 1.0 - smoothstep(0.05 - soft, 0.05 + soft, abs(abs(q.y) - 0.95));
	return max(ink, bars * step(abs(q.x), wide * 0.5));
}

void fragment() {
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= share) {
		discard;
	}
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
	ALBEDO = COLOR.rgb;
	if (face > 9.5) {
		METALLIC = 0.85;
		ROUGHNESS = 0.3;
	} else {
		vec2 p = UV;
		float r = length(p);
		float soft = max(length(fwidth(p)) * 0.6, 0.004);
		float turn = fract(atan(p.x, p.y) / TAU + 1.0);
		float seen = 1.0 - smoothstep(0.02, 0.07, soft);        // far away the small strokes melt into grey
		vec3 c = COLOR.rgb * (1.0 - 0.22 * smoothstep(0.55, 1.0, r));
		c *= 1.0 - 0.13 * smoothstep(0.35, 0.8, sin(p.x * 3.1 + UV2.x * 2.3) * sin(p.y * 2.7 + UV2.x * 5.1));      // damp got behind the glass
		vec3 black = vec3(0.012, 0.011, 0.010);
		float ink = 0.0;
		float light = 0.0;
		float minute = abs(fract(turn * 60.0 + 0.5) - 0.5) / 60.0 * TAU * r;
		ink = max(ink, (1.0 - smoothstep(0.009 - soft, 0.009 + soft, minute)) * step(abs(r - 0.92), 0.03) * seen);
		ink = max(ink, (1.0 - smoothstep(0.006 - soft, 0.006 + soft, abs(r - 0.95))) * seen * 0.8);
		int hour = int(floor(turn * 12.0 + 0.5)) % 12;
		float b = float(hour) / 12.0 * TAU;
		vec2 q = vec2(p.x * cos(b) - p.y * sin(b), p.x * sin(b) + p.y * cos(b));        // this hour stands at the top
		if (face < 0.5) {
			ink = max(ink, stroke(q, vec2(0.0, 0.70), vec2(0.0, 0.85), hour % 3 == 0 ? 0.035 : 0.018, soft));
		} else if (face < 1.5) {
			ink = max(ink, numeral(hour, (q - vec2(0.0, 0.72)) / 0.125, soft / 0.125));
		} else {
			float dot_ = 1.0 - smoothstep(0.05 - soft, 0.05 + soft, length(q - vec2(0.0, 0.76)));
			light = dot_;
			c = mix(c, vec3(0.45, 0.52, 0.30), dot_);
		}
		highp float t = mine.y >= 0.0 ? mine.y : now + mine.x;
		float hours = fract(t / 43200.0);
		float minutes = fract(t / 3600.0);
		float seconds = floor(mod(t, 60.0)) / 60.0;
		vec2 below = p + vec2(-0.02, 0.03);                      // the hands stand above the dial and throw a shadow on it
		float shadow = max(hand(below, hours, 0.12, 0.50, 0.045, soft + 0.02), hand(below, minutes, 0.14, 0.80, 0.032, soft + 0.02));
		c *= 1.0 - 0.45 * shadow;
		c = mix(c, black, ink * 0.92);
		float big = max(hand(p, hours, 0.12, 0.50, 0.045, soft), hand(p, minutes, 0.14, 0.80, 0.032, soft));
		big = max(big, 1.0 - smoothstep(0.06 - soft, 0.06 + soft, r));
		c = mix(c, black, big);
		if (face > 1.5 && face < 2.5) {
			float paint = max(hand(p, hours, -0.2, 0.44, 0.022, soft), hand(p, minutes, -0.3, 0.70, 0.016, soft));
			c = mix(c, vec3(0.45, 0.52, 0.30), paint);
			light = max(light * (1.0 - big), paint);
		}
		float thin = hand(p, seconds, 0.2, 0.86, 0.010, soft) * seen;
		c = mix(c, face > 0.5 && face < 1.5 ? black : vec3(0.30, 0.02, 0.01), thin);
		ALBEDO = c;
		EMISSION = vec3(0.10, 0.42, 0.13) * light * 0.10;        // radium: you only see it when the lamp is out
		ROUGHNESS = 0.09;                                        // the glass before it
		SPECULAR = 0.55;
		NORMAL = normalize(NORMAL + (TANGENT * p.x + BINORMAL * p.y) * 0.16);
	}
}
