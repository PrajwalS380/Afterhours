class_name KvTinRoofs
extends Node3D
## Level 16 (S-16): the gale takes the tin roofs. A corner that fails rattles first, then its roof tears off, tumbles over
## the street and comes down where somebody may stand. When the great storm begins, the whole roof of the closed net shed
## goes, over the lane and onto the warehouse. All from the clock of the night: no word between server and phones.
##   roofs.setup(plan, rules, seed); roofs.landed → what it does to people is the night's business
##   roofs.show_them(halls.roofs): on a phone, the pictures of KvPortHalls that move

signal tore(at: Vector3)
signal landed(at: Vector3, wide: float)

const LEVEL := 16
const SHED := "N2s"
const SHED_S := 9.0                      ## s after the great storm began
const SHED_ON := "W1"                    ## the warehouse it falls onto
const RATTLE_S := 12.0                   ## as long as the last sign of a shelter
const PEEL_S := 1.6                      ## one edge stands up before it goes
const SCRAPE_S := 0.7                    ## and it slides on where it comes down
const HURTS := 38.0
const WIDE := 1.4                        ## m from the middle of a corner's roof to its edge
const CLEAR := 0.7                       ## m over everything on its way
const ANGLES := [0.0, 0.3, -0.3, 0.6, -0.6, 0.95, -0.95, 1.3, -1.3, 1.75, -1.75, 0.15, -0.15, 0.45, -0.45, 0.8, -0.8, 1.1, -1.1, 1.5, -1.5]      ## from the wind's way: it comes from the sea

var plan: KvLanePlan
var rules: KvSurvive
var flights: Array[Dictionary] = []      ## {id, t, from, to, up, long, turns, yaw, wide}, by time
var _nodes := {}                         ## id → Node3D
var _was := {}                           ## id → the last thing that was told: 1 tore, 2 landed
var _voice := {}


static func tonight(level: int) -> bool:
	return level == LEVEL


func setup(plan_: KvLanePlan, rules_: KvSurvive, seed_: int) -> void:
	plan = plan_
	rules = rules_
	flights = ways(plan, rules, seed_)


static func ways(plan_: KvLanePlan, rules_: KvSurvive, seed_: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 41 + 3
	var out: Array[Dictionary] = []
	for c: Dictionary in KvQuarterPlan.data().corners:
		if not rules_.shelters.has(c.id):
			continue
		var from := Vector3(c.x, KvQuarterPlan.height(plan_, c.x - 1.2) + 2.23, c.z)
		var way := _way(plan_, from, rng)
		if way.is_empty():
			continue
		out.append(way.merged({"id": c.id, "t": rules_.shelters[c.id].fails_at, "from": from, "wide": WIDE, "yaw": rng.randf_range(-2.0, 2.0), "turns": 2 if way.long < 2.3 else 3}))
	var shed := {}
	var store := {}
	for p: Dictionary in KvQuarterPlan.data().plots:
		if p.id == SHED:
			shed = p
		elif p.id == SHED_ON:
			store = p
	var top := func(p: Dictionary) -> float: return plan_.blocks.reduce(func(h: float, b: KvLanePlan.Block) -> float:
		return maxf(h, b.hi.y) if b.lo.x < p.x1 and b.hi.x > p.x0 and b.lo.z < p.z1 and b.hi.z > p.z0 else h, plan_.data.foot)
	var from := Vector3((shed.x0 + shed.x1) * 0.5, top.call(shed), (shed.z0 + shed.z1) * 0.5)
	var to := Vector3(store.x0 + 12.0, top.call(store) + 0.35, (store.z0 + store.z1) * 0.5 - 2.0)
	out.append({"id": SHED, "t": rules_.long * KvSurvive.STILL + KvSurvive.STILL_S + SHED_S, "from": from, "to": to, "up": 9.0, "long": 3.6, "turns": 1, "yaw": 0.5, "wide": 6.0})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.t < b.t)
	return out


## A free place before the wind, and how high it has to go to get there. {} = none: that roof only falls in.
static func _way(plan_: KvLanePlan, from: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var near := plan_.blocks.filter(func(b: KvLanePlan.Block) -> bool:
		return b.hi.x > from.x - 32.0 and b.lo.x < from.x + 32.0 and b.hi.z > from.z - 32.0 and b.lo.z < from.z + 32.0)
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	for a: float in ANGLES:
		for far: float in [22.0, 17.0, 26.0, 13.0]:
			var flat := Vector2(cos(a * side), sin(a * side)) * far
			var to := Vector3(from.x + flat.x, 0, from.z + flat.y)
			if to.x < -11.0 or to.x > 101.0 or to.z < KvLanePlan.SOUTH_END or to.z > 224.0:
				continue
			to.y = KvQuarterPlan.height(plan_, to.x) + 0.16
			if _touches(near, to + Vector3(0, 0.75, 0), Vector3(WIDE + 0.2, 0.6, WIDE + 0.2)) or not KvQuarterPlan.inside(to.x, to.z).is_empty():
				continue
			for up: float in [3.5, 6.0, 9.0, 12.0, 16.0]:
				var free_ := true
				for i in range(1, 12):
					var u := i / 12.0
					var p := from.lerp(to, u) + Vector3(0, up * 4.0 * u * (1.0 - u), 0)
					if u * far > 2.6 and (1.0 - u) * far > 2.6 and _touches(near, p, Vector3(WIDE, CLEAR, WIDE)):
						free_ = false
						break
				if free_:
					return {"to": to, "up": up, "long": 1.1 + sqrt(up) * 0.45 + far * 0.02}
	return {}


static func _touches(blocks: Array, at: Vector3, half: Vector3) -> bool:
	for b: KvLanePlan.Block in blocks:
		if b.lo.x < at.x + half.x and b.hi.x > at.x - half.x and b.lo.z < at.z + half.z and b.hi.z > at.z - half.z and b.lo.y < at.y + half.y and b.hi.y > at.y - half.y:
			return true
	return false


## Where a roof is and how it lies, at a second of the night.
static func pose(f: Dictionary, t: float) -> Transform3D:
	var s: float = t - f.t
	var flat: Vector3 = (f.to - f.from) * Vector3(1, 0, 1)
	var way := flat.normalized()
	var over := Vector3.UP.cross(way)          # it turns over its far edge
	if s < 0.0:                                # rattles harder and harder, then the edge to the wind stands up
		var k := smoothstep(-RATTLE_S, 0.0, s)
		var a := 0.05 * k * maxf(sin(t * 21.0) + 0.6 * sin(t * 33.7), 0.0) if s > -RATTLE_S else 0.0
		a += 0.75 * pow(clampf(1.0 + s / PEEL_S, 0.0, 1.0), 2.2)
		var turned := Basis(over, a)
		return Transform3D(turned, f.from + way * f.wide - turned * (way * f.wide))
	var u := clampf(s / f.long, 0.0, 1.0)
	var slides := clampf((s - f.long) / SCRAPE_S, 0.0, 1.0)
	var on := pow(u, 0.85)
	var begins: float = f.wide * (1.0 - cos(0.75))
	var at: Vector3 = (f.from as Vector3).lerp(f.to, on) + Vector3(0, f.up * 4.0 * u * (1.0 - u), 0)
	at += (way * begins + Vector3.UP * sin(0.75) * f.wide) * (1.0 - u)
	at -= way * 1.6 * (1.0 - slides) * (1.0 - slides) * smoothstep(0.3, 1.0, u)
	var turn := lerpf(0.75, TAU * f.turns, 1.0 - pow(1.0 - u, 1.25))
	var bent := 0.045 * sin(f.yaw * 3.0)       # tin that fell doesn't lie quite flat
	return Transform3D(Basis(Vector3.UP, f.yaw * on) * Basis(over, turn + bent * u), at)


func _ready() -> void:
	name = "TinRoofs"
	for f in flights:
		var v := AudioStreamPlayer3D.new()
		v.bus = KvSound.REST
		v.unit_size = 14.0 if f.id != SHED else 40.0
		v.max_distance = 130.0 if f.id != SHED else 320.0
		add_child(v)
		_voice[f.id] = v


func show_them(roofs: Dictionary) -> void:
	_nodes = roofs


func _physics_process(_dt: float) -> void:
	for f in flights:
		var s: float = rules.t - f.t
		if s < -RATTLE_S:
			continue
		var was: int = _was.get(f.id, 0)
		if _nodes.has(f.id) and was < 3:
			(_nodes[f.id] as Node3D).transform = pose(f, rules.t)
		var v: AudioStreamPlayer3D = _voice[f.id]
		if s < 0.0:
			v.position = f.from
			if not v.playing:
				_say(v, "rattle", -8.0 + 10.0 * smoothstep(-RATTLE_S, 0.0, s), 1.0 if f.id != SHED else 0.6)
		elif was < 1:
			_was[f.id] = 1
			if s < 1.0:                        # whoever comes later only sees where it lies
				_say(v, "tears", 5.0, 1.0 if f.id != SHED else 0.6)
				tore.emit(f.from)
		if s >= 0.0 and s < f.long:
			v.position = pose(f, rules.t).origin
		elif s >= f.long and was < 2:
			_was[f.id] = 2
			v.position = f.to
			if s < f.long + 1.0:
				_say(v, "crash", 8.0, 1.0 if f.id != SHED else 0.55)
				landed.emit(f.to, f.wide)
		elif s > f.long + SCRAPE_S and was < 3:
			_was[f.id] = 3


## m from this place to where a roof comes down, and how soon: whoever has eyes steps aside. INF = nothing comes.
func danger(p: Vector3) -> Dictionary:
	for f in flights:
		var s: float = rules.t - f.t
		if s > -PEEL_S and s < f.long and Vector2(p.x - f.to.x, p.z - f.to.z).length() < f.wide + 1.6 and absf(p.y - f.to.y) < 2.5:
			return {"at": f.to, "wide": f.wide, "in": f.long - s}
	return {}


static var _bank := {}

func _say(v: AudioStreamPlayer3D, what: String, db: float, pitch: float) -> void:
	if not _bank.has(what):
		_bank[what] = make(what)
	v.stream = _bank[what]
	v.volume_db = db
	v.pitch_scale = pitch
	v.play()


## Thin sheet that beats on wood, tears from its nails, and falls on stone.
static func make(what: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(what)
	var hits := []                           # [s, how hard]
	match what:
		"rattle":
			for i in 13:
				hits.append([i * 0.115 + rng.randf() * 0.05, rng.randf_range(0.25, 0.7)])
		"tears":
			for i in 9:
				hits.append([i * i * 0.012, 0.9 - i * 0.05])
		"crash":
			for i in 8:
				hits.append([0.0 if i == 0 else 0.09 * i + rng.randf() * 0.07, 1.0 if i == 0 else 0.62 - i * 0.06])
	var tones := []
	for i in 7:
		tones.append([rng.randf_range(180.0, 900.0) * (1.0 + i * 0.55), rng.randf_range(9.0, 26.0), rng.randf() * TAU])
	var v := [0.0]
	var long := {"rattle": 1.7, "tears": 1.6, "crash": 1.9}[what] as float
	return KvShelters._wav(int(KvShelters.RATE * long), func(i: int) -> float:
		var s := i / float(KvShelters.RATE)
		v[0] = lerpf(v[0], rng.randf_range(-1.0, 1.0), 0.45)
		var out := 0.0
		for h: Array in hits:
			var q: float = s - h[0]
			if q >= 0.0 and q < 0.7:
				var ring := v[0] as float * exp(-q * 30.0) * 0.8
				for w: Array in tones:
					ring += 0.13 * sin(TAU * w[0] * q + w[2]) * exp(-q * w[1])
				out += h[1] * ring
		if what == "tears":                  # and it howls as it goes
			out += 0.35 * v[0] * smoothstep(0.1, 0.6, s) * smoothstep(1.6, 0.7, s)
		return clampf(out * 0.8, -1.0, 1.0) * smoothstep(long, long - 0.2, s))
