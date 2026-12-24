shader_type spatial;
// Lamps, their arms and their wires, all in one draw. COLOR: what it's made of. UV2: which lamp, how much this part glows with it.
#include "kv_fog.gdshaderinc"
uniform float glow[22];
uniform vec4 hangs[22];                                                 // where it hangs from; w: how far it swings at 1 m
uniform vec3 swing = vec3(0.0);                                       // x, z of the wind now, and seconds
varying flat float shines;
varying highp vec3 place;

void vertex() {
	shines = UV2.y * glow[int(UV2.x + 0.5)];
	vec4 h = hangs[int(UV2.x + 0.5)];
	if (h.w > 0.0 && VERTEX.y < h.y && distance(VERTEX.xz, h.xz) < 0.75) {
		float d = h.y - VERTEX.y;
		vec2 a = swing.xy * h.w * (0.8 + 0.45 * sin(swing.z * 5.1 + h.x)) + vec2(sin(swing.z * 3.7 + h.x * 2.0), cos(swing.z * 4.3 + h.x)) * 0.35 * length(swing.xy) * h.w;
		VERTEX.xz += a * d;
		VERTEX.y += d * (1.0 - 1.0 / sqrt(1.0 + dot(a, a)));
	}
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	EMISSION = COLOR.rgb * shines * 2.4;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
