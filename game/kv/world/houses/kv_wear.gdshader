shader_type spatial;
render_mode blend_mul, unshaded, depth_draw_never, shadows_disabled;
// Damp, algae, rust, hands, soot and drips (K-09). It takes light away from the wall below, so it needs no light of its own and
// is right under every lamp. UV: metres. UV2.x: from side to side, -1 to 1, and 4 for each form. UV2.y: from below, 0 to 1.
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	VERTEX += normalize(eye - VERTEX) * clamp(distance(eye, VERTEX) * 0.0012, 0.0, 0.03);       // from far it would sink into the wall
}

float cloud(vec2 p) {
	return texture(grain_tex, p * 0.31).b * 0.5 + texture(grain_tex, p.yx * 0.83 + 0.2).b * 0.3 + texture(grain_tex, p * 3.1).b * 0.2;
}

void fragment() {
#ifdef KV_HOLE
	if (in_hole((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) {
		discard;
	}
#endif
	int form = int(floor((UV2.x + 1.5) / 4.0));
	float side = UV2.x - float(form) * 4.0;
	float up = UV2.y;
	float n = (cloud(UV) - 0.5) * 2.0;
	float fine = texture(grain_tex, UV * 7.0).b - 0.5;
	float much;
	vec3 tint = pow(COLOR.rgb, vec3(2.2));
	if (form == 0) {                                 // climbs from the ground: a ragged top, and a dark line where it dries
		float reach = 0.78 - 0.42 * smoothstep(0.25, 1.0, abs(side)) + n * 0.75;
		float in_ = reach - up;
		much = smoothstep(-0.02, 0.10, in_) * (0.62 + 0.38 * smoothstep(0.1, 0.6, in_));
		much += 0.35 * smoothstep(-0.03, 0.01, in_) * (1.0 - smoothstep(0.01, 0.07, in_));
		much *= 1.0 - smoothstep(0.86, 1.0, abs(side));
	} else if (form == 1) {                          // runs down and gets thin
		float bend = (texture(grain_tex, vec2(0.3, UV.y * 0.5) + UV.x * 0.05).b - 0.5) * 0.7;
		float wide = mix(0.12, 0.75, up) * (0.8 + n * 0.8);
		much = (1.0 - smoothstep(wide * 0.3, wide + 0.12, abs(side + bend * (1.0 - up)))) * smoothstep(0.0, 0.55, up) * (0.75 + fine);
	} else if (form == 2) {                          // many hands
		vec2 q = vec2(side, up * 2.0 - 1.0);
		much = (1.0 - smoothstep(0.25, 1.0, length(q) + n * 0.7)) * (0.85 + fine * 0.8);
	} else {                                         // smoke spreads as it climbs
		float wide = mix(0.35, 0.95, up);
		much = (1.0 - smoothstep(0.15, 1.0, abs(side) / wide + n * 0.45)) * smoothstep(0.0, 0.12, up) * (1.0 - smoothstep(0.55, 1.0, up + n * 0.3));
	}
	much = clamp(much, 0.0, 1.0) * COLOR.a;
	much *= exp(-fog_along(place, CAMERA_POSITION_WORLD));        // fog lies over it too
	ALBEDO = mix(vec3(1.0), tint, much);
#if CURRENT_RENDERER == RENDERER_MOBILE
	ALBEDO *= 2.0;                               // the phone's renderer writes everything at half its light
#endif
}
