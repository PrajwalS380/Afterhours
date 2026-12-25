shader_type spatial;
// All falling drops (chapter 49), near, middle and far, in one draw. VERTEX is the drop's own number (0 to 1, three times), UV
// the corner of its streak, UV2.x its layer plus how early it comes when the rain gets stronger.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "kv_rain.gdshaderinc"
uniform vec4 layers[3];                      // size of its box (x and z, y), half the width of a streak, how long the "camera" is open
uniform vec4 layers_more[3];                 // strength, how near it starts
uniform highp vec3 moved;                    // how far the rain has fallen and drifted, in metres
uniform vec3 fall = vec3(0.0, -9.0, 0.0);
uniform float far_share = 1.0;               // of the far drops
varying vec3 light;

void vertex() {
	vec3 own = VERTEX;
	vec2 corner = UV;
	int layer = int(UV2.x);
	float number = UV2.x - float(layer);
	vec3 box = layers[layer].xyx;
	float wide = layers[layer].z;
	float open_s = layers[layer].w;                                   // 9 m/s make 20 cm in 22 ms
	float strength = layers_more[layer].x;
	float near = layers_more[layer].y;                                // nearer than this the thinner layer does it
	highp vec3 eye = CAMERA_POSITION_WORLD;
	highp vec3 at = own * box + moved * (0.9 + 0.2 * UV2.y);
	highp vec3 rel = mod(at - eye, box) - box * 0.5;
	at = eye + rel;
	vec3 down = normalize(fall);
	float bead = wide * (0.7 + 0.6 * UV2.y) * vec3(4.6, 2.3, 1.1)[layer];        // 3:17: a round drop that hangs. Bigger than a real one, or a phone shows none
	float half_long = max(length(fall) * open_s * (0.5 + 0.35 * hard) * speed, bead);
	highp vec3 a = at - down * half_long;
	highp vec3 b = at + down * half_long;
	light = vec3(0.0);
	float shows = step(number, rain * share * mix(1.4, 1.0, speed) * (layer == 2 ? far_share : 1.0));
	// dry when its top, middle or foot is below something
	if (shows == 0.0 || a.y < sky_at(a.xz).r || b.y < sky_at(b.xz).r || at.y < sky_at(at.xz).r || under_stone(at)) {
		VERTEX = eye - vec3(0.0, 1000.0, 0.0);
	} else {
		float far = length(rel);
		float dot_m = dot_size(PROJECTION_MATRIX, far, VIEWPORT_SIZE.y);
		float w = mix(bead, wide * (0.7 + 0.6 * UV2.y), min(speed * 4.0, 1.0));
		float seen = max(w, dot_m * 0.6);                             // never thinner than a dot, but then fainter
		vec3 across = normalize(cross(rel, down) + vec3(1e-5));
		vec3 r = abs(rel) / (box * 0.5);
		float rim = 1.0 - smoothstep(0.75, 1.0, max(r.x, max(r.y, r.z)));
		light = light_on(at, eye) * strength * (1.0 + 0.9 * hard) * (w / seen) * rim * smoothstep(near, near * 2.2, far) * through_fog(far) * mix(12.0, 1.0, min(speed * 2.0, 1.0));
		half_long = max(half_long, seen * (1.0 - speed));
		vec3 along = normalize(mix(normalize(cross(across, rel)), down, min(speed * 4.0, 1.0)));      // a round drop is round also from above
		along *= sign(dot(along, down) + 1e-5);
		VERTEX = at + along * half_long * corner.y + across * seen * corner.x;
	}
}

void fragment() {
	vec2 q = UV;
	float streak = (1.0 - q.x * q.x) * (1.0 - q.y * q.y);
	float far_in = dot(q, q);                                         // a glass ball: a bright rim, and the lamp in it, small
	float ball = (0.10 + 0.55 * smoothstep(0.35, 0.8, far_in)) * smoothstep(1.0, 0.82, far_in) + 1.6 * smoothstep(0.10, 0.0, dot(q - vec2(-0.3, -0.35), q - vec2(-0.3, -0.35)));
	ALBEDO = light * mix(ball, streak, min(speed * 3.0, 1.0));
}
