// Pavement / kerb concrete: slab joints every 1.2 m, stains, damp from the rain.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.26, 0.26, 0.27);
uniform float slab = 1.2;
uniform bool polished = false;     // an indoor red-oxide / IPS floor (D-1370): seamless, glossy, worn duller and lighter
uniform bool mosaic = false;       // D-1533: an old flat's mosaic (terrazzo) tiles: marble chips set in grey cement, polished, no puddles
uniform bool indoor = false;          // D-1576: under a roof: no rain puddles, old oil stains and scuffs instead
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
// D-1492: what a puddle mirrors, faked (the phone renderer has no screen-space reflections): the sky's glow by
// Fresnel, and the lit windows of the blocks all round as soft warm and white dots low in the reflection, wobbling
// with the rain's ripples.
uniform vec3 refl_horizon : source_color = vec3(0.11, 0.08, 0.11);
uniform vec3 refl_zenith : source_color = vec3(0.006, 0.008, 0.016);
uniform float refl_windows = 1.0;

float h21(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	bool upright = abs(wn.y) < 0.5;                      // D-1591: a wall: its pattern runs along and up it, and no water stands on it
	if (upright) {
		p = vec2(abs(wn.x) > abs(wn.z) ? world_pos.z : world_pos.x, world_pos.y);
	}
	vec2 g = abs(fract(p / slab + 0.5) - 0.5) * slab;   // distance to the nearest joint, m
	vec2 aa = fwidth(p) + 0.001;
	float joint = 1.0 - smoothstep(0.004, 0.004 + aa.x, g.x) * smoothstep(0.004, 0.004 + aa.y, g.y);
	float grain = texture(grain_noise, p * 0.7).r;
	float stain = smoothstep(0.55, 0.8, texture(grain_noise, p * 0.08).r);
	if (mosaic) {
		// Two sizes of chip: each cell of a fine grid holds one chip at a random spot, a random shade from near
		// white through greys to near black (most mid grey), on the grey cement between them.
		vec3 col = base_color * (0.92 + 0.12 * grain);
		// D-1538: three sizes packed close (chips cover most of a real terrazzo floor), the white ones softer: sparse
		// bright chips on dark cement read as snow or spilt sugar
		for (int o = 0; o < 3; o++) {
			float sc = o == 0 ? 40.0 : (o == 1 ? 78.0 : 150.0);
			vec2 q = p * sc + float(o) * 17.3;
			vec2 cell = floor(q);
			float r = h21(cell);
			vec2 at = vec2(h21(cell + 7.1), h21(cell + 3.3)) - 0.5;
			float d = length(fract(q) - 0.5 - at * 0.35);
			float chip = 1.0 - smoothstep(0.33, 0.39, d);
			chip *= 1.0 - smoothstep(0.6, 1.2, fwidth(q.x) * 1.5);   // fade out once smaller than a pixel
			vec3 stone = r < 0.1 ? vec3(0.47, 0.455, 0.425) : (r < 0.22 ? vec3(0.15, 0.15, 0.15) :
				(r < 0.34 ? vec3(0.43, 0.38, 0.33) : base_color * (0.65 + 0.7 * h21(cell + 9.9))));
			col = mix(col, stone, chip * (o == 0 ? 0.95 : (o == 1 ? 0.8 : 0.6)));
		}
		float wear = smoothstep(0.45, 0.85, texture(grain_noise, p * 0.11 + 3.7).r);
		ALBEDO = col * mix(1.0, 0.45, joint) * mix(1.0, 1.08, wear) * mix(1.0, 0.86, stain * 0.6);
		ROUGHNESS = mix(0.28, 0.5, wear) + 0.2 * joint;
		SPECULAR = 0.5;
	} else if (polished) {
		// Feet wear the polish off in soft paths: lighter and duller there, never dark pools (dark wet patches on a
		// red floor read as blood). Fine hairline cracks instead of slab joints.
		float wear = smoothstep(0.45, 0.85, texture(grain_noise, p * 0.11 + 3.7).r);
		float crack = smoothstep(0.012, 0.0, abs(texture(grain_noise, p * 0.05).r - 0.5)) * 0.35;
		ALBEDO = base_color * (0.9 + 0.2 * grain) * mix(1.0, 1.22, wear) * (1.0 - crack);
		ROUGHNESS = mix(0.22, 0.55, wear);
	} else if (indoor) {
		float blot = texture(grain_noise, p * 0.052 + 1.9).r;
		float oil = smoothstep(0.66, 0.86, blot) * (0.6 + 0.4 * grain);     // C-09: soft old stains; hard dark ones read as puddles
		float scuff = smoothstep(0.62, 0.9, texture(grain_noise, vec2(p.x * 0.9, p.y * 0.12)).r) * 0.12;
		ALBEDO = base_color * (0.8 + 0.4 * grain) * mix(1.0, 0.82, stain) * mix(1.0, 0.5, joint) * mix(1.0, 0.68, oil) * (1.0 + scuff);
		ROUGHNESS = mix(0.72, 0.5, oil) - 0.1 * scuff;
		SPECULAR = 0.5;
	} else {
		// D-1485: puddles, not black blotches. Standing water gathers in a few soft, broad hollows (the noise at a
		// low frequency); it darkens the concrete and is nearly a mirror, with a damp darker ring round it, and the
		// joints hold water too. Grain and old stains still mark the dry slab.
		float hollow = texture(grain_noise, p * 0.045 + 0.37).r;
		float puddle = smoothstep(0.665, 0.675, hollow);   // a sharp waterline (a soft one lit up as a bright rim, D-1492)
		float damp = smoothstep(0.55, 0.66, hollow);
		if (upright) {
			puddle = 0.0;
			damp = smoothstep(0.5, 0.75, texture(grain_noise, vec2(p.x * 0.55, p.y * 0.03)).r);   // rain streaks
		}
		vec3 dry = base_color * (0.8 + 0.4 * grain) * mix(1.0, 0.82, stain) * mix(1.0, 0.5, joint);
		ALBEDO = dry * mix(1.0, 0.8, damp) * mix(1.0, 0.75, puddle);
		ROUGHNESS = mix(mix(0.62, 0.5, damp) - 0.12 * joint, 0.03, puddle);
		SPECULAR = mix(0.5, 0.6, puddle);
		if (puddle > 0.0) {
			vec2 rip = (vec2(texture(grain_noise, p * 1.7 + vec2(TIME * 0.31, 0.0)).r,
				texture(grain_noise, p * 1.7 + vec2(0.0, TIME * 0.27) + 5.3).r) - 0.5) * 0.022;
			vec3 n = normalize(vec3(rip.x, 1.0, rip.y));
			vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world_pos);
			vec3 r = reflect(-to_eye, n);
			float up = clamp(r.y, 0.0, 1.0);
			float fres = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, to_eye), 0.0, 1.0), 5.0);
			vec3 refl = mix(refl_horizon, refl_zenith, pow(up, 0.4));
			// windows: a grid over the reflected direction (round the horizon × up the facades), one in six lit
			vec2 cell = vec2(atan(r.z, r.x) * 20.0, up * 34.0);
			vec2 id = floor(cell);
			vec2 f = fract(cell);
			float pane = smoothstep(0.15, 0.3, f.x) * smoothstep(0.85, 0.7, f.x) * smoothstep(0.2, 0.35, f.y) * smoothstep(0.8, 0.65, f.y);
			float lit = step(0.83, h21(id)) * smoothstep(0.75, 0.3, up) * smoothstep(0.0, 0.03, up);
			vec3 warm = mix(vec3(1.0, 0.62, 0.3), vec3(0.75, 0.8, 0.9), step(0.5, h21(id + 7.0)));
			refl += warm * pane * lit * 0.7 * refl_windows;
			EMISSION = refl * (0.3 + 0.7 * fres) * puddle;   // a puddle is a dark mirror even looking down into it
		}
	}
}
