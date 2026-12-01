// Pavement / kerb concrete: slab joints every 1.2 m, stains, damp from the rain.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.26, 0.26, 0.27);
uniform float slab = 1.2;
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	vec2 g = abs(fract(p / slab + 0.5) - 0.5) * slab;   // distance to the nearest joint, m
	vec2 aa = fwidth(p) + 0.001;
	float joint = 1.0 - smoothstep(0.004, 0.004 + aa.x, g.x) * smoothstep(0.004, 0.004 + aa.y, g.y);
	float grain = texture(grain_noise, p * 0.7).r;
	float stain = smoothstep(0.55, 0.8, texture(grain_noise, p * 0.08).r);
	ALBEDO = base_color * (0.8 + 0.4 * grain) * mix(1.0, 0.6, stain) * mix(1.0, 0.5, joint);
	ROUGHNESS = mix(0.45, 0.2, stain);
}
