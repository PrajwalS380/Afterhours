shader_type spatial;
// The glass of a window on a solid wall (realism pass, D-1232, D-1265). Each window decides from its own position
// whether someone is home. Behind the glass is a room drawn by tracing the view ray into a box (interior mapping):
// distempered walls with a darker skirting, a mosaic-tiled floor, a whitewashed ceiling with a ceiling fan, a doorway
// and a calendar on the back wall, a steel cupboard on one side, lit by a warm bulb or a cool tube light. Some dark
// rooms flicker blue with a television. The glass itself is old: slightly wavy, dusty in the corners of each light.
// One material for every such window in a sector; there is no geometry behind the wall.
render_mode cull_back;

uniform float lit_share = 0.38;          // share of windows lit at night
uniform vec2 pane = vec2(1.46, 1.06);    // the glass's width and height (unit space), bottom-left at the origin offset
uniform vec2 origin = vec2(-0.73, 0.07);
uniform float face_z = 0.1;              // the plane of the glass (unit space); the room lies behind it, toward -z
uniform float room_depth = 3.4;          // back wall, metres behind the glass
uniform float floor_y = -0.95;           // the room's floor and ceiling, unit space (the frame's foot is 0)
uniform float ceil_y = 1.85;
uniform float transom = 0.749;           // where the transom crosses the glass (share of its height)

varying vec3 lp;
varying vec3 rd;
varying vec3 ax;
varying vec3 ay;
varying float h1;
varying float h2;
varying float h3;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void vertex() {
	lp = VERTEX;
	vec3 w = MODEL_MATRIX[3].xyz;
	h1 = hash(w.xz + w.y * 0.37);
	h2 = hash(w.zx * 1.7 + 3.1);
	h3 = hash(w.xy * 0.9 + 7.7);
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	rd = transpose(mat3(MODEL_MATRIX)) * (wp - CAMERA_POSITION_WORLD);   // the view ray in unit space (no scale)
	ax = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	ay = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

// Where the ray from `o` along `d` leaves the room box; `face` is 0 for a side wall, 1 floor/ceiling, 2 back wall.
vec3 trace_room(vec3 o, vec3 d, float cx, float hw, out int face) {
	float sx = d.x >= 0.0 ? 1.0 : -1.0;
	float tx = (cx + sx * hw - o.x) / (abs(d.x) < 1e-4 ? sx * 1e-4 : d.x);
	float ty = ((d.y >= 0.0 ? ceil_y : floor_y) - o.y) / (abs(d.y) < 1e-4 ? 1e-4 : d.y);
	float tz = (face_z - room_depth - o.z) / d.z;
	float t = min(min(tx, ty), tz);
	face = t == tx ? 0 : (t == ty ? 1 : 2);
	return o + d * t;
}

void fragment() {
	vec2 uv = (lp.xy - origin) / pane;                 // 0..1 across and up the glass
	float lit = step(h1, lit_share);
	float tv = step(0.8, h2) * (1.0 - lit);            // some dark rooms: only a television on

	// Old glass: a slow wave in the surface, different in every window.
	vec2 wave = vec2(sin(lp.y * 23.0 + h1 * 9.0) + 0.6 * sin(lp.x * 7.0 + lp.y * 3.0 + h2 * 4.0),
		sin(lp.x * 19.0 + h2 * 5.0) + 0.5 * sin(lp.y * 11.0 + h3 * 7.0)) * 0.012;
	NORMAL = normalize(NORMAL + ax * wave.x + ay * wave.y);

	// The room behind.
	float hw = 1.4 + 0.7 * h2;                         // half its width
	float cx = (h3 - 0.5) * 0.9;                       // not centred on the window
	vec3 d = normalize(rd + vec3(wave * 0.12, 0.0));
	d.z = min(d.z, -0.02);
	int face;
	vec3 p = trace_room(vec3(lp.xy, face_z), d, cx, hw, face);
	float back = face_z - room_depth;
	int pick = int(floor(h2 * 4.0));
	vec3 wall = pick == 0 ? vec3(0.45, 0.68, 0.5) : (pick == 1 ? vec3(0.78, 0.5, 0.52) : (pick == 2 ? vec3(0.45, 0.6, 0.78) : vec3(0.8, 0.7, 0.5)));
	vec3 room = wall;
	if (face == 1 && d.y < 0.0) {                      // floor: mosaic tiles in grout
		vec2 g = vec2(p.x, p.z) / 0.4;
		vec2 f = abs(fract(g) - 0.5);
		float grout = step(0.47, max(f.x, f.y));
		float chip = hash(floor(vec2(p.x, p.z) * 18.0));
		vec3 tile = mix(vec3(0.42, 0.36, 0.32), vec3(0.55, 0.5, 0.46), mod(floor(g.x) + floor(g.y), 2.0));
		room = mix(tile * (0.85 + 0.3 * chip), vec3(0.25, 0.24, 0.22), grout);
	} else if (face == 1) {                            // ceiling: whitewash, a fan in the middle
		room = vec3(0.84, 0.84, 0.8);
		vec2 c = vec2(p.x - cx, p.z - (face_z - room_depth * 0.5));
		float r = length(c);
		float a = atan(c.y, c.x) + h1 * 6.283;
		float blade = step(r, 0.62) * step(0.07, r) * step(0.985, cos(mod(a, 2.0944) - 1.0472));
		room = mix(room, vec3(0.32, 0.22, 0.14), blade);
		room = mix(room, vec3(0.2, 0.2, 0.2), step(r, 0.09));
	} else {                                           // walls: a darker skirting, uneven distemper
		room = mix(wall, wall * 0.55, step(p.y, floor_y + 0.1));
		room *= 0.92 + 0.08 * hash(floor(p.xy * 3.0 + p.z));
		if (face == 2) {
			float door_x = cx + (h1 > 0.5 ? 0.35 : -1.25) * hw;
			if (p.x > door_x && p.x < door_x + 0.9 && p.y < floor_y + 2.05)
				room = vec3(0.04, 0.035, 0.03);        // doorway into the next room
			vec2 cal = vec2(cx + (h3 - 0.5) * hw, floor_y + 1.6);
			if (abs(p.x - cal.x) < 0.17 && abs(p.y - cal.y) < 0.24)
				room = p.y > cal.y + 0.14 ? vec3(0.7, 0.16, 0.12) : vec3(0.86, 0.84, 0.78);   // a wall calendar
		} else if (sign(p.x - cx) == (h3 > 0.5 ? 1.0 : -1.0) && p.z < back + 1.1 && p.y < floor_y + 1.8) {
			room = vec3(0.36, 0.38, 0.4) * (0.85 + 0.15 * step(0.02, abs(p.z - (back + 0.55))));   // steel almirah
		}
	}
	// Soft dark in the room's corners.
	float ex = hw - abs(p.x - cx);
	float ey = min(p.y - floor_y, ceil_y - p.y);
	float ez = p.z - back;
	float e = face == 0 ? min(ey, ez) : (face == 1 ? min(ex, ez) : min(ex, ey));
	room *= 0.55 + 0.45 * smoothstep(0.0, 0.5, e);
	// Light: a bulb under the ceiling, or a tube light on the back wall.
	vec3 lamp = vec3(cx, ceil_y - 0.45, face_z - room_depth * 0.5);
	float dist = length(p - lamp);
	float irr = 0.15 + 1.8 / (1.0 + dist * dist * 0.9);
	vec3 bulb = mix(vec3(1.0, 0.68, 0.38), vec3(0.75, 0.86, 1.0), step(0.7, h3));
	vec3 inside = room * bulb * irr * 0.22;
	if (face == 2 && h3 > 0.7 && abs(p.y - (ceil_y - 0.35)) < 0.025 && abs(p.x - cx) < 0.6)
		inside = vec3(1.4, 1.5, 1.6);                  // the tube itself
	float flick = 0.7 + 0.2 * sin(TIME * 7.0 + h1 * 30.0) * sin(TIME * 2.3 + h3 * 11.0);
	vec3 tv_light = room * vec3(0.3, 0.42, 0.75) * flick * 0.45
		/ (1.0 + pow(length(p - vec3(cx, floor_y + 0.8, back + 0.3)), 2.0) * 0.4);

	// Curtain: drawn from both sides, leaving a gap somewhere; folds as soft vertical bands.
	float gap_c = 0.3 + 0.4 * h2;
	float gap_w = 0.15 + 0.5 * h3;
	float open = smoothstep(gap_w * 0.5, gap_w * 0.5 - 0.04, abs(uv.x - gap_c));
	float folds = 0.75 + 0.25 * sin(uv.x * 70.0 + h2 * 6.0);
	vec3 cloth = mix(vec3(0.45, 0.12, 0.12), vec3(0.2, 0.3, 0.45), h3);
	cloth = mix(cloth, vec3(0.75, 0.68, 0.5), step(0.66, h2));

	// Dust in the corners of each light (the mullion splits the glass across, the transom up).
	float edx = min(min(uv.x, 1.0 - uv.x), abs(uv.x - 0.5)) * pane.x;
	float edy = min(min(uv.y, 1.0 - uv.y), abs(uv.y - transom)) * pane.y;
	float grime = (1.0 - smoothstep(0.0, 0.07, min(edx, edy))) * 0.6;
	grime += (1.0 - smoothstep(0.0, 0.12, edy)) * 0.3 * hash(vec2(floor(lp.x * 40.0), h1));
	grime = clamp(grime, 0.0, 1.0);

	// Dark: the room barely there behind the reflection, the curtain closer and darker.
	vec3 dark = mix(vec3(0.012, 0.015, 0.018) + room * 0.06, cloth * 0.05 * folds, 1.0 - open);
	// Lit: the room's light; the curtain glows where the light comes through it.
	vec3 glow = mix(cloth * bulb * 0.45 * folds, inside, open);
	vec3 tv_glow = mix(cloth * vec3(0.3, 0.42, 0.75) * 0.12 * flick * folds, tv_light, open);
	ALBEDO = mix(dark, vec3(0.16, 0.15, 0.13), grime * 0.5);
	ROUGHNESS = mix(0.05, 0.5, grime);
	METALLIC = 0.0;
	SPECULAR = 0.6;
	EMISSION = (glow * lit * 1.4 + tv_glow * tv) * (1.0 - grime * 0.4);
}
