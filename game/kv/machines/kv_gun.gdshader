shader_type spatial;
// Guns in their normal look (K-48, chapter 65): steel that hands rubbed bare, oil in the corners, wood that drank years of palms.
// The maker (tools/kv/machines/arms.py) says what each piece is made of: UV2.x kind, UV2.y pattern, UV metres along and across.
// CUSTOM0: r a bevelled edge, g how often a hand is there, b how open the corner is (0: deep in a corner).
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform float wet : hint_range(0.0, 1.0), instance_index(1) = 0.0;
instance uniform float snow : hint_range(0.0, 1.0), instance_index(2) = 0.0;
instance uniform float outside : hint_range(0.0, 1.0), instance_index(3) = 0.0;
instance uniform vec4 room_light : source_color, instance_index(4) = vec4(1.0, 0.72, 0.42, 0.0);
instance uniform float soot : hint_range(0.0, 1.0), instance_index(5) = 0.0;
instance uniform float worn : hint_range(0.0, 1.0), instance_index(6) = 0.5;      // 0: from the shop, 1: thirty years in a boat

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying vec3 own;
varying vec3 own_facing;
varying vec3 place;
varying vec3 facing;
varying flat vec2 made;
varying vec3 told;

const int WOOD = 1; const int CLOTH = 2; const int PAINT = 3; const int METAL = 4; const int GLAZE = 5;
const int LEATHER = 7; const int ENAMEL = 8; const int WOVEN = 9;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	own = VERTEX;
	own_facing = NORMAL;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	made = UV2;
	told = CUSTOM0.rgb;
}

void fragment() {
	int kind = int(made.x + 0.5);
	int pattern = int(made.y + 0.5);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	float rough = COLOR.a;
	float metal = 0.0;
	float porous = 0.2;
	float dot_m = max(length(fwidth(UV)), 1e-5);
	float near = 1.0 - smoothstep(0.0012, 0.005, dot_m);
	float close = 1.0 - smoothstep(0.00015, 0.0006, dot_m);
	vec3 g = texture(grain_tex, UV * 3.1).rgb;
	vec3 fine = texture(grain_tex, UV * 17.0 + 0.3).rgb;
	vec3 tiny = texture(grain_tex, UV * 61.0 + 0.7).rgb;
	float wide = texture(grain_tex, own.zy * vec2(1.1, 1.7) + own.x * 2.0).b;
	// where the skin is thin: bevels, and whatever bends sharply (a radius under about 5 mm)
	float bend = length(fwidth(own_facing)) / max(length(fwidth(own)), 1e-6);
	float edge = max(told.r, smoothstep(150.0, 420.0, bend) * near);
	float touch = told.g;
	float hollow = 1.0 - told.b;
	vec2 slope = (g.rg - 0.5) * 0.06 * near;
	if (kind == METAL) {
		porous = 0.0;
		float hair = texture(grain_tex, UV * vec2(2.3, 71.0) + 0.2).b;
		float mark = texture(grain_tex, UV * vec2(1.1, 19.0) + 0.61).b;
		vec2 turned = vec2(UV.x * 0.91 + UV.y * 0.42, UV.y * 0.91 - UV.x * 0.42);
		float cut = texture(grain_tex, turned * vec2(2.1, 47.0) + 0.37).b;
		float scratch = (smoothstep(0.72, 0.80, mark * 0.6 + hair * 0.4) + smoothstep(0.75, 0.80, cut) * 0.8) * near;
		metal = 0.80;
		slope = vec2(0.0, (hair - 0.5) * 0.10 * near + (tiny.g - 0.5) * 0.06 * close);
		if (pattern == 9) {                                     // blued: a thin dark skin over bright steel
			float bare = edge * 0.52 + touch * 0.50 + (wide - 0.5) * 0.9 + (fine.b - 0.5) * 0.55 + (hair - 0.5) * 0.3;
			bare = smoothstep(0.62 - worn * 0.24, 0.98 - worn * 0.2, bare);
			metal = mix(0.62, 0.90, bare);                          // the skin is no mirror: at night a mirror of nothing is black
			vec3 skin = c * 1.08 * mix(vec3(0.94, 0.97, 1.03), vec3(1.08, 0.97, 0.88), smoothstep(0.35, 0.65, wide));     // straw where it got hot, blue elsewhere
			c = mix(skin, vec3(0.33, 0.325, 0.31), clamp(bare * 0.80 + scratch * 0.34 * (0.4 + worn), 0.0, 1.0));
			rough += (1.0 - bare) * 0.02 + (fine.b - 0.5) * 0.16 + scratch * 0.12;
		} else {
			float dull = smoothstep(0.42, 0.68, wide * 0.6 + g.b * 0.4);
			float shine = clamp(edge * 0.6 + touch * 0.6, 0.0, 1.0);
			c *= 1.0 + (hair - 0.5) * 0.24 * near - dull * 0.20 * worn;
			c = mix(c, vec3(max(c.r, max(c.g, c.b))) * mix(vec3(1.25), c / max(max(c.r, max(c.g, c.b)), 0.001) * 1.3, 0.75), shine * 0.55);
			c *= 1.0 + scratch * 0.35;
			rough += dull * 0.12 * worn - shine * 0.10 + (hair - 0.5) * 0.14 * near;
			if (pattern == 1) {                                 // brass and old iron go brown where nobody rubs them
				float brown = smoothstep(0.30, 0.62, wide * 0.55 + fine.b * 0.25 + g.b * 0.2 + (0.35 - touch) * 0.35 - edge * 0.2) * (0.35 + 0.65 * worn);
				c = mix(c, c * vec3(0.42, 0.36, 0.30), brown);
				rough += brown * 0.14;
			}
			if (pattern == 7) {
				slope += (texture(grain_tex, own.xz * 34.0).rg - 0.5) * 1.2 * close;
			}
		}
		// fingers leave a film; in the corners it turns to brown oil and holds dust
		float film = smoothstep(0.48, 0.62, g.b * 0.5 + wide * 0.5) * (0.4 + 0.6 * touch);
		rough += film * 0.10;
		float oil = smoothstep(0.25, 0.8, hollow) * (0.45 + 0.55 * smoothstep(0.35, 0.6, fine.b * 0.5 + g.b * 0.5));
		c = mix(c, vec3(0.030, 0.021, 0.013), oil * 0.62);
		rough = mix(rough, 0.24, oil * 0.55);
		metal = mix(metal, 0.25, oil * 0.8);
		float rust = smoothstep(0.60, 0.70, fine.b * 0.5 + tiny.b * 0.5) * smoothstep(0.15, 0.5, hollow) * worn;
		c = mix(c, vec3(0.12, 0.045, 0.018), rust * 0.7);
		metal *= 1.0 - rust * 0.8;
		rough = mix(rough, 0.85, rust * 0.8);
	} else if (kind == WOOD) {                                  // long fibres, pores, a dull shine where a palm or a cheek lay
		float w = texture(grain_tex, UV * vec2(0.45, 4.2) + 0.17 + own.x * 0.3).b;
		float f = texture(grain_tex, UV * vec2(1.7, 33.0)).b;
		float p = texture(grain_tex, UV * vec2(7.0, 170.0) + 0.4).b;
		float ring = 0.5 + 0.5 * sin((w * 6.0 + UV.y * 22.0) * 6.283);
		c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.80);
		float s = (w - 0.5) * 0.9 + (f - 0.5) * 0.7 * near + (ring - 0.5) * 0.36;
		c *= clamp(1.0 + s, 0.35, 1.6);
		c *= 1.0 - smoothstep(0.56, 0.68, p) * 0.45 * close;      // open pores
		float dent = smoothstep(0.70, 0.76, g.b * 0.45 + fine.b * 0.55);
		float grey = edge * 0.6 + (wide - 0.5) * 0.8 + (fine.b - 0.5) * 0.6;
		grey = smoothstep(0.35, 1.10, grey + (worn - 0.5) * 0.4);
		c = mix(c, vec3(0.30, 0.20, 0.115) * (0.8 + 0.4 * f), grey * 0.50);
		c *= 1.0 - dent * 0.45;
		c *= mix(1.0, 0.62, touch * 0.7);                        // sweat makes it dark
		c *= 1.0 - smoothstep(0.2, 0.8, hollow) * 0.55;
		rough = rough + 0.06 + (f - 0.5) * 0.22 * near - touch * 0.14 + grey * 0.16 + dent * 0.15;
		slope = vec2((fine.r - 0.5) * 0.10 * near, (f - 0.5) * 0.24 * near + (p - 0.5) * 0.24 * close) + (fine.rg - 0.5) * dent * 0.8;
		porous = 0.65;
	} else if (kind == PAINT) {                                 // baked on in a yard, off again on every corner
		float chip = edge * 0.55 + touch * 0.32 + (g.b - 0.5) * 0.7 + (fine.b - 0.5) * 0.75 + (wide - 0.5) * 0.4;
		float off = smoothstep(0.50 - worn * 0.16, 0.54 - worn * 0.16, chip);
		float thin = smoothstep(0.30 - worn * 0.16, 0.54 - worn * 0.16, chip);
		float s = texture(grain_tex, UV * vec2(1.7, 37.0) + 0.6).b;
		float scratch = smoothstep(0.72, 0.78, s) * near;
		c *= 1.0 + (g.b - 0.5) * 0.25 + (wide - 0.5) * 0.2 + thin * 0.25;
		c = mix(c, vec3(0.24, 0.235, 0.225), clamp(off * 0.85 + scratch * 0.4, 0.0, 1.0));
		c *= 1.0 - smoothstep(0.2, 0.8, hollow) * 0.6;
		rough += (fine.b - 0.5) * 0.2 - touch * 0.12 - off * 0.10;
		metal = off * 0.85;
		slope = (tiny.rg - 0.5) * 0.10 * close + (fine.rg - 0.5) * 0.35 * (thin - off);
		porous = 0.05;
	} else if (kind == LEATHER) {
		float s = texture(grain_tex, UV * 9.0).b;
		float crack = 1.0 - smoothstep(0.0, 0.03, abs(s - 0.5));
		vec2 t = abs(fract(UV / 0.0011) - 0.5) * (pattern == 1 ? 1.0 : 0.0);
		c *= (1.0 + (g.b - 0.5) * 0.4) * (1.0 - crack * (pattern == 1 ? 0.1 : 0.35) * near) * (1.0 - 0.3 * max(t.x, t.y) * close);
		c = mix(c, c * 2.0 + 0.01, edge * 0.5);
		c *= 1.0 - smoothstep(0.2, 0.8, hollow) * 0.5;
		slope = (texture(grain_tex, UV * 23.0).rg - 0.5) * 0.6 * near;
		rough += (g.b - 0.5) * 0.3 - touch * 0.15;
		porous = 0.4;
	} else if (kind == WOVEN || kind == CLOTH) {
		float every = pattern == 1 ? 0.0034 : 0.0014;
		float a = fract((UV.x + UV.y * 0.9) / every) - 0.5;
		float b = fract((UV.x - UV.y * 0.9) / every) - 0.5;
		float w = pattern == 1 ? a : mix(a, b, step(0.5, fract(UV.y / every)));
		c *= (1.0 + (g.b - 0.5) * 0.5) * (1.0 - 2.2 * w * w * (1.0 - smoothstep(every * 0.2, every * 0.6, dot_m)));
		slope = vec2(w) * 0.6 * near;
		rough = max(rough, 0.8);
		SPECULAR = 0.2;
		porous = 0.9;
	} else {                                                    // hard plastic, enamel, rubber, a dark hole
		c *= 1.0 + (g.b - 0.5) * 0.3 + (fine.b - 0.5) * 0.2 * near;
		c = mix(c, c * 1.8 + 0.006, edge * 0.45 * (kind == GLAZE ? 1.0 : 0.3));
		rough += (fine.b - 0.5) * 0.18 - touch * 0.14 * (kind == GLAZE ? 1.0 : 0.0);
		slope = (tiny.rg - 0.5) * 0.22 * close;
		c *= 1.0 - smoothstep(0.2, 0.8, hollow) * 0.4;
		porous = kind == GLAZE || kind == ENAMEL ? 0.0 : 0.3;
	}
	if (soot > 0.01) {                                          // matt black, first where the shot leaves it, wiped off where hands are
		float k = smoothstep(0.25, 0.75, soot * 1.15 + (g.b - 0.5) * 0.8 + (wide - 0.5) * 0.5 - touch * 0.45 - edge * 0.25);
		c = mix(c, vec3(0.006, 0.0055, 0.005), k * 0.95);
		SPECULAR = mix(0.5, 0.06, k);
		rough = mix(rough, 0.92, k);
		metal *= 1.0 - k * 0.85;
	}
	if (wet > 0.01) {                                           // what drinks gets dark, what doesn't carries drops, and some of them run
		c *= mix(vec3(1.0), vec3(0.55, 0.53, 0.50), porous * wet);
		rough = mix(rough, mix(rough * 0.5, 0.36, porous), wet);
		vec2 q = UV / 0.0038;
		vec2 at = floor(q);
		vec2 r = fract(q) - 0.5 - (vec2(dice(at), dice(at + 11.0)) - 0.5) * 0.45;
		float size = 0.08 + 0.24 * dice(at + 5.0);
		float drop = (1.0 - smoothstep(size * 0.82, size, length(r))) * step(0.60, dice(at + 3.0)) * wet * (1.0 - porous * 0.8) * near;
		vec2 m = UV / 0.0014;
		vec2 am = floor(m);
		vec2 rm = fract(m) - 0.5 - (vec2(dice(am + 2.0), dice(am + 17.0)) - 0.5) * 0.5;
		float sm = 0.10 + 0.20 * dice(am + 9.0);
		float bead = (1.0 - smoothstep(sm * 0.7, sm, length(rm))) * step(0.66, dice(am + 4.0)) * wet * (1.0 - porous) * close;
		slope = mix(slope * (1.0 - 0.6 * wet), rm / sm * 0.8, bead);
		slope = mix(slope, r / size * 0.70, drop);
		rough = mix(rough, 0.12, max(drop, bead));                 // no sharper: on Low each would be a white dot
		c *= 1.0 - drop * 0.15;
	}
	if (snow > 0.01) {                                          // lies on what looks up, holds on to edges and corners, melts where a hand is
		float lies = smoothstep(0.20, 0.55, facing.y + (fine.b - 0.5) * 0.7 + (g.b - 0.5) * 0.5 + hollow * 0.35 - touch * 0.55 + snow * 0.75 - 0.75);
		float dust = smoothstep(0.66, 0.80, fine.b * 0.65 + g.b * 0.35 + snow * 0.10 + facing.y * 0.10) * (1.0 - touch);
		float k = clamp(max(lies, dust * 0.45) * smoothstep(0.0, 0.25, snow), 0.0, 1.0);
		c = mix(c, vec3(0.50, 0.54, 0.59) * (0.88 + 0.24 * fine.b), k);
		rough = mix(rough, 0.88, k);
		SPECULAR = mix(0.5, 0.2, k);
		metal *= 1.0 - k;
		slope = mix(slope, (fine.rg - 0.5) * 0.9 + (tiny.rg - 0.5) * 0.4 * close, k);
	}
	if (outside > 0.0) {
		rime_on(c, rough, smoothstep(0.35, 0.85, facing.y), 1.0 - outside, g.b, fine.b, wide, touch);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	EMISSION = ALBEDO * room_light.rgb * room_light.a * 0.7;
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
