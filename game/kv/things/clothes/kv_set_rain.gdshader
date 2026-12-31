shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// What runs off the Rainkeeper's hat (K-54): drops that let go of the gutter, and one stream from its spout into the cistern.
// Cards that turn to the eye. UV2.x: when this one lets go (0…1), UV2.y: m it falls, 0 = the stream.
instance uniform float wet : hint_range(0.0, 1.0), instance_index(0) = 0.0;
global uniform float kv_clock;
#include "res://game/kv/light/kv_fog.gdshaderinc"
varying float lit;
varying highp vec3 place;

void vertex() {
	float falls = UV2.y;
	float t = fract(kv_clock * (falls > 0.0 ? 1.1 + 0.5 * UV2.x : 2.6) + UV2.x * 7.0);
	float here = step(fract(UV2.x * 5.3 + floor(kv_clock * 1.1 + UV2.x * 7.0) * 0.37), wet) * step(0.05, wet);
	vec3 at = VERTEX;
	vec3 side = normalize((vec4(INV_VIEW_MATRIX[0].xyz, 0.0) * MODEL_MATRIX).xyz);
	float wide, tall;
	if (falls > 0.0) {
		float hang = smoothstep(0.0, 0.55, t);
		float drop = max(t - 0.55, 0.0) / 0.45;
		at.y -= falls * drop * drop + 0.004 * hang;
		wide = 0.0016 * (0.4 + 0.6 * hang) * here;
		tall = mix(0.0026, 0.013, drop) * here;
	} else {
		wide = (0.0022 + 0.0008 * sin(kv_clock * 23.0 + VERTEX.y * 160.0)) * here * smoothstep(0.1, 0.5, wet);
		tall = 0.0;
	}
	at += side * (UV.x - 0.5) * 2.0 * wide + vec3(0.0, (0.5 - UV.y) * 2.0 * tall, 0.0);
	VERTEX = at;
	NORMAL = normalize((vec4(INV_VIEW_MATRIX[2].xyz, 0.0) * MODEL_MATRIX).xyz);
	lit = falls;
	place = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	if (lit > 0.0 && dot(q, q) > 1.0) {
		discard;
	}
	NORMAL = normalize(NORMAL + vec3(q.x, lit > 0.0 ? -q.y : 0.0, 0.0) * 0.9);
	ALBEDO = vec3(0.10, 0.14, 0.17);
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	EMISSION = vec3(0.05, 0.075, 0.09) * (0.4 + 0.6 * smoothstep(0.3, 0.9, abs(q.x)));
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
