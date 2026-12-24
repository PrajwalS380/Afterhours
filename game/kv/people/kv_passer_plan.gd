class_name KvPasserPlan
extends RefCounted
## The evening of the lane's strangers (K-26): who comes when, from where, waits in which doorway, and leaves where. The
## same seed gives the same evening. It only says what they mean to do; KvPassers walks them and lets them step aside.
##
## A stage: {kind: "walk", way: [Vector3(x, z, 1 = anywhere across the lane, 0 = straight there)], minutes}
##          {kind: "stand" or "sit", at, yaw, minutes}, {kind: "out", at, minutes}: nobody sees them there
##          {kind: "turn", at, yaw, by, minutes}: a man walks his cart round

const NIGHT := 44.0                      ## minutes, a little more than a night has
const FULL := 25.0                       ## m from your eye: nobody comes or goes nearer
## Where nobody sees them any more: behind N1 along the quay, and round the corner in the tram street. Who comes and who
## goes has a line of their own, and neither crosses the other: the lane keeps left, so these corners do too.
const COMES := {"harbour": [Vector2(-0.6, -16.4), Vector2(-1.1, -3.2), Vector2(-0.37, -1.95), Vector2(-0.37, -0.9)],
	"tram": [Vector2(121.05, 16.2), Vector2(121.05, 2.6), Vector2(120.7, 0.8)]}
const GOES := {"harbour": [Vector2(-0.88, 0.3), Vector2(-0.88, -1.95), Vector2(-2.5, -3.2), Vector2(-2.5, -16.4)],
	"tram": [Vector2(120.7, -0.8), Vector2(121.05, -2.6), Vector2(121.05, -16.2)]}
## Open doors with room behind them: x, side (−1 = north), and where they stand inside, one beside the other. In the
## other houses neighbours work behind the door.
const DOORS := {"N7": [62.0, -1, [Vector2(64.25, -3.25), Vector2(65.25, -3.25), Vector2(65.25, -4.0)]], "S5": [39.45, 1, [Vector2(38.1, 3.0), Vector2(38.3, 3.6), Vector2(38.0, 4.2)]]}
const HOME := ["N7"]                     ## doors people go in by, and
const FROM_HOME := ["S5"]                ## doors they come out of. Not both in one: two don't pass each other there
## Dry places by a wall, clear of doors and of where residents work: x, z, which way they look.
const SPOTS := [[26.0, -1.28, 0.3], [31.2, -1.28, -0.4], [37.2, -1.28, 0.5], [66.6, -1.28, -0.3], [92.4, -1.28, 0.2], [26.6, 1.02, PI - 0.4], [43.4, 1.02, PI + 0.4], [56.8, 1.02, PI - 0.2], [78.5, 1.02, PI + 0.5], [84.0, -1.28, 0.6]]
const STEP_SEATS := [[70.6, -1.25, 0.25], [35.9, -1.25, -0.3]]        ## where somebody sits by the wall
const TRAM_STOP := [[122.5, -7.4, PI / 2]]     ## looking for the tram
## The cart: loaded at the water, unloaded in the pump court. Its wheels are 1.44 m before the man; he walks round them.
const WHEELS := 1.44
const CART_LOW := Vector2(6.4, -0.25)    ## coming down; turned round he stands at 3.52
const COURT := Vector2(42.6, -0.1)       ## where the wheels stand when he turns into the court
const COURT_IN := -4.0                   ## and where they stop there
const CART_TIMES := [[2.6, 15.2], [18.4, 27.6], [31.2, 99.0]]       ## up from the water at, down again at: neighbours fetch water between

var stages := []                         ## for each of KvPasserLook.ALL: its stages, one after the other
var starts := PackedFloat32Array()       ## the minute at which the first stage of each began (before the night)
var _neighbours := {}
var _taken := {}                         ## place → [[from, until]]


func _init(seed_ := 1) -> void:
	var dice := RandomNumberGenerator.new()
	for k in KvPasserLook.ALL.size():
		var look: Dictionary = KvPasserLook.ALL[k]
		dice.seed = hash([seed_, look.id])
		if look.has("under"):
			stages.append([])                                        # goes where the umbrella goes
			starts.append(0.0)
			continue
		var from := -dice.randf_range(0.5, 5.5)
		starts.append(from)
		stages.append(_evening(k, look, dice, from))


func _evening(k: int, look: Dictionary, dice: RandomNumberGenerator, from: float) -> Array:
	var out := []
	var t := from
	var pace: float = look.pace
	if look.job == "cart":
		return _cart(dice, from, pace)
	var here := _end(look, dice, "")
	t += _add(out, {"kind": "out", "at": _outside(here, k), "minutes": dice.randf_range(0.05, 0.3)})
	while t < NIGHT:
		var to := _end(look, dice, here)
		var x := _x(here)
		var way := _out_of(here, k)
		var waits := {"wait": 1.0, "sit": 1.0, "walk": 0.45, "pair": 0.7, "hurry": 0.25, "porter": 0.0, "fish": 0.0}.get(look.job, 0.0) as float
		if dice.randf() < waits:
			var long := dice.randf_range(4.5, 8.0) if look.job in ["wait", "sit"] else dice.randf_range(1.2, 3.0)
			var spot := _spot(look, dice, t + absf(x - _x(to)) / pace / 120.0, long)
			if not spot.is_empty():
				way.append_array([Vector3(spot[0], clampf(spot[1], -1.3, 1.3), 1), Vector3(spot[0], spot[1], 0)] if absf(spot[0]) < 120.0 else [Vector3(120.7, -0.8, 1), Vector3(121.05, -2.6, 0), Vector3(spot[0], spot[1], 0)])
				t += _walk(out, way, _outside(here, k).x, pace, _outside(here, k).y)
				_comes(out, here, k)
				t += _add(out, {"kind": "sit" if look.job == "sit" else "stand", "at": Vector2(spot[0], spot[1]), "yaw": spot[2], "minutes": long})
				if spot[0] > 120.0:                                  # from the stop they go on: back would be through everybody
					to = "tram"
					t += _walk(out, [Vector3(_outside(to, k, true).x, _outside(to, k, true).y, 0)], spot[0], pace, spot[1])
					t += _add(out, {"kind": "out", "at": _outside(to, k), "minutes": dice.randf_range(0.1, 0.45)})
					here = _again(to, look, dice)
					continue
				way = [Vector3(spot[0], -1.0, 0)] if spot[1] < -1.6 else []
				way.append_array(_into(to, k))
				t += _walk(out, way, spot[0], pace, spot[1])
				t += _add(out, {"kind": "out", "at": _outside(to, k), "minutes": dice.randf_range(0.1, 0.45)})
				here = _again(to, look, dice)
				if here != to:
					t += _add(out, {"kind": "out", "at": _outside(here, k), "minutes": 0.1})
				continue
		way.append_array(_into(to, k))
		t += _walk(out, way, _outside(here, k).x, pace, _outside(here, k).y)
		_comes(out, here, k)
		t += _add(out, {"kind": "out", "at": _outside(to, k), "minutes": dice.randf_range(0.1, 0.45)})
		here = _again(to, look, dice)
		if here != to:
			t += _add(out, {"kind": "out", "at": _outside(here, k), "minutes": 0.1})
	return out


func _cart(dice: RandomNumberGenerator, from: float, pace: float) -> Array:
	var out := []
	var t := from
	var low := CART_LOW - Vector2(2.0 * WHEELS, 0)
	for q: Array in CART_TIMES:
		t += _add(out, {"kind": "stand", "at": low, "yaw": PI / 2, "minutes": _clear_way(maxf(t + 0.3, q[0] - 0.8 + dice.randf() * 0.4), low, COURT, pace) - t})
		var way := [Vector3(COURT.x - WHEELS, COURT.y, 1)]
		t += _walk(out, way, low.x, pace, low.y)
		t += _add(out, {"kind": "turn", "at": COURT - Vector2(WHEELS, 0), "yaw": PI / 2, "by": PI / 2, "minutes": 4.5 / 60.0})
		t += _walk(out, [Vector3(COURT.x, COURT_IN + WHEELS, 0)], COURT.x, pace, COURT.y + WHEELS)
		t += _add(out, {"kind": "stand", "at": Vector2(COURT.x, COURT_IN + WHEELS), "yaw": PI, "minutes": dice.randf_range(1.5, 3.0)})
		t += _add(out, {"kind": "turn", "at": Vector2(COURT.x, COURT_IN + WHEELS), "yaw": PI, "by": PI, "minutes": 8.0 / 60.0})
		t += _add(out, {"kind": "stand", "at": Vector2(COURT.x, COURT_IN - WHEELS), "yaw": 0.0, "minutes": _clear_way(maxf(t + 0.3, q[1] - 0.6 + dice.randf() * 0.4), COURT, CART_LOW, pace) - t})
		t += _walk(out, [Vector3(COURT.x, COURT.y - WHEELS, 0)], COURT.x, pace, COURT_IN - WHEELS)
		t += _add(out, {"kind": "turn", "at": COURT - Vector2(0, WHEELS), "yaw": 0.0, "by": -PI / 2, "minutes": 4.5 / 60.0})
		t += _walk(out, [Vector3(CART_LOW.x, CART_LOW.y, 1)], COURT.x + WHEELS, pace, COURT.y)
		t += _add(out, {"kind": "turn", "at": CART_LOW, "yaw": -PI / 2, "by": -PI, "minutes": 7.0 / 60.0})
	return out


## The minute from `t` on at which a cart meets the fewest neighbours between two places: there isn't room for both.
func _clear_way(t: float, from: Vector2, to: Vector2, pace: float) -> float:
	var best := t
	var least := 9999
	for i in 17:
		var start := t + i * 0.1
		var met := meets(start, from, to, pace)
		if met < least:
			least = met
			best = start
	return best


## How often a cart that leaves now would meet somebody on its way.
func meets(start: float, from: Vector2, to: Vector2, pace: float) -> int:
	if _neighbours.is_empty():
		_neighbours = KvLanePeople.all()
	var met := 0
	var long := from.distance_to(to) / pace
	for s in range(0, int(long) + 6, 2):
		var x := lerpf(from.x, to.x, minf(s / long, 1.0))
		for who: KvResident in _neighbours.values():
			var p: Vector2 = who.where(start + s / 60.0).at
			if absf(p.y) < 1.2 and absf(p.x - x) < 3.5:
				met += 1
	return met


## A load goes up the hill: who brought one up comes again from the water, by another street;
## who went in at one door comes out of another.
func _again(to: String, look: Dictionary, dice: RandomNumberGenerator) -> String:
	return _end(look, dice, "") if look.job in ["porter", "fish"] or to in HOME else to


func _end(look: Dictionary, dice: RandomNumberGenerator, not_this: String) -> String:
	var list: Array = {"porter": ["harbour"], "fish": ["harbour"], "pair": ["tram"], "sit": ["harbour", "tram"], "wait": ["harbour", "tram"], "walk": ["harbour", "tram"], "hurry": ["harbour", "tram"]}[look.job].duplicate()
	if not_this != "" and look.job in ["porter", "fish"]:
		list = ["tram", "tram"]
	if look.job in ["walk", "wait", "hurry", "sit"]:
		list.append_array(FROM_HOME if not_this == "" else HOME)
	list = list.filter(func(e: String) -> bool: return (e != not_this or look.job == "pair") and (not_this in ["", e] or absf(_x(e) - _x(not_this)) > 35.0))
	return list[dice.randi() % list.size()] if not list.is_empty() else "harbour" if not_this != "harbour" else "tram"


static func _x(end: String) -> float:
	return 0.0 if end in ["harbour", ""] else 120.0 if end == "tram" else float(DOORS[end][0])


## Everybody has their own place there, so that nobody waits in somebody else.
static func _outside(end: String, k: int, goes := false) -> Vector2:
	if DOORS.has(end):
		return DOORS[end][2][k % 3]
	var at: Vector2 = GOES[end][-1] if goes else COMES[end][0]
	return at + Vector2((0.55 if end == "tram" else -0.45) * (k % 3), 0.6 * (k / 3) * (-1.0 if at.y > 0.0 else 1.0))


## The points from where nobody sees them into the lane.
static func _out_of(end: String, k: int) -> Array:
	var pts: Array = COMES[end].slice(1) if COMES.has(end) else [Vector2(DOORS[end][0], 2.45 * DOORS[end][1]), Vector2(DOORS[end][0], 0.75 * DOORS[end][1])]
	return pts.map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, 0.0))


## From the lane to where nobody sees them. The first point is reached along the lane, the others straight.
static func _into(end: String, k: int) -> Array:
	var pts: Array = GOES[end].slice(0, -1) if GOES.has(end) else [Vector2(DOORS[end][0], 0.75 * DOORS[end][1]), Vector2(DOORS[end][0], 2.45 * DOORS[end][1])]
	pts.append(_outside(end, k, true))
	var out := []
	for i in pts.size():
		out.append(Vector3(pts[i].x, pts[i].y, 1.0 if i == 0 else 0.0))
	return out


func _spot(look: Dictionary, dice: RandomNumberGenerator, t: float, long: float) -> Array:
	var list: Array = STEP_SEATS if look.job == "sit" else SPOTS + (TRAM_STOP if look.job in ["walk", "pair", "wait"] else [])
	if look.job == "pair":                                           # two need more room than there is by a wall
		list = [[50.2, -2.5, 0.15], [49.0, -3.4, 0.3]]
	for n in 12:
		var s: Array = list[dice.randi() % list.size()]
		var key := "%.1f %.1f" % [s[0], s[1]]
		var free := true
		for q: Array in _taken.get(key, []):
			if t < q[1] + 2.0 and t + long > q[0] - 2.0:
				free = false
		if free:
			_taken.get_or_add(key, []).append([t, t + long])
			return s
	return []


## This walk begins out of sight: how many of its points belong to that end, so that KvPassers can take another end.
func _comes(out: Array, end: String, k: int) -> void:
	out[-1].comes = end
	out[-1].lead = _out_of(end, k).size()


## The same walk from another end.
static func other_end(s: Dictionary, end: String, k: int) -> void:
	var rest: Array = s.way.slice(s.lead)
	s.way = _out_of(end, k)
	s.lead = s.way.size()
	s.way.append_array(rest)
	s.from = _outside(end, k)
	s.comes = end


func _add(out: Array, stage: Dictionary) -> float:
	out.append(stage)
	return stage.minutes


func _walk(out: Array, way: Array, x: float, pace: float, z := 0.0) -> float:
	var long := 0.0
	var was := Vector2(x, z)
	for p: Vector3 in way:
		long += was.distance_to(Vector2(p.x, p.y))
		was = Vector2(p.x, p.y)
	return _add(out, {"kind": "walk", "from": Vector2(x, z), "way": way, "minutes": long / pace / 60.0})


# ---------------------------------------------------------------- the ground

## For each quarter of a metre of the lane: how far to the north and south somebody of this radius can walk.
static func room(plan: KvLanePlan, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var near := []
	for b in plan.blocks:
		if b.hi.z > -2.0 and b.lo.z < 2.0 and b.hi.x > -1.0 and b.lo.x < 121.0:
			near.append(b)
	for i in 485:
		var x := i * 0.25
		var y := plan.street(x)
		var lo := -1.55
		var hi := 1.22
		for b: KvLanePlan.Block in near:
			if b.lo.x - radius > x or b.hi.x + radius < x:
				continue
			var top := b.top(x, clampf(0.0, b.lo.z, b.hi.z))
			if top > y + 0.35 and b.bottom(x, 0.0) < y + 1.9 and not (b.leans() and b.name.contains("strip")) and not b.name.contains("step") and b.name not in ["street", "drain"]:
				if b.hi.z < 0.0:
					lo = maxf(lo, b.hi.z)
				elif b.lo.z > 0.0:
					hi = minf(hi, b.lo.z)
		out.append(Vector2(minf(lo + radius, 0.0), maxf(hi - radius * 0.6, 0.0)))
	return out


## How high the ground is there. On the steps the middle of the slope, so that nobody hops.
static func height(plan: KvLanePlan, x: float, z: float) -> float:
	if x < 0.0:
		return plan.street(0.0) * (1.0 if z < -1.6 or x > -1.0 else 1.0 + clampf(x, -4.2, 0.0) / 4.2)      # one stride across the top step to the quay
	if absf(z) > KvLanePlan.HALF:
		return plan.level(x, z)
	var s0: float = plan.data.step0
	for f in 3:
		var from := s0 + f * 7.1
		if x > from - 0.35 and x < from + 2.8:
			return lerpf(plan.street(from - 0.36), plan.street(from + 2.7), clampf((x - from + 0.35) / 2.8, 0.0, 1.0))
	return plan.street(x)


## Can this eye see that place? Against the blocks of the plan, so a test without physics says the same.
static func open_between(plan: KvLanePlan, eye: Vector3, to: Vector3) -> bool:
	var way := to - eye
	for b in plan.blocks:
		var enter := 0.0
		var leave := 1.0
		var hit := true
		var top := b.hi.y
		if b.leans():
			top = maxf(b.hi.y, b.hi.y + b.dx * (b.hi.x - b.lo.x))
		var lo := b.lo
		var hi := Vector3(b.hi.x, top, b.hi.z)
		for a in 3:
			if absf(way[a]) < 1e-6:
				if eye[a] < lo[a] or eye[a] > hi[a]:
					hit = false
					break
				continue
			var p := (lo[a] - eye[a]) / way[a]
			var q := (hi[a] - eye[a]) / way[a]
			enter = maxf(enter, minf(p, q))
			leave = minf(leave, maxf(p, q))
			if enter > leave:
				hit = false
				break
		if hit and leave > enter + 0.0001:
			return false
	return true
