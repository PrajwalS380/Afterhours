shader_type spatial;
// What stands along the walls and hangs under the ceilings of LAST CALL's halls (D-3012), lit by the same tubes as the walls.
//   COLOR, UV, UV2 = as in part_finish (colour; clear coat and grain; metallic and roughness); grain 60 = it shines itself
//   CUSTOM0 = the building's north-west corner (x, z), the floor's height, the floor's number + 2 × its style
//   CUSTOM1 = metres per lamp (x, z), lamps (x, z)
#include "hall_light.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float power = 1.0;

varying vec3 wpos;
varying vec3 wn;
varying vec4 room;
varying vec4 grid;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = mat3(MODEL_MATRIX) * NORMAL;
	room = CUSTOM0;
	grid = CUSTOM1;
}

void fragment() {
	float style = floor(room.w * 0.5 + 0.001);
	float seed = floor((room.w - style * 2.0) * 64.0 + 0.5) / 64.0;
	vec3 n = normalize(wn);
	float grime = texture(grain_tex, wpos.xy * 0.4 + wpos.zz * 0.31).x;
	ALBEDO = COLOR.rgb * 0.8 * mix(0.7, 1.05, smoothstep(0.3, 0.6, grime));
	METALLIC = UV2.x * 0.6;                                // there is no room to mirror: leave them some colour of their own
	ROUGHNESS = UV2.y;
	SPECULAR = 0.4;
	if (UV.y > 50.0) {
		ALBEDO = COLOR.rgb * 0.4;
		EMISSION = COLOR.rgb * 1.7 * power;
	} else {
		vec2 c = (wpos.xz - room.xy) / grid.xy;
		EMISSION = ALBEDO * 0.8 * hall_light(c, wpos.y - room.z, floor(grid.zw + 0.5), grid.xy, n, style, seed) * power;
	}
}
