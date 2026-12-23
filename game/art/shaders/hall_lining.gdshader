shader_type spatial;
// The inside skin of LAST CALL's main buildings (D-3012): painted walls, laid floors, cast ceilings, beams, pillars and the
// tubes themselves. One material per sector.
//   UV      = metres on the face (walls: along, up; floors and ceilings: world x, z)
//   UV2     = how many lamps across and along
//   COLOR   = style / 15, what the face is / 7 (0 wall, 1 ceiling, 2 floor, 3 beam or pillar, 4 a burning tube),
//             metres per lamp across / 16, along / 16
//   CUSTOM0 = place in the lamp grid (x, z), metres above the floor, this floor's own number
#include "hall_light.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;

varying vec4 at;
varying vec4 what;
varying vec3 wn;

void vertex() {
	at = CUSTOM0;
	what = COLOR;
	wn = mat3(MODEL_MATRIX) * NORMAL;
}

float seam(float x, float period, float w) {
	float d = abs(fract(x / period + 0.5) - 0.5) * period;
	float aa = fwidth(x) + 0.0005;
	return (1.0 - smoothstep(w, w + aa, d)) * clamp(w * 2.0 / aa, 0.0, 1.0);
}

float seams(vec2 p, vec2 size, float w) {
	return max(seam(p.x, size.x, w), seam(p.y, size.y, w));
}

void fragment() {
	float style = floor(what.r * 15.0 + 0.5);
	float face = floor(what.g * 7.0 + 0.5);
	vec2 cs = what.ba * 16.0;
	float h = at.z;
	float seed = floor(at.w * 64.0 + 0.5) / 64.0;             // the same for every pixel of the floor
	vec2 p = UV;
	float big = texture(grain_tex, p * 0.045 + seed * 0.37).x * 0.55 + texture(grain_tex, p * 0.17 + seed).y * 0.45;
	float fine = texture(grain_tex, p * 0.9 + 0.3).x;
	float drip = texture(grain_tex, vec2(p.x * 0.42 + seed, p.y * 0.04)).x;
	vec3 c = vec3(0.5);
	vec3 glow = vec3(0.0);
	float rough = 0.8;
	float shine = 0.0;                                        // how clearly the floor mirrors the tubes
	float t = fract(seed * 13.7);
	if (face > 3.5) {
		vec2 id = floor(at.xy);
		float on = hall_lamp(id, seed) * power;
		ALBEDO = vec3(0.35);
		EMISSION = hall_tint(style, id, seed) * on * 2.2;
	} else {
		if (face < 0.5) {                                     // ---- walls
			float dado = 1.25;
			if (style < 0.5) {                                // godown: whitewash over brick, grey oil paint below, tar line
				vec2 b = vec2(p.x + 0.115 * floor(p.y / 0.075), p.y);
				float br = seams(b, vec2(0.23, 0.075), 0.004);
				float thin = smoothstep(0.48, 0.62, big * 0.7 + fine * 0.3);
				c = mix(vec3(0.62, 0.6, 0.54), vec3(0.42, 0.2, 0.13) * (0.8 + 0.4 * hall_hash(floor(b / vec2(0.23, 0.075)))), thin * 0.75);
				c *= 1.0 - br * (0.12 + 0.3 * thin);
				if (h < dado) { c = mix(vec3(0.2, 0.23, 0.24), c, thin * 0.35); rough = 0.55; }
				c = mix(c, vec3(0.03), 1.0 - smoothstep(0.02, 0.03, abs(h - dado)));
			} else if (style < 1.5) {                         // homes: oil paint to the waist, distemper above
				vec3 low = t < 0.33 ? vec3(0.2, 0.36, 0.33) : (t < 0.66 ? vec3(0.42, 0.24, 0.2) : vec3(0.2, 0.28, 0.4));
				vec3 up = t < 0.33 ? vec3(0.62, 0.66, 0.52) : (t < 0.66 ? vec3(0.68, 0.58, 0.42) : vec3(0.6, 0.62, 0.6));
				c = h < dado ? low : up;
				rough = h < dado ? 0.38 : 0.85;
				c = mix(c, vec3(0.16, 0.12, 0.09), 1.0 - smoothstep(0.012, 0.02, abs(h - dado)));
			} else if (style < 2.5) {                         // the station: glazed tiles with the line's colour
				vec2 tile = vec2(0.3, 0.2);
				float g = hall_hash(floor(p / tile) + 3.0);
				c = vec3(0.6, 0.6, 0.55) * (0.92 + 0.12 * g);
				if (h > 1.6 && h < 2.0) { c = vec3(0.03, 0.3, 0.36) * (0.9 + 0.2 * g); }
				if (h < 0.2) { c = vec3(0.09, 0.1, 0.11); }
				c *= 1.0 - 0.55 * seams(p, tile, 0.003);
				rough = 0.18 + 0.1 * g;
			} else if (style < 3.5) {                         // the club: buttoned velvet over black panels, a neon line
				vec2 q = vec2(p.x + p.y, p.x - p.y) / 0.36;
				vec2 f = abs(fract(q) - 0.5) * 2.0;
				float fold = max(f.x, f.y);
				c = mix(vec3(0.17, 0.02, 0.07), vec3(0.03, 0.004, 0.015), smoothstep(0.6, 1.0, fold));
				if (h < 0.35 || h > 2.2) { c = vec3(0.03, 0.028, 0.035) * (1.0 - 0.5 * seam(p.x, 1.2, 0.004)); }
				float line = 1.0 - smoothstep(0.012, 0.02, abs(h - 2.24));
				float halo = exp(-abs(h - 2.24) * 5.0);
				glow = (vec3(1.0, 0.1, 0.45) * line * 2.0 + c * vec3(1.0, 0.1, 0.45) * halo * 2.4 + vec3(0.05, 0.003, 0.02) * halo) * power;
				rough = 0.7;
			} else {                                          // offices and stores: cream paint over a plywood dado
				vec3 up = t < 0.5 ? vec3(0.62, 0.58, 0.47) : vec3(0.5, 0.58, 0.55);
				float ply = texture(grain_tex, vec2(p.x * 2.4, p.y * 0.13)).x;
				c = h < 1.0 ? vec3(0.3, 0.17, 0.085) * (0.6 + 0.8 * ply) * (1.0 - 0.6 * seam(p.x, 1.2, 0.004)) : up;
				rough = h < 1.0 ? 0.45 : 0.85;
				c = mix(c, vec3(0.16, 0.09, 0.045), 1.0 - smoothstep(0.025, 0.03, abs(h - 1.0)));
			}
			if (style != 2.0 && style != 3.0) {
				c *= mix(0.72, 1.05, smoothstep(0.3, 0.65, big));
				c *= 1.0 - 0.3 * smoothstep(0.52, 0.66, drip) * smoothstep(0.8, 2.6, h);       // the roof leaks
				c *= 1.0 - 0.45 * smoothstep(0.45, 0.65, big) * (1.0 - smoothstep(0.0, 0.7, h)); // rising damp
				float hand = exp(-pow((h - 1.1) * 3.0, 2.0));                                    // years of hands and shoulders
				c *= 1.0 - 0.22 * hand * smoothstep(0.4, 0.6, fine * 0.4 + big * 0.6);
			}
			if (h < 0.12) { c = mix(vec3(0.07, 0.06, 0.055), c, 0.25); rough = 0.5; }            // skirting
			c *= mix(0.6, 1.0, smoothstep(0.0, 0.16, 2.75 - h)) * mix(0.72, 1.0, smoothstep(0.0, 0.22, h));
		} else if (face < 1.5) {                              // ---- ceilings
			if (style > 3.5) {                                // offices: tiles on a grid, some stained
				vec2 id = floor(p / 0.6);
				c = vec3(0.55, 0.55, 0.52) * (0.9 + 0.12 * hall_hash(id));
				c = mix(c, vec3(0.34, 0.25, 0.14), step(hall_hash(id + 9.0), 0.07) * smoothstep(0.35, 0.6, big));
				c *= 1.0 - 0.35 * seams(p, vec2(0.6), 0.012);
			} else if (style > 1.5 && style < 2.5) {          // the station: aluminium strips
				c = vec3(0.42, 0.44, 0.45) * (1.0 - 0.75 * seam(p.y, 0.15, 0.012));
				rough = 0.35;
			} else if (style > 2.5) {
				c = vec3(0.02, 0.018, 0.024);
			} else {                                          // cast concrete: the marks of the planks, leaks, soot
				float pl = floor(p.y / 0.3);
				c = (style < 0.5 ? vec3(0.36, 0.35, 0.33) : vec3(0.62, 0.61, 0.57)) * (0.93 + 0.1 * hall_hash(vec2(pl, 1.0)));
				c *= 1.0 - (style < 0.5 ? 0.3 : 0.08) * seam(p.y, 0.3, 0.004);
				float leak = smoothstep(0.56, 0.7, big);
				c = mix(c, vec3(0.2, 0.17, 0.12), leak * 0.55);
				c = mix(c, vec3(0.6, 0.6, 0.56), smoothstep(0.02, 0.0, abs(leak - 0.4)) * 0.3);
			}
		} else if (face < 2.5) {                              // ---- floors
			float wear = smoothstep(0.35, 0.7, big);
			if (style < 0.5) {                                // trowelled cement, bays marked in yellow, forklift tyres
				c = vec3(0.2, 0.195, 0.18) * mix(0.7, 1.15, big);
				c *= 1.0 - 0.5 * seams(p, vec2(3.0), 0.005);
				vec2 g = at.xy;                              // a lane down the middle, bays to both sides
				float mid = abs(g.y - UV2.y * 0.5) * cs.y;
				float side = abs(fract(g.x) - 0.5) * cs.x - cs.x * 0.5;
				float mark = max(1.0 - smoothstep(0.04, 0.05, abs(mid - 1.9)), (1.0 - smoothstep(0.04, 0.05, abs(side))) * step(1.9, mid));
				c = mix(c, vec3(0.5, 0.33, 0.03), mark * smoothstep(0.3, 0.5, fine * 0.6 + big * 0.4) * 0.8);
				float tyre = (1.0 - smoothstep(0.08, 0.16, abs(abs(mid - 0.2 * sin(p.x * 0.4)) - 0.55)));
				c *= 1.0 - 0.45 * tyre * smoothstep(0.4, 0.6, big);
				rough = 0.62; shine = 0.12;
			} else if (style < 1.5) {                         // mosaic tiles: marble chips in coloured cement, a border tile
				vec2 id = floor(p / 0.3);
				vec2 f = abs(fract(p / 0.3) - 0.5);
				float chip = smoothstep(0.55, 0.62, texture(grain_tex, p * 5.3).x);
				vec3 dark = t < 0.5 ? vec3(0.2, 0.07, 0.05) : vec3(0.05, 0.13, 0.12);
				vec3 pale = vec3(0.34, 0.3, 0.23);
				float aa = fwidth(p.x) / 0.3 + 0.01;
				float keep = clamp(1.6 - aa * 3.0, 0.0, 1.0);
				float star = 1.0 - smoothstep(-aa, aa, min(max(f.x, f.y) - 0.24, (f.x + f.y) - 0.34));      // an eight-pointed star
				float corner = 1.0 - smoothstep(-aa, aa, (1.0 - f.x - f.y) - 0.2);                     // a diamond where four tiles meet
				c = mix(pale, dark, mix(0.36, max(star * (1.0 - step(f.x + f.y, 0.12)), corner), keep));
				c *= 0.85 + 0.25 * hall_hash(id);
				c = mix(c, vec3(0.42, 0.4, 0.35), chip * 0.4 * keep);
				c *= (1.0 - 0.45 * seams(p, vec2(0.3), 0.0015)) * mix(0.7, 1.05, 1.0 - wear * 0.5);
				rough = 0.3; shine = 0.3;
			} else if (style < 2.5) {                         // granite slabs
				vec2 id = floor(p / vec2(1.2, 0.6));
				float sp = texture(grain_tex, p * 6.7).y;
				c = vec3(0.2, 0.2, 0.21) * (0.86 + 0.16 * hall_hash(id)) * (0.8 + 0.4 * sp);
				c *= 1.0 - 0.5 * seams(p, vec2(1.2, 0.6), 0.002);
				rough = 0.2; shine = 0.5;
			} else if (style < 3.5) {                         // black gloss, and a dance floor of lit glass in the middle
				vec2 g = abs(at.xy - UV2 * 0.5) * cs;
				vec2 id = floor(p / 0.75);
				c = vec3(0.02, 0.02, 0.024);
				if (g.x < 6.0 && g.y < 4.5) {
					float beat = hall_hash(id + floor(TIME * 1.6) * 0.37);
					vec3 col = 0.5 + 0.5 * cos(6.2832 * (hall_hash(id) + TIME * 0.05 + vec3(0.0, 0.33, 0.6)));
					col = mix(col, vec3(1.0, 0.1, 0.5), 0.45);
					vec2 f = abs(fract(p / 0.75) - 0.5);
					float pane = 1.0 - smoothstep(0.43, 0.47, max(f.x, f.y));
					glow = col * col * pane * (0.05 + 0.55 * smoothstep(0.55, 0.9, beat)) * (1.0 - 0.7 * dot(f, f) * 2.0) * power;
				}
				rough = 0.12; shine = 0.75;
			} else {                                          // Kota stone: grey-green slabs, polished where people walk
				vec2 id = floor(p / 0.55);
				c = vec3(0.15, 0.18, 0.165) * (0.75 + 0.45 * hall_hash(id)) * mix(0.8, 1.1, fine);
				c *= 1.0 - 0.45 * seams(p, vec2(0.55), 0.003);
				rough = 0.3; shine = 0.32;
			}
			rough = mix(rough, min(rough + 0.35, 1.0), wear);
			shine *= 1.0 - 0.75 * wear;
			c *= 1.0 - 0.3 * smoothstep(0.55, 0.7, fine * 0.5 + big * 0.5);
			// dust and shade where the floor meets the walls
			vec2 e = min(at.xy, UV2 - at.xy) * cs;
			c *= mix(0.55, 1.0, smoothstep(0.0, 0.45, min(e.x, e.y)));
		} else {                                              // ---- beams and pillars take the ceiling's paint
			c = style > 2.5 && style < 3.5 ? vec3(0.025) : (style < 0.5 ? vec3(0.4, 0.39, 0.36) : vec3(0.6, 0.58, 0.53));
			c *= mix(0.7, 1.05, big);
			if (h < 1.0) { c *= 0.6; }
		}
		vec3 n = normalize(wn);
		vec3 e = c * 0.8 * hall_light(at.xy, h, UV2, cs, n, style, seed);
		if (shine > 0.01) {                                   // the nearest tubes mirrored in the polish
			vec3 r = reflect(mat3(INV_VIEW_MATRIX) * -VIEW, n);
			vec2 hit = at.xy + r.xz * (LAMP_H - h) / max(r.y, 0.05) / cs;
			vec2 id = floor(hit);
			if (id.x > -0.5 && id.y > -0.5 && id.x < UV2.x - 0.5 && id.y < UV2.y - 0.5) {
				vec2 d = (hit - id - 0.5) * cs;
				d.x -= clamp(d.x, -0.6, 0.6);
				float s = 0.03 + rough * 0.7;
				float streak = exp(-0.5 * dot(d, d) / (s * s)) * 0.05 / (0.05 + s);
				float fr = 0.12 + 0.88 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
				e += hall_tint(style, id, seed) * hall_lamp(id, seed) * streak * shine * fr * 2.5;
			}
		}
		ALBEDO = c;
		ROUGHNESS = rough;
		SPECULAR = 0.4;
		EMISSION = e * power + glow;
	}
}
