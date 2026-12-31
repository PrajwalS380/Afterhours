shader_type spatial;
render_mode cull_disabled, skip_vertex_transform;
// Palms, bushes and grass of the big island. COLOR = colour, a: how much it gives way to the wind (0 trunk … 1 tip).
// With KV_GRASS the tufts belong to nobody: a square of them walks along with the eye, each on its own fixed place.
#include "res://game/kv/light/kv_fog.gdshaderinc"
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float wind = 0.35;                       // 0 still, 1 storm
uniform float wet : hint_range(0.0, 1.0) = 0.5;
uniform float now = 0.0;
#ifdef KV_GRASS
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D first : filter_nearest, repeat_disable;
uniform vec3 corner = vec3(-36.0, 2.0, -320.0);
uniform vec2 middle = vec2(0.0);
uniform int across = 60;
uniform float cell = 0.5;
uniform vec4 block0 = vec4(-4.2, -17.6, 129.0, 17.6);
uniform vec4 block1 = vec4(-18.0, 17.6, 107.0, 229.0);

float height_at(vec2 p) {
	vec2 q = (p - corner.xz) / corner.y;
	ivec2 k = ivec2(floor(q));
	vec2 f = fract(q);
	float b = texelFetch(heights, k + ivec2(1, 0), 0).r;
	float c = texelFetch(heights, k + ivec2(0, 1), 0).r;
	if (f.x + f.y <= 1.0) {
		float a = texelFetch(heights, k, 0).r;
		return a + (b - a) * f.x + (c - a) * f.y;
	}
	float d = texelFetch(heights, k + ivec2(1), 0).r;
	return d + (c - d) * (1.0 - f.x) + (b - d) * (1.0 - f.y);
}
#endif

varying vec3 place;
varying vec3 tone;

vec3 dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

void vertex() {
	tone = COLOR.rgb;
	float gives = COLOR.a;
#ifdef KV_GRASS
	vec2 own = vec2(float(INSTANCE_ID % across), float(INSTANCE_ID / across)) * cell;
	float side = float(across) * cell;
	vec2 base = own + side * floor((middle - own) / side + 0.5);
	vec3 r = dice(floor(base / cell + 0.5));
	vec2 at = base + (r.xy - 0.5) * cell * 1.5;
	vec4 lies = texelFetch(first, ivec2(round((at - corner.xz) / corner.y)), 0);
	float gone = distance(at, middle) / (side * 0.5);
	float much = smoothstep(0.22, 0.62, lies.r + lies.g * 0.8 + (r.z - 0.5) * 0.5) * (1.0 - smoothstep(0.65, 1.0, gone));
	much *= float(at.x < block0.x || at.x > block0.z || at.y < block0.y || at.y > block0.w) * float(at.x < block1.x || at.x > block1.z || at.y < block1.y || at.y > block1.w);
	float turn = r.z * 6.283;
	float big = much * (0.6 + 0.9 * r.x);
	mat2 t = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec3 v = VERTEX * big;
	v.xz = t * v.xz;
	place = vec3(at.x + v.x, height_at(at) + v.y - 0.02, at.y + v.z);
	tone = mix(tone, tone * vec3(1.75, 1.35, 0.95), clamp(lies.g * 1.4 + (r.y - 0.6) * 0.8, 0.0, 1.0));
	NORMAL = normalize(vec3(v.x * 0.6, 1.0, v.z * 0.6));
	gives *= big * 0.25;
#else
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(MODEL_MATRIX) * NORMAL);
#endif
	float gust = textureLod(noise, place.xz * 0.012 - vec2(now * 0.055, now * 0.02), 0.0).r * 1.6 - 0.3;
	float shiver = sin(now * 5.3 + place.x * 2.1 + place.z * 1.7 + place.y) * 0.16;
	vec2 blow = vec2(0.9, 0.36) * wind * (gust + shiver) * gives;
	place.xz += blow;
	place.y -= dot(blow, blow) * 0.35;
	VERTEX = (VIEW_MATRIX * vec4(place, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) {
		n = -n;
	}
	float spots = texture(noise, place.xz * 0.41 + place.y * 0.23).r;
	vec3 c = tone * (0.72 + 0.56 * spots);
	ALBEDO = c * mix(1.0, 0.72, wet);
	ROUGHNESS = mix(0.75, 0.42, wet);
	SPECULAR = 0.35;
	BACKLIGHT = c * vec3(0.55, 0.62, 0.30) * smoothstep(0.02, 0.2, COLOR.a);
	rime_on(ALBEDO, ROUGHNESS, smoothstep(0.3, 0.9, abs((INV_VIEW_MATRIX * vec4(n, 0.0)).y)), 0.0, 0.5, spots, spots, 0.0);
	NORMAL = n;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
