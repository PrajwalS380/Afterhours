class_name KvRockPlan
extends RefCounted
## Level 25, the first collision (chapter 63): the rock that rises out of the harbour before the quay. One ledge goes round
## it one and a half times up to a flat top, which is tonight's last shelter. The quay breaks and tilts up to it.
## Only shape and time, worked out from the clock of the night: rules, bodies, people's ways and looks all read this.

const AT := Vector2(-42, 82)             ## x, z of its middle
const TURNS := 1.5
const FAR0 := 21.0                       ## m from the middle to the ledge, at its foot and at its end
const FAR1 := 7.3
const TOP := 30.0                        ## m from the foot of the ledge to the top
const FLAT := 5.4                        ## m, half as wide as the top is
const LEDGE := 1.9                       ## m, half as wide as the ledge is
const SHELF := 3.6                       ## the same at its foot
const DEEP := -46.0                      ## its lowest edge
const RIDE := 7.5                        ## m that it still rises with people on it
# s after the great storm begins
const DRAINS := 4.0                      ## the water runs out
const COMES := 16.0                      ## the first push
const FOOT := 54.0                       ## the ledge is as high as the quay
const RIDES := 62.0
const RESTS := 122.0
# the piece of the quay that becomes the way up
const HINGE := -5.0
const SLAB := Vector3(15.5, 0.5, 7.0)
const END := TAU * TURNS


## How far the foot of its ledge is above the quay, `s` seconds into the storm.
static func rise(s: float) -> float:
	if s < COMES:
		return -40.0
	if s < RIDES:
		return lerpf(-40.0, 0.0, smoothstep(0.0, 1.0, clampf((s - COMES) / (FOOT - COMES), 0.0, 1.0)))
	var k := clampf((s - RIDES) / (RESTS - RIDES), 0.0, 1.0)
	return RIDE * (k + 0.018 * sin(k * TAU * 9.0))      # in jolts


## How far the slab is turned up (radians), so that its end stays at the ledge's foot.
static func tilt(s: float) -> float:
	return asin(clampf(rise(s), 0.0, RIDE) / SLAB.x)


static func ready(s: float) -> bool:
	return s > FOOT + 1.0


## m of water in the harbour, over what the weather wants.
static func sea(s: float, weather: float) -> float:
	if s < DRAINS:
		return lerpf(weather, 0.0, smoothstep(0.0, DRAINS, s))
	return 1.3 * smoothstep(COMES + 6.0, COMES + 26.0, s)


## How hard the ground shakes, 0 to 1.
static func quake(s: float) -> float:
	if s < COMES or s > RESTS + 4.0:
		return 0.0
	if s < COMES + 2.5:
		return 1.0
	return 0.55 if s < FOOT else 0.12 if s < RIDES else 0.26


## The middle of the ledge after an angle of `a`: (x, z), and its height over its own foot.
static func ledge(a: float) -> Vector3:
	var k := clampf(a / END, 0.0, 1.0)
	var r := lerpf(FAR0, FAR1, k)
	return Vector3(AT.x + cos(a) * r, TOP * k, AT.y + sin(a) * r)


## Height over the foot of the ledge at a point, or -INF beside the rock.
static func height(x: float, z: float) -> float:
	var d := Vector2(x, z) - AT
	return shape(d.length(), fposmod(d.angle(), TAU))


static func shape(r: float, a: float) -> float:
	if r <= FLAT:
		return TOP
	var was_r := FLAT
	var was_h := TOP
	for t: int in [1, 0]:
		var b := a + TAU * t
		var low := t == 0 and a > TAU - 0.45      # its foot reaches a little farther, so nobody has to aim
		var k := minf(b / END, 1.0)              # at its end there is room to turn in
		if b > END + 0.45 and not low:
			continue
		if low:
			var h1 := TOP * k                    # above it runs the first turn, on its way in
			var r1 := lerpf(FAR0, FAR1, k)
			var c := _pass(r, was_r, was_h, r1, h1, LEDGE)
			if c.x > -900.0:
				return c.x
			was_r = r1 + LEDGE
			was_h = h1
		var rr := FAR0 if low else lerpf(FAR0, FAR1, k)
		var hh := 0.0 if low else TOP * k
		var wide := SHELF if low or b < 0.12 else lerpf(SHELF, LEDGE, smoothstep(0.12, 0.45, b)) if b < 0.45 else LEDGE
		var q := _pass(r, was_r, was_h, rr, hh, wide)
		if q.x > -900.0:
			return q.x
		was_r = rr + wide
		was_h = hh
	var out := (r - was_r) / maxf(FAR0 + SHELF + 9.0 - was_r, 6.0)
	return -INF if out > 1.0 else lerpf(was_h, DEEP, out ** 0.72)


## Between the last flat place and this ledge there is rock face; on the ledge it's flat. x = -999: farther out.
static func _pass(r: float, was_r: float, was_h: float, rr: float, hh: float, wide: float) -> Vector2:
	if r < rr - wide:
		var k := (r - was_r) / maxf(rr - wide - was_r, 0.01)
		return Vector2(lerpf(was_h, hh, smoothstep(0.0, 1.0, k) * 0.55 + k * 0.45), 0)
	if r <= rr + wide:
		return Vector2(hh, 0)
	return Vector2(-999, 0)


## The way up for whoever walks it: from the quay over the slab, round and round, to the top. (x, −z) each.
static func way() -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(HINGE + 2.0, -AT.y), Vector2(HINGE - 7.0, -AT.y), Vector2(HINGE - 14.0, -AT.y)])
	var a := 0.0
	while a < END - 0.2:
		var p := ledge(a)
		out.append(Vector2(p.x, -p.z))
		a += clampf(3.2 / lerpf(FAR0, FAR1, a / END), 0.12, 0.5)
	for b: float in [0.0, 0.3]:                  # all the way round to where the ledge is as high as the top, and only then in
		var on := Vector2.from_angle(END + b) * FAR1
		out.append(Vector2(AT.x + on.x, -(AT.y + on.y)))
	out.append(Vector2(AT.x - 3.0, -(AT.y - 1.6)))
	return out


static func on_it(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(AT) < FAR0 + SHELF and x < HINGE - SLAB.x * 0.8


static func on_slab(x: float, z: float) -> bool:
	return x > HINGE - SLAB.x and x < HINGE and absf(z - AT.y) < SLAB.z * 0.5
