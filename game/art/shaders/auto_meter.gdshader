// D-3001: the lit things in an auto-rickshaw's cockpit, one mesh and one draw: the round speedometer with its moving
// needle, figures and odometer, the fuel gauge, the warning lamps, and the fare meter's display.
// UV = metres from the middle of its panel; COLOR.r = which panel (0 speed, 0.25 fuel, 0.5 lamps, 0.75 fare).
shader_type spatial;
render_mode cull_back;

instance uniform float kmh = 0.0;
instance uniform float lit = 0.0;        // engine on
instance uniform float turn = 0.0;       // −1 right, 1 left: the indicator lamp blinks
instance uniform float odo = 48213.0;    // km
instance uniform float hurt = 0.0;       // 1 = the engine lamp is on

#include "res://game/art/shaders/dial_parts.gdshaderinc"

const float START = -2.356;
const float SWEEP = 4.712;

float disc(vec2 p, vec2 at, float r) {
	float d = length(p - at) - r;
	return 1.0 - smoothstep(0.0, fwidth(d) + 0.00001, d);
}

float ticks(vec2 p, float r, float parts, float every) {
	float d = length(p);
	float t = (atan(p.x, p.y) - START) / SWEEP;
	float q = t * parts;
	float near = abs(fract(q + 0.5) - 0.5) / parts * SWEEP * d;
	float major = 1.0 - step(0.5, mod(floor(q + 0.5), every));
	float on = step(-0.004, t) * step(t, 1.004) * step(mix(r * 0.86, r * 0.77, major), d) * step(d, r * 0.93);
	return (1.0 - smoothstep(0.0004 + major * 0.0003, 0.0006 + major * 0.0003 + fwidth(d), near)) * on;
}

void fragment() {
	vec2 p = UV;
	vec3 base = vec3(0.016, 0.017, 0.018);
	vec3 glow = vec3(0.0);
	vec3 white = vec3(0.9, 0.95, 0.88);
	if (COLOR.r < 0.12) {
		float r = 0.052;
		float mark = ticks(p, r, 16.0, 2.0);
		for (int i = 0; i < 5; i++) {                    // 0 20 40 60 80
			float a = START + float(i) * 0.25 * SWEEP;
			vec2 at = vec2(sin(a), cos(a)) * r * 0.59;
			mark = max(mark, number(p - at - vec2(i == 0 ? 0.0032 : 0.0064, 0.0), 0.009, i * 20, 2, 1));
		}
		vec2 w = p - vec2(0.0, -0.026);                  // the odometer's window
		float window = step(abs(w.x), 0.0155) * step(abs(w.y), 0.0042);
		float km = number(w - vec2(0.0135, 0.0), 0.0056, int(odo), 6, 6) * window;
		float a = START + clamp(kmh / 80.0, 0.0, 1.03) * SWEEP;
		vec2 dir = vec2(sin(a), cos(a));
		float needle = bar(p, -dir * r * 0.18, dir * r * 0.83, 0.0019);
		float hub = disc(p, vec2(0.0), r * 0.13);
		mark *= 1.0 - max(window, needle);
		base = mix(base, vec3(0.002), window);
		base += (mark + km) * 0.55 * white + needle * vec3(0.8, 0.16, 0.03);
		glow = (vec3(0.012, 0.03, 0.026) * smoothstep(r, 0.0, length(p)) + (mark * 0.75 + km * 0.6) * white + needle * vec3(1.7, 0.4, 0.06)) * lit;
		base = mix(base, vec3(0.03), hub);
		glow *= 1.0 - hub;
	} else if (COLOR.r < 0.37) {
		float r = 0.026;
		vec2 q = p + vec2(0.0, 0.006);
		float mark = ticks(q, r, 8.0, 4.0) * step(0.0, q.y);
		vec2 f = p - vec2(0.0, -0.013);                    // a small fuel pump instead of a word
		float pump = step(abs(f.x), 0.0032) * step(abs(f.y), 0.0048) * (1.0 - step(abs(f.x), 0.0019) * step(abs(f.y - 0.0022), 0.0013));
		pump = max(pump, bar(f, vec2(0.0046, 0.003), vec2(0.0046, -0.0035), 0.0009));
		float a = mix(-1.45, 0.55, lit);                   // falls to empty with the ignition off
		vec2 dir = vec2(sin(a), cos(a));
		float needle = bar(q, vec2(0.0), dir * r * 0.78, 0.0014);
		float low = step(length(q), r * 0.93) * step(r * 0.86, length(q)) * step(atan(q.x, q.y), -1.0) * step(0.0, q.y);
		base += (mark + pump) * 0.5 * white + needle * vec3(0.8, 0.16, 0.03) + low * vec3(0.5, 0.05, 0.02);
		glow = ((mark + pump) * 0.7 * white + needle * vec3(1.6, 0.38, 0.06) + low * vec3(0.5, 0.05, 0.02)) * lit;
	} else if (COLOR.r < 0.62) {
		float blink = step(0.5, fract(TIME * 1.45)) * step(0.5, abs(turn));
		vec2 at[4] = vec2[4](vec2(-0.0095, 0.0085), vec2(0.0095, 0.0085), vec2(-0.0095, -0.0085), vec2(0.0095, -0.0085));
		vec3 col[4] = vec3[4](vec3(0.1, 1.0, 0.25), vec3(1.0, 0.55, 0.05), vec3(0.12, 0.4, 1.0), vec3(1.0, 0.45, 0.03));
		float on[4] = float[4](1.0 - step(0.8, kmh), blink, 1.0, hurt);        // neutral, indicator, main beam, engine
		for (int i = 0; i < 4; i++) {
			float lens = disc(p, at[i], 0.0062);
			float rim = disc(p, at[i], 0.0075) - lens;
			float shade = 0.55 + 0.45 * smoothstep(0.006, 0.0, length(p - at[i] - vec2(-0.0015, 0.002)));
			base = mix(base, col[i] * 0.16 * shade, lens) + rim * 0.25;
			glow += lens * col[i] * shade * on[i] * lit * 1.5;
		}
	} else {
		vec3 led = vec3(1.0, 0.24, 0.03);
		vec2 q = p + vec2(p.y * 0.12, 0.0) * -1.0;         // figures lean a little, as LED ones do
		float fare = number(q - vec2(0.0405, 0.0), 0.0225, 2850, 4, 4);
		fare = max(fare, disc(q, vec2(0.0083, -0.0105), 0.0014));
		float ghost = number(q - vec2(0.0405, 0.0), 0.0225, 8888, 4, 4);
		base = vec3(0.02, 0.004, 0.002) + ghost * 0.012;
		glow = (fare * led * 1.5 + ghost * led * 0.02) * mix(0.35, 1.0, lit);
	}
	ALBEDO = base;
	EMISSION = glow;
	ROUGHNESS = 0.1;
	SPECULAR = 0.5;
}
