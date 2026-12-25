#include "res://game/kv/light/kv_fog.gdshaderinc"
#define KV_OPEN_SHED
#include "res://game/kv/water/kv_wet.gdshaderinc"
#include "res://game/kv/water/kv_flood.gdshaderinc"
uniform sampler2D grain_tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying highp vec3 at;
varying float ground;

void vertex() {
	ground = UV2.x;
	VERTEX.y = level + wave_at(VERTEX.xz, level - ground).x + surge_at(VERTEX.xz, level - ground);
	VERTEX.y -= 0.04 * smoothstep(0.02, 0.006, level - ground);       // a film of millimetres is a wet floor, not a surface: where nobody can see through the water it would paint the whole floor
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float deep = max(at.y - ground, 0.0);
	vec3 w = wave_at(at.xz, deep);
	float far = distance(at, CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(6.0, 22.0, far);
	vec3 g = texture(grain_tex, at.xz * 0.35 - vec2(water_clock * 0.020, water_clock * 0.007)).rgb;
	vec3 g2 = texture(grain_tex, at.xz * vec2(0.9, 1.3) + vec2(water_clock * 0.031, -water_clock * 0.024)).rgb;
	vec2 slope = w.yz + ((g.rg - 0.5) * 0.10 + (g2.rg - 0.5) * 0.14 * near) * (0.35 + wind_waves);
	slope += rings_at(at.xz, 0.23, 1.9, 3.0) * near * smoothstep(0.0, 0.5, running);
	slope += rings_at(at.xz + 7.3, 0.14, 2.7, 8.0) * near * smoothstep(0.0, 0.5, running);
	for (int p = 0; p < 6; p++) {                                      // whoever wades sends rings out
		if (people[p].w < 0.5) {
			break;
		}
		vec2 to = at.xz - people[p].xy;
		float r = length(to);
		slope += to / max(r, 0.05) * sin(r * 21.0 - water_clock * 7.0) * exp(-r * 1.9) * 0.22 * smoothstep(0.10, 0.2, r);
	}
	float swell = surge_at(at.xz, deep);
	slope.x += (surge_at(at.xz + vec2(0.05, 0.0), deep) - swell) / 0.05;
	float white = smoothstep(0.45, 0.95, swell / 0.75 + (g.b - 0.5) * 2.2 + (g2.b - 0.5) * 2.0) * smoothstep(0.03, 0.2, swell) + 0.6 * smoothstep(0.62, 0.74, g2.b * 0.6 + g.b * 0.45) * smoothstep(6.0, 0.0, surge.x - at.x) * step(at.x, surge.x) * clamp(surge.y * 3.0, 0.0, 1.0);      // foam stays behind it for a moment
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - at);
	// mud hangs in it: light brown where feet stir the ground, nearly black over the harbour
	float cloud = texture(grain_tex, at.xz * 0.06 + vec2(water_clock * 0.002, 0.0)).b;
	vec3 mud = mix(vec3(0.074, 0.068, 0.055), vec3(0.036, 0.037, 0.032), smoothstep(0.1, 1.6, deep + (cloud - 0.5) * 0.7));
	// straw, leaves and dust gather where it ends, and lie in stripes where the wind pushes them
	float dirt = smoothstep(0.60, 0.72, g2.b * 0.55 + g.b * 0.55) * (0.25 + 0.75 * (1.0 - smoothstep(0.02, 0.16, deep))) * near;
	mud = mix(mud, vec3(0.20, 0.16, 0.10), dirt * 0.7);
	mud = mix(mud, vec3(0.50, 0.52, 0.50), min(white, 1.0) * 0.8);
	vec3 come = lit_flat(at) + sky_glow * 0.35;
	come = mix(come, vec3(dot(come, vec3(0.3, 0.6, 0.1))), 0.35);             // an eye gets used to the lamps; plain brown would glow orange
	ALBEDO = mud * come + mirrored(at, to_eye, up, 0.20, 1.0) * (1.0 - 0.8 * dirt);
#ifdef KV_CLEAR
	ALPHA = 1.0 - exp(-deep * 26.0) * (1.0 - dirt * 0.8) * pow(max(to_eye.y, 0.0), 0.3);
#endif
	FOG = fog_on(at, CAMERA_POSITION_WORLD);
}
