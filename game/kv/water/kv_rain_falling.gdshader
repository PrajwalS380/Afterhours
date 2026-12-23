shader_type spatial;
// All falling drops (chapter 49), near, middle and far, in one draw. VERTEX is the drop's own number (0 to 1, three times), UV
// the corner of its streak, UV2.x its layer plus how early it comes when the rain gets stronger.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, world_vertex_coords;
#include "kv_rain.gdshaderinc"
uniform vec4 layers[3];                      // size of its box (x and z, y), half the width of a streak, how long the "camera" is open
uniform vec4 layers_more[3];                 // strength, how near it starts
uniform highp vec3 moved;                    // how far the rain has fallen and drifted, in metres
uniform vec3 fall = vec3(0.0, -9.0, 0.0);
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
	float half_long = max(length(fall) * open_s * 0.5 * speed, 0.0022);
	highp vec3 a = at - down * half_long;
	highp vec3 b = at + down * half_long;
	light = vec3(0.0);
	float shows = step(number, rain * share);
	// dry when its top, middle or foot is below something
	if (shows == 0.0 || a.y < sky_at(a.xz).r || b.y < sky_at(b.xz).r || at.y < sky_at(at.xz).r) {
		VERTEX = eye - vec3(0.0, 1000.0, 0.0);
	} else {
		float far = length(rel);
		float dot_m = dot_size(PROJECTION_MATRIX, far, VIEWPORT_SIZE.y);
		float w = wide * (0.7 + 0.6 * UV2.y) * mix(1.5, 1.0, speed);
		float seen = max(w, dot_m * 0.6);                             // never thinner than a dot, but then fainter
		vec3 across = normalize(cross(rel, down) + vec3(1e-5));
		VERTEX = at + down * half_long * corner.y + across * seen * corner.x;
		vec3 r = abs(rel) / (box * 0.5);
		float rim = 1.0 - smoothstep(0.75, 1.0, max(r.x, max(r.y, r.z)));
		light = light_on(at, eye) * strength * (w / seen) * rim * smoothstep(near, near * 2.2, far) * through_fog(far) * mix(3.0, 1.0, speed);
	}
}

void fragment() {
	vec2 q = UV;
	ALBEDO = light * (1.0 - q.x * q.x) * (1.0 - q.y * q.y);
}
