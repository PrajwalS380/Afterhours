shader_type spatial;
// The bottom of the harbour, as nobody ever saw it (K-40): mud with ripples and the channels in which the last water runs out.
#include "res://game/kv/light/kv_fog.gdshaderinc"
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying highp vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 g = texture(grain_tex, place.xz * 0.9).rgb;
	vec3 w = texture(grain_tex, place.xz * vec2(0.05, 0.021)).rgb;
	float ripple = sin(place.x * 9.0 + w.b * 14.0 + g.b * 1.5);
	float far = clamp(length(fwidth(place.xz)) * 5.0, 0.0, 1.0);
	float wet_ = smoothstep(0.36, 0.64, w.b * 0.6 + texture(grain_tex, place.xz * 0.013).b * 0.4 + (g.b - 0.5) * 0.1);
	ALBEDO = mix(vec3(0.17, 0.15, 0.125), vec3(0.055, 0.058, 0.060), wet_) * (0.6 + 0.8 * g.b);
	ROUGHNESS = mix(0.55, 0.12, wet_);
	vec3 n = normalize(vec3((g.r - 0.5) * 0.5 + ripple * 0.30 * (1.0 - wet_), 1.0, (g.g - 0.5) * 0.5) * vec3(1.0 - far, 1.0, 1.0 - far));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
	FOG.a *= mix(0.75, 0.45, smoothstep(2.0, 24.0, distance(place, CAMERA_POSITION_WORLD)));
}
