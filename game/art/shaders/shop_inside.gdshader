shader_type spatial;
render_mode unshaded, shadows_disabled;
// An open shop seen from the street (D-3008): one flat sheet in the doorway that shows a room behind it. The line of sight is
// followed into a box the size of the room, so shelves, walls and counter shift as you walk past, as in a real shop.
// UV = metres across (middle 0) and up from the floor; UV2.x = what it sells (whole part) and its own look (fraction), UV2.y = half the opening's width.
// COLOR.rgb = the lamp's colour, COLOR.a = brightness.
uniform float deep = 2.6;
uniform float high = 2.55;
uniform float power = 1.0;

varying vec3 wpos;
varying vec3 wn;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

// What a shop sells, by its number's whole part: 0 fish and ice, 1 hardware, 2 phones, 3 medicines, 4 tea, 5 bread.
// x = shelf height, y..z = narrowest and widest thing on it, w = how much the colours differ.
vec4 stock(int kind) {
	if (kind == 1) { return vec4(0.42, 0.10, 0.34, 0.35); }
	if (kind == 2) { return vec4(0.30, 0.09, 0.11, 0.9); }
	if (kind == 3) { return vec4(0.26, 0.07, 0.16, 0.45); }
	if (kind == 4) { return vec4(0.40, 0.17, 0.24, 0.25); }
	if (kind == 5) { return vec4(0.38, 0.16, 0.36, 0.12); }
	return vec4(0.5, 0.3, 0.5, 0.2);
}

vec3 stock_colour(int kind) {
	if (kind == 1) { return vec3(0.32, 0.34, 0.36); }
	if (kind == 2) { return vec3(0.25, 0.4, 0.7); }
	if (kind == 3) { return vec3(0.85, 0.88, 0.84); }
	if (kind == 4) { return vec3(0.42, 0.2, 0.07); }
	if (kind == 5) { return vec3(0.62, 0.34, 0.12); }
	return vec3(0.55, 0.62, 0.66);
}

// goods on shelves, seen square on: p in metres. `px` = how many metres one pixel covers there: things too small to see
// melt into the shelf's average colour instead of sparkling.
vec3 shelves(vec2 p, int kind, float id, float px) {
	vec4 k = stock(kind);
	vec3 own = stock_colour(kind);
	float row = floor(p.y / k.x);
	float y = fract(p.y / k.x) * k.x;
	float w = mix(k.y, k.z, hash(vec2(row, id)));
	float n = floor(p.x / w);
	float x = (fract(p.x / w) - 0.5) * w;
	float h = hash(vec2(n, row + id * 3.1));
	float tall = mix(0.45, 0.82, fract(h * 7.0)) * k.x * step(0.08, h);      // now and then a gap
	vec3 hue = 0.5 + 0.5 * cos(6.2832 * (fract(h * 13.0) + vec3(0.0, 0.33, 0.6)));
	vec3 col = mix(own, hue * dot(own, vec3(0.6)), k.w) * mix(0.55, 1.05, fract(h * 31.0));
	float inside = step(abs(x), w * 0.45) * step(0.025, y) * step(y, 0.025 + tall);
	float label = step(abs(y - 0.025 - tall * 0.45), tall * 0.2) * (kind == 5 ? 0.0 : (kind == 2 ? 0.0 : 0.6));
	col = mix(col, vec3(0.85, 0.8, 0.68) * mix(0.6, 1.0, fract(h * 5.0)), label);
	if (kind == 2) { col *= 1.0 + 1.6 * step(abs(x), w * 0.36) * step(0.04, y) * step(y, tall); }     // lit screens
	col *= 1.0 - 0.6 * smoothstep(0.2, 0.5, abs(x) / w);             // round edges
	vec3 back = own * 0.16 * smoothstep(k.x, 0.05, y);
	vec3 board = kind == 3 ? vec3(0.6, 0.62, 0.6) : vec3(0.34, 0.24, 0.14);
	vec3 fine = y < 0.025 ? board : mix(back, col, inside);
	vec3 mean = mix(back, own * 0.62, smoothstep(k.x * 0.95, k.x * 0.6, y));
	return mix(fine, mean, smoothstep(0.12, 0.45, px / w));
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	vec3 d = vec3(dot(v, right), v.y, max(-dot(v, n), 0.02));
	vec3 o = vec3(UV.x, UV.y, 0.0);
	float id = fract(UV2.x) * 40.0 + 1.0;
	int kind = int(UV2.x);
	float px = length(fwidth(UV)) + 0.0004;
	float hw = UV2.y + 0.35;                                        // the room is a little wider than its door
	float tx = ((d.x > 0.0 ? hw : -hw) - o.x) / (abs(d.x) < 0.001 ? 0.001 : d.x);
	float ty = ((d.y > 0.0 ? high : 0.0) - o.y) / (abs(d.y) < 0.001 ? 0.001 : d.y);
	float tz = deep / d.z;
	float t = min(tx, min(ty, tz));
	vec3 q = o + d * t;
	vec3 col;
	vec3 nrm;
	if (t == tz) {
		col = shelves(q.xy + vec2(5.0, 0.0), kind, id, px * 1.6);
		nrm = vec3(0.0, 0.0, -1.0);
	} else if (t == tx) {
		col = fract(id * 0.37) > 0.4 ? shelves(vec2(q.z + 9.0, q.y), kind, id + 4.0, px * 4.0) : vec3(0.5, 0.52, 0.42);
		nrm = vec3(-sign(d.x), 0.0, 0.0);
	} else if (d.y > 0.0) {
		col = vec3(0.5, 0.48, 0.44);
		nrm = vec3(0.0, -1.0, 0.0);
	} else {
		vec2 tile = floor(q.xz / 0.3);
		col = mix(vec3(0.32, 0.27, 0.22), vec3(0.16, 0.13, 0.12), mod(tile.x + tile.y, 2.0));
		nrm = vec3(0.0, 1.0, 0.0);
	}
	// the counter: a glass-topped box across two thirds of the shop, 0.7 m in
	float side = fract(id * 0.61) > 0.5 ? 1.0 : -1.0;
	float tc = 0.7 / d.z;
	vec3 c = o + d * tc;
	if (tc < t && c.y < 0.92 && c.x * side > -hw * 0.35) {
		q = c;
		nrm = vec3(0.0, 0.0, -1.0);
		col = c.y > 0.86 ? vec3(0.6, 0.55, 0.45) : (c.y > 0.4 ? shelves(vec2(c.x * 1.4 + 3.0, c.y * 1.25), kind, id + 9.0, px * 1.4) * 1.2 : vec3(0.3, 0.17, 0.09));
	}
	// one lamp on the ceiling, a third of the way in; walls throw its light back
	vec3 to = vec3(0.0, high - 0.12, deep * 0.4) - q;
	float d2 = dot(to, to);
	float lit = max(dot(nrm, to / sqrt(d2)), 0.0) * 2.0 / (0.5 + d2) + 0.28;
	vec3 outc = col * lit;
	// the tube itself
	if (t == ty && d.y > 0.0 && tc > 0.0) {
		vec2 tube = abs(vec2(q.x, q.z - deep * 0.4));
		outc = mix(outc, vec3(3.0), step(tube.x, 0.6) * step(tube.y, 0.035));
	}
	float away = length(wpos - CAMERA_POSITION_WORLD);
	ALBEDO = mix(outc, vec3(dot(outc, vec3(0.33))) * vec3(1.0, 0.92, 0.8), smoothstep(18.0, 60.0, away) * 0.6) * COLOR.rgb * COLOR.a * power;
}
