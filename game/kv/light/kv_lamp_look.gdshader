shader_type spatial;
// Lamps, their arms and their wires, all in one draw. COLOR: what it's made of. UV2: which lamp, how much this part glows with it.
#include "kv_fog.gdshaderinc"
uniform float glow[22];
uniform vec4 hangs[22];                                                 // where it hangs from; w: how far it swings at 1 m
uniform vec3 swing = vec3(0.0);                                       // x, z of the wind now, and seconds
varying flat float shines;
varying highp vec3 place;
varying flat float inner;                                             // the inside of a shade sees no sky, and is black with soot once its bulb burst

void vertex() {
	float burns = glow[int(UV2.x + 0.5)];
	shines = UV2.y * max(burns, 0.0);
	inner = UV2.y > 0.4 && UV2.y < 0.5 ? (burns < 0.0 ? 0.18 : 0.5) : UV2.y > 0.7 && UV2.y < 0.8 && burns < 0.02 ? 0.3 : 1.0;   // … and red paper with no light in it is dull
	bool of_glass = COLOR.a > 0.4 && COLOR.a < 0.6;
	bool teeth = COLOR.a < 0.35;
	vec4 h = hangs[int(UV2.x + 0.5)];
	if (h.w > 0.0 && VERTEX.y < h.y && distance(VERTEX.xz, h.xz) < 0.75) {
		float d = h.y - VERTEX.y;
		vec2 a = swing.xy * h.w * (0.8 + 0.45 * sin(swing.z * 5.1 + h.x)) + vec2(sin(swing.z * 3.7 + h.x * 2.0), cos(swing.z * 4.3 + h.x)) * 0.35 * length(swing.xy) * h.w;
		float leans = 1.0 / sqrt(1.0 + dot(a, a));                     // the cord keeps its length
		VERTEX.xz += a * d * leans;
		VERTEX.y += d * (1.0 - leans);
	}
	if (burns < 0.0 ? of_glass : teeth) {                              // shot out: the glass is gone, its splinters are there
		VERTEX = vec3(0.0, -500.0, 0.0);
	}
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb * inner;
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	EMISSION = COLOR.rgb * shines * 2.4;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
