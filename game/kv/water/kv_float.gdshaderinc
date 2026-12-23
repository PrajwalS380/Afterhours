// Things on the water (K-21). All of them are one mesh: each corner knows the thing it belongs to.
// a: x and z of its middle, how deep it lies in the water, a number of its own.  b: the ground below it, how far it drifts,
// when it's there (0 while water is there and where it leaves it, 1 only after the flood, 2 only while it swims).
uniform highp float water_clock = 0.0;
uniform float flood_was = -9.0;
uniform float after = 0.0;
#include "res://game/kv/water/kv_flood.gdshaderinc"

void float_on(inout highp vec3 v, inout vec3 n, inout vec3 t, inout vec3 b_, vec4 a, vec4 b) {
	float swims = smoothstep(-0.02, 0.05, level - b.x - a.z);        // 1: it has water enough under it
	highp float when = water_clock * (0.05 + 0.03 * a.w);
	highp vec2 mid = a.xy + b.y * swims * vec2(sin(when + a.w * 40.0), sin(when * 0.73 + a.w * 17.0));
	vec3 w = wave_at(mid, level - b.x) * swims;
	float turn = (sin(when * 0.8 + a.w * 9.0) * 0.9 * min(b.y * 3.0, 1.0)) * swims;
	float c = cos(turn);
	float s = sin(turn);
	mat3 r = mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c));
	v = r * v;
	n = r * n;
	t = r * t;
	b_ = r * b_;
	v.y += dot(v.xz, w.yz) * 0.7;                                     // it leans with the wave
	n = normalize(n - vec3(w.y, 0.0, w.z) * 0.7 * n.y);
	float y = max(level - a.z + w.x, b.x);
	float there = b.z > 1.5 ? step(2.27, level) : b.z > 0.5 ? after : step(b.x + a.z, flood_was);    // it came with the water
	v = (v + vec3(mid.x, y, mid.y)) * there;
}
