// What all pieces of the great storm share (K-31): its own clock, the gusts that run up the lane, and light for things that
// are too far apart for the engine's lamps. KvStorm.gust() is the same in code: change both together.
#include "res://game/kv/water/kv_rain.gdshaderinc"
#include "res://game/kv/light/kv_fog.gdshaderinc"
uniform float storm : hint_range(0.0, 1.0) = 0.0;                      // 0 steady rain, 1 the great storm
uniform highp float storm_clock = 0.0;                                 // stands still at 3:17
uniform float flash = 0.0;                                             // lightning
uniform float foot = 2.4;                                              // the street's height at x = 0, and how it climbs
uniform float climb = 0.025;
const float LANE_HALF = 1.6;
// The streets near the eye (K-41): the wind blows along each. For the first lane alone there is one, from x = 0 to 102.
uniform int streets = 1;
uniform highp vec4 street_line[4];                                     // x, z where it begins; the way the wind goes there
uniform vec4 street_more[4];                                           // its length, half its width, its share so far (0 to 1), and which gust it gets
uniform float window = 0.0;                                            // m: flying things stay this near. 0: they go up the whole lane

float street_at(float x) {
	return foot + climb * clamp(x, -1.0, 102.0) + max(x - 102.0, 0.0) * 0.26;
}

// 0 to 1: a gust is a front that runs up the lane at 15 m/s, one behind the other, never two alike.
float gust_at(highp float x) {
	highp float a = (x - storm_clock * 15.0) * 0.105;
	float g = 0.5 + 0.5 * sin(a);
	return clamp(g * g * 0.75 + 0.25 * (0.5 + 0.5 * sin(a * 0.37 + 1.3)) + 0.12 * sin(a * 3.7), 0.0, 1.0);
}

// Which street a thing with this number flies in. KvStorm._pick() is the same.
int street_of(float own) {
	float q = fract(own * 11.3);
	for (int i = 0; i < streets - 1; i++) {
		if (q < street_more[i].z) {
			return i;
		}
	}
	return streets - 1;
}

highp vec2 in_street(int i, highp float s, float across) {
	return street_line[i].xy + street_line[i].zw * s + vec2(-street_line[i].w, street_line[i].z) * across;
}

// How far along a street the eye is.
highp float eye_in(int i, highp vec3 eye) {
	return dot(eye.xz - street_line[i].xy, street_line[i].zw);
}

// Light on a dull thing that turns in the air: from both sides, because it's thin.
vec3 light_thin(highp vec3 at, vec3 n) {
	vec3 sum = sky_light * 0.55 * (0.6 + 0.4 * abs(n.y)) + vec3(0.62, 0.72, 0.90) * flash * 1.6;
	for (int i = 0; i < lamps; i++) {
		vec3 way = lamp_at[i].xyz - at;
		float d = length(way);
		float q = d / (lamp_at[i].w * 1.15);
		float edge = max(1.0 - q * q * q * q, 0.0);
		float nl = dot(n, way / max(d, 0.01));
		sum += lamp_light[i].rgb * 1.5 * edge * edge / max(d, 0.3) * (nl > 0.0 ? nl : -nl * 0.35);
	}
	return sum;
}

mat3 turn_about(vec3 axis, float a) {
	float s = sin(a), c = cos(a), o = 1.0 - c;
	return mat3(vec3(o * axis.x * axis.x + c, o * axis.x * axis.y + axis.z * s, o * axis.z * axis.x - axis.y * s),
		vec3(o * axis.x * axis.y - axis.z * s, o * axis.y * axis.y + c, o * axis.y * axis.z + axis.x * s),
		vec3(o * axis.z * axis.x + axis.y * s, o * axis.y * axis.z - axis.x * s, o * axis.z * axis.z + c));
}
