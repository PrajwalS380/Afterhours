// Corrugated steel (shipping containers, sheds, warehouse cladding), made from maths in world space so merged
// greybox boxes keep the pattern at the right scale: vertical ribs with a lit/shadowed slope, paint that varies per
// container, rust bleeding down from the top rail and the ribs, dents, and rain wetness that is shinier on the
// paint. Far away the ribs fade to their average so phones don't shimmer (LC-002, D-1055).
shader_type spatial;

uniform vec3 paint : source_color = vec3(0.55, 0.23, 0.18);
uniform vec3 rust : source_color = vec3(0.30, 0.13, 0.06);
uniform float rib = 0.28;                       // m between ribs
uniform float rust_amount : hint_range(0.0, 1.0) = 0.45;
uniform float box_height = 2.6;                 // m: a container's height (rust gathers under each top rail)
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 v) {
	return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(world_normal);
	bool roof = n.y > 0.5;
	vec2 p = roof ? world_pos.xz : (n.x > 0.5 ? world_pos.zy : world_pos.xy);
	float far_blend = clamp(length(fwidth(p)) * 12.0, 0.0, 1.0);
	// Ribs: a smooth wave across, flattened far away.
	// D-1566: pressed steel is folded, not wavy: flat outer face, sloping web, flat inner face, sloping web.
	float u = fract(p.x / rib);
	float wave = smoothstep(0.0, 0.16, u) - smoothstep(0.5, 0.66, u);       // 1 = outer face, 0 = inner face
	float web = step(u, 0.16) - step(0.5, u) * step(u, 0.66);               // which way the sloping web faces
	float corner = smoothstep(0.03, 0.0, abs(u - 0.66)) + smoothstep(0.03, 0.0, abs(u - 0.0));   // dirt in the inner folds
	float rib_shade = mix((0.74 + 0.26 * wave) * (1.0 - 0.35 * corner), 0.88, far_blend);
	// Each 6 m panel along the run is "another container": its own paint shade.
	vec2 cell = floor(vec2(p.x / 6.1, world_pos.y / box_height));
	float h = hash(cell);
	vec3 col = paint * (0.72 + 0.5 * h);
	float grain = texture(grain_noise, p * 0.9).r;
	float big = texture(grain_noise, p * 0.07).r;
	// Rust: under each top rail, down the ribs, and in patches.
	float y_in_box = fract(world_pos.y / box_height);
	float under_rail = smoothstep(0.72, 1.0, y_in_box) * 0.8;
	float drips = smoothstep(0.62, 0.92, texture(grain_noise, vec2(p.x * 1.6, p.y * 0.05)).r) * (1.0 - far_blend * 0.5);
	float patches = smoothstep(0.62, 0.85, big);
	float r = clamp((under_rail + drips + patches) * rust_amount * (0.6 + 0.8 * grain), 0.0, 1.0);
	vec3 albedo = mix(col, rust * (0.8 + 0.4 * grain), r) * rib_shade;
	// Rain: everything darker and the paint shinier; streaks run down.
	float wet = clamp(0.55 + 0.45 * smoothstep(0.5, 0.85, texture(grain_noise, vec2(p.x * 0.5, p.y * 0.03)).r), 0.0, 1.0);
	albedo *= mix(1.0, 0.72, wet);
	ALBEDO = albedo;
	METALLIC = mix(0.12, 0.04, r);     // D-1566: paint over steel, not bare metal (it came out near black at night)
	ROUGHNESS = mix(mix(0.55, 0.9, r), 0.3, wet * (1.0 - r));
	// Ribs bend the light (cheap normal tilt along the run; none on the roof and far away).
	if (!roof) {
		float slope = -web * 0.75 * (1.0 - far_blend);
		vec3 along = n.x > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		vec3 wn = normalize(world_normal + along * slope);
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	}
}
