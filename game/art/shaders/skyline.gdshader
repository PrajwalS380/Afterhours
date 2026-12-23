shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
// D-1567: the rest of the city behind the fences. Every face carries its own metres (UV = along, up) and its width, so
// window bays fit the wall exactly. COLOR.rgb = paint; COLOR.a = what the face is: 1 windows, 0.75 a balcony stack,
// 0.5 plain, 0.25 glass front, 0 a lamp (COLOR.rgb is then its light).
uniform vec3 moon_dir = vec3(0.452, 0.616, 0.6455);   // NightKit.moon_dir() (C-10)
uniform float power : hint_range(0.0, 1.0) = 1.0;

varying vec3 wn;
varying flat float seed;
varying flat float width;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	width = UV2.x;
	seed = UV2.y;
}

void fragment() {
	float kind = COLOR.a;
	if (kind < 0.1) {
		ALBEDO = COLOR.rgb * 3.0;
	} else {
		float face = hash(vec2(seed, floor(wn.x * 2.0 + 0.5) * 3.0 + floor(wn.z * 2.0 + 0.5) + 5.0));
		float moonlit = max(dot(wn, normalize(moon_dir)), 0.0);
		vec3 light = vec3(0.075, 0.085, 0.12) + vec3(0.13, 0.155, 0.21) * moonlit;
		light += vec3(0.17, 0.10, 0.055) * exp(-UV.y * 0.09);              // the street's glow climbs the first floors
		vec3 paint = COLOR.rgb;
		float px = max(fwidth(UV.x), fwidth(UV.y));                         // metres a pixel: fine lines fade before they shimmer
		float fine = 1.0 - smoothstep(0.25, 0.9, px);
		// rain stains under the parapet and down the wall
		float streak = hash(vec2(floor(UV.x * 1.3), seed)) * 0.5 + hash(vec2(floor(UV.x * 0.45), seed + 2.0)) * 0.5;
		paint *= 0.72 + 0.34 * streak * (0.6 + 0.4 * hash(vec2(floor(UV.y * 0.12), seed)));
		vec3 c = paint * light;
		if (kind > 0.2 && kind < 0.4 || kind > 0.6) {
			float glassy = 1.0 - step(0.4, kind);
			float stack = step(0.6, kind) * (1.0 - step(0.9, kind));
			float bays = max(floor(width / mix(3.3, 1.7, glassy) + 0.5), 1.0);
			vec2 g = vec2(UV.x / width * bays, UV.y / 3.1);
			vec2 id = floor(g);
			vec2 f = fract(g);
			float flat_id = floor(id.x / 2.0);                             // two bays a flat: its rooms are lit together
			float home = hash(vec2(flat_id + face * 91.0, id.y + seed * 7.0));
			float room = hash(vec2(id.x + face * 37.0, id.y * 1.7 + seed));
			float on = step(0.52, home) * step(0.42, room);
			float stairs = step(abs(id.x - floor(bays * 0.5)), 0.1) * step(0.55, face) * (1.0 - glassy);
			on = max(on, stairs);
			vec2 half_size = mix(mix(vec2(0.27, 0.24), vec2(0.40, 0.30), stack), vec2(0.45, 0.40), glassy);
			half_size.x = mix(half_size.x, 0.15, stairs);
			vec2 q = abs(f - vec2(0.5, 0.52));
			vec2 aa = vec2(px / width * bays, px / 3.1) * 0.7 + 0.01;
			float pane = (1.0 - smoothstep(half_size.x - aa.x, half_size.x + aa.x, q.x)) * (1.0 - smoothstep(half_size.y - aa.y, half_size.y + aa.y, q.y));
			// floor lines, sunshades and balcony fronts
			float slab = 1.0 - smoothstep(0.05, 0.05 + aa.y, f.y);
			c *= 1.0 + slab * 0.45 * fine;
			c *= 1.0 - 0.5 * fine * (1.0 - glassy) * smoothstep(half_size.y + 0.02, half_size.y + 0.05, f.y - 0.52) * (1.0 - smoothstep(0.88, 0.95, f.y)) * step(q.x, half_size.x + 0.05);
			if (stack > 0.5) {
				float front = 1.0 - smoothstep(0.30, 0.30 + aa.y, f.y);     // the parapet of each balcony, the dark opening above
				c = mix(paint * light * 0.28, paint * light * 1.25, front);
				pane *= 1.0 - front;
			}
			// what is behind the glass: tube-white or bulb-warm rooms, curtains drawn part way, a television's blue
			float t = hash(vec2(home * 53.0, room * 17.0));
			vec3 lamp = t < 0.62 ? vec3(1.0, 0.63, 0.3) : (t < 0.93 ? vec3(0.78, 0.92, 0.95) : vec3(0.35, 0.5, 1.0));
			float curtain = mix(1.0, 0.45, step(f.x, 0.5 + (room - 0.7) * 1.2) * fine);
			float level = 0.22 + 0.75 * hash(vec2(room * 71.0, home * 11.0));
			vec3 dark_glass = vec3(0.018, 0.022, 0.032) + vec3(0.05, 0.06, 0.085) * moonlit;
			vec3 lit = lamp * level * curtain * mix(1.0, 0.55, stack) * mix(1.0, 0.6, glassy);
			c = mix(c, mix(dark_glass, lit, on * power), pane);
		}
		ALBEDO = c;
	}
}
