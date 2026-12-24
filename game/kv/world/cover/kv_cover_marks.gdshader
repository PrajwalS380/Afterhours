shader_type spatial;
// What bullets leave behind (K-33): one flat piece for each hole, all in one draw. UV: 0 to 1 across the piece.
// INSTANCE_CUSTOM: kind (and two ends), how wide the piece is in metres, its own number, two more ends (KvCover._ends).  COLOR: the surface it sits in.
//   0 wood, a hole     1 wood, a board broken out   2 tin, a hole      3 tin, torn open
//   4 plaster, a hole  5 plaster fallen off         6 brick, a hole    7 bricks broken out
//   8 stone, a chip    9 cloth, a hole              10 something glazed, a chip
// Depth is only drawn: the eye's direction moves the bottom of the hole against its rim, so its walls show.
// KV_PLATE: only kind 5, the big places where plaster fell off: solid, with a hard edge, in a draw of their own.
#ifdef KV_PLATE
render_mode shadows_disabled, cull_back;
#else
render_mode blend_mix, depth_draw_never, shadows_disabled, cull_back;
#endif
uniform sampler2D brick_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_form : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
#include "res://game/kv/light/kv_fog.gdshaderinc"

varying flat vec4 mark;
varying flat vec4 limits;                    // how far the surface goes on: left, right, down, up, 1 = to the edge of the piece
varying vec3 own;
varying highp vec3 place;
varying vec3 along;
varying vec3 high;
varying vec3 away;
varying vec3 eye_way;                      // to the eye, in the piece's own axes: x along the grain, y up, z out of the wall

float dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), t.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), t.x), t.y);
}

// A ragged edge: a circle's radius that jumps from corner to corner, as things that break do.
float ragged(vec2 p, float corners, float much, float n) {
	float a = atan(p.y, p.x) / TAU + 0.5;
	float k = a * corners;
	float i = floor(k);
	float r0 = dice(vec2(mod(i, corners), n));
	float r1 = dice(vec2(mod(i + 1.0, corners), n));
	return 1.0 + much * (mix(r0, r1, fract(k)) - 0.5) * 2.0;
}

void vertex() {
	mark = INSTANCE_CUSTOM;
	int code = int(mark.x + 0.5);
	int more = int(mark.w + 0.5);
	mark.x = float(code % 16);
	limits = (vec4(float((code / 16) % 8), float((code / 128) % 8), float(more % 8), float((more / 8) % 8)) + 1.0) / 8.0;
	own = COLOR.rgb;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = CAMERA_POSITION_WORLD - place;
	eye_way = vec3(dot(to, normalize(MODEL_MATRIX[0].xyz)), dot(to, normalize(MODEL_MATRIX[1].xyz)), dot(to, normalize(MODEL_MATRIX[2].xyz)));
	along = normalize((VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[0].xyz), 0.0)).xyz);
	high = normalize((VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[1].xyz), 0.0)).xyz);
	away = normalize((VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[2].xyz), 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(place + normalize(to) * (0.003 + 0.0012 * length(to)), 1.0));      // never below the wall it lies on
}

// How far inside the hole (m, below 0) this point lies.
float hole(int kind, vec2 p, float r, float n) {
	if (kind == 0) {                                           // round, a little longer along the grain
		return length(p * vec2(0.8, 1.0)) - 0.0065 * ragged(p, 7.0, 0.25, n);
	} else if (kind == 1) {                                    // a board: straight along the grain, splintered at both ends
		float teeth = soft(vec2(p.y * 160.0, n)) * 0.55 + soft(vec2(p.y * 420.0, n + 3.0)) * 0.25;
		float ends = abs(p.x) - r * (0.88 - 0.42 * teeth);
		return max(ends, abs(p.y + 0.004 * sin(p.x * 30.0 + n)) - r * 0.27 - 0.006 * soft(vec2(p.x * 45.0, n)));
	} else if (kind == 2) {
		return length(p) - 0.0095 * ragged(p, 9.0, 0.22, n);
	} else if (kind == 3) {                                    // three or four tongues bent out
		float a = atan(p.y, p.x) + n * 6.0;
		float star = 0.42 + 0.58 * pow(abs(cos(a * 2.0 + 0.5 * sin(a))), 1.6);
		return length(p) - r * 0.62 * star * ragged(p, 13.0, 0.15, n);
	} else if (kind == 4) {
		return length(p) - 0.008 * ragged(p, 8.0, 0.3, n);
	} else if (kind == 6) {
		return length(p) - 0.009 * ragged(p, 8.0, 0.35, n);
	} else if (kind == 7) {                                    // whole bricks: rows of 85 mm, each a brick wide, half a brick apart
		float row = floor(p.y / 0.085 + 0.5);
		vec2 q = vec2(p.x - (mod(abs(row), 2.0) * 0.11 - 0.055), p.y - row * 0.085);
		float half_ = abs(row) < 0.5 ? 0.115 + 0.05 * floor(dice(vec2(n, 3.0)) * 2.0) : (dice(vec2(n, row)) < 0.55 || r > 0.24 ? 0.055 + 0.05 * floor(dice(vec2(n, row + 7.0)) * 2.0) : -1.0);
		if (abs(row) > 1.5) {
			return 1.0;
		}
		return max(abs(q.x) - half_ - 0.018 * (soft(vec2(p.y * 90.0, n + row)) - 0.5), abs(q.y) - 0.041 + 0.006 * soft(vec2(p.x * 60.0, n)));
	} else if (kind == 9) {
		return length(p * vec2(1.0, 0.7)) - 0.006 * ragged(p, 9.0, 0.35, n);
	}
	return 1.0;
}

void fragment() {
#ifdef KV_PLATE
	const int kind = 5;
#else
	int kind = int(mark.x + 0.5);
#endif
	float wide = mark.y;
	float n = floor(mark.z * 97.0) + 1.0;
	vec2 p = (UV - 0.5) * vec2(wide, -wide);
	float r = wide * 0.5;
	vec2 past = max(-limits.xz * r - p, p - limits.yw * r);
	if (max(past.x, past.y) > 0.0) {
		discard;
	}
	float d = length(p);
	float dot_m = max(length(fwidth(p)), 1e-5);
	float blur = max(dot_m, 0.0006);
	vec3 g = texture(grain_tex, p * 3.0 + mark.z).rgb;
	vec3 fine = texture(grain_tex, p * 21.0 + mark.z * 7.0).rgb;
	float near = 1.0 - smoothstep(0.002, 0.008, dot_m);
	vec3 c = own;
	float alpha = 0.0;
	float rough = 0.95;
	float metal = 0.0;
	float porous = 0.6;
	vec2 slope = vec2(0.0);                                    // of the ground here: which way it leans
	float deep = kind == 7 ? 0.10 : (kind == 1 || kind == 3 || kind == 0 || kind == 2 || kind == 9 ? 0.02 : 0.035);
	vec2 in_ = -eye_way.xy / max(eye_way.z, 0.25 * length(eye_way));       // where the look goes on below the surface, per metre of depth
	float h = hole(kind, p, r, n);
	vec2 out_ = d > 1e-4 ? p / d : vec2(0.0, 1.0);

#ifndef KV_PLATE
	if (kind == 0) {                                           // raw wood torn up along the grain
		float fibres = soft(vec2(p.y * 520.0, n)) * 0.6 + soft(vec2(p.y * 1300.0, n + 5.0)) * 0.4;
		float reach = r * (0.25 + 0.75 * fibres) * exp(-p.y * p.y / 0.00011);
		alpha = smoothstep(reach, reach * 0.55, abs(p.x)) * smoothstep(0.022, 0.012, abs(p.y));
		c = mix(own * 1.25 + vec3(0.10, 0.065, 0.03), vec3(0.42, 0.29, 0.16), 0.6) * (0.65 + 0.6 * fibres);
		slope = vec2(0.25 * sign(p.x), (fibres - 0.5) * 1.6);
	} else if (kind == 1) {
		float rim = 0.016 + 0.05 * smoothstep(0.5, 1.0, abs(p.x) / r) * soft(vec2(p.y * 300.0, n));
		alpha = smoothstep(rim, rim * 0.3, h);
		float fibres = soft(vec2(p.y * 520.0, n + 2.0));
		c = mix(own * 1.2 + vec3(0.08, 0.05, 0.025), vec3(0.42, 0.29, 0.16), 0.65) * (0.6 + 0.6 * fibres);
		slope = vec2(0.0, (fibres - 0.5) * 1.4);
	} else if (kind == 2) {                                    // a dent, a burr of clean metal, later rust
		float dent = smoothstep(r, 0.0, d);
		alpha = dent * dent * 0.55 + smoothstep(0.0075, 0.0, h) * 0.6;
		float burr = smoothstep(0.0065, 0.001, h);
		c = mix(own * 0.75, vec3(0.62, 0.62, 0.60), burr);
		metal = 0.6 * burr;
		rough = mix(0.55, 0.32, burr);
		slope = -out_ * dent * (1.0 - burr) * 0.9 + out_ * burr * 1.2;
		porous = 0.0;
	} else if (kind == 3) {
		float lip = smoothstep(0.030, 0.004, h);
		float dent = smoothstep(r, r * 0.3, d);
		alpha = max(lip, dent * 0.5);
		c = mix(own * 0.7, vec3(0.55, 0.55, 0.54), smoothstep(0.012, 0.003, h));
		c = mix(c, vec3(0.20, 0.075, 0.03), 0.5 * smoothstep(0.45, 0.8, g.b) * lip);
		metal = 0.5 * lip;
		rough = 0.45;
		slope = out_ * lip * 1.6 - out_ * dent * 0.4;
		porous = 0.0;
	} else if (kind == 4) {                                    // a shell of paint and plaster gone round it, cracks that run out
		float edge = 0.55 * r * ragged(p, 9.0, 0.42, n);
		float bowl = smoothstep(edge + blur, edge - blur, d);
		float a = atan(p.y, p.x) / TAU * 7.0 + 0.25 * (soft(p * 90.0) - 0.5);
		float ray = abs(fract(a) - 0.5) * d * TAU / 7.0;
		float crack = smoothstep(0.0016 + blur, 0.0004, ray) * step(0.45, dice(vec2(floor(a), n))) * smoothstep(r, edge, d);
		alpha = max(bowl, crack * 0.75);
		c = mix(vec3(0.12, 0.10, 0.085), vec3(0.52, 0.475, 0.40) * (0.75 + 0.5 * g.b), bowl);
		slope = out_ * -(0.45 + 0.9 * smoothstep(edge * 0.75, edge, d)) * bowl + (fine.rg - 0.5) * near;
	}
#else
	{                                    // the plate is off: bricks, and the broken edge of the plaster round them
		float edge = r * 0.80 * ragged(p, 11.0, 0.24, n) + 0.014 * (soft(p * 55.0 + n) - 0.5);
		float w = d - edge;
		float thick = 0.016;
		vec2 low = p + in_ * thick;                            // 16 mm of plaster: its cut edge shows on the far side
		float w_low = length(low) - edge;                      // 16 mm further the edge is nearly the same
		vec2 b = (low + mark.z * 2.0) / 4.08;
		vec3 f = texture(brick_form, b).rgb;
		vec3 red = texture(brick_colour, b).rgb * vec3(1.05, 0.95, 0.88);
		red = mix(red, vec3(0.50, 0.455, 0.38), smoothstep(0.62, 0.80, fine.b * 0.45 + g.b * 0.65) * 0.6);      // mortar and crumbs that held on
		red *= 0.32 + 0.68 * smoothstep(0.0, 0.045 + 0.03 * clamp(low.y / r, -1.0, 1.0), -w_low);                                                            // the edge throws a shadow
		vec3 cut = vec3(0.44, 0.39, 0.32) * (0.55 + 0.7 * fine.b);
		float side = smoothstep(-0.001, 0.001, w_low);
		c = mix(red, cut, side);
		slope = mix((f.rg - 0.5) * 2.0, -out_ * 1.3, side) + (fine.rg - 0.5) * 0.6 * near;
		float lip = smoothstep(0.013 * fine.g, 0.0, w) * step(0.0, w);
		c = mix(c, mix(cut, own, 0.4), step(0.0, w));
		alpha = max(smoothstep(blur, -blur, w), lip * 0.8);
	}
#endif
#ifndef KV_PLATE
	if (kind == 6) {                                    // fresh red below the dirty skin of the brick, dust round it
		float edge = 0.62 * r * ragged(p, 8.0, 0.4, n);
		float bowl = smoothstep(edge + blur, edge - blur, d);
		float dust = smoothstep(r, edge * 0.6, d) * 0.35 * (0.4 + g.b);
		alpha = max(bowl, dust);
		c = mix(vec3(0.50, 0.30, 0.22), vec3(0.46, 0.15, 0.075) * (0.7 + 0.6 * g.b), bowl);
		slope = -out_ * (0.5 + 0.8 * smoothstep(edge * 0.7, edge, d)) * bowl + (fine.rg - 0.5) * near;
	} else if (kind == 7) {
		float rim = smoothstep(0.022, 0.0, h) * (0.5 + 0.5 * soft(p * 80.0));
		alpha = rim;
		c = vec3(0.44, 0.17, 0.095) * (0.6 + 0.7 * g.b);
		slope = (fine.rg - 0.5) * 1.5 * near;
	} else if (kind == 8) {                                    // pale stone dust, a shallow chip
		float edge = 0.55 * r * ragged(p, 7.0, 0.45, n);
		float bowl = smoothstep(edge + blur, edge - blur, d);
		alpha = max(bowl * 0.95, smoothstep(r, 0.0, d) * 0.4 * g.b);
		c = mix(own * 1.6, vec3(0.42, 0.42, 0.41), 0.55) * (0.7 + 0.5 * g.b) * mix(1.0, 0.25, smoothstep(edge * 0.6, edge * 0.15, d));
		slope = -out_ * bowl * 0.9 + (fine.rg - 0.5) * near;
		porous = 0.3;
	} else if (kind == 9) {
		alpha = smoothstep(0.005, 0.0, h) * 0.7;
		c = own * 1.3;
	} else if (kind == 10) {
		float edge = 0.6 * r * ragged(p, 9.0, 0.35, n);
		alpha = smoothstep(edge + blur, edge - blur, d);
		c = vec3(0.60, 0.57, 0.50) * (0.8 + 0.3 * g.b);
		slope = -out_ * 0.4;
	}

	if (kind == 6 || kind == 7) {                              // soot and dirt of this wall
		c *= clamp(dot(own, vec3(0.333)) * 4.5, 0.12, 1.1);
	}
	if (h < blur && kind != 5 && kind != 8 && kind != 10) {    // into the hole: its walls, then the dark
		vec2 low = p + in_ * deep;
		float h_low = hole(kind, low, r, n);
		float inside = smoothstep(blur, -blur, h);
		float wall = smoothstep(-0.002, 0.004, h_low);
		vec3 side = kind == 7 ? vec3(0.40, 0.15, 0.08) * (0.5 + 0.7 * soft(p * 60.0)) : c * 0.5;
		vec3 dark = kind == 7 ? vec3(0.026, 0.015, 0.012) : vec3(0.012, 0.010, 0.008);
		c = mix(c, mix(dark, side * 0.6, wall), inside);
		metal *= 1.0 - inside;
		slope *= 1.0 - inside;
		alpha = max(alpha, inside);
	}
	if (alpha < 0.015) {
		discard;
	}
#endif
#ifdef KV_PLATE
	if (alpha < 0.5) {
		discard;
	}
#endif
	float w = wet * porous;
	ALBEDO = c * (1.0 - 0.4 * w);
#ifndef KV_PLATE
	ALPHA = clamp(alpha, 0.0, 1.0);
#endif
	ROUGHNESS = mix(rough, 0.45, wet * 0.6);
	METALLIC = metal;
	NORMAL = normalize(away + (along * slope.x + high * slope.y) * 0.8);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
