// D-3003: the Tez's meter, a modern dark panel lit from behind: big speed figures, a rev bar that climbs and turns red,
// the gear, fuel in bars, trip distance, and the lamps along its foot. One quad, one draw.
// UV = metres from its middle (0.128 x 0.066).
shader_type spatial;
render_mode cull_back;

instance uniform float kmh = 0.0;
instance uniform float revs = 0.0;       // 0..1
instance uniform float gear = 0.0;       // 0 = neutral
instance uniform float lit = 0.0;
instance uniform float turn = 0.0;       // 1 left, −1 right
instance uniform float trip = 0.0;       // km

#include "res://game/art/shaders/dial_parts.gdshaderinc"

float box(vec2 p, vec2 at, vec2 h) {
	vec2 d = abs(p - at) - h;
	float e = max(d.x, d.y);
	return 1.0 - smoothstep(-fwidth(e) * 0.5, fwidth(e) * 0.5 + 0.00001, e);
}

float arrow(vec2 p) {                                     // points to +x
	float head = max(abs(p.y) - (0.0042 - p.x) * 0.8, -p.x);
	float f = 1.0 - smoothstep(0.0, fwidth(head) + 0.00001, head);
	return max(f, box(p, vec2(-0.002, 0.0), vec2(0.0022, 0.0015)));
}

void fragment() {
	vec2 p = UV;
	vec3 white = vec3(0.85, 0.94, 1.0);
	vec3 ice = vec3(0.25, 0.75, 1.0);
	vec3 glow = vec3(0.006, 0.011, 0.018);
	// the rev bar: 24 slanted cells growing taller to the right, the last five red
	float x = (p.x + 0.058 - (p.y - 0.022) * 0.35) / 0.116;
	float cell = floor(x * 24.0);
	float tall = mix(0.004, 0.0085, clamp(x, 0.0, 1.0));
	float inside = step(0.0, x) * step(x, 1.0) * step(0.16, fract(x * 24.0)) * step(0.0165, p.y) * step(p.y, 0.0165 + tall);
	vec3 rc = cell > 18.5 ? vec3(1.0, 0.12, 0.06) : mix(ice, white, x);
	glow += inside * rc * (cell < revs * 24.0 ? 1.15 : 0.05);
	// speed, large; km/h as a small bar under it
	glow += number(p - vec2(0.0165, -0.0035), 0.0285, int(kmh + 0.5), 3, 1) * white * 1.2;
	glow += box(p, vec2(0.002, -0.0205), vec2(0.0145, 0.0005)) * ice * 0.5;
	// gear in its own frame on the left
	float frame = box(p, vec2(-0.0455, -0.003), vec2(0.0112, 0.0142)) - box(p, vec2(-0.0455, -0.003), vec2(0.0105, 0.0135));
	glow += frame * ice * 0.6;
	vec2 g = p - vec2(-0.0455, -0.003);
	if (gear > 0.5) {
		glow += digit(g / 0.019, int(gear + 0.5)) * white * 1.1;
	} else {                                              // N
		float n = max(max(bar(g, vec2(-0.0045, -0.008), vec2(-0.0045, 0.008), 0.0022), bar(g, vec2(0.0045, -0.008), vec2(0.0045, 0.008), 0.0022)), bar(g, vec2(-0.0045, 0.008), vec2(0.0045, -0.008), 0.0022));
		glow += n * vec3(0.15, 1.0, 0.35);
	}
	// fuel: six bars on the right with a small pump under them
	for (int i = 0; i < 6; i++) {
		glow += box(p, vec2(0.048, -0.0085 + float(i) * 0.0038), vec2(0.0055 + float(i) * 0.0004, 0.0013)) * (i < 4 ? ice : ice * 0.06);
	}
	vec2 f = p - vec2(0.048, -0.0165);
	glow += max(box(f, vec2(0.0), vec2(0.0021, 0.0032)) - box(f, vec2(0.0, 0.0014), vec2(0.0012, 0.0009)), bar(f, vec2(0.0034, 0.002), vec2(0.0034, -0.0024), 0.0007)) * white * 0.7;
	// foot: indicators at both ends, main beam, the trip in small figures
	float blink = step(0.5, fract(TIME * 1.45));
	vec3 green = vec3(0.1, 1.0, 0.25);
	glow += arrow(vec2(-(p.x + 0.057), p.y + 0.0268)) * green * (turn > 0.5 ? blink : 0.04);
	glow += arrow(p - vec2(0.057, -0.0268)) * green * (turn < -0.5 ? blink : 0.04);
	vec2 b = p - vec2(-0.034, -0.0268);
	float lamp = (1.0 - smoothstep(0.0024, 0.003, length(b * vec2(1.0, 0.8)))) * step(0.0, b.x);
	for (int i = 0; i < 3; i++) {
		lamp = max(lamp, box(b, vec2(-0.0028, -0.0018 + float(i) * 0.0018), vec2(0.0018, 0.0004)));
	}
	glow += lamp * vec3(0.15, 0.45, 1.0);
	glow += number(p - vec2(0.017, -0.0268), 0.0066, int(trip * 10.0) + 1274, 5, 4) * white * 0.55;
	ALBEDO = vec3(0.012, 0.013, 0.016);
	EMISSION = glow * lit;
	ROUGHNESS = 0.09;
	SPECULAR = 0.5;
}
