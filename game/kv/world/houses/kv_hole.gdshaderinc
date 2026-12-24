// A hole in a house (K-29): KvHouse.cut() gives only that house these lines, so no other wall pays for them. The hole has rows,
// like bricks or boards, and each row ends somewhere else. KvRuin puts broken bricks and stubs along the same ends.
uniform vec3 hole_lo;                      // metres in the lane
uniform vec3 hole_hi;
uniform vec3 hole_up = vec3(0.0, 1.0, 0.0);        // the way the rows follow each other
uniform vec3 hole_along = vec3(1.0, 0.0, 0.0);     // the way a row runs
uniform float hole_row = 0.075;
uniform vec2 hole_rows[40];
uniform float hole_open = 0.0;
uniform vec4 hole_lean = vec4(0.0);        // a roof that slopes: so much is added to a point's height before it is compared

bool in_hole(vec3 p) {
	p.y += dot(p, hole_lean.xyz) + hole_lean.w;
	if (hole_open < 0.5 || any(lessThan(p, hole_lo)) || any(greaterThan(p, hole_hi))) {
		return false;
	}
	vec2 row = hole_rows[clamp(int(dot(p - hole_lo, hole_up) / hole_row), 0, 39)];
	float s = dot(p, hole_along);
	return s > row.x && s < row.y;
}
