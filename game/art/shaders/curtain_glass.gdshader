// A glass curtain wall in world space (D-1579), for towers of any size: aluminium mullions every 1.5 m, a dark
// spandrel band at each floor, and panes that mirror the night sky. Behind the lit panes is a real-looking office:
// the view ray is followed into a 4.5 m deep room, so ceiling lights, the back wall and the desks slide past as you walk.
shader_type spatial;

uniform float lit_share = 0.3;                         // how many offices still have their lights on
uniform vec3 glass_tint : source_color = vec3(0.05, 0.09, 0.12);
uniform float base_y = 0.0;
uniform sampler2D cloud_noise : hint_default_white, filter_linear_mipmap, repeat_enable;

const float FLOOR_H = 3.4;
const float PANE_W = 1.5;
const float ROOM_W = 6.0;
const float ROOM_D = 4.5;

varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = abs(wn);
	if (n.y > 0.5) {                                   // roofs: grey felt
		ALBEDO = vec3(0.09, 0.09, 0.1);
		ROUGHNESS = 0.7;
	} else {
		bool on_x = n.x > 0.5;
		vec2 p = vec2(on_x ? wp.z : wp.x, wp.y - base_y);
		vec2 aa = fwidth(p) + 0.0005;
		vec3 ray = normalize(wp - CAMERA_POSITION_WORLD);
		vec3 r = vec3(on_x ? ray.z : ray.x, ray.y, max(-dot(ray, wn), 0.02));   // along the wall, up, into the room
		float fl = floor(p.y / FLOOR_H);
		float room = floor(p.x / ROOM_W);
		vec2 q = vec2(p.x - room * ROOM_W, p.y - fl * FLOOR_H);
		// Frame: mullions, a transom at sill height, the spandrel over the ceiling void.
		vec2 m = vec2(abs(fract(p.x / PANE_W + 0.5) - 0.5) * PANE_W, min(abs(q.y - 0.9), min(q.y, FLOOR_H - q.y)));
		float frame = max(1.0 - smoothstep(0.035, 0.035 + aa.x, m.x), 1.0 - smoothstep(0.03, 0.03 + aa.y, m.y));
		frame *= clamp(1.6 - max(aa.x, aa.y) * 5.0, 0.25, 1.0);
		float spandrel = smoothstep(2.75 - aa.y, 2.75, q.y);
		// The office behind.
		float h = hash(vec2(room, fl) + (on_x ? 37.0 : 0.0));
		float lit = step(1.0 - lit_share, h);
		float tz = ROOM_D / r.z;
		float ty = r.y > 0.0 ? (2.75 - q.y) / max(r.y, 0.001) : q.y / max(-r.y, 0.001);
		float tx = r.x > 0.0 ? (ROOM_W - q.x) / max(r.x, 0.001) : q.x / max(-r.x, 0.001);
		float t = min(tz, min(tx, ty));
		vec3 hit = vec3(q, 0.0) + r * t;
		vec3 warm = mix(vec3(1.0, 0.8, 0.55), vec3(0.75, 0.88, 1.0), step(0.45, hash(vec2(fl, room + 9.0))));
		vec3 inside = vec3(0.42, 0.41, 0.39);          // back wall
		if (t == ty) {
			vec2 c = abs(fract(vec2(hit.x / 2.0, hit.z / 1.5)) - 0.5);
			inside = r.y > 0.0 ? vec3(0.5) + 2.2 * step(c.x, 0.3) * step(c.y, 0.12) : vec3(0.12, 0.13, 0.15);
		} else if (t == tx) {
			inside = vec3(0.32, 0.31, 0.3);
		} else {
			float door = step(abs(hit.x - 1.2 - 3.0 * h), 0.45) * step(hit.y, 2.1);
			inside *= mix(1.0, 0.45, door);
		}
		// Desks and screens across the room at 2 m depth.
		float td = 2.0 / r.z;
		if (td < t) {
			vec3 d = vec3(q, 0.0) + r * td;
			float cell = fract(d.x / 1.6);
			float desk = step(d.y, 0.75);
			float screen = step(abs(cell - 0.5), 0.17) * step(0.82, d.y) * step(d.y, 1.15);
			inside = mix(inside, vec3(0.1, 0.08, 0.06), desk);
			inside = mix(inside, vec3(0.02, 0.025, 0.03), screen);
		}
		float blind = step(0.72, hash(vec2(floor(p.x / PANE_W), fl + 3.0))) * step(1.5, q.y);
		inside = mix(inside, vec3(0.55, 0.52, 0.46) * (0.8 + 0.2 * step(0.5, fract(q.y * 14.0))), blind);
		float pane_glow = lit * (1.0 - spandrel) * (1.0 - frame);
		// The night sky in the glass, each pane very slightly out of true.
		float tilt = (hash(vec2(floor(p.x / PANE_W), fl)) - 0.5) * 0.05;
		vec3 refl = reflect(ray, normalize(wn + vec3(tilt, tilt * 0.7, -tilt)));
		float cloud = texture(cloud_noise, refl.xz / (abs(refl.y) + 0.35) * 0.18).r;
		vec3 sky = mix(vec3(0.09, 0.075, 0.075), vec3(0.028, 0.04, 0.075), clamp(refl.y * 1.6, 0.0, 1.0)) * (0.55 + 1.1 * cloud);
		float fres = 0.22 + 0.78 * pow(1.0 - r.z, 4.0);
		ALBEDO = mix(mix(glass_tint, vec3(0.035, 0.045, 0.055), spandrel), vec3(0.4, 0.41, 0.43), frame);
		METALLIC = frame * 0.6;
		ROUGHNESS = mix(0.07, 0.4, frame);
		SPECULAR = 0.6;
		EMISSION = inside * warm * pane_glow * (0.55 + 0.35 * h) * (1.0 - fres * 0.6) + sky * fres * (1.0 - frame);
	}
}
