// Pavement / kerb concrete: slab joints every 1.2 m, stains, damp from the rain.
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.26, 0.26, 0.27);
uniform float slab = 1.2;
uniform bool polished = false;     // an indoor red-oxide / IPS floor (D-1370): seamless, glossy, worn duller and lighter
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
	if (polished) {
		// Feet wear the polish off in soft paths: lighter and duller there, never dark pools (dark wet patches on a
		// red floor read as blood). Fine hairline cracks instead of slab joints.
		float wear = smoothstep(0.45, 0.85, texture(grain_noise, p * 0.11 + 3.7).r);
		float crack = smoothstep(0.012, 0.0, abs(texture(grain_noise, p * 0.05).r - 0.5)) * 0.35;
		ALBEDO = base_color * (0.9 + 0.2 * grain) * mix(1.0, 1.22, wear) * (1.0 - crack);
		ROUGHNESS = mix(0.22, 0.55, wear);
	} else {
		// D-1485: puddles, not black blotches. Standing water gathers in a few soft, broad hollows (the noise at a
		// low frequency); it darkens the concrete and is nearly a mirror, with a damp darker ring round it, and the
		// joints hold water too. Grain and old stains still mark the dry slab.
		float hollow = texture(grain_noise, p * 0.045 + 0.37).r;
		float puddle = smoothstep(0.66, 0.71, hollow);
		float damp = smoothstep(0.55, 0.66, hollow);
		vec3 dry = base_color * (0.8 + 0.4 * grain) * mix(1.0, 0.82, stain) * mix(1.0, 0.5, joint);
		ALBEDO = dry * mix(1.0, 0.8, damp) * mix(1.0, 0.75, puddle);
		ROUGHNESS = mix(mix(0.62, 0.38, damp) - 0.12 * joint, 0.03, puddle);
		SPECULAR = mix(0.5, 0.6, puddle);
	}
}
