class_name KvCrew
extends RefCounted
## The crew of the wreck that hangs in the rock of level 25 (chapter 64, S-19): the first Stopped of a mountain. They sit
## and lie where time caught them, and the ship's way up goes between them.
##   They wake when somebody comes too near, runs past, or shoots, and all of them when the ship begins to slide.
##   Then they come after you along the ship's own way: up its ladders and its mast too, slow, but they don't tire.
##   They never leave the ship: whoever is still on it when it breaks off goes down with it.
## Run by whoever decides the night. Places are in the rock's own metres.

const WAKES := {"run": 7.0, "walk": 2.8, "low": 0.9, "still": 0.9}
const ALL_S := 100.0                     ## the ship slides
const RISE_S := 1.6
const PACE := 1.25                       ## m/s
const CLIMBS := 0.45
const REACH := 1.0
const KEEPS_S := 9.0
const POSES := ["sit", "arms", "kneel", "cover", "back", "sit"]

var rock: KvRock
var minds: Array = []
var _way: Array = []                     ## the ship's part of the way: [{at, kind}] in the ship's resting place
var _far := PackedFloat32Array()         ## m along it


static func who(seed_: int) -> Array[KvStopped.One]:
	var out: Array[KvStopped.One] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_, "crew"])
	var i := 0
	for p: Array in KvTooth.plan().sleepers:
		var o := KvStopped.One.new()
		o.berth = Vector3(p[0], p[1], p[2])
		o.i = KvStoppedLook.POSES.find_custom(func(q: Dictionary) -> bool: return q.id == POSES[i % POSES.size()])
		o.own = rng.randf()
		o.yaw = rng.randf() * TAU
		o.wakes = -100.0                     # no rain stands still in a ship
		o.pace = PACE
		out.append(o)
		i += 1
	return out


func setup(r: KvRock, people: Array[KvStopped.One]) -> Array:
	rock = r
	for p: Dictionary in KvRockWay.all().masts:
		if p.wreck and p.kind != "foot":
			_far.append(0.0 if _way.is_empty() else _far[-1] + _way[-1].at.distance_to(p.at))
			_way.append(p)
	for o in people:
		var m := KvStoppedMind.Mind.new()
		m.one = o
		m.crew = true
		m.on = o.berth
		m.yaw = o.yaw
		m.along = _nearest(o.berth)
		minds.append(m)
	_place()
	return minds


## Where on the way somebody is nearest to.
func _nearest(p: Vector3) -> float:
	var best := INF
	var out := 0.0
	for i in range(1, _way.size()):
		var a: Vector3 = _way[i - 1].at
		var b: Vector3 = _way[i].at
		var t := clampf((p - a).dot(b - a) / maxf(a.distance_squared_to(b), 0.001), 0.0, 1.0)
		var d := (a.lerp(b, t) - p) * Vector3(1, 1.8, 1)      # not through a deck
		if d.length() < best:
			best = d.length()
			out = lerpf(_far[i - 1], _far[i], t)
	return out


func _point(along: float) -> Vector3:
	for i in range(1, _way.size()):
		if along <= _far[i]:
			return (_way[i - 1].at as Vector3).lerp(_way[i].at, clampf((along - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.001), 0.0, 1.0))
	return _way[-1].at


func _climbs(along: float) -> bool:
	for i in range(1, _way.size()):
		if along < _far[i]:
			return _way[i].kind == "climb"
	return false


func gone() -> bool:
	return KvTooth.state("piece_wreck", rock.since()) not in ["rest", "warns"]


func noise(at: Vector3, far: float) -> void:
	for m: KvStoppedMind.Mind in minds:
		if m.world.distance_to(at) < far * 0.5 and not m.awake and m.gets_up < 0.0:      # through planks one hears half
			m.gets_up = 0.0


func struck(m: KvStoppedMind.Mind) -> void:
	m.off_s = KvStoppedMind.OFF_S
	m.holds = ""
	if _climbs(m.along):                     # hands let go of the ladder
		m.along = maxf(m.along - 2.0, 0.0)
	m.on = _point(m.along)


## `people` as for KvStoppedMind.step(). Adds to {id: hands on that person}.
func step(dt: float, people: Array, hands: Dictionary) -> void:
	if gone():
		for m: KvStoppedMind.Mind in minds:
			m.awake = false
			m.on = Vector3(0, -200, 0)
		_place()
		return
	var s := rock.since()
	var to_rest := KvTooth.wreck_at(0.0) * KvTooth.wreck_at(s).affine_inverse()
	var here := []
	for p: Dictionary in people:
		if p.get("aboard", false):
			here.append([p, to_rest * (p.at - rock.body.position)])
	for m: KvStoppedMind.Mind in minds:
		m.off_s = maxf(m.off_s - dt, 0.0)
		m.goes_s -= dt
		m.holds = ""
		if not m.awake:
			if m.gets_up < 0.0:
				var wakes := s >= ALL_S + 1.5 * m.one.own
				for h: Array in here:
					var far: float = (h[1] as Vector3).distance_to(m.on)
					wakes = wakes or far < (WAKES.still if h[0].speed < 0.3 else WAKES.low if h[0].low else WAKES.run if h[0].speed > KvPace.RUNS else WAKES.walk)
				if wakes:
					m.gets_up = 0.0
			else:
				m.gets_up += dt
				m.awake = m.gets_up >= RISE_S
			continue
		if m.off_s > 0.0:
			m.speed = move_toward(m.speed, 0.0, dt * 4.0)
			continue
		var best := INF
		for h: Array in here:
			var gap: Vector3 = h[1] - m.on
			var along := _nearest(h[1])
			var far := absf(along - m.along)
			if far < best and far < 16.0:
				best = far
				m.goes = Vector2(along, 0)
				m.goes_s = KEEPS_S
				m.who = h[0].id
			if Vector2(gap.x, gap.z).length() < REACH and absf(gap.y) < 1.7 and int(hands.get(h[0].id, 0)) < KvStoppedMind.HANDS and m.holds == "":
				m.holds = h[0].id
				hands[h[0].id] = int(hands.get(h[0].id, 0)) + 1
		var want := 0.0
		if m.goes_s > 0.0 and m.holds == "":
			want = clampf((m.goes.x - m.along) * 2.0, -1.0, 1.0)
			for o: KvStoppedMind.Mind in minds:      # nobody walks through whoever is before them
				if o != m and o.awake and (o.along - m.along) * signf(want) > 0.0 and absf(o.along - m.along) < 0.75:
					want *= 0.1
		var pace := CLIMBS if _climbs(m.along) else PACE
		m.speed = move_toward(m.speed, absf(want) * pace, dt * 1.6)
		m.along = clampf(m.along + signf(want) * m.speed * dt, 0.0, _far[-1])
		m.walked += m.speed * dt
		var was := m.on
		m.on = m.on.move_toward(_point(m.along), maxf(m.speed, 0.4) * 1.6 * dt)
		var d := m.on - was
		if m.holds != "":
			for h: Array in here:
				if h[0].id == m.holds:
					d = h[1] - m.on
		if Vector2(d.x, d.z).length() > 0.002:
			m.yaw = lerp_angle(m.yaw, atan2(d.x, d.z), 1.0 - exp(-5.0 * dt))
	_place()


func _place() -> void:
	var to := _now()
	for m: KvStoppedMind.Mind in minds:
		m.world = to * m.on
		m.at = Vector2(m.world.x, m.world.z)


## From the resting ship to the world.
func _now() -> Transform3D:
	var s := maxf(rock.since(), 0.0)
	return Transform3D(Basis.IDENTITY, rock.body.position) * KvTooth.wreck_at(s) * KvTooth.wreck_at(0.0).affine_inverse()


static func where(m: KvStoppedMind.Mind) -> Dictionary:
	return {"at": m.world, "yaw": m.yaw, "walked": m.walked, "walks": clampf(m.speed / 0.4, 0.0, 1.0), "speed": m.speed}
