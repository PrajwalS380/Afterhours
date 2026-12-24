shader_type canvas_item;
// Frost from the edges, a dark heartbeat, a push from one side, and eyelids. Only alpha: no copy of the screen is read.
uniform float now = 0.0;
uniform float cold = 0.0;
uniform float weak = 0.0;
uniform float beat_at = -9.0;
uniform vec2 push = vec2(0.0);
uniform float lids = 0.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 u = UV * 2.0 - 1.0;
	float edge = max(abs(u.x) * 1.0, abs(u.y)) * 0.55 + length(u) * 0.42;
	vec2 w = UV * vec2(2.2, 1.0);
	float ice = abs(n(w * 14.0) - n(w * 31.0 + 7.0)) + 0.45 * n(w * 70.0);
	float f = smoothstep(1.18 - 0.42 * cold, 1.30, edge + 0.22 * ice * cold) * cold;
	vec3 c = mix(vec3(0.42, 0.56, 0.68), vec3(0.82, 0.92, 1.0), ice);
	float a = f * (0.25 + 0.6 * ice);
	float b = weak * smoothstep(0.55, 1.15, edge) * (0.45 + 0.4 * exp(-6.0 * max(now - beat_at, 0.0)));
	c = mix(c, vec3(0.02, 0.01, 0.015), b / max(a + b, 0.001));
	a = max(a, b);
	float p = length(push) * smoothstep(0.35, 1.1, dot(u, normalize(push + vec2(0.0001))));
	c = mix(c, vec3(0.75, 0.80, 0.85), p);
	a = max(a, 0.5 * p);
	float gap = (1.0 - lids) * 1.25;
	float shut = smoothstep(gap - 0.10, gap + 0.02, abs(u.y) + 0.22 * u.x * u.x) * step(0.001, lids);
	COLOR = vec4(mix(c, vec3(0.0), shut), max(a, shut));
}
