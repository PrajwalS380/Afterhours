shader_type spatial;
// Rain streaks (realism pass, D-1230): one falling drop smeared by the camera's shutter. Soft across its width,
// brightest at the leading (lower) end and fading up its tail; nothing right at the lens (a drop there is a blur,
// not a giant bar) and fading into the distance. Unshaded and cheap: one draw call for all the rain.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://game/art/shaders/rain_cover.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.72, 0.8, 0.95, 0.34);
varying float cam_d;
varying float open_sky;

void vertex() {
	// Lie along the way the drop falls (its own y axis: upright, or the slant of the wind when the particles are aligned
	// to their speed) and turn round that line to face the camera.
	vec3 up = normalize(MODEL_MATRIX[1].xyz + vec3(0.0, 1e-4, 0.0));
	up *= up.y < 0.0 ? -1.0 : 1.0;
	vec3 right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz) + vec3(1e-4, 0.0, 0.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(up, 0.0), vec4(cross(right, up), 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	cam_d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	open_sky = 1.0 - rain_covered(MODEL_MATRIX[3].xyz);   // no rain under roofs (D-1237)
}

void fragment() {
	float along = UV.y;                                   // 0 = top of the streak (its tail), 1 = the drop
	float body = smoothstep(0.0, 0.7, along) * (1.0 - smoothstep(0.9, 1.0, along));
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	across = across * across * (3.0 - 2.0 * across);
	float near = smoothstep(0.9, 3.0, cam_d);
	float far = 1.0 - smoothstep(16.0, 24.0, cam_d);
	ALBEDO = tint.rgb;
	ALPHA = tint.a * body * across * near * far * open_sky;
}
