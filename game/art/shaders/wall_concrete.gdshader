// Cast concrete and render for walls and slabs in any direction (world-space, triplanar by the face normal): form
// panel joints, tie holes, grime that climbs from the ground, rain streaks under every ledge, and a darker wet base.
// Works on merged greybox boxes of any size (LC-002, D-1055).
shader_type spatial;

uniform vec3 base_color : source_color = vec3(0.42, 0.42, 0.41);
uniform vec2 panel = vec2(2.4, 1.2);            // m: formwork panels
uniform float grime : hint_range(0.0, 1.0) = 0.6;
// Indoors (D-1491) the puddles shouldn't mirror the open sky: a rougher, non-metal film.
uniform float puddle_rough = 0.08;
uniform float puddle_metal = 0.2;
uniform float puddles = 1.0;                    // 0 under a roof (D-1581)
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	bool flat_face = n.y > 0.5;
	vec2 p = flat_face ? world_pos.xz : (n.x > 0.5 ? world_pos.zy : world_pos.xy);
	vec2 aa = fwidth(p) + 0.001;
	vec2 g = abs(fract(p / panel + 0.5) - 0.5) * panel;
	float joint = 1.0 - smoothstep(0.006, 0.006 + aa.x, g.x) * smoothstep(0.006, 0.006 + aa.y, g.y);
	float far_blend = clamp(length(aa) * 20.0, 0.0, 1.0);
	joint *= 1.0 - far_blend;
	float grain = texture(grain_noise, p * 0.8).r;
	float blotch = texture(grain_noise, p * 0.06).r;
	vec3 col = base_color * (0.82 + 0.36 * grain) * (0.85 + 0.3 * blotch) * mix(1.0, 0.55, joint);
	if (!flat_face) {
		float climb = smoothstep(2.2, 0.0, world_pos.y) * grime;                 // splash-back from the street
		float streak = smoothstep(0.58, 0.9, texture(grain_noise, vec2(p.x * 0.7, p.y * 0.035)).r) * grime;
		col *= mix(1.0, 0.45, clamp(climb + streak * 0.7, 0.0, 1.0));
		float wet = clamp(smoothstep(1.0, 0.0, world_pos.y) + streak * 0.5, 0.0, 1.0);
		ALBEDO = col * mix(1.0, 0.7, wet);
		ROUGHNESS = mix(0.88, 0.4, wet);
	} else {
		// D-1603: a few broad puddles with a damp edge that breaks up on the grain (many half-metre ones read as the
		// spots on a leopard). Never on a ceiling.
		float hollow = texture(grain_noise, p * 0.014 + 0.21).r + (grain - 0.5) * 0.05;
		float up_only = puddles * step(0.0, world_normal.y);
		float puddle = smoothstep(0.62, 0.66, hollow) * up_only;
		float damp = smoothstep(0.5, 0.63, hollow) * up_only;
		ALBEDO = col * mix(0.86, 0.68, damp) * mix(1.0, 0.86, puddle);
		ROUGHNESS = mix(mix(0.62, 0.42, damp), puddle_rough, puddle);
		METALLIC = puddle * puddle_metal;
	}
}
