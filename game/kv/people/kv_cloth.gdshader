shader_type spatial;
render_mode cull_disabled;
// Cloth (chapter 25): folds and seams from the picture, our own dye, thread up close, and rain that darkens it from the
// shoulders down. Vertex colour: red = shirt, green = trousers.
uniform sampler2D folds : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 top : source_color = vec3(0.2);
uniform vec3 bottom : source_color = vec3(0.1);
uniform float wear : hint_range(0.0, 1.0) = 0.5;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float tall = 1.75;
uniform vec3 legs[6];                                    // hip, knee, ankle, left then right, in the body's space
uniform float thigh = 0.0;                               // m at the hip, 0 = this person wears no kurta
uniform float slim = 0.0;                                 // under a coat the thighs are drawn so much thinner: they're hidden, and don't cut the cloth
uniform float tuck = 0.0;                                 // under a cape the shirt lies this much closer (K-32)
#include "res://game/kv/people/kv_pale.gdshaderinc"
varying float near;
varying vec3 at;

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

// How far along `way` a point must go to be outside a leg that gets thinner from ra to rb.
float out_of(vec3 p, vec3 way, vec3 a, vec3 b, float ra, float rb) {
	vec3 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	vec3 d = p - (a + ab * t);
	float r = mix(ra, rb, t);
	float along = dot(d, way);
	float r2 = r * r - dot(d, d) + along * along;
	return r2 > 0.0 ? max(sqrt(r2) - along, 0.0) : 0.0;
}

void vertex() {
	VERTEX -= NORMAL * tuck * COLOR.r;
	if (thigh > 0.0 && COLOR.b > 0.05) {
		vec3 way = normalize(vec3(COLOR.a * 2.0 - 1.0, 0.0, (COLOR.b - 0.1) / 0.9 * 2.0 - 1.0) + vec3(0.0, 0.0001, 0.0));
		float m = 0.0;
		for (int i = 0; i < 6; i += 3) {
			m = max(m, out_of(VERTEX, way, legs[i], legs[i + 1], thigh, thigh * 0.74));
			m = max(m, out_of(VERTEX, way, legs[i + 1], legs[i + 2], thigh * 0.74, thigh * 0.60));
		}
		VERTEX += way * (m + 0.006) * smoothstep(0.08, 0.40, (0.11 - UV.y) / 0.08);      // nothing at the waist, all at the hem
	}
	if (slim > 0.0 && COLOR.g > 0.5) {
		vec3 on[2];
		float t[2];
		for (int l = 0; l < 2; l++) {
			vec3 ab = legs[l * 3 + 1] - legs[l * 3];
			t[l] = clamp(dot(VERTEX - legs[l * 3], ab) / dot(ab, ab), 0.0, 1.0);
			on[l] = legs[l * 3] + ab * t[l];
		}
		int l = distance(VERTEX, on[0]) < distance(VERTEX, on[1]) ? 0 : 1;
		VERTEX = mix(VERTEX, on[l], slim * smoothstep(0.0, 0.2, t[l]) * smoothstep(0.98, 0.65, t[l]));
	}
	near = 1.0 - smoothstep(0.5, 1.6, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
	at = VERTEX;
}

void fragment() {
	float f = texture(folds, UV).r;
	vec3 c = COLOR.r * top + COLOR.g * bottom;
	float old = noise(UV * 9.0) * 0.6 + noise(UV * 31.0) * 0.4;
	vec3 grey = vec3(dot(c, vec3(0.3, 0.6, 0.1)));
	c = mix(c, mix(grey, vec3(0.30, 0.28, 0.25), 0.25), wear * 0.35 * old);             // sun and washing
	vec2 w = UV * 2600.0;
	float thread = (step(0.5, fract(w.x * 0.5 + floor(w.y) * 0.5)) - 0.5) * near * 0.16 * (1.0 - smoothstep(0.35, 0.9, fwidth(w.x)));
	float line = 1.0 - clamp(at.y / tall, 0.0, 1.0);
	float soaked = smoothstep(line + noise(UV * 14.0) * 0.25 - 0.15, line + 0.15, wet * 1.35);
	if (pale > 0.0) {
		c = paled(c, old * 0.45 + noise(UV * 95.0) * 0.30 + noise(UV * 330.0) * 0.25, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	}
	ALBEDO = c * (f * 1.05 + 0.06) * (1.0 + thread) * mix(1.0, 0.45, soaked);
	NORMAL_MAP = texture(bumps, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.1, 0.7, soaked);
	ROUGHNESS = mix(0.92, 0.60, soaked * (0.5 + 0.5 * noise(UV * 60.0)));
	SPECULAR = mix(0.2, 0.32, soaked);
	RIM = 0.12 * (1.0 - soaked);
	RIM_TINT = 0.8;
}
