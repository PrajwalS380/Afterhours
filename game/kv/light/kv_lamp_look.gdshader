shader_type spatial;
// Lamps, their arms and their wires, all in one draw. COLOR: what it's made of. UV2: which lamp, how much this part glows with it.
#include "kv_fog.gdshaderinc"
uniform float glow[22];
varying flat float shines;
varying highp vec3 place;

void vertex() {
	shines = UV2.y * glow[int(UV2.x + 0.5)];
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.42;
	SPECULAR = 0.5;
	EMISSION = COLOR.rgb * shines * 2.4;
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
