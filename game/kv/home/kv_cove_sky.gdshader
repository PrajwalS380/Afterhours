shader_type spatial;
// The clouds behind the shore of home: a photographed sky that goes on towards you without end, and sheet lightning in it.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
uniform sampler2D sky : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform highp float now = 0.0;
uniform float all_lights = 1.0;
uniform float goes = 0.10;                                           // how fast
uniform vec2 from = vec2(0.42, 0.56);                                // where they come from
uniform float flash = 0.0;
uniform vec2 flash_at = vec2(0.2, 0.2);

void fragment() {
	vec2 d = UV - from;
	d.y = min(d.y, 0.0);
	float a = fract(now / 70.0);
	float b = fract(now / 70.0 + 0.5);
	vec3 c = mix(texture(sky, UV - d * goes * (a - 0.5)).rgb, texture(sky, UV - d * goes * (b - 0.5)).rgb, abs(a - 0.5) * 2.0);
	float thick = texture(noise, UV * vec2(1.6, 2.4)).r;
	float near = exp(-dot((UV - flash_at) * vec2(2.0, 1.0), (UV - flash_at) * vec2(2.0, 1.0)) * 22.0);
	c += flash * near * vec3(0.52, 0.60, 0.95) * smoothstep(0.25, 0.75, thick) + c * flash * 0.25;
	ALBEDO = c * all_lights;
	ALPHA = 1.0;
}
