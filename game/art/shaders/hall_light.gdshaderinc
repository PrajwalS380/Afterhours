// The tube lights of a hall, worked out per pixel (D-3012). The lamps hang on an even grid under the ceiling, so four of
// them are ever near: no light slots, no baked maps, and the same numbers light the walls, the floor and the furniture.
//   c    = place in the grid (one cell per lamp, lamps at .5), h = metres above the floor
//   n    = how many cells, cs = metres per cell, seed = this floor's own number
const float LAMP_H = 2.6;

float hall_hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 9173.17);
}

// 0 = dead, about 1 = burning; one in twenty flickers.
float hall_lamp(vec2 id, float seed) {
	float r = hall_hash(id + seed * 7.0);
	if (r < 0.24) { return 0.0; }
	if (r < 0.28) { return step(0.35, fract(sin(floor(TIME * 9.0) * 12.9 + seed) * 437.5)) * 0.9 + 0.08; }
	return 0.85 + 0.3 * hall_hash(id * 3.0 + seed);
}

vec3 hall_tint(float style, vec2 id, float seed) {
	if (style > 2.5 && style < 3.5) {                       // the club: magenta, violet, blue
		float r = hall_hash(id * 5.0 + seed);
		return r < 0.4 ? vec3(1.0, 0.12, 0.5) : (r < 0.7 ? vec3(0.4, 0.16, 1.0) : vec3(0.1, 0.4, 1.0));
	}
	if (style > 0.5 && style < 1.5) {                       // homes: some bulbs, some tubes
		return hall_hash(id * 5.0 + seed) < 0.6 ? vec3(1.0, 0.74, 0.46) : vec3(0.86, 0.96, 1.0);
	}
	if (style < 0.5) { return vec3(1.0, 0.86, 0.66); }      // godowns
	return vec3(0.9, 0.97, 1.0);
}

vec3 hall_light(vec2 c, float h, vec2 n, vec2 cs, vec3 nrm, float style, float seed) {
	vec2 b = floor(c - 0.5);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 id = b + vec2(float(i & 1), float(i >> 1));
		if (id.x < -0.5 || id.y < -0.5 || id.x > n.x - 0.5 || id.y > n.y - 0.5) { continue; }
		vec3 d = vec3((id.x + 0.5 - c.x) * cs.x, LAMP_H - h, (id.y + 0.5 - c.y) * cs.y);
		vec2 w = clamp(1.0 - d.xz * d.xz / (cs * cs), 0.0, 1.0);
		d.x -= clamp(d.x, -0.6, 0.6);
		float r2 = dot(d, d);
		float ndl = dot(nrm, d) / sqrt(r2 + 0.02);
		float direct = max(ndl, 0.0) / (0.5 + r2);
		sum += hall_tint(style, id, seed) * hall_lamp(id, seed) * (direct * 2.6 + 0.09) * w.x * w.y;
	}
	// the club's haze passes its colours round, so nobody stands there in pure black
	return style > 2.5 && style < 3.5 ? sum * 1.25 + vec3(0.2, 0.09, 0.3) : sum;
}
