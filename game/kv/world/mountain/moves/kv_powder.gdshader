shader_type spatial;
// Powder in the air (K-44): each puff is a round cloud that always looks at the eye, thick inside, torn at its edge, lit from above.
// COLOR.a: how thick now. INSTANCE_CUSTOM.x: its own luck, y: how much it has turned.
render_mode cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, unshaded;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 lit : source_color = vec3(0.72, 0.79, 0.90);              // its upper side: the light of the sky
uniform vec3 dark : source_color = vec3(0.36, 0.44, 0.58);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float softly = 1.6;                                             // m over which it fades into what stands in it
varying highp vec3 place;
varying vec2 own;
varying float big;

void vertex() {
	own = INSTANCE_CUSTOM.xy;
	big = length(MODEL_MATRIX[0].xyz);
	highp vec3 middle = MODEL_MATRIX[3].xyz;
	place = middle + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * big;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(place, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float c = cos(own.y);
	float s = sin(own.y);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p;
	float n = texture(grain_tex, q * 0.10 + own.x * 5.0).b * 0.6 + texture(grain_tex, q * 0.27 + own.x * 9.0).b * 0.4;
	float thick = smoothstep(1.0, 0.25, r + (n - 0.5) * 1.5);
	float up = clamp(-p.y * 0.5 + 0.5 + (n - 0.5) * 1.6, 0.0, 1.0);
	ALBEDO = mix(dark, lit, up);
	float d = texture(depth_tex, SCREEN_UV).x;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float behind = -v.z / v.w;
	float here = -(VIEW_MATRIX * vec4(place, 1.0)).z;
	ALPHA = thick * COLOR.a * clamp((behind - here) / softly, 0.0, 1.0) * smoothstep(0.2, 1.6, here);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
