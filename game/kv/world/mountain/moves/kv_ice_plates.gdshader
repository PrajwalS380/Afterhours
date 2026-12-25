shader_type spatial;
// Plates of ice in black water (K-44): they tip one after the other, dive, and come up again to lie aslant and rock.
render_mode cull_back;
#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/world/mountain/moves/kv_ice_window.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float since = 0.0;
varying highp vec3 place;
varying vec3 own_normal;
varying vec2 on;

vec3 turn(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	vec3 mid = vec3(UV2.x, 0.0, UV2.y);
	float t = max(since - COLOR.g * 0.35 - COLOR.r * 0.15, 0.0);
	vec3 out_ = normalize(mid + vec3(0.001, 0.0, 0.0));
	vec3 k = normalize(cross(vec3(0.0, 1.0, 0.0), out_) + vec3(COLOR.b - 0.5, 0.0, COLOR.r - 0.5) * 0.8);
	float down = smoothstep(0.0, 0.35, t);
	float rest = (0.05 + 0.20 * COLOR.r) * (COLOR.g > 0.5 || COLOR.b > 0.5 ? 1.0 : -1.0);      // at the rim the outer edge goes down, or it would stand on the ice
	float tip = down * rest + down * (1.1 * COLOR.b + 0.4) * exp(-t * 1.5) * sin(t * 4.2) + 0.03 * sin(since * 1.1 + COLOR.r * 20.0) * down;
	VERTEX = mid + turn(VERTEX - mid, k, tip);
	VERTEX.y += -0.06 * down - 0.42 * down * exp(-t * 1.9) * abs(sin(t * 3.1)) + 0.015 * sin(since * 1.7 + COLOR.b * 9.0) * down;
	VERTEX.xz -= out_.xz * down * 0.05 * COLOR.r;
	NORMAL = turn(NORMAL, k, tip);
	on = VERTEX.xz;
	own_normal = NORMAL;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = nearer(PROJECTION_MATRIX, (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, 0.45);
}

void fragment() {
	vec3 eye = place - CAMERA_POSITION_WORLD;
	vec2 through = CAMERA_POSITION_WORLD.xz + eye.xz * (middle.y - CAMERA_POSITION_WORLD.y) / min(eye.y, -0.001);
	if (place.y < middle.y - 0.004 && !in_hole(through - middle.xz)) {
		discard;
	}
	float wet = smoothstep(-0.075, -0.10, place.y - middle.y);         // water stands over it
	vec3 g = texture(grain_tex, on * 0.13 + COLOR.r).rgb;
	float side = 1.0 - smoothstep(0.4, 0.8, abs(own_normal.y));
	vec3 top = mix(vec3(0.20, 0.31, 0.37), vec3(0.44, 0.54, 0.60), smoothstep(0.25, 0.75, g.b));
	ALBEDO = mix(top, vec3(0.13, 0.30, 0.38), side);
	ALBEDO = mix(ALBEDO, vec3(0.012, 0.035, 0.05), wet * 0.85);
	ROUGHNESS = 0.16;
	SPECULAR = 0.5;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
