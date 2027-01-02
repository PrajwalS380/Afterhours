shader_type spatial;
// The big island's ground (chapter 70): flat sheets lifted by a picture of heights, eight photographed grounds of which the
// two strongest are seen, each reaching up through the other where its stones stand out. Cliffs are looked at from the side.
uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D leans : filter_linear, repeat_disable;
uniform sampler2D first : filter_linear, repeat_disable;
uniform sampler2D second : filter_linear, repeat_disable;
uniform sampler2DArray colours : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray forms : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 corner = vec3(-36.0, 2.0, -320.0);      // x, metres between two heights, z
uniform float wet : hint_range(0.0, 1.0) = 0.6;

#include "res://game/kv/light/kv_fog.gdshaderinc"

const float METRES[8] = {2.3, 2.0, 2.7, 3.2, 1.9, 3.6, 2.3, 2.8};
const vec3 TINT[8] = {vec3(0.47, 0.50, 0.36), vec3(0.74, 0.66, 0.46), vec3(1.12, 1.0, 0.92), vec3(1.55, 1.42, 1.22), vec3(0.8), vec3(0.80, 0.80, 0.84), vec3(0.85), vec3(0.95)};
const float DRINKS[8] = {0.55, 0.6, 0.7, 0.75, 0.35, 0.45, 0.6, 0.8};

varying vec3 place;
varying vec3 face;
varying vec4 much0;
varying vec4 much1;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 cell = (at.xz - corner.xz) / corner.y;
	ivec2 k = ivec2(round(cell));
	float h = texelFetch(heights, k, 0).r;
	vec2 l = texelFetch(leans, k, 0).rg * 2.0 - 1.0;
	face = vec3(l.x, sqrt(max(1.0 - dot(l, l), 0.01)), l.y);
	NORMAL = face;
	much0 = texelFetch(first, k, 0);
	much1 = texelFetch(second, k, 0);
	place = vec3(at.x, h - UV.x, at.z);
	VERTEX.y = place.y;                                  // sheets stand at height 0 and aren't turned
}

void take(int i, vec2 uv, vec2 dx, vec2 dy, float mix_, out vec3 c, out vec3 f) {
	float m = 1.0 / METRES[i];
	vec2 far_ = mat2(vec2(0.31, 0.19), vec2(-0.19, 0.31)) * uv * m + 0.37;      // the same ground 2.7 times larger and turned: no squares from afar
	vec2 fx = mat2(vec2(0.31, 0.19), vec2(-0.19, 0.31)) * dx * m;
	vec2 fy = mat2(vec2(0.31, 0.19), vec2(-0.19, 0.31)) * dy * m;
	vec3 a = textureGrad(colours, vec3(uv * m, float(i)), dx * m, dy * m).rgb;
	vec3 b = textureGrad(colours, vec3(far_, float(i)), fx, fy).rgb;
	c = mix(a, b, mix_) * TINT[i];
	f = textureGrad(forms, vec3(uv * m, float(i)), dx * m, dy * m).rgb;
}

void fragment() {
	vec3 n = normalize(face);
	float n0 = texture(noise, place.xz * 0.013).r;
	float n1 = texture(noise, place.xz * 0.061 + 0.3).r;
	float n2 = texture(noise, place.xz * 0.37 + 0.6).r;
	float w[8] = {much0.r, much0.g, much0.b, much0.a, much1.r, much1.g, much1.b, much1.a};
	int a = 0;
	int b = 1;
	for (int i = 0; i < 8; i++) {
		w[i] *= 1.0 + 0.45 * sin(n1 * 11.0 + n2 * 4.0 + float(i) * 2.1);
	}
	w[5] += 1.6 * smoothstep(0.80, 0.66, n.y);
	if (w[1] > w[0]) {
		a = 1;
		b = 0;
	}
	for (int i = 2; i < 8; i++) {
		if (w[i] > w[a]) {
			b = a;
			a = i;
		} else if (w[i] > w[b]) {
			b = i;
		}
	}
	// where the ground stands up, the picture is laid on from the side
	vec3 s = abs(n);
	vec2 uv = s.y > 0.66 ? place.xz : s.x > s.z ? vec2(place.z, -place.y) : vec2(place.x, -place.y);
	vec2 dx = s.y > 0.66 ? dFdx(place.xz) : s.x > s.z ? dFdx(vec2(place.z, -place.y)) : dFdx(vec2(place.x, -place.y));
	vec2 dy = s.y > 0.66 ? dFdy(place.xz) : s.x > s.z ? dFdy(vec2(place.z, -place.y)) : dFdy(vec2(place.x, -place.y));
	float away = distance(place, CAMERA_POSITION_WORLD);
	float mix_ = mix(smoothstep(0.35, 0.65, n1), 0.75, smoothstep(12.0, 45.0, away));
	vec3 c;
	vec3 f;
	take(a, uv, dx, dy, mix_, c, f);
	float k = smoothstep(0.0, 0.62, w[a] - w[b]);
	float drinks = DRINKS[a];
	if (k < 0.98) {
		vec3 c2;
		vec3 f2;
		take(b, uv, dx, dy, mix_, c2, f2);
		float t = 0.5 + 0.5 * k + ((f.b - f2.b) * 0.5 + (n2 - 0.5) * 0.7) * (1.0 - k) * smoothstep(0.0, 0.15, k);
		t = clamp(t, 0.0, 1.0);
		c = mix(c2, c, t);
		f = mix(f2, f, t);
		drinks = mix(DRINKS[b], drinks, t);
	}
	c *= 0.78 + 0.44 * n0;
	c *= mix(vec3(1.0), vec3(1.06, 1.0, 0.90), smoothstep(0.4, 0.7, n1));
	// rock lies in bands, harder and softer ones, with cracks between them
	float rock = a == 5 ? k : 0.0;
	float bed = place.y + place.x * 0.06 - place.z * 0.045 + (n1 - 0.5) * 1.6;
	float band = texture(noise, vec2(bed * 0.11, 0.21)).r;
	float crack = smoothstep(0.10, 0.0, abs(fract(bed / 1.55) - 0.5) * 1.55 - 0.02) * smoothstep(0.86, 0.62, n.y);
	c *= mix(1.0, (0.50 + 0.95 * band) * (1.0 - 0.62 * crack), rock);

	float pan = smoothstep(84.0, 74.0, distance(place.xz, vec2(110.0, -190.0)));      // the Salt Pans: where brine dried, white crystals with a ragged edge
	float crust = 0.0;
	if (pan > 0.0) {
		float g1 = texture(noise, place.xz * 1.9).r;
		float g2 = texture(noise, place.zx * 6.1 + 0.3).r;
		crust = pan * smoothstep(0.03, -0.03, place.y - 1.17 - (n2 - 0.5) * 0.26 - (g1 - 0.5) * 0.16 - (g2 - 0.5) * 0.08);
		c = mix(c, vec3(0.50, 0.52, 0.53) * (0.55 + 0.5 * g2 + 0.35 * g1), crust * 0.9);
	}
	float strand = smoothstep(2.0, 1.15, place.y) * (1.0 - crust);              // where the sea has just been
	float up = smoothstep(0.6, 0.92, n.y);
	float damp = clamp(max(wet * (0.65 + 0.35 * up), strand), 0.0, 1.0);
	float low = 1.0 - f.b * 0.3 - n2 * 0.55 - n1 * 0.45;
	float stand = up * smoothstep(0.93, 1.0, n.y) * smoothstep(0.02, 0.14, low - (0.52 - 0.32 * wet)) * step(0.45, wet) * (1.0 - rock) * smoothstep(60.0, 25.0, away);
	vec3 soaked = c * mix(vec3(1.0), c / (max(max(c.r, c.g), c.b) + 0.05), 0.2 * drinks) * (1.0 - 0.5 * drinks);
	ALBEDO = mix(c, soaked, damp) * (1.0 - 0.45 * stand);
	ROUGHNESS = mix(mix(clamp(f.b, 0.55, 1.0), 0.46, damp * 0.7), 0.05, stand);
	SPECULAR = mix(0.4, 0.5, stand);
	float grain = texture(noise, place.xz * 1.13 + 0.4).r;        // drifts as the wind lays them, their edges broken by blades and stones
	rime_on(ALBEDO, ROUGHNESS, up * (1.0 - stand), 0.0, f.b, grain, n0 * 0.45 + n1 * 0.55 + (0.8 - f.b) * 0.6 + (grain - 0.5) * 0.35 + (n2 - 0.5) * 0.3 + 0.22, 0.0);
	vec2 slope = (f.rg * 2.0 - 1.0) * (1.0 - stand) * (1.0 - smoothstep(25.0, 80.0, away) * 0.7) * vec2(1.0, -1.0);
	vec3 bent = s.y > 0.66 ? vec3(slope.x, 0.0, slope.y) : s.x > s.z ? vec3(0.0, -slope.y, slope.x) : vec3(slope.x, -slope.y, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bent * 0.95), 0.0)).xyz);
	AO = mix(1.0, 0.6, rock * crack);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
