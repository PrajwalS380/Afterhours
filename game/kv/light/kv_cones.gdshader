shader_type spatial;
// The lit air below lamps, all lamps in one draw. Only there when rain, fog or smoke is in the air.
// VERTEX: the lamp. UV: corner. CUSTOM0: radius of the lit air, how much goes down only, which lamp.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "kv_fog.gdshaderinc"
uniform float air = 0.0;                                               // what the air holds: fog, drops, smoke
uniform float strength = 1.0;
uniform vec4 lamps[24];                                                 // their light now
varying flat highp vec3 lamp;
varying flat vec3 light;
varying flat vec2 shape;
varying highp vec3 place;

void vertex() {
	lamp = VERTEX;
	shape = CUSTOM0.xy;
	light = lamps[int(CUSTOM0.z + 0.5)].rgb;
	highp vec3 eye = CAMERA_POSITION_WORLD;
	vec3 to = lamp - eye;
	float d = length(to);
	light *= smoothstep(0.3, 1.5, d);                                  // your head in the lamp: no glare
	vec3 n = to / max(d, 0.01);
	vec3 right = normalize(cross(n, abs(n.y) > 0.98 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	vec3 up = cross(right, n);
	float r = shape.x * min(d / sqrt(max(d * d - shape.x * shape.x, 0.01)), 3.0);     // a ball looks larger from near
	VERTEX += (right * (UV.x * 2.0 - 1.0) + up * (UV.y * 2.0 - 1.0)) * r;
	place = VERTEX;
	if (air * dot(light, vec3(1.0)) <= 0.0001) {
		VERTEX = eye - n * 10.0;
	}
}

void fragment() {
	highp vec3 eye = CAMERA_POSITION_WORLD;
	vec3 ray = normalize(place - eye);
	vec3 to = lamp - eye;
	float mid = dot(to, ray);
	float off2 = max(dot(to, to) - mid * mid, 0.0);
	float half2 = shape.x * shape.x - off2;
	if (half2 <= 0.0) {
		discard;
	}
	float from = max(-sqrt(half2), -mid);
	float till = sqrt(half2);
	float off = sqrt(off2 + 0.03);                                     // the lamp itself is no point
	float a = atan(from / off);
	float b = atan(till / off);
	float sum = 0.0;
	for (int i = 0; i < 6; i++) {                                      // even steps of angle: exact for 1 / distance²
		float s = off * tan(mix(a, b, (float(i) + 0.5) / 6.0));
		vec3 v = ray * (mid + s) - to;
		float d = length(v);
		float edge = 1.0 - d / shape.x;
		float down = smoothstep(0.25, -0.75, v.y / max(d, 0.05));
		sum += max(edge, 0.0) * edge * mix(1.0, down, shape.y);
	}
	ALBEDO = light * sum / 6.0 * (b - a) / off * air * strength * exp(-fog_along(lamp, eye));
}
