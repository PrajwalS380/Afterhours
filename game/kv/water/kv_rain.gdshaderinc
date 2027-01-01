// What all pieces of the rain share: where it's dry, how lamps light a drop, and the rain's own clock (it can stand still).
uniform highp sampler2D sky_tex : filter_nearest, repeat_disable;      // KvSky: highest thing, height in the middle, lean x, lean z
uniform sampler2D sky_tiles : filter_nearest, repeat_disable;          // land is cut into tiles: where each one lies in the pictures, 255 = open water
uniform sampler2D sky_kind : filter_nearest, repeat_disable;           // 0 stone, 1 mud, 2 water, 3 tin
uniform highp vec2 sky_from;
uniform highp float clock;                                             // seconds of rain
uniform float clap : hint_range(0.0, 1.0) = 0.0;                       // after 3:17: all drops of the minute arrive
uniform float hard : hint_range(0.0, 1.0) = 0.0;                       // the great storm (K-31)
uniform float speed : hint_range(0.0, 1.0) = 1.0;                      // 0 at 3:17: drops hang in the air
uniform float rain : hint_range(0.0, 1.0) = 1.0;
uniform float share : hint_range(0.0, 1.0) = 1.0;                      // fewer drops on a hot phone
uniform float snow : hint_range(0.0, 1.0) = 0.0;                       // frost nights: flakes in the place of drops
uniform float fog_m = 200.0;
uniform vec3 sky_light : source_color = vec3(0.03, 0.04, 0.055);
uniform highp vec4 lamp_at[8];                                         // w: reach
uniform vec4 lamp_light[8];
uniform int lamps = 0;

uniform bool stone = false;                                            // a rock stands in the harbour: see KvRain.under()
uniform sampler2D stone_tex : filter_nearest, repeat_disable;          // the top of it, (byte / 4 - 10) m
uniform highp vec3 stone_at;                                           // its middle
uniform highp vec4 stone_part;                                         // corner x, corner z, size of a cell
uniform highp mat4 hold;                                               // from the world to a ship's hold, -1 to 1

const float CELL = 0.25;

// Inside a cave, or in the ship that hangs in it?
bool under_stone(highp vec3 at) {
	if (!stone) {
		return false;
	}
	highp vec3 h = abs((hold * vec4(at, 1.0)).xyz);
	highp vec3 p = at - stone_at;
	ivec2 c = ivec2(floor((p.xz - stone_part.xy) / stone_part.z));
	if (max(h.x, max(h.y, h.z)) < 1.0) {
		return true;
	}
	return all(greaterThanEqual(c, ivec2(0))) && all(lessThan(c, textureSize(stone_tex, 0))) && p.y < texelFetch(stone_tex, c, 0).r * 63.75 - 10.4;
}

const int TILE = 64;

// The place in the pictures, x < 0: nothing stands there.
ivec2 sky_cell(highp vec2 xz) {
	ivec2 c = ivec2(floor((xz - sky_from) / CELL));
	ivec2 t = c / TILE;
	if (any(lessThan(c, ivec2(0))) || any(greaterThanEqual(t, textureSize(sky_tiles, 0)))) {
		return ivec2(-1);
	}
	vec2 q = texelFetch(sky_tiles, t, 0).rg;
	return q.r > 0.998 ? ivec2(-1) : ivec2(q * 255.0 + 0.5) * TILE + c - t * TILE;
}

highp vec4 sky_at(highp vec2 xz) {
	ivec2 c = sky_cell(xz);
	return c.x < 0 ? vec4(-100.0, -100.0, 0.0, 0.0) : texelFetch(sky_tex, c, 0);
}

int kind_at(highp vec2 xz) {
	ivec2 c = sky_cell(xz);
	return c.x < 0 ? 0 : int(texelFetch(sky_kind, c, 0).r * 255.0 + 0.5);
}

float dice(highp vec2 p) {
	highp vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Water throws light forward: a drop between you and a lamp shines, one beside you hardly does.
vec3 light_on(highp vec3 at, highp vec3 eye) {
	vec3 sum = sky_light;
	vec3 look = normalize(at - eye);
	for (int i = 0; i < lamps; i++) {
		vec3 way = lamp_at[i].xyz - at;
		float far = length(way);
		float reach = lamp_at[i].w * 1.6;
		if (far < reach) {
			float ahead = max(dot(look, way / max(far, 0.01)), 0.0);
			float a = ahead * ahead;
			float edge = 1.0 - (far / reach) * (far / reach);
			sum += lamp_light[i].rgb * (0.10 + 0.25 * a + 0.9 * a * a * a * a) * edge * edge / (0.35 + far * far * 0.35);
		}
	}
	return sum;
}

// Size of one dot of the screen, in metres, `far` metres away.
float dot_size(mat4 projection, float far, float high) {
	return (projection[3][3] == 1.0 ? 1.0 : far) * 2.0 / abs(projection[1][1]) / high;
}

float through_fog(float far) {
	return exp(-3.0 * far / fog_m);                                    // contrast 5% at fog_m
}
