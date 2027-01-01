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

#ifdef KV_LOOK
instance uniform vec3 reach : instance_index(8) = vec3(0.3, -0.5, 0.05);      // m: its butt, its mouth, and from where up nothing is painted (the sights)
#endif

#ifdef KV_LOOK
const float CHIPS = 0.07;      // brushed on by hand, not baked: it comes off sooner
#else
const float CHIPS = 0.0;
#endif

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

#ifdef KV_LOOK
#include "res://game/kv/machines/kv_gun_looks.gdshaderinc"
#endif

void vertex() {
	own = VERTEX;
	own_facing = NORMAL;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	made = UV2;
	told = CUSTOM0.rgb;
#ifdef KV_LOOK
	rest = CUSTOM1.xyz;
#endif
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
	vec3 under = vec3(0.24, 0.235, 0.225);                      // what paint sits on
	float under_metal = 0.85;
#ifdef KV_LOOK
	float calm = kind == METAL && pattern != 9 && max(c.r, c.b) < 0.16 ? 1.0 : 0.0;      // magazine and stock: one colour, no pattern
	float grey = max(c.r, c.b);
	float share = (calm > 0.0 ? look_on.z : kind == METAL && pattern == 8 && grey < 0.26 ? look_on.x : look_share(kind, pattern)) * step(rest.y, reach.z);
	float px = max(length(fwidth(rest)) * 0.6, 1e-5);
	vec3 side = abs(cross(dFdx(rest), dFdy(rest)));
	vec2 p = side.x >= max(side.y, side.z) ? vec2(-rest.z, rest.y) : side.y >= side.z ? vec2(-rest.z, rest.x + 0.036) : vec2(rest.x, rest.y);
	vec2 masks = share > 0.0 && look_grade < 4 ? look_masks(rest, p, px) * (1.0 - smoothstep(0.004, 0.014, px / look_scale)) * (1.0 - calm) : vec2(0.0);
	vec3 drawn = vec3(0.0);
	float drawn_high = 0.0;
	if (look_pattern >= 40) {                                   // a picture composed for this stock
		share = look_picture(rest, kind, pattern, px, drawn, drawn_high) * step(rest.y, reach.z);
		calm = 0.0;
		masks = vec2(0.0, drawn_high);
	}
	if (look_grade == 1 && share > 0.5) {                       // paint, brushed on by hand over whatever is there
		if (kind != METAL && kind != PAINT) {
			under = c * 1.1;
			under_metal = 0.0;
		}
		kind = PAINT;
		c = look_pattern >= 40 ? drawn : mix(mix(look_a, look_b, masks.x), look_c, masks.y);
		float brush = texture(grain_tex, p * vec2(1.3, 41.0)).b - 0.5;
		c *= (1.0 + brush * 0.34 * near) * mix(1.0, 0.50, calm);
		c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.84) * 0.80;         // years of sun
		float dirt = smoothstep(0.40, 0.66, wide * 0.55 + g.b * 0.25 + fine.b * 0.20) * (0.35 + 0.65 * worn);
		c = mix(c, c * vec3(0.50, 0.42, 0.34), dirt * 0.75);
		c = mix(c, c * vec3(0.55, 0.45, 0.36), touch * 0.6);
		rough = look_rough;
	} else if (look_grade == 2 || look_grade == 4) {
		float light = max(c.r, max(c.g, c.b));
		c = mix(c, look_a * (kind == WOOD ? 1.0 : clamp(light * 9.0, 0.7, 1.4)), share * look_rough);
	}
#endif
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
			if (pattern == 4) {                                 // bronze from the sea: green wherever it isn't rubbed, thick in corners and on edges
				float green = smoothstep(0.40, 0.62, wide * 0.45 + g.b * 0.35 + fine.b * 0.25 + hollow * 0.5 + told.r * 0.35 - touch * 0.6);
				c = mix(c * mix(1.0, 0.7, wide), mix(vec3(0.075, 0.190, 0.150), vec3(0.200, 0.330, 0.270), fine.b), green * 0.90);
				metal *= 1.0 - green * 0.85;
				rough = mix(rough, 0.88, green);
				slope += (fine.rg - 0.5) * 0.7 * green * near;
			}
			if (pattern == 5) {                                 // beaten by hand: a dent beside a dent
				vec2 q = UV / 0.014;
				vec2 at = floor(q);
				vec2 dent = fract(q) - 0.5 - (vec2(dice(at), dice(at + 9.0)) - 0.5) * 0.3;
				slope += dent * 0.36 * (1.0 - smoothstep(0.35, 0.6, length(dent))) * (1.0 - smoothstep(0.004, 0.012, dot_m));
				c = mix(c, c * vec3(0.40, 0.37, 0.36), smoothstep(0.2, 0.8, hollow) * 0.7);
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
		float chip = CHIPS + edge * 0.55 + touch * 0.32 + (g.b - 0.5) * 0.7 + (fine.b - 0.5) * 0.75 + (wide - 0.5) * 0.4;
		float off = smoothstep(0.50 - worn * 0.16, 0.54 - worn * 0.16, chip);
		float thin = smoothstep(0.30 - worn * 0.16, 0.54 - worn * 0.16, chip);
		float s = texture(grain_tex, UV * vec2(1.7, 37.0) + 0.6).b;
		float scratch = smoothstep(0.72, 0.78, s) * near;
		c *= 1.0 + (g.b - 0.5) * 0.25 + (wide - 0.5) * 0.2 + thin * 0.25;
		c = mix(c, under, clamp(off * 0.85 + scratch * 0.4, 0.0, 1.0));
		c *= 1.0 - smoothstep(0.2, 0.8, hollow) * 0.6;
		rough += (fine.b - 0.5) * 0.2 - touch * 0.12 - off * 0.10;
		metal = off * under_metal;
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
	} else if (kind == 10) {                                    // light from inside
		EMISSION = c * 2.4;
		rough = 1.0;
	} else {                                                    // hard plastic, enamel, rubber, a dark hole
		c *= 1.0 + (g.b - 0.5) * 0.3 + (fine.b - 0.5) * 0.2 * near;
		c = mix(c, c * 1.8 + 0.006, edge * 0.45 * (kind == GLAZE ? 1.0 : 0.3));
		rough += (fine.b - 0.5) * 0.18 - touch * 0.14 * (kind == GLAZE ? 1.0 : 0.0);
		slope = (tiny.rg - 0.5) * 0.22 * close;
		c *= 1.0 - smoothstep(0.2, 0.8, hollow) * 0.4;
		porous = kind == GLAZE || kind == ENAMEL ? 0.0 : 0.3;
		if (kind == GLAZE && pattern == 3) {                    // ice on the chest's front: you see the lock and the boards behind it, bent
			vec3 bumped = normalize(own_facing + (vec3(g.rg, g.b) - 0.5) * 0.22);
			vec3 to_eye = normalize(transpose(mat3(MODEL_MATRIX)) * (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
			vec3 way = refract(-to_eye, bumped, 0.76);
			float deep = max(own.z - 0.246, 0.0);
			vec2 q = (own + way * deep / max(-way.z, 0.35)).xy;
			float body = smoothstep(0.004, -0.004, max(abs(q.x) - 0.035, abs(q.y - 0.130) - 0.036));
			float bow = smoothstep(0.0065, 0.0025, abs(length(q - vec2(0.0, 0.182)) - 0.019)) * step(0.160, q.y);
			float plate = step(abs(q.x), 0.062) * step(0.168, q.y);
			vec3 behind = mix(mix(vec3(0.050, 0.040, 0.034) * (0.7 + 0.6 * texture(grain_tex, q * vec2(1.7, 33.0)).b), vec3(0.080), plate), vec3(0.17, 0.165, 0.16), max(body, bow));
			behind *= 1.0 - smoothstep(0.0065, 0.0040, length(q - vec2(0.0, 0.130))) * 0.9;
			float rim = pow(1.0 - clamp(dot(own_facing, to_eye), 0.0, 1.0), 2.2);
			float cloud = smoothstep(0.46, 0.66, texture(grain_tex, q * 2.6 + own.xy * 2.0).b) * 0.16;
			float crack = 1.0 - smoothstep(0.0, 0.006, abs(texture(grain_tex, q * 0.55 + 0.2).b - 0.5));
			c = mix(behind * vec3(0.42, 0.72, 0.92), vec3(0.24, 0.36, 0.44), clamp(rim * 0.9 + cloud + crack * 0.30 + deep * 2.2, 0.0, 0.92));
			slope = (g.rg - 0.5) * 0.5 * near;
			rough = 0.07 + cloud * 0.3;
		}
	}
#ifdef KV_LOOK
	float high = 0.0;
	vec3 glow = vec3(0.0);
	if (look_grade == 1 && share > 0.5) {
		float worked = max(masks.x * 0.6, masks.y);              // laid on thick, or (below 0) stamped in
		high = worked * look_deep;
		hollow = max(hollow, clamp(-look_deep * 1200.0, 0.0, 1.0) * worked);
		rough = mix(rough, rough * 0.72, worked * step(0.00015, look_deep));      // thick paint shines a little
	} else if (look_grade == 2 && share > 0.0) {                // cut with a graver, metal hammered in
		float cut = masks.x * share;
		float laid = masks.y * share;
		float shaken = 0.75 + 0.5 * fine.b;
		c = mix(c, look_b * shaken, cut * 0.90);
		rough = mix(rough, 0.72, cut);
		metal = mix(metal, metal * 0.35, cut);
		slope *= 1.0 - cut * 0.5;
		c = mix(c, look_c * (0.80 + 0.35 * g.b) * (1.0 - 0.35 * hollow), laid);
		rough = mix(rough, 0.30 + (fine.b - 0.5) * 0.25 + 0.10 * (1.0 - touch), laid);
		metal = mix(metal, 0.92, laid);
		porous *= 1.0 - laid;
		high = -cut * look_deep + laid * look_deep * 0.35;
	} else if (look_grade == 4) {
		look_lives(c, rough, metal, porous, high, glow, slope, share, p, px, g.b, fine.b, tiny.b, wide, edge, touch, hollow, near, close);
	}
	NORMAL = look_bent(NORMAL, VERTEX, high * near);
#endif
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
	EMISSION += ALBEDO * room_light.rgb * room_light.a * 0.7;
	EMISSION += kind == 10 ? c * 0.45 * mix(1.0, 0.1, smoothstep(3.0, 6.0, length(VERTEX))) : vec3(0.0);      // a small lit window: dim, and for you only (D-1895)
#ifdef KV_LOOK
	EMISSION += glow * (1.0 - snow) * (1.0 - 0.7 * wet) * mix(1.0, 0.1, smoothstep(3.0, 6.0, length(VERTEX)));      // for you, not for your enemy (D-1895)
#endif
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
