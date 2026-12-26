class_name KvArms
extends Node3D
## Things in the hand (chapter 59, S-07): a washing bat, an umbrella, a bamboo stick, a knife out of a crate. Each has a length, a weight and a number of
## blows it stands, then it breaks. They stand in houses where somebody would keep them, or people carry them. Never on the road.
## Its own numbers are here and nowhere else; KvFists asks for them.

## `more`: m further than a fist. `two`: m between the hands, 0 = one hand. `tip`: which way along y the far end is.
const KINDS := {
	"umbrella": {"more": 0.42, "two": 0.0, "tip": -1.0, "grip": 0.78, "holds": 7,
		"quick": {"wind": 0.20, "back": 0.30, "hurt": 11.0, "push": 1.8, "turn": 0.70}, "heavy": {"wind": 0.50, "back": 0.52, "hurt": 25.0, "push": 3.8, "turn": 1.0}},
	"bat": {"more": 0.26, "two": 0.0, "tip": 1.0, "grip": 0.09, "holds": 14,
		"quick": {"wind": 0.21, "back": 0.32, "hurt": 13.0, "push": 2.4, "turn": 0.75}, "heavy": {"wind": 0.52, "back": 0.56, "hurt": 30.0, "push": 4.4, "turn": 1.05}},
	"knife": {"more": 0.10, "two": 0.0, "tip": 1.0, "grip": 0.083, "holds": 999, "stab": true,
		"quick": {"wind": 0.16, "back": 0.30, "hurt": 17.0, "push": 0.8, "turn": 0.60}, "heavy": {"wind": 0.44, "back": 0.54, "hurt": 36.0, "push": 1.6, "turn": 0.95}},
	"revolver": {"more": 0.04, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,      # and when it's empty: the handle
		"quick": {"wind": 0.18, "back": 0.30, "hurt": 12.0, "push": 2.0, "turn": 0.60}, "heavy": {"wind": 0.48, "back": 0.52, "hurt": 26.0, "push": 3.8, "turn": 0.95}},
	"shotgun": {"more": 0.22, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.24, "back": 0.36, "hurt": 13.0, "push": 2.4, "turn": 0.70}, "heavy": {"wind": 0.54, "back": 0.58, "hurt": 28.0, "push": 4.2, "turn": 1.0}},
	"bagula": {"more": 0.22, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.24, "back": 0.36, "hurt": 13.0, "push": 2.4, "turn": 0.70}, "heavy": {"wind": 0.54, "back": 0.58, "hurt": 28.0, "push": 4.2, "turn": 1.0}},
	"rifle": {"more": 0.36, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.27, "back": 0.38, "hurt": 14.0, "push": 2.6, "turn": 0.70}, "heavy": {"wind": 0.58, "back": 0.62, "hurt": 31.0, "push": 4.4, "turn": 1.0}},
	"longeye": {"more": 0.36, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.27, "back": 0.38, "hurt": 14.0, "push": 2.6, "turn": 0.70}, "heavy": {"wind": 0.58, "back": 0.62, "hurt": 31.0, "push": 4.4, "turn": 1.0}},
	"vesper": {"more": 0.04, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.18, "back": 0.3, "hurt": 12.0, "push": 2.0, "turn": 0.70}, "heavy": {"wind": 0.46, "back": 0.5, "hurt": 25.0, "push": 3.6, "turn": 1.0}},
	"khatmal": {"more": 0.12, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.21, "back": 0.33, "hurt": 12.0, "push": 2.2, "turn": 0.70}, "heavy": {"wind": 0.5, "back": 0.54, "hurt": 26.0, "push": 4.0, "turn": 1.0}},
	"kestrel": {"more": 0.32, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.26, "back": 0.37, "hurt": 14.0, "push": 2.5, "turn": 0.70}, "heavy": {"wind": 0.56, "back": 0.6, "hurt": 30.0, "push": 4.3, "turn": 1.0}},
	"shikra": {"more": 0.32, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.26, "back": 0.37, "hurt": 14.0, "push": 2.5, "turn": 0.70}, "heavy": {"wind": 0.56, "back": 0.6, "hurt": 30.0, "push": 4.3, "turn": 1.0}},
	"breaker": {"more": 0.32, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.26, "back": 0.37, "hurt": 14.0, "push": 2.5, "turn": 0.70}, "heavy": {"wind": 0.56, "back": 0.6, "hurt": 30.0, "push": 4.3, "turn": 1.0}},
	"longshot": {"more": 0.36, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.27, "back": 0.38, "hurt": 14.0, "push": 2.6, "turn": 0.70}, "heavy": {"wind": 0.58, "back": 0.62, "hurt": 31.0, "push": 4.4, "turn": 1.0}},
	"winch": {"more": 0.34, "two": 0.0, "tip": 1.0, "grip": 0.0, "holds": 999, "gun": true,
		"quick": {"wind": 0.34, "back": 0.46, "hurt": 16.0, "push": 3.0, "turn": 0.70}, "heavy": {"wind": 0.68, "back": 0.72, "hurt": 34.0, "push": 4.8, "turn": 1.0}},
	"bamboo": {"more": 0.72, "two": 0.30, "tip": 1.0, "grip": 0.42, "holds": 18,
		"quick": {"wind": 0.27, "back": 0.36, "hurt": 15.0, "push": 2.4, "turn": 0.80}, "heavy": {"wind": 0.62, "back": 0.62, "hurt": 34.0, "push": 4.6, "turn": 1.1}},
}
const LONG := {"umbrella": 0.92, "bat": 0.56, "knife": 0.28, "revolver": 0.17, "shotgun": 0.45, "bagula": 0.36, "rifle": 0.62, "longeye": 0.62, "vesper": 0.16, "khatmal": 0.196, "kestrel": 0.496, "shikra": 0.557, "longshot": 0.676, "breaker": 0.440, "winch": 0.644, "bamboo": 1.55}
const BACK := {"revolver": 0.077, "shotgun": 0.141, "bagula": 0.297, "rifle": 0.348, "longeye": 0.348, "vesper": 0.045, "khatmal": 0.263, "kestrel": 0.322, "shikra": 0.378, "longshot": 0.350, "breaker": 0.386, "winch": 0.342}      ## m behind the hand
## Which gun is found how often. [from this level on, how often in a crate, the smallest crate it fits in, how often behind a door]
const FOUND := {
	"revolver": [1, 2.0, 0, 0.0], "vesper": [1, 2.0, 0, 0.0], "bagula": [1, 2.0, 1, 0.0], "khatmal": [2, 2.0, 1, 1.0], "shotgun": [1, 2.0, 1, 0.0], "breaker": [3, 1.5, 2, 1.0],
	"kestrel": [3, 2.4, 2, 2.4], "shikra": [4, 2.0, 2, 2.0], "rifle": [1, 0.0, 9, 0.9], "longshot": [8, 1.2, 2, 0.8], "longeye": [8, 0.0, 9, 0.8], "winch": [15, 0.8, 2, 0.5]}
const FOR_EACH := 0.34                    ## things for each person
static var only: Array = []               ## a room may allow some guns only (KvMatch); ["-"] = none at all
static var _bamboo: ArrayMesh
static var _bat: ArrayMesh
static var _halves: Array = []

signal taken(by: String, kind: String)
signal gone(id: String)
signal placed(d: Dictionary)

var lies := []                           ## [{id, kind, at, node, free, for}]
var plan: KvLanePlan
var people := 12
var seed_ := 1
var busy: Array[Vector3] = []            ## where something else stands (KvCrates)
var level := 1
var _set := false                        ## true from the start: the server says what lies where


static func worth(kind: String) -> float:
	return 0.0 if kind == "" else 100.0 if KvGuns.is_gun(kind) else float(KINDS[kind].heavy.hurt)


static func make(kind: String, x := 0) -> MeshInstance3D:
	if KvGuns.is_gun(kind):
		return KvGuns.make(kind, x)
	if kind == "umbrella":
		return KvThings.make(kind)
	if kind == "knife":                      # ours lies along x, a thing in the hand stands along y
		var all := MeshInstance3D.new()
		var k := KvThings.make(kind)
		k.transform = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, LONG.knife / 2, 0))
		all.add_child(k)
		return all
	if _bamboo == null:
		_bamboo = _pole(0.0, LONG.bamboo, 5)
		_bat = _washing_bat()
	var n := MeshInstance3D.new()
	n.mesh = _bamboo if kind == "bamboo" else _bat
	n.lod_bias = 4.0
	return n


## A cane as it grows: a little bent, thicker at every knot, paler above it, thinner to the top.
static func _pole(from: float, to: float, seed__: int) -> ArrayMesh:
	var b := KvBuild.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed__
	var rings := []                          # [y, r, shade]
	var knot := 0.06
	while knot < LONG.bamboo + 0.1:
		rings.append_array([[knot - 0.012, 0.0, 0.92], [knot, 0.0030, 0.45], [knot + 0.004, 0.0016, 0.55], [knot + 0.022, -0.0004, 1.25]])
		knot += rng.randf_range(0.17, 0.25)
	rings = [[from, 0.0, 0.7]] + rings.filter(func(r: Array) -> bool: return r[0] > from and r[0] < to) + [[to, 0.0, 0.8]]
	var middle := func(y: float) -> Vector3: return Vector3(0.012 * sin(y * 2.4), y, 0.008 * sin(y * 3.7 + 1.0))
	for i in rings.size() - 1:
		var p: Array = rings[i]
		var q: Array = rings[i + 1]
		for k in 12:
			var c := []
			for w: Array in [[p, k], [q, k], [q, k + 1], [p, k + 1]]:
				var s := Vector2.from_angle(TAU * w[1] / 12.0)
				var r: float = lerpf(0.0165, 0.0125, w[0][0] / LONG.bamboo) + w[0][1]
				var old := 0.86 + 0.14 * sin(w[1] * 2.1 + w[0][0] * 9.0)
				c.append([(middle.call(w[0][0]) as Vector3) + Vector3(s.x * r, 0, s.y * r), Vector3(s.x, 0, s.y), Color(0.36, 0.27, 0.11) * float(w[0][2]) * old, Vector2(w[0][0], w[1] / 60.0)])
			for j: int in [0, 1, 2, 0, 2, 3]:
				b.corner(c[j][0], c[j][1], Color(c[j][2], 1.0), c[j][3])
	for e: Array in [[from, -1.0], [to, 1.0]]:      # both ends: a dark hole with a pale rim
		var m: Vector3 = middle.call(e[0])
		var r: float = lerpf(0.0165, 0.0125, e[0] / LONG.bamboo)
		for k in 12:
			var s := Vector2.from_angle(TAU * k / 12.0)
			var t := Vector2.from_angle(TAU * (k + 1) / 12.0)
			var three := [[m, 0.10], [m + Vector3(s.x * r, 0, s.y * r), 1.2], [m + Vector3(t.x * r, 0, t.y * r), 1.2]]
			if e[1] < 0.0:
				three = [three[0], three[2], three[1]]
			for v: Array in three:
				b.corner(v[0], Vector3.UP * e[1], Color(Color(0.36, 0.27, 0.11) * float(v[1]), 1.0), Vector2(v[0].x, v[0].z))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.42
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return b.mesh(mat)


## What wet clothes are beaten with at every tap of the lanes: one piece of wood, a round handle, a broad flat blade,
## worn pale and rounded where it always hits.
static func _washing_bat() -> ArrayMesh:
	var b := KvBuild.new()
	var line := [[0.0, 0.014, 0.014, 0.5], [0.006, 0.019, 0.018, 0.7], [0.022, 0.018, 0.017, 0.8], [0.05, 0.0145, 0.0140, 0.75], [0.12, 0.0150, 0.0142, 0.70], [0.165, 0.019, 0.0150, 0.85],
		[0.195, 0.038, 0.0165, 1.0], [0.225, 0.052, 0.0170, 1.05], [0.30, 0.056, 0.0165, 1.1], [0.42, 0.060, 0.0155, 1.25], [0.52, 0.061, 0.0145, 1.3], [0.548, 0.057, 0.0120, 1.2], [0.56, 0.048, 0.0070, 0.9]]
	var sides := 20
	var at_ := func(r: Array, k: int) -> Array:
		var s := Vector2.from_angle(TAU * k / float(sides))
		var flat := clampf((float(r[1]) / float(r[2]) - 1.0) / 2.0, 0.0, 1.0)      # round at the handle, a flat board further up
		var e := lerpf(1.0, 0.42, flat)
		var p := Vector3(signf(s.x) * pow(absf(s.x), e) * r[1], r[0], signf(s.y) * pow(absf(s.y), e) * r[2])
		var out := Vector3(s.x / r[1], 0, s.y / r[2]).normalized()
		var grain := 0.88 + 0.12 * sin(p.x * 210.0 + 5.0 * sin(r[0] * 9.0)) + 0.05 * sin(p.x * 620.0)
		return [p, out, Color(Color(0.235, 0.135, 0.062) * float(r[3]) * grain, 1.0), Vector2(r[0], k / 40.0)]
	for i in line.size() - 1:
		for k in sides:
			var c := [at_.call(line[i], k), at_.call(line[i + 1], k), at_.call(line[i + 1], k + 1), at_.call(line[i], k + 1)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				b.corner(c[j][0], c[j][1], c[j][2], c[j][3])
	for e: Array in [[0, -1.0], [line.size() - 1, 1.0]]:
		for k in sides:
			var p: Array = at_.call(line[e[0]], k)
			var q: Array = at_.call(line[e[0]], k + 1)
			for v: Vector3 in ([Vector3(0, line[e[0]][0], 0), p[0], q[0]] if e[1] > 0.0 else [Vector3(0, line[e[0]][0], 0), q[0], p[0]]):
				b.corner(v, Vector3.UP * e[1], p[2], Vector2(v.x, v.z))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.55
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return b.mesh(mat)


## Where it is when a palm holds it and it points along `way`.
static func in_palm(kind: String, palm: Vector3, way: Vector3, top := Vector3.UP) -> Transform3D:
	var k: Dictionary = KINDS[kind]
	var y := way.normalized() * float(k.tip)
	var x := y.cross(top if absf(y.dot(top.normalized())) < 0.97 else Vector3.RIGHT).normalized()
	var turn := Basis(x, y, x.cross(y))
	if KvGuns.is_gun(kind):
		return Transform3D(turn, palm - turn * (KvGuns.KINDS[kind].palm as Vector3))
	return Transform3D(turn, palm - turn * Vector3(0, k.grip, 0))


func _physics_process(_dt: float) -> void:
	if _set or plan == null:
		return
	_set = true                              # now the walls are there
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7 + 3
	var all_ := KvGround.of_plan(plan).places
	var rooms := all_.filter(func(s: Array) -> bool: return s[1] != "corner")
	var n := 0
	while n < ceili(people * FOR_EACH) and not rooms.is_empty():
		var s: Array = rooms.pop_at(rng.randi() % rooms.size())
		var where := wall_near(KvShelters.world(s[5], plan), rng.randf() * TAU)
		if where == Transform3D.IDENTITY:
			continue
		var kind: String = ["bamboo", "bat", "umbrella", "bat"][n % 4]
		put(kind, where * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(0, 0.01, 0.17)) * Transform3D(Basis.IDENTITY, Vector3.ZERO))
		n += 1
	var many := rifles(level, people)
	for i in 6 * many:                       # one rifle in the whole lane, behind somebody's door, and more of them higher up (D-1864)
		if many == 0:
			break
		var s: Array = all_[rng.randi_range(2, all_.size() - 1)]
		var where := wall_near(KvShelters.world(s[5], plan), rng.randf() * TAU)
		if where != Transform3D.IDENTITY:
			var kind := gun_for(level, -1, rng)
			var turn := Basis(Vector3.UP, PI) if KvGuns.KINDS[kind].has("magazine") else Basis.IDENTITY      # what hangs under it has to look into the room
			put(kind, where * Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0, 0.01, 0.17)) * Transform3D(turn, Vector3(0, BACK[kind], 0.03)), extras(kind, level, rng))
			many -= 1


## How many long guns stand behind doors: one for every tenth person at level 3, almost for every second one at level 25.
static func rifles(level_: int, people_ := 12) -> int:
	var up := clampf((level_ - 3) / 22.0, 0.0, 1.0)
	return 0 if only == ["-"] else 1 if level_ < 3 else maxi(3 + roundi(7.0 * up), roundi(people_ * lerpf(0.10, 0.45, up)))


## Which gun it is (D-1886). `room`: the size of the crate, -1 behind a door. The first nights know five, level 15 all of them.
static func gun_for(level_: int, room: int, rng: RandomNumberGenerator) -> String:
	var all_ := 0.0
	var chances := {}
	for kind: String in FOUND:
		var f: Array = FOUND[kind]
		chances[kind] = 0.0 if level_ < int(f[0]) else float(f[3]) if room < 0 else float(f[1]) if room >= int(f[2]) else 0.0
		if room == KvCrateShapes.LARGE and int(f[2]) < 2:
			chances[kind] *= 0.45            # a large one is worth the noise
		if not only.is_empty() and kind not in only:
			chances[kind] = 0.0
		all_ += chances[kind]
	var at_ := rng.randf() * all_
	for kind: String in chances:
		at_ -= chances[kind]
		if at_ < 0.0:
			return kind
	return "revolver" if only.is_empty() else "bat" if only == ["-"] else only[rng.randi() % only.size()]


## A longer magazine or a quicker one is already on some of them.
static func extras(kind: String, level_: int, rng: RandomNumberGenerator) -> int:
	var long := rng.randf() < 0.30
	var quick := rng.randf() < 0.22
	if level_ < 3 or not KvGuns.is_gun(kind) or not KvGuns.KINDS[kind].has("more"):
		return 0
	return (KvGun.LONG_MAG if long else 0) | (KvGun.QUICK_MAG if quick else 0)


## × the rounds that lie beside a gun: the first nights every shot counts, on level 25 there's enough for a real fight.
static func rounds(level_: int) -> float:
	return 1.0 + 1.5 * clampf((level_ - 5) / 20.0, 0.0, 1.0)


static func wooden(kind: String) -> bool:
	return kind not in ["", "knife"] and not KvGuns.is_gun(kind)


## A free piece of wall: origin at its foot, z away from it.
func wall_near(from: Vector3, turn: float, away := 0.6) -> Transform3D:
	var space := get_world_3d().direct_space_state
	for i in 8:
		var way := Vector3.BACK.rotated(Vector3.UP, turn + TAU * i / 8.0)
		var hits := []
		for h: float in [0.3, 0.95]:
			var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * h, from + Vector3.UP * h + way * 2.8, 1)
			hits.append(space.intersect_ray(q))
		if hits[0].is_empty() or hits[1].is_empty() or absf(hits[0].normal.y) > 0.1 or hits[0].position.distance_to(hits[1].position) > 0.68:
			continue
		var z: Vector3 = (hits[0].normal * Vector3(1, 0, 1)).normalized()
		var p := Vector3(hits[0].position.x, from.y, hits[0].position.z)
		if z.dot(-way) > 0.5 and p.distance_to(from) > away and busy.all(func(b: Vector3) -> bool: return b.distance_to(p) > 0.9):
			return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), p)
	return Transform3D.IDENTITY


func put(kind: String, where: Transform3D, x := 0) -> Dictionary:
	var n := make(kind, x)
	n.transform = where
	KvShelters.only_near(n, 45.0)
	add_child(n)
	var d := {"id": "arm/%d" % lies.size(), "kind": kind, "at": where * Vector3(0, LONG[kind] * 0.55, 0), "node": n, "free": true, "for": "", "rounds": 0, "spare": 0, "x": x}
	if KvGuns.is_gun(kind):
		d.rounds = KvGun.holds_of(kind, x)
		d.spare = roundi(float(KvGuns.KINDS[kind].spare) * rounds(level))
	d.where = where
	lies.append(d)
	placed.emit(d)
	return d


## Falls out of a hand and stays lying there.
func drop(kind: String, at: Vector3, floor_y: float, x := 0) -> Dictionary:
	var turn := randf() * TAU
	return put(kind, Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(at.x, floor_y + 0.03, at.z)), x)


func take(d: Dictionary, by: String) -> String:
	if not d.free:
		return ""
	d.free = false
	d.node.queue_free()
	d.node = null
	gone.emit(d.id)
	taken.emit(by, d.kind)
	return d.kind


## It breaks: two pieces fly apart, fall and stay.
func snap_(kind: String, where: Transform3D, way: Vector3) -> void:
	if _halves.is_empty():
		_halves = [_pole(0.0, 0.78, 5), _pole(0.78, 1.55, 5)]
	for i in 2:
		var n: MeshInstance3D
		if kind == "bamboo":
			n = MeshInstance3D.new()
			n.mesh = _halves[i]
		elif i == 0:
			n = make(kind)
		else:
			break
		n.transform = where
		add_child(n)
		var down := where.origin + way * (0.5 + 0.7 * i) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
		down.y = plan.level(down.x, down.z) + 0.03
		var flat := Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0)
		var t := create_tween().set_parallel()
		t.tween_property(n, "position:x", down.x, 0.45)
		t.tween_property(n, "position:z", down.z, 0.45)
		t.tween_property(n, "position:y", down.y, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_property(n, "quaternion", flat.get_rotation_quaternion(), 0.45)


func nearest(to: Vector3) -> Dictionary:
	var best := {}
	for d: Dictionary in lies:
		if d.free and (best.is_empty() or d.at.distance_to(to) < best.at.distance_to(to)):
			best = d
	return best


func options(holding: String) -> Array:
	return lies.filter(func(d: Dictionary) -> bool: return d.free and (int(d.rounds) + int(d.spare) > 0 if KvGuns.is_gun(d.kind) else worth(d.kind) > worth(holding))).map(func(d: Dictionary) -> Dictionary:
		return {"id": d.id, "at": d.at, "verb": "take", "reach": 1.9, "hold": 0.25, "first": 1, "piece": d})
