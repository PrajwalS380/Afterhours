// Everything of a street in one material (K-55): photographed surfaces, and over them our own paint, broken places, damp, dirt,
// soot and rain. The light of sky, bounced sun and lamps was worked out before (tools/kv/house/fight/bake.py) and is mixed here,
// so the same street serves day, rain and night. UV: metres. COLOR: paint, a = how worn. CUSTOM0: surface, the one under it,
// dirt, shine. CUSTOM1: light of a small part, a = metal (below a half) or own light. UV2: where a large face has its light.
#ifdef LOW                                                             // quality Low: the same walls with half the looking up (7 pictures a dot at most, not 14)
uniform sampler2DArray colour_near : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray colour_wide : source_color, filter_linear_mipmap, repeat_enable;
#else
uniform sampler2DArray colour_near : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // six one stands close to: 1024 dots wide, their forms 512
uniform sampler2DArray colour_wide : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // six of walls, roofs and tin: 512
#endif
uniform sampler2DArray form_near : filter_linear_mipmap, repeat_enable;      // slope x, slope y, roughness, height
uniform sampler2DArray form_wide : filter_linear_mipmap, repeat_enable;
uniform sampler2D light_tex : filter_linear, repeat_disable;
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 light_top = vec3(1.2, 0.5, 6.0);
uniform vec3 sky_light = vec3(0.8, 0.9, 1.05);                         // light of an open sky from all sides
uniform vec3 sun_light = vec3(0.0);                                    // the sun's, for what bounces
uniform vec3 lamp_light = vec3(0.0);
uniform vec3 sky_high = vec3(0.25, 0.42, 0.75);                        // what smooth things mirror
uniform vec3 sky_low = vec3(0.7, 0.75, 0.8);
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float glow = 1.0;                                              // lamps and fire themselves
uniform int glints = 0;
uniform vec4 glint_at[8];                                             // in the street's own metres, as everything here
uniform int darks = 0;                                                 // lamps that were shot out: where, how far their light went
uniform vec4 dark_at[8];
uniform vec4 dark_to[8];
uniform vec4 dark_from[8];                                             // the room they lit, a = how much is gone
const float metres[13] = {1.8, 1.8, 2.5, 3.0, 2.0, 2.0, 3.0, 1.5, 2.5, 1.8, 2.2, 2.0, 1.0};

#include "res://game/kv/light/kv_fog.gdshaderinc"

const int PLAIN = 12;
const int WEAVE = 13;                                                  // sackcloth: no picture, its threads are reckoned
#ifdef FADES
instance uniform float share = 1.0;                                    // so many of its dots are there; below 0: all but those
#endif
varying vec3 place;                                                    // in the street's own metres: it may stand and turn as it likes
varying vec3 world;
varying flat vec3 eye;
varying vec3 facing;
varying flat ivec2 lays;
varying vec3 feel;                                                     // dirt, shine, metal
varying float own;
varying vec3 small;
varying vec3 paint;

void vertex() {
	place = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	facing = normalize(NORMAL);
	lays = ivec2(CUSTOM0.xy * 255.0 + 0.5);
	feel = vec3(CUSTOM0.z, CUSTOM0.w * 2.0 - 1.0, CUSTOM1.a < 0.5 ? CUSTOM1.a * 2.0 : 0.0);
	own = max(CUSTOM1.a - 0.5, 0.0) * 6.0;
	small = CUSTOM1.rgb;
	paint = pow(COLOR.rgb, vec3(2.2));
}

// Surface l is in the one stack or in the other: 0, 1, 8 to 11 in the smaller. `lays` is flat, so neighbours take the same way.
bool wide_one(int l) {
	return l < 2 || l > 7;
}

float place_of(int l) {
	return float(l < 2 ? l : l > 7 ? l - 6 : l - 2);
}

bool painted(int l) {
	return l == 0 || l == 7 || l == 10;
}

void fragment() {
	vec4 f = vec4(0.5, 0.5, 0.75, 0.5);
	vec3 c = paint;
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	float dots = length(dx) + length(dy);
	vec3 fine = texture(grain_tex, UV * 2.5).rgb;
	bool large = UV2.x >= 0.0;                                             // the many small parts go without what nobody sees on them
	vec4 mid = vec4(0.5);
	float slow = 0.5;
	if (large) {                                                           // the slow changes of a large wall
#ifdef LOW
		mid = texture(form_wide, vec3(UV * 0.16 + 0.31, 1.0));
		slow = smoothstep(0.25, 0.75, mid.a);
#else
		mid = texture(form_wide, vec3(UV.yx * 0.31 + 0.13, 1.0));
		slow = smoothstep(0.25, 0.75, texture(form_wide, vec3(UV * 0.115 + 0.31, 1.0)).a * 0.6 + mid.a * 0.4);
#endif
	}
	int a = lays.x;
	if (a < PLAIN) {
		vec3 at = vec3(UV / metres[a], place_of(a));
		vec3 t;
		if (wide_one(a)) {
			f = texture(form_wide, at);
			t = texture(colour_wide, at).rgb;
		} else {
			f = texture(form_near, at);
			t = texture(colour_near, at).rgb;
		}
		t = a == 10 ? mix(vec3(0.4), t, 0.5) : t;
		c = painted(a) ? t * 2.5 * paint : t * paint * (a == 6 ? 2.0 : a == 5 ? 1.5 : 1.0);      // old boards and tiles lay in deep shade when they were photographed
	} else {
		c *= 0.86 + 0.28 * fine.b;
		f.rg = mix(vec2(0.5), fine.rg, 0.6);
		if (a == WEAVE) {                                                  // over and under, 7 mm a thread, with folds and worn places
			vec4 fold = texture(form_wide, vec3(UV * 0.55, 1.0));
			vec2 q = UV * 140.0;
			float over = mod(floor(q.x) + floor(q.y), 2.0);
			vec2 in_ = fract(q) - 0.5;
			float seen = 1.0 - smoothstep(0.25, 0.9, dots * 140.0);
			float thread = 1.0 - 2.2 * dot(over > 0.5 ? in_.xx : in_.yy, over > 0.5 ? in_.xx : in_.yy);
			c *= mix(0.86, 0.55 + 0.5 * thread, seen) * (0.72 + 0.5 * fold.a) * (0.9 + 0.25 * sin(UV.y * 31.0 + fold.a * 5.0) * fine.b);
			f.rg = mix(f.rg, fold.rg, 0.75) + (over > 0.5 ? vec2(in_.x, 0.0) : vec2(0.0, in_.y)) * 0.5 * seen;
			f.b = 0.95;
		}
	}
	float up = facing.y;
	float wall = 1.0 - smoothstep(0.3, 0.7, abs(up));
	vec3 l = UV2.x < 0.0 ? small : textureLod(light_tex, UV2, 0.0).rgb;
	l *= l;
	l *= l * light_top;
	for (int i = 0; i < darks; i++) {
		vec3 in_ = step(dark_from[i].xyz, place) * step(place, dark_to[i].xyz);
		float d2 = dot(place - dark_at[i].xyz, place - dark_at[i].xyz);
		l.b *= 1.0 - dark_from[i].a * in_.x * in_.y * in_.z * (1.0 - smoothstep(0.5, 1.6, sqrt(d2) / dark_at[i].a));
	}
	float open_ = smoothstep(0.12, 0.36, l.r);                             // how much sky it sees: there rain comes and dirt runs
	float low = wall * open_ * smoothstep(1.5, 0.0, place.y + (slow - 0.5) * 1.6);      // damp climbs up a wall from the ground

	// ---- broken paint: the coat below, then what the wall is made of
	float rim = 0.0;
	if (COLOR.a > 0.01) {
		float need = slow * 0.75 + f.a * 0.12 + fine.b * 0.10 + 0.08;
		float gone = COLOR.a * 0.70 + low * 0.22;
		float w = max(0.012, dots * 0.6);
		float k = smoothstep(need - w, need + w, gone + 0.02);
		rim = smoothstep(need - 0.05, need, gone + 0.02) * (1.0 - k);
		if (k > 0.004) {
			int b = lays.y;
			vec3 at = vec3(UV / metres[b], place_of(b));
			vec2 ax = dx / metres[b];
			vec2 ay = dy / metres[b];
			vec4 f2;
			vec3 c2;
			if (wide_one(b)) {
				f2 = textureGrad(form_wide, at, ax, ay);
				c2 = textureGrad(colour_wide, at, ax, ay).rgb;
			} else {
				f2 = textureGrad(form_near, at, ax, ay);
				c2 = textureGrad(colour_near, at, ax, ay).rgb;
			}
			if (b == 1) {
				c2 = mix(c2, c2 * paint * 2.2, 0.55);                          // the weathered coat keeps a breath of the colour
			}
			float thin = smoothstep(need + 0.11 + 0.05 * f2.a, need + 0.05 + 0.05 * f2.a, gone + 0.02) * step(1.5, float(b)) * wall;      // round a deep hole stands the old plaster
			c2 = mix(c2, vec3(0.40, 0.35, 0.28) * (0.65 + 0.5 * f.a) * (0.85 + 0.3 * fine.b), thin * 0.9);
			f2.rg = mix(f2.rg, vec2(0.5), thin * 0.7);
			if (a == PLAIN) {                                                  // paint on iron: rust under it, darker at the rim
				c2 = mix(vec3(0.085, 0.032, 0.014), vec3(0.17, 0.062, 0.022), f.a * 0.5 + fine.b * 0.5) * (0.6 + 0.4 * smoothstep(need, need + 0.1, gone));
				f2.b = 0.95;
			}
			c = mix(c, c2, k);
			f = mix(f, f2, k);
		}
	}
	c *= 1.0 - 0.25 * rim;
	// ---- years: the colour fades in clouds, dirt runs down from ledges, lies in corners, climbs from the ground
	float d = feel.x;
	if (a == 0 || a == 11 || a == 3) {
		c *= 0.84 + 0.32 * slow;
	}
	float streak = 0.4;
#ifdef LOW
	streak = 0.35 + 0.35 * slow;
	if (false) {
#else
	if (large && wall * open_ > 0.02) {
#endif
		streak = texture(grain_tex, vec2(place.x + place.z, place.y * 0.05) * 0.61).b * 0.6 + texture(grain_tex, vec2((place.x - place.z) * 0.23, place.y * 0.02 + 0.3)).b * 0.5;
	}
	float dirt = wall * open_ * smoothstep(0.52, 0.80, streak) * d * 0.9;
	dirt = max(dirt, low * smoothstep(0.25, 0.75, slow + 0.12) * (0.4 + d));
	dirt = max(dirt, (1.0 - f.a) * d * 0.45);
	dirt = clamp(dirt + (1.0 - smoothstep(0.35, 0.7, slow)) * d * 0.25, 0.0, 0.88);
	c = mix(c, c * vec3(0.36, 0.33, 0.28) + vec3(0.006, 0.0055, 0.004), dirt);
	c = mix(c, vec3(0.045, 0.06, 0.022) * (0.6 + 0.8 * fine.b), low * smoothstep(0.55, 0.85, mid.a) * 0.55 * d);      // a little green
	float fade = 1.0 - clamp(dots * 130.0, 0.0, 1.0);
	c *= 1.0 + (fine.b - 0.5) * 0.35 * fade;
	float rough = mix(f.b, 0.92, dirt * 0.6) - feel.y * 0.55 + (fine.b - 0.5) * 0.2 * fade;
	vec2 slope = (f.rg - 0.5) * 2.0;
	slope += (fine.rg - 0.5) * 0.7 * fade;

	// ---- rain
	float w = wet * open_;
	float damp = smoothstep(0.0, 0.3, w * mix(0.35 + smoothstep(0.4, 0.75, streak), 1.0, smoothstep(0.3, 0.8, up)));
	c = mix(c, c * mix(vec3(0.52), c / (max(max(c.r, c.g), c.b) + 0.04) * 0.6, 0.3), damp * (a == PLAIN && feel.z > 0.3 ? 0.3 : 1.0));
	rough = mix(rough, 0.28 + rough * 0.25, damp * 0.8);
	float stand = 0.0;
	if (up > 0.7 && wet > 0.55) {
		vec4 basin = texture(form_wide, vec3(place.xz * 0.06, 1.0));
		float dry = a == 4 && feel.x > 0.6 ? (1.0 - slow) * 0.55 : 0.0;                         // old paving (the school's yard) has sunk here and there: water stands in those places, and in the joints of the others
		stand = smoothstep(0.0, 0.10, w * 1.25 - 0.45 - dry - f.a * 0.5 - basin.a * 0.55 + smoothstep(0.02, -0.035, place.y) * 0.10) * step(0.55, wet);
	}
	rough = clamp(mix(rough, 0.05, stand), 0.05, 1.0);
	slope *= 1.0 - stand * 0.97;
	c *= 1.0 - 0.35 * stand;
	rime_on(c, rough, smoothstep(0.5, 0.9, up) * (1.0 - stand), 1.0 - open_, f.a, mix(0.42, fine.b, smoothstep(0.3, 0.8, up)), slow, 0.0);      // on a wall snow clings in soft patches, not in the grain

	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = feel.z;
	SPECULAR = 0.4 * smoothstep(0.0, 0.25, l.r + l.b);
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	// ---- stored light, which small slopes catch from above
	float relief = 1.0 + 0.45 * slope.y * wall;
	float pit = mix(0.62, 1.0, smoothstep(0.0, 0.45, f.a));
	l = pow(l, vec3(0.48, 0.5, 0.66)) * vec3(0.95, 0.6, 1.1);                         // eyes get used to a dark room: it's lifted, the street hardly
	vec3 light = (sky_light * l.r + sun_light * l.g + lamp_light * l.b) * relief * pit;
	EMISSION = c * light * (1.0 - feel.z * 0.6);
	// ---- what it mirrors: the open sky, and the lamps
	vec3 view = normalize(place - eye);
	vec3 n = normalize(facing + vec3(slope.x, 0.0, -slope.y) * 0.35 * abs(up) + vec3(0.0, slope.y * 0.35, 0.0) * wall);
	vec3 back = reflect(view, n);
	float fres = mix(0.04, 0.75, feel.z) + (1.0 - rough) * 0.9 * pow(1.0 - clamp(dot(-view, n), 0.0, 1.0), 5.0);
	vec3 sky = mix(sky_low, sky_high, smoothstep(0.0, 0.7, back.y)) * smoothstep(-0.25, 0.08, back.y);
	vec3 mirrored = mix(light, sky * smoothstep(0.0, 0.5, l.r), 1.0 - rough);
	EMISSION += mirrored * mix(vec3(1.0), c * 1.6, feel.z) * fres * (1.0 - rough * 0.75);
	float r = max(rough, 0.09);
#ifdef LOW
	if (rough < 0.30 && l.b > 0.001) {                                     // only what's wet or glazed
#else
	if (rough < 0.55 && l.b > 0.001) {
#endif
	float sharp = 2.0 / (r * r * r * r);
	for (int i = 0; i < glints; i++) {
		vec3 to = glint_at[i].xyz - place;
		float far2 = dot(to, to);
		float s = pow(max(dot(back, to / sqrt(far2)), 0.0), min(sharp, 900.0));
		EMISSION += lamp_light * glint_at[i].a * fres * (min(sharp, 900.0) + 2.0) * 0.10 * s / (far2 + 1.5) * smoothstep(0.0, 0.02, l.b);
	}
	}
	EMISSION += paint * own * glow;
	FOG = fog_on(world, CAMERA_POSITION_WORLD);
	FOG.a *= mix(0.2, 1.0, open_);                                         // no mist in rooms
#ifdef FADES                                                               // last: what is thrown away earlier leaves its neighbours no slopes for their pictures
	float dot_ = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (share < 0.0 ? dot_ < -share : dot_ >= share) {
		discard;
	}
#endif
}
