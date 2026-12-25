shader_type spatial;
// Lumps that come down a mountain (K-44): broken snow, or stones. Their colour goes with where on the lump one looks.
render_mode cull_back;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform sampler2D grain_tex : filter_linear_mipmap, repeat_enable;
uniform float stone : hint_range(0.0, 1.0) = 0.0;
varying highp vec3 place;
varying vec3 on;
varying vec3 way;
varying float own;

void vertex() {
	own = fract(float(INSTANCE_ID) * 0.6180339);
	on = VERTEX * length(MODEL_MATRIX[0].xyz);
	way = NORMAL;
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 a = abs(way);
	vec2 at = a.y > max(a.x, a.z) ? on.xz : a.x > a.z ? on.zy : on.xy;
	vec3 g = texture(grain_tex, at * 0.30 + own).rgb;
	vec3 f = texture(grain_tex, at * 1.3 + own * 3.0).rgb;
	vec3 snow = mix(vec3(0.68, 0.74, 0.81), vec3(0.80, 0.84, 0.88), g.b * 0.6 + f.b * 0.4);
	vec3 rock = mix(vec3(0.045, 0.045, 0.050), vec3(0.290, 0.262, 0.225), smoothstep(0.28, 0.72, g.b * 0.55 + f.b * 0.45 + own * 0.16 - 0.08));
	ALBEDO = mix(snow, rock, stone);
	ROUGHNESS = 0.88;
	SPECULAR = 0.3;
	vec3 face = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));               // broken, not worn: each face for itself
	face *= sign(dot(face, NORMAL));
	NORMAL = normalize(mix(NORMAL, face, 0.85) + (VIEW_MATRIX * vec4((g.r - 0.5) * 0.7, (f.g - 0.5) * 0.5, (g.g - 0.5) * 0.7, 0.0)).xyz);
	FOG = fog_on(place, CAMERA_POSITION_WORLD);
}
