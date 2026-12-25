shader_type spatial;
// Rain in sheets, spray torn off the ground, and waves that break over the harbour's edge: one draw (K-31). UV2.x: 0 a sheet that
// runs along a street, 1 spray along the ground, 2 a lump of thrown water. UV2.y: its own number. UV: the corner, 0 to 1.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "kv_storm.gdshaderinc"
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float reach = 21.0;
uniform highp float wave_turn = 0.0;                                   // how many waves have come, and how old this one is
uniform float wave_age = 9.0;
uniform highp vec3 wave_from = vec3(-1.4, 0.0, 3.2);                   // x, z where it breaks, half as wide as it is there: the steps, or the quay's edge
varying vec3 light;
varying flat vec2 how;
varying vec2 where_;

void vertex() {
	int kind = int(UV2.x + 0.5);
	float own = UV2.y;
	highp vec3 eye = CAMERA_POSITION_WORLD;
	how = UV2;
	light = vec3(0.0);
	where_ = UV;
	if (kind < 2) {
		int way_ = street_of(own);
		highp float eye_s = eye_in(way_, eye);
		highp float x = own * reach * 2.0 + storm_clock * (kind == 0 ? 13.0 : 9.0 + own * 2.0);
		x = eye_s + mod(x - eye_s, reach * 2.0) - reach;
		vec4 more = street_more[way_];
		float broad = min(more.y, 3.4);                                 // on the wide quay each has its own strip
		float strip = (dice(vec2(own * 19.0, 5.0)) * 2.0 - 1.0) * (more.y - broad);
		float tall = kind == 0 ? 6.5 : 0.55 + 0.5 * dice(vec2(own * 77.0, 3.0));
		float lean = kind == 0 ? -1.6 : 1.1;                            // sheets lean back over their foot, spray is torn forward
		highp vec2 mid = in_street(way_, x, strip);
		float up = street_at(mid.x);
		highp vec2 on = in_street(way_, x + lean * (UV.y - 0.3) + (UV.x - 0.5) * 1.6 * (dice(vec2(own * 31.0, 8.0)) - 0.5), strip + (UV.x * 2.0 - 1.0) * broad);
		highp vec3 at = vec3(on.x, up + tall * UV.y, on.y);
		float g = gust_at(x + more.w);
		float far = distance(at, eye);
		float ahead = abs(x - eye_s);
		float strong = storm * (kind == 0 ? 0.38 + 0.62 * smoothstep(0.25, 0.95, g) : 0.45 + 0.55 * g) * smoothstep(-1.5, 1.0, x) * (1.0 - smoothstep(more.x - 2.0, more.x + 2.0, x));
		strong *= smoothstep(kind == 0 ? 1.8 : 0.9, kind == 0 ? 5.0 : 2.4, ahead) * (1.0 - smoothstep(reach * 0.75, reach, ahead));
		if (at.y < sky_at(mid).g || strong < 0.02) {
			strong = 0.0;
		}
		light = min(light_on(at, eye), vec3(0.16)) * strong * through_fog(far) * (kind == 0 ? 2.5 : 2.2) + vec3(0.10, 0.12, 0.15) * flash * strong * through_fog(far);
		VERTEX = strong > 0.0 ? at : eye - vec3(0.0, 1000.0, 0.0);
	} else {
		// thrown up at the steps, carried on by the wind
		float t = wave_age - 0.35 * dice(vec2(own * 91.0, wave_turn));
		vec2 seeds = vec2(dice(vec2(own * 57.0, wave_turn + 1.0)), dice(vec2(own * 23.0, wave_turn + 2.0)));
		vec3 v = vec3(2.0 + 6.5 * seeds.x, 4.6 + 6.0 * seeds.y * (0.6 + 0.4 * dice(vec2(wave_turn, 4.0))), (own * 9.1 - floor(own * 9.1) - 0.5) * 2.4);
		highp vec3 at = vec3(wave_from.x + v.x * t + 0.9 * t * t, 2.6 + v.y * t - 4.9 * t * t, wave_from.y + (fract(own * 37.7) - 0.5) * 2.0 * wave_from.z + v.z * t);
		float narrow = wave_from.y == 0.0 ? smoothstep(-1.0, 2.0, at.x) : 0.0;
		at.z = mix(at.z, clamp(at.z, -1.4, 1.4), narrow);
		float ends = step(0.0, t) * step(street_at(at.x) - 0.15, at.y);
		float big = (0.22 + 0.50 * seeds.x) * (0.45 + 1.3 * t);
		highp vec3 rel = at - eye;
		float far = length(rel);
		vec3 across = normalize(cross(rel, vec3(0.0, 1.0, 0.0)) + vec3(1e-5));
		vec3 high = normalize(cross(across, rel));
		vec3 way = normalize(vec3(v.x + 1.8 * t, v.y - 9.8 * t, v.z));
		vec2 c = UV * 2.0 - 1.0;
		light = (min(light_on(at, eye), vec3(0.2)) * 5.0 + vec3(0.13, 0.16, 0.18) + vec3(0.30, 0.36, 0.44) * flash) * sqrt(through_fog(far)) * ends * storm * exp(-1.1 * max(t, 0.0)) * smoothstep(1.0, 3.0, far);
		VERTEX = ends > 0.0 ? at + (across * c.x + mix(high, way, 0.45) * c.y * 1.35) * big : eye - vec3(0.0, 1000.0, 0.0);
	}
}

void fragment() {
	float a;
	if (how.x < 0.5) {
		// long slanting threads, torn into rags: dense at the foot
		float slant = where_.x * 1.15 + where_.y * 0.62 + how.y * 7.0;
		float threads = texture(grain_tex, vec2(slant * 1.9, where_.y * 0.42 + storm_clock * 1.35 + how.y * 3.0)).b;
		threads = mix(threads, 0.5, smoothstep(0.0010, 0.0032, fwidth(where_.x)));      // from far one sees a veil, not single threads
		float rags = texture(grain_tex, vec2(slant * 0.31, where_.y * 0.21 + storm_clock * 0.52 + how.y)).b;
		float torn_ = texture(grain_tex, vec2(where_.x * 0.55 + how.y * 3.0, where_.y * 0.33 + storm_clock * 0.21)).b;      // holes in it, so it never looks like a curtain
		a = smoothstep(0.40, 0.95, threads * 0.55 + rags * 0.62) * smoothstep(0.32, 0.66, rags * 0.5 + torn_ * 0.55);
		float rag_end = texture(grain_tex, vec2(where_.x * 1.3 + how.y * 5.0, storm_clock * 0.45 + how.y)).b;                       // it ends in rags too, not in a line on the ground
		a *= smoothstep(0.0, 0.05 + 0.26 * smoothstep(0.35, 0.65, rag_end), where_.y);
		a *= smoothstep(1.0, 0.35, where_.y) * (0.45 + 0.9 * smoothstep(0.45, 0.0, where_.y)) * smoothstep(0.0, 0.18, where_.x) * smoothstep(1.0, 0.82, where_.x);
	} else if (how.x < 1.5) {
		float puff = texture(grain_tex, vec2(where_.x * 0.8 + how.y * 5.0, where_.y * 0.25 - storm_clock * 0.30)).b * 0.6 + texture(grain_tex, vec2(where_.x * 2.3 - how.y, where_.y * 0.6 - storm_clock * 0.7)).b * 0.5;
		a = smoothstep(0.36, 0.80, puff) * smoothstep(1.0, 0.15, where_.y) * smoothstep(0.0, 0.10, where_.y + 0.04) * smoothstep(0.0, 0.10, where_.x) * smoothstep(1.0, 0.90, where_.x);
	} else {
		vec2 q = where_ * 2.0 - 1.0;
		float r = length(q);
		float drops = texture(grain_tex, where_ * 0.42 + how.y * 9.0).b;
		a = smoothstep(1.0, 0.15, r) * smoothstep(0.35 + 0.18 * r, 0.75, drops) * 0.9;
	}
	ALBEDO = light * a;
}
