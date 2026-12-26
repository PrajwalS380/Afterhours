shader_type spatial;
// Clothes sculpted as a set (K-54): silver, enamel on silver, glass with a storm in it, oiled hide. The same maker as the Living guns'
// (tools/kv/sculpt/bake.py) and the same silver, so a set stands beside its gun. It has no life of its own: water runs in it when it rains.
// CUSTOM0 r: 0 silver, 1 enamel, 2 glass, 3 hide; a: half as thick as the glass is. CUSTOM1: the place on the sculpture.
// shape_tex: r g the fine slope, b how the skin bends there, a how much light finds its way in.
uniform sampler2DArray shape_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 metal_c : source_color = vec3(0.80, 0.83, 0.88);
uniform vec3 metal_low : source_color = vec3(0.05, 0.07, 0.10);
uniform vec3 enamel_c : source_color = vec3(0.02, 0.42, 0.44);
uniform vec3 enamel_low : source_color = vec3(0.00, 0.08, 0.16);
uniform vec3 storm_c : source_color = vec3(0.10, 0.38, 0.46);
uniform vec3 storm_low : source_color = vec3(0.005, 0.03, 0.06);
uniform vec3 light_c : source_color = vec3(0.55, 0.92, 1.0);
uniform vec3 hide_c : source_color = vec3(0.115, 0.135, 0.235);
uniform vec3 storm_mid = vec3(0.0, 1.270, -0.173);              // the middle of the cistern, where it was sculpted
uniform int steps = 4;                                          // how often the eye stops inside the glass, 0 far away
instance uniform float wet : hint_range(0.0, 1.0), instance_index(0) = 0.0;
global uniform float kv_clock;                                  // stands at 3:17

#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/machines/living/kv_polish.gdshaderinc"

varying highp vec3 own;
varying highp vec3 place;
varying vec4 told;

void vertex() {
	told = CUSTOM0 * vec4(3.1875, 1.0, 4.25, 0.0765);
	own = CUSTOM1.xyz;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float cloud_at(vec3 p) {
	float a = textureLod(grain_tex, p.xy * vec2(2.1, 1.7) + p.z * vec2(1.4, 1.1), 4.5).b;
	float b = textureLod(grain_tex, p.zy * vec2(5.0, 4.0) + p.x * vec2(4.7, 3.1) + 0.37, 4.0).b;
	return 0.5 + (a - 0.5) * 1.6 + (b - 0.5) * 1.3;
}

void fragment() {
	vec4 s = vec4(texture(shape_tex, vec3(UV, 0.0)).r, texture(shape_tex, vec3(UV, 1.0)).r, texture(shape_tex, vec3(UV, 2.0)).r, texture(shape_tex, vec3(UV, 3.0)).r);
	vec2 k = s.rg * 2.0 - 1.0;
	bool enamel = told.x > 0.5 && told.x < 1.5;
	bool glass = told.x > 1.5 && told.x < 2.5;
	bool hide = told.x > 2.5;
	k *= glass || hide ? smoothstep(0.05, 0.18, length(k)) : smoothstep(0.015, 0.06, length(k));      // what is nearly flat is flat
	vec3 flat_n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	vec3 along = normalize(TANGENT - flat_n * dot(TANGENT, flat_n));
	vec3 aside = cross(flat_n, along);
	aside *= sign(dot(BINORMAL, aside));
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
	vec3 c;
	float rough;
	float metal = 0.0;
	vec3 glow;
	float run = smoothstep(0.55, 0.95, texture(grain_tex, vec2(own.x * 9.0 + own.z * 11.0, own.y * 1.6 + kv_clock * 0.22)).b) * wet;      // rain that finds its way down
	if (glass) {
		mat3 to_own = transpose(mat3(MODEL_MATRIX)) * to_world;
		vec3 n = normalize(to_own * NORMAL);
		vec3 way = refract(-normalize(to_own * VIEW), n, 0.70);
		float far = 2.0 * max(told.w, 0.004) * max(-dot(way, n), 0.12);
		vec3 seen = vec3(0.0);
		float left = 1.0;
		float flash = pow(max(sin(kv_clock * 1.31) * sin(kv_clock * 2.17 + 1.0), 0.0), 22.0) * 0.9 + 0.06;
		vec3 bolt = storm_mid + vec3(0.020 * sin(floor(kv_clock * 0.7) * 2.4), 0.030, 0.0);
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) * 0.35 + 0.3;
		float level = storm_mid.y - 0.030 + 0.035 * wet;                // fuller while it rains
		for (int i = 0; i < steps; i++) {
			vec3 q = own + way * (float(i) + dither) * far / float(steps);
			float h = (level - q.y) / 0.050 + sin(q.x * 90.0 + kv_clock * 2.0) * 0.05;
			float water = smoothstep(-0.04, 0.04, h);
			float line = 1.0 - smoothstep(0.0, 0.09, abs(h));
			vec3 drift = q * 1.6 + vec3(kv_clock * 0.0016, kv_clock * 0.0006, 0.0);
			float cl = cloud_at(drift);
			float bright = clamp((cl - cloud_at(drift + vec3(0.0, 0.010, 0.0) - way * 0.004)) * 3.2 + 0.30, 0.0, 1.0);
			cl = smoothstep(0.40, 0.62, cl + 0.10 * (1.0 - water));
			float rain = smoothstep(0.70, 0.84, texture(grain_tex, vec2(q.x * 13.0 + q.z * 9.0, q.y * 1.2 + kv_clock * 0.40)).b);
			vec3 here = mix(storm_low, storm_c, bright * bright * bright * 0.9 + 0.02) * cl;
			here = mix(here, mix(storm_low * 1.5, storm_c, 0.04 + 0.45 * exp(-max(h, 0.0) * 2.5)), water);
			vec3 to_bolt = q - bolt;
			here += light_c * flash * 0.0010 / (dot(to_bolt, to_bolt) + 0.00016) * (0.2 + cl);
			here += light_c * (rain * (1.0 - water) * (1.0 - cl * 0.7) * 0.45 + line * 0.5);
			float dens = clamp(mix(cl * 0.55, 0.34, water) + rain * 0.3 * (1.0 - water) + line * 0.5, 0.0, 1.0);
			seen += here * dens * left;
			left *= 1.0 - dens * 0.8;
		}
		seen = steps == 0 ? mix(storm_low, storm_c, 0.35 + 0.3 * smoothstep(-0.02, 0.05, own.y - storm_mid.y)) : seen + storm_low * 0.6 * left;
		seen = mix(seen, mix(storm_c, light_c, 0.4) * 0.30, smoothstep(0.62, 0.95, edge_on) * 0.6);
		c = seen * 0.10;
		glow = (seen * 0.75 + around(rw, 0.02) * (0.07 + 0.93 * fres)) * 0.62;
		rough = 0.05;
		SPECULAR = 0.65;
	} else if (enamel) {
		vec3 soft = to_world * flat_n;
		float thin = smoothstep(-0.55, 1.0, mix(nw.y, soft.y, 0.3));
		float speck = texture(grain_tex, own.xy * 31.0 + own.z * 11.0).b;
		float flake = smoothstep(0.80, 0.90, texture(grain_tex, UV * 23.0 + VIEW.xy * 0.4).b);
		float deep_ = clamp(thin * thin * thin * 1.05 + 0.08 * ridge + (speck - 0.5) * 0.16 - 0.5 * groove, 0.0, 1.0) * (0.3 + 0.7 * open_);
		c = mix(enamel_low, enamel_c, deep_);
		c += enamel_c * enamel_c * pow(1.0 - edge_on, 5.0) * 0.18 * open_;
		c = mix(c, vec3(c.b * 0.55, c.g * 0.25, c.b * 1.25), smoothstep(0.35, 0.95, edge_on) * 0.6);
		c += light_c * flake * 0.10 * open_;
		c *= mix(0.45, 1.0, smoothstep(0.030, -0.010, own.y));          // under the tile above it lies in the shade
		rough = 0.09;
		SPECULAR = 0.8;
		glow = around(rw, 0.03) * (0.10 + 0.90 * fres) * (0.25 + 0.75 * open_) * smoothstep(0.034, 0.0, own.y) + c * 0.03;
		c *= 0.75;
	} else if (hide) {
		float fold = texture(grain_tex, own.xy * vec2(5.0, 7.0) + own.z * 4.3).b;
		float pore = texture(grain_tex, own.xy * 41.0 + own.z * 37.0).b;
		float worn = smoothstep(0.62, 0.80, fold * 0.6 + pore * 0.4 + ridge * 0.25);
		c = hide_c * mix(0.62, 1.18, fold) * mix(0.82, 1.1, pore);
		c = mix(c, hide_c * 2.1 + vec3(0.02), worn * 0.35);             // rubbed pale where hands and rain go
		c *= 1.0 - 0.5 * groove;
		rough = mix(mix(0.58, 0.44, pore) + 0.12 * worn, 0.16, wet * 0.8);
		SPECULAR = 0.5;
		glow = around(rw, max(rough, 0.3)) * (0.025 + 0.35 * fres) * (0.3 + 0.7 * open_) * mix(1.0, 1.8, wet);
		if (!FRONT_FACING) {
			c *= 0.35;
			glow *= 0.2;
		}
	} else {
		float fine = texture(grain_tex, own.xy * 41.0 + own.z * 17.0).b;
		float dark = clamp(1.0 - groove * 0.95, 0.0, 1.0) * smoothstep(0.10, 0.70, open_);
		c = mix(metal_low, metal_c, dark);
		c = mix(c, min(metal_c * 1.12, vec3(1.0)), ridge * 0.6);
		c = mix(c, c * vec3(0.62, 0.70, 0.78), smoothstep(0.45, 0.70, texture(grain_tex, own.xy * 3.0 + own.z * 2.0).b) * 0.7 * (1.0 - ridge));      // it has hung in the rain for years
		rough = mix(0.46, 0.20 + 0.10 * fine, dark) - 0.04 * ridge;
		metal = 0.97;
		vec3 seen = around(rw, max(rough, 0.24)) + vec3(0.20, 0.23, 0.28) * smoothstep(0.35, 0.02, abs(rw.y - 0.06)) * (0.45 + 0.55 * sin(atan(rw.z, rw.x) * 3.0 + own.y * 40.0));      // upright silver sees walls and people pass
		glow = seen * mix(c, vec3(1.0), fres * 0.6) * (0.15 + 0.85 * open_) * 0.80 + c * 0.05 * open_ * (0.4 + 0.6 * clamp(nw.y + 0.6, 0.0, 1.0));
	}
	rough = mix(rough, 0.05, run * 0.8);
	glow += light_c * run * (0.03 + 0.10 * groove) * open_;
	// for whoever stands further away it shines no more than wet cloth does: nobody is found by their clothes, or hidden by them (D-1895)
	float away = smoothstep(4.0, 9.0, metres);
	c *= mix(1.0, 0.42, away);
	c *= mix(1.0, min(1.0, 0.140 / max(dot(c, vec3(0.3, 0.6, 0.1)), 0.001)), away);
	metal *= mix(1.0, 0.45, away);
	rough = mix(rough, max(rough, 0.60), away);
	SPECULAR = mix(SPECULAR, 0.25, away);
	float n_ = texture(grain_tex, own.xy * 19.0 + own.z * 7.0).b;
	rime_on(c, rough, smoothstep(0.25, 0.75, nw.y) * float(!glass), 0.0, open_, n_, 0.5, 0.0);
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	AO = mix(1.0, open_, 0.8);
	AO_LIGHT_AFFECT = 0.35;
	EMISSION = glow * mix(1.0, 0.1, away);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
