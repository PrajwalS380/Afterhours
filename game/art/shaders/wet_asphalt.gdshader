// Wet asphalt with puddles and rain ripples (Step 1.10 art test, D-43). No texture files:
// `puddle_noise`, `grain_noise` and `ripple_normal` are NoiseTexture2D resources made in code.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.050, 0.052, 0.058);
uniform float puddle_level : hint_range(0.0, 1.0) = 0.52;   // higher = fewer puddles
uniform sampler2D puddle_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D ripple_normal : hint_normal, filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float n = texture(puddle_noise, p * 0.035).r;
	float grain = texture(grain_noise, p * 0.45).r;
	float puddle = smoothstep(puddle_level, puddle_level + 0.05, n);
	float damp = smoothstep(puddle_level - 0.18, puddle_level, n);   // darker wet edge around puddles
	ALBEDO = base_color * (0.7 + 0.6 * grain) * mix(1.0, 0.55, max(puddle, damp * 0.6));
	ROUGHNESS = mix(mix(0.62 + 0.25 * grain, 0.32, damp), 0.03, puddle);
	SPECULAR = 0.5;
	// Rain ripples only on standing water.
	vec3 ripple = texture(ripple_normal, p * 0.9 + vec2(TIME * 0.05, TIME * 0.031)).rgb;
	vec3 grit = texture(ripple_normal, p * 2.7).rgb;
	NORMAL_MAP = mix(mix(vec3(0.5, 0.5, 1.0), grit, 0.3), ripple, puddle * 0.18);
}
