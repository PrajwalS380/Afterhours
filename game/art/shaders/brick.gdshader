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
uniform float ground = 0.0;                      // world height of the street this wall stands on (D-1601: roofs look down)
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
	float wet = clamp(smoothstep(1.2, 0.0, world_pos.y - ground) + streak * 0.6, 0.0, 1.0);
	albedo *= mix(1.0, 0.6, wet);
	float rough = mix(mix(0.92, 0.8, is_brick), 0.35, wet);
	vec3 emit = vec3(0.0);
	float metal = 0.0;
	bool roof = abs(world_normal.y) > 0.5;           // D-1601: a flat roof is patched grey felt, not a wall on its side
	if (roof) {
		float patchy = texture(grain_noise, world_pos.xz * 0.045).r;
		float fine = texture(grain_noise, world_pos.xz * 0.6).r;
		albedo = mix(vec3(0.075, 0.075, 0.078), vec3(0.15, 0.145, 0.135), patchy) * (0.8 + 0.4 * fine);
		rough = mix(0.45, 0.95, smoothstep(0.35, 0.55, patchy));   // rain standing in the low spots
	}
	if (windows && !roof) {
		float level = floor((world_pos.y - ground) / floor_height);
		float local_y = world_pos.y - ground - level * floor_height - sill;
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
			float gx = p.x - (col_id + 0.5) * window_spacing;            // signed, across the pane
			vec2 uv = vec2(gx / window_size.x + 0.5, local_y / window_size.y);   // 0..1 on the glass
			vec2 paa = fwidth(uv) * 1.5 + 0.0005;
			// D-1364: what a lit window in a lane shows. The light: warm bulb, cool tube light or a TV's blue
			// flicker; brightest near the ceiling, falling off to the sill and the sides of the room.
			float kind = fract(h * 29.0);
			vec3 light = kind < 0.55 ? lit_color : (kind < 0.88 ? vec3(0.78, 0.92, 1.0) : vec3(0.35, 0.5, 1.0));
			float room = mix(0.45, 1.0, smoothstep(0.0, 0.9, uv.y)) * (1.0 - 0.35 * pow(abs(uv.x - 0.5) * 2.0, 2.0));
			// A curtain drawn from one side, part of the way, its folds lit through from behind.
			float side = step(0.5, fract(h * 17.0));
			float cx = side > 0.5 ? uv.x : 1.0 - uv.x;
			float reach = mix(0.15, 0.7, fract(h * 5.0));
			float curtain = 1.0 - smoothstep(reach - paa.x * 2.0, reach + paa.x * 2.0, cx);
			float folds = 0.6 + 0.4 * sin(cx * 38.0 + fract(h * 3.0) * 6.0);
			vec3 cloth = mix(vec3(0.9, 0.35, 0.25), vec3(0.95, 0.8, 0.45), fract(h * 41.0));
			float blind = step(0.75, fract(h * 13.0)) * smoothstep(0.55, 0.6, uv.y);
			// Iron grille bars (every window in the lane has one) and the centre bar: dark against the light.
			// Thin vertical rods 11 cm apart (1.6 cm thick) with one cross rail, as lane window grilles are.
			float rod_d = abs(fract(gx / 0.11) - 0.5) * 0.11;            // metres from the nearest rod's centre
			float rod = 1.0 - smoothstep(0.009, 0.009 + fwidth(gx) * 1.2, rod_d);
			float rail = 1.0 - smoothstep(0.012, 0.012 + fwidth(local_y) * 1.2, abs(uv.y - 0.5) * window_size.y);
			float bar_mid = 1.0 - smoothstep(0.02, 0.02 + fwidth(gx) * 1.2, abs(gx));
			float iron = max(max(rod, rail), bar_mid) * (1.0 - clamp(length(fwidth(p)) * 6.0, 0.0, 1.0));   // fades far off
			iron = max(iron, 1.0 - smoothstep(0.0, 0.03 + paa.x, min(uv.x, 1.0 - uv.x)));   // frame inside the frame
			vec3 glow = light * room * (1.0 - curtain) + cloth * light * folds * room * 0.42 * curtain;
			albedo = lit ? light * 0.2 : vec3(0.015, 0.02, 0.03);
			rough = 0.04;
			metal = 0.3;
			emit = lit ? glow * lit_energy * (0.55 + 0.45 * fract(h * 7.0)) * (1.0 - blind * 0.7) : vec3(0.0);
			albedo = mix(albedo, vec3(0.03, 0.028, 0.026), iron);
			rough = mix(rough, 0.55, iron);
			metal = mix(metal, 0.0, iron);
			emit *= 1.0 - iron;
		}
	}
	ALBEDO = albedo;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = emit;
}
