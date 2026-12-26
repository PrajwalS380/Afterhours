shader_type spatial;
// The shore of home (D-1852): a picture worked out ray by ray (tools/kv/cove), laid on its own shape so the lens can move,
// and alive: the water runs, mist drifts over it, and all that the fire lights breathes with the fire.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform sampler2D land : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D low : filter_linear_mipmap, repeat_disable;         // how much darker each place is when the fire sinks
uniform sampler2D map : filter_linear_mipmap, repeat_disable;         // red: water, green: far away
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform highp float now = 0.0;
uniform float all_lights = 1.0;                                          // 0 all dark, for the film of a great find
uniform float sinks = 0.0;                                           // 0 the fire is high … 1 low
uniform vec3 mist : source_color = vec3(0.6, 0.45, 0.45);
uniform float mist_k = 0.35;
uniform float glint = 0.35;
uniform float horizon = 0.536;
uniform vec3 eye;                                                    // where the picture was taken from, and how it lay
uniform mat3 lay = mat3(1.0);
uniform vec2 half_wide = vec2(0.87, 0.364);
varying highp vec3 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	highp vec3 d = (w - eye) * lay;
	highp vec2 at = d.xy / (-d.z * half_wide) * vec2(0.5, -0.5) + 0.5;
	vec2 m = texture(map, at).rg;
	float down = max(at.y - horizon, 0.0025);
	highp vec2 p = vec2((at.x - 0.5) * 2.4, 0.22) / down * 0.10;
	float a = texture(noise, p * 0.55 + vec2(now * 0.021, now * 0.034)).r;
	float b = texture(noise, p * 1.30 + vec2(-now * 0.043, now * 0.052)).r;
	vec2 run = vec2(a - b, a + b - 1.0) * m.r * clamp(down * 0.42, 0.0006, 0.016);
	run *= smoothstep(0.4, 0.9, texture(map, at + run * 1.5).r);
	vec4 c = texture(land, at + run);
	vec3 k = texture(low, at).rgb;
	c.rgb *= pow(mix(vec3(1.0), k, sinks), vec3(2.2));
	float bright = dot(c.rgb, vec3(0.3, 0.5, 0.2));
	c.rgb += c.rgb * m.r * glint * smoothstep(0.56, 0.80, a * 0.55 + b * 0.55) * (0.5 + 4.0 * bright);
	float cloud = texture(noise, at * vec2(1.1, 3.0) + vec2(now * 0.0045, 0.0)).r * 0.6 + texture(noise, at * vec2(2.7, 6.0) + vec2(now * 0.0085, now * 0.001)).r * 0.4;
	float band = exp(-pow((at.y - horizon + 0.012) / 0.075, 2.0));
	c.rgb = mix(c.rgb, mist, mist_k * m.g * band * smoothstep(0.30, 0.72, cloud));
	ALBEDO = c.rgb * all_lights;
	ALPHA = c.a;
}
