shader_type spatial;
// Old city asphalt (C-13): stones in tar, worn pale in patches, dug-up places closed again with tar seams, wandering
// cracks, oil, and puddles in the low spots that go still and dark like a mirror.
#include "res://game/art/shaders/own_surface.gdshaderinc"

void fragment() {
	vec3 a;
	vec3 b;
	vec2 p = plane(a, b);
	float px = length(fwidth(p));
	float near = 1.0 - smoothstep(0.002, 0.007, px);
	float mid_ = 1.0 - smoothstep(0.012, 0.05, px);
	float big = cloud(p * 0.031);
	float mid = cloud(p * 0.19 + 0.6);
	vec2 g1 = lean2(p * 0.7);
	vec2 g2 = lean(p * 8.0);
	vec2 g3 = lean(p * 23.0 + 0.2);
	vec2 st = stones(p * 10.0);
	float stone = st.x * near;
	float shade = clamp(st.y * 1.5 - 0.25, 0.0, 1.0);                        // each stone its own grey, a few almost white
	vec3 tar = vec3(0.036, 0.036, 0.038) * mix(0.7, 1.35, mid * 0.6 + big * 0.4);
	vec3 rock = mix(vec3(0.022, 0.022, 0.021), mix(vec3(0.25, 0.25, 0.24), vec3(0.24, 0.2, 0.16), fract(st.y * 7.0)), shade * shade);
	float worn = smoothstep(0.35, 0.65, big * 0.6 + mid * 0.4);
	vec3 col = mix(mix(tar, vec3(0.082, 0.08, 0.074), mix(0.6, 0.85, worn) * (1.0 - near * 0.7)), rock, stone * mix(0.6, 0.95, worn));
	vec2 room = vec2(3.7, 5.3);                                               // where the road was dug up and closed
	float hc = h21(floor(p / room));
	vec2 in_ = (fract(p / room) - 0.5) * room + g1 * 0.05;
	float e = max(abs(in_.x) - 0.4 - hc * 5.0, abs(in_.y) - 0.7 - fract(hc * 9.0) * 1.4);
	float has = step(hc, 0.2);
	col = mix(col, col * 0.62, has * (1.0 - smoothstep(-0.01, 0.0, e)));
	float seam = has * line(abs(e + g2.x * 0.03), 0.013, px);
	float crack = cracks(p * 0.6 + g1 * 0.05 + g2 * 0.012, 0.008 + 0.03 * mid * mid, px);
	col = mix(col, vec3(0.012), max(seam * 0.85, crack * 0.8));
	float oil = smoothstep(0.6, 0.85, cloud(p * 0.29 + 0.13));
	col = tinted(col * (1.0 - 0.45 * oil));
	float w = wetness * mix(0.6, 1.0, cloud(p * 0.12));
	float pool = puddles > 0.0 && abs(wnorm.y) > 0.6 ? smoothstep(0.64 - puddles * 0.2, 0.74 - puddles * 0.2, cloud(p * 0.06) + g1.x * 0.04) : 0.0;
	ALBEDO = col * (1.0 - 0.5 * porosity * w) * mix(1.0, 0.55, pool);
	ROUGHNESS = mix(mix(0.86 - 0.2 * oil - 0.25 * seam, 0.2, w * (1.0 - 0.45 * porosity)), 0.02, pool);
	SPECULAR = 0.5;
	vec3 off = (a * g1.x + b * g1.y) * 0.12 + (a * g2.x + b * g2.y) * 0.55 * mid_ + (a * g3.x + b * g3.y) * 0.8 * near + (a * (st.y - 0.5) + b * (fract(st.y * 5.0) - 0.5)) * 0.35 * near;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * off * (1.0 - pool) * (1.0 - 0.6 * seam));
	AO = 1.0 - 0.5 * crack;
}
