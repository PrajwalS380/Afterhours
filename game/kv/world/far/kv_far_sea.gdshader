shader_type spatial;
// Harbour water and sea: dark, with slow swell, the sky's light at the horizon and the lightning in it.
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 haze_colour = vec3(0.021, 0.022, 0.024);
uniform float haze = 0.00042;
uniform vec3 bolt_way = vec3(-1.0, 0.0, 0.0);
uniform float flash = 0.0;
uniform float now = 0.0;
varying vec3 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to = w - CAMERA_POSITION_WORLD;
	float far = length(to.xz);
	vec3 d = to / max(length(to), 0.01);
	float swell = texture(noise, w.xz * vec2(0.0016, 0.0031) + vec2(now * 0.004, now * 0.002)).r;
	float small = texture(noise, w.xz * vec2(0.011, 0.019) - vec2(now * 0.010, 0.0)).r;
	float wave = mix(small, swell, clamp(far / 1200.0, 0.0, 1.0));
	vec3 c = mix(vec3(0.0022, 0.0040, 0.0055), vec3(0.050, 0.060, 0.070), pow(1.0 - abs(d.y), 9.0) * (0.55 + 0.9 * wave));
	float path = pow(max(dot(normalize(d.xz), normalize(bolt_way.xz)), 0.0), 60.0);
	c += vec3(0.62, 0.72, 1.0) * flash * (0.03 + 0.8 * path * smoothstep(0.45, 0.75, wave));
	c = mix(haze_colour * (1.0 + 3.0 * flash), c, exp(-far * haze * 0.8));
	ALBEDO = mix(c, fog_colour, fog_far(d, far, CAMERA_POSITION_WORLD));
}
