class_name KvWays
extends RefCounted
## Ways that aren't floors (piece 21, chapter 14): pipes and ladders, gaps between roofs, drops, a window with a ledge.
## PlayerBody asks this inside apply_command, so phone and server go the same way. Only rays, shapes and the plan: the same
## answer on both.
## An answer: {what: "jump", "drop", "down", "window", path: points of the feet, times: s at each, exit: velocity after it,
## ladder: [bottom, top, out, kind] to hold afterwards, at: where the button points}

const WIDE := 2.5                        ## m, the widest gap (chapter 47: 1.6 at most on the first roofs)
const UP := 1.2
const FALL := 3.0
const DEEP := 16.0                       ## m: with the jump button one leaps down from any roof (the owner, 26 December)
const SAFE := 3.6                        ## m: from higher it hurts
const EDGE := 0.45                       ## m, a deeper step than this is an edge
const KEEP := 1.0                        ## m, walking stops at an edge deeper than this
const CLIMB := {"ladder": 1.1, "pipe": 0.75, "pins": 0.85, "edge": 0.75}       ## m/s
const FAR := 3.4                         ## m: a run carries your hands this far, not your feet (chapter 64)
const FAST := 4.2                        ## m/s it takes
const HANG := 1.25                       ## m from the feet to the edge the hands hold
const LEAP_BREATH := 0.15
const REACH := 1.6                       ## m from the body to an edge that a falling hand still gets
const CATCH_BREATH := 0.30               ## whoever has less slips off
const HANG_S := 5.0                      ## s a rested person can hang by the hands
const PIN_BREATH := 0.055                ## each second of climbing on pins: 18 m are more than one breath
const G := 9.81
const LOW := 1.2                         ## m, a body with its knees drawn up in the air

var ladders: Array = []                  ## [bottom, top (where feet stand), out, "pipe" or "ladder"]
var moving: Array = []                   ## those of `ladders` that go with something
var shore: Array = []                    ## the dry island (KvShorePlan.land): further out the swell carries one back
var ebb := false                         ## the sea has run out (level 6)
const SHUT := [Rect2(-6.0, -24.0, 6.0, 40.0)]      ## x, z: beside the first lane's end, nobody would come out of there again
var windows: Array = []                  ## [inside, over the sill, outside]


## The point of a ladder at a height: some lean.
static func beside(l: Array, y: float) -> Vector3:
	var a: Vector3 = l[0]
	var b: Vector3 = l[1]
	return a.lerp(b, clampf((y - a.y) / maxf(b.y - a.y, 0.01), 0.0, 1.0))


## Is this one of ours that somebody else moves (a climb on a rock that rises)?
func moves(l: Array) -> bool:
	return moving.any(func(m: Array) -> bool: return is_same(m, l))


static func of(plan: KvLanePlan) -> KvWays:
	var w := KvWays.new()
	for m: Dictionary in plan.route:
		if m.has("hold"):
			var a: Vector3 = m.hold.a
			var high: Vector3 = m.to if m.to.y > m.from.y else m.from
			var low: Vector3 = m.from if m.to.y > m.from.y else m.to
			var out := Vector3(a.x - high.x, 0, a.z - high.z)
			out = Vector3(signf(out.x), 0, 0) if absf(out.x) > absf(out.z) else Vector3(0, 0, signf(out.z))
			w.ladders.append([Vector3(a.x, low.y, a.z), Vector3(a.x, high.y, a.z), out, "pipe" if m.how == "pipe" else "ladder"])
		elif m.how == "climb over":
			var sill := Vector3(m.from.x, m.from.y + m.sill + 0.05, (m.from.z + m.to.z) * 0.5)
			w.windows.append([m.from, sill, m.to])
	w.ladders.append_array(plan.climbs)
	w.shore = KvShorePlan.land(plan)
	return w


## What a jump would do from here, looking this way. {} = nothing special.
func find(b: PlayerBody, way: Vector3) -> Dictionary:
	var feet := b.global_position
	for w: Array in windows:
		for back: bool in [false, true]:
			var from: Vector3 = w[2] if back else w[0]
			var to: Vector3 = w[0] if back else w[2]
			var gap := from - feet
			var toward: Vector3 = (w[1] - from) * Vector3(1, 0, 1)
			if absf(gap.y) < 0.4 and Vector2(gap.x, gap.z).length() < 0.7 and way.dot(toward.normalized()) > 0.3:
				return _timed("window", [feet, w[1] - toward.normalized() * 0.15 - Vector3(0, 0.15, 0), w[1] + (to - w[1]) * Vector3(0.35, 0, 0.35), to + Vector3(0, 0.03, 0)], 1.5, w[1])
	for l: Array in ladders:                 # from the roof down to the pipe
		var top: Vector3 = l[1]
		var off := (top - feet) * Vector3(1, 0, 1)
		if absf(top.y - feet.y) < 0.4 and off.length() < 1.1 and way.dot(l[2]) > 0.2:
			var hang: Vector3 = top + l[2] * (b.radius() + 0.12) + Vector3(0, -1.25, 0)
			var r := _timed("down", [feet, top - l[2] * 0.2 + Vector3(0, 0.05, 0), top + l[2] * (b.radius() + 0.12) + Vector3(0, 0.05, 0), hang], 1.3, top)
			r.ladder = l
			return r
	var r := leap(b, way)
	return r if not r.is_empty() else down(b, way)


func _timed(what: String, points: Array, speed: float, at: Vector3) -> Dictionary:
	var t := 0.0
	var times := PackedFloat32Array([0.0])
	for i in range(1, points.size()):
		t += maxf((points[i] as Vector3).distance_to(points[i - 1]) / speed, 0.05)
		times.append(t)
	return {"what": what, "path": PackedVector3Array(points), "times": times, "exit": Vector3.ZERO, "ladder": [], "at": at}


## Over a gap or down from an edge to a place that can be reached and stood on. {} = none.
func leap(b: PlayerBody, way: Vector3) -> Dictionary:
	var space := b.get_world_3d().direct_space_state
	var feet := b.global_position
	var edge := -1.0
	var last := feet.y
	for i in range(1, 13):
		var y := _floor(b, space, feet + way * 0.1 * i, last + 0.4, EDGE + 0.4)
		if y == -INF:
			edge = 0.1 * i
			break
		last = y
	if edge < 0.0:
		return {}
	var d := edge
	while d <= edge + WIDE:
		var here := feet + way * d
		var y := _floor(b, space, here, last + UP, UP + FALL)
		if y != -INF and (y < last - EDGE or d > edge + 0.15):
			var onto := here + way * (b.radius() + 0.05)
			var y2 := _floor(b, space, onto, y + 0.4, 0.8)
			if y2 != -INF:
				onto.y = y2 + 0.02
				var r := _arc(b, feet, onto, d - edge)
				if not r.is_empty():
					r.at = feet + way * minf(edge, 1.0) + Vector3(0, 1.0, 0)
					return r
		d += 0.1
	if b.pace and b.is_sprinting and b.horizontal_speed() > FAST and b.pace.breath > LEAP_BREATH:
		return _reach_for(b, space, way, edge, last)
	return {}


## What a fall of so many metres costs. From the highest roof of the port 65 of 100: nobody healthy dies of a leap.
static func hurts(deep: float) -> float:
	return 0.0 if deep <= SAFE else minf(6.0 + (deep - SAFE) * 6.5, 80.0)


## Down from an edge, however deep: out over it, past the wall, and onto the ground. A low wall at the edge is stepped over.
func down(b: PlayerBody, way: Vector3) -> Dictionary:
	var space := b.get_world_3d().direct_space_state
	var feet := b.global_position
	var edge := -1.0
	var top := feet.y                          # the highest thing on the way out: a parapet or a rail
	for i in range(1, 17):
		var p := feet + way * 0.1 * i
		var h := b._ray(space, Vector3(p.x, feet.y + 1.5, p.z), Vector3(0, -1.5 - KEEP, 0))
		if h.is_empty():
			edge = 0.1 * i
			break
		if h.position.y > feet.y + 1.15:
			return {}
		top = maxf(top, h.position.y)
	if edge < 0.0:
		return {}
	for far: float in [0.55, 0.8, 1.1, 1.5, 2.0]:
		var out: float = edge + far
		var over := feet + way * out
		var h := b._ray(space, Vector3(over.x, feet.y + 1.0, over.z), Vector3(0, -1.0 - DEEP, 0))
		if h.is_empty() or (h.normal as Vector3).y < 0.7 or h.position.y > feet.y - EDGE:
			continue
		if SHUT.any(func(r: Rect2) -> bool: return r.has_point(Vector2(over.x, over.z))):
			continue
		var to := Vector3(over.x, h.position.y + 0.03, over.z)
		var r := _fall(b, space, feet, to, way * out, top - feet.y)
		if not r.is_empty():
			r.at = feet + way * minf(edge, 1.0) + Vector3(0, 1.0, 0)
			return r
	return {}


## First over the edge, then straight down along the wall.
func _fall(b: PlayerBody, space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, flat: Vector3, wall: float) -> Dictionary:
	var rise := 0.24 + wall * 0.75
	var t1 := sqrt(2.0 * rise / G)
	var t := t1 + sqrt(2.0 * (rise + from.y - to.y) / G)
	var clear := minf(t1 * 2.0, t)             # by then the feet are back at the height of the roof, and past its edge
	var path := PackedVector3Array([from, from])
	var times := PackedFloat32Array([0.0, 0.14])
	var n := maxi(int(t / 0.08), 10)
	var was := from
	for i in range(1, n + 1):
		var s := t * i / n
		var p := from + flat * minf(s / clear, 1.0) + Vector3(0, G * t1 * s - 0.5 * G * s * s, 0)
		if i == n:
			p = to
		if s > clear * 0.55 and not b._capsule_fits(p if i < n else to, LOW):
			return {}
		if not b._ray(space, was + Vector3(0, 1.05, 0), p - was).is_empty():
			return {}
		was = p
		path.append(p)
		times.append(0.14 + s)
	path.append(to)
	times.append(times[-1] + 0.14 + 0.05 * clampf(from.y - to.y - 2.0, 0.0, 9.0))      # the knees take it, the hands the rest
	return {"what": "drop", "path": path, "times": times, "exit": Vector3.ZERO, "ladder": [], "at": to}


## Too wide for the feet, but the hands get the other edge. {} = not even they.
func _reach_for(b: PlayerBody, space: PhysicsDirectSpaceState3D, way: Vector3, edge: float, last: float) -> Dictionary:
	var feet := b.global_position
	var d := edge + WIDE - 0.4
	while d <= edge + FAR:
		var y := _floor(b, space, feet + way * d, last + 0.6, 2.2)
		if y != -INF:
			var hold := _edge(b, space, feet + way * (d - 0.8), way, y)
			if not hold.is_empty():
				var hang: Vector3 = hold[1] + hold[2] * (b.radius() + 0.12) + Vector3(0, -HANG, 0)
				var r := _arc(b, feet, hang, d - edge)
				if not r.is_empty():
					r.exit = Vector3.ZERO
					r.ladder = hold
					r.breath = LEAP_BREATH
					r.at = feet + way * minf(edge, 1.0) + Vector3(0, 1.0, 0)
					return r
		d += 0.1
	return {}


## An edge as something to hold, [bottom, top, out, "edge"]: from `from` along `way` a wall, and `y` is the ground on it.
func _edge(b: PlayerBody, space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3, y: float) -> Array:
	var hit := b._ray(space, Vector3(from.x, y - 0.25, from.z), way * (REACH + 0.3))
	if hit.is_empty() or absf((hit.normal as Vector3).y) > 0.5:
		return []
	var out := ((hit.normal as Vector3) * Vector3(1, 0, 1)).normalized()
	if out.dot(-way) < 0.5:
		return []
	return [Vector3(hit.position.x, y - HANG - 0.45, hit.position.z), Vector3(hit.position.x, y, hit.position.z), out, "edge"]


## Somebody falls past an edge: a hand still gets it. Before them, or where they came from. [] = nothing there, or no strength.
func catch_edge(b: PlayerBody) -> Array:
	if b.pace == null or b.pace.breath < CATCH_BREATH:
		return []
	var space := b.get_world_3d().direct_space_state
	var feet := b.global_position
	if not b._ray(space, feet + Vector3(0, 0.2, 0), Vector3(0, -1.6, 0)).is_empty():
		return []                              # the ground is near: they land
	var fwd := -b.global_transform.basis.z * Vector3(1, 0, 1)
	var back := Vector3(-b.velocity.x, 0, -b.velocity.z)
	for d: Vector3 in [fwd, back, -fwd]:
		if d.length() < 0.3:
			continue
		var way := d.normalized()
		var wall := b._ray(space, feet + Vector3(0, HANG - 0.35, 0), way * REACH)
		if wall.is_empty() or absf((wall.normal as Vector3).y) > 0.5:
			continue
		var on := (wall.position as Vector3) + way * 0.12
		var y := _floor(b, space, on, feet.y + HANG + 0.75, 1.0)
		if y == -INF or not b._ray(space, Vector3(feet.x, y + 0.2, feet.z), way * (REACH + 0.25)).is_empty():
			continue
		var hold := _edge(b, space, feet, way, y)
		if not hold.is_empty() and b._capsule_fits(Vector3(on.x, y + 0.03, on.z) + way * (b.radius() + 0.1), LOW):
			return hold
	return []


## The flight itself, as a thrown body goes. {} when something stands in the way.
func _arc(b: PlayerBody, from: Vector3, to: Vector3, gap: float) -> Dictionary:
	var up := to.y - from.y
	var rise := maxf(0.22 + 0.10 * gap, up + 0.25)
	var t1 := sqrt(2.0 * rise / G)
	var t := t1 + sqrt(2.0 * (rise - up) / G)
	var flat := (to - from) * Vector3(1, 0, 1)
	var path := PackedVector3Array([from, from])
	var times := PackedFloat32Array([0.0, 0.10])                  # knees bend first
	var was := from
	for i in range(1, 13):
		var s := t * i / 12.0
		var p := from + flat * (s / t) + Vector3(0, G * t1 * s - 0.5 * G * s * s, 0)
		if i in [3, 5, 7, 9] and not b._capsule_fits(p, LOW):
			return {}
		if i % 3 == 0:                         # a rock is hollow for the engine: nobody flies in through its side
			if not b._ray(b.get_world_3d().direct_space_state, was + Vector3(0, 0.7, 0), p - was).is_empty():
				return {}
			was = p
		path.append(p)
		times.append(0.10 + s)
	path[13] = to
	if not b._capsule_fits(to, LOW):
		return {}
	path.append(to)
	times.append(times[13] + 0.12 + 0.10 * clampf(-up / FALL, 0.0, 1.0))       # and they catch the landing
	var speed := flat.length() / t
	return {"what": "drop" if gap < 0.3 and up < -EDGE else "jump", "path": path, "times": times, "exit": flat.normalized() * minf(speed, 3.0) * (0.8 if b.is_sprinting else 0.3), "ladder": [], "at": to}


## The height of the ground below a point that lies at most `deep` under `from_y`. -INF = none.
func _floor(b: PlayerBody, space: PhysicsDirectSpaceState3D, p: Vector3, from_y: float, deep: float) -> float:
	var h := b._ray(space, Vector3(p.x, from_y, p.z), Vector3(0, -deep, 0))
	return h.position.y if not h.is_empty() and (h.normal as Vector3).y > 0.7 else -INF


## The sea round the island: [m/s it carries this body, × for its legs].
func sea(b: PlayerBody) -> Array:
	var at := b.global_position
	if ebb or shore.is_empty() or at.y > KvShorePlan.SEA - 0.1:
		return [Vector3.ZERO, 1.0]
	return [KvShorePlan.carries(shore, at), KvShorePlan.wades(KvShorePlan.SEA - at.y)]


## Would its head be under the sea if it sat down here?
func under(b: PlayerBody) -> bool:
	return not ebb and not shore.is_empty() and b.global_position.y < KvShorePlan.SEA - 0.75


## Nobody walks over a deep edge by accident: the way bends along it, or stops.
func hold_edge(b: PlayerBody, v: Vector3) -> Vector3:
	var flat := Vector3(v.x, 0, v.z)
	if flat.length_squared() < 0.0025:
		return v
	var space := b.get_world_3d().direct_space_state
	var ahead := 0.12 + flat.length() * 0.06
	var way := flat.normalized()
	if _floor(b, space, b.global_position + way * ahead, b.global_position.y + 0.5, 0.5 + KEEP) != -INF:
		return v
	for a: float in [0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.4, -1.4]:
		var other := way.rotated(Vector3.UP, a)
		if _floor(b, space, b.global_position + other * maxf(ahead, 0.2), b.global_position.y + 0.5, 0.5 + KEEP) != -INF:
			return other * flat.length() * cos(a) + Vector3(0, v.y, 0)
	return Vector3(0, v.y, 0)

