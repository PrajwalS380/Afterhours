shader_type spatial;
// The sky of a wet night: two layers of cloud that move, the city's light from below, lightning inside the clouds.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec3 low_colour = vec3(0.013, 0.018, 0.024);
uniform vec3 high_colour = vec3(0.0035, 0.0058, 0.0095);
uniform vec3 city = vec3(0.044, 0.026, 0.013);
uniform vec3 city_way = vec3(-0.35, 0.0, -0.94);
uniform vec3 bolt_way = vec3(-1.0, 0.0, 0.0);
uniform float flash = 0.0;
uniform float now = 0.0;
varying vec3 way;

void vertex() {
	way = VERTEX;
	VERTEX = (VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + VERTEX * 5200.0, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = POSITION.w * 1e-6;                    // as far as a camera sees, however far that is: none cuts a hole into it
}

void fragment() {
	vec3 d = normalize(way);
	float up = max(d.y, 0.0);
	vec2 p = d.xz / (up + 0.16);
	float a = texture(noise, p * 0.11 + vec2(now * 0.0011, now * 0.0004)).r;
	float b = texture(noise, p * 0.31 - vec2(now * 0.0017, 0.0)).r;
	float cloud = smoothstep(0.30, 0.78, a * 0.68 + b * 0.32);
	vec3 c = mix(low_colour, high_colour, smoothstep(0.0, 0.55, up));
	c *= mix(0.62, 1.35, cloud);
	float near_city = 0.35 + 0.65 * smoothstep(-0.2, 1.0, dot(normalize(vec3(d.x, 0.0, d.z)), city_way));
	c += city * near_city * exp(-up * 6.5) * mix(0.75, 1.25, cloud);
	float there = pow(max(dot(d, normalize(bolt_way + vec3(0.0, 0.14, 0.0))), 0.0), 9.0);
	c += vec3(0.62, 0.72, 1.0) * flash * (0.045 + 0.75 * there) * mix(0.35, 1.2, cloud);
	ALBEDO = mix(c, fog_colour * (1.0 + 2.0 * flash), fog_far(d, 5200.0, CAMERA_POSITION_WORLD));
}
