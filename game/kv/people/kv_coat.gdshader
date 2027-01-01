shader_type spatial;
render_mode cull_disabled;
// The coat below the belt, the belt and the collar (KvCoat). A smooth surface over 13 strands of 6 points. Where the
// strands are nearer together than the cloth between them is wide, it folds.
#include "res://game/kv/people/kv_coat_look.gdshaderinc"
#include "res://game/kv/things/clothes/kv_weave.gdshaderinc"
uniform float collar = 1.0;                              // how high, 0 = none (K-32)
uniform float belt = 1.0;                                // 1: a strap with a buckle all round, 2: a half belt with two buttons, only at the back
uniform float bare = 0.0;                                // an apron: this share of it, at the back, isn't there
uniform float from_neck = 0.42;                          // m from the neck to the belt, so patterns go on
uniform float most = 9.0;                                // m a leg or an arm can push the cloth
uniform int style = 0;
uniform bool trim = false;                               // the hem in the second colour
uniform vec3 points[78];
uniform float wide[6];
uniform float tall = 0.6;
uniform vec3 legs[6];                                    // hip, knee, ankle, left then right
uniform float thigh = 0.1;
uniform vec3 more[6];                                    // a cape is pushed by the arms above and by these legs
uniform float more_thick = 0.0;
uniform float boots = 0.0;                               // m thicker below the knee
uniform float folds = 0.0;                               // 1: long folds that are pressed into it, from the waist to the hem
uniform float split = 0.0;                               // 1: a slit at the back, from 25 cm below the belt
uniform float vent = 0.0;                                // how far it stands open
uniform mat4 chest = mat4(1.0);
uniform vec3 neck = vec3(0.0, 1.5, 0.0);
varying float near;
varying float hollow;
varying float half_;

vec4 curve(float t) {
	float t2 = t * t, t3 = t2 * t;
	return vec4(-t + 2.0 * t2 - t3, 2.0 - 5.0 * t2 + 3.0 * t3, t + 4.0 * t2 - 3.0 * t3, t3 - t2) * 0.5;
}

vec3 strand(int i, int j, vec4 w) {
	int k = i * 6;
	return points[k + max(j - 1, 0)] * w.x + points[k + j] * w.y + points[k + min(j + 1, 5)] * w.z + points[k + min(j + 2, 5)] * w.w;
}

// How far along `way` a point must go to be outside a leg (as in kv_cloth.gdshader).
float out_of(vec3 p, vec3 way, vec3 a, vec3 b, float ra, float rb) {
	vec3 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	vec3 d = p - (a + ab * t);
	float r = mix(ra, rb, t);
	float along = dot(d, way);
	float r2 = r * r - dot(d, d) + along * along;
	return r2 > 0.0 ? max(sqrt(r2) - along, 0.0) : 0.0;
}

// Seven folds round the skirt, each of its own width and depth: 1 on the ridge, 0 in the valley.
float fold_at(float x) {
	float q = x * 7.0 + 0.22 * sin(x * 17.0) + 0.5;
	float ridge = 0.5 - 0.5 * cos(6.2832 * q);
	return pow(ridge, 0.6);
}

// Where the half `h` of the cloth lies: below the slit's beginning both go apart when it opens.
vec2 slit(vec2 uv, float h) {
	float low = smoothstep(0.25 / tall, 1.0, uv.y);
	float mid = smoothstep(0.30, 0.5, h < 0.0 ? uv.x : 1.0 - uv.x);
	uv.x += h * split * mid * (vent * 0.055 * low - 0.020 * smoothstep(0.17 / tall, 0.34 / tall, uv.y));
	return uv;
}

// xyz: the place, w: how deep in a fold.
vec4 cloth_at(vec2 uv, float h) {
	float flat_x = uv.x;
	uv = slit(uv, h);
	float x = clamp(uv.x, 0.0, 1.0) * 12.0;
	float y = clamp(uv.y, 0.0, 1.0) * 5.0;
	int i = min(int(x), 11);
	int j = min(int(y), 4);
	float fx = x - float(i), fy = y - float(j);
	vec4 wy = curve(fy);
	vec3 a = strand(max(i - 1, 0), j, wy), b = strand(i, j, wy), c = strand(i + 1, j, wy), d = strand(min(i + 2, 12), j, wy);
	vec4 wx = curve(fx);
	vec3 p = a * wx.x + b * wx.y + c * wx.z + d * wx.w;
	float full = mix(wide[j], wide[min(j + 1, 5)], fy);
	vec3 along = c - b;
	float gap = length(along);
	float spare = sqrt(max(full * full - gap * gap, 0.0));                         // cloth that has no room
	vec3 out_ = normalize(cross(vec3(0.0, 1.0, 0.0), along / max(gap, 0.001)) + vec3(0.0, 0.0001, 0.0));
	float wave = sin(x * 6.2832 * 0.75 + sin(float(i) * 2.1 + uv.y * 1.3) * 0.7);
	float deep = min(spare * 0.24 + 0.003, 0.034) * mix(1.0, 0.45, folds) * smoothstep(0.0, 0.45, uv.y) * smoothstep(0.0, 0.04, uv.x) * smoothstep(1.0, 0.96, uv.x);
	p += out_ * wave * deep;
	float fold = fold_at(flat_x);
	float press = folds * 0.080 * pow(clamp(uv.y, 0.0, 1.0), 0.85) * smoothstep(0.0, 0.07, flat_x) * smoothstep(1.0, 0.93, flat_x) * (0.8 + 0.3 * sin(flat_x * 41.0));
	float turn = 3.14159 * 1.05 * (2.0 * uv.x - 1.0) + 3.14159;
	vec3 way = vec3(sin(turn), 0.0, cos(turn));
	float m = 0.0;
	for (int l = 0; l < 6; l += 3) {
		m = max(m, out_of(p, way, legs[l], legs[l + 1], thigh * 0.92, thigh * 0.76 + boots * 0.5));
		m = max(m, out_of(p, way, legs[l + 1], legs[l + 2], thigh * 0.76 + boots * 0.5, thigh * 0.74 + boots));
	}
	m = min(m, most);
	if (more_thick > 0.0) {
		for (int l = 0; l < 6; l += 3) {
			m = max(m, out_of(p, way, more[l], more[l + 1], more_thick, more_thick * 0.82));
			m = max(m, out_of(p, way, more[l + 1], more[l + 2], more_thick * 0.82, more_thick * 0.68));
		}
	}
	p += way * m * smoothstep(0.0, 0.12, uv.y);
	press *= 1.0 - 0.75 * smoothstep(0.0, 0.05, m);                               // a knee pulls them flat
	p += out_ * (fold - 0.35) * press;
	float under = (1.0 - smoothstep(0.0, 0.07, uv.y)) * step(0.5, abs(h));      // it goes on under the cloth above, so bending opens no gap
	p += vec3(0.0, 0.035, 0.0) * under - way * 0.008 * under;
	p -= out_ * 0.005 * max(h, 0.0) * split * smoothstep(0.40, 0.47, 1.0 - flat_x);      // this half lies below the other
	return vec4(p, max(0.5 - 0.5 * wave * deep / 0.034, 0.0) * (1.0 - folds) + folds * (1.0 - fold) * press / 0.080);
}

vec3 collar_at(vec2 uv) {
	float a = mix(0.42, 5.863, uv.x);                                               // open at the front
	float up = 1.0 - uv.y;
	float r = mix(0.082, 0.098, up) + 0.016 * up * up;
	vec3 p = neck + vec3(sin(a) * r, -0.030 + 0.074 * up * collar - 0.030 * cos(a), cos(a) * r * 1.02 - 0.012);
	return (chest * vec4(p, 1.0)).xyz;
}

const float HALF_FROM = 0.27;                            // where the half belt begins and ends, as a share of the way round
const float HALF_TO = 0.73;
const float HALF_HIGH = 0.058;                           // m

vec3 belt_at(vec2 uv) {
	if (belt > 1.5) {
		uv.x = mix(HALF_FROM, HALF_TO, uv.x);
	}
	vec3 a = cloth_at(vec2(uv.x, 0.0), 0.0).xyz;
	float x = clamp(uv.x, 0.0, 1.0) * 12.0;
	int i = min(int(x), 11);
	vec3 along = normalize(points[(i + 1) * 6] - points[i * 6]);
	return a + cross(vec3(0.0, 1.0, 0.0), along) * (belt > 1.5 ? -0.014 : -0.011 - 0.005 * (1.0 - smoothstep(0.085, 0.11, uv.x))) + vec3(0.0, (0.5 - uv.y) * (belt > 1.5 ? HALF_HIGH : 0.044), 0.0);
}

void vertex() {
	vec2 uv = VERTEX.xy;
	vec3 p, px, py;
	hollow = 0.0;
	half_ = VERTEX.z;
	float s = uv.x > 0.99 ? -0.01 : 0.01;
	float t = uv.y > 0.98 ? -0.02 : 0.02;
	if (COLOR.g > 0.5) {
		p = collar_at(uv);
		px = collar_at(uv + vec2(s, 0.0));
		py = collar_at(uv + vec2(0.0, t));
	} else if (COLOR.r > 0.5) {
		p = belt_at(uv);
		px = belt_at(uv + vec2(s, 0.0));
		py = belt_at(uv + vec2(0.0, t));
	} else {
		vec4 q = cloth_at(uv, half_);
		p = q.xyz;
		hollow = q.w;
		px = cloth_at(uv + vec2(s, 0.0), half_).xyz;
		py = cloth_at(uv + vec2(0.0, t), half_).xyz;
	}
	if (COLOR.g > 0.5 && collar <= 0.0 || COLOR.r > 0.5 && belt <= 0.0) {
		p = points[0];
		px = p + vec3(0.01, 0.0, 0.0);
		py = p + vec3(0.0, 0.01, 0.0);
	}
	VERTEX = p;
	TANGENT = normalize((px - p) * sign(s));
	NORMAL = normalize(cross((py - p) * sign(t), (px - p) * sign(s)));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
	near = 1.0 - smoothstep(1.2, 4.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	if (bare > 0.0 && COLOR.g < 0.5 && COLOR.r < 0.5 && abs(UV.x - 0.5) < bare * 0.5) {
		discard;
	}
	vec2 m = vec2(UV.x * 1.25, UV.y * tall);
	float worn = coat_noise(m * 23.0) * 0.6 + coat_noise(m * 90.0) * 0.4;
	Weave w = weave_at(m + vec2(0.0, COLOR.g > 0.5 ? 0.0 : from_neck), near, dye);
	vec3 c = w.colour;
	float hem = tall - m.y;
	float edge = min(min(UV.x, 1.0 - UV.x), split > 0.5 && m.y > 0.25 ? abs(UV.x - 0.5) : 9.0) * 1.25;      // m from an open edge
	vec2 lift = vec2(0.0);                                                      // of the half belt: its round edges and its buttons
	float gleam = 0.0;
	if (COLOR.r > 0.5 && belt > 1.5) {
		vec2 b = vec2((abs(UV.x - 0.5) - 0.5) * 1.25 * (HALF_TO - HALF_FROM), (UV.y - 0.5) * HALF_HIGH);      // m: from its end inwards, from its middle
		float side = sign(UV.x - 0.5);
		vec2 q = vec2(max(b.x + 0.022, 0.0), max(abs(b.y) - HALF_HIGH * 0.5 + 0.022, 0.0));
		float in_ = 0.022 - length(q);                                          // m from its edge, the ends are round
		if (in_ < 0.0) {
			discard;
		}
		c = dye * (0.95 + 0.35 * worn) + vec3(0.004);                           // no embroidery on it
		w.rise *= 0.0;
		float round_ = 1.0 - smoothstep(0.0, 0.006, in_);
		lift = round_ * normalize(vec2(side * (q.x + 0.0001), sign(b.y) * q.y)) * 0.8;
		c *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.0014, abs(in_ - 0.007))) * step(0.35, fract(b.x * 140.0));      // stitches
		vec2 k = b + vec2(0.034, 0.0);
		float far = length(k);
		float knob = 1.0 - smoothstep(0.0125, 0.0135, far);
		c *= 1.0 - 0.55 * (1.0 - knob) * (1.0 - smoothstep(0.013, 0.019, length(k - vec2(0.0, 0.002))));           // its shade
		c = mix(c, second * (0.85 + 0.5 * smoothstep(0.0095, 0.012, far)), knob);
		c *= 1.0 - 0.75 * knob * (1.0 - smoothstep(0.0012, 0.0020, length(abs(k) - vec2(0.0028))));               // four holes
		lift = mix(lift, vec2(side * k.x, k.y) / 0.0125 * (smoothstep(0.011, 0.0125, far) - 0.7 * smoothstep(0.007, 0.009, far) * (1.0 - smoothstep(0.010, 0.011, far))), knob);
		gleam = knob;
	} else if (COLOR.r > 0.5) {                                                  // a strap of leather all round: a buckle before, holes beside it
		vec2 b = vec2(UV.x * 1.25, (UV.y - 0.5) * 0.044);
		float side = 0.022 - abs(b.y);
		c = mix(vec3(0.042, 0.022, 0.012), vec3(0.105, 0.058, 0.030), 0.25 * worn + 0.75 * (1.0 - smoothstep(0.0, 0.0022, side)));
		w.rise *= 0.0;
		c *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.0009, abs(side - 0.0045))) * step(0.3, fract(b.x * 160.0)) * near;
		lift.y = sign(b.y) * (1.0 - smoothstep(0.0, 0.004, side)) * 0.7;
		float hole = length(vec2(mod(b.x, 0.026) - 0.013, b.y)) + 9.0 * (1.0 - step(0.130, b.x) * step(b.x, 0.26));
		c *= 1.0 - 0.85 * (1.0 - smoothstep(0.0020, 0.0030, hole));
		vec2 k = abs(b - vec2(0.085, 0.0)) - vec2(0.019, 0.0175);               // the buckle: a frame with round corners and its pin
		float frame = length(max(k, vec2(0.0))) + min(max(k.x, k.y), 0.0) - 0.002;
		float metal = 1.0 - smoothstep(0.0020, 0.0028, abs(frame));
		metal = max(metal, (1.0 - smoothstep(0.0013, 0.0020, abs(b.y))) * step(0.066, b.x) * step(b.x, 0.106));
		c *= 1.0 - 0.5 * (1.0 - metal) * (1.0 - smoothstep(0.0024, 0.0060, abs(frame)));
		c = mix(c, vec3(0.36, 0.29, 0.17) * (0.7 + 0.5 * worn), metal);
		lift = mix(lift, vec2(0.0, sign(frame) * 0.6), metal);
		gleam = metal;
	} else if (COLOR.g < 0.5) {
		float worn_edge = max(1.0 - smoothstep(0.0, 0.004, edge), 1.0 - smoothstep(0.0, 0.004, hem));
		c = c * (1.0 + 0.9 * worn_edge) + vec3(0.02) * worn_edge;              // pressed edges are rubbed pale and catch light
		c *= 1.0 - 0.5 * (1.0 - smoothstep(0.0, 0.0018, abs(edge - 0.016))) * near;
		c *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.002, abs(hem - 0.022)));   // the hem's stitches
		c = trim ? mix(c, second * mix(0.8, 1.15, worn), step(hem, 0.035)) : c;
		if (tall > 0.4) {
			c = mix(c, vec3(0.13, 0.11, 0.085), 0.35 * smoothstep(0.72, 1.0, UV.y + 0.25 * (worn - 0.5)));      // street mud
		}
	}
	vec3 drops = coat_drops(m, wet * (1.0 - w.drinks), near);
	float shine = wet * (0.55 + 0.45 * coat_noise(m * vec2(40.0, 7.0)));
	if (pale > 0.0) {
		c = paled(c, worn * 0.6 + coat_noise(m * 260.0) * 0.4, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	}
	ALBEDO = c * mix(1.0, mix(0.62, 0.38, w.drinks), mix(shine, wet, w.drinks)) * mix(1.0, 0.45, hollow);
	ROUGHNESS = mix(w.rough, mix(0.30, 0.66, w.drinks), shine) * (1.0 - 0.6 * drops.z);
	ROUGHNESS = mix(ROUGHNESS, 0.32, gleam);
	SPECULAR = mix(mix(0.30, 0.50, shine), 0.8, gleam);
	NORMAL_MAP = vec3(clamp(vec2(0.5) + drops.xy * vec2(0.5, -0.5) + w.rise * 0.5 * (1.0 - gleam) + lift * vec2(0.5, -0.5), 0.0, 1.0), 1.0);
	NORMAL_MAP_DEPTH = 0.9;
	if (!FRONT_FACING) {
		ALBEDO *= 0.35;
		ROUGHNESS = 0.9;
	}
}
