// The city a train runs through (D-1583). The buildings move, so nothing here may depend on world position: UV is in
// metres along and up each wall, UV2 = (kind, seed), COLOR = paint (alpha: how much a plain part glows).
// kind 0: plain painted part. kind 1: a wall of flats: framed windows with grilles, a room with depth behind the lit
// ones, curtains, damp and patched paint. kind 2: the small windows and doors of the low trackside houses.
shader_type spatial;

uniform float lit_energy = 1.0;       // 0 = this part of town has lost its power (D-1591)

varying vec3 wpos;
varying vec3 wnrm;
varying flat vec2 kind;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	kind = UV2;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	ROUGHNESS = 0.85;
	if (kind.x < 0.5) {
		ALBEDO = paint;
		EMISSION = paint * COLOR.a * 2.2 * lit_energy + paint * 0.02;
	} else {
		bool small = kind.x > 1.5;
		vec2 cell = small ? vec2(2.2, 2.7) : vec2(2.6, 3.1);
		vec2 win = small ? vec2(0.42, 0.45) : vec2(0.72, 0.62);          // half size
		vec2 id = floor(UV / cell);
		vec2 q = (fract(UV / cell) - vec2(0.5, 0.52)) * cell;
		vec2 aa = fwidth(UV) + 0.0005;
		float h = hash(id + kind.y);
		vec2 d = abs(q) - win;
		float pane = (1.0 - smoothstep(-aa.x, aa.x, d.x)) * (1.0 - smoothstep(-aa.y, aa.y, d.y));
		float surround = (1.0 - smoothstep(-aa.x, aa.x, d.x - 0.09)) * (1.0 - smoothstep(-aa.y, aa.y, d.y - 0.09)) - pane;
		// The wall: patched distemper, streaks under the sills, a floor band.
		float stain = noise2(UV * 0.35 + kind.y) * 0.5 + noise2(vec2(UV.x * 2.3, UV.y * 0.22) + kind.y) * 0.5;
		vec3 col = paint * (0.6 + 0.55 * stain);
		col *= mix(1.0, 0.72, step(abs(q.x), win.x) * step(q.y, -win.y) * step(0.45, h));
		if (!small) {
			float band = 1.0 - smoothstep(0.05, 0.05 + aa.y, abs(fract(UV.y / cell.y) * cell.y - 0.06));
			col = mix(col, paint * 1.25, band * 0.8);
		}
		col = mix(col, paint * 1.35 + 0.02, surround);
		// Behind the glass: a small room.
		vec3 ray = normalize(wpos - CAMERA_POSITION_WORLD);
		vec3 n = normalize(wnrm);
		vec3 along = abs(n.x) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		vec3 r = vec3(dot(ray, along), ray.y, max(-dot(ray, n), 0.05));
		vec2 back = q + r.xy / r.z * 2.6;
		bool wall_hit = abs(back.x) < cell.x * 0.5 && back.y < 1.25 && back.y > -1.4;
		vec3 room = wall_hit ? vec3(0.62, 0.55, 0.46) : (back.y >= 1.25 ? vec3(0.8) : vec3(0.34, 0.3, 0.26));
		room *= 1.0 - 0.55 * step(abs(back.x - 0.5 + h), 0.35) * step(back.y, 0.2);      // a cupboard, a sofa back
		vec3 tone = h > 0.9 ? vec3(0.7, 0.85, 1.0) : mix(vec3(1.0, 0.72, 0.4), vec3(1.0, 0.86, 0.62), fract(h * 7.0));
		float curtain = step(0.5, fract(h * 13.0)) * step(win.x * 0.35, abs(q.x));
		room = mix(room, vec3(0.6, 0.35, 0.25) * (0.7 + 0.3 * sin(q.x * 40.0)), curtain);
		float lit = step(0.64, h);
		float bars = clamp(1.0 - smoothstep(0.012, 0.012 + aa.x, abs(fract(q.x / 0.18) - 0.5) * 0.18), 0.0, 1.0) * clamp(1.4 - aa.x * 22.0, 0.0, 1.0);
		vec3 glass = vec3(0.02, 0.025, 0.035);
		ALBEDO = mix(col, glass, pane);
		ROUGHNESS = mix(0.88, 0.15, pane);
		EMISSION = lit_energy * room * tone * lit * pane * (1.0 - bars * 0.8) * 1.15 + col * 0.03 * (1.0 - pane) + vec3(0.012, 0.015, 0.025) * pane * (1.0 - lit);
	}
}
