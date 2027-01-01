class_name KvStoppedMind
extends RefCounted
## What the Stopped do once the great storm has woken them (chapter 58, D-1833). One brain for all of them, run by whoever
## decides the night: the server, or the phone that plays alone. All others only draw `at()`.
##   They hear: a runner from 13 m, a walker from 6, somebody low from 2, a shot from 45. Rain covers nothing: they stand in it.
##   Warmth draws them: of two people as near as each other they take the warm one.
##   Slow in twos, fast in tens: how many walk together makes their pace.
##   Light holds them back: under a lamp they hardly move.
##   They go into no house. A hand on you takes warmth first, then life; a blow or a shot puts one off for a while. None can be killed.

const HEARS := {"run": 13.0, "walk": 6.0, "low": 2.0, "still": 1.2, "shot": 45.0}
const KEEPS_S := 5.0                     ## s they still go to where they heard something last
const SLOW := 0.55                       ## m/s, one or two
const FAST := 3.3                        ## m/s, ten: faster than a walk, slower than a run
const TOGETHER := 6.0                    ## m
const LIT := 0.35                        ## of their pace under a lamp
const LAMP_M := 2.6                      ## m round an outside lamp
const REACH := 0.95                      ## m
const TAKES_WARMTH := 5.0                ## a second, each hand
const TAKES_LIFE := 1.6                  ## a second, when there is no warmth left to take
const HANDS := 3                         ## more than so many can't get at one person
const OFF_S := 2.6                       ## s one is put off by a blow
const SIDE := 0.95                       ## m from the middle of the lane: they stay in it
const APART := 0.62

class Mind:
	var one: KvStopped.One
	var at := Vector2.ZERO               ## x, z
	var yaw := 0.0
	var speed := 0.0
	var walked := 0.0
	var awake := false
	var goes := Vector2.INF              ## where it heard somebody
	var goes_s := 0.0
	var who := ""
	var off_s := 0.0
	var holds := ""
	var crew := false                    ## one of a wreck (KvCrew): lives on the rock and not in the lane
	var on := Vector3.ZERO               ## in the rock's metres, as if the ship still rested
	var world := Vector3.ZERO
	var along := 0.0
	var gets_up := -1.0                  ## s since it began to, below 0: sits

var crew: KvCrew
var all: Array[Mind] = []
var plan: KvLanePlan
var lit := Callable()                    ## (Vector3) -> bool: does a lamp shine there?
var _near: Array
var dark := false                        ## the power is gone: only what burns by itself holds them back
var out := {}                            ## lamps that were shot: their light holds nobody back any more
var _lamps: Array[Dictionary] = []


func begin(people: Array[KvStopped.One], plan_: KvLanePlan) -> void:
	plan = plan_
	_near = KvStopped._near(plan)
	_lamps = KvLamps.table(plan).filter(func(l: Dictionary) -> bool: return l.n in KvLamps.OUTSIDE or l.n >= KvQuarterLamps.FROM and l.n < KvTownLamps.FROM)
	lit = _by_a_lamp
	all.clear()
	for o in people:
		var m := Mind.new()
		m.one = o
		m.at = o.at
		m.yaw = o.yaw
		all.append(m)


## The crew of the wreck come after all the others.
func board(rock: KvRock, people: Array[KvStopped.One]) -> void:
	crew = KvCrew.new()
	for q in crew.setup(rock, people):
		all.append(q)


func _by_a_lamp(at: Vector3) -> bool:
	for l in _lamps:
		if dark and l.meter != "" or out.has(l.id) or out.has("lane/lamp/%d" % l.n):      # a server knows only its number
			continue
		if Vector2(l.at.x - at.x, l.at.z - at.z).length() < LAMP_M:
			return true
	return false


## A shot, a crate, a door that breaks: heard for a moment by all within `far`.
func noise(at: Vector3, far: float = HEARS.shot) -> void:
	if crew:
		crew.noise(at, far)
	for m in all:
		if not m.crew and m.awake and m.off_s <= 0.0 and m.at.distance_to(Vector2(at.x, at.z)) < far:
			m.goes = Vector2(at.x, at.z)
			m.goes_s = KEEPS_S
			m.who = ""


## A blow or a shot that met number `i`.
func struck(i: int, way: Vector3) -> void:
	var m := all[i]
	if m.crew:
		crew.struck(m)
		return
	m.off_s = OFF_S
	m.holds = ""
	m.goes = Vector2.INF
	var to := m.at + Vector2(way.x, way.z).normalized() * 0.55
	if _free(to):
		m.at = to


## `people`: [{id, at: Vector3, speed, low, warmth, out: is in the lane and not in a house}]. Returns {id: hands on that person}.
func step(dt: float, storm_s: float, people: Array) -> Dictionary:
	var hands := {}
	if crew:
		crew.step(dt, people, hands)
	for m in all:
		if m.crew:
			continue
		if not m.awake and storm_s >= m.one.wakes + KvStopped.RISE_S:
			m.awake = true
			m.yaw = KvStopped.way(m.one, m.one.wakes + KvStopped.RISE_S * 0.6, plan).yaw      # as it was drawn getting up
		if not m.awake:
			continue
		m.off_s = maxf(m.off_s - dt, 0.0)
		m.goes_s -= dt
		m.holds = ""
		if m.off_s > 0.0:
			m.speed = move_toward(m.speed, 0.0, dt * 4.0)
			continue
		var best := INF
		for p: Dictionary in people:
			if not p.out:
				continue
			var far := m.at.distance_to(Vector2(p.at.x, p.at.z))
			var ear: float = HEARS.still if p.speed < 0.3 else HEARS.low if p.low else HEARS.run if p.speed > KvPace.RUNS else HEARS.walk
			if m.who == p.id:
				ear += 2.0                    # not lost at once
			if far > ear:
				continue
			var worth := far - float(p.warmth) * 0.04
			if worth < best:
				best = worth
				m.goes = Vector2(p.at.x, p.at.z)
				m.goes_s = KEEPS_S
				m.who = p.id
			if far < REACH and int(hands.get(p.id, 0)) < HANDS and m.holds == "":
				m.holds = p.id
				hands[p.id] = int(hands.get(p.id, 0)) + 1
		if m.goes_s <= 0.0:
			m.goes = Vector2.INF
			m.who = ""
		_walk(m, dt)
	return hands


func pace(m: Mind) -> float:
	var n := 0
	for o in all:
		if o.awake and o.at.distance_to(m.at) < TOGETHER:
			n += 1
	var v := lerpf(SLOW, FAST, clampf((n - 2) / 8.0, 0.0, 1.0))
	if lit.is_valid() and lit.call(Vector3(m.at.x, KvPasserPlan.height(plan, m.at.x, m.at.y) + 1.2, m.at.y)):
		v *= LIT
	return v


## Without anybody to hear they go up the lane to the last shelter, as they always wanted to.
func _walk(m: Mind, dt: float) -> void:
	var to := m.goes
	if to == Vector2.INF:
		var x := minf(m.at.x + 1.0, maxf(m.one.goal, m.at.x))
		to = Vector2(x, KvStopped._z(m.one, x))               # the line that is free of steps and posts
	to.y = clampf(to.y, -SIDE, SIDE) if m.goes != Vector2.INF else to.y
	var d := to - m.at
	var stop := 0.7 if m.goes != Vector2.INF else 0.15
	var want := pace(m) if d.length() > stop else 0.0
	m.speed = move_toward(m.speed, want, dt * 1.6)
	if d.length() > 0.05:
		m.yaw = lerp_angle(m.yaw, atan2(d.x, d.y), 1.0 - exp(-3.0 * dt))
	if m.speed <= 0.01:
		return
	var way := d.normalized()
	for o in all:                            # never two in one place; whoever is behind goes round
		var gap := m.at - o.at
		if o != m and gap.length() < APART and gap.length() > 0.001:
			way += gap.normalized() * (APART - gap.length()) * 3.0
	var go := way.limit_length(1.0) * m.speed * dt
	for try_: Vector2 in [go, Vector2(go.x, 0), Vector2(0, go.y), Vector2(0, -signf(m.at.y) * m.speed * dt)]:
		if try_ != Vector2.ZERO and _free(m.at + try_) and _room(m, m.at + try_):
			m.at += try_
			m.walked += try_.length()
			return
	m.speed = 0.0


## No step onto somebody else, but always one away from them.
func _room(m: Mind, to: Vector2) -> bool:
	for o in all:
		if o != m and o.at.distance_to(to) < 0.42 and o.at.distance_to(to) < o.at.distance_to(m.at):
			return false
	return true


func _free(at: Vector2) -> bool:
	return absf(at.y) <= KvStopped.WALL + 0.05 and KvStopped._clear(_near, plan, at.x, at.y, 0.18)


## For KvStopped: the same shape as KvStopped.way() gives.
func where(i: int) -> Dictionary:
	var m := all[i]
	if m.crew:
		return KvCrew.where(m)
	return {"at": Vector3(m.at.x, KvPasserPlan.height(plan, m.at.x, m.at.y), m.at.y), "yaw": m.yaw, "walked": m.walked,
		"walks": clampf(m.speed / 0.4, 0.0, 1.0), "speed": m.speed}
