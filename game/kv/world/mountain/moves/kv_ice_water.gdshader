shader_type spatial;
// Black water in a hole in the ice (K-44), 9 cm under its edge, and the broken edge itself. It swells when it breaks and comes to rest.
render_mode cull_back;
#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/world/mountain/moves/kv_ice_window.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float since = 0.0;
varying highp vec3 place;

const float DEEP = 0.09;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = nearer(PROJECTION_MATRIX, (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.20);
}

void fragment() {
	vec3 eye = normalize(place - CAMERA_POSITION_WORLD);
	vec2 p = place.xz - middle.xz;
	vec2 on = eye.xz / max(-eye.y, 0.08) * DEEP;
	float wall = -1.0;               // how deep the far edge is met, parts of DEEP
	for (int i = 1; i <= 6; i++) {
		if (!in_hole(p + on * float(i) / 6.0)) {
			wall = (float(i) - 0.5) / 6.0;
			break;
		}
	}
	float g = texture(grain_tex, place.xz * 1.1).b;
	float rim = 1.0 - smoothstep(0.008, 0.035, to_edge(p) + (g - 0.5) * 0.03);
	if (wall >= 0.0) {
		ALBEDO = mix(vec3(0.36, 0.50, 0.57), vec3(0.05, 0.14, 0.19), wall) * (0.75 + 0.5 * g);
		ROUGHNESS = 0.35;
	} else {
		vec2 w = p + on;
		float wild = 0.05 + 0.6 * exp(-since * 0.8);
		vec2 a = texture(grain_tex, w * 0.21 + since * 0.035).rg - 0.5;
		vec2 b = texture(grain_tex, w * 0.47 - since * 0.05).rg - 0.5;
		vec2 n = (a + b) * wild + normalize(w + 0.0001) * cos(length(w) * 8.0 - since * 7.0) * exp(-since * 0.7) * 0.35;
		ALBEDO = vec3(0.008, 0.018, 0.025);
		ROUGHNESS = 0.06;
		NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, n.y)), 0.0)).xyz);
	}
	SPECULAR = 0.5;
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.70, 0.75), rim * 0.8);
	ROUGHNESS = mix(ROUGHNESS, 0.7, rim);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
