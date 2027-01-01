shader_type spatial;
// Stones of the big island: the hill's own rock, laid on from three sides, with moss on top and dirt at the foot.
#include "res://game/kv/light/kv_fog.gdshaderinc"
uniform sampler2DArray colours : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray forms : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float wet : hint_range(0.0, 1.0) = 0.5;
varying vec3 place;
varying vec3 face;
varying float foot;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = normalize(mat3(MODEL_MATRIX) * NORMAL);
	foot = VERTEX.y;
}

void fragment() {
	vec3 n = normalize(face);
	vec3 k = pow(abs(n), vec3(5.0));
	k /= k.x + k.y + k.z;
	vec3 p = place / 2.6;
	vec3 c = texture(colours, vec3(p.xz, 5.0)).rgb * k.y + texture(colours, vec3(p.zy, 5.0)).rgb * k.x + texture(colours, vec3(p.xy, 5.0)).rgb * k.z;
	vec3 fx = texture(forms, vec3(p.zy, 5.0)).rgb;
	vec3 fy = texture(forms, vec3(p.xz, 5.0)).rgb;
	vec3 fz = texture(forms, vec3(p.xy, 5.0)).rgb;
	float n1 = texture(noise, place.xz * 0.09 + place.y * 0.06).r;
	float n2 = texture(noise, place.xz * 0.7 + place.y * 0.5).r;
	c *= vec3(0.74, 0.76, 0.80) * (0.6 + 0.8 * n1);
	float moss = smoothstep(0.35, 0.8, n.y + (n1 - 0.5) * 1.1 + (n2 - 0.5) * 0.5);
	c = mix(c, vec3(0.075, 0.095, 0.035) * (0.6 + 0.9 * n2), moss * 0.65);
	c = mix(c, vec3(0.16, 0.075, 0.045), smoothstep(0.16, -0.05, foot + (n2 - 0.5) * 0.15) * 0.75);
	ALBEDO = c * mix(1.0, 0.66, wet);
	ROUGHNESS = mix(0.86, 0.48, wet * (1.0 - moss * 0.6));
	SPECULAR = 0.4;
	rime_on(ALBEDO, ROUGHNESS, smoothstep(0.5, 0.9, n.y), 0.0, 0.5, n2, n1, 0.0);
	vec3 bent = vec3(0.0, fx.g - 0.5, fx.r - 0.5) * k.x + vec3(fy.r - 0.5, 0.0, 0.5 - fy.g) * k.y + vec3(fz.r - 0.5, fz.g - 0.5, 0.0) * k.z;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bent * 1.5), 0.0)).xyz);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
