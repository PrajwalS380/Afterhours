shader_type spatial;
render_mode cull_disabled;
// A piece of clothing (K-32): cut from somebody's own clothes or skin and worn a little outside them, or on a hook, or folded.
// CUSTOM0.xyz: where the point is when nothing moves, from the neck. CUSTOM0.w: m along the arm from the shoulder, -1 = not an
// arm. UV2: metres on the cloth. COLOR: rgb = shade or another part's colour, a = 1: this part is in the second colour.
#include "res://game/kv/people/kv_coat_look.gdshaderinc"
#include "res://game/kv/people/kv_coat_meets.gdshaderinc"
#include "res://game/kv/things/clothes/kv_weave.gdshaderinc"
uniform int style = 7;
uniform float grow = 0.0;                 // m outside of what it was cut from
uniform float waist = 9.0;                // m below the neck: here a belt or a skirt goes over it
uniform float ends = 9.0;                 // m below the neck: the body is cut off here, because a half belt lies over the edge
uniform float sleeve = 9.0;
uniform float cuff = 9.0;                 // m along the arm: from here on something stiff goes over it
uniform float yoke = 0.0;                 // m of the second colour from the shoulders down
uniform float band = 0.0;                 // m below the neck: a strip that throws light back
uniform bool badge = false;
instance uniform float sway : instance_index(0) = 0.0;       // m at the hem: on a line in the wind
instance uniform float soaked : instance_index(1) = 0.0;     // on a hook: how wet
uniform vec3 jig = vec3(0.0);              // m: loose cloth stays behind when the body moves, and goes on when it stops (KvBounce)
uniform float jigs_all = 0.0;             // 1: a hood, a scarf: all of it is loose
varying vec3 rest;
varying float arm;
varying float near;

void vertex() {
	rest = CUSTOM0.xyz;
	arm = CUSTOM0.w;
	float grow_ = grow * (1.0 - 0.55 * smoothstep(cuff - 0.02, cuff + 0.015, arm));
	VERTEX += NORMAL * mix(grow_, min(grow_, 0.002), arm > 0.0 ? 0.0 : smoothstep(waist - 0.07, waist - 0.01, -rest.y));
	VERTEX += NORMAL * max(meets(rest, arm <= 0.0, 0.0), 0.0);
	if (dot(jig, jig) > 0.0) {                 // most over the small of the back and under the arms, nothing on the shoulders and at the belt
		float loose_ = arm > 0.0 ? 0.45 * smoothstep(0.08, 0.30, arm) : smoothstep(0.08, 0.30, -rest.y) * (1.0 - smoothstep(waist - 0.12, waist - 0.02, -rest.y)) * mix(0.55, 1.0, smoothstep(0.05, -0.08, rest.z));
		loose_ = mix(loose_, smoothstep(-0.02, 0.16, rest.y), jigs_all);
		vec3 j = jig * loose_ * (0.75 + 0.5 * coat_noise(vec2(rest.x * 14.0 + rest.z * 9.0, rest.y * 11.0)));
		j -= NORMAL * min(dot(j, NORMAL), 0.0) * 0.85;      // never through the body: it slides over it
		VERTEX += j;
	}
	if (sway > 0.0) {
		float low = clamp(-rest.y, 0.0, 1.5);
		vec3 at = MODEL_MATRIX[3].xyz;
		float gust = sin(kv_clock * 1.9 + at.x * 1.3) * 0.6 + sin(kv_clock * 4.7 + at.x * 2.1 + rest.x * 3.0) * 0.4;
		VERTEX.z += (gust + 0.7) * sway * low * low;
		VERTEX.x += sin(kv_clock * 3.1 + rest.y * 5.0) * sway * 0.22 * low;
	}
	near = 1.0 - smoothstep(1.2, 4.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

// A strap: 1 inside, and how near its edge.
bool strap(float at, float half_) {
	return abs(at) < half_;
}

void fragment() {
	float down = -rest.y;
	float side_ = abs(rest.x);
	bool on_arm = arm > 0.0;
	if (on_arm && arm > sleeve || !on_arm && down > ends) {
		discard;
	}
	vec3 base = mix(dye, second, COLOR.a) * COLOR.rgb;
	Weave w = weave_at(UV2, near, base);
	float dark = 1.0, metal = 0.0, glint = 0.0;
	bool front = rest.z > 0.0 && !on_arm;
	if (style == 8) {                                                     // apron: a bib, strings round the neck
		bool bib = front && side_ < 0.135 && down > 0.13;
		bool string_ = down <= 0.14 && strap(side_ - 0.085 - 0.1 * max(0.05 - down, 0.0), 0.011) || !front && !on_arm && strap(down - 0.40, 0.012);
		if (!bib && !string_) {
			discard;
		}
		dark *= 1.0 - 0.5 * max(weave_line(side_ - 0.125, 9.0, 0.0012), weave_line(down - 0.145, 9.0, 0.0012));
		dark *= 1.0 - 0.6 * float(bib && abs(down - 0.36) < 0.0016 && side_ < 0.08);
	} else if (style == 4) {                                              // waders: a bib to the chest, two straps with clips
		if (on_arm || down < 0.27 && !strap(side_ - 0.085, 0.017)) {
			discard;
		}
		if (down < 0.27) {
			w = weave_at(UV2, near, second);
			metal = float(front && down > 0.235);
		}
		dark *= 1.0 - 0.5 * weave_line(down - 0.285, 9.0, 0.0020);
	} else if (style == 5) {                                              // the straps of a rucksack
		if (on_arm || !strap(side_ - 0.092 - 0.05 * smoothstep(0.10, 0.36, down), 0.016) || down > 0.33) {
			discard;
		}
		dark *= 1.0 - 0.4 * weave_line(side_ - 0.092 - 0.05 * smoothstep(0.10, 0.36, down) + 0.012, 0.024, 0.001);
		metal = float(front && abs(down - 0.24) < 0.016);
	} else if (style == 6) {                                              // a cloth over one shoulder and across
		float across = (rest.x * 0.80 + (down - 0.20) * 0.62);
		if (on_arm || !strap(across, 0.036 + 0.010 * coat_noise(vec2(down * 14.0, 1.0)))) {
			discard;
		}
		dark *= mix(0.55, 1.05, abs(sin(across * 120.0)));
	} else if (style < 4) {                                               // what has a front that closes
		float open = style == 1 ? 0.075 : style == 0 ? 0.028 : 0.0;
		float lapel = (style == 1 ? 0.085 : style == 0 ? 0.075 : 0.0) * (1.0 - smoothstep(0.02, style == 1 ? 0.24 : 0.17, down));
		float edge = open + lapel * (style == 1 ? -0.7 : 1.0);
		if (front) {
			dark *= 1.0 - 0.65 * (1.0 - smoothstep(0.0, 0.0035, abs(rest.x - edge)));
			if (style == 1) {
				float fold = 0.115 * (1.0 - smoothstep(0.0, 0.26, down)) + 0.004;      // the lapels
				dark *= 1.0 - 0.55 * (1.0 - smoothstep(0.0, 0.004, abs(side_ - fold))) * step(down, 0.26);
			}
			vec2 b = style == 1 ? vec2(side_ - 0.062, mod(down - 0.27, 0.105) - 0.0525) : vec2(rest.x + 0.012, mod(down - 0.20, 0.115) - 0.057);
			float r = style == 1 ? 0.0125 : 0.0095;
			float button = (style == 2 ? 0.0 : step(style == 1 ? 0.27 : 0.18, down) * (style == 3 ? step(down, 0.36) : 1.0)) * (1.0 - smoothstep(r - 0.0015, r, length(b)));
			if (style == 1) {
				w.colour = mix(w.colour, second, button);
				metal = button * float(weave == 2);
			} else {
				w.colour = mix(w.colour, vec3(0.030, 0.022, 0.018), button);
			}
			w.rough = mix(w.rough, 0.35, button);
			if (style == 2) {                                             // a zip with teeth
				float zip = 1.0 - smoothstep(0.005, 0.006, abs(rest.x));
				w.colour = mix(w.colour, vec3(0.30) * (0.5 + 0.5 * step(0.5, fract(down / 0.004))), zip);
			}
		}
		if (yoke > 0.0) {
			float top_ = 1.0 - smoothstep(0.0, 0.0015, on_arm ? arm - 0.10 : down - yoke);
			Weave y = weave_at(UV2, near, second);
			w.colour = mix(w.colour, y.colour, top_);
			dark *= 1.0 - 0.5 * weave_line((on_arm ? arm - 0.10 : down - yoke), 9.0, 0.0018);
		} else if (style != 3) {
			dark *= on_arm ? 1.0 : 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.003, abs(down - 0.13 - 0.02 * cos(rest.x * 14.0))));
		}
		if (band > 0.0) {
			glint = on_arm ? step(abs(arm - 0.40), 0.024) : step(abs(down - band), 0.026);
		}
		if (on_arm && sleeve < 5.0) {
			dark *= 1.0 - 0.5 * weave_line(arm - sleeve + 0.018, 9.0, 0.0016);
		} else if (on_arm) {
			dark *= 1.0 - 0.45 * weave_line(arm - 0.475, 9.0, 0.0022);          // the cuff
		}
		if (badge && on_arm && rest.x > 0.0) {                              // a porter's brass plate on a band
			vec2 b = vec2(arm - 0.155, rest.z - 0.055);
			float band_ = step(abs(b.x), 0.014);
			w.colour = mix(w.colour, vec3(0.10, 0.06, 0.04), band_);
			metal = 1.0 - smoothstep(0.030, 0.032, length(b));
		}
	}
	float damp = max(wet, soaked);
	vec3 drops = coat_drops(UV2, damp * (1.0 - w.drinks), near);
	float shine = damp * (0.55 + 0.45 * coat_noise(UV2 * vec2(40.0, 7.0)));
	vec3 c = w.colour * dark;
	c = mix(c, second * mix(0.8, 1.15, coat_noise(rest.xy * 90.0)), metal);
	c = mix(c, vec3(0.62, 0.64, 0.62), glint);
	ALBEDO = c * mix(1.0, mix(0.72, 0.38, w.drinks), mix(shine, damp, w.drinks));
	ROUGHNESS = mix(mix(w.rough, 0.42, max(metal, glint)), mix(min(w.rough, 0.28), 0.66, w.drinks), shine) * (1.0 - 0.6 * drops.z);
	SPECULAR = mix(mix(0.30, 0.55, metal), 0.50, shine);
	METALLIC = metal * 0.75;
	EMISSION = vec3(0.045) * glint;                                        // it finds light where nothing else does
	NORMAL_MAP = vec3(clamp(vec2(0.5) + drops.xy * vec2(0.5, -0.5) + w.rise * 0.5, 0.0, 1.0), 1.0);
	NORMAL_MAP_DEPTH = 0.9;
	if (!FRONT_FACING) {
		ALBEDO *= 0.35;
		ROUGHNESS = 0.9;
	}
}
