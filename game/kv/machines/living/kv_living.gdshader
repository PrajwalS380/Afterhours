shader_type spatial;
// The Living guns (K-51, chapter 67): one program for all of them, `who` says whose life it is. The maker (tools/kv/sculpt/bake.py) says with
// CUSTOM0 what each place is made of (r: 0 metal, 1 enamel, 2 glass), how far it moves (g), how (b), and how thick the glass is (a).
// shape_tex: r g the fine slope, b how the skin bends there (under 0.5 a groove, over it a ridge), a how much light finds its way in.
uniform sampler2DArray shape_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 metal_c : source_color = vec3(0.86, 0.88, 0.92);
uniform vec3 metal_low : source_color = vec3(0.05, 0.07, 0.10);
uniform vec3 enamel_c : source_color = vec3(0.02, 0.42, 0.44);
uniform vec3 enamel_low : source_color = vec3(0.00, 0.08, 0.16);
uniform vec3 storm_c : source_color = vec3(0.10, 0.38, 0.46);
uniform vec3 storm_low : source_color = vec3(0.005, 0.03, 0.06);
uniform vec3 light_c : source_color = vec3(0.55, 0.92, 1.0);
uniform vec3 paint_c : source_color = vec3(0.70, 0.02, 0.05);
uniform vec3 pale_c : source_color = vec3(0.90, 0.80, 0.58);
uniform int who = 0;                                            // 0 Cloudburst, 1 Tin Tiger, 2 Kite Cutter, 3 3:17, 4 Last Tram, 5 Eelheart, 6 Atlas Moth, 7 Stepwell
uniform int steps = 7;                                          // how often the eye stops inside the glass
uniform float tank = 0.0;                                       // 1: it is a nest, four times as large, and down.w is how much rain stands in it
uniform float lid = 0.0;                                        // 1: that part of a nest which opens
uniform float grey = 0.0;                                       // 1: clay only, to look at the form
instance uniform vec4 down : instance_index(1) = vec4(0.0, 0.0, -1.0, 0.8);      // where water runs, in the gun's own frame; w: how full the magazine is
instance uniform vec4 life : instance_index(2) = vec4(0.0, 0.0, 0.0, 0.0);       // seconds, heart 0…1, open 0…1, fire 0…1
instance uniform float wet : hint_range(0.0, 1.0), instance_index(3) = 0.0;
instance uniform float snow : hint_range(0.0, 1.0), instance_index(4) = 0.0;

instance uniform vec4 wakes : instance_index(5) = vec4(0.0, 0.0, 1.0, 0.0);      // how much of it tonight's deeds have lit, a strike inside, how much it lives, how much of it has rained away

instance uniform vec2 runs : instance_index(6) = vec2(0.0);      // Tin Tiger: how far the pump is back, whole thousandths of ten how much you aim, below ten how far its key has turned. Kite Cutter, 3:17, Last Tram: see kite_moves, clock_moves, tram_moves, eel_moves, moth_moves, well_moves

#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/machines/living/kv_living_tin.gdshaderinc"
#include "res://game/kv/machines/living/kv_living_kite.gdshaderinc"
#include "res://game/kv/machines/living/kv_living_clock.gdshaderinc"
#include "res://game/kv/machines/living/kv_living_tram.gdshaderinc"
#include "res://game/kv/machines/living/kv_living_eel.gdshaderinc"
#include "res://game/kv/machines/living/kv_living_moth.gdshaderinc"
#include "res://game/kv/machines/living/kv_living_well.gdshaderinc"

const float BORE = 0.036;

varying highp vec3 own;
varying vec3 own_facing;
varying highp vec3 place;
varying vec4 told;

void vertex() {
	told = CUSTOM0 * vec4(3.1875, 1.0, 4.25, 0.051);
	float way = told.z;
	float much = told.y;
	vec3 r = vec3(VERTEX.x, 0.0, VERTEX.z - BORE);
	r /= max(length(r), 0.001);
	float sway = (sin(life.x * 1.7 + VERTEX.y * 34.0) * 0.6 + sin(life.x * 2.9 + VERTEX.y * 71.0) * 0.4) * wakes.z;
	own = VERTEX;                                               // what is printed on tin moves with it
	if (who == 1) {
		tin_moves(VERTEX, NORMAL, TANGENT, BINORMAL, way, much, life, runs, wakes.z, tank);
	} else if (who == 2) {
		kite_moves(VERTEX, NORMAL, TANGENT, BINORMAL, way, much, life, runs, wakes.z, tank);
	} else if (who == 3) {
		clock_moves(VERTEX, NORMAL, TANGENT, BINORMAL, way, much, life, runs, wakes.z, tank);
	} else if (who == 4) {
		tram_moves(VERTEX, NORMAL, TANGENT, BINORMAL, way, much, life, runs, wakes.z, tank);
	} else if (who == 5) {
		eel_moves(VERTEX, NORMAL, TANGENT, BINORMAL, way, much, life, runs, wakes.z, tank);
	} else if (who == 6) {
		moth_moves(VERTEX, NORMAL, TANGENT, BINORMAL, way, much, life, runs, wakes.z, tank);
	} else if (who == 7) {
		well_moves(VERTEX, NORMAL, TANGENT, BINORMAL, way, much, life, runs, wakes.z, tank, down.w);
	} else if (way > 2.5) {                                            // the breaker rolls
		VERTEX += vec3(0.0, sway * 0.0022 + life.w * -0.004, -0.0018 * sway - 0.010 * life.z) * much;
	} else if (way > 1.5) {                                     // foam breathes
		VERTEX += vec3(0.0, sway * 0.0014, sway * 0.0009 + 0.0022 * life.y) * much;
	} else if (way > 0.5) {                                     // fingers open round the mouth
		r.z = min(r.z, 0.25);
		VERTEX += (r * (0.0010 * sway + 0.0022 * life.y + 0.017 * life.z + 0.009 * life.w) - vec3(0.0, 0.012 * life.z * much, 0.0)) * much;
	}
	if (wakes.w > 0.0 && who == 0) {                            // empty: it goes as it came, as water
		VERTEX.xy *= 1.0 + 0.25 * wakes.w;
		VERTEX.z *= 1.0 - 0.93 * wakes.w * wakes.w;
	}
	if (who == 0) {
		own = VERTEX;
	}
	own_facing = NORMAL;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Billows: soft round heaps, three sizes. Taken from the small copies of the picture, the big one looks like cloth.
float cloud_at(vec3 p) {
	p = mix(p, p.yxz * vec3(0.45, 0.75, 0.75), tank);           // its clouds lie along its longest side
	float a = textureLod(grain_tex, p.yz * vec2(2.6, 3.4) + p.x * vec2(2.1, 1.3), 4.5).b;
	float b = textureLod(grain_tex, p.yz * vec2(6.0, 7.0) + p.x * vec2(5.7, 4.1) + 0.37, 4.0).b;
	float d = textureLod(grain_tex, p.zy * 13.0 + p.x * vec2(9.0, 7.0) + 0.71, 3.0).b;
	return 0.5 + (a - 0.5) * 1.5 + (b - 0.5) * 1.1 + (d - 0.5) * 0.6;
}

// A small sky for polished things: lamps of a lane at night, roofs, a pale gap of sky, wet ground. Without it silver would be black.
vec3 around(vec3 r, float rough) {
	float up = r.y;
	float turn = atan(r.z, r.x);
	float w = 0.02 + rough * 0.5;
	vec3 c = mix(vec3(0.012, 0.018, 0.030), vec3(0.10, 0.15, 0.22), smoothstep(0.1 - w, 0.95, up));
	c += vec3(0.55, 0.68, 0.85) * smoothstep(0.55 - w, 0.62 + w, up) * smoothstep(0.86 + w, 0.78 - w, up) * (0.6 + 0.4 * sin(turn * 2.0 + 0.7));       // the sky between two roofs
	c += vec3(1.0, 0.70, 0.38) * smoothstep(0.07 + w, 0.02, abs(up - 0.20)) * smoothstep(0.2 - w, 0.7 + w, sin(turn * 4.0)) * 1.1;                       // a row of lamps
	c += mix(vec3(0.07, 0.065, 0.06), storm_c * 0.16, 0.6) * smoothstep(0.02 + w, -0.14 - w, up) * smoothstep(-1.15, -0.30, up);                             // wet stones, and its own light
	return c;
}

void fragment() {
	if (wakes.w > 0.0 && who == 0 && texture(grain_tex, own.xy * 9.0 + own.z * 5.0).b < smoothstep(0.25, 1.0, wakes.w) * 1.05) {
		discard;
	}
	vec4 s = vec4(texture(shape_tex, vec3(UV, 0.0)).r, texture(shape_tex, vec3(UV, 1.0)).r, texture(shape_tex, vec3(UV, 2.0)).r, texture(shape_tex, vec3(UV, 3.0)).r);
	vec2 k = s.rg * 2.0 - 1.0;
	vec3 flat_n = normalize(NORMAL);
	k *= mix(smoothstep(0.015, 0.06, length(k)), smoothstep(0.05, 0.18, length(k)), smoothstep(0.4, 0.6, told.x));                       // what is nearly flat is flat: the picture's own noise would break every reflection into blocks
	vec3 along = normalize(TANGENT - flat_n * dot(TANGENT, flat_n));      // as the maker built it, or grooves get teeth
	vec3 aside = cross(flat_n, along);
	aside *= sign(dot(BINORMAL, aside));
	NORMAL = normalize(along * k.x + aside * k.y + flat_n * sqrt(max(1.0 - dot(k, k), 0.03)));
	if (who == 3 && told.x > 2.5 && abs(told.w - 0.02) < 0.004) {      // 3:17: its rubies are cut
		vec3 f = own_facing * 1.7;
		NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * normalize(floor(f + 0.5) + 0.12 * own_facing + vec3(0.0001)));
		NORMAL = dot(NORMAL, VIEW) < 0.05 ? flat_n : NORMAL;
	}
	float groove = smoothstep(0.52, 0.30, s.b);
	float ridge = smoothstep(0.55, 0.78, s.b);
	float open_ = s.a;
	float metres = length(VERTEX);
	float mine = mix(1.0, 0.1, smoothstep(3.0, 6.0, metres) * (1.0 - life.w) * (1.0 - tank));      // its light is for you, not for your enemy (D-1895)
	float glass = smoothstep(1.4, 1.6, told.x) * step(told.x, 2.5);
	float enamel = smoothstep(0.4, 0.6, told.x) * (1.0 - glass) * step(told.x, 2.5);
	mat3 to_world = mat3(INV_VIEW_MATRIX);
	vec3 nw = to_world * NORMAL;
	vec3 rw = to_world * reflect(-VIEW, NORMAL);
	float edge_on = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(edge_on, 4.0);
	vec3 c;
	float rough;
	float metal = 0.0;
	vec3 glow = vec3(0.0);
	bool tin = told.x > 2.5;
	if (tin && who == 2) {
		vec3 glowing;
		float bare;
		float dull;
		c = kite_skin(own, told, texture(grain_tex, vec2(own.y * 7.0 + own.x * 5.0, own.z * 31.0)).b, texture(grain_tex, own.yz * 95.0 + own.x * 61.0).b, ridge, groove, open_, metres, edge_on, life, runs, enamel_c, storm_c, paint_c, enamel_low, pale_c, light_c, tank, lid, glowing, bare, dull);
		c = mix(c, metal_c, bare);
		metal = bare * 0.95;
		rough = mix(dull, 0.24, bare);
		SPECULAR = 0.4;
		glow = around(rw, rough) * mix(vec3(0.03 + 0.5 * fres) * (1.0 - dull), c, bare) * (0.2 + 0.8 * open_) + glowing;
	} else if (tin && who == 3) {
		vec3 glowing;
		float bare;
		float dull;
		float part_ = (own.y + 0.11) / 0.28 * 5.0;               // its five parts, from the spring to the crown
		float woke = smoothstep(0.0, 0.06, wakes.x * 5.0 - floor(clamp(part_, 0.0, 4.99)) - 0.5) * (0.75 + 0.25 * life.y);
		c = clock_skin(own, told, texture(grain_tex, vec2(own.y * 23.0 + own.x * 9.0, own.z * 61.0)).b, texture(grain_tex, own.yz * 95.0 + own.x * 61.0).b, ridge, groove, open_, metres, edge_on, life, runs, metal_c, metal_low, enamel_c, enamel_low, paint_c, pale_c, light_c, woke, tank, glowing, bare, dull);
		metal = bare * 0.96;
		rough = dull;
		SPECULAR = 0.7;
		vec3 mirrored = around(rw, max(rough, 0.05));
		glow = mirrored * mix(vec3(0.06 + 0.94 * fres), mix(c, vec3(1.0), fres * 0.5), bare) * (0.2 + 0.8 * open_) + glowing;
	} else if (tin && who == 4) {
		vec3 glowing;
		float bare;
		float dull;
		float part_ = (own.y + 0.13) / 0.60 * 5.0;               // its five parts, from the bell to the lamp
		float woke = smoothstep(0.0, 0.06, wakes.x * 5.0 - floor(clamp(part_, 0.0, 4.99)) - 0.5) * (0.75 + 0.25 * life.y) * (1.0 - tank);
		c = tram_skin(own, normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz * mat3(MODEL_MATRIX)), told, texture(grain_tex, vec2(own.y * 13.0 + own.x * 9.0, own.z * 5.0)).b, texture(grain_tex, own.yz * 95.0 + own.x * 61.0).b, ridge, groove, open_, edge_on, life, runs, metal_c, metal_low, enamel_c, enamel_low, paint_c, pale_c, light_c, woke, tank > 0.5 ? 1.0 : down.w, wakes.w, tank, glowing, bare, dull);
		metal = bare * 0.96;
		rough = dull;
		SPECULAR = 0.7;
		vec3 mirrored = around(rw, max(rough, 0.05));
		glow = mirrored * mix(vec3(0.05 + 0.95 * fres), mix(c, vec3(1.0), fres * 0.5), bare) * (0.2 + 0.8 * open_) * smoothstep(0.8, 0.3, rough) + glowing;
	} else if (tin && who == 5) {
		vec3 glowing;
		float bare;
		float dull;
		float part_ = (own.y + 0.40) / 1.02 * 5.0;               // its five parts, from the tail to the jaw
		float woke = smoothstep(0.0, 0.06, wakes.x * 5.0 - floor(clamp(part_, 0.0, 4.99)) - 0.5) * (0.75 + 0.25 * life.y) * (1.0 - tank);
		c = eel_skin(own, normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz * mat3(MODEL_MATRIX)), told, texture(grain_tex, vec2(own.y * 23.0 + own.x * 9.0, own.z * 23.0)).b, texture(grain_tex, own.yz * 95.0 + own.x * 61.0).b, texture(grain_tex, own.yz * 6.0 + own.x * 5.0).b, ridge, groove, open_, edge_on, life, runs, metal_c, enamel_c, enamel_low, storm_c, paint_c, pale_c, light_c, woke, tank > 0.5 ? 1.0 : down.w, wakes.w, tank, glowing, bare, dull);
		metal = bare * 0.96;
		rough = dull;
		SPECULAR = 0.75;
		vec3 mirrored = around(rw, max(rough, 0.05));
		glow = mirrored * mix(vec3(0.05 + 0.95 * fres), mix(c, vec3(1.0), fres * 0.5), bare) * (0.2 + 0.8 * open_) * smoothstep(0.8, 0.2, rough) + glowing;
	} else if (tin && who == 6) {
		vec3 glowing;
		float bare;
		float dull;
		float part_ = (own.y + 0.40) / 1.02 * 5.0;               // its five parts, from the tail to the jaw
		float woke = smoothstep(0.0, 0.06, wakes.x * 5.0 - floor(clamp(part_, 0.0, 4.99)) - 0.5) * (0.75 + 0.25 * life.y) * (1.0 - tank);
		c = moth_skin(own, normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz * mat3(MODEL_MATRIX)), told, texture(grain_tex, vec2(own.y * 23.0 + own.x * 9.0, own.z * 23.0)).b, texture(grain_tex, own.yz * 95.0 + own.x * 61.0).b, texture(grain_tex, own.yz * 6.0 + own.x * 5.0).b, ridge, groove, open_, edge_on, life, runs, metal_c, metal_low, enamel_c, enamel_low, storm_c, paint_c, pale_c, light_c, woke, tank > 0.5 ? 1.0 : down.w, wakes.w, tank, glowing, bare, dull);
		metal = bare * 0.96;
		rough = dull;
		SPECULAR = 0.5;
		vec3 mirrored = around(rw, max(rough, 0.05));
		glow = mirrored * mix(vec3(0.05 + 0.95 * fres), mix(c, vec3(1.0), fres * 0.5), bare) * (0.2 + 0.8 * open_) * smoothstep(0.8, 0.2, rough) + glowing;
	} else if (tin && who == 7) {
		vec3 glowing;
		float bare;
		float dull;
		float part_ = (own.y + 0.40) / 1.02 * 5.0;               // its five parts, from the tail to the jaw
		float woke = smoothstep(0.0, 0.06, wakes.x * 5.0 - floor(clamp(part_, 0.0, 4.99)) - 0.5) * (0.75 + 0.25 * life.y) * (1.0 - tank);
		c = well_skin(own, normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz * mat3(MODEL_MATRIX)), told, texture(grain_tex, vec2(own.y * 23.0 + own.x * 9.0, own.z * 23.0)).b, texture(grain_tex, own.yz * 95.0 + own.x * 61.0).b, texture(grain_tex, own.yz * 6.0 + own.x * 5.0).b, ridge, groove, open_, edge_on, life, runs, metal_c, metal_low, enamel_c, enamel_low, storm_c, paint_c, pale_c, light_c, woke, down.w, wakes.w, tank, glowing, bare, dull);
		metal = bare * 0.96;
		rough = dull;
		SPECULAR = 0.5;
		vec3 mirrored = around(rw, max(rough, 0.05));
		glow = mirrored * mix(vec3(0.05 + 0.95 * fres), mix(c, vec3(1.0), fres * 0.5), bare) * (0.2 + 0.8 * open_) * smoothstep(0.8, 0.2, rough) + glowing;
	} else if (tin) {
		vec3 glowing;
		float bare;
		c = printed(own, told, texture(grain_tex, own.yz * 5.0 + own.x * 3.0).b, texture(grain_tex, vec2(own.y * 9.0 + own.x * 4.0, own.z * 70.0)).b, ridge, groove, open_, metres, life, enamel_c, enamel_low, storm_c, pale_c, paint_c, light_c, tank, glowing, bare);
		c = mix(c, metal_c * 0.8, bare);
		metal = bare * 0.95;
		rough = mix(0.16, 0.30, bare);
		SPECULAR = 0.7;
		glow = around(rw, 0.05) * mix(vec3(0.045 + 0.95 * fres), c, bare) * (0.2 + 0.8 * open_) + glowing;
	} else if (glass > 0.5) {
		// into the glass: bent at the skin, then through cloud, rain and light to the other side
		mat3 to_own = transpose(mat3(MODEL_MATRIX)) * to_world;
		vec3 n = normalize(to_own * NORMAL);
		vec3 way = refract(-normalize(to_own * VIEW), n, 0.70);
		float half_ = max(told.w, 0.004);
		float far = 2.0 * half_ * max(-dot(way, n), 0.12);
		float wall = 0.0022;                                     // thick: the storm begins behind a clear rim
		float step_ = far / float(steps);
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) * 0.35 + 0.3;
		vec3 seen = vec3(0.0);
		float left = 1.0;
		vec3 dn = normalize(down.xyz);
		float mag = step(half_, 0.0135) * (1.0 - tank);
		float level = mix(0.25, mix(1.05, -1.05, down.w), mag);
		level = mix(level, mix(1.1, 0.30, down.w), tank);   // the guard is a third full, the magazine as full as it is
		float flash = (life.w + wakes.y) * 2.0 + pow(max(sin(life.x * 1.31) * sin(life.x * 2.17 + 1.0), 0.0), 22.0) * 0.8 * wakes.z + 0.05;
		vec3 bolt_at = mag > 0.5 ? vec3(sin(life.x * 5.0) * 0.004, 0.105, -0.12) : vec3(sin(life.x * 5.0) * 0.006, 0.31 + 0.05 * sin(floor(life.x * 0.7) * 2.4), BORE - 0.004);
		bolt_at = mix(bolt_at, vec3(0.055 * sin(floor(life.x * 0.7) * 2.4) + 0.004 * sin(life.x * 5.0), 0.0, 0.066), tank);
		for (int i = 0; i < steps; i++) {
			vec3 q = own + way * (float(i) + dither) * step_;
			float in_wall = smoothstep(wall, wall * 2.5, (float(i) + dither) * step_) ;
			vec3 mid = mag > 0.5 ? vec3(0.0, 0.10, -0.10) : vec3(0.0, own.y > 0.0 ? 0.30 : -0.21, own.y > 0.0 ? 0.030 : -0.002);
			mid = mix(mid, vec3(0.0, 0.0, 0.050), tank);
			float h = dot(q - mid, dn) / mix(mag > 0.5 ? 0.085 : 0.034, 0.050, tank) + sin(q.y * 190.0 + life.x * 3.0) * 0.04;
			float water = smoothstep(level - 0.05, level + 0.05, h);
			float line = 1.0 - smoothstep(0.0, 0.09, abs(h - level));
			vec3 drift = q + vec3(0.0, life.x * 0.0012, life.x * 0.0004);
			float cl = cloud_at(drift);
			float bright = clamp((cl - cloud_at(drift - dn * 0.006 - way * 0.003)) * 3.2 + 0.30, 0.0, 1.0);      // the side of each cloud that looks up
			cl = smoothstep(0.42, 0.62, cl + (0.10 - 0.16 * h) * (1.0 - water));
			vec3 across = q - dn * dot(q, dn);
			across = mix(across, across.yxz * vec3(1.0, 1.9, 1.0), tank);
			float rain = smoothstep(0.70, 0.84, texture(grain_tex, vec2(across.y * 31.0 + across.x * 13.0 + across.z * 5.0, dot(q, dn) * mix(1.1, 2.4, tank) - life.x * 0.40)).b) * mix(1.0, smoothstep(0.05, 0.6, down.w), tank);
			vec3 here = mix(storm_low, storm_c, bright * bright * bright * 0.9 + 0.02) * cl;
			here = mix(here, mix(storm_low * 1.5, storm_c, 0.04 + 0.45 * exp(-max(h - level, 0.0) * 4.5)), water);
			vec3 to_bolt = q - bolt_at;
			here += light_c * flash * mix(0.00022, 0.00075, tank) / (dot(to_bolt, to_bolt) + 0.00010) * (0.2 + cl);
			here += light_c * rain * (1.0 - water) * (1.0 - cl * 0.7) * smoothstep(-0.9, 0.2, h) * (0.35 + 0.65 * life.y);
			here += light_c * line * (0.45 + 0.4 * life.y);
			float dens = clamp((mix(cl * 0.55, 0.34, water) + rain * 0.3 * (1.0 - water) + line * 0.5) * in_wall, 0.0, 1.0);
			seen += here * dens * left;
			left *= 1.0 - dens * 0.8;
		}
		seen += storm_low * 0.6 * left;
		float rim = smoothstep(0.62, 0.95, edge_on);                // the thick clear wall, seen along
		seen = mix(seen, mix(storm_c, light_c, 0.4) * 0.30, rim * 0.6);
		c = seen * 0.15;
		glow = seen * 0.75 + around(rw, 0.02) * (0.07 + 0.93 * fres);
		rough = 0.05;
		SPECULAR = 0.65;
	} else if (enamel > 0.5) {
		// glass melted on silver: deep in the hollows, light where it is thin, a hard clear skin over it
		vec3 soft = to_world * flat_n;
		float thin = smoothstep(-0.55, 1.0, mix(nw.y, soft.y, 0.3));
		float speck = texture(grain_tex, own.yz * 31.0 + own.x * 11.0).b;
		float flake = smoothstep(0.80, 0.90, texture(grain_tex, own.yz * 90.0 + own.x * 50.0 + VIEW.xy * 0.4).b);      // silver dust in it
		float deep_ = clamp(thin * thin * thin * 1.05 + 0.08 * ridge + (speck - 0.5) * 0.10 - 0.5 * groove, 0.0, 1.0) * (0.3 + 0.7 * open_);
		c = mix(enamel_low, enamel_c, deep_);
		c += enamel_c * enamel_c * pow(1.0 - edge_on, 5.0) * 0.18 * open_;      // lit from the silver under it
		c = mix(c, vec3(c.b * 0.55, c.g * 0.25, c.b * 1.25), smoothstep(0.35, 0.95, edge_on) * 0.75);      // seen along it turns to another colour
		float through = smoothstep(0.1, -0.7, nw.y) * smoothstep(0.98, 0.45, edge_on);                                                   // the lamp went through it and lights its other side
		c += enamel_c * through * 0.45 * open_;
		c += light_c * flake * 0.12 * open_;
		rough = 0.08;
		SPECULAR = 0.8;
		glow = around(rw, 0.03) * (0.13 + 0.87 * fres) * (0.25 + 0.75 * open_);
		glow += light_c * groove * (0.02 + 0.10 * life.y) + enamel_c * through * 0.12 * open_ + c * 0.04;
	} else {
		float fine = texture(grain_tex, own.yz * 41.0 + own.x * 17.0).b;
		float dark = clamp(1.0 - groove * 0.95, 0.0, 1.0) * smoothstep(0.10, 0.70, open_);
		c = mix(metal_low, metal_c, dark);
		c = mix(c, min(metal_c * 1.12, vec3(1.0)), ridge * 0.6);
		rough = mix(0.42, 0.15 + 0.05 * fine, dark) - 0.03 * ridge;
		metal = 0.97;
		glow = around(rw, max(rough, 0.22)) * mix(c, vec3(1.0), fres * 0.6) * (0.15 + 0.85 * open_) * 0.95;
		// light runs in the grooves, from the shoulder to the mouth, with your heart
		float run = pow(0.5 + 0.5 * sin(mix(own.y * 11.0, own.z * 40.0 + abs(own.x) * 14.0, tank) - life.x * 4.2), 5.0);
		glow += light_c * smoothstep(0.45, 0.25, s.b) * (0.02 + 0.45 * run * (0.4 + 0.6 * life.y) + life.w * 1.5) * open_;
	}
	// five parts of it, from the shoulder to the mouth: each takedown of a night lights the next one, until the morning
	float at_ = (own.y + 0.35) / 0.86 * 5.0 * (1.0 - tank);
	float lit = who > 2 ? 0.0 : smoothstep(0.0, 0.06, wakes.x * 5.0 - floor(clamp(at_, 0.0, 4.99)) - 0.5) * (0.75 + 0.25 * life.y);
	if (tin) {
		glow += (c * 0.55 + light_c * (ridge * 0.12 + groove * 0.5)) * lit * open_;
	} else if (glass > 0.5) {
		glow += glow * lit * 0.9;                              // the storm in it wakes, its colours stay
	} else if (enamel > 0.5) {
		glow += (mix(c, storm_c * 0.35, 0.35) * 0.6 + light_c * (ridge * 0.30 + groove * 0.45)) * lit * open_;
	} else {
		glow += light_c * lit * (1.3 * smoothstep(0.50, 0.26, s.b) + 0.12 * smoothstep(0.55, 0.95, edge_on)) * open_;
	}
	// the lane at night is shown brighter than a dark room: colours stay deep there only if they start deep
	if (tin) {
		c *= 0.62;
	} else if (glass > 0.5) {
		glow *= 0.62;
		c *= 0.6;
	} else if (enamel > 0.5) {
		c *= 0.50;
	}
	if (snow > 0.01) {
		float lies = smoothstep(0.25, 0.65, nw.y + (texture(grain_tex, own.xy * 19.0).b - 0.5) * 0.5) * smoothstep(0.0, 0.4, snow) * (1.0 - glass);
		c = mix(c, vec3(0.50, 0.54, 0.59), lies);
		rough = mix(rough, 0.85, lies);
		metal *= 1.0 - lies;
		glow *= 1.0 - lies;
	}
	// for whoever stands further away it is no brighter than a plain gun: its polish is for you (measured at 30 m, kv_looks_dark)
	float away = smoothstep(3.0, 6.0, metres) * (1.0 - tank);
	c *= mix(1.0, 0.36, away);
	c *= mix(1.0, min(1.0, 0.150 / max(dot(c, vec3(0.3, 0.6, 0.1)), 0.001)), away);      // white tin too
	metal *= mix(1.0, 0.45, away);
	rough = mix(rough, max(rough, 0.62), away);
	SPECULAR = mix(SPECULAR, 0.25, away);
	if (grey > 0.5) {
		c = vec3(0.42) * (0.25 + 0.75 * open_);
		rough = 0.55;
		metal = 0.0;
		glow = vec3(0.0);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	AO = mix(1.0, open_, 0.8);
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = glow * mine;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
