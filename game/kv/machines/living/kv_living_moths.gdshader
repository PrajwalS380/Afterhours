shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Atlas Moth's Soul (K-52): a moth as wide as the lane, made of nothing but light, beats its wings over it. A flat square that this folds. No lamp.
uniform vec3 light_c : source_color = vec3(1.0, 0.85, 0.54);
uniform vec3 storm_c : source_color = vec3(0.79, 0.50, 0.54);
uniform vec3 paint_c : source_color = vec3(1.0, 0.61, 0.16);
uniform vec3 enamel_c : source_color = vec3(0.66, 0.28, 0.11);
uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
instance uniform vec4 life : instance_index(0) = vec4(0.0);      // s, how much it is there, how far it has flown in m, which way (1, -1)

#include "res://game/kv/light/kv_fog.gdshaderinc"
#include "res://game/kv/machines/living/kv_moth.gdshaderinc"

varying highp vec3 place;
varying vec2 q;

void vertex() {
	q = VERTEX.zx;                                              // across, forwards
	float beat = sin(life.x * 7.0);
	float f = 0.28 + 0.62 * beat - 0.25 * abs(q.x) * cos(life.x * 7.0);      // tips come after
	vec3 v = vec3(q.y * 1.35, abs(q.x) * sin(f) * 1.55, q.x * cos(f) * 1.55);
	float lean = 0.42;                                          // nose up a little: one sees its back from the ground
	v.xy = vec2(v.x * cos(lean) - v.y * sin(lean), v.x * sin(lean) + v.y * cos(lean));
	v.y += -0.16 * beat + 0.12 * sin(life.x * 1.9);
	v.x += life.z;
	VERTEX = vec3(v.x * life.w, v.y, v.z);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 w = moth_wings(q);
	float n = texture(grain_tex, q * 2.3).b;
	float in_ = smoothstep(1.0, 0.985, w.x);
	float k = w.x + 0.012 * sin(q.x * 60.0 + q.y * 25.0);
	vec3 c = mix(enamel_c * 0.10, enamel_c * 0.32, smoothstep(0.15, 0.7, k)) * (0.6 + 0.8 * n);
	c += light_c * 0.55 * smoothstep(0.014, 0.004, abs(k - 0.40));
	c += light_c * 0.75 * smoothstep(0.014, 0.004, abs(k - 0.76));
	c += storm_c * 0.30 * smoothstep(0.78, 0.80, k) * smoothstep(0.90, 0.86, k);
	c += paint_c * (0.55 * smoothstep(0.93, 0.97, k) + 1.5 * w.z * (0.7 + 0.3 * n));
	float a = atan(q.y, abs(q.x));
	c += paint_c * 0.22 * smoothstep(0.90, 0.99, cos(a * 15.0)) * smoothstep(0.08, 0.2, w.x);      // veins
	c *= in_;
	float body = smoothstep(1.0, 0.55, length(vec2(q.x / 0.055, (q.y + 0.10) / 0.42)));
	c += light_c * body * (0.7 + 0.3 * sin(q.y * 80.0));
	vec2 e = vec2(abs(q.x), q.y - 0.30);                        // feelers
	c += light_c * smoothstep(0.016, 0.004, abs(e.x - 0.02 - e.y * 0.75)) * step(0.0, e.y) * step(e.y, 0.20) * 0.8;
	ALBEDO = c * life.y * (1.0 - fog_on(place, CAMERA_POSITION_WORLD).a);
	ALPHA = 1.0;
}
