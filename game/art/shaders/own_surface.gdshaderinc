// Shared by our own surfaces (C-13): world-aligned position, noise at several sizes, relief, rain. Everything is in
// metres, so it needs no UVs, never repeats visibly and fits merged boxes of any size. `noise_tex` = grey clouds
// (r), `slope_tex` = a normal map of fine grain (rg = which way it leans).
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slope_tex : filter_linear_mipmap_anisotropic, repeat_enable;
// Our own crack net (cells with bent edges, made at start-up): dark = on an edge. Big, it is cracks; small, stones.
uniform sampler2D crack_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // the same cells, each its own grey
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.0;
uniform float brightness = 1.0;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float wetness : hint_range(0.0, 1.0) = 0.8;
uniform float porosity : hint_range(0.0, 1.0) = 0.5;
uniform float puddles : hint_range(0.0, 1.0) = 0.0;

varying vec3 wpos;
varying vec3 wnorm;

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec2 h22(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float cloud(vec2 p) {
	return texture(noise_tex, p).r;
}

vec2 lean(vec2 p) {
	return texture(slope_tex, p).rg - 0.5;
}

// Two turned samples of different size: their sum has no period you can see.
vec2 lean2(vec2 p) {
	return lean(p) + 0.6 * lean(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 0.37 + 0.31);
}

// Stones packed in tar or cement: x = how much stone (0 between them), y = that stone's own grey. Two sizes, turned.
vec2 stones(vec2 p) {
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 1.7;
	vec2 big = vec2(smoothstep(0.05, 0.2, texture(crack_tex, p).r), texture(stone_tex, p).r);
	vec2 small = vec2(smoothstep(0.05, 0.25, texture(crack_tex, q).r) * 0.85, texture(stone_tex, q).r);
	return big.y > 0.55 ? big : small;
}

// Cracks: two turned nets, each in its own stretches, so the same crack never comes back in a row. `wide` in net units.
float cracks(vec2 p, float wide, float px) {
	float e = min(texture(crack_tex, p * 0.21).r + smoothstep(0.42, 0.56, cloud(p * 0.057 + 0.15)),
		texture(crack_tex, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 0.13 + 0.4).r + smoothstep(0.58, 0.44, cloud(p * 0.041 + 0.6)));
	return (1.0 - smoothstep(wide * 0.4, wide + px * 0.8, e)) * wide / (wide + px * 0.6);
}

// A thin line of half-width `w` metres at distance `d`: when it gets thinner than a pixel it fades, not flickers.
float line(float d, float w, float px) {
	return (1.0 - smoothstep(w, w + px, d)) * w / (w + px * 0.5);
}

// The plane this spot faces: p.x level along it, p.y up a wall or z on the ground; and the two world axes.
vec2 plane(out vec3 a, out vec3 b) {
	vec3 n = abs(wnorm);
	if (n.y >= n.x && n.y >= n.z) { a = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, 1.0); return wpos.xz; }
	if (n.x >= n.z) { a = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0); return wpos.zy; }
	a = vec3(1.0, 0.0, 0.0);
	b = vec3(0.0, 1.0, 0.0);
	return wpos.xy;
}

vec3 tinted(vec3 col) {
	return mix(col, dot(col, vec3(0.299, 0.587, 0.114)) * tint.rgb * 2.2, tint_amount) * brightness;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
