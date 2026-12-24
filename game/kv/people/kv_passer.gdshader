shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Strangers from 8 m on, and what they carry (K-26): one mesh without a shape, drawn once for everybody. Which corner stands
// where comes from pictures: `order` and `corners` (the figure), `poses` (20 turned bones for each of 20 poses).
// The engine gives a mesh only 8 lamps, and this one lies over the whole lane: so every corner adds up all lamps itself.
uniform highp sampler2D poses : filter_linear, repeat_disable;
uniform highp sampler2D corners : filter_nearest, repeat_disable;
uniform sampler2D looks : filter_nearest, repeat_disable;
uniform sampler2D order : filter_nearest, repeat_disable;
uniform ivec3 kinds[40];                                     // first number in `order`, how many, first corner
uniform int people = 15;                                      // kinds below this have bones
uniform int rows = 20;
uniform vec4 lamp_at[24];                                    // place, reach
uniform vec3 lamp_light[24];
uniform int lamps = 0;
uniform vec3 around = vec3(0.05, 0.08, 0.12);                 // light from the clouds
uniform vec3 moon_way = vec3(0.0, 1.0, 0.0);
uniform vec3 moon = vec3(0.0);
uniform float wet = 0.8;

#include "res://game/kv/light/kv_fog.gdshaderinc"

varying vec3 place;
varying vec3 lit;
varying vec3 paint;
varying flat float shown;
varying vec3 shine;

mat4 pose(float bone, float line) {
	float w = float(textureSize(poses, 0).x);
	float h = float(textureSize(poses, 0).y);
	float y = (line + 0.5) / h;
	vec4 a = textureLod(poses, vec2((bone * 3.0 + 0.5) / w, y), 0.0);
	vec4 b = textureLod(poses, vec2((bone * 3.0 + 1.5) / w, y), 0.0);
	vec4 c = textureLod(poses, vec2((bone * 3.0 + 2.5) / w, y), 0.0);
	return transpose(mat4(a, b, c, vec4(0.0, 0.0, 0.0, 1.0)));
}

void vertex() {
	int kind = int(INSTANCE_CUSTOM.x + 0.5);
	ivec3 k = kinds[kind];
	shown = COLOR.r;
	if (VERTEX_ID >= k.y || shown <= 0.0) {
		VERTEX = vec3(0.0);
		NORMAL = vec3(0.0, 1.0, 0.0);
		place = vec3(0.0);
		lit = vec3(0.0);
		paint = vec3(0.0);
		shine = vec3(0.0);
	} else {
		int i = k.x + VERTEX_ID;
		vec2 n = texelFetch(order, ivec2(i % 1024, i / 1024), 0).rg * 255.0;
		int c = k.z + int(n.x + 0.5) + 256 * int(n.y + 0.5);
		ivec2 q = ivec2(c % 1024, c / 1024);
		vec4 at = texelFetch(corners, q, 0);
		vec4 look = texelFetch(looks, q, 0);
		vec3 up = texelFetch(looks, q + ivec2(0, textureSize(corners, 0).y), 0).xyz * 2.0 - 1.0;
		vec3 p = at.xyz;
		if (kind < people) {
			int both = int(at.w + 0.5);
			float b0 = float(both % 32);
			float b1 = float(both / 32);
			float base = float(kind * rows);
			mat4 m = pose(b0, base + INSTANCE_CUSTOM.y) * look.a + pose(b1, base + INSTANCE_CUSTOM.y) * (1.0 - look.a);
			if (INSTANCE_CUSTOM.w > 0.0) {
				mat4 o = pose(b0, base + INSTANCE_CUSTOM.z) * look.a + pose(b1, base + INSTANCE_CUSTOM.z) * (1.0 - look.a);
				m = m * (1.0 - INSTANCE_CUSTOM.w) + o * INSTANCE_CUSTOM.w;
			}
			p = (m * vec4(p, 1.0)).xyz;
			up = mat3(m) * up;
		}
		VERTEX = p;
		place = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
		vec3 out_ = normalize(mat3(MODEL_MATRIX) * up);
		NORMAL = up;
		vec3 eye = normalize(CAMERA_POSITION_WORLD - place);
		lit = around * (0.75 + 0.25 * out_.y);
		float side = dot(out_, moon_way);
		lit += moon * max(side, 0.0);
		shine = vec3(0.0);
		for (int l = 0; l < lamps; l++) {
			vec3 way = lamp_at[l].xyz - place;
			float d = length(way);
			float f = d / lamp_at[l].w;
			if (f < 1.0) {
				way /= d;
				f *= f;
				float much = pow(1.0 - f * f, 2.0) / max(d, 0.8);
				lit += lamp_light[l] * much * (0.85 * max(dot(out_, way), 0.0) + 0.06);
				float edge = pow(max(dot(out_, normalize(way + eye)), 0.0), 18.0);
				shine += lamp_light[l] * much * edge * step(0.0, dot(out_, way));
			}
		}
		paint = look.rgb * look.rgb;
	}
}

float dice(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	if (shown < 0.999 && dice(floor(FRAGCOORD.xy)) >= shown) {
		discard;
	}
	ALBEDO = paint * mix(1.0, 0.62, wet) * lit + shine * 0.10 * wet;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
