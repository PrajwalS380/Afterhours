shader_type spatial;
// Where drops end: rings on water and wet stone, small crowns on stone and tin, nothing on mud (chapter 49).
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "kv_rain.gdshaderinc"
uniform float reach = 7.0;
uniform bool crowns = true;
varying vec3 light;
varying flat vec3 how;                       // age 0 to 1, 1 = crown, own number

void vertex() {
	vec3 own = VERTEX;
	vec2 corner = UV;
	highp vec3 eye = CAMERA_POSITION_WORLD;
	highp float t = clock * 2.6 + own.z * 7.0;
	highp float turn = mod(floor(t), 4096.0);
	float age = fract(t);
	vec2 home = vec2(dice(vec2(own.x * 911.0, turn)), dice(vec2(own.y * 733.0, turn + 17.0)));
	highp vec2 xz = eye.xz + mod(home * reach * 2.0 - eye.xz, reach * 2.0) - reach;
	highp vec4 s = sky_at(xz);
	highp vec2 mid = sky_from + (floor((xz - sky_from) / CELL) + 0.5) * CELL;
	if (s.r - s.g > 0.05 + (abs(s.b) + abs(s.a)) * 0.13) {
		xz = mid;                                                     // an edge lies in this cell: only its middle is sure
	}
	highp float y = s.g + dot(xz - mid, s.ba);
	int kind = kind_at(xz);
	bool crown = crowns && kind != 2 && own.x > 0.45;
	float far = distance(vec3(xz.x, y, xz.y), eye);
	light = vec3(0.0);
	how = vec3(age, crown ? 1.0 : 0.0, own.y);
	if (UV2.x > rain * share * (1.0 + clap) || kind == 1 || s.g < -50.0 || y > eye.y + 0.3 || far > reach) {
		VERTEX = eye - vec3(0.0, 1000.0, 0.0);
	} else {
		highp vec3 at = vec3(xz.x, y + 0.006, xz.y);
		if (crown) {
			vec3 side = normalize(cross(at - eye, vec3(0.0, 1.0, 0.0)) + vec3(1e-5));
			float big = (0.028 + 0.03 * own.y) * (1.0 + 1.7 * clap + 0.9 * hard);
			VERTEX = at + side * corner.x * big + vec3(0.0, 1.0, 0.0) * (corner.y * 0.5 + 0.5) * big * 1.5;
		} else {
			float big = (kind == 2 ? 0.075 : 0.035) * (0.6 + 0.6 * own.y) * (1.0 + 1.0 * clap);
			VERTEX = at + vec3(corner.x * big, dot(corner * big, s.ba), corner.y * big);
		}
		light = light_on(at + vec3(0.0, 0.03, 0.0), eye) * (1.0 - smoothstep(0.6, 1.0, far / reach)) * through_fog(far) * (crown ? 6.0 : 4.5) * (1.0 + 3.0 * clap + 1.2 * hard);
	}
}

void fragment() {
	float a;
	if (how.y > 0.5) {
		// five droplets thrown up and falling back in the first third of a turn
		float t = how.x * 3.0;
		a = 0.0;
		vec2 p = vec2(UV.x, UV.y * 0.5 + 0.5);
		for (int i = 0; i < 5; i++) {
			float k = float(i) - 2.0 + (how.z - 0.5);
			vec2 q = vec2(k * 0.36 * t, (1.9 - abs(k) * 0.35) * t - 1.9 * t * t);
			a += smoothstep(0.11, 0.03, length((p - q) * vec2(1.0, 1.4)));
		}
		a *= step(t, 1.0);
	} else {
		float r = length(UV);
		float now = sqrt(how.x);
		a = smoothstep(0.16, 0.0, abs(r - now * 0.85)) * (1.0 - how.x) * (1.0 - how.x) + smoothstep(0.12, 0.0, abs(r - now * 0.42)) * (1.0 - how.x) * 0.4;
	}
	ALBEDO = light * min(a, 1.0);
}
