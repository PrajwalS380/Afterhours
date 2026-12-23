shader_type spatial;
// Things that stand outside all year (C-12): drums, crates, bins, posts. Same vertex layout as part_finish.gdshader
// (COLOR, UV2 = metallic + roughness, UV = coat + grain), so a whole prop is one draw. The whole part of the grain
// says what the surface is, the rest how old it is (0 = new, 0.99 = finished):
//   0 plain · 1 painted steel · 2 galvanised steel · 3 bare rusty steel · 4 concrete · 5 paint on concrete
//   6/7/8 sawn timber with its grain along x/y/z · 9 moulded plastic · 10 thin plastic film · 11 tyre rubber
// Sizes are metres in the prop's own frame. The patterns shift with where a copy stands, so two drums side by side
// don't rust in the same places. Dirt splashes up from the ground; rain darkens, runs down and beads.
#include "res://game/art/shaders/rain_cover.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
global uniform float rain_amount;

varying vec3 obj_pos;
varying vec3 obj_n;
varying flat vec3 shift;

void vertex() {
	obj_pos = VERTEX;
	obj_n = NORMAL;
	vec2 at = floor(MODEL_MATRIX[3].xz * 10.0 + 0.5);
	shift = fract(sin(vec3(dot(at, vec2(12.99, 78.23)), dot(at, vec2(39.35, 11.13)), dot(at, vec2(73.16, 52.24)))) * 43758.5453);
}

void fragment() {
	vec3 col = COLOR.rgb;
	float metal = UV2.x;
	float rough = UV2.y;
	float coat = max(UV.x, 0.0);
	int kind = int(floor(UV.y));
	float age = fract(UV.y);

	vec3 an = abs(obj_n);
	vec2 p;                     // p.x level, p.y up (or z on flat faces)
	vec3 a;
	vec3 b;
	if (an.y > max(an.x, an.z)) { p = obj_pos.xz; a = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 0.0, 1.0); }
	else if (an.x > an.z) { p = obj_pos.zy; a = vec3(0.0, 0.0, 1.0); b = vec3(0.0, 1.0, 0.0); }
	else { p = obj_pos.xy; a = vec3(1.0, 0.0, 0.0); b = vec3(0.0, 1.0, 0.0); }
	vec2 s = p + shift.xy * 3.0;
	float up = obj_n.y;
	float side = 1.0 - smoothstep(0.3, 0.8, abs(up));
	float px = length(fwidth(obj_pos));
	float near = 1.0 - smoothstep(0.002, 0.007, px);

	// Three sizes of blotches: hand-wide, finger-wide, grains. The normal map's x and y stand in for noise.
	vec4 big = texture(grain_tex, s * 0.9);
	vec4 mid = texture(grain_tex, s * 3.1 + 0.31);
	vec4 small = texture(grain_tex, s * 11.0 + 0.77);
	float n = big.x * 0.45 + mid.y * 0.33 + small.x * 0.22;            // about 0.5, rarely outside 0.35..0.65
	float n2 = mid.x * 0.5 + small.y * 0.3 + big.y * 0.2;
	float where = texture(grain_tex, s * 0.27 + 0.6).x - 0.5;            // whole areas that weather worse: rust comes in families
	float run = texture(grain_tex, vec2(s.x * 6.0, s.y * 0.32)).x * 0.6 + texture(grain_tex, vec2(s.x * 17.0, s.y * 0.7)).y * 0.4;   // rain runs

	vec3 off = vec3(0.0);
	vec3 dn1 = dFdx(obj_n);                                             // how tightly it curves, 1/metres: edges and ribs
	vec3 dn2 = dFdy(obj_n);
	vec3 dp1 = dFdx(obj_pos);
	vec3 dp2 = dFdy(obj_pos);
	float bend = max(dot(dn1, dp1) / max(dot(dp1, dp1), 1e-10), dot(dn2, dp2) / max(dot(dp2, dp2), 1e-10));
	float edge = smoothstep(25.0, 140.0, bend) * (1.0 - smoothstep(0.01, 0.03, px));

	const vec3 RUST = vec3(0.105, 0.042, 0.016);
	const vec3 RUST_NEW = vec3(0.22, 0.09, 0.028);
	if (kind == 1) {
		// Sun-dulled paint; chips on the edges and in patches that grow with age, each with a rusty rim and a run below it
		col = mix(col, vec3(dot(col, vec3(0.33))) * 1.15 + 0.012, age * 0.3) * mix(0.8, 1.13, big.y * 0.6 + small.y * 0.4);
		float t = n * 0.8 + big.y * 0.2 + where * 0.34 + edge * 0.13 * age + (1.0 - smoothstep(0.0, 0.2, obj_pos.y + (mid.x - 0.5) * 0.3)) * 0.1 * age;
		float cut = mix(0.73, 0.6, age);
		float gone = smoothstep(cut, cut + 0.012, t);
		float rim = smoothstep(cut - 0.03, cut, t) * (1.0 - gone);
		float below = smoothstep(cut - 0.1, cut + 0.02, big.x * 0.45 + mid.y * 0.33 + 0.11) * smoothstep(0.52, 0.64, run) * side;
		col = mix(col, RUST_NEW * 0.9, max(rim * 0.75, below * age * 0.6));
		col = mix(col, mix(RUST, RUST_NEW, small.y * n2 * 1.6), gone);
		rough = mix(mix(rough, 0.62, age * 0.6) + (n2 - 0.5) * 0.4, 0.92, max(gone, rim * 0.6));
		metal *= 1.0 - max(gone, rim);
		coat *= (1.0 - age) * (1.0 - gone);
		off += (a * (mid.x - 0.5) + b * (mid.y - 0.5)) * 0.05 + (a * (small.x - 0.5) + b * (small.y - 0.5)) * gone * 0.9 * near;
	} else if (kind == 2) {
		// Hot-dip zinc: dull crystals a couple of centimetres wide, white bloom, rust through it when it is old
		vec2 c = s * 46.0;
		vec2 id = floor(c);
		float h = fract(sin(dot(id + floor(small.xy * 2.4), vec2(12.98, 78.2))) * 43758.5);
		col *= mix(1.0, 0.86 + 0.26 * h, near) * mix(0.82, 1.12, big.y);
		col = mix(col, vec3(0.42, 0.43, 0.43), smoothstep(0.54, 0.66, n2) * 0.4);
		float cut = mix(0.74, 0.535, age);
		float t = n + where * 0.36 + edge * 0.08 * age + (1.0 - smoothstep(0.0, 0.2, obj_pos.y + (mid.x - 0.5) * 0.3)) * 0.08 * age;
		float gone = smoothstep(cut, cut + 0.03, t);
		float below = smoothstep(cut - 0.07, cut + 0.03, t) * smoothstep(0.5, 0.62, run) * side;
		col = mix(col, mix(RUST, RUST_NEW, mid.y * 1.2), max(gone, below * 0.7 * age));
		rough = mix(rough + (h - 0.5) * 0.12 * near + (n2 - 0.5) * 0.3, 0.92, gone);
		metal *= 1.0 - max(gone, below * 0.5);
		off += (a * (small.x - 0.5) + b * (small.y - 0.5)) * mix(0.08, 0.8, gone) * near;
	} else if (kind == 3) {
		col = mix(col, mix(RUST, RUST_NEW, clamp(n2 * 2.4 - 0.7, 0.0, 1.0)), 0.35 + age * 0.6);
		rough = mix(rough, 0.92, age);
		metal *= 1.0 - age * 0.9;
		off += (a * (small.x - 0.5) + b * (small.y - 0.5)) * 0.8 * near;
	} else if (kind == 4 || kind == 5) {
		// Cast concrete: air holes, stones showing where it broke, soot and green in the runs; paint worn off the high spots
		float hole = smoothstep(0.655, 0.69, small.x) * near;
		vec4 grit = texture(grain_tex, s * 34.0 + 0.13);
		vec3 bare = vec3(0.3, 0.262, 0.205) * mix(0.66, 1.18, big.y * 0.4 + mid.x * 0.35 + grit.x * 0.25);
		float broke = smoothstep(0.3, 0.75, edge + (n - 0.5) * 3.0);
		bare = mix(bare, mix(vec3(0.24, 0.215, 0.185), vec3(0.42, 0.39, 0.35), smoothstep(0.45, 0.6, grit.y)), broke * 0.7);
		if (kind == 5) {
			float splash = 1.0 - smoothstep(0.05, 0.42, obj_pos.y + (big.x - 0.5) * 0.5);
			float t = big.x * 0.5 + mid.y * 0.3 + small.y * 0.13 + grit.x * 0.07 + where * 0.4 + edge * 0.2 + splash * 0.09 * (0.5 + age);
			float cut = mix(0.7, 0.55, age);
			float gone = smoothstep(cut, cut + 0.014, t);
			float thin = smoothstep(cut - 0.09, cut, t) * 0.45;           // worn thin before it goes
			vec3 faded = mix(col, vec3(dot(col, vec3(0.33))) + 0.03, 0.12 + 0.3 * age) * mix(0.68, 1.1, big.y * 0.5 + mid.x * 0.3 + grit.y * 0.2);
			col = mix(faded, bare, max(gone, thin));
			off += (a * (small.x - 0.5) + b * (small.y - 0.5)) * 0.35 * near;
		} else {
			col = bare * (col / 0.3);
		}
		col = mix(col, vec3(0.055, 0.06, 0.042), smoothstep(0.52, 0.68, run) * side * (0.25 + 0.45 * age));
		col *= 1.0 - hole * 0.6;
		rough = 0.9 - (kind == 5 ? 0.12 : 0.0);
		off += (a * (grit.x - 0.5) + b * (grit.y - 0.5)) * 0.55 * near + (a * (mid.x - 0.5) + b * (mid.y - 0.5)) * 0.28;
	} else if (kind >= 6 && kind <= 8) {
		// Sawn planks: long fibres, knots, end grain, grey from sun and salt
		int along = kind - 6;
		vec3 q = obj_pos + shift * 2.0;
		vec2 f = along == 0 ? vec2(q.x, q.y + q.z) : (along == 1 ? vec2(q.y, q.x + q.z) : vec2(q.z, q.x + q.y));
		float cut_end = along == 0 ? an.x : (along == 1 ? an.y : an.z);
		vec3 dir = along == 0 ? vec3(1.0, 0.0, 0.0) : (along == 1 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0));
		float plank = texture(grain_tex, vec2(f.x * 0.05 + floor(f.y * 9.0) * 0.37, 0.2)).x;
		float bow = texture(grain_tex, vec2(f.x * 0.7, f.y * 2.4)).x - 0.5;
		float ring = 0.5 + 0.5 * sin((f.y + bow * 0.16) * 210.0);
		float fibre = texture(grain_tex, vec2(f.x * 1.1, f.y * 31.0)).x;
		float crack = smoothstep(0.63, 0.7, texture(grain_tex, vec2(f.x * 0.55, f.y * 13.0 + 0.4)).y);
		float knot = smoothstep(0.69, 0.76, texture(grain_tex, vec2(f.x * 1.5, f.y * 2.6) + 0.21).x);
		vec3 grey = vec3(dot(col, vec3(0.36))) * vec3(1.0, 0.98, 0.94);
		col = mix(col, grey, age * 0.6) * mix(0.34, 1.35, smoothstep(0.3, 0.72, ring * 0.24 * near + 0.05 + fibre * 0.45 + plank * 0.26));
		col *= 1.0 - max(crack * 0.65 * (0.4 + age), knot * 0.55);
		if (cut_end > 0.8) {
			col = COLOR.rgb * mix(0.4, 0.85, 0.5 + 0.5 * sin(length(fract(obj_pos.xy * 7.0 + obj_pos.z * 7.0) - 0.5) * 60.0) * near);
		}
		vec3 cross_dir = normalize(cross(obj_n, dir) + 1e-4);
		off += cross_dir * ((fibre - 0.5) * 0.9 + crack * 0.35) * near;
		rough = 0.82 + (n2 - 0.5) * 0.2;
	} else if (kind == 9) {
		// Moulded plastic left in the sun: chalky on top, scuffed pale on the edges, dirt in fine scratches
		vec3 pale = mix(col, vec3(dot(col, vec3(0.33))) + 0.1, 0.45);
		col = mix(col, pale, age * (0.25 + 0.4 * max(up, 0.0)) + edge * 0.3 * age);
		float scratch = smoothstep(0.64, 0.71, texture(grain_tex, vec2(s.x * 2.2 + s.y * 9.0, s.y * 3.0 - s.x * 30.0)).x) * near;
		col = mix(col, pale * 1.15, scratch * 0.35 * (0.3 + age));
		col *= mix(1.0, mix(0.62, 1.08, n2 * 0.6 + big.y * 0.4), 0.3 + 0.6 * age);
		rough = clamp(rough + age * 0.3 + (mid.x - 0.5) * 0.3, 0.12, 0.95);
		off += (a * (small.x - 0.5) + b * (small.y - 0.5)) * 0.12 * near;
	} else if (kind == 10) {
		// Bin-bag film: creases pulled tight toward the knot, sharp small highlights
		vec2 e = vec2(atan(obj_pos.z, obj_pos.x) * 0.55 + shift.x, obj_pos.y * 0.9);
		vec2 g = texture(grain_tex, e * vec2(4.2, 1.1)).xy - 0.5;
		vec2 g2 = texture(grain_tex, s * 6.0 + g * 0.35).xy - 0.5;
		vec2 g3 = texture(grain_tex, s * 17.0 + g2 * 0.4).xy - 0.5;
		off += (a * (g.x * 3.4 + g2.x * 1.5 + g3.x * 0.3 * near) + b * (g.y * 2.4 + g2.y * 1.5 + g3.y * 0.3 * near));
		rough = 0.13 + abs(g2.x) * 0.3 + smoothstep(0.55, 0.7, n) * 0.15;
		col += vec3(0.03, 0.028, 0.024) * smoothstep(0.5, 0.62, n2) * age;
	} else if (kind == 11) {
		// Old rubber: grey with dust where it is not rubbed, hair cracks round it
		float r = length(obj_pos.xy);
		col = mix(col, vec3(0.085, 0.08, 0.072), smoothstep(0.42, 0.62, n2) * (0.2 + 0.6 * age) + max(up, 0.0) * 0.25 * age);
		float c = smoothstep(0.66, 0.72, texture(grain_tex, vec2(r * 60.0, atan(obj_pos.y, obj_pos.x) * 2.0)).x) * near * age;
		col *= 1.0 - c * 0.5;
		rough = 0.86 + (n - 0.5) * 0.4;
		off += (a * (small.x - 0.5) + b * (small.y - 0.5)) * 0.4 * near;
	} else if (age > 0.001) {
		off += (a * (small.x - 0.5) + b * (small.y - 0.5)) * age * 0.7 * near;
	}

	// What the street throws at it: dried mud splashed up the lowest hand's width, dust on anything flat
	float mud = (1.0 - smoothstep(0.0, 0.2, obj_pos.y + (mid.x - 0.5) * 0.28)) * smoothstep(0.3, 0.62, small.x * 0.5 + big.x * 0.5) * 0.75;
	float dust = smoothstep(0.6, 0.95, up) * smoothstep(0.36, 0.62, n2) * 0.35 * (0.35 + age);
	float dirt = clamp(mud + dust, 0.0, 0.85);
	if (kind == 10) dirt *= 0.3;
	col = mix(col, vec3(0.092, 0.079, 0.062), dirt);
	rough = mix(rough, 0.93, dirt);
	metal *= 1.0 - dirt;
	coat *= 1.0 - dirt;

	// Rain
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = rain_amount > 0.01 ? rain_amount * (1.0 - rain_covered(wp)) : 0.0;
	if (w > 0.01) {
		float soak = (kind >= 3 && kind <= 8) ? 1.0 : 0.4;           // concrete, timber and rust drink it, paint doesn't
		col *= 1.0 - 0.42 * w * soak;
		float sheet = smoothstep(0.47, 0.56, run) * side + smoothstep(0.5, 0.9, up);
		rough = mix(rough, 0.13, w * clamp(sheet, 0.0, 1.0) * mix(0.9, 0.6, soak));
		rough = mix(rough, 0.35, w * 0.5);
		off += a * (run - 0.5) * 0.5 * side * w * near;
	}

	ALBEDO = max(col, vec3(0.0));
	METALLIC = clamp(metal, 0.0, 1.0);
	ROUGHNESS = clamp(rough, 0.06, 1.0);
	SPECULAR = 0.45;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.12;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * off));
}
