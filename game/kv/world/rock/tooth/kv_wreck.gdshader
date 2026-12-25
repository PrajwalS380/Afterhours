shader_type spatial;
// The wreck in the rock of level 25 (K-42): tarred planks that lay on the bottom of the harbour for a hundred years.
// UV: metres along the planks and across them. COLOR: r 0 hull, 0.5 deck and inside, 1 squared timber; g how dark it is there.
// COLOR.a 0: rope, cloth and weed on it, rgb is their own colour.
render_mode cull_back;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet : hint_range(0.0, 1.0) = 0.75;
uniform float frozen = 0.0;
uniform float sparkle = 0.0;                // as on the stone: sea life that glows on wet wood where it's dark
uniform highp float now = 0.0;
uniform float through = 0.30;
varying highp vec3 on;
varying highp vec3 place;
varying vec3 out_way;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float soft(highp vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5453);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	on = VERTEX;
	out_way = NORMAL;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float hull = 1.0 - smoothstep(0.1, 0.4, COLOR.r);
	float deck = smoothstep(0.1, 0.4, COLOR.r) * (1.0 - smoothstep(0.6, 0.9, COLOR.r));
	float timber = smoothstep(0.6, 0.9, COLOR.r);
	float wide = mix(mix(0.24, 0.17, deck), 10.0, timber);             // m, a plank
	highp vec2 at = UV;
	float row = floor(at.y / wide);
	float own = hash(row + 7.0 * floor(COLOR.r * 2.9));
	// each plank ends somewhere, never beside the end of the next
	float long_ = mix(5.2, 3.8, deck);
	highp float run = at.x / long_ + own * 7.3;
	float piece = hash(floor(run) * 3.7 + row * 1.9);
	float off = abs(fract(at.y / wide) - 0.5) * 2.0;
	float ends = abs(fract(run) - 0.5) * 2.0;
	float px = fwidth(at.y);
	float near = clamp(1.0 - px * 28.0, 0.0, 1.0);
	float seam = smoothstep(1.0 - (0.016 + px) / wide, 1.0, off) * (1.0 - timber) * smoothstep(0.35, 0.05, px / wide);
	seam = max(seam, smoothstep(1.0 - 0.012 / long_, 1.0, ends) * (1.0 - timber) * near);

	vec3 g = texture(grain_tex, vec2(at.x * 0.10 + own, at.y * 2.3 + piece)).rgb;          // long fibres
	vec3 g2 = texture(grain_tex, at * 0.9 + piece).rgb;
	float big = texture(grain_tex, on.zy * 0.043 + on.x * 0.05).b;
	float big2 = texture(grain_tex, on.zy * vec2(0.021, 0.09) + 0.4).b;
	float h = g.b;
	vec3 tar = mix(vec3(0.024, 0.021, 0.018), vec3(0.092, 0.077, 0.062), h * 0.5 + piece * 0.5);
	vec3 bare = mix(vec3(0.090, 0.070, 0.050), vec3(0.23, 0.195, 0.155), h * 0.6 + piece * 0.4);
	float worn = clamp(smoothstep(0.52, 0.80, big + (piece - 0.5) * 0.30) * 0.55 + deck * 0.75 + timber * 0.65, 0.0, 1.0);
	vec3 c = mix(tar, bare, worn);
	// iron bolts, and rust that ran down from them
	vec2 bolt = vec2(fract(at.x / 0.65 + own * 0.3) - 0.5, fract(at.y / wide) - 0.5) * vec2(0.65, wide);
	float head = smoothstep(0.017, 0.011, length(bolt)) * (1.0 - timber) * near * step(0.25, hash(floor(at.x / 0.65 + own * 0.3) + row * 5.0));
	float streak = smoothstep(0.55, 0.75, texture(grain_tex, vec2(on.z * 0.75, on.y * 0.035 + 0.2)).b * 0.6 + big2 * 0.5) * hull;
	c = mix(c, vec3(0.155, 0.062, 0.026), streak * 0.65);
	c = mix(c, vec3(0.115, 0.050, 0.026), head);
	// what grew on it: green slime where water stood, limpets low on the hull
	float slime = smoothstep(0.50, 0.66, big2 * 0.6 + big * 0.5) * mix(0.35, 0.9, hull);
	c = mix(c, mix(vec3(0.020, 0.034, 0.012), vec3(0.055, 0.070, 0.022), g2.b), slime * 0.7);
	float shells = smoothstep(0.62, 0.74, big * 0.8 + 0.30 * smoothstep(3.0, 0.3, on.y)) * hull * smoothstep(3.6, 2.0, on.y);
	vec2 cell = at * 11.0;
	float mine = hash(dot(floor(cell), vec2(12.9, 78.2)));
	float shell = smoothstep(0.42, 0.28, length(fract(cell) - 0.5 + (mine - 0.5) * 0.3)) * step(0.4, mine);
	c = mix(c, vec3(0.33, 0.31, 0.27), shells * mix(0.16, shell, near) * 0.8);
	c *= mix(0.78, 1.10, piece);
	c *= 1.0 - 0.86 * seam;
	float thing = step(COLOR.a, 0.5);
	c = mix(c * (1.0 - 0.40 * COLOR.g), COLOR.rgb * (0.7 + 0.6 * g2.b), thing);
	float film = wet * (0.35 + 0.65 * smoothstep(0.40, 0.62, big2));
	film *= 1.0 - 0.7 * thing;
	c *= 1.0 - 0.35 * film;
	ALBEDO = c;
	ROUGHNESS = mix(0.86, 0.30, film);
	SPECULAR = 0.42;
	vec3 n = normalize(out_way);
	vec3 side = abs(n.y) > 0.8 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
	float round_ = (fract(at.y / wide) - 0.5) * (1.0 - timber) * smoothstep(0.35, 0.05, px / wide);
	vec3 m = n + side * (round_ * 0.30 + (g.g - 0.5) * 0.5 * near) + vec3(0.0, 0.0, (g2.r - 0.5) * 0.25 * near);
	float up = smoothstep(0.5, 0.9, n.y);
	vec3 iced = ALBEDO;
	float iced_rough = ROUGHNESS;
	rime_on(iced, iced_rough, up, max(COLOR.g, 1.0 - up), h, 0.5, big, 0.3);
	ALBEDO = mix(ALBEDO, iced, frozen);
	ROUGHNESS = mix(ROUGHNESS, iced_rough, frozen);
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * normalize(m), 0.0)).xyz);
	AO = mix((1.0 - 0.65 * COLOR.g) * (1.0 - 0.6 * seam), 1.0, thing);
	AO_LIGHT_AFFECT = 0.35;
	float deep = smoothstep(0.35, 0.75, COLOR.g) * (1.0 - thing) * sparkle;
	if (deep > 0.0) {
		float patch_ = smoothstep(0.45, 0.78, soft(vec2(at.x * 0.45, at.y * 1.1 + own)) * 0.75 + seam * 0.12);
		float fine = mix(soft(at * 44.0) * soft(at * 17.0 + 5.0) * 2.4, 0.6, 1.0 - near);
		float moves = 0.62 + 0.38 * sin(now * 0.9 + soft(at * 0.3) * 9.0);
		EMISSION = mix(vec3(0.005, 0.030, 0.042), vec3(0.012, 0.088, 0.104), patch_) * (0.22 + patch_ * (0.28 + 1.1 * fine * fine)) * deep * moves * 0.5;
		EMISSION += (vec3(0.0070, 0.0110, 0.0135) * (0.5 + 0.8 * h) + vec3(0.050, 0.064, 0.078) * seam * hash(row * 3.1 + floor(at.x * 0.7)) * near) * deep;      // and the sky comes in between the planks
	}
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
	FOG.a *= mix(1.0, through, smoothstep(0.0, 9.0, distance(place, CAMERA_POSITION_WORLD)));
}
