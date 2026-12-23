shader_type spatial;
// The cost of one real surface of chapter 48, for the speed test: a large and a small picture, height, stored light, wetness.
uniform sampler2D large : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D large_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D small : filter_linear_mipmap, repeat_enable;
uniform sampler2D stored_light : filter_linear, repeat_enable;
uniform vec3 paint : source_color = vec3(0.4, 0.38, 0.33);
uniform float wet = 0.7;
uniform float porous = 0.4;

void fragment() {
	vec3 fine = texture(small, UV * 2.5).rgb;
	vec3 base = texture(large, UV * 0.25).rgb * paint * (0.7 + 0.6 * fine.r);
	float sits = smoothstep(0.45, 0.7, texture(large_normal, UV * 0.25).a * 0.4 + fine.g * 0.6) * wet;
	ALBEDO = base * (1.0 - porous * 0.5 * wet);
	NORMAL_MAP = mix(texture(large_normal, UV * 0.25).rgb, vec3(0.5, 0.5, 1.0), sits);
	ROUGHNESS = mix(mix(0.85, 0.4, wet), 0.08, sits);
	SPECULAR = 0.5;
	vec3 light = texture(stored_light, UV * 0.05).rgb;
	EMISSION = ALBEDO * light * light * vec3(0.5, 0.36, 0.2);
}
