shader_type spatial;
render_mode cull_disabled;
// The coat below the belt, the belt and the collar (KvCoat). A smooth surface over 13 strands of 6 points. Where the
// strands are nearer together than the cloth between them is wide, it folds.
#include "res://game/kv/people/kv_coat_look.gdshaderinc"
uniform vec3 points[78];
uniform float wide[6];
uniform float tall = 0.6;
uniform vec3 legs[6];                                    // hip, knee, ankle, left then right
uniform float thigh = 0.1;
uniform mat4 chest = mat4(1.0);
uniform vec3 neck = vec3(0.0, 1.5, 0.0);
varying float near;
varying float hollow;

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

// xyz: the place, w: how deep in a fold.
vec4 cloth_at(vec2 uv) {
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
	float deep = min(spare * 0.24 + 0.005, 0.034) * smoothstep(0.0, 0.45, uv.y) * smoothstep(0.0, 0.04, uv.x) * smoothstep(1.0, 0.96, uv.x);
	p += out_ * wave * deep;
	float turn = 3.14159 * 1.05 * (2.0 * uv.x - 1.0) + 3.14159;
	vec3 way = vec3(sin(turn), 0.0, cos(turn));
	float m = 0.0;
	for (int l = 0; l < 6; l += 3) {
		m = max(m, out_of(p, way, legs[l], legs[l + 1], thigh * 0.92, thigh * 0.76));
		m = max(m, out_of(p, way, legs[l + 1], legs[l + 2], thigh * 0.76, thigh * 0.62));
	}
	p += way * m * smoothstep(0.0, 0.12, uv.y);
	return vec4(p, 0.5 - 0.5 * wave * deep / 0.034);
}

vec3 collar_at(vec2 uv) {
	float a = mix(0.42, 5.863, uv.x);                                               // open at the front
	float up = 1.0 - uv.y;
	float r = mix(0.082, 0.098, up) + 0.016 * up * up;
	vec3 p = neck + vec3(sin(a) * r, -0.030 + 0.074 * up - 0.030 * cos(a), cos(a) * r * 1.02 - 0.012);
	return (chest * vec4(p, 1.0)).xyz;
}

vec3 belt_at(vec2 uv) {
	vec3 a = cloth_at(vec2(uv.x, 0.0)).xyz;
	float x = clamp(uv.x, 0.0, 1.0) * 12.0;
	int i = min(int(x), 11);
	vec3 along = normalize(points[(i + 1) * 6] - points[i * 6]);
	return a + cross(vec3(0.0, 1.0, 0.0), along) * 0.007 + vec3(0.0, mix(0.022, -0.022, uv.y), 0.0);
}

void vertex() {
	vec2 uv = VERTEX.xy;
	vec3 p, px, py;
	hollow = 0.0;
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
		vec4 q = cloth_at(uv);
		p = q.xyz;
		hollow = q.w;
		px = cloth_at(uv + vec2(s, 0.0)).xyz;
		py = cloth_at(uv + vec2(0.0, t)).xyz;
	}
	VERTEX = p;
	TANGENT = normalize((px - p) * sign(s));
	NORMAL = normalize(cross((py - p) * sign(t), (px - p) * sign(s)));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
	near = 1.0 - smoothstep(1.2, 4.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	vec2 m = vec2(UV.x * 1.25, UV.y * tall);
	float worn = coat_noise(m * 23.0) * 0.6 + coat_noise(m * 90.0) * 0.4;
	vec3 c = dye * mix(0.82, 1.22, worn);
	if (COLOR.r > 0.5) {
		c *= 0.62;
	} else if (COLOR.g < 0.5) {
		c *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.002, abs(tall - m.y - 0.022)));   // the hem's stitches
		c = mix(c, vec3(0.13, 0.11, 0.085), 0.35 * smoothstep(0.72, 1.0, UV.y + 0.25 * (worn - 0.5)));      // street mud
	}
	vec3 drops = coat_drops(m, wet, near);
	float shine = wet * (0.55 + 0.45 * coat_noise(m * vec2(40.0, 7.0)));
	ALBEDO = c * mix(1.0, 0.62, shine) * mix(1.0, 0.62, hollow);
	ROUGHNESS = mix(mix(0.80, 0.68, worn), 0.30, shine) * (1.0 - 0.6 * drops.z);
	SPECULAR = mix(0.30, 0.50, shine);
	NORMAL_MAP = vec3(clamp(vec2(0.5) + drops.xy * vec2(0.5, -0.5) + (coat_noise(m * 34.0) - 0.5) * 0.14, 0.0, 1.0), 1.0);
	NORMAL_MAP_DEPTH = 0.9;
	if (!FRONT_FACING) {
		ALBEDO *= 0.35;
		ROUGHNESS = 0.9;
	}
}
