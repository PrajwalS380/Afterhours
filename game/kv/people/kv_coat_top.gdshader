shader_type spatial;
render_mode cull_disabled;
// The coat above the belt: the person's shirt once more, a little outside itself. Drawn over the shirt (material_overlay).
// Vertex colour as in kv_cloth: red = shirt, blue = the kurta's skirt (the coat's own cloth hangs there).
#include "res://game/kv/people/kv_coat_look.gdshaderinc"
#include "res://game/kv/people/kv_coat_meets.gdshaderinc"
uniform mat4 chest_back = mat4(1.0);                     // from the body's space to the resting chest
uniform vec3 neck = vec3(0.0, 1.5, 0.0);
varying vec3 rest;
varying float near;

void vertex() {
	rest = (chest_back * vec4(VERTEX, 1.0)).xyz;
	float body = 1.0 - smoothstep(0.16, 0.24, abs(rest.x));
	VERTEX += NORMAL * meets(rest - neck, abs(rest.x) < 0.24, mix(0.013, 0.018, body));
	near = 1.0 - smoothstep(1.2, 4.0, length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz));
}

void fragment() {
	if (COLOR.r < 0.5 || COLOR.b > 0.05) {
		discard;
	}
	vec2 m = vec2(atan(rest.x, rest.z) * 0.15, -rest.y);
	float worn = coat_noise(m * 23.0) * 0.6 + coat_noise(m * 90.0) * 0.4;
	vec3 c = dye * mix(0.82, 1.22, worn);
	float front = step(0.0, rest.z) * step(abs(rest.x), 0.17);
	float down = neck.y - rest.y;
	float edge = 0.028 + 0.075 * (1.0 - smoothstep(0.02, 0.17, down));      // the front lies over, open wider at the neck
	float seam = front * (1.0 - smoothstep(0.0, 0.0035, abs(rest.x - edge)));
	float yoke = 1.0 - smoothstep(0.0, 0.003, abs(down - 0.13 - 0.02 * cos(rest.x * 14.0)));
	c *= 1.0 - 0.65 * seam - 0.35 * yoke;
	vec2 b = vec2(rest.x + 0.012, mod(down - 0.20, 0.115) - 0.057);
	float button = front * step(0.18, down) * (1.0 - smoothstep(0.0095, 0.011, length(b)));
	c = mix(c, vec3(0.030, 0.022, 0.018), button);
	vec3 drops = coat_drops(m, wet, near);
	float shine = wet * (0.55 + 0.45 * coat_noise(m * vec2(40.0, 7.0)));
	if (pale > 0.0) {
		c = paled(c, worn * 0.6 + coat_noise(m * 260.0) * 0.4, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
	}
	ALBEDO = c * mix(1.0, 0.62, shine);
	ROUGHNESS = mix(mix(0.80, 0.68, worn), 0.30, shine) * (1.0 - 0.6 * drops.z);
	SPECULAR = mix(0.30, 0.50, max(shine, button));
	NORMAL_MAP = vec3(clamp(vec2(0.5) + drops.xy * vec2(0.5, -0.5) + (coat_noise(m * 34.0) - 0.5) * 0.14, 0.0, 1.0), 1.0);
	NORMAL_MAP_DEPTH = 0.9;
	if (!FRONT_FACING) {
		ALBEDO *= 0.35;
		ROUGHNESS = 0.9;
	}
}
