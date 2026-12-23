shader_type spatial;
// Lamps far away, one draw: street lamps, a tram, cars on the sea road, ships, red lights on towers, and their light on
// the water. VERTEX = the lamp, UV = corner, UV2 = its way (m east, m south),
// CUSTOM0 = (s for the way, kind, size, phase). Kind: 0 stands, 1 to and fro, 2 blinks, 3 sweeps, 4 a streak on water.
render_mode unshaded, blend_add, shadows_disabled, fog_disabled, depth_draw_never, cull_disabled;
#include "res://game/kv/light/kv_fog.gdshaderinc"

uniform float haze = 0.00042;
uniform float loom = 1.6;
uniform float flash = 0.0;
uniform float now = 0.0;
varying vec3 tint;
varying float streak;

void vertex() {
	vec3 at = VERTEX;
	float kind = CUSTOM0.y;
	float own = fract(at.x * 0.137 + at.z * 0.071);
	float s = 1.0;
	streak = step(3.5, kind);
	if (kind > 0.5 && kind < 1.5) {
		at.xz += UV2 * (1.0 - abs(1.0 - 2.0 * fract(now / CUSTOM0.x + CUSTOM0.w)));
	} else if (kind > 1.5 && kind < 2.5) {
		s = 0.25 + 0.75 * smoothstep(0.0, 0.35, sin(now * 1.9 + own * 6.0));
	} else if (kind > 2.5 && kind < 3.5) {
		s = 0.15 + 2.6 * pow(max(cos(now * 0.698), 0.0), 24.0);
	} else if (streak > 0.5) {
		s = 0.55 + 0.25 * sin(now * 2.3 + own * 40.0);
	}
	float far = length(at - CAMERA_POSITION_WORLD);
	at.y *= mix(1.0, loom, smoothstep(500.0, 2000.0, far) * (1.0 - streak));
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	float r = CUSTOM0.z * max(1.6, far * 0.0095);
	v.xy += (UV - 0.5) * r * mix(vec2(1.0), vec2(0.7, 3.6), streak);
	v.y -= streak * r * 1.7;
	VERTEX = v;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
	tint = COLOR.rgb * s * sqrt(exp(-far * haze)) * (1.0 - fog_far(normalize(at - CAMERA_POSITION_WORLD), far, CAMERA_POSITION_WORLD));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float lamp = pow(max(1.0 - r, 0.0), 3.0) * 0.55 + smoothstep(0.30, 0.08, r) * 2.0;
	float broken = 0.5 + 0.5 * sin(p.y * 17.0 + now * 3.0);
	float water = max(1.0 - abs(p.x), 0.0) * max(1.0 - abs(p.y), 0.0) * 0.75 * broken;
	ALBEDO = tint * mix(lamp, water, streak);
}
