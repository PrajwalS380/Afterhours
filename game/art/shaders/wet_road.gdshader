// The wet-road trick (Realism Book Ch 13.3), the signature of a rainy night on phones: asphalt with puddles,
// long vertical streaks of every bright light reflected towards the camera, rain rings in the puddles and the
// city glow mirrored where water faces the sky. Works on the Mobile renderer; no screen-space reflections needed.
shader_type spatial;

const int MAX_LIGHTS = 12;

uniform vec3 base_color : source_color = vec3(0.105, 0.105, 0.108);   // D-1551: worn city asphalt (fresh tar is 0.04)
uniform float puddle_level : hint_range(0.0, 1.0) = 0.5;    // higher = fewer puddles
uniform float wet : hint_range(0.0, 1.0) = 1.0;
uniform float rain : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D puddle_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform int light_count = 0;
uniform vec4 light_pos[MAX_LIGHTS];   // xyz = world position, w = strength
uniform vec4 light_col[MAX_LIGHTS];
uniform float streak = 1.0;           // 0..1, the quality tier can lower it
uniform vec3 sky_glow : source_color = vec3(0.30, 0.15, 0.07);
uniform float refl_windows = 1.0;     // D-1492: lit windows of the blocks round about, mirrored in the puddles

varying vec3 world_pos;

#include "res://game/art/shaders/rain_cover.gdshaderinc"

float h21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Expanding rings where drops hit standing water; returns a normal tilt.
vec2 rings(vec2 p, float t) {
	vec2 acc = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 g = p * (3.0 + float(k) * 2.0) + float(k) * 7.7;
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5;
		float n = h21(id);
		vec2 c = vec2(fract(n * 13.0), fract(n * 29.0)) - 0.5;
		float life = fract(t * (0.9 + n) + n);
		vec2 d = f - c * 0.6;
		float r = length(d);
		float ring = sin((r - life * 0.45) * 60.0) * smoothstep(0.08, 0.0, abs(r - life * 0.45)) * (1.0 - life);
		acc += (r > 0.0001 ? d / r : vec2(0.0)) * ring;
	}
	return acc;
}

// Splashes (D-1231): where a drop lands, a tiny bright crown for a few hundredths of a second. Two layers of
// cells; each cell takes one drop at its own random moment.
float splashes(vec2 p, float t) {
	float acc = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 g = p * (5.0 + float(k) * 3.0) + float(k) * 3.1;
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5;
		float n = h21(id + 17.0);
		vec2 c = vec2(fract(n * 31.0), fract(n * 57.0)) - 0.5;
		float life = fract(t * (1.3 + n * 0.8) + n * 5.0);
		float r = length(f - c * 0.7);
		float size = 0.04 + life * 0.5;
		acc += smoothstep(size, size * 0.4, r) * (1.0 - smoothstep(0.0, 0.07, life));
	}
	return acc;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	// Dry under a roof and on anything facing down, i.e. ceilings (D-1237).
	float down = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float indoor = rain_covered(world_pos);
	float open_sky = (1.0 - indoor) * step(-0.5, down);
	float wet_here = wet * open_sky;
	float rain_here = rain * open_sky;
	float n = texture(puddle_noise, p * 0.035).r;
	float grain = texture(grain_noise, p * 0.45).r;
	float puddle = smoothstep(puddle_level, puddle_level + 0.04, n) * wet_here;
	float damp = smoothstep(puddle_level - 0.2, puddle_level, n);
	float film = wet_here * (0.55 + 0.45 * damp);                    // a thin water film everywhere, thicker near puddles
	// D-1551: what asphalt is made of: pale stone chips in dark binder (they fade out with distance by mipmaps), old
	// repair patches a shade apart from the road round them, and cracks sealed with tar.
	float chips = texture(grain_noise, p * 3.3).r;
	vec2 age = texture(puddle_noise, p * 0.021 + 0.37).rg;
	float vein = texture(puddle_noise, p * 0.13 + 0.61).r;
	float patched = smoothstep(0.56, 0.575, age.r);
	float crack = (1.0 - smoothstep(0.004, 0.012, abs(vein - 0.5))) * (1.0 - patched);
	vec3 tar = base_color * (0.72 + 0.56 * grain) * (0.62 + 0.76 * smoothstep(0.3, 0.75, chips));
	tar *= mix(1.0, 0.78, patched) * mix(1.0, 0.4, crack * smoothstep(0.42, 0.6, age.r + 0.12));
	ALBEDO = tar * mix(1.0, 0.5, max(puddle, film * 0.4));
	ALBEDO = mix(ALBEDO, vec3(0.13, 0.125, 0.115) * (0.8 + 0.4 * grain), indoor);   // indoors: dry, swept concrete
	ALBEDO = mix(vec3(0.33, 0.325, 0.3) * (0.86 + 0.28 * n), ALBEDO, step(-0.5, down));   // D-1552: a ceiling: old limewash, not tarmac
	ROUGHNESS = mix(mix(0.68 + 0.2 * grain, 0.28, film), 0.03, puddle);
	SPECULAR = mix(0.5, 0.15, puddle);     // D-1551: the standing water's sky is drawn below, in its own colour
	vec2 ring = rings(p, TIME) * rain_here * puddle;
	vec3 grit = texture(ripple_normal, p * 2.7).rgb;
	vec3 nm = mix(mix(vec3(0.5, 0.5, 1.0), grit, 0.35 * (1.0 - puddle)), vec3(0.5, 0.5, 1.0), puddle);
	NORMAL_MAP = normalize(nm + vec3(ring * 0.35, 0.0));

	// Streaks: compare the reflected view ray with the direction to each light. Narrow sideways, long
	// up-down, so every lamp becomes a tall shimmering column on the road (Ch 13.3 step 2).
	vec3 V = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 R = reflect(-V, vec3(0.0, 1.0, 0.0));
	float az_r = atan(R.z, R.x);
	float el_r = asin(clamp(R.y, -1.0, 1.0));
	float fres = 0.02 + 0.98 * pow(1.0 - clamp(V.y, 0.0, 1.0), 5.0);   // water F0 = 0.02 (step 4)
	float wobble = (grain - 0.5) * 0.05 + ring.x * 0.08;
	float width = mix(0.05, 0.016, puddle);
	vec3 acc = vec3(0.0);
	for (int i = 0; i < MAX_LIGHTS; i++) {
		if (i >= light_count) {
			break;
		}
		vec3 L = light_pos[i].xyz - world_pos;
		float dist = length(L);
		vec3 Ln = L / max(dist, 0.001);
		float az = az_r - atan(Ln.z, Ln.x) + wobble;
		az = mod(az + PI, TAU) - PI;
		float el = el_r - asin(clamp(Ln.y, -1.0, 1.0));
		float s = exp(-az * az / (width * width)) * exp(-el * el / 0.09);
		acc += light_col[i].rgb * light_pos[i].w * s / (1.0 + dist * 0.06);
	}
	float sky_face = puddle * fres;
	// D-1551: standing water at night is steel grey. The sodium glow mirrored as it is, this dimly, came out dark red:
	// pools of that on the ground must never be seen (no gore, not even by accident).
	float glow_l = dot(sky_glow, vec3(0.3, 0.55, 0.15));
	vec3 pool_sky = glow_l * vec3(0.85, 1.0, 1.25);
	// D-1492: the lit windows all round, low in the reflection, smeared into short columns by the water
	vec2 wcell = vec2((az_r + wobble) * 46.0, el_r * 12.0);
	vec2 wid = floor(wcell);
	vec2 wf = fract(wcell);
	float wpane = smoothstep(0.25, 0.45, wf.x) * smoothstep(0.75, 0.55, wf.x) * smoothstep(0.0, 0.4, wf.y) * smoothstep(1.0, 0.55, wf.y);
	float wlit = step(0.74, h21(wid)) * smoothstep(0.32, 0.12, el_r) * smoothstep(0.0, 0.03, el_r);
	vec3 wcol = mix(vec3(1.0, 0.62, 0.3), vec3(0.75, 0.8, 0.9), step(0.5, h21(wid + 7.0)));
	vec3 windows = wcol * wpane * wlit * puddle * (0.3 + 0.7 * fres) * 0.28 * refl_windows;
	float near = 1.0 - smoothstep(8.0, 14.0, length(CAMERA_POSITION_WORLD - world_pos));   // sub-pixel further out
	float splash = near > 0.0 ? splashes(p, TIME) * rain_here * wet_here * near : 0.0;
	ALBEDO = mix(ALBEDO, vec3(0.5, 0.52, 0.55), clamp(splash, 0.0, 1.0) * 0.5);
	EMISSION = (acc * mix(0.35, 1.0, puddle) * film * (0.35 + 0.65 * fres) * streak + pool_sky * sky_face * 0.35)
			+ (sky_glow + vec3(0.06)) * splash * 0.6 + windows;
	EMISSION += puddle * vec3(0.0045, 0.0055, 0.0075);
	EMISSION += sky_face * vec3(0.05, 0.07, 0.115);   // L-518: the moonlit clouds in the standing water
	// D-1551: the water film between the puddles mirrors the glowing sky too, blurred by the stones: a soft sheen that
	// grows toward the horizon. Without it the wet road was the one black hole in a lit street.
	float graze = 1.0 - clamp(V.y, 0.0, 1.0);
	EMISSION += (sky_glow + vec3(0.03, 0.035, 0.05)) * film * (1.0 - puddle) * (0.02 + 0.2 * graze * graze * graze)
			* (0.45 + 1.1 * smoothstep(0.3, 0.75, chips)) * mix(1.0, 0.55, crack);
}
