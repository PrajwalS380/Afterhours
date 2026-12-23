shader_type spatial;
// What a lamp throws on walls and ground while it is no real light: worked out as the engine does it, on the plain wall.
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, fog_disabled;
#include "kv_fog.gdshaderinc"
uniform vec4 lamps[21];                                                // colour, strength. 0: it is a real light now, or it is out
uniform highp vec4 lamp_at[21];                                        // w: reach
uniform float gives_back = 0.10;                                       // of a wet wall and wet stone, on average
varying flat vec3 light;
varying flat highp vec4 lamp;
varying highp vec3 place;
varying flat vec3 out_;

void vertex() {
	int n = int(UV2.x + 0.5);
	light = lamps[n].rgb * lamps[n].a;
	lamp = lamp_at[n];
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_ = NORMAL;
	if (lamps[n].a < 0.004) {
		VERTEX = vec3(0.0, -500.0, 0.0);                               // nothing to draw
	}
}

void fragment() {
	vec3 way = lamp.xyz - place;
	float d = length(way);
	float q = d / lamp.w;
	float edge = max(1.0 - q * q * q * q, 0.0);
	ALBEDO = light * edge * edge / max(d, 0.1) * max(dot(way / d, out_), 0.0) * gives_back * exp(-fog_along(place, CAMERA_POSITION_WORLD));
}
