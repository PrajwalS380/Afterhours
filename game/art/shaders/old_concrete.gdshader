shader_type spatial;
// Old concrete, ground or wall (C-13): cement skin worn to the stones, hairline cracks that wander, oil and rain
// stains, slab joints on the ground, puddles that keep to the low spots.
// Building walls (`weathering` > 0, D-1262): damp rising from the ground with a pale salt line, a dirt streak under
// each floor's ledge (every 3 m), newer plaster patches.
#include "res://game/art/shaders/own_surface.gdshaderinc"

uniform vec3 cement : source_color = vec3(0.64, 0.58, 0.49);
uniform float cracked : hint_range(0.0, 1.0) = 0.6;
uniform float slab = 0.0;                          // m between joints; 0 = none
uniform float weathering = 0.0;

void fragment() {
	vec3 a;
	vec3 b;
	vec2 p = plane(a, b);
	bool upright = abs(wnorm.y) < 0.6;
	float px = length(fwidth(p));
	float near = 1.0 - smoothstep(0.002, 0.007, px);
	float mid_ = 1.0 - smoothstep(0.01, 0.05, px);
	float big = cloud(p * 0.045);
	float mid = cloud(p * 0.27 + 0.4);
	vec2 g1 = lean2(p * 0.9);
	vec2 g2 = lean(p * 7.0);
	vec2 g3 = lean(p * 19.0 + 0.3);
	vec3 col = cement * mix(0.42, 1.02, big * 0.45 + mid * 0.4 + (g2.x + 0.5) * 0.15);
	float bare = smoothstep(0.4, 0.62, mid * 0.6 + big * 0.2 + (g1.x + 0.5) * 0.2);   // the skin has gone: stones
	vec2 st = stones(p * 7.5);
	float stone = st.x * near;
	col = mix(col, mix(col * 0.78, mix(vec3(0.14, 0.12, 0.1), vec3(0.4, 0.36, 0.31), st.y), stone * 0.75), bare * 0.7);
	col *= 1.0 + (g2.y * 0.6 + g3.y * near) * 0.6 + (st.y - 0.5) * st.x * 0.16 * near;                            // sandy, uneven skin
	col *= 1.0 - smoothstep(0.13, 0.22, lean(p * 5.0 + 0.6).x) * 0.6 * near;                    // air holes
	float stain = smoothstep(0.45, 0.85, cloud(p * 0.11 + 0.77) + g2.x * 0.2);
	col *= mix(vec3(1.0), vec3(0.6, 0.58, 0.55), stain * 0.7);
	vec2 bent = p + g1 * 0.05 + g2 * 0.012;
	float crack = cracks(bent, 0.008 + 0.05 * mid * mid, px) * cracked;
	float lip = cracks(bent, 0.09, px) * cracked;                              // broken, dirty edges beside it
	col = mix(col, col * vec3(0.66, 0.6, 0.52), lip * (0.35 + 0.65 * smoothstep(-0.05, 0.12, g2.x)) * 0.8);
	col *= 1.0 - 0.88 * crack;
	float joint = 0.0;
	if (slab > 0.0 && !upright) {
		vec2 s = (0.5 - abs(fract(p / slab) - 0.5)) * slab;
		joint = line(min(s.x, s.y), 0.005, px);
		col *= (1.0 - 0.6 * joint) * mix(0.9, 1.08, h21(floor(p / slab)));
	}
	if (weathering > 0.0 && upright) {
		float along = p.x;
		float tide = 0.55 + 0.35 * cloud(vec2(along * 0.11, 0.3));
		float damp = smoothstep(tide, tide - 0.45, wpos.y);
		float salt = exp(-pow((wpos.y - tide) / 0.035, 2.0)) * mid_;
		col *= mix(vec3(1.0), vec3(0.6, 0.64, 0.56), damp * weathering) * (1.0 + 0.22 * salt * weathering);
		float below = 3.0 * (1.0 - fract(wpos.y / 3.0));
		float column = cloud(vec2(along * 0.9, floor(wpos.y / 3.0) * 0.37));
		float reach = 0.4 + 1.6 * column * column;
		float streak = smoothstep(0.02, 0.12, below) * (1.0 - smoothstep(reach * 0.4, reach, below)) * smoothstep(0.35, 0.8, column)
			* mix(0.55, 1.0, cloud(vec2(along * 7.0, wpos.y * 0.25))) * step(1.0, wpos.y);
		col *= 1.0 - 0.42 * streak * weathering;
		vec2 grid = vec2(along / 2.3, wpos.y / 1.7);
		float hc = h21(floor(grid));
		vec2 in_ = fract(grid) + g1 * 0.05;
		vec2 lo = vec2(0.1 + 0.3 * fract(hc * 7.1), 0.15 + 0.3 * fract(hc * 3.7));
		vec2 hi = lo + 0.33 + 0.2 * fract(hc * 13.3);
		float patch_ = step(hc, 0.14) * step(lo.x, in_.x) * step(in_.x, hi.x) * step(lo.y, in_.y) * step(in_.y, hi.y);
		col = mix(col, vec3(dot(col, vec3(0.333))) * vec3(1.08, 1.05, 1.0) * 1.12, patch_ * 0.7 * weathering);
	}
	col = tinted(col);
	float w = wetness * (upright ? 0.35 + 0.65 * cloud(vec2(p.x * 0.9, p.y * 0.08)) : 1.0);
	float pool = puddles > 0.0 && !upright ? smoothstep(0.62 - puddles * 0.2, 0.7 - puddles * 0.2, cloud(p * 0.06) + g1.x * 0.05) : 0.0;
	pool = max(pool, max(joint, crack) * wetness * 0.6);
	ALBEDO = col * (1.0 - 0.5 * porosity * w) * mix(1.0, 0.6, pool);
	ROUGHNESS = mix(mix(0.88 + g2.y * 0.2, 0.2, w * (1.0 - 0.45 * porosity)), 0.03, pool);
	METALLIC = metal;
	SPECULAR = 0.45;
	vec3 off = (a * g1.x + b * g1.y) * 0.22 + (a * g2.x + b * g2.y) * 0.5 * mid_ + (a * g3.x + b * g3.y) * mix(0.3, 0.9, bare) * near + (a * g2.x + b * g2.y) * 1.5 * lip * near;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * off * (1.0 - pool));
	AO = 1.0 - 0.6 * max(crack, joint);
}
