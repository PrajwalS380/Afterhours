shader_type spatial;
// Stones of the big island: the hill's own rock, laid on from three sides, with moss on top and dirt at the foot.
#include "res://game/kv/light/kv_fog.gdshaderinc"
uniform sampler2DArray colours : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray forms : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float wet : hint_range(0.0, 1.0) = 0.5;
uniform sampler2D heights : filter_nearest, repeat_disable;      // the ground round it, as kv_ground.gdshader has it

float ground(vec2 p) {
	vec2 g = (p - vec2(-36.0, -320.0)) / 2.0;
	ivec2 k = ivec2(floor(g));
	vec2 f = fract(g);
	float b = texelFetch(heights, k + ivec2(1, 0), 0).r;
	float c = texelFetch(heights, k + ivec2(0, 1), 0).r;
	return f.x + f.y <= 1.0 ? texelFetch(heights, k, 0).r * (1.0 - f.x - f.y) + b * f.x + c * f.y
		: texelFetch(heights, k + ivec2(1, 1), 0).r * (f.x + f.y - 1.0) + c * (1.0 - f.x) + b * (1.0 - f.y);
}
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
	// where it meets the ground: a rim of earth that rain has splashed up, and on the side away from the wind snow piled against it
	float over = place.y - ground(place.xz);
	float high = fx.b * k.x + fy.b * k.y + fz.b * k.z;
	float lump = (n2 - 0.5) * 0.16 + (high - 0.5) * 0.34;
	float rim = smoothstep(0.30, 0.06, over + lump);
	if (rim > 0.0) {
		vec3 earth = textureLod(colours, vec3(vec2(place.x + place.z, place.y * 1.3) / 2.7, 2.0), 1.5).rgb * vec3(1.12, 1.0, 0.92);
		c = mix(c, earth * mix(vec3(1.0), earth / (max(max(earth.r, earth.g), earth.b) + 0.05), 0.2) * (0.7 + 0.5 * n2), rim * 0.95);
	}
	ALBEDO = c * mix(1.0, 0.66, wet);
	ROUGHNESS = mix(0.86, 0.48, wet * (1.0 - max(moss * 0.6, rim)));
	SPECULAR = 0.4;
	if (rime > 0.005) {
		float lee = dot(normalize(n.xz + vec2(1e-4)), vec2(0.86, 0.5));
		float top = n.y * 1.05 - 0.42 + (rime - 0.6) * 0.5 + (n1 - 0.5) * 0.7 - (high - 0.5) * 0.55 + (n2 - 0.5) * 0.25;
		float piled = 0.06 + 0.26 * max(lee, 0.0) * rime - over - lump * 1.3;
		float lies = max(smoothstep(0.0, 0.10, top), smoothstep(0.0, 0.05, piled) * smoothstep(0.35, 0.7, rime));
		ALBEDO = mix(ALBEDO, vec3(0.60, 0.65, 0.70) * (0.84 + 0.28 * n2), lies * 0.96);
		ROUGHNESS = mix(ROUGHNESS, 0.84, lies);
		k *= 1.0 - lies * 0.7;
	}
	vec3 bent = vec3(0.0, fx.g - 0.5, fx.r - 0.5) * k.x + vec3(fy.r - 0.5, 0.0, 0.5 - fy.g) * k.y + vec3(fz.r - 0.5, fz.g - 0.5, 0.0) * k.z;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bent * 1.5), 0.0)).xyz);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
