shader_type spatial;
// The body of an avalanche (K-44): a sheet over the ground that only stands up where the snow runs. UV.x: m down its line, UV.y: −1 … 1 across.
render_mode cull_back;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float front = 0.0;           // m
uniform float long_ = 34.0;
uniform float high = 1.1;            // m, at its thickest
varying highp vec3 place;
varying vec2 on;
varying float thick;

float body(vec2 p) {
	float behind = front - p.x;
	float along = smoothstep(-0.2, 3.5, behind) * (1.0 - smoothstep(long_ * 0.35, long_, behind));
	float edge = 1.0 - smoothstep(0.55, 1.0, abs(p.y) + (textureLod(grain_tex, vec2((p.x - front * 0.8) * 0.05, p.y * 0.2), 2.0).b - 0.5) * 0.7);
	// clods: they go with the snow, a little slower than its front
	vec2 q = vec2(p.x - front * 0.82, p.y * 7.0);
	float n = textureLod(grain_tex, q * 0.026, 3.0).b * 0.75 + textureLod(grain_tex, q * 0.071 + 0.4, 3.0).b * 0.25;
	return along * edge * (0.25 + 1.5 * smoothstep(0.30, 0.75, n));
}

void vertex() {
	on = UV;
	thick = body(UV);
	VERTEX.y += thick * high - 0.10;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (thick < 0.04) {
		discard;
	}
	vec2 q = vec2(on.x - front * 0.82, on.y * 7.0);
	vec3 a = texture(grain_tex, q * 0.045).rgb;
	vec3 b = texture(grain_tex, q * 0.17 + 0.3).rgb;
	float n = a.b * 0.6 + b.b * 0.4;
	ALBEDO = mix(vec3(0.62, 0.69, 0.78), vec3(0.80, 0.84, 0.88), smoothstep(0.30, 0.62, n));
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
	vec3 side = normalize(cross(dFdy(place), dFdx(place)));
	side *= sign(dot(side, CAMERA_POSITION_WORLD - place));
	side = normalize(mix(vec3(0.0, 1.0, 0.0), side, 0.45) + vec3(a.r - 0.5, 0.0, a.g - 0.5) * 0.9 + vec3(b.r - 0.5, 0.0, b.g - 0.5) * 0.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(side, 0.0)).xyz);
	AO = 0.55 + 0.45 * smoothstep(0.2, 0.5, n);
	AO_LIGHT_AFFECT = 0.4;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
