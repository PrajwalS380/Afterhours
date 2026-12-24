// One surface of chapter 48: a large picture (4 m) for colour and slope, a small one (40 cm) for grain, and water.
// UV is in metres: x to the right, y down the wall or towards the viewer on the floor.
// Vertex colour, painted by the house maker: red = how sheltered from rain, green = dirt, blue = polished by touch. White on
// meshes without colours would mean "all of it", so `painted` says whether to read it.
uniform sampler2D colour_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D form_tex : filter_linear_mipmap_anisotropic, repeat_enable;      // slope x, slope y, height
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;     // slope x, slope y, tone
uniform float metres = 4.0;                // width of the large picture
uniform float bands = 0.0;                 // rows in it that may be shifted, so the square never shows. 0: none, two looks are mixed
uniform bool turned = false;               // the rows run up and down
uniform vec3 tint : source_color = vec3(1.0);
uniform float porous = 0.3;
uniform float rough_dry = 0.8;
uniform float rough_wet = 0.25;
uniform float metal = 0.0;
uniform float grain_tone = 0.25;
uniform float grain_depth = 1.0;
uniform bool painted = false;
uniform float wet : hint_range(0.0, 1.0) = 0.0;   // 0 dry, 0.35 damp, 0.75 wet, 1 water stands in the low places
uniform bool from_place = false;           // blocks without UV: metres are taken from where the block stands

#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/water/kv_mud.gdshaderinc"

#ifdef KV_GLASS
uniform float glass = 0.15;                // how much clean glass hides
#endif

#ifdef KV_WATER
#include "res://game/kv/water/kv_wet.gdshaderinc"
#endif

#ifdef KV_STORED
#include "res://game/kv/light/kv_stored_light.gdshaderinc"
#endif

#ifdef KV_COATS
#include "res://game/kv/world/houses/kv_coats.gdshaderinc"
varying float high;
#endif

varying vec3 place;
varying vec3 facing;

void lay_by_place(mat4 model, vec3 vertex, inout vec2 uv, vec3 normal, inout vec3 tangent, inout vec3 binormal) {
	vec3 at = (model * vec4(vertex, 1.0)).xyz;
	vec3 n = normalize(mat3(model) * normal);
	vec3 a = abs(n);
	vec3 right = a.y > 0.6 ? vec3(1.0, 0.0, 0.0) : a.x > a.z ? vec3(0.0, 0.0, -sign(n.x)) : vec3(sign(n.z), 0.0, 0.0);
	vec3 down = a.y > 0.6 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, -1.0, 0.0);
	uv = vec2(dot(at, right), dot(at, down));
	tangent = normalize(transpose(mat3(model)) * right);
	binormal = -normalize(transpose(mat3(model)) * down);
}

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	if (from_place) {
		lay_by_place(MODEL_MATRIX, VERTEX, UV, NORMAL, TANGENT, BINORMAL);
	}
#ifdef KV_COATS
	high = VERTEX.y;
#endif
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
#ifdef KV_STORED
	kv_strip = CUSTOM0;
	kv_where = CUSTOM1;
	kv_groups = CUSTOM2;
#endif
}

void fragment() {
#ifdef KV_HOLE
	if (in_hole((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) {
		discard;
	}
#endif
	vec2 m = turned ? UV.yx : UV;
	vec2 uv = m / metres;
	vec2 gx = dFdx(uv);
	vec2 gy = dFdy(uv);
	vec3 c;
	vec3 f;
	if (bands > 0.0) {                      // each row slides along by its own amount: the seam lies in the joint
		float row = floor(uv.y * bands);
		uv.x += chance(row) + chance(floor(row / bands) + 0.5);
		c = textureGrad(colour_tex, uv, gx, gy).rgb;
		f = textureGrad(form_tex, uv, gx, gy).rgb;
		c *= 0.93 + 0.14 * chance(row + 7.0);
	} else {                                // two places of the same wall, mixed along a ragged border
		vec2 other = uv * vec2(-1.0, 1.0) * 0.83 + vec2(0.37, 0.61);
		vec3 f1 = textureGrad(form_tex, uv, gx, gy).rgb;
		vec3 f2 = textureGrad(form_tex, other, gx, gy).rgb;
		float where = texture(grain_tex, UV * 0.071).b * 0.7 + texture(grain_tex, UV.yx * 0.043).b * 0.7 - 0.2;
		float k = smoothstep(0.42, 0.58, where + (f2.b - f1.b) * 0.25);
		f2.r = 1.0 - f2.r;
		c = mix(textureGrad(colour_tex, uv, gx, gy).rgb, textureGrad(colour_tex, other, gx, gy).rgb, k);
		f = mix(f1, f2, k);
	}
	float own_rough = rough_dry;
	float own_porous = porous;
	vec3 g = texture(grain_tex, (turned ? UV.yx : UV) * 2.5).rgb;
	float far = clamp(length(fwidth(UV)) * 160.0, 0.0, 1.0);      // grain below a dot's size is only noise
#ifdef KV_COATS
	lay_coats(grain_tex, UV, COLOR.a, high, far, c, f, own_rough, own_porous);
#endif
	// nearer than half a metre the same grain comes once more, six times finer: dots of 0.13 mm
	float close = 1.0 - clamp(length(fwidth(UV)) * 1100.0 - 0.15, 0.0, 1.0);
	vec3 g3 = texture(grain_tex, (turned ? UV.yx : UV) * 15.0 + 0.37).rgb;
	float tone = ((g.b - 0.5) * (1.0 - far) + (g3.b - 0.5) * 0.8 * close) * grain_tone;
	vec2 slope = (f.rg - 0.5) * 2.0 + ((g.rg - 0.5) * (1.0 - far) + (g3.gr - 0.5) * 0.8 * close) * 2.0 * grain_depth;
	if (turned) {
		slope = vec2(-slope.y, -slope.x);
	}

	float shelter = painted ? COLOR.r : 0.0;
	float dirt = painted ? COLOR.g : 0.0;
	float touched = painted ? COLOR.b : 0.0;
	float up = smoothstep(0.5, 0.9, facing.y);
	// on a wall water comes in streaks that start somewhere and run down; on the ground it's everywhere
	float streak = texture(grain_tex, vec2(UV.x * 0.61, UV.y * 0.035)).b * 0.6 + texture(grain_tex, vec2(UV.x * 0.17, UV.y * 0.02 + 0.3)).b * 0.6;
	float w = wet * (1.0 - shelter);
	float damp = smoothstep(0.0, 0.35, w * mix(smoothstep(0.62 - wet * 0.5, 0.86 - wet * 0.5, streak), 1.0, up));
	float film = smoothstep(0.35, 0.75, w * mix(0.62 + 0.3 * smoothstep(0.55, 0.8, streak), 1.0, up)) * damp;
	// puddles: the low places first, and only where the ground is flat
	float low = 1.0 - (f.b * 0.75 + g.b * 0.1 + texture(grain_tex, place.xz * 0.11).b * 0.45);
	float stand = up * smoothstep(0.0, 0.16, low - (1.04 - 0.36 * smoothstep(0.7, 1.0, w) - 0.4 * step(0.7, w)));
	stand *= step(0.7, w);
#ifdef KV_WATER
	vec4 lie = water_at(place.xz);
	float ragged = (f.b - 0.45) * 0.22 + (g.b - 0.5) * 0.05 + (texture(grain_tex, place.xz * 0.9).b - 0.5) * 0.10;          // water goes round the higher stones first
	stand = up * smoothstep(0.0, 0.05, filled - lie.r * 1.275 - ragged) * smoothstep(0.02, 0.1, filled);
	float runs = up * running * smoothstep(0.30, 0.72, lie.g + (0.5 - f.b) * 0.22);
	float stream = 0.0;
	vec3 torrent_ = vec3(0.0);
	if (torrent > 0.01 && abs(place.z) < half_lane && place.x < 103.0) {
		stream = up * torrent * smoothstep(0.75, 0.25, f.b * 0.55 + g.b * 0.35 - lie.g * 0.35);
		torrent_ = torrent_at(place.xz) * (1.0 - smoothstep(9.0, 24.0, distance(place, CAMERA_POSITION_WORLD)));
		runs = max(runs, stream);
	}
	damp = max(damp, max(stand, runs));
	film = max(film, max(stand, runs));
#endif

	vec3 base = c * tint;
	slope *= 1.0 - 0.6 * mud_on(base, damp, film, place.y, up, g.b, texture(grain_tex, UV * 0.23).b, f.b);
	vec3 dry = base * (1.0 + tone);
	dry = mix(dry, dry * 0.5 + vec3(0.012, 0.01, 0.008), dirt);
	vec3 soaked = dry * mix(vec3(1.0), dry / (max(max(dry.r, dry.g), dry.b) + 0.05), 0.25 * own_porous);   // wet colours are also fuller
	ALBEDO = mix(dry, soaked * (1.0 - 0.5 * own_porous) * (1.0 - 0.12 * film), damp);
	ALBEDO *= 1.0 - 0.5 * stand;
	float rough = own_rough - tone * 0.25 - touched * 0.35;
	rough = mix(rough, mix(rough, rough_wet, 0.35), damp);
	rough = mix(rough, rough_wet, film);
	ROUGHNESS = clamp(mix(rough, 0.03, stand), 0.03, 1.0);
	rime_on(ALBEDO, ROUGHNESS, up * (1.0 - stand), shelter, f.b, g.b, texture(grain_tex, UV * 0.19 + 0.4).b, smoothstep(0.75, 0.2, abs(place.z)) * step(place.x, 103.0));
	METALLIC = metal * (1.0 - dirt);
	SPECULAR = mix(0.5, 0.35, film);
	slope *= 1.0 - 0.35 * film;             // the film fills the smallest pits
	slope *= 1.0 - stand;
#ifdef KV_WATER
	slope += waves_at(place.xz, lie.ba, (runs - stream) * (1.0 - stand), stand) * up;
	slope += vec2(torrent_.x, -torrent_.y) * max(stream, stand * torrent);
	ALBEDO = mix(ALBEDO, vec3(0.42, 0.43, 0.40), torrent_.z * stream * 0.55);      // froth
#endif
	NORMAL_MAP = vec3(slope * 0.5 + 0.5, 1.0);
	AO = mix(0.75, 1.0, smoothstep(0.0, 0.5, f.b));
	AO_LIGHT_AFFECT = 0.3;
#ifdef KV_GLASS
	float clear = 1.0 - smoothstep(0.05, 1.0, f.b + dirt);
	clear = mix(clear, 1.0, 0.6 * film);    // rain washes the dust down and lets you see further in
	ROUGHNESS = mix(0.6, ROUGHNESS, clear);
	ALPHA = mix(0.85, glass, clear);
	ALPHA = max(ALPHA, 0.04 + 0.96 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0));      // from the side it's a mirror
#endif
#ifdef KV_WATER
	kv_shine = max(film * up * (1.0 - 0.8 * rime), stand);
	if (kv_shine > 0.01) {
		vec3 up_view = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		vec3 tilt = normalize((INV_VIEW_MATRIX * vec4(up_view, 0.0)).xyz + vec3(slope.x, 0.0, -slope.y) * mix(0.5, 1.0, stand));
		EMISSION += mirrored(place, normalize(CAMERA_POSITION_WORLD - place), tilt, mix(max(ROUGHNESS * 1.45, 0.30), 0.2, stand), mix(0.66, 1.0, stand)) * kv_shine;
	}
#endif
#ifdef KV_STORED
	kv_flat = normalize(NORMAL);
	EMISSION += ALBEDO * (1.0 - METALLIC) * stored_light(UV2) * mix(AO, 1.0, 0.7);
#endif
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}

#ifdef KV_STORED
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 come = LIGHT_COLOR * ATTENUATION;
	// the even part of this light is stored already: only the difference that small slopes make is added
	DIFFUSE_LIGHT += (nl - max(dot(kv_flat, LIGHT), 0.0)) * come / PI;
	if (nl > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float a = max(ROUGHNESS * ROUGHNESS, 0.002);
		float nh = max(dot(NORMAL, h), 0.0);
		float nv = max(dot(NORMAL, VIEW), 1e-4);
		float d = nh * nh * (a * a - 1.0) + 1.0;
		float spread = a * a / (PI * d * d);
		float hidden = 0.5 / max(mix(2.0 * nl * nv, nl + nv, a), 1e-4);
		vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
		vec3 f = f0 + (1.0 - f0) * pow(1.0 - max(dot(LIGHT, h), 0.0), 5.0);
#ifdef KV_WATER
		come *= 1.0 - kv_shine;                                       // wet ground: mirrored() does it
#endif
		SPECULAR_LIGHT += f * min(spread * hidden * nl, 60.0) * come * SPECULAR_AMOUNT;
	}
}
#endif

#if defined(KV_WATER) && !defined(KV_STORED)
// Lamps shine on wet ground by calculation (mirrored), so here they only light it.
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += nl * LIGHT_COLOR * ATTENUATION / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float a = max(ROUGHNESS * ROUGHNESS, 0.01);
	float nh = max(dot(NORMAL, h), 0.0);
	float d = nh * nh * (a * a - 1.0) + 1.0;
	SPECULAR_LIGHT += 0.04 * min(a * a / (PI * d * d), 40.0) * 0.25 * nl * LIGHT_COLOR * ATTENUATION * (1.0 - kv_shine);
}
#endif
