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
uniform bool grains = true;                          // small stones right before the eye: not on weak phones

#include "res://game/kv/light/kv_fog.gdshaderinc"

const float METRES[8] = {2.3, 2.0, 2.7, 3.2, 1.9, 3.6, 2.3, 2.8};
const vec3 TINT[8] = {vec3(0.47, 0.50, 0.36), vec3(0.74, 0.66, 0.46), vec3(1.12, 1.0, 0.92), vec3(1.55, 1.42, 1.22), vec3(0.8), vec3(0.80, 0.80, 0.84), vec3(0.85), vec3(0.95)};
const vec2 LIES[8] = {vec2(0.82, 5.5), vec2(0.78, 5.3), vec2(0.62, 4.0), vec2(0.85, 7.0), vec2(0.69, 3.8), vec2(0.72, 5.0), vec2(0.64, 4.3), vec2(0.76, 4.2)};      // the lowest place of each picture, and what stretches it to 0 … 1
const float DRINKS[8] = {0.55, 0.6, 0.7, 0.75, 0.35, 0.45, 0.6, 0.8};

varying vec3 place;
varying vec3 face;
varying vec4 much0;
varying vec4 much1;
varying float hollow;                                 // m that the ground around lies higher than here: there snow and water gather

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
	ivec2 most = textureSize(heights, 0) - 2;
	ivec2 q = clamp(k, ivec2(2), most - 1);
	hollow = (texelFetch(heights, q + ivec2(2, 0), 0).r + texelFetch(heights, q - ivec2(2, 0), 0).r + texelFetch(heights, q + ivec2(0, 2), 0).r + texelFetch(heights, q - ivec2(0, 2), 0).r) * 0.25 - h;
	VERTEX.y = place.y;                                  // sheets stand at height 0 and aren't turned
}

void take(int i, vec2 uv, vec2 dx, vec2 dy, float mix_, out vec3 c, out vec3 f) {
	float m = 1.0 / METRES[i];
	vec2 far_ = mat2(vec2(0.31, 0.19), vec2(-0.19, 0.31)) * uv * m + 0.37;      // the same ground 2.7 times larger and turned: no squares from afar
	vec2 fx = mat2(vec2(0.31, 0.19), vec2(-0.19, 0.31)) * dx * m;
	vec2 fy = mat2(vec2(0.31, 0.19), vec2(-0.19, 0.31)) * dy * m;
	vec3 a = textureGrad(colours, vec3(uv * m, float(i)), dx * m, dy * m).rgb;
	if (mix_ > 0.02) {
		a = mix(a, textureGrad(colours, vec3(far_, float(i)), fx, fy).rgb, mix_);
	}
	c = a * TINT[i];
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
	bool flat_ = s.y > 0.74 + (n2 - 0.5) * 0.12;          // on a slope one picture ends raggedly and the one from the side begins: nothing is drawn out
	vec2 uv = flat_ ? place.xz : s.x > s.z ? vec2(place.z, -place.y) : vec2(place.x, -place.y);
	vec2 dx = flat_ ? dFdx(place.xz) : s.x > s.z ? dFdx(vec2(place.z, -place.y)) : dFdx(vec2(place.x, -place.y));
	vec2 dy = flat_ ? dFdy(place.xz) : s.x > s.z ? dFdy(vec2(place.z, -place.y)) : dFdy(vec2(place.x, -place.y));
	float away = distance(place, CAMERA_POSITION_WORLD);
	float mix_ = mix(smoothstep(0.35, 0.65, n1), 0.75, smoothstep(12.0, 45.0, away));
	float close = grains ? smoothstep(7.5, 3.0, away) : 0.0;
	mix_ *= 1.0 - close;                                  // right before the eye the grain breaks up the pattern instead
	// how deep snow lies (D-1838): closed in hollows and on the side the wind doesn't reach, thin on steps, none on walls
	float deep = -1.0;
	float drift = 0.5;
	float lies = 0.0;
	if (rime > 0.005) {
		drift = texture(noise, place.xz * vec2(0.19, 0.27) + 0.4).r;
		float lee = dot(normalize(n.xz + vec2(1e-4)), vec2(0.86, 0.5)) * (1.0 - n.y);         // the wind comes from the sea
		deep = rime * 1.25 + 0.08 + (drift - 0.5) * 0.80 + (n1 - 0.5) * 0.85 + (n0 - 0.5) * 0.80 + clamp(hollow * 0.55, -0.30, 0.45) + lee * 0.9 - smoothstep(0.90, 0.66, n.y) * 0.75;
		lies = smoothstep(0.56, 0.70, n.y) * smoothstep(0.0, 0.25, rime);
	}
	bool under = deep > 0.70 + n2 * 0.36 && lies > 0.999;   // nothing of the earth is seen: it needn't be painted
	vec3 c = vec3(0.1);
	vec3 f;
	if (under) {
		f = vec3(textureGrad(forms, vec3(uv / METRES[a], float(a)), dx / METRES[a], dy / METRES[a]).rgb);
	} else {
		take(a, uv, dx, dy, mix_, c, f);
	}
	float k = smoothstep(0.0, 0.62, w[a] - w[b]);
	float drinks = DRINKS[a];
	if (k < 0.98 && !under) {
		vec3 c2;
		vec3 f2;
		take(b, uv, dx, dy, mix_, c2, f2);
		float t = 0.5 + 0.5 * k + ((f.b - f2.b) * 0.5 + (n2 - 0.5) * 0.7) * (1.0 - k) * smoothstep(0.0, 0.15, k);
		t = clamp(t, 0.0, 1.0);
		c = mix(c2, c, t);
		f = mix(f2, f, t);
		drinks = mix(DRINKS[b], drinks, t);
	}
	// right before the eye: small stones pressed into the earth, and its grain
	float shine = 1.0;
	if (close > 0.0 && !under) {
		mat2 turn = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
		vec3 g = textureGrad(forms, vec3(turn * uv * 1.55 + 0.21, a == 5 ? 5.0 : 2.0), turn * dx * 1.55, turn * dy * 1.55).rgb;
		float many = (a == 5 || a == 3 || a == 4 || !flat_ ? 0.0 : 1.0) * smoothstep(0.30, 0.62, n2 * 0.5 + n1 * 0.5);
		c *= mix(1.0, 0.62 + 0.80 * g.b, close * 0.75);
		f.rg = mix(f.rg, clamp(f.rg * 0.6 + g.rg * 0.7 - 0.15, 0.0, 1.0), close * 0.7);
		// each stone is reckoned, not read from a picture: one in a square of 13 cm, of its own size, turn and colour, more of them in some places
		vec2 q = turn * uv * 7.7;
		vec2 id = floor(q);
		vec4 dice = fract(sin(vec4(dot(id, vec2(12.99, 78.23)), dot(id, vec2(39.35, 11.14)), dot(id, vec2(73.16, 52.24)), dot(id, vec2(27.17, 61.71)))) * vec4(437.58, 358.54, 273.19, 419.77));
		float stone = 0.0;
		if (dice.x < many * many * 0.7) {
			vec2 d = q - id - 0.5 - (dice.yz - 0.5) * 0.44;
			float size = mix(0.07, 0.30, dice.w * dice.w * dice.w * dice.w);
			vec2 along = vec2(cos(dice.y * 6.28), sin(dice.y * 6.28));
			vec2 o = vec2(dot(d, along), dot(d, vec2(-along.y, along.x)) * 1.4) / size;
			float out_ = length(o) + 0.11 * sin(atan(o.y, o.x) * 3.0 + dice.z * 9.0) + (g.b - 0.5) * 0.25;
			stone = smoothstep(1.0, 0.84, out_) * close;
			c *= 1.0 - 0.5 * smoothstep(1.45, 0.95, out_) * close;                    // it lies in the earth, not on it
			c = mix(c, mix(vec3(0.10, 0.085, 0.07), vec3(0.25, 0.155, 0.105), dice.z) * (0.5 + 0.8 * g.b), stone);
			vec2 tip = (along * o.x + vec2(-along.y, along.x) * o.y) * turn;
			f.rg = mix(f.rg, clamp(vec2(0.5) + tip * vec2(0.38, -0.38) * smoothstep(0.1, 1.0, out_) + (g.rg - 0.5) * 0.5, 0.0, 1.0), stone);
			f.b = max(f.b, stone * 0.95);
			drinks = mix(drinks, 0.25, stone);
			shine = 1.0 - 0.7 * stone;
		}
	}
	c *= 0.78 + 0.44 * n0;
	c *= mix(vec3(1.0), vec3(1.06, 1.0, 0.90), smoothstep(0.4, 0.7, n1));
	// rock lies in bands, harder and softer ones, with cracks between them
	float rock = a == 5 ? k : 0.0;
	float bed = place.y + place.x * 0.06 - place.z * 0.045 + (n1 - 0.5) * 1.6;
	float band = rock > 0.01 ? textureLod(noise, vec2(bed * 0.11, 0.21), 0.0).r : 0.5;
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
	float low = 1.0 - f.b * 0.3 - n2 * 0.55 - n1 * 0.45 + clamp(hollow * 0.5, -0.15, 0.2);
	float stand = up * smoothstep(0.93, 1.0, n.y) * smoothstep(0.02, 0.14, low - (0.52 - 0.32 * wet)) * step(0.45, wet) * (1.0 - rock) * smoothstep(60.0, 25.0, away);
	vec3 soaked = c * mix(vec3(1.0), c / (max(max(c.r, c.g), c.b) + 0.05), 0.2 * drinks) * (1.0 - 0.5 * drinks);
	ALBEDO = mix(c, soaked, damp) * (1.0 - 0.45 * stand);
	ROUGHNESS = mix(mix(clamp(f.b, 0.55, 1.0), 0.46, damp * 0.7 * shine), 0.05, stand);
	SPECULAR = mix(0.4, 0.5, stand);
	// the snow's edge follows the ground itself: it fills what lies low first, and stones, clods and tips of grass stand out of it
	float snow = 0.0;
	if (rime > 0.005) {
		float fine = mix(0.5, clamp((f.b - LIES[a].x) * LIES[a].y, 0.0, 1.0), smoothstep(70.0, 20.0, away)) * 0.62 + n2 * 0.36;            // what stands up
		float soft = 0.05 + smoothstep(4.0, 60.0, away) * 0.16;
		snow = smoothstep(-soft, soft, deep - fine) * lies * (1.0 - stand);
		float thick = smoothstep(0.0, 0.55, deep - fine);
		vec3 white = vec3(0.60, 0.65, 0.70) * (0.84 + 0.20 * drift + 0.12 * n2) * mix(0.72, 1.0, thick);      // at its thin edge the earth shows through
		ALBEDO *= 1.0 - 0.38 * smoothstep(-0.20, 0.0, deep - fine) * lies;      // the earth along its edge is soaked and lies in its shade: so the snow has a thickness
		ALBEDO = mix(ALBEDO, white, snow * 0.96);
		ROUGHNESS = mix(ROUGHNESS, 0.82, snow);
		f.rg = mix(f.rg, mix(vec2(0.5), f.rg, mix(0.25, 0.5, smoothstep(9.0, 2.0, away))) + (vec2(n2, drift) - 0.5) * 0.10, snow * thick);
	}
	vec2 slope = (f.rg * 2.0 - 1.0) * (1.0 - stand) * (1.0 - smoothstep(25.0, 80.0, away) * 0.7) * vec2(1.0, -1.0);
	vec3 bent = flat_ ? vec3(slope.x, 0.0, slope.y) : s.x > s.z ? vec3(0.0, -slope.y, slope.x) : vec3(slope.x, -slope.y, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bent * mix(1.0, 1.45, smoothstep(12.0, 3.0, away))), 0.0)).xyz);
	AO = mix(1.0, 0.6, rock * crack);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
