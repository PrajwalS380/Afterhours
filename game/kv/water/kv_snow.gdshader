shader_type spatial;
// Falling snow (D-1838), near and far in one draw. As with the rain, VERTEX is the flake's own number, UV the corner, UV2 its
// layer plus how early it comes, and its size. Flakes sway, tumble, stay outside roofs, and hang still at 3:17.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "kv_rain.gdshaderinc"
uniform highp vec3 moved;                    // metres fallen and drifted
const vec4 BOX[2] = {vec4(7.0, 5.0, 7.0, 0.012), vec4(26.0, 12.0, 26.0, 0.034)};      // size, half a flake
varying vec4 light;

void vertex() {
	int layer = int(UV2.x);
	float number = UV2.x - float(layer);
	vec3 box = BOX[layer].xyz;
	highp vec3 eye = CAMERA_POSITION_WORLD;
	highp vec3 at = VERTEX * box + moved * (0.75 + 0.5 * UV2.y);
	float own = VERTEX.x * 40.0;
	at += vec3(sin(clock * 1.3 + own), 0.0, cos(clock * 1.7 + own * 1.7)) * 0.16 * (0.4 + UV2.y);
	highp vec3 rel = mod(at - eye, box) - box * 0.5;
	at = eye + rel;
	light = vec4(0.0);
	if (number > snow * share || at.y < sky_at(at.xz).r || under_stone(at)) {
		VERTEX = eye - vec3(0.0, 1000.0, 0.0);
	} else {
		float far = length(rel);
		float size = BOX[layer].w * (0.5 + 0.9 * UV2.y);
		float seen = max(size, dot_size(PROJECTION_MATRIX, far, VIEWPORT_SIZE.y) * 0.8);
		vec3 across = normalize(cross(rel, vec3(0.0, 1.0, 0.0)) + vec3(1e-5));
		vec3 over = normalize(cross(across, rel));
		float turn = own + clock * (0.8 + UV2.y);
		vec2 c = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * UV;
		vec3 r = abs(rel) / (box * 0.5);
		float rim = 1.0 - smoothstep(0.75, 1.0, max(r.x, max(r.y, r.z)));
		light.rgb = min(sky_light * 5.5 + light_on(at, eye) * 3.0, vec3(0.95));
		light.a = rim * smoothstep(0.35, 0.9, far) * through_fog(far) * min(size / seen * 1.3, 1.0);
		VERTEX = at + (across * c.x + over * c.y) * seen;
	}
}

void fragment() {
	float a = atan(UV.y, UV.x);
	float edge = 0.72 + 0.16 * sin(a * 3.0) + 0.08 * sin(a * 7.0 + 1.0);      // a clump, not a ball
	ALPHA = light.a * smoothstep(edge, edge * 0.35, length(UV));
	ALBEDO = light.rgb;
}
