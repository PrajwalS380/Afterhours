shader_type spatial;
// Clothes sculpted for the Gold Chest (K-54): beaten copper, brass, old glass, rubber, rope, cork, tin, wood, felt. All of them have been
// used: dust and green lie in what is hollow, and what sticks out is rubbed bright. Same maker and pictures as kv_set.gdshader.
// CUSTOM0 r: which stuff, times 20. CUSTOM1: the place on the sculpture; for the net's cords the way along, then round.
uniform sampler2DArray shape_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 rope_c : source_color = vec3(0.50, 0.40, 0.25);
uniform float rope_metal = 0.0;                                 // braid of brass thread
uniform vec3 felt_c : source_color = vec3(0.19, 0.012, 0.024);
uniform vec3 glass_c : source_color = vec3(0.06, 0.34, 0.32);
uniform vec3 storm_c : source_color = vec3(0.10, 0.20, 0.24);      // the lane's sky, as kv_polish.gdshaderinc wants it
instance uniform float wet : hint_range(0.0, 1.0), instance_index(0) = 0.0;
global uniform float kv_clock;                                  // stands at 3:17

#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/machines/living/kv_polish.gdshaderinc"

varying highp vec3 own;
varying highp vec3 place;
varying vec4 told;

void vertex() {
	told = vec4(floor(CUSTOM0.r * 12.75 + 0.3), 0.0, 0.0, 0.0);
	own = CUSTOM1.xyz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 s = vec4(texture(shape_tex, vec3(UV, 0.0)).r, texture(shape_tex, vec3(UV, 1.0)).r, texture(shape_tex, vec3(UV, 2.0)).r, texture(shape_tex, vec3(UV, 3.0)).r);
	vec2 k = s.rg * 2.0 - 1.0;
	int stuff = int(told.x + 0.5);
	bool net = stuff == 13;                                       // cords of the net have no picture: they twist here
	if (net) {
		s = vec4(0.5, 0.5, 0.5, 0.75);
		float t = sin(own.x * 620.0 + own.y * 6.2832);
		k = vec2(cos(own.x * 620.0 + own.y * 6.2832) * 0.28, 0.0) * smoothstep(5.0, 2.0, length(VERTEX));
		s.b = 0.5 + 0.13 * t;
	}
	k *= smoothstep(0.02, 0.09, length(k));                       // what is nearly flat is flat
	vec3 flat_n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 along = normalize(TANGENT - flat_n * dot(TANGENT, flat_n));
	vec3 aside = cross(flat_n, along);
	aside *= sign(dot(BINORMAL, aside) + 1e-6);
	NORMAL = normalize(along * k.x + aside * k.y + flat_n * sqrt(max(1.0 - dot(k, k), 0.03)));
	float groove = smoothstep(0.52, 0.30, s.b);
	float ridge = smoothstep(0.55, 0.78, s.b);
	float open_ = s.a;
	float metres = length(VERTEX);
	mat3 to_world = mat3(INV_VIEW_MATRIX);
	vec3 nw = to_world * NORMAL;
	vec3 rw = to_world * reflect(-VIEW, NORMAL);
	float edge_on = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fres = pow(edge_on, 4.0);
	float big = texture(grain_tex, own.xy * vec2(3.1, 2.7) + own.z * 2.3).b;
	float mid = texture(grain_tex, own.xy * vec2(11.0, 9.0) + own.z * 8.0).b;
	float fine = texture(grain_tex, own.xy * 43.0 + own.z * 31.0).b;
	float old = clamp(groove * 0.9 + smoothstep(0.55, 0.15, open_) * 0.6 + smoothstep(0.52, 0.74, big * 0.6 + mid * 0.4) * 0.55 - ridge * 0.8, 0.0, 1.0);
	vec3 c;
	float rough;
	float metal = 0.0;
	float mirror = 0.0;                                           // how much of the lane is seen in it
	if (stuff == 4) {                                             // copper: brown with age, green where water stood, bright where hands went
		c = mix(vec3(0.62, 0.27, 0.13), vec3(0.24, 0.09, 0.055), smoothstep(0.35, 0.70, big) * 0.75);
		c = mix(c, vec3(0.86, 0.45, 0.25), clamp(ridge * 0.8 + smoothstep(0.60, 0.76, mid) * 0.35, 0.0, 1.0));
		float green = smoothstep(0.45, 0.85, old + (fine - 0.5) * 0.35);
		c = mix(c, vec3(0.10, 0.30, 0.24), green * 0.8);
		metal = 0.95 - 0.85 * green;
		rough = 0.27 + 0.16 * mid + 0.35 * green;
		mirror = 1.0 - green;
	} else if (stuff == 5) {                                      // brass
		c = mix(vec3(0.68, 0.43, 0.12), vec3(0.93, 0.68, 0.27), ridge);
		c = mix(c, vec3(0.13, 0.085, 0.03), old * 0.85);
		metal = 0.95 - 0.35 * old;
		rough = 0.20 + 0.12 * mid + 0.30 * old;
		mirror = 1.0 - 0.8 * old;
	} else if (stuff == 9) {                                      // tin: scratched, dull in its dents
		float line = smoothstep(0.70, 0.90, texture(grain_tex, vec2(own.y * 90.0, own.x * 3.0 + own.z * 3.0)).b);
		c = mix(vec3(0.50, 0.53, 0.55), vec3(0.74, 0.77, 0.79), clamp(ridge + line * 0.4, 0.0, 1.0));
		c = mix(c, vec3(0.17, 0.13, 0.10), old * 0.75);
		metal = 0.92 - 0.4 * old;
		rough = 0.29 + 0.14 * mid - 0.08 * line + 0.25 * old;
		mirror = 0.9 - 0.7 * old;
	} else if (stuff == 2) {                                      // thick glass: dark inside, bubbles, a bright rim
		float bubble = smoothstep(0.80, 0.90, fine);
		float thick = pow(edge_on, 1.5);
		c = glass_c * (0.10 + 0.55 * thick + 0.25 * smoothstep(-0.6, 0.9, -nw.y)) + glass_c * bubble * 0.4;
		rough = 0.06;
		mirror = 0.10 + 0.90 * fres;
	} else if (stuff == 6 || stuff == 12) {                       // rubber: black of a tyre, or red of an inner tube
		c = stuff == 6 ? mix(vec3(0.020, 0.020, 0.022), vec3(0.055, 0.053, 0.052), mid) : mix(vec3(0.23, 0.050, 0.030), vec3(0.37, 0.095, 0.055), mid);
		c = mix(c, vec3(0.17, 0.145, 0.115), clamp(old * 0.55 + smoothstep(0.10, 0.0, own.y) * 0.35 * mid, 0.0, 1.0) * (1.0 - wet * 0.7));      // the lane's dust
		c = mix(c, c * 1.5 + 0.012, ridge * 0.6);
		rough = mix(0.62 - 0.14 * ridge, 0.20, wet * 0.8);
		mirror = 0.05 + 0.35 * fres + 0.10 * wet;
	} else if (stuff == 8) {                                      // cork
		float pore = smoothstep(0.62, 0.74, texture(grain_tex, own.xy * 27.0 + own.zx * 21.0).b);
		c = mix(vec3(0.20, 0.098, 0.043), vec3(0.11, 0.052, 0.023), mid);
		c = mix(c, vec3(0.055, 0.03, 0.018), max(pore * 0.8, groove * 0.7));
		rough = mix(0.85, 0.45, wet);
	} else if (stuff == 10) {                                     // wood, oiled by hands; its lines run the long way
		float lines = texture(grain_tex, vec2(own.x * 2.0 + own.z * 30.0, own.y * 26.0) * vec2(1.0, 1.0)).b;
		c = mix(vec3(0.15, 0.066, 0.027), vec3(0.31, 0.150, 0.066), lines);
		c = mix(c, vec3(0.050, 0.028, 0.016), old * 0.8);
		rough = mix(0.52 - 0.16 * ridge, 0.24, wet * 0.8);
		mirror = 0.03 + 0.30 * fres;
	} else if (stuff == 11) {                                     // felt: soft, with a bright edge
		c = felt_c * mix(0.70, 1.15, mid) * mix(0.90, 1.08, fine) + felt_c * pow(edge_on, 2.5) * 0.9;
		c *= 1.0 - 0.55 * groove;
		rough = 0.92;
	} else {                                                      // rope, or braid
		c = rope_c * mix(0.70, 1.15, mid) * mix(0.80, 1.15, fine);
		c = mix(c, rope_c * rope_c * 0.35, clamp(groove * 1.1 + smoothstep(0.55, 0.15, open_) * 0.5, 0.0, 1.0));
		c = mix(c, min(rope_c * 1.45, vec3(1.0)), ridge * 0.45);
		metal = rope_metal * (1.0 - groove * 0.6);
		rough = mix(mix(0.90, 0.36, rope_metal), 0.45, wet * (1.0 - rope_metal));
		mirror = rope_metal * 0.8;
	}
	vec3 glow = vec3(0.0);
	if (mirror > 0.001) {
		vec3 seen = around(rw, max(rough, 0.05)) + vec3(0.20, 0.23, 0.28) * smoothstep(0.35, 0.02, abs(rw.y - 0.06)) * (0.40 + 0.50 * sin(atan(rw.z, rw.x) * 3.0 + own.y * 30.0)) * metal;
		glow = seen * mix(mix(vec3(1.0), c, metal), vec3(1.0), fres * 0.6) * mirror * (0.15 + 0.85 * open_) * 0.75;
	}
	glow += c * 0.05 * open_ * (0.4 + 0.6 * clamp(nw.y + 0.6, 0.0, 1.0));
	if (!FRONT_FACING) {
		c *= 0.35;
		glow *= 0.2;
	}
	float run = smoothstep(0.55, 0.95, texture(grain_tex, vec2(own.x * 9.0 + own.z * 11.0, own.y * 1.6 + kv_clock * 0.22)).b) * wet * float(!net);      // rain that finds its way down
	rough = mix(rough, 0.06, run * 0.7);
	// for whoever stands further away it shines no more than wet cloth does: nobody is found by their clothes, or hidden by them (D-1895)
	float away = smoothstep(4.0, 9.0, metres);
	c *= mix(1.0, 0.42, away);
	c *= mix(1.0, min(1.0, 0.140 / max(dot(c, vec3(0.3, 0.6, 0.1)), 0.001)), away);
	metal *= mix(1.0, 0.45, away);
	rough = mix(rough, max(rough, 0.60), away);
	SPECULAR = mix(0.5, 0.25, away);
	float n_ = texture(grain_tex, own.xy * 19.0 + own.z * 7.0).b;
	rime_on(c, rough, smoothstep(0.25, 0.75, nw.y) * float(stuff != 2), 0.0, open_, n_, 0.5, 0.0);
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	AO = mix(1.0, open_, 0.8);
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = glow * mix(1.0, 0.1, away);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
