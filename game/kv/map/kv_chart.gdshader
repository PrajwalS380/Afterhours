shader_type canvas_item;
// The living map (S-22): the picture of the real island from above. Where it's clear is the sea, and that is made here: it
// moves, and breaks at the quay. Night and lamps are laid on it. The small one has a torn edge.
uniform sampler2D land : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 box;                 // x0, z0, wide, deep in metres
uniform vec2 mid;                 // the metre in the middle
uniform vec2 metres;              // how many are seen, wide and high
uniform float turn = 0.0;
uniform float torn = 0.0;         // 1: a torn piece, 0: the whole screen
uniform float storm = 0.0;
uniform float pale = 0.0;         // an island one has left
uniform float t = 0.0;
uniform vec4 lamps[36];           // x, z, how bright, metres
uniform int lamps_n = 0;

float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }

void fragment() {
	vec2 q = (UV - 0.5) * metres;
	float c = cos(turn), s = sin(turn);
	vec2 m = mid + vec2(c * q.x - s * q.y, s * q.x + c * q.y);
	vec2 uv = (m - box.xy) / box.zw;
	vec4 p = texture(land, uv);
	float in_it = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	float a = p.a * in_it;
	float near = textureLod(land, uv, 4.0).a * in_it;
	// the sea: deep, lighter where it's shallow, a broken line of foam that comes and goes
	float w = n(m * 0.16 + vec2(t * 0.10, t * 0.06)) * 0.6 + n(m * 0.45 - vec2(t * 0.16, t * 0.05)) * 0.4;
	vec3 sea = mix(vec3(0.020, 0.066, 0.092), vec3(0.055, 0.150, 0.175), smoothstep(0.0, 0.6, near) * 0.9 + (w - 0.5) * 0.35);
	sea += vec3(0.05, 0.08, 0.09) * smoothstep(0.66, 0.80, w);
	float foam = smoothstep(0.16 + 0.10 * sin(t * 0.8 + w * 9.0), 0.40, near) * smoothstep(0.40, 0.62, n(m * 1.1 + vec2(t * 0.2, -t * 0.12)));
	sea = mix(sea, vec3(0.42, 0.52, 0.55), foam * 0.55);
	// the island by night: blue, and still easy to read
	float grey = dot(p.rgb, vec3(0.30, 0.59, 0.11));
	vec3 ground = mix(vec3(grey), p.rgb, 0.80) * vec3(0.62, 0.74, 0.92) * 0.95;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < lamps_n; i++) {
		float d = length(m - lamps[i].xy) / lamps[i].w;
		glow += vec3(1.0, 0.56, 0.20) * lamps[i].z * exp(-d * d * 2.2);
	}
	ground = ground * (1.0 + glow * 0.75) + glow * 0.09;
	vec3 all = mix(sea + glow * 0.05, ground, a);
	// the edge of the known world fades
	vec2 e = min(uv, 1.0 - uv) * box.zw;
	all = mix(vec3(0.020, 0.062, 0.086), all, smoothstep(0.0, 9.0, min(e.x, e.y)) * in_it + (1.0 - in_it) * 0.0);
	float cloud = smoothstep(0.62 - 0.22 * storm, 0.95, n(m * 0.035 + vec2(t * 0.09, t * 0.03)) * 0.65 + n(m * 0.10 + vec2(t * 0.14, 0.0)) * 0.35) * storm;
	all = mix(all, vec3(0.16, 0.19, 0.22), cloud * 0.62);
	all = mix(all, vec3(dot(all, vec3(0.33))) * 0.8 + vec3(0.10, 0.11, 0.11), pale);
	float k = 1.0;
	if (torn > 0.0) {                 // a leaf torn from it: never a ring or a box
		vec2 r = (UV - 0.5) * 2.0;
		float ang = atan(r.y, r.x);
		float far = length(r) / (0.90 - 0.10 * n(vec2(ang * 1.7 + 9.0, 2.0)) - 0.045 * n(vec2(ang * 9.0 + 40.0, 5.0)));
		k = 1.0 - smoothstep(0.985, 1.0, far);
		float rim = smoothstep(0.925, 0.955, far);
		all = mix(all, vec3(0.80, 0.74, 0.62) * (0.72 + 0.28 * n(UV * 90.0)), rim);
		all *= 1.0 - 0.45 * smoothstep(0.70, 0.93, far) * (1.0 - rim);
	}
	COLOR = vec4(all, k * COLOR.a);
}
