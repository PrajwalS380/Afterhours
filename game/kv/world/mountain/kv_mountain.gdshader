shader_type spatial;
// Mountains (K-43): layered stone with snow on it. The colour bands follow the layers that also made the shape; one picture
// (rock_form: slope and height) is laid on from the sides, once big and once small, so it holds from 200 m and from 30 cm.
// COLOR: r = walked on, g = snow, b = hollow, a = 0 where it is ice.
render_mode cull_back;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D form_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 across = vec3(0.0, 1.0, 0.0);      // straight through the layers
uniform float bed = 8.0;                         // m, one layer
uniform float warm : hint_range(0.0, 1.0) = 0.3; // 0 blue-grey gneiss … 1 rust and ochre
uniform float through = 0.35;                    // how much of the fog so big a thing feels
varying highp vec3 on;
varying highp vec3 place;
varying vec3 out_way;

void vertex() {
	on = VERTEX;
	out_way = NORMAL;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 look(highp vec2 at, highp vec2 dx, highp vec2 dy) {
	return textureGrad(form_tex, at, dx, dy).rgb;
}

void fragment() {
	vec3 n = normalize(out_way);
	vec3 a = n * n;
	a *= a;
	a *= a;
	vec3 share = max(a - 0.4 * max(a.x, max(a.y, a.z)), 0.0);
	share /= share.x + share.y + share.z + 1e-4;
	highp float as_far = distance(place, CAMERA_POSITION_WORLD);
	// one side only is looked at: the one it faces most, chosen by grain so no line shows
	float luck = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	int side = luck < share.x ? 0 : luck < share.x + share.z ? 2 : 1;
	highp vec2 at = side == 0 ? vec2(on.z, -on.y) : side == 1 ? on.xz : vec2(on.x, -on.y);
	highp vec2 dx = side == 0 ? vec2(dFdx(on.z), -dFdx(on.y)) : side == 1 ? dFdx(on.xz) : vec2(dFdx(on.x), -dFdx(on.y));
	highp vec2 dy = side == 0 ? vec2(dFdy(on.z), -dFdy(on.y)) : side == 1 ? dFdy(on.xz) : vec2(dFdy(on.x), -dFdy(on.y));
	vec3 big = look(at / 23.0 + 0.31, dx / 23.0, dy / 23.0);
	vec3 mid = look(at / 5.2, dx / 5.2, dy / 5.2);
	float near = 1.0 - smoothstep(14.0, 34.0, as_far);
	vec3 fine = near > 0.0 ? look(at / 0.9 + 0.7, dx / 0.9, dy / 0.9) : vec3(0.5);
	vec2 s = (big.rg - 0.5) * 1.3 + (mid.rg - 0.5) * 1.7 + (fine.rg - 0.5) * 1.1 * near;
	vec3 bend = side == 0 ? vec3(0.0, s.y, s.x) : side == 1 ? vec3(s.x, 0.0, -s.y) : vec3(s.x, s.y, 0.0);
	float h = big.b * 0.35 + mid.b * 0.5 + mix(0.5, fine.b, near) * 0.15;
	float wide = texture(grain_tex, on.xz * 0.0091 + on.y * 0.0063).b;
	float wide2 = texture(grain_tex, vec2(on.x - on.z, on.y * 1.7) * 0.031 + 0.3).b;
	vec3 g = texture(grain_tex, at * 0.9).rgb;

	// stone: each layer has its own colour, thin bands in it
	float sway = textureLod(grain_tex, on.xz * 0.0045 + on.y * 0.002, 4.0).b - 0.5;      // slow, or it would look like marble
	highp float v = (dot(on, across) + sway * 14.0 + (h - 0.5) * 0.5) / bed;
	float lay = textureLod(grain_tex, vec2(v * 0.061, 0.31), 2.0).b;
	float thin = textureLod(grain_tex, vec2(v * 0.31, 0.77), 2.0).b;
	vec3 cold = mix(vec3(0.070, 0.076, 0.086), vec3(0.200, 0.198, 0.196), smoothstep(0.30, 0.70, lay));
	vec3 rust = mix(vec3(0.120, 0.074, 0.050), vec3(0.330, 0.235, 0.155), smoothstep(0.30, 0.70, lay));
	vec3 c = mix(cold, rust, warm * smoothstep(0.25, 0.6, wide2 * 0.6 + lay * 0.5));
	c *= 0.82 + 0.36 * smoothstep(0.35, 0.65, thin);
	c *= mix(0.38, 1.18, smoothstep(0.12, 0.72, h));
	c *= 0.80 + 0.40 * g.b;
	float up = n.y + bend.y * 0.35;
	// lichen where the sun gets, dark water stains below ledges
	c = mix(c, vec3(0.145, 0.150, 0.085), smoothstep(0.60, 0.72, wide2 + up * 0.12) * 0.35);
	c *= 1.0 - 0.45 * smoothstep(0.55, 0.75, texture(grain_tex, vec2((on.x + on.z) * 0.11, on.y * 0.012)).b) * smoothstep(0.55, 0.2, n.y);
	float walked = smoothstep(0.35, 0.65, COLOR.r) * smoothstep(0.55, 0.85, n.y);
	c = mix(c, mix(vec3(0.16, 0.152, 0.140), vec3(0.27, 0.26, 0.24), h * 0.6 + g.b * 0.4) * mix(vec3(1.0), vec3(1.1, 0.95, 0.80), warm), walked * 0.75);
	float open = 1.0 - smoothstep(0.55, 0.85, COLOR.b);
	c *= 1.0 - 0.45 * COLOR.b;
	float rough = mix(0.92, 0.70, h);
	rime_on(c, rough, smoothstep(0.35, 0.85, up), 1.0 - open, h, g.b, wide2, walked);

	// snow: thick where it lies, a dust on small ledges of a wall, none below what hangs over
	float lies = COLOR.g * 1.25 + (0.5 - h) * 0.55 + (wide2 - 0.5) * 0.35 + (n.y - 0.72) * 0.9 - walked * 0.12;
	float deep = smoothstep(0.44, 0.56, lies) * smoothstep(0.42, 0.62, n.y);
	float dust = smoothstep(0.42, 0.72, up + (0.5 - h) * 0.35 + (wide - 0.5) * 0.5) * 0.75;
	float white = max(deep, dust * (0.35 + 0.65 * COLOR.g)) * open;
	highp vec2 wind = vec2(on.x * 0.94 + on.z * 0.34, on.z * 0.94 - on.x * 0.34);
	vec2 rip = (texture(grain_tex, wind * vec2(0.055, 0.21)).rg - 0.5) * 0.9 + (g.rg - 0.5) * 0.35 * near;
	vec3 snow = mix(vec3(0.60, 0.67, 0.76), vec3(0.80, 0.83, 0.86), smoothstep(0.35, 0.65, texture(grain_tex, wind * vec2(0.055, 0.21)).b));
	snow *= mix(1.0, 0.82, walked) * (0.93 + 0.14 * g.b);
	c = mix(c, snow, white);
	rough = mix(rough, 0.80, white);
	bend = mix(bend, vec3(rip.x, 0.0, rip.y) + bend * 0.12, deep);

	// lake ice: dark, blue-green, with white cracks and blown snow
	float ice = 1.0 - smoothstep(0.35, 0.65, COLOR.a);
	// the walls of a crevasse: snow of a hundred winters, one band for each, bluer the deeper
	float old = ice * smoothstep(0.35, 0.65, COLOR.g);
	ice -= old;
	old *= 1.0 - deep;
	float year = textureLod(grain_tex, vec2(on.y * 0.33 + (wide2 - 0.5) * 0.25, 0.63), 1.0).b;
	vec3 firn = mix(vec3(0.46, 0.58, 0.70), vec3(0.09, 0.27, 0.42), smoothstep(0.15, 0.75, COLOR.b));
	c = mix(c, firn * (0.72 + 0.50 * smoothstep(0.35, 0.65, year)) * (0.85 + 0.3 * g.b), old);
	rough = mix(rough, 0.45, old);
	bend *= 1.0 - 0.7 * old;
	if (ice > 0.0) {
		float crack = smoothstep(0.30, 0.10, mid.b) + 0.7 * smoothstep(0.25, 0.08, look(on.xz / 14.0, dFdx(on.xz) / 14.0, dFdy(on.xz) / 14.0).b);
		vec3 deep_ = mix(vec3(0.012, 0.034, 0.044), vec3(0.040, 0.090, 0.102), wide2);
		vec3 i = mix(deep_, vec3(0.42, 0.52, 0.56), clamp(crack, 0.0, 1.0) * 0.65);
		float blown = smoothstep(0.50, 0.62, textureLod(grain_tex, wind * vec2(0.0031, 0.011) + 0.4, 2.0).b * 0.7 + 0.3 * texture(grain_tex, wind * vec2(0.012, 0.047)).b);
		i = mix(i, snow, blown * 0.9);
		c = mix(c, i, ice);
		rough = mix(rough, mix(0.12, 0.8, blown), ice);
		bend *= 1.0 - 0.94 * ice * (1.0 - blown);
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * normalize(n + bend * 0.85), 0.0)).xyz);
	AO = mix(mix(0.4, 1.0, smoothstep(0.05, 0.5, h)), 1.0, white) * (1.0 - 0.75 * COLOR.b);
	AO_LIGHT_AFFECT = 0.35;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
	FOG.a *= mix(1.0, through, smoothstep(0.0, 9.0, as_far));
}
