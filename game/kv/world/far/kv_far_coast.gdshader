shader_type spatial;
// The coast that comes, and the mountain that stays (K-40). `comes`: 0 a line on the horizon … 1 it stands over the bay.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_opaque;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float haze = 0.00042;
uniform vec3 haze_colour = vec3(0.021, 0.022, 0.024);
uniform vec3 bolt_way = vec3(-1.0, 0.0, 0.0);
uniform float flash = 0.0;
uniform float now = 0.0;
uniform float comes = 0.0;
varying vec3 on;
varying vec3 to;
varying vec3 out_way;

void vertex() {
	on = VERTEX;
	out_way = NORMAL;
	VERTEX.y *= mix(0.16, 1.0, comes * comes);
	VERTEX.x -= (1.0 - comes) * 1300.0;
	to = VERTEX - CAMERA_POSITION_WORLD;
}

void fragment() {
	float far = length(to);
	vec3 d = to / far;
	float gone = fog_far(d, far, CAMERA_POSITION_WORLD);
	float rough = texture(noise, on.zy * vec2(0.0011, 0.0016)).r;
	float fine = texture(noise, on.zy * vec2(0.0067, 0.0093) + on.x * 0.003).r;
	float up = normalize(out_way).y;
	float line = on.y + (rough - 0.5) * 420.0 + (fine - 0.5) * 160.0;
	float snow = smoothstep(520.0, 760.0, line) * smoothstep(0.30, 0.55, up + (fine - 0.5) * 0.5);
	vec3 c = mix(vec3(0.0030, 0.0036, 0.0046), vec3(0.0075, 0.0085, 0.0100), fine);
	c = mix(c, vec3(0.050, 0.060, 0.078) * (0.65 + 0.7 * rough), snow);
	float lit = 0.5 + 0.5 * dot(normalize(out_way), normalize(vec3(0.5, 0.6, 0.6)));
	c *= 0.45 + 1.0 * lit * lit;
	c += (vec3(0.10, 0.12, 0.17) * snow + vec3(0.012, 0.015, 0.022)) * flash * lit;
	c += vec3(0.05, 0.058, 0.064) * smoothstep(16.0, 2.0, on.y) * fine;          // the sea breaks on its foot
	float thin = exp(-far * haze * mix(1.5, 0.10, pow(smoothstep(-60.0, 900.0, on.y), 0.6)));      // its top stands above the haze
	c = mix(haze_colour * 0.7, c, thin);
	// it stands in the mist of the bay: its foot is gone, its top is clear
	ALBEDO = mix(c, fog_colour, gone * mix(1.0, 0.28, smoothstep(0.035, 0.105, d.y + (rough - 0.5) * 0.06)));
}
