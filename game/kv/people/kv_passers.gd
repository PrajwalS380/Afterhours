class_name KvPassers
extends Node3D
## Twelve to fifteen strangers in the lane who have nothing to do with any case (K-26): under umbrellas, with sacks, with a
## cart, in pairs, in a doorway until the rain eases. They come from the tram street, the harbour steps and from doors,
## step aside for you, look up at thunder and stand at 3:17.
##   lane.passers.on = true
##   lane.passers.update(dt, minute, eye, you, stopped)     # each picture, the night's own clock
## From NEAR on they're all one drawing (KvPasserFigures). Nearer, they are a real KvBody, dressed the same.

signal stepped(id: String, spot: Vector3, weight: float)

const NEAR := 8.0                        ## m: nearer than this somebody gets a real body
const BACK := 9.2
const FADE := 0.30                       ## s from one to the other, dot by dot
const BODIES := [2, 3, 4]                ## real bodies at once: weak, middle, strong phone
const LOOK_AHEAD := 5.0
const HIDES := 0.8                       ## s somebody may stand between you and a neighbour before they make way
const FAR := Vector2(-999, -999)
const HALF_BODY := 0.26

class One:
	var k := 0
	var look := {}
	var stage := 0
	var left := 0.0                      ## minutes of a standing stage that are left
	var late := 0.0                      ## minutes behind their own plan
	var next := 0                        ## number of the point they walk to
	var at := Vector2.ZERO               ## x, z
	var y := 0.0
	var v := Vector2.ZERO
	var yaw := 0.0
	var walked := 0.0
	var out := true                      ## not here
	var want := 0.0                      ## the z they'd like
	var shift := Vector2.ZERO            ## a step out of somebody's way while waiting
	var shift_s := 0.0
	var think := 0.0
	var hides := 0.0
	var hold := 0.0                      ## s they've been stopped by somebody
	var r := HALF_BODY
	var side := 0.4                      ## how far from the middle they like to walk
	var rest := 0.0                      ## 0 walks … 1 stands
	var sit := 0.0
	var up := 0.0                        ## looks to the sky
	var up_s := 0.0
	var turn := -1.0                     ## 0…1: walks the cart round
	var seg := Vector2.ZERO              ## where this straight piece of the way began
	var mid := Vector2.ZERO
	var goal := Vector2.ZERO
	var body: KvBody
	var things: Array[Node3D] = []
	var shown := 1.0                     ## of the light figure
	var near := PackedInt32Array()       ## circles near them
	var off := 0.0                       ## m to their right of the middle of two
	var flee := 0.0                      ## out of somebody's sight: to this line across the lane,
	var flee_s := 0.0                    ## for so long
	var seen := Vector2.INF              ## where they are drawn
	var owed := 0.0                      ## s and minutes since they last thought
	var owed_min := 0.0
	var asks := 0.0                      ## s until they look again whether somebody would see them come

var on := false:
	set(v):
		on = v
		visible = v
var lane: KvLane
var folk: KvFolk                         ## neighbours, to walk round them and not to hide them
var others := Callable()                 ## → [Vector3]: more people, e.g. those of a shared night
var ground := Callable()                 ## for the feet of a real body, as KvFolk.ground
var plan: KvPasserPlan
var people: Array[One] = []
var figures := KvPasserFigures.new()
var seed_ := 1
var most := 3                            ## real bodies at once
var wet := 0.8
var minute := -1.0
var _room := PackedVector2Array()
var _wide := PackedVector2Array()        ## room for the cart
var _air: Environment
var _moon: DirectionalLight3D
var _light_in := 0.0
var _still := 0.0
var _thunder := -1.0
var _pos := PackedVector2Array()         ## circles: _gather
var _vel := PackedVector2Array()
var _rad := PackedFloat32Array()
var _many := 0
var _pair := -1
var _beat := 0
var _others: Array[Vector3] = []         ## where the neighbours are in this picture
var _seen := []                          ## heads you could be looking at,
var _hid := {}                           ## which neighbour is hidden, and for how long
var _saw := -1                           ## and in which picture that was
var _went := {}                          ## id → [place, speed]


func setup(l: KvLane) -> void:
	lane = l
	name = "Passers"
	most = BODIES[clampi(Graphics.tier, 0, 2)]
	_room = KvPasserPlan.room(lane.plan, 0.30)
	_wide = KvPasserPlan.room(lane.plan, 0.62)
	add_child(figures)
	visible = on
	new_night(seed_)


func sky(air: Environment, moon: DirectionalLight3D) -> void:
	_air = air
	_moon = moon


func new_night(with: int) -> void:
	seed_ = with
	plan = KvPasserPlan.new(with)
	for o in people:
		_unbody(o)
	people.clear()
	for k in KvPasserLook.ALL.size():
		var o := One.new()
		o.k = k
		o.look = KvPasserLook.ALL[k]
		o.side = 0.25 + 0.5 * fposmod(hash([with, k]) / 977.0, 1.0)
		o.walked = k * 0.37
		o.off = o.look.get("side", 0.0)
		o.r = 0.52 if o.look.job == "pair" else 0.34 if str(o.look.load).begins_with("umbrella_") else HALF_BODY
		people.append(o)
		if o.look.has("side") and not o.look.has("under"):
			_pair = k + 1
	minute = -1.0


## Lightning that far away: the thunder comes three seconds later for each kilometre, and heads go up.
func thunder(km: float) -> void:
	_thunder = km * 3.0


# ---------------------------------------------------------------- the clock

func update(dt: float, now: float, eye: Vector3, you: Vector3, stopped := false) -> void:
	if not on or lane == null:
		return
	if minute < 0.0 or absf(now - minute) > 0.25:                    # a new night, or the clock jumped: be there
		for o in people:
			_be_there(o, now)
		for i in 80:
			_gather(you)
			for o in people:
				_around(o)
				_apart(o)
				o.seen = o.at
	var gone := now - minute if minute >= 0.0 and absf(now - minute) <= 0.25 else 0.0
	minute = now
	_still = _still + dt if stopped else 0.0
	if _still > 0.45:                                                # 3:17: every foot is down. Nothing moves
		_draw(0.0, eye)
		return
	if stopped:
		gone = 0.0
	if _thunder >= 0.0:
		_thunder -= dt
		if _thunder < 0.0:
			for o in people:
				o.up_s = 0.0 if fposmod(hash([o.k, roundi(minute * 10.0)]) / 991.0, 1.0) < 0.25 else 2.2 + 0.1 * (o.k % 7)
	_beat += 1
	_gather(you, dt)
	if _beat % 6 == 0 and not stopped:
		_clear_view(dt * 6.0, eye)
	for o in people:
		o.flee_s -= dt
		if o.look.has("under"):
			continue
		o.owed += dt                                                 # who is far away thinks every third picture, and glides between
		o.owed_min += gone
		var later := (_beat + o.k) % 3 if Vector2(eye.x, eye.z).distance_to(o.at) > 18.0 and not stopped and _free_way(o) else 0
		if later != 0:
			_glide(o, dt, 4 - later)
			continue
		var before := o.at
		_live(o, o.owed, o.owed_min, eye, you, stopped)
		if o.at.distance_squared_to(before) > 1.0:
			o.seen = o.at
		_glide(o, dt, 3 if o.owed > dt * 1.5 else 1)
		o.owed = 0.0
		o.owed_min = 0.0
	for o in people:
		if o.look.has("under"):
			_beside(o, people[_find(o.look.under)], dt)
	_draw(dt, eye)


## Round corners, in doors and next to somebody every step counts.
func _free_way(o: One) -> bool:
	if o.out:
		return true
	return o.at.x > 2.0 and o.at.x < 118.0 and absf(o.at.y) < 1.45 and o.at.distance_squared_to(o.goal) > 2.0 and o.at.distance_squared_to(o.seg) > 2.0 and o.hold <= 0.0


## What is seen follows where they are, within that many pictures, and never quicker than a person.
func _glide(o: One, dt: float, pictures: int) -> void:
	var lag := o.at - o.seen
	if lag.length_squared() > 1.0:
		o.seen = o.at
	else:
		o.seen += (lag / pictures).limit_length(2.6 * dt)


func _find(id: String) -> int:
	for k in KvPasserLook.ALL.size():
		if KvPasserLook.ALL[k].id == id:
			return k
	return -1


## Where they'd be at this minute if nobody had been in their way.
func _be_there(o: One, now: float) -> void:
	_unbody(o)
	o.late = 0.0
	o.hold = 0.0
	o.shift = Vector2.ZERO
	o.turn = -1.0
	o.rest = 0.0
	o.sit = 0.0
	o.v = Vector2.ZERO
	if o.look.has("under"):
		return
	var list: Array = plan.stages[o.k]
	var t: float = plan.starts[o.k]
	o.stage = 0
	while o.stage < list.size() - 1 and t + list[o.stage].minutes <= now:
		t += list[o.stage].minutes
		o.stage += 1
	_begin(o)
	var s: Dictionary = list[o.stage]
	var into := maxf(now - t, 0.0)
	match str(s.kind):
		"walk":
			var way := into * 60.0 * float(o.look.pace)
			o.at = s.from
			while o.next < s.way.size():
				var p := Vector2(s.way[o.next].x, s.way[o.next].y)
				var part := o.at.distance_to(p)
				if way < part:
					var d := (p - o.at).normalized()
					o.at += d * way
					o.yaw = atan2(d.x, d.y)
					if s.way[o.next].z > 0.5:
						o.at.y = _hold(o, o.at.x, _like(o, signf(d.x)))
					break
				way -= part
				o.at = p
				o.next += 1
		"turn":
			o.turn = clampf(into / float(s.minutes), 0.0, 1.0)
			_round(o)
		_:
			o.at = s.at
			o.yaw = s.get("yaw", 0.0)
			o.left = s.minutes - into
			o.rest = 1.0
			o.sit = 1.0 if s.kind == "sit" else 0.0
	o.want = o.at.y
	o.y = KvPasserPlan.height(lane.plan, o.at.x, o.at.y)


func _begin(o: One) -> void:
	var s: Dictionary = plan.stages[o.k][o.stage]
	o.next = 0
	o.left = s.minutes
	o.out = s.kind == "out"
	o.shift = Vector2.ZERO
	o.shift_s = 0.0
	o.seg = s.get("from", o.at)
	if s.kind == "turn":
		o.mid = s.at + Vector2(sin(s.yaw), cos(s.yaw)) * KvPasserPlan.WHEELS
		o.turn = 0.0


func _on(o: One) -> void:
	if o.stage < plan.stages[o.k].size() - 1:
		o.stage += 1
		_begin(o)


# ---------------------------------------------------------------- one of them

func _live(o: One, dt: float, gone: float, eye: Vector3, you: Vector3, stopped: bool) -> void:
	var s: Dictionary = plan.stages[o.k][o.stage]
	var was := o.at
	var to := Vector2.ZERO                                           # the speed they want
	var face := INF
	match str(s.kind):
		"out":
			o.left -= gone * (1.0 if o.late <= 0.0 else 2.0)
			o.late = maxf(o.late - gone, 0.0)
			if o.left <= 0.0:
				o.asks -= dt
				if o.asks <= 0.0:
					o.asks = 0.5
					if unseen(s.at, eye) and not _pos_near(s.at, 0.9):
						_on(o)
						o.at = s.at
						o.y = KvPasserPlan.height(lane.plan, o.at.x, o.at.y)
						o.want = o.at.y
						o.v = Vector2.ZERO
						o.rest = 0.0
						o.shown = 1.0
					elif o.late > 0.15:
						_other_end(o, eye)
				o.late += gone
			return
		"stand", "sit":
			o.left -= gone * (1.0 if o.late <= 0.05 else 1.6)
			o.late = maxf(o.late - gone * 0.6, 0.0)
			face = s.yaw
			if o.left <= 0.0 and o.sit <= 0.0 and not stopped and _may_leave(o, dt):
				_on(o)
			elif s.kind == "stand":
				to = _make_way(o, s, dt, eye, you)
			o.sit = move_toward(o.sit, 1.0 if s.kind == "sit" and o.left > 0.0 else 0.0, dt / 1.1)
		"turn":
			if not stopped and _clear_round(o, you):
				o.turn += dt / 60.0 / float(s.minutes)
				_round(o)
				o.walked += dt / 60.0 / float(s.minutes) * KvPasserPlan.WHEELS * absf(s.by)
			if o.turn >= 1.0:
				o.turn = -1.0
				_on(o)
			o.rest = move_toward(o.rest, 0.0, dt * 3.0)
			o.y = KvPasserPlan.height(lane.plan, o.at.x, o.at.y)
			return
		"walk":
			if o.next >= s.way.size():
				if plan.stages[o.k][o.stage + 1].kind == "out" and not unseen(o.at, eye):
					o.late += gone                                   # inside a door, or behind a corner, until nobody looks
				else:
					_on(o)
			else:
				to = _go(o, s, dt, eye)
				if to.length() < 0.3:
					o.late += gone
				elif o.late > 0.02:
					to *= 1.12
					o.late = maxf(o.late - gone * 0.12, 0.0)
	if o.hold > 6.0 and s.kind == "walk" and o.look.load != "cart" and (int(minute * 20.0) + o.k * 2) % 5 < 2:
		to = (o.seg - o.at).limit_length(0.5)                        # stuck: every one of them steps back in turn
	if o.flee_s > 0.0 and s.kind in ["walk", "stand"] and absf(o.at.y) < 1.5:
		to = Vector2(to.x * 0.6, clampf((o.flee - o.at.y) * 4.0, -1.5, 1.5))
	if stopped:
		to = Vector2.ZERO
	o.up_s = maxf(o.up_s - dt, 0.0)
	o.up = move_toward(o.up, 1.0 if o.up_s > 0.0 else 0.0, dt * 2.5)
	if o.up_s > 0.0 and s.kind == "walk" and o.look.load != "cart":
		to *= 0.45                                                   # nobody walks on as if nothing were
	if o.look.load == "cart" and _beside_cart(o, to):
		to = Vector2.ZERO
		o.v = to
	o.v = o.v.move_toward(to, dt * (2.4 if not stopped else 5.0))
	o.at += o.v * dt
	_apart(o, dt)
	if o.at.x > 0.5 and o.at.x < 119.5 and absf(was.y) < 1.45 and (s.kind != "walk" or absf(o.goal.y) < 1.45):
		o.at.y = move_toward(o.at.y, clampf(o.at.y, -1.32, 1.10), 0.05)                         # the house fronts
	o.at = was + (o.at - was).limit_length(2.1 * dt)                 # nobody runs
	var fast := (o.at - was).length() / maxf(dt, 0.0001)
	o.walked += minf(fast, 2.0) * dt
	o.rest = move_toward(o.rest, 1.0 - smoothstep(0.12, 0.5, fast), dt * 3.5)
	if fast > 0.25 and o.v.length() > 0.2:
		face = atan2(o.v.x, o.v.y)
	if face != INF:
		o.yaw = rotate_toward(o.yaw, face, dt * (1.2 if o.look.load == "cart" else 1.7 if o.look.job == "pair" else 3.2))
	o.y = lerpf(o.y, KvPasserPlan.height(lane.plan, o.at.x, o.at.y), 1.0 - exp(-10.0 * dt))


## Their side of the lane: everybody keeps left, as the neighbours do.
func _like(o: One, way: float) -> float:
	return (0.18 if o.look.load == "cart" else o.side) * (-1.0 if way > 0.0 else 1.0)


func _hold(o: One, x: float, z: float) -> float:
	var list := _wide if o.look.load == "cart" or o.look.job == "pair" else _room
	var ahead := x + (1.4 * signf(sin(o.yaw)) if o.look.load == "cart" else 0.0)
	var a := list[clampi(roundi(x * 4.0), 0, list.size() - 1)]
	var b := list[clampi(roundi(ahead * 4.0), 0, list.size() - 1)]
	return clampf(z, maxf(a.x, b.x), minf(a.y, b.y))


func _go(o: One, s: Dictionary, dt: float, eye: Vector3) -> Vector2:
	var p: Vector3 = s.way[o.next]
	var pace: float = o.look.pace
	var goal := Vector2(p.x, p.y)
	o.goal = goal
	var gap := goal - o.at
	if p.z < 0.5 or absf(gap.x) < 0.7:                               # straight there
		if gap.length() < 0.10 or (p.z > 0.5 and absf(gap.x) < 0.12 and o.next < s.way.size() - 1):
			o.next += 1
			o.seg = goal
			if o.next == s.way.size() - 2 and absf(goal.y) < 1.5 and s.way[o.next].y < -1.6 and s.way[o.next].x < 119.0 and s.way[o.next].x > 0.0:
				_full_house(o, s)
			return o.v
		o.think -= dt
		if o.think <= 0.0:
			o.think = 0.22
			_around(o)
		var stop := _stopped_by(o, gap.normalized(), 0.76)           # in a door or round a corner people make themselves thin
		o.hold = o.hold + dt if stop < 0.5 else maxf(o.hold - dt, 0.0)
		if o.hold > 1.0 and o.next == s.way.size() - 1 and gap.length() < 2.0 and plan.stages[o.k][mini(o.stage + 1, plan.stages[o.k].size() - 1)].kind == "out":
			o.next += 1                                              # somebody stands there already: here is as good
			return Vector2.ZERO
		if o.hold > 2.0 and absf((o.at - o.seg).cross((goal - o.seg).normalized())) < 0.12:       # face to face in a door: both a bit to their left
			return Vector2(gap.y, -gap.x).normalized() * 0.4 + gap.normalized() * 0.2
		return gap.normalized() * minf(pace, 0.35 + gap.length() * 1.6 if o.next == s.way.size() - 1 else pace) * stop
	var way := signf(gap.x)
	o.think -= dt
	if o.think <= 0.0:
		o.think = 0.18 + 0.01 * o.k
		o.want = _choose(o, way, goal.y if absf(gap.x) < 3.0 else _like(o, way), eye)
	var stop := _stopped_by(o, Vector2(way, 0))
	o.hold = o.hold + dt if stop < 1.0 else 0.0
	var quick := 0.65 if absf(_pos[0].x - o.at.x) > 2.6 and o.hides <= 0.0 else 1.5       # you're right there: a quick step
	var across := clampf((o.want - o.at.y) * 2.6, -quick, quick)
	if o.look.load == "cart":
		across = clampf(across, -0.24, 0.24) * maxf(stop, 0.5)
	return Vector2(way * pace * stop, across)


## Everybody as circles, once for each picture: you, each stranger, the two halves of the cart, neighbours, others.
func _gather(you: Vector3, dt := 0.0) -> void:
	_pos.clear()
	_vel.clear()
	_rad.clear()
	var v := _speed("you", Vector2(you.x, you.z), dt)
	_circle(Vector2(you.x, you.z) + v * 0.15, v, 0.42)
	var cart: One
	for q in people:
		_circle(FAR if q.out or q.look.has("under") else q.at, q.v, q.r)
		if q.look.load == "cart":
			cart = q
	var f := Vector2(sin(cart.yaw), cos(cart.yaw))
	for m in [1.15, 2.05]:
		_circle(FAR if cart.out else cart.at + f * m, cart.v, 0.66)
	_others.clear()
	if folk:
		for id: String in folk.bodies:
			var p := folk.at(id)
			_others.append(p)
			v = _speed(id, Vector2(p.x, p.z), dt)
			_circle(Vector2(p.x, p.z) + v * 0.15, v, 0.30)
	if others.is_valid():
		for p: Vector3 in others.call():
			_circle(Vector2(p.x, p.z), Vector2.ZERO, 0.42)
	if _pos.size() != _many:                                         # somebody came or went: the lists below count anew
		_many = _pos.size()
		for o in people:
			o.think = 0.0


## How fast somebody goes who isn't ours.
func _speed(id: String, at: Vector2, dt: float) -> Vector2:
	var q: Array = _went.get_or_add(id, [at, Vector2.ZERO])
	if dt > 0.0:
		var v: Vector2 = (at - q[0]) / dt
		q[1] = (q[1] as Vector2).lerp(v if v.length() < 8.0 else Vector2.ZERO, 1.0 - exp(-12.0 * dt))
	q[0] = at
	return q[1]


func _circle(at: Vector2, v: Vector2, r: float) -> void:
	_pos.append(at)
	_vel.append(v)
	_rad.append(r)


## Whom this one has to think of for the next quarter of a second: numbers of circles.
func _around(o: One) -> void:
	o.near.clear()
	var own := 1 + o.k
	var cart: bool = o.look.load == "cart"
	var n := 1 + people.size()
	for i in _pos.size():
		if i != own and not (cart and (i == n or i == n + 1)) and absf(_pos[i].x - o.at.x) < LOOK_AHEAD + (8.0 if cart else 1.0) and absf(_pos[i].y - o.at.y) < 7.0:
			o.near.append(i)


## The best line across the lane for the next metres.
func _choose(o: One, way: float, like: float, eye: Vector3) -> float:
	_around(o)
	var own := maxf(o.r, 0.62 if o.look.load == "cart" else 0.0)
	var least := INF
	var best := o.at.y
	var horizon := 12.0 if o.look.load == "cart" else 4.0              # s
	var middle := 1.1 if o.look.load == "cart" else 0.0
	var seen := _sight(eye)
	var hides := seen.any(func(to: Vector3) -> bool: return _covers(o.at, o, eye, to))
	o.hides = o.hides + 0.2 if hides else 0.0
	for i in 11:
		var z := lerpf(-1.3, 1.1, i / 10.0)
		if _hold(o, o.at.x + way * 1.0, z) != z or _hold(o, o.at.x + way * 0.25, z) != z:
			continue
		var cost := absf(z - like) + 0.5 * absf(z - o.at.y)
		for q in o.near:
			var dx: float = (_pos[q].x - o.at.x) * way
			var need: float = own + _rad[q] + 0.10
			var by := need - absf(z - _pos[q].y - _vel[q].y * 0.5)
			if by <= 0.0:
				continue
			var closing: float = float(o.look.pace) - _vel[q].x * way     # also somebody quicker, from behind
			var when := 0.0
			if absf(dx - middle) > need + middle:
				when = dx / closing if absf(closing) > 0.1 else -1.0
				if when < 0.0 or when > horizon:
					continue
			cost += (1.5 + by * 6.0) * (1.4 - when / horizon)
			if q == 0 and absf(dx) < 1.8 and (z - _pos[0].y) * (o.at.y - _pos[0].y) < 0.0:
				cost += 6.0                                          # not across right before you
		for to: Vector3 in seen:
			var there := Vector2(o.at.x + way * 0.5, z)
			if _covers(there, o, eye, to, 0.30 if o.look.job == "pair" else 0.16):      # wholly before a head costs more than just at its edge
				cost += (4.0 + o.hides * 8.0) * (1.0 if _covers(there, o, eye, to, 0.05) else 0.4)
		if cost < least:
			least = cost
			best = z
	return best


## 1 = go on, 0 = somebody stands right before them.
func _stopped_by(o: One, way: Vector2, thin := 1.0) -> float:
	if o.hold > 9.0:
		thin = 0.45
	var free := 1.0
	var front := 2.35 if o.look.load == "cart" else 0.0
	var own := 0.60 if o.look.load == "cart" else o.r
	for q in o.near:
		var d: Vector2 = _pos[q] - o.at
		var ahead := d.dot(way)
		if ahead <= 0.0:
			continue
		var aside := absf(d.cross(way))
		var gap: float = ahead - front - _rad[q] - o.r
		if aside < (own + _rad[q]) * thin - 0.02 and gap < 0.9 and _vel[q].dot(way) < float(o.look.pace) * 0.9:
			free = minf(free, clampf(gap / 0.7, 0.0, 1.0))
	return free


## Who waits by a wall takes a step aside for you, and doesn't stand before a neighbour you look at.
func _make_way(o: One, s: Dictionary, dt: float, eye: Vector3, you: Vector3) -> Vector2:
	var home: Vector2 = s.at
	if o.look.load == "cart":
		return Vector2.ZERO
	o.think -= dt
	if o.think <= 0.0:
		o.think = 0.2
		_around(o)
		var p := Vector2(you.x, you.z)
		var close := p.distance_to(o.at) < 0.42 + o.r + 0.25 and absf(you.y - o.y) < 2.0
		var hidden := false
		var aside := false
		for to: Vector3 in _sight(eye):
			if _covers(o.at, o, eye, to):
				hidden = true
				if o.hides > HIDES * 0.3 and not aside:
					aside = true
					_step_aside(o, home, eye)
		o.hides = o.hides + 0.2 if hidden else 0.0
		if close:
			var away := (o.at - p).normalized()
			o.shift = _inside(o, home + Vector2(signf(away.x if absf(away.x) > 0.05 else 1.0) * 0.8, 0.0), home) - home
			o.shift_s = 2.5
	o.shift_s -= dt
	if o.shift_s <= 0.0:
		o.shift = Vector2.ZERO
	var gap := home + o.shift - o.at
	if gap.length() < 0.06:
		return Vector2.ZERO
	return gap.normalized() * minf(0.95, 0.2 + gap.length() * 2.0) * _stopped_by(o, gap.normalized())


## The nearest place from which they hide nobody, or as few as can be.
func _step_aside(o: One, home: Vector2, eye: Vector3) -> void:
	var seen := _sight(eye)
	var least := 99.0
	for far: float in [0.0, 0.45, 0.75, 1.05, 1.4, 1.8]:
		for w in (8 if far > 0.0 else 1):
			var p := _inside(o, home + Vector2.from_angle(w * PI / 4) * far, home)
			var cost := far * 0.2 + float(seen.filter(func(to: Vector3) -> bool: return _covers(p, o, eye, to, 0.14)).size())
			if cost < least:
				least = cost
				o.shift = p - home
				o.shift_s = 3.0


func _inside(o: One, p: Vector2, home: Vector2) -> Vector2:
	return p if home.x > 120.0 or home.y < -1.6 else Vector2(p.x, minf(home.y, _hold(o, p.x, p.y)) if home.y < 0.0 and p.y < home.y else _hold(o, p.x, p.y) if absf(p.y) < absf(home.y) else home.y)


## Neighbours you could be looking at: heads within 30 m.
func _sight(eye: Vector3) -> Array:
	if _saw == _beat:
		return _seen
	_saw = _beat
	_seen = []
	for p: Vector3 in _others:
		var far := Vector2(p.x - eye.x, p.z - eye.z).length()
		# who is indoors isn't seen along the lane, who is in the pump court is
		if far < 30.0 and far > 2.0 and (absf(p.z) < 1.7 or absf(p.x - eye.x) < 6.0 or p.z < 0.0 and p.x > 36.0 and p.x < 52.0):
			_seen.append(p + Vector3.UP * 1.45)
	return _seen


## One after the other they can hide a neighbour for long, though none of them does alone. After a second whoever is in
## the way takes a quick step out of it.
func _clear_view(dt: float, eye: Vector3) -> void:
	_sight(eye)
	for i in _others.size():
		var head := _others[i] + Vector3.UP * 1.45
		var who := []
		if head in _seen:
			for o in people:
				if not o.out and not o.look.has("under") and _covers(o.at, o, eye, head, 0.05):
					who.append(o)
		_hid[i] = float(_hid.get(i, 0.0)) + dt if not who.is_empty() else 0.0
		if _hid[i] < 0.9:
			continue
		for o: One in who:
			if o.look.load == "cart":
				continue
			var k := (o.at.x - eye.x) / (head.x - eye.x) if absf(head.x - eye.x) > 0.5 else 0.5
			var line := lerpf(eye.z, head.z, clampf(k, 0.0, 1.0))
			var wide := (0.55 if o.look.job == "pair" else 0.30) + 0.12
			var best := INF
			for z: float in [line - wide, line + wide]:
				if absf(_hold(o, o.at.x, z) - z) < 0.06 and absf(z - o.at.y) < absf(best - o.at.y):
					best = z
			if best == INF:                                          # no room for that: as far from it as there is
				var a := _hold(o, o.at.x, -2.0)
				var b := _hold(o, o.at.x, 2.0)
				best = a if absf(a - line) > absf(b - line) else b
			o.flee = best
			o.flee_s = 0.7


## Does somebody standing there hide that head from this eye?
func _covers(at: Vector2, o: One, eye: Vector3, head: Vector3, more := 0.0) -> bool:
	var line := Vector2(head.x - eye.x, head.z - eye.z)
	var long := line.length()
	var d := at - Vector2(eye.x, eye.z)
	var along := d.dot(line) / long
	if along < 0.4 or along > long - 0.3 or absf(d.cross(line) / long) > (0.55 if o.look.job == "pair" else 0.30) + more:
		return false
	var h := lerpf(eye.y, head.y, along / long) - o.y
	return h > 0.0 and h < (0.95 if o.sit > 0.5 else 1.75)


## Nobody walks through you or through another, whatever they had in mind.
func _apart(o: One, dt := 1.0 / 30.0) -> void:
	if o.look.load == "cart" or o.sit > 0.0 or o.look.has("under"):
		return
	var push := Vector2.ZERO
	var most_ := 1.35 * dt
	var x := 0.0
	var tight := o.at.x < 0.5 or o.at.x > 119.5 or absf(o.at.y) > 1.6
	for q in o.near:
		var need: float = o.r + minf(_rad[q], 0.34 if _rad[q] < 0.6 else 0.62) - 0.06
		var d: Vector2 = o.at - _pos[q]
		var far := d.length()
		if tight:
			need *= 0.92 if o.look.job == "pair" or q == _pair else 0.76
		elif o.hold > 9.0 and q > 0:                                  # a knot of people: they squeeze through
			need *= 0.7
		if far < need:
			if far > 0.01:                                           # and no step more towards them
				o.v += d / far * maxf(-o.v.dot(d / far), 0.0)
			push += (d / far if far > 0.01 else Vector2(0, 1)) * (need - far)
			if need - far > 0.05:
				x += signf(d.x if absf(d.x) > 0.02 else sin(o.yaw) + 0.01)
			if q == 0:
				most_ = 2.1 * dt                                         # from you they start back
	if push == Vector2.ZERO:
		return
	var to := o.at + push.limit_length(most_)
	if o.at.x > 0.5 and o.at.x < 119.5 and absf(_hold(o, o.at.x, o.at.y) - o.at.y) < 0.002:
		var z := _hold(o, to.x, to.y)
		if absf(z - to.y) > 0.004 and x != 0.0:                      # the wall is behind them: along it
			to.x = o.at.x + signf(x) * most_
		to.y = _hold(o, to.x, z)
	elif o.at.x > 0.5 and o.at.x < 119.5 and absf(o.at.y) < 1.45:    # by the wall already: no further
		to.y = o.at.y if absf(to.y) > absf(o.at.y) else to.y
	elif plan.stages[o.k][o.stage].kind == "walk":                  # in a door or round a corner there is no room to give
		var along := (o.goal - o.seg).normalized()
		var side := (to - o.seg).cross(along)
		var give := 0.35 if o.at.x > 119.8 else 0.10
		to += Vector2(-along.y, along.x) * (side - clampf(side, -give, give))
	o.at = o.at + (to - o.at).limit_length(most_)
	var d := o.at - _pos[0]
	if d.length() < 0.36 and d.length() > 0.001:                     # never through you
		to = o.at + d.normalized() * minf(0.36 - d.length(), 1.8 * dt)
		if absf(to.y) < 1.2 or absf(o.at.y) > 1.5:
			o.at = to


func _round(o: One) -> void:
	var s: Dictionary = plan.stages[o.k][o.stage]
	var a: float = s.yaw + s.by * smoothstep(0.0, 1.0, clampf(o.turn, 0.0, 1.0))
	o.yaw = wrapf(a, -PI, PI)
	o.at = o.mid - Vector2(sin(a), cos(a)) * KvPasserPlan.WHEELS


## The cart leaves when no neighbour will meet it: there isn't room for both. After a quarter of an hour it goes anyway.
func _may_leave(o: One, dt: float) -> bool:
	if o.look.load != "cart":
		return true
	o.asks -= dt
	if o.asks > 0.0:
		return false
	o.asks = 1.5
	o.hold += 1.5
	var low := o.at.x < 20.0
	if o.at.y > -2.7 and not low or o.hold > 900.0 or plan.meets(minute, o.at if low else KvPasserPlan.COURT, KvPasserPlan.COURT if low else KvPasserPlan.CART_LOW, o.look.pace) == 0:
		o.hold = 0.0
		return true
	return false


## Does the man with the cart push into somebody beside him?
func _beside_cart(o: One, to: Vector2) -> bool:
	for q in o.near:
		var d := _pos[q] - o.at
		if d.length() < 0.5 and d.dot(to) > 0.0:
			return true
	return false


func _clear_round(o: One, you: Vector3) -> bool:
	return o.mid.distance_to(Vector2(you.x, you.z)) > 2.1


## The small one of the pair, half a step beside, under the same cloth.
func _beside(o: One, q: One, dt: float) -> void:
	o.shown = 1.0 if o.out and not q.out else o.shown
	o.out = q.out
	o.at = q.at
	o.seen = q.seen
	o.y = q.y
	o.yaw = q.yaw
	o.v = q.v
	o.walked += minf(q.v.length(), 2.0) * dt
	o.rest = q.rest
	o.up = q.up


# ---------------------------------------------------------------- seen or not

## Nobody comes or goes where you could see it: 25 m away, and out of the picture or behind something.
func unseen(at: Vector2, eye: Vector3) -> bool:
	var y := KvPasserPlan.height(lane.plan, at.x, at.y)
	if Vector2(eye.x, eye.z).distance_to(at) < KvPasserPlan.FULL:
		return false
	for h in [0.3, 1.2, 2.3]:
		if KvPasserPlan.open_between(lane.plan, eye, Vector3(at.x, y + h, at.y)):
			return false
	return true


## You stand where they'd have come from: they come from another side tonight.
func _other_end(o: One, eye: Vector3) -> void:
	var list: Array = plan.stages[o.k]
	if o.stage + 1 >= list.size() or not list[o.stage + 1].has("comes"):
		return
	for end: String in ["harbour", "tram"]:
		var at := KvPasserPlan._outside(end, o.k)
		if end != list[o.stage + 1].comes and unseen(at, eye) and not _pos_near(at, 0.9):
			KvPasserPlan.other_end(list[o.stage + 1], end, o.k)
			list[o.stage].at = at
			o.asks = 0.0
			return


## You stay near that door and nobody inside can leave unseen: two there are enough, the next one goes on up the lane.
func _full_house(o: One, s: Dictionary) -> void:
	var there := people.filter(func(q: One) -> bool: return q != o and not q.out and q.at.y < -1.7 and absf(q.at.x - s.way[-1].x) < 4.0).size()
	if there < 2:
		return
	s.way = KvPasserPlan._into("tram", o.k)
	o.next = 0
	plan.stages[o.k][o.stage + 1].at = KvPasserPlan._outside("tram", o.k)


func _pos_near(at: Vector2, far: float) -> bool:
	for p in _pos:
		if p.distance_squared_to(at) < far * far:
			return true
	return false


## Who is in the lane now: for whoever has to walk round them, and for tests.
func here() -> Array:
	return people.filter(func(o: One) -> bool: return not o.out)


func place_of(o: One) -> Vector3:
	var p := spot_of(o)
	return Vector3(p.x, o.y, p.y)


## Where they stand, x and z. The two under one umbrella share a middle.
static func spot_of(o: One) -> Vector2:
	var at := o.seen if o.seen != Vector2.INF else o.at
	return at if o.off == 0.0 else at + Vector2(-cos(o.yaw), sin(o.yaw)) * o.off


## Real bodies near you, whose feet darken the wet ground.
func feet() -> Array:
	return people.filter(func(o: One) -> bool: return o.body != null).map(func(o: One) -> Vector3: return place_of(o))


# ---------------------------------------------------------------- the picture

func _draw(dt: float, eye: Vector3) -> void:
	if not is_inside_tree():                                         # a simulation: nobody looks
		return
	var cam := get_viewport().get_camera_3d()
	var front := -cam.global_basis.z if cam else Vector3.ZERO
	if _still <= 0.45:
		_choose_bodies(eye)
	figures.begin()
	for o in people:
		if o.out:
			_unbody(o)
			continue
		var at := place_of(o)
		if o.body:
			o.shown = move_toward(o.shown, 0.0, dt / FADE)
			if dt > 0.0:
				_move_body(o, dt, eye)
		else:
			o.shown = move_toward(o.shown, 1.0, dt / FADE)
		if o.shown <= 0.0 or (cam and (at + Vector3.UP - eye).dot(front) < -2.5):
			continue
		_figure(o, at)
	figures.end()
	_light_in -= dt
	if _light_in <= 0.0 and lane.lights:
		_light_in = 0.1
		figures.light(lane.lights.lamps, _air, _moon)
		figures.skin.set_shader_parameter("wet", wet)


func _figure(o: One, at: Vector3) -> void:
	var basis_ := Basis(Vector3.UP, o.yaw)
	var walk := KvPasserFigures.line(o.k, o.walked)
	if o.sit > 0.0:
		figures.person(o.k, Transform3D(basis_, at), KvPasserFigures.STAND, KvPasserFigures.SIT, smoothstep(0.0, 1.0, o.sit), o.shown)
	elif o.up > 0.0 and o.rest > 0.5:
		figures.person(o.k, Transform3D(basis_, at), KvPasserFigures.STAND, KvPasserFigures.LOOK_UP, smoothstep(0.0, 1.0, o.up), o.shown)
	else:
		figures.person(o.k, Transform3D(basis_, at), walk, KvPasserFigures.STAND, smoothstep(0.0, 1.0, o.rest), o.shown)


## The nearest few become real people, one each time so that nothing jerks.
func _choose_bodies(eye: Vector3) -> void:
	var by := []
	for o in people:
		if not o.out:
			var far := place_of(o).distance_to(eye + Vector3.DOWN * 1.0)
			if far < (BACK if o.body else NEAR):
				by.append([far - (0.8 if o.body else 0.0), o.k])
	by.sort()
	var want := {}
	for i in mini(by.size(), most):
		want[by[i][1]] = true
	for o in people:
		if o.body and not want.has(o.k):
			_unbody(o)
	for k: int in want:
		if people[k].body == null:
			_embody(people[k])
			return


func _embody(o: One) -> void:
	var b := KvBody.new()
	b.who = o.look.body
	if ground.is_valid():
		b.steps.ground = ground
	add_child(b)
	KvPasserLook.dress(b, o.look)
	b.place(place_of(o), o.yaw)
	b.steps.phase = fposmod(o.walked / float(KvPasserFigures.told().strides[o.k]), 1.0)
	b.sit = o.sit
	var id: String = o.look.id
	b.steps.stepped.connect(func(_f: int, spot: Vector3, weight: float) -> void: stepped.emit(id, spot, weight))
	o.body = b
	for what: String in KvPasserLook.carried(o.look):
		var t := KvPasserThing.make(what)
		b.add_child(t)
		t.set_meta("what", what)
		o.things.append(t)
	_move_body(o, 1.0 / 60.0, Vector3.INF)


func _unbody(o: One) -> void:
	if o.body == null:
		return
	o.walked = o.body.steps.phase * float(KvPasserFigures.told().strides[o.k])
	o.body.queue_free()
	o.body = null
	o.things.clear()


func _move_body(o: One, dt: float, eye: Vector3) -> void:
	var b := o.body
	b.set_wet(wet)
	b.sit = o.sit
	var at := place_of(o)
	b.look_at_point = at + Vector3(sin(o.yaw) * 12.0, 14.0, cos(o.yaw) * 12.0) if o.up > 0.3 else eye if eye != Vector3.INF and at.distance_to(eye) < 4.0 else Vector3.INF
	KvPasserLook.hold(b, o.look)
	b.move(dt, at, o.yaw, Vector3(o.v.x, 0, o.v.y))
	for t in o.things:
		t.transform = KvPasserLook.place(b, o.look, t.get_meta("what"))
