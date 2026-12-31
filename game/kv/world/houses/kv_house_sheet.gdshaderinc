// A whole house in one draw (K-11): the pictures of its surfaces lie one above the other in a stack, and each corner says which
// one it wears. tools/kv/house/versions.py writes the corners: UV metres, UV2.x layer, UV2.y shelter, shine and "a room",
// colour = tint as seen on a screen, alpha = how deep a painted wall is broken.
uniform sampler2DArray colour_stack : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray form_stack : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 form_of[15];                  // metres, rows that may be shifted, 1 = turned, metal
uniform vec4 feel_of[15];                  // rough dry, rough wet, porous, tone of the grain
uniform float wet : hint_range(0.0, 1.0) = 0.0;
instance uniform float lamps_on : hint_range(0.0, 1.0) = 0.0;      // bulbs shine
instance uniform vec4 under : source_color = vec4(0.55, 0.52, 0.46, 0.25);      // the coat below the newest one, as on the street wall; a: how many coats, in eighths
instance uniform vec4 third : source_color = vec4(0.55, 0.52, 0.46, 1.0);      // and the one below that
instance uniform vec4 room_light : source_color = vec4(1.0, 0.72, 0.42, 0.0);      // light in the rooms behind the windows; a: how much

#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/water/kv_mud.gdshaderinc"

const int GLASS = 15;
const int TILES = 16;
const int WINDOW = 17;

#ifdef KV_FADE
instance uniform float share : hint_range(0.0, 1.0) = 1.0;         // how many of the dots are there already
#endif

varying vec3 place;
varying vec3 facing;
varying flat int layer;
varying vec3 tint;
#ifdef KV_BAKED
varying vec3 stored;                       // the light that reaches a corner (KvBakedBuild)
uniform int glints = 0;                    // so many lamps mirror themselves in floors and tables: a stored light can't do that
uniform vec4 glint_at[6];                  // where they are, a: how strong
#endif

float chance(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float chance2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float blobs(vec2 p) {
	vec2 i = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(chance2(i), chance2(i + vec2(1.0, 0.0)), t.x), mix(chance2(i + vec2(0.0, 1.0)), chance2(i + vec2(1.0, 1.0)), t.x), t.y) - 0.5;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	layer = int(UV2.x + 0.5);
	tint = pow(COLOR.rgb, vec3(2.2));
#ifdef KV_BAKED
	stored = pow(CUSTOM0.rgb, vec3(2.2)) * room_light.a;
#endif
#ifdef KV_FADE
	// it lies over the finer version while that one goes, so it comes a little towards the eye
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	VERTEX += normalize(eye - VERTEX) * distance(eye, VERTEX) * 0.004;
#endif
}

void fragment() {
#ifdef KV_HOLE
	if (in_hole((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) {
		discard;
	}
#endif
	float more = UV2.y;
	float room = step(15.99, more);
	float shine = floor(mod(more, 16.0)) / 15.0;
	float shelter = clamp(fract(more) / 0.9, 0.0, 1.0);
	int pic = layer < 15 ? layer : layer == TILES ? 0 : 11;
	vec4 fo = form_of[pic];
	vec4 fe = feel_of[pic];
	bool turned = fo.z > 0.5;
	vec2 uv = (turned ? UV.yx : UV) / fo.x;
	vec2 gx = dFdx(uv);
	vec2 gy = dFdy(uv);
	float rough = fe.x;
	float porous = fe.z;
	if (fo.y > 0.0) {
		float row = floor(uv.y * fo.y);
		uv.x += chance(row) + chance(floor(row / fo.y) + 0.5);
	}
	vec3 c = textureGrad(colour_stack, vec3(uv, float(pic)), gx, gy).rgb;
	vec3 f = textureGrad(form_stack, vec3(uv, float(pic)), gx, gy).rgb;
	vec3 g = texture(grain_tex, (turned ? UV.yx : UV) * 2.5).rgb;
	float far = clamp(length(fwidth(UV)) * 160.0, 0.0, 1.0);
	float metal = fo.w;
	if (layer == 0 || layer == TILES) {                          // paint, plaster below it, brick below that
		float stain = dot(c, vec3(0.333)) / 0.466;
		float deep = 0.0;                                         // 1: the newest coat is gone, count: the last one, count + 1: the plaster
		float count = floor(under.a * 8.0 + 0.5);
		float broken = COLOR.a * 0.98;
		if (broken > 0.01) {                                      // as kv_coats.gdshaderinc does it, with fewer steps
			float loose = smoothstep(0.02, 0.3, broken) * (1.0 - smoothstep(0.93, 1.0, broken) * 0.6);
			float ragged = blobs(UV * 4.7) * 0.95 + blobs(UV * 16.0 + 3.0) * 0.5 * (1.0 - smoothstep(0.02, 0.06, length(fwidth(UV))));
			deep = 0.5 + broken * (count + 1.0) + (blobs(UV * 2.3 + 11.0) * 2.2 + ragged * min(count, 3.0)) * loose;
		}
		vec3 own = tint * mix(1.0, stain, 0.55);
		if (layer == TILES) {
			vec2 t = UV / 0.15;
			vec2 q = abs(fract(t) - 0.5);
			float gap = smoothstep(0.482 - fwidth(t.x), 0.49, max(q.x, q.y)) * (1.0 - smoothstep(0.2, 0.6, fwidth(t.x)));
			own = mix(tint * (0.9 + 0.14 * fract(sin(dot(floor(t), vec2(12.9898, 78.233))) * 43758.5453)), vec3(0.24, 0.22, 0.19), gap * 0.8);
			rough = mix(0.25, 0.9, gap);
			porous = 0.2;
			f = vec3(0.5, 0.5, 0.7);
		}
		vec3 plaster = vec3(0.40, 0.355, 0.29) * mix(1.0, stain, 0.5);
		float w = max(fwidth(deep), 0.03);
		c = mix(own, under.rgb * mix(1.0, stain, 0.55), smoothstep(1.0 - w, 1.0 + w, deep) * step(1.5, count));
		c = mix(c, third.rgb * mix(1.0, stain, 0.55), smoothstep(2.0 - w, 2.0 + w, deep) * step(2.5, count));
		c = mix(c, plaster, smoothstep(count - w, count + w, deep));
		if (deep > count + 1.0 - w) {
			vec2 b = UV / form_of[1].x;
			vec2 bx = dFdx(UV) / form_of[1].x;
			vec2 by = dFdy(UV) / form_of[1].x;
			float row = floor(b.y * form_of[1].y);
			b.x += chance(row) + chance(floor(row / form_of[1].y) + 0.5);
			float k = smoothstep(count + 1.0 - w, count + 1.0 + w, deep);
			c = mix(c, textureGrad(colour_stack, vec3(b, 1.0), bx, by).rgb, k);
			f = mix(f, textureGrad(form_stack, vec3(b, 1.0), bx, by).rgb, k);
		}
	} else {
		c *= tint;
	}
	float tone = (g.b - 0.5) * (1.0 - far) * fe.w;
	c *= 1.0 + tone;
	vec2 slope = (f.rg - 0.5) * 2.0 + (g.rg - 0.5) * 2.0 * (1.0 - far);
	if (turned) {
		slope = vec2(-slope.y, -slope.x);
	}
	float up = smoothstep(0.5, 0.9, facing.y);
	float streak = texture(grain_tex, vec2(UV.x * 0.61, UV.y * 0.035)).b * 0.6 + texture(grain_tex, vec2(UV.x * 0.17, UV.y * 0.02 + 0.3)).b * 0.6;
	float w = wet * (1.0 - shelter);
	float damp = smoothstep(0.0, 0.35, w * mix(smoothstep(0.62 - wet * 0.5, 0.86 - wet * 0.5, streak), 1.0, up));
	float film = smoothstep(0.35, 0.75, w * mix(0.62 + 0.3 * smoothstep(0.55, 0.8, streak), 1.0, up)) * damp;
	slope *= 1.0 - 0.6 * mud_on(c, damp, film, place.y, up, g.b, texture(grain_tex, UV * 0.23).b, f.b);
	vec3 soaked = c * mix(vec3(1.0), c / (max(max(c.r, c.g), c.b) + 0.05), 0.25 * porous);
	ALBEDO = mix(c, soaked * (1.0 - 0.5 * porous) * (1.0 - 0.12 * film), damp);
	rough -= tone * 0.25 + shine * 0.35;
	rough = mix(rough, mix(rough, fe.y, 0.35), damp);
	ROUGHNESS = clamp(mix(rough, fe.y, film), 0.03, 1.0);
	rime_on(ALBEDO, ROUGHNESS, up, shelter, f.b, g.b, texture(grain_tex, UV * 0.19 + 0.4).b, 0.0);
	METALLIC = metal;
	SPECULAR = mix(0.5, 0.35, film);
	NORMAL_MAP = vec3(slope * (1.0 - 0.35 * film) * 0.5 + 0.5, 1.0);
	AO = mix(0.75, 1.0, smoothstep(0.0, 0.5, f.b));
	AO_LIGHT_AFFECT = 0.3;
	if (layer == GLASS) {
		ALBEDO = vec3(0.5, 0.49, 0.45);
		ROUGHNESS = 0.15;
		EMISSION = vec3(1.0, 0.6, 0.26) * 3.0 * lamps_on;
	} else if (layer == WINDOW) {                                // from afar: a dark hole, or a lit room
		ALBEDO = tint * 0.35;
		ROUGHNESS = 0.6;
		EMISSION = tint * room_light.rgb * room_light.a * 0.8;
	} else if (room > 0.5) {
#ifdef KV_BAKED
		EMISSION = ALBEDO * stored * room_light.rgb * mix(0.55, 1.0, smoothstep(0.0, 0.5, f.b)) * (1.0 + 0.55 * slope.y * (1.0 - abs(facing.y)));      // most of it comes from above
		if (glints > 0 && shine > 0.05) {
			vec3 bent = normalize(facing + vec3(slope.x, 0.0, slope.y) * 0.20 * step(0.5, abs(facing.y)));
			vec3 seen = normalize(place - CAMERA_POSITION_WORLD);
			vec3 back = reflect(seen, bent);
			float edge = 0.05 + 0.6 * pow(1.0 - max(dot(-seen, bent), 0.0), 5.0);
			float r = clamp(ROUGHNESS * 0.62, 0.16, 1.0);        // worn by feet and hands
			float sharp = 2.0 / (r * r * r * r);
			for (int i = 0; i < glints; i++) {
				vec3 to = glint_at[i].xyz - place;
				float far2 = dot(to, to);
				float k = max(dot(back, to / sqrt(far2)), 0.0);
				EMISSION += vec3(1.0, 0.72, 0.44) * glint_at[i].a * edge * (sharp + 2.0) * 0.14 * pow(k, sharp) / (far2 + 1.0);
			}
		}
#else
		EMISSION = ALBEDO * room_light.rgb * room_light.a;
#endif
	}
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
#ifdef KV_FADE                                                            // last: what is thrown away earlier leaves its neighbours no slopes for their pictures
	if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) >= share) {
		discard;
	}
#endif
}
