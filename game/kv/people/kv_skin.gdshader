shader_type spatial;
// Skin (chapter 25): colour from below, pores, oil on top, and rain on it. The photo skin comes from MakeHuman (CC0).
global uniform float kv_clock;             // stands at 3:17
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D face_tex : source_color, filter_linear_mipmap_anisotropic;       // brows to neck, ear to ear: kv_face.py
uniform vec3 tone : source_color = vec3(1.0);
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float cold : hint_range(0.0, 1.0) = 0.0;
#include "res://game/kv/people/kv_pale.gdshaderinc"
varying float near;
const vec4 FACE = vec4(0.76, 0.355, 0.996, 0.68);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	near = 1.0 - smoothstep(0.6, 3.5, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	vec2 fuv = (UV - FACE.xy) / (FACE.zw - FACE.xy);
	vec2 rim = smoothstep(vec2(0.0), vec2(0.04), fuv) * smoothstep(vec2(1.0), vec2(0.96), fuv);
	float face = rim.x * rim.y;
	vec3 photo = texture(albedo_tex, UV).rgb;
	vec2 fdx = dFdx(fuv), fdy = dFdy(fuv);
	if (face > 0.0) {
		photo = mix(photo, textureGrad(face_tex, fuv, fdx, fdy).rgb, face);
	}
	vec3 c = photo * tone;
	float patches = noise(UV * 42.0) * 0.6 + noise(UV * 130.0) * 0.4;        // blood is never even under the skin
	c *= mix(vec3(1.0), vec3(1.07, 0.96, 0.94), (patches - 0.5) * 1.4);
	c = mix(c, c * vec3(0.90, 0.96, 1.04), cold * 0.6);
	float pores = 0.5;
	if (near > 0.01) {                            // only where somebody can see them
		vec2 q = UV * 1500.0;
		pores = noise(q) * 0.6 + noise(q * 0.43 + 7.0) * 0.4;
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		float h = pores * 0.00016 * near;
		vec2 slope = vec2(dFdx(h), dFdy(h));
		if (face > 0.5) {                            // what is dark on a face is deep: folds, lips, lids
			vec3 l = vec3(0.0010) * near;
			slope.x += dot(textureGrad(face_tex, fuv + fdx, fdx, fdy).rgb - photo, l);
			slope.y += dot(textureGrad(face_tex, fuv + fdy, fdx, fdy).rgb - photo, l);
		}
		vec3 g = cross(dy, NORMAL) * slope.x + cross(NORMAL, dx) * slope.y;
		float det = dot(dx, cross(dy, NORMAL));
		if (abs(det) > 1e-12) {
			NORMAL = normalize(NORMAL - g / det * 0.8);
		}
		c *= 1.0 - 0.10 * near * smoothstep(0.55, 0.25, pores);
	}
	vec2 deep = (UV - vec2(0.841, 0.905)) / vec2(0.090, 0.092);              // the lining of the mouth: no light gets in there
	float hollow = 1.0 - smoothstep(0.94, 1.0, length(deep));
	c = mix(c, c * vec3(0.10, 0.045, 0.04), hollow);
	float lum = dot(photo, vec3(0.3, 0.6, 0.1));
	float drops = smoothstep(0.62, 0.80, noise(UV * 210.0 + vec2(0.0, -kv_clock * 0.35))) * wet;
	if (pale > 0.0) {                             // the blood is gone: grey, dark round the eyes and lips, dry
		c = mix(c, vec3(0.40, 0.44, 0.47) * clamp(0.10 + 0.82 * pow(lum / 0.20, 1.15), 0.0, 1.45) * (0.80 + 0.40 * patches), pale);
		c = mix(c, vec3(0.46, 0.50, 0.53), pale * 0.7 * smoothstep(0.70, 0.95, patches * 0.5 + noise(UV * 520.0) * 0.4 + 0.35 * max((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0)));
	}
	ALBEDO = c * (1.0 - 0.22 * wet);
	ROUGHNESS = clamp(mix(0.60 - lum * 0.10 + (pores - 0.5) * 0.22, 0.22, wet * 0.7) - drops * 0.18, 0.08, 0.8);
	SPECULAR = (0.42 + 0.15 * wet) * (1.0 - hollow);
	AO = 1.0 - 0.9 * hollow;
	ROUGHNESS = mix(ROUGHNESS, 0.9, hollow);
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float hard = clamp(nl, 0.0, 1.0);
	float soft = clamp((nl + 0.26) / 1.5876, 0.0, 1.0);
	vec3 lit = mix(vec3(hard), vec3(soft), vec3(0.62, 0.26, 0.14));          // red light travels farthest under the skin
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(VIEW + LIGHT);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float a = ROUGHNESS * ROUGHNESS;
	float d = nh * nh * (a * a - 1.0) + 1.0;
	float f = 0.034 + 0.966 * pow(1.0 - clamp(dot(VIEW, h), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += vec3(min(a * a / (PI * d * d) * f * 0.25, 4.0)) * hard * ATTENUATION * LIGHT_COLOR / PI * SPECULAR_AMOUNT * 2.0;
}
