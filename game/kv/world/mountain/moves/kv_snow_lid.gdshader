shader_type spatial;
// The snow over a crevasse (K-43): it lies there like the rest, sinks along a blue line, breaks across, and its pieces fall.
// COLOR: r luck of the piece, g how far from the edge (0 at it), b side wall. UV2: middle of the piece (along, across).
render_mode cull_disabled;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float sinks : hint_range(0.0, 1.0) = 0.0;
uniform float since = 0.0;             // s since it fell
uniform float first = 0.0;             // where along it breaks first
uniform vec3 across = vec3(0.0, 0.0, 1.0);
varying highp vec3 place;

vec3 turn(vec3 v, vec3 k, float a) {
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

void vertex() {
	vec3 along = cross(vec3(0.0, 1.0, 0.0), across);
	float away = (UV.x - first) / 2.2;               // UV.x: how far along the crevasse this point lies, UV2.x: its piece
	float near = exp(-away * away);
	VERTEX.y -= sinks * (0.05 + 0.17 * near) * smoothstep(0.0, 0.35, COLOR.g + 0.12);
	float t = max(since - abs(UV2.x - first) * 0.09 - COLOR.r * 0.10, 0.0);
	if (t > 0.0) {
		vec3 mid = CUSTOM0.xyz;
		vec3 k = normalize(along * (COLOR.r > 0.5 ? 1.0 : -1.0) + across * (COLOR.r - 0.5) * 1.2);
		float a = t * t * (1.6 + 2.0 * COLOR.r);
		VERTEX = mid + turn(VERTEX - mid, k, a);
		VERTEX.y -= 4.9 * t * t;
		NORMAL = turn(NORMAL, k, a);
	}
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 g = texture(grain_tex, place.xz * 0.9).rgb;
	highp vec2 wind = vec2(place.x * 0.94 + place.z * 0.34, place.z * 0.94 - place.x * 0.34);
	vec3 w = texture(grain_tex, wind * vec2(0.055, 0.21)).rgb;
	vec3 snow = mix(vec3(0.60, 0.67, 0.76), vec3(0.80, 0.83, 0.86), smoothstep(0.35, 0.65, w.b)) * (0.93 + 0.14 * g.b);
	float line = smoothstep(0.10, 0.02, COLOR.g + (g.b - 0.5) * 0.09) * sinks;                       // the blue line at its edge
	ALBEDO = mix(mix(snow, vec3(0.05, 0.16, 0.30), line * 0.9), vec3(0.44, 0.58, 0.72), COLOR.b);
	EMISSION = vec3(0.004, 0.016, 0.030) * line;
	ROUGHNESS = 0.82;
	SPECULAR = 0.3;
	vec2 rip = (w.rg - 0.5) * 0.9;
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) + (VIEW_MATRIX * vec4(rip.x, 0.0, rip.y, 0.0)).xyz * (1.0 - COLOR.b));
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
