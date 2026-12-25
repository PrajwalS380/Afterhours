shader_type spatial;
// The rock that rises (K-40): broken basalt from the bottom of the harbour. One picture (rock_form: slope and height) laid on
// from the sides; colours by calculation. It rides with its body: everything is worked out where it stands on the rock.
// COLOR: r = walked on, g = near an edge one can fall from, b = hollow. UV2 isn't used.
render_mode cull_back;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D form_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float metres = 6.0;
uniform float wet : hint_range(0.0, 1.0) = 0.75;
uniform float runs = 0.0;                  // 1: water pours off it … 0
uniform float snow = 0.0;                  // on its top
uniform highp float now = 0.0;
uniform float frozen = 0.0;                // 0: just out of the sea, no frost … 1 as everything else
uniform float cracks = 0.0;                // how far the ledge is cracked
uniform float cave = 1.0;                  // how dark it gets in its hollows
uniform float sparkle = 0.0;                // sea sparkle: what lives in the sea glows on the wet stone where no other light comes
uniform float through = 0.4;               // how much of the fog it feels: so big and black a thing shows where a person doesn't
varying highp vec3 on;                     // where on the rock
varying vec3 out_way;
varying highp vec3 place;

float soft(highp vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	on = VERTEX;
	out_way = NORMAL;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(out_way);
	vec3 a = abs(n);
	a *= a;
	a *= a;
	// only the sides it really faces: one laid on from above would hang down a steep wall in long streaks
	vec3 share = max(a - 0.4 * max(a.x, max(a.y, a.z)), 0.0);
	share /= share.x + share.y + share.z + 1e-4;
	highp vec2 ux = vec2(on.z, -on.y) / metres;
	highp vec2 uy = vec2(on.x, on.z) / (metres * 0.55);
	highp vec2 uz = vec2(on.x, -on.y) / metres + 0.37;
	vec2 dx1 = dFdx(ux); vec2 dy1 = dFdy(ux);
	vec2 dx2 = dFdx(uy); vec2 dy2 = dFdy(uy);
	vec2 dx3 = dFdx(uz); vec2 dy3 = dFdy(uz);
	vec3 fx = vec3(0.5);
	vec3 fy = vec3(0.5);
	vec3 fz = vec3(0.5);
	if (share.x > 0.01) fx = textureGrad(form_tex, ux, dx1, dy1).rgb;
	if (share.y > 0.01) fy = textureGrad(form_tex, uy, dx2, dy2).rgb;
	if (share.z > 0.01) fz = textureGrad(form_tex, uz, dx3, dy3).rgb;
	vec2 sx = (fx.rg - 0.5) * 2.0;
	vec2 sy = (fy.rg - 0.5) * 2.0;
	vec2 sz = (fz.rg - 0.5) * 2.0;
	float walked = smoothstep(0.35, 0.65, COLOR.r) * smoothstep(0.6, 0.9, n.y);
	sy *= mix(1.0, 0.45, walked);          // thousands of tides wore it down
	vec3 bend = vec3(0.0, sx.y, sx.x) * share.x + vec3(sy.x, 0.0, -sy.y) * share.y + vec3(sz.x, sz.y, 0.0) * share.z;
	float h = dot(vec3(fx.b, fy.b, fz.b), share);

	vec2 fine_at = share.y > 0.5 ? on.xz : share.x > share.z ? on.zy : on.xy;
	vec3 g = texture(grain_tex, fine_at * 1.7).rgb;
	float wide = texture(grain_tex, on.xz * 0.043 + on.y * 0.031).b;
	float wide2 = texture(grain_tex, vec2(on.x + on.z, on.y * 1.6) * 0.071 + 0.3).b;
	float far = clamp(length(fwidth(fine_at)) * 90.0, 0.0, 1.0);
	bend += vec3(g.r - 0.5, 0.0, g.g - 0.5) * (1.0 - far) * 0.9;

	// stone: black, grey and a little brown, each block its own; bands where one flow lay on another
	float band = texture(grain_tex, vec2(on.y * 0.055 + wide * 0.10, 0.31)).b;
	vec3 c = mix(vec3(0.030, 0.031, 0.034), vec3(0.088, 0.086, 0.082), h * 0.75 + (g.b - 0.5) * 0.5 * (1.0 - far) + (wide2 - 0.5) * 0.9);
	c = mix(c, vec3(0.105, 0.078, 0.058), smoothstep(0.54, 0.66, band) * 0.55);
	c *= mix(0.42, 1.0, smoothstep(0.02, 0.30, h));                                   // dark in the cracks
	// what grew on it down there: weed on what looks up, limpets in patches
	float up = smoothstep(0.15, 0.75, n.y + bend.y * 0.25);
	float weed = smoothstep(0.52, 0.64, wide * 0.75 + wide2 * 0.35 + up * 0.10 - walked * 0.16 - h * 0.08);
	c = mix(c, mix(vec3(0.016, 0.026, 0.010), vec3(0.050, 0.058, 0.018), g.b * 0.7 + h * 0.3), weed * 0.85);
	float shells = smoothstep(0.60, 0.72, texture(grain_tex, on.zx * 0.061 + on.y * 0.047 + 0.6).b + 0.08 * h) * (1.0 - weed) * (1.0 - walked * 0.7);
	vec2 cell = fine_at * 9.0;
	vec2 id = floor(cell);
	float own = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	float dot_ = smoothstep(0.40, 0.26, length(fract(cell) - 0.5 + (own - 0.5) * 0.35)) * step(0.35, own);
	c = mix(c, vec3(0.36, 0.34, 0.30), shells * mix(dot_, 0.30, far) * 0.8);
	// the way: worn, lighter, with grit; and its edge lighter still: whoever misses it falls
	c = mix(c, mix(vec3(0.15, 0.146, 0.137), vec3(0.27, 0.262, 0.245), h * 0.6 + g.b * 0.4), walked * 0.9);
	float rim = smoothstep(0.25, 0.75, COLOR.g + (h - 0.5) * 0.35 + (g.b - 0.5) * 0.2);
	c = mix(c, vec3(0.40, 0.39, 0.37) * (0.75 + 0.5 * h), rim * mix(0.45, 0.80, walked));
	float gap = smoothstep(0.10, 0.02, h) * walked * cracks;
	c *= 1.0 - 0.8 * gap;
	c *= 1.0 - 0.55 * COLOR.b * cave;

	// water: wet all over, and it runs down in streaks
	float pour = 0.0;
	if (runs > 0.01) {
		highp float round_ = atan(on.z, on.x) / TAU;
		float s1 = soft(vec2(round_ * 300.0 + bend.x * 0.4, on.y * 0.30 + now * 2.6));
		float s2 = soft(vec2(round_ * 130.0, on.y * 0.16 + now * 1.7));
		pour = smoothstep(0.52, 0.80, (s1 + s2) * 0.5 + runs * 0.08 + (0.5 - h) * 0.10) * runs * (1.0 - 0.7 * up);
	}
	float film = clamp(wet * 0.75 + runs * 0.4, 0.0, 1.0) * (0.45 + 0.55 * smoothstep(0.35, 0.60, wide2 + (1.0 - h) * 0.15));
	c *= 1.0 - 0.35 * film;
	c = mix(c, vec3(0.24, 0.28, 0.30), pour * 0.40);
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.88, 0.30, film), 0.22, pour);
	SPECULAR = 0.45;
	vec3 m = normalize(n + bend * mix(1.0, 0.55, pour));
	float white = up * smoothstep(0.30, 0.75, snow * 0.95 + wide * 0.45 - 0.22 + (1.0 - h) * 0.15);
	white *= mix(1.0, 0.55, walked * (1.0 - COLOR.g));
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.67, 0.72) * (0.86 + 0.2 * g.b), white);
	ROUGHNESS = mix(ROUGHNESS, 0.85, white);
	vec3 iced = ALBEDO;
	float iced_rough = ROUGHNESS;
	rime_on(iced, iced_rough, up * smoothstep(0.45, 0.85, n.y), 0.62 * (1.0 - up), h, mix(g.b, wide2, 0.8 * (1.0 - up)), wide, walked * (1.0 - rim) * 0.7);
	// snow lies first where it's flat, and longest along the edge: that's how one sees where it ends
	ALBEDO = mix(ALBEDO, iced, frozen * mix(0.55, 1.0, up));
	ROUGHNESS = mix(ROUGHNESS, iced_rough, frozen);
	ALBEDO = mix(ALBEDO, vec3(0.74, 0.79, 0.84), smoothstep(0.35, 0.60, COLOR.g + (g.b - 0.5) * 0.35) * walked * frozen * 0.75);
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * m, 0.0)).xyz);
	AO = mix(0.35, 1.0, smoothstep(0.0, 0.45, h)) * (1.0 - 0.6 * COLOR.b * cave);
	AO_LIGHT_AFFECT = 0.4;
	if (sparkle > 0.0) {
		float deep = smoothstep(0.30, 0.85, COLOR.b);
		if (deep > 0.0) {
			float patch_ = smoothstep(0.42, 0.80, soft(fine_at * 0.55 + on.y * 0.13) * 0.65 + (1.0 - h) * 0.40);
			float grain_ = mix(soft(fine_at * 46.0) * soft(fine_at * 19.0 + 5.0) * 2.4, 0.6, far);
			float moves = 0.62 + 0.38 * sin(now * 0.9 + soft(fine_at * 0.3) * 9.0);
			vec3 glow = mix(vec3(0.004, 0.030, 0.045), vec3(0.012, 0.088, 0.104), patch_) * (0.16 + patch_ * (0.28 + 1.1 * grain_ * grain_));
			EMISSION = glow * deep * moves * sparkle * 0.55 * (1.0 - 0.5 * walked);
		}
	}
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
	FOG.a *= mix(1.0, through, smoothstep(0.0, 9.0, distance(place, CAMERA_POSITION_WORLD)));
}
