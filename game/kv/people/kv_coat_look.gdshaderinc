// Waxed cotton (the coat): dull and dusty when dry; in the rain it shines, with drops that stand and drops that run.
#include "res://game/kv/people/kv_pale.gdshaderinc"
global uniform float kv_clock;             // stands at 3:17
uniform vec3 dye : source_color = vec3(0.1);
uniform float wet : hint_range(0.0, 1.0) = 0.0;

float coat_hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float coat_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(coat_hash(i), coat_hash(i + vec2(1, 0)), f.x), mix(coat_hash(i + vec2(0, 1)), coat_hash(i + vec2(1, 1)), f.x), f.y);
}

// Drops: xy = slope, z = how much of a drop is here. `m` in metres, y down.
vec3 coat_drops(vec2 m, float much, float near) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float size = i == 0 ? 0.0065 : 0.011;
		vec2 g = m / size + float(i) * 7.3;
		g.y += i == 1 ? floor(kv_clock * 0.7 + coat_hash(floor(g.xx)) * 9.0) * 0.37 : 0.0;      // the big ones jump down
		vec2 c = floor(g);
		float r = 0.10 + 0.26 * coat_hash(c + 3.1);
		vec2 to = fract(g) - 0.5 - (vec2(coat_hash(c), coat_hash(c + 9.7)) - 0.5) * 0.45;
		to.y *= 0.8;
		float d = length(to) / r;
		float here = step(coat_hash(c + 5.5), much * 0.75) * smoothstep(1.0, 0.75, d);
		sum += vec3(to / r * here * 0.45, here);
	}
	return sum * near;
}
