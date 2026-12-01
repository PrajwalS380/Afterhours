// Brick wall made from maths: running bond, mortar lines, colour variation per brick, rain darkening and
// streaks near the ground. Anti-aliased with fwidth so it doesn't shimmer at a distance (phones!).
shader_type spatial;

uniform vec3 brick_color : source_color = vec3(0.36, 0.16, 0.11);
uniform vec3 mortar_color : source_color = vec3(0.30, 0.29, 0.27);
uniform vec2 brick_size = vec2(0.24, 0.075);   // m, including mortar
uniform float mortar = 0.012;                   // m
uniform sampler2D grain_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
// Windows drawn by the shader (one draw call per facade instead of one per window).
uniform bool windows = true;
uniform float floor_height = 3.0;
uniform float window_spacing = 2.6;
uniform vec2 window_size = vec2(1.1, 1.5);
uniform float sill = 0.9;                      // m above each floor
uniform float lit_chance : hint_range(0.0, 1.0) = 0.3;
uniform vec3 lit_color : source_color = vec3(1.0, 0.72, 0.42);
uniform float lit_energy = 0.35;
uniform float top = 100.0;                     // no windows above this world height (parapet)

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
	vec2 p = abs(world_normal.x) > 0.5 ? world_pos.zy : world_pos.xy;
	vec2 cell = p / brick_size;
	float row = floor(cell.y);
	cell.x += mod(row, 2.0) * 0.5;
	vec2 id = floor(cell);
	vec2 f = fract(cell) * brick_size;   // position inside the brick, metres
	vec2 aa = fwidth(p) * 1.5 + 0.0005;
	float mx = smoothstep(mortar - aa.x, mortar + aa.x, f.x) * smoothstep(mortar - aa.x, mortar + aa.x, brick_size.x - f.x);
	float my = smoothstep(mortar - aa.y, mortar + aa.y, f.y) * smoothstep(mortar - aa.y, mortar + aa.y, brick_size.y - f.y);
	float is_brick = mx * my;
	float far_blend = clamp(length(fwidth(p)) * 30.0, 0.0, 1.0);   // far away: average colour, no pattern
	is_brick = mix(is_brick, 0.85, far_blend);
	float v = hash(id);
	float grain = texture(grain_noise, p * 1.3).r;
	vec3 col = brick_color * (0.75 + 0.5 * v) * (0.85 + 0.3 * grain);
	vec3 albedo = mix(mortar_color, col, is_brick);
	// Rain: wetter (darker, shinier) near the ground and in vertical streaks.
	float streak = smoothstep(0.55, 0.9, texture(grain_noise, vec2(p.x * 0.6, p.y * 0.04)).r);
	float wet = clamp(smoothstep(1.2, 0.0, world_pos.y) + streak * 0.6, 0.0, 1.0);
	albedo *= mix(1.0, 0.6, wet);
	float rough = mix(mix(0.92, 0.8, is_brick), 0.35, wet);
	vec3 emit = vec3(0.0);
	float metal = 0.0;
	if (windows) {
		float level = floor(world_pos.y / floor_height);
		float local_y = world_pos.y - level * floor_height - sill;
		float col_id = floor(p.x / window_spacing);
		float local_x = abs(p.x - (col_id + 0.5) * window_spacing);
		float border = 0.07;   // concrete frame around the glass
		bool in_frame = level >= 1.0 && world_pos.y < top && local_x < window_size.x * 0.5 + border
			&& local_y > -border && local_y < window_size.y + border;
		bool in_glass = in_frame && local_x < window_size.x * 0.5 && local_y > 0.0 && local_y < window_size.y;
		if (in_frame && !in_glass) {
			albedo = vec3(0.22, 0.22, 0.23) * mix(1.0, 0.6, wet);
			rough = 0.6;
		}
		if (in_glass) {
			float h = hash(vec2(col_id, level) + floor(world_pos.x * 0.1) * 7.0);
			bool lit = h < lit_chance;
			float blind = step(0.75, fract(h * 13.0)) * smoothstep(window_size.y * 0.55, window_size.y * 0.6, local_y);
			albedo = lit ? lit_color * 0.2 : vec3(0.015, 0.02, 0.03);
			rough = 0.04;
			metal = 0.3;
			emit = lit ? lit_color * lit_energy * (0.7 + 0.6 * fract(h * 7.0)) * (1.0 - blind * 0.7) : vec3(0.0);
		}
	}
	ALBEDO = albedo;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = emit;
}
