class_name KvRoofs
extends Node3D
## The way over the roofs as it looks (K-18, chapter 47): real pipes and ladders, aerials, the plank that bends, the water
## tank with your dry corner behind it. What bodies touch stays as the plan says. Everything is built here while loading.
##   lane.roofs.feet = func() -> Array: return […]      # who may stand on the plank. If you don't set it: those of lane.room.feet

const STANDS_IN := ["water tank", "tin cover", "side board", "mat", "plank", "gangway", "gangway rail"]      ## blocks this draws instead
const HIGH := 4.5                        ## m above the street: from here on you can see what lies on the roofs
const FAR := 60.0
const SAG := 0.03                        ## m, one person in the middle of the plank
const D := KvLanePlan.HALF
const PART := KvBuild.WOOD
const BAMBOO := Color(0.50, 0.40, 0.20, 0.55)
const IRON := Color(0.17, 0.165, 0.16, 0.6)
const RUSTY := Color(0.33, 0.17, 0.09, 0.85)
const ALU := Color(0.44, 0.46, 0.47, 0.45)
const GREY_WOOD := Color(0.36, 0.33, 0.28, 0.85)
const WIRE := Color(0.05, 0.05, 0.05, 0.6)
const PALE := Color(0.42, 0.50, 0.50, 0.6)
## house, x, metres in from the lane, height of the pole, which way it looks, which kind
const AERIALS := [["N1", 3.1, 4.2, 2.2, 0.3, "comb"], ["N2", 11.0, 6.4, 2.6, 0.2, "comb"], ["N4", 32.3, 1.2, 2.4, 0.35, "comb"], ["N5", 39.3, 7.6, 3.0, 0.25, "comb"], ["N5", 33.7, 8.2, 2.0, 1.9, "loop"],
	["N6", 58.6, 3.4, 2.4, 0.3, "comb"], ["N7", 62.0, 8.6, 2.8, 0.15, "comb"], ["N7", 67.8, 8.4, 2.2, 0.4, "loop"], ["N8", 92.0, 8.0, 2.6, 0.2, "comb"], ["S2", 11.4, 6.6, 2.4, 0.3, "comb"], ["S3", 25.6, 5.0, 2.2, 0.25, "comb"],
	["S4", 29.4, 7.8, 2.8, 0.3, "comb"], ["S5", 38.2, 8.8, 2.6, 0.2, "comb"], ["S5", 45.9, 8.9, 3.0, 0.35, "loop"],
	["S6", 49.7, 7.0, 3.4, 0.3, "comb"], ["S6", 51.4, 7.2, 4.6, 0.0, "mast"], ["S6", 53.0, 7.0, 2.6, 0.5, "loop"], ["S6", 54.6, 7.2, 3.8, 0.1, "comb"], ["S6", 56.3, 7.0, 3.0, 1.4, "fan"], ["S6", 57.9, 6.6, 4.4, 0.0, "mast"]]
## Small things people left up here: thing, house, x, metres in, turn. Low enough to step over, and off the way.
const LEFT := [["bucket", "N4", 28.4, 1.0, 0.4], ["rope_coil", "N4", 32.2, 8.2, 0.0], ["pot", "N5", 33.8, 5.2, 0.0], ["bottle", "N5", 33.6, 5.6, 0.0], ["stool", "N5", 34.0, 6.2, 0.9],
	["crate", "S4", 29.2, 5.8, 0.3], ["water_can", "S4", 28.9, 6.6, 1.2], ["stool", "S5", 45.8, 1.3, 0.5], ["bottle", "S5", 46.2, 1.0, 0.0], ["crate", "S5", 38.4, 7.4, 0.2], ["bottle", "S5", 38.9, 7.7, 0.0],
	["bottle", "S6", 52.2, 6.2, 0.3], ["rope_coil", "S6", 53.8, 6.4, 0.0], ["crate", "S6", 55.4, 7.0, 0.1], ["bucket", "S6", 58.4, 7.2, 0.0]]

var plan: KvLanePlan
var feet := func() -> Array: return []
var far := MeshInstance3D.new()          ## what you see against the sky, also from the street
var near := MeshInstance3D.new()         ## what lies on the roofs
var deck := MeshInstance3D.new()         ## the warehouse's roof
var plank := MeshInstance3D.new()
var sag := 0.0                           ## m now, in the middle
var poles: Array[Vector3] = []           ## where aerials stand
var left: Array[Vector3] = []            ## where small things lie
var _plank: KvLanePlan.Block
var _shape: CollisionShape3D             ## what bodies stand on goes down with the plank
var _shape_y := 0.0
var _b: KvBuild


func setup(lane: KvLane) -> void:
	name = "Roofs"
	plan = lane.plan
	if lane.room:                                             # whoever moves the board in 3-A bends the plank too
		feet = func() -> Array: return lane.room.feet.call() if lane.room.feet.is_valid() else []
	_b = KvBuild.new()
	for h in plan.holds:
		if h.wide < 0.2:
			_pipe(h)
		else:
			_ladder(h)
	for a: Array in AERIALS:
		_aerial(a)
	_tank()
	_hoist()
	_gangway()
	far.mesh = _b.mesh(KvThings.material())
	_b = KvBuild.new()
	for l: Array in LEFT:
		var at := on_roof(l[1], l[2], l[3])
		left.append(at)
		_leave(l[0], Transform3D(Basis(Vector3.UP, l[4]), at))
	_corner()
	_edge()
	_wing_boards()
	near.mesh = _b.mesh(KvThings.material())
	_deck(lane)
	_make_plank(lane)
	for m: Array in [[far, "far"], [near, "near"], [deck, "deck"]]:
		m[0].name = m[1]
		m[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m[0])
	near.visibility_range_end = 90.0
	for m: MeshInstance3D in [far, near, plank]:
		m.set_instance_shader_parameter("wet", 0.8)
		m.set_instance_shader_parameter("dust", 0.12)


## Buckets, crates and ropes in a few sides: nobody holds these before their eyes. Anything else is one of our 120.
func _leave(what: String, at: Transform3D) -> void:
	match what:
		"bucket":
			_made(KvBuild.METAL)
			_b.turned(at, [[0.150, 0.26], [0.105, 0.0], [0.002, 0.0]], ALU.darkened(0.25), 12)
			_b.turned(at, [[0.003, 0.03], [0.104, 0.03], [0.146, 0.26], [0.150, 0.26]], ALU.darkened(0.5), 12)
			_b.rod([at * Vector3(0.15, 0.25, 0), at * Vector3(0.12, 0.30, 0.10), at * Vector3(0, 0.29, 0.17), at * Vector3(-0.12, 0.30, 0.10), at * Vector3(-0.15, 0.25, 0)], 0.004, IRON, 4)
		"crate":
			_made(PART)
			for k in 3:
				for s: float in [-1.0, 1.0]:
					_b.box(at * KvBuild.at(Vector3(0, 0.045 + k * 0.09, 0.15 * s)), Vector3(0.44, 0.075, 0.012), GREY_WOOD.lightened(0.1 * (k % 2)))
					_b.box(at * KvBuild.at(Vector3(0.214 * s, 0.045 + k * 0.09, 0)), Vector3(0.012, 0.075, 0.29), GREY_WOOD)
			_b.box(at * KvBuild.at(Vector3(0, 0.012, 0)), Vector3(0.42, 0.012, 0.29), GREY_WOOD.darkened(0.3))
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_b.box(at * KvBuild.at(Vector3(0.195 * c.x, 0.135, 0.13 * c.y)), Vector3(0.03, 0.27, 0.03), GREY_WOOD.darkened(0.2))
		"rope_coil":
			_made(KvBuild.CLOTH)
			for k in 4:
				var ring := []
				for i in 13:
					ring.append(at * Vector3(cos(TAU * i / 12.0) * (0.17 - 0.012 * (k % 2)), 0.012 + k * 0.021, sin(TAU * i / 12.0) * (0.15 + 0.01 * (k % 3))))
				_b.rod(ring, 0.012, Color(0.42, 0.34, 0.20, 0.95).darkened(0.12 * (k % 2)), 4)
		_:
			_b.thing(what, at)


## Where somebody stands on that house's roof, `deep` metres in from the lane.
func on_roof(id: String, x: float, deep: float) -> Vector3:
	var z := KvLanePlan.z_of(plan.plot(id).side, deep)
	return Vector3(x, plan.roof_at(id, x, z), z)


func look_from(eye: Vector3) -> void:
	var up := eye.y > plan.street(clampf(eye.x, 0.0, 119.0)) + HIGH
	near.visible = up or eye.z < -9.0                         # Farid's mat lies in the court
	deck.visible = up and eye.y > plan.data.heights.godown - 3.0


func _made(kind: int, pattern := 0) -> void:
	_b.uv2 = Vector2(kind, pattern)


# ---------------------------------------------------------------- what you climb

## Cast iron in lengths of 1.8 m, one put into the other, held by clamps. A hopper at the top takes the roof's water.
func _pipe(h: Dictionary) -> void:
	var tall: float = h.b.y - h.a.y
	var wall := Vector3(0, 0, 1) if h.a.z < 0.0 else Vector3(1, 0, 0)
	_made(KvBuild.RUST)
	_b.turned(KvBuild.at(h.a), [[0.05, tall - 0.05], [0.05, 0.02]], RUSTY.lerp(IRON, 0.45), 10)
	var y := 1.0
	while y < tall - 0.3:
		_b.turned(KvBuild.at(h.a + Vector3(0, y, 0)), [[0.052, 0.07], [0.064, 0.06], [0.064, -0.05], [0.052, -0.06]], RUSTY, 10)
		_b.box(KvBuild.at(h.a + Vector3(0, y - 0.35, 0) + wall * 0.05), Vector3(0.17, 0.035, 0.06) if wall.z > 0.5 else Vector3(0.06, 0.035, 0.17), IRON)
		y += 1.8
	_b.turned(KvBuild.at(h.a + Vector3(0, tall, 0)), [[0.115, 0.05], [0.12, 0.02], [0.115, -0.04], [0.055, -0.16]], RUSTY, 8)
	_b.turned(KvBuild.at(h.a + Vector3(0, tall, 0)), [[0.002, 0.0], [0.105, 0.049]], IRON, 8)


## Flat iron and round rungs, 28 cm apart as the hands expect them.
func _ladder(h: Dictionary) -> void:
	var tall: float = h.b.y - h.a.y
	var along := Vector3(1, 0, 0) if h.a.z < 0.0 else Vector3(0, 0, 1)
	var wall := Vector3(0, 0, 1) if h.a.z < 0.0 else Vector3(1, 0, 0)
	_made(KvBuild.RUST)
	for s: float in [-0.5, 0.5]:
		_b.box(KvBuild.at(h.a + along * h.wide * s + Vector3(0, tall * 0.5, 0)), along * 0.012 + wall * 0.045 + Vector3(0, tall, 0), RUSTY.lerp(IRON, 0.6))
	for i in int(tall / 0.28):
		var y := 0.262 + i * 0.28
		_b.rod([h.a - along * h.wide * 0.5 + Vector3(0, y, 0), h.a + along * h.wide * 0.5 + Vector3(0, y, 0)], 0.012, IRON.lerp(ALU, 0.35), 6)      # worn blank by soles
		if i % 8 == 3 and y < tall - 0.9:
			for s: float in [-0.5, 0.5]:
				_b.box(KvBuild.at(h.a + along * h.wide * s + wall * 0.05 + Vector3(0, y + 0.1, 0)), along * 0.012 + wall * 0.10 + Vector3(0, 0.03, 0), IRON)


# ---------------------------------------------------------------- aerials

func _aerial(a: Array) -> void:
	var foot := on_roof(a[0], a[1], a[2])
	poles.append(foot)
	var tall: float = a[3]
	var lean := Vector3(sin(a[1] * 5.1) * 0.05, 1.0, cos(a[1] * 3.7) * 0.05).normalized()
	var top := foot + lean * tall
	var bamboo := int(a[1] * 10.0) % 3 == 0
	_made(PART if bamboo else KvBuild.METAL)
	_b.rod([foot - Vector3(0, 0.15, 0), top], 0.021 if bamboo else 0.015, BAMBOO if bamboo else ALU, 5)
	_made(KvBuild.METAL)
	for k in 3:                                               # three wires hold it
		var out := Vector3(cos(TAU * k / 3.0 + a[1]), 0, sin(TAU * k / 3.0 + a[1])) * minf(tall * 0.28, 0.9)
		var end := foot + out
		var deck_y := plan.roof_at(a[0], end.x, end.z)
		if deck_y > -INF:
			_b.rod([foot + lean * tall * 0.72, Vector3(end.x, deck_y, end.z)], 0.003, WIRE, 3)
	var turn := Basis(Vector3.UP, a[4])
	var x := turn.x
	var z := turn.z
	match a[5]:
		"comb":                                               # one long rod with cross rods that grow shorter
			var many := 7 + int(a[1]) % 4
			_b.rod([top - x * 0.35, top + x * (many * 0.15 - 0.2)], 0.009, ALU, 4)
			for k in many:
				var c := top + x * (k * 0.15 - 0.32)
				var half := 0.42 - 0.024 * k if k != 1 else 0.36
				if (k + int(a[1])) % 9 != 4:                  # one is broken off
					_b.rod([c - z * half, c + z * half], 0.005, ALU, 3)
				if k == 1:                                    # the one the cable hangs on
					_b.rod([c - z * half, c - z * half + Vector3(0, 0.05, 0), c + z * half + Vector3(0, 0.05, 0), c + z * half], 0.005, ALU, 3)
		"loop":
			var ring := []
			for k in 13:
				ring.append(top + (z * cos(TAU * k / 12.0) + Vector3.UP * sin(TAU * k / 12.0)) * 0.34)
			_b.rod(ring, 0.006, ALU, 4)
		"fan":                                                # rods in a V, for stations that no longer exist
			for k in 5:
				_b.rod([top, top + (z * sin((k - 2) * 0.42) + Vector3.UP * cos((k - 2) * 0.42)) * 1.0], 0.004, ALU, 3)
		"mast":
			_b.rod([top, top + Vector3(0, 0.5, 0)], 0.006, ALU, 3)
			for k in 3:
				_b.turned(KvBuild.at(top - Vector3(0, 0.04 + k * 0.06, 0)), [[0.012, 0.022], [0.034, 0.006], [0.034, -0.006], [0.012, -0.022]], Color(0.65, 0.62, 0.55, 0.3), 8)
	var edge := foot + Vector3(0, 0.02, -signf(foot.z) * 1.1)     # its cable comes down the pole and runs off
	_b.rod([top, foot + lean * tall * 0.5 + x * 0.03, foot + lean * 0.05 + x * 0.03] + ([Vector3(edge.x, plan.roof_at(a[0], edge.x, edge.z) + 0.015, edge.z)] if plan.roof_at(a[0], edge.x, edge.z) > -INF else []), 0.0035, WIRE, 3)
	if a[5] == "mast" and a[1] > 55.0:                        # a long wire from mast to mast, and on to the tank
		var first := on_roof("S6", 51.4, 7.2) + Vector3(0, 4.5, 0)
		var tank := Vector3(88.1, plan.data.heights.godown + 2.35, D + 8.0)
		_b.rod(KvBuild.hang(first, top - Vector3(0, 0.1, 0), 0.10, 6) + KvBuild.hang(top - Vector3(0, 0.1, 0), tank, 0.9, 14), 0.004, WIRE, 3)
		for k in 4:
			_b.rod([first.lerp(top, 0.15 + k * 0.2) - Vector3(0, 0.09, 0), on_roof("S6", 54.0 + k * 0.1, 4.9) + Vector3(0, 0.05, 0)], 0.002, WIRE, 3)
	if a[0] == "S3":                                          # a kite that nobody got down
		_made(KvBuild.CLOTH)
		var k0 := top + x * 0.42
		for s: float in [1.0, -1.0]:
			_b.quad([k0 + Vector3(0, 0.26, 0), k0 + z * 0.24, k0 - Vector3(0, 0.26, 0), k0 - z * 0.24], x * s, [Color(0.75, 0.12, 0.10, 0.8), Color(0.75, 0.12, 0.10, 0.8), Color(0.80, 0.62, 0.15, 0.8), Color(0.80, 0.62, 0.15, 0.8)])
		_b.rod([k0 - Vector3(0, 0.26, 0), k0 - Vector3(0.1, 0.6, 0.05), k0 - Vector3(-0.05, 0.95, 0)], 0.006, Color(0.8, 0.62, 0.15, 0.9), 3)


# ---------------------------------------------------------------- the warehouse

func _block(what: String) -> KvLanePlan.Block:
	for b: KvLanePlan.Block in plan.blocks:
		if b.name == what:
			return b
	return null


## Pressed steel plates of about 1 x 1 m, bolted together, on beams.
func _tank() -> void:
	var b := _block("water tank")
	var lo := b.lo
	var hi := b.hi
	_made(KvBuild.RUST)
	for x: float in [lo.x + 0.12, (lo.x + hi.x) * 0.5, hi.x - 0.12]:
		_b.box(KvBuild.at(Vector3(x, lo.y + 0.08, (lo.z + hi.z) * 0.5)), Vector3(0.12, 0.16, hi.z - lo.z), IRON)
	var y0 := lo.y + 0.16
	var y1 := hi.y - 0.12
	for f: Array in [[Vector3(lo.x, 0, lo.z), Vector3(1, 0, 0), hi.x - lo.x, 3, Vector3(0, 0, -1)], [Vector3(lo.x, 0, hi.z), Vector3(1, 0, 0), hi.x - lo.x, 3, Vector3(0, 0, 1)],
			[Vector3(lo.x, 0, lo.z), Vector3(0, 0, 1), hi.z - lo.z, 2, Vector3(-1, 0, 0)], [Vector3(hi.x, 0, lo.z), Vector3(0, 0, 1), hi.z - lo.z, 2, Vector3(1, 0, 0)]]:
		var wide: float = f[2] / f[3]
		var tall := (y1 - y0) * 0.5
		for i in f[3]:
			for j in 2:
				_plate(f[0] + f[1] * wide * i + Vector3(0, y0 + tall * j, 0), f[1] * wide, Vector3(0, tall, 0), f[4], i * 3 + j)
	_made(KvBuild.RUST)
	_b.tin(Vector3(lo.x - 0.06, hi.y - 0.03, lo.z - 0.06), Vector3(0, -0.06, hi.z - lo.z + 0.10), Vector3(hi.x - lo.x + 0.12, 0, 0), RUSTY.lerp(PALE, 0.35), 0.15, 0.014)
	_b.box(KvBuild.at(Vector3(lo.x + 0.7, hi.y - 0.005, lo.z + 0.6)), Vector3(0.6, 0.05, 0.6), IRON)      # the hatch
	# water comes up the front, goes over the rim and out at the tap of the plan's mark
	_made(KvBuild.METAL)
	var foot := Vector3(lo.x - 0.08, lo.y, lo.z + 0.35)
	_b.rod([foot, foot + Vector3(0, 2.32, 0), foot + Vector3(0.3, 2.32, 0), foot + Vector3(0.3, 2.1, 0)], 0.022, ALU.darkened(0.3), 7)
	_b.rod([foot + Vector3(0, 0.04, 0), foot + Vector3(-1.2, 0.04, 0), Vector3(foot.x - 1.2, lo.y + 0.04, D + 0.06)], 0.022, ALU.darkened(0.3), 6)
	var tap := Vector3(lo.x, lo.y + 0.42, 10.4)
	_b.rod([tap, tap - Vector3(0.11, 0, 0), tap - Vector3(0.11, 0.06, 0)], 0.014, Color(0.5, 0.36, 0.14, 0.4), 7)
	_b.rod([tap + Vector3(-0.07, 0.05, -0.04), tap + Vector3(-0.07, 0.05, 0.04)], 0.007, IRON, 5)
	# the float outside: how full it is
	_b.rod([Vector3(lo.x - 0.05, hi.y + 0.03, lo.z + 1.35), Vector3(lo.x - 0.05, lo.y + 0.9, lo.z + 1.35)], 0.003, WIRE, 3)
	_made(KvBuild.PAINT)
	_b.box(KvBuild.at(Vector3(lo.x - 0.035, lo.y + 1.15, lo.z + 1.35)), Vector3(0.02, 1.5, 0.12), Color(0.70, 0.70, 0.62, 0.7))
	for k in 7:
		_b.box(KvBuild.at(Vector3(lo.x - 0.047, lo.y + 0.55 + k * 0.2, lo.z + 1.32)), Vector3(0.004, 0.012, 0.06), WIRE)
	_b.box(KvBuild.at(Vector3(lo.x - 0.056, lo.y + 0.9, lo.z + 1.35)), Vector3(0.02, 0.05, 0.14), Color(0.55, 0.10, 0.07, 0.6))


func _plate(a: Vector3, u: Vector3, v: Vector3, out: Vector3, n: int) -> void:
	_made(KvBuild.PAINT)
	var tone := PALE.lerp(RUSTY, 0.10 + 0.10 * absf(sin(n * 4.3)))
	var low := tone.lerp(RUSTY, 0.55)
	tone.a = 0.6
	var un := u.normalized() * 0.03
	var vn := v.normalized() * 0.03
	var e := [a + un + vn - out * 0.03, a + u - un + vn - out * 0.03, a + u - un + v - vn - out * 0.03, a + un + v - vn - out * 0.03]
	var m := (a + (u + v) * 0.5) - out * 0.002
	var i := []
	for q: Vector3 in e:                                      # the pressed middle
		i.append(m + (q - m).slide(out) * 0.55)
	for k in 4:
		var p := [e[k], e[(k + 1) % 4], i[(k + 1) % 4], i[k]]
		var side: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
		side = side if side.dot(out) > 0.0 else -side
		_b.quad(p, side, [low if k in [0, 3] else tone, low if k in [0, 1] else tone, tone, tone] if k != 0 else [low, low, tone, tone])
	_b.quad(i, out, tone)
	_made(KvBuild.RUST)                                       # the rims, bolted together
	var c := RUSTY.lerp(PALE, 0.3)
	_b.box(KvBuild.at(a + u * 0.5 + vn * 0.5), u.abs() + out.abs() * 0.05 + Vector3(0, 0.03, 0), c)
	_b.box(KvBuild.at(a + u * 0.5 + v - vn * 0.5), u.abs() + out.abs() * 0.05 + Vector3(0, 0.03, 0), c)
	_b.box(KvBuild.at(a + un * 0.5 + v * 0.5), un.abs() + out.abs() * 0.05 + v, c)
	_b.box(KvBuild.at(a + u - un * 0.5 + v * 0.5), un.abs() + out.abs() * 0.05 + v, c)


## A beam over the lane with a wheel: goods went up here.
func _hoist() -> void:
	var y: float = plan.data.heights.godown
	_made(PART)
	_b.box(KvBuild.at(Vector3(87.0, y + 0.62, D + 0.9)), Vector3(0.16, 0.20, 3.4), GREY_WOOD)
	for z: float in [D + 0.35, D + 2.4]:
		for x: float in [86.82, 87.18]:
			_b.box(KvBuild.at(Vector3(x, y + 0.36, z)), Vector3(0.10, 0.72, 0.10), GREY_WOOD.darkened(0.2))
	_made(KvBuild.RUST)
	_b.turned(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(87.0, y + 0.36, D - 0.62)), [[0.02, 0.03], [0.11, 0.03], [0.09, 0.0], [0.11, -0.03], [0.02, -0.03]], IRON, 12)
	_b.box(KvBuild.at(Vector3(87.0, y + 0.44, D - 0.62)), Vector3(0.09, 0.16, 0.03), IRON)
	_made(KvBuild.CLOTH)
	_b.rod([Vector3(87.0, y + 0.36, D - 0.73), Vector3(87.0, y - 1.1, D - 0.73)], 0.011, Color(0.42, 0.34, 0.20, 0.95), 5)
	_made(KvBuild.RUST)
	_b.rod([Vector3(87.0, y - 1.1, D - 0.73), Vector3(87.0, y - 1.22, D - 0.73), Vector3(87.05, y - 1.27, D - 0.73), Vector3(87.08, y - 1.21, D - 0.73)], 0.009, IRON, 5)


## Boards on beams along the back of the burnt house, and a rail of pipe and rope.
func _gangway() -> void:
	for b: KvLanePlan.Block in plan.blocks:
		if b.name == "gangway":
			var cross := b.hi.z - b.lo.z > b.hi.x - b.lo.x      # boards lie across the way
			var long: float = b.hi.z - b.lo.z if cross else b.hi.x - b.lo.x
			var wide: float = b.hi.x - b.lo.x if cross else b.hi.z - b.lo.z
			_made(PART)
			var n := int(long / 0.2)
			for i in n:
				var t := (i + 0.5) * long / n
				var at := Vector3((b.lo.x + b.hi.x) * 0.5, b.hi.y - 0.02 - 0.004 * absf(sin(i * 5.3)), b.lo.z + t) if cross else Vector3(b.lo.x + t, b.hi.y - 0.02 - 0.004 * absf(sin(i * 3.1)), (b.lo.z + b.hi.z) * 0.5)
				var more := 0.05 * sin(i * 7.7)
				_b.box(KvBuild.at(at), Vector3(wide + more, 0.035, long / n - 0.012) if cross else Vector3(long / n - 0.012, 0.035, wide + more), GREY_WOOD.darkened(0.25 * absf(sin(i * 2.9))))
			for s: float in [0.12, 0.88]:
				var c := Vector3(lerpf(b.lo.x, b.hi.x, s), b.lo.y + 0.055, (b.lo.z + b.hi.z) * 0.5) if cross else Vector3((b.lo.x + b.hi.x) * 0.5, b.lo.y + 0.055, lerpf(b.lo.z, b.hi.z, s))
				_b.box(KvBuild.at(c), Vector3(0.08, 0.11, long) if cross else Vector3(long, 0.11, 0.08), GREY_WOOD.darkened(0.4))
		elif b.name == "gangway rail":
			_made(KvBuild.RUST)
			var z := (b.lo.z + b.hi.z) * 0.5
			var n := int((b.hi.x - b.lo.x) / 1.4) + 1
			for i in n + 1:
				var x := lerpf(b.lo.x + 0.03, b.hi.x - 0.03, float(i) / n)
				_b.rod([Vector3(x, b.lo.y - 0.12, z), Vector3(x, b.hi.y, z)], 0.021, RUSTY, 6)
			_b.rod([Vector3(b.lo.x, b.hi.y, z), Vector3(b.hi.x, b.hi.y, z)], 0.021, RUSTY, 6)
			_made(KvBuild.CLOTH)
			for i in n:
				_b.rod(KvBuild.hang(Vector3(lerpf(b.lo.x, b.hi.x, float(i) / n), b.lo.y + 0.5, z), Vector3(lerpf(b.lo.x, b.hi.x, float(i + 1) / n), b.lo.y + 0.5, z), 0.05, 4), 0.009, Color(0.42, 0.34, 0.20, 0.95), 4)


## Your first dry corner: tin on bamboo, boards against the west wind, a mat, and what somebody left.
func _corner() -> void:
	var c := _block("tin cover")
	var x0 := c.lo.x
	var x1 := c.hi.x
	var y := c.lo.y - 2.1
	var z0 := c.lo.z
	var z1 := c.hi.z
	_made(PART)
	for x: float in [x0 + 0.08, x1 - 0.08]:
		_b.rod([Vector3(x, y, z1 - 0.12), Vector3(x, y + 2.12, z1 - 0.12)], 0.035, BAMBOO, 8)
		_b.rod([Vector3(x, y, z0 + 0.10), Vector3(x, y + 2.16, z0 + 0.10)], 0.035, BAMBOO.darkened(0.15), 8)
		_b.rod([Vector3(x, y + 2.13, z0), Vector3(x, y + 2.10, z1)], 0.028, BAMBOO, 7)
	for z: float in [z0 + 0.12, (z0 + z1) * 0.5, z1 - 0.14]:
		_b.rod([Vector3(x0 - 0.05, y + 2.15 - (z - z0) * 0.014, z), Vector3(x1 + 0.05, y + 2.15 - (z - z0) * 0.014, z)], 0.024, BAMBOO.darkened(0.1), 7)
	_made(KvBuild.CLOTH)
	for x: float in [x0 + 0.08, x1 - 0.08]:                   # bound, not nailed
		for k in 3:
			_b.turned(KvBuild.at(Vector3(x, y + 2.03 + k * 0.018, z1 - 0.12)), [[0.036, 0.008], [0.043, 0.0], [0.036, -0.008]], Color(0.45, 0.36, 0.2, 0.95), 8)
	_made(KvBuild.RUST)
	for i in 4:                                               # four sheets, one over the other
		_b.tin(Vector3(x0 - 0.08 + i * 0.78, y + 2.195 + 0.012 * (i % 2), z0 - 0.02), Vector3(0, -0.045, z1 - z0 + 0.12 - 0.05 * (i % 3)), Vector3(0.84, 0, 0), [RUSTY, RUSTY.lerp(ALU, 0.5), RUSTY.darkened(0.2), RUSTY.lerp(PALE, 0.4)][i])
	_made(KvBuild.MATT)
	for q: Array in [[0.5, 0.4], [1.9, 1.9], [2.6, 0.7]]:         # bricks keep it from flying away
		_b.box(Transform3D(Basis(Vector3.UP, q[0]), Vector3(x0 + q[0], y + 2.24, z0 + q[1])), Vector3(0.22, 0.07, 0.10), Color(0.38, 0.20, 0.14, 0.9))
	_made(PART)
	var s := _block("side board")
	for i in 11:                                              # doors, crates, whatever was there
		var wide := (s.hi.z - s.lo.z) / 11.0
		if i != 6:
			_b.box(Transform3D(Basis(Vector3.RIGHT, 0.012 * sin(i * 3.3)), Vector3((s.lo.x + s.hi.x) * 0.5, s.lo.y + 1.0 - 0.03 * absf(sin(i * 5.0)), s.lo.z + wide * (i + 0.5))), Vector3(0.022, 2.0 - 0.10 * absf(sin(i * 2.2)), wide - 0.010),
				[GREY_WOOD, GREY_WOOD.darkened(0.3), Color(0.24, 0.36, 0.36, 0.8), GREY_WOOD.lightened(0.08)][i % 4])
	for h: float in [0.35, 1.6]:
		_b.box(KvBuild.at(Vector3(s.hi.x + 0.02, s.lo.y + h, (s.lo.z + s.hi.z) * 0.5)), Vector3(0.03, 0.08, s.hi.z - s.lo.z), GREY_WOOD.darkened(0.35))
	_made(KvBuild.WOVEN)
	for m: KvLanePlan.Block in plan.blocks:                   # the one here, and Farid's in the court
		if m.name == "mat":
			_b.box(KvBuild.at((m.lo + m.hi) * 0.5), m.hi - m.lo, Color(0.50, 0.42, 0.24, 0.95))
	for t: Array in [["blanket", 0.75, 0.45, 0.02, 0.1], ["crate", 2.55, 0.50, 0.0, 0.06], ["lantern", 2.45, 0.46, -1.0, 0.4], ["small_stove", 2.6, 1.15, 0.0, 0.3], ["kettle", 2.6, 1.15, -2.0, 0.9],
			["water_can", 0.35, 1.05, 0.0, 0.2], ["newspaper", 1.6, 0.36, 0.021, 0.3], ["matchbox", 2.60, 0.38, -1.0, 0.7]]:
		var on: float = t[3]
		if on < -1.5:
			on = KvThings.shape("small_stove").get_aabb().end.y
		elif on < 0.0:
			on = KvThings.shape("crate").get_aabb().end.y
		_b.thing(t[0], Transform3D(Basis(Vector3.UP, t[4]), Vector3(x0 + t[1], y + on, z0 + t[2])))
	# bolts where the tank's plates meet: from near you count them
	_made(KvBuild.METAL)
	var b := _block("water tank")
	for f: Array in [[Vector3(b.lo.x, 0, b.lo.z), Vector3(1, 0, 0), 3.0, Vector3(0, 0, -1)], [Vector3(b.lo.x, 0, b.hi.z), Vector3(1, 0, 0), 3.0, Vector3(0, 0, 1)], [Vector3(b.lo.x, 0, b.lo.z), Vector3(0, 0, 1), 2.4, Vector3(-1, 0, 0)], [Vector3(b.hi.x, 0, b.lo.z), Vector3(0, 0, 1), 2.4, Vector3(1, 0, 0)]]:
		for h: float in [0.175, 1.12, 2.065]:
			var i := 0
			while i * 0.16 < f[2] - 0.1:
				_bolt(f[0] + f[1] * (0.08 + i * 0.16) + Vector3(0, b.lo.y + h, 0) + f[3] * 0.025, f[3])
				i += 1


func _bolt(p: Vector3, out: Vector3) -> void:
	var u := out.cross(Vector3.UP) * 0.011
	var v := Vector3.UP * 0.011
	var tip := p + out * 0.012
	var ring := [p + u, p + v, p - u, p - v]
	for k in 4:
		var a: Vector3 = ring[k]
		var b: Vector3 = ring[(k + 1) % 4]
		var n := (b - a).cross(tip - a).normalized()
		n = n if n.dot(out) > 0.0 else -n
		_b.quad([a, b, tip, tip], n, RUSTY)


## Round the warehouse's roof: a low stone rim, the rope of the plan's mark, iron stumps where a rail was.
func _edge() -> void:
	var y: float = plan.data.heights.godown
	_made(KvBuild.MATT)
	var stone := Color(0.40, 0.39, 0.36, 0.9)
	var x := 78.0
	while x < 95.9:
		_b.box(KvBuild.at(Vector3(x + 0.6, y + 0.012, D + 0.15)), Vector3(1.19, 0.05, 0.36), stone.darkened(0.18 * absf(sin(x * 3.0))))
		_b.box(KvBuild.at(Vector3(x + 0.6, y + 0.012, D + 13.86)), Vector3(1.19, 0.05, 0.34), stone.darkened(0.18 * absf(sin(x * 2.0))))
		x += 1.2
	for z in 11:
		for x_: float in [78.14, 95.86]:
			_b.box(KvBuild.at(Vector3(x_, y + 0.010, D + 0.95 + z * 1.2)), Vector3(0.34, 0.05, 1.19), stone.darkened(0.18 * absf(sin(z * 3.0 + x_))))
	_made(KvBuild.RUST)
	for k in 9:
		var tall: float = [0.9, 0.16, 0.12, 0.7, 0.9, 0.14, 0.2, 0.9, 0.1][k]
		_b.rod([Vector3(79.4 + k * 1.9, y, D + 0.12), Vector3(79.4 + k * 1.9 + (0.06 if tall < 0.8 else 0.0), y + tall, D + 0.12 - (0.05 if tall < 0.8 else 0.0))], 0.014, RUSTY, 5)
	_leave("rope_coil", KvBuild.at(Vector3(78.55, y + 0.03, 4.6)))
	_made(KvBuild.CLOTH)
	_b.rod([Vector3(78.5, y + 0.06, 4.6), Vector3(78.02, y + 0.05, 4.62), Vector3(77.93, y - 0.9, 4.63)], 0.012, Color(0.42, 0.34, 0.20, 0.95), 5)


## Two boards on the wing's roof, along its north edge: who walks there breaks no tin.
func _wing_boards() -> void:
	_made(PART)
	for k in 2:
		var z := KvLanePlan.z_of("N", 8.72 - k * 0.27)
		for i in 2:
			var a := 22.45 + i * 2.25
			_b.box(Transform3D(Basis(Vector3.UP, 0.01 * (i - k)), Vector3(a + 1.1, plan.roof_at("N3", a + 1.1, z) + 0.022, z)), Vector3(2.2, 0.032, 0.23), GREY_WOOD.darkened(0.15 * k + 0.1 * i))


## Lime plaster over the bricks, laid with a fall to the back.
func _deck(lane: KvLane) -> void:
	var y: float = plan.data.heights.godown + 0.006
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in 9:
		for iz in 7:
			for j: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				var p := Vector3(78.0 + (ix + j.x) * 2.0, y, D + (iz + j.y) * 2.0)
				var dry := 1.0 if p.x > 87.9 and p.x < 91.1 and p.z > D + 9.9 and p.z < D + 12.5 else 0.0
				st.set_normal(Vector3.UP)
				st.set_color(Color(dry, 0.35 + 0.3 * absf(sin(p.x * 1.7 + p.z * 2.3)), 0.0))
				st.add_vertex(p)
	st.set_material(lane.dress.material(["lime_wash", Color(0.66, 0.65, 0.60)]))
	st.index()
	deck.mesh = st.commit()


# ---------------------------------------------------------------- the plank

const PARTS := 16

## Two boards side by side. Each is one shape, and the same shape 3 cm lower in the middle: the engine mixes the two.
func _make_plank(lane: KvLane) -> void:
	_plank = _block("plank")
	var flat := _boards(0.0)
	var bent := _boards(SAG)
	var m := ArrayMesh.new()
	m.add_blend_shape("bend")
	var shape := []
	shape.resize(Mesh.ARRAY_MAX)
	shape[Mesh.ARRAY_VERTEX] = bent[Mesh.ARRAY_VERTEX]
	shape[Mesh.ARRAY_NORMAL] = bent[Mesh.ARRAY_NORMAL]
	var one := []
	one.resize(Mesh.ARRAY_MAX)
	for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_INDEX]:
		one[k] = flat[k]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, one, [shape])
	m.surface_set_material(0, KvThings.material())
	plank.name = "plank"
	plank.mesh = m
	add_child(plank)
	var body := lane.get_node_or_null("way")
	if body and body.get_child_count() > 0:
		var i: int = body.get_meta("blocks").find(_plank)
		for c in body.get_children():
			if c is CollisionShape3D:
				if i == 0:
					_shape = c
					_shape_y = c.position.y
				i -= 1


## [arrays] of both boards, sagging by `deep` in the middle.
func _boards(deep: float) -> Array:
	_b = KvBuild.new()
	_made(PART)
	var b := _plank
	for k in 2:
		var x := lerpf(b.lo.x, b.hi.x, 0.25 + 0.5 * k)
		var shift := 0.06 * (k * 2 - 1)
		var c := GREY_WOOD.lightened(0.10) if k == 0 else GREY_WOOD.darkened(0.12)
		var ring := []
		for i in PARTS + 1:
			var t := float(i) / PARTS
			var z := lerpf(b.lo.z, b.hi.z, t)
			var y := b.top(x, z) - deep * sin(PI * t)
			ring.append([Vector3(x - 0.094, y, z + shift), Vector3(x + 0.094, y, z + shift), Vector3(x + 0.094, y - 0.045, z + shift), Vector3(x - 0.094, y - 0.045, z + shift)])
		for i in PARTS:
			for s in 4:
				var p := [ring[i][s], ring[i][(s + 1) % 4], ring[i + 1][(s + 1) % 4], ring[i + 1][s]]
				var out: Vector3 = [Vector3.UP, Vector3.RIGHT, Vector3.DOWN, Vector3.LEFT][s]
				var n: Vector3 = (p[3] - p[0]).cross(p[1] - p[0]).normalized()
				_grain(p, n if n.dot(out) > 0.0 else -n, c, i)
		for e: int in [0, PARTS]:
			_b.quad([ring[e][0], ring[e][1], ring[e][2], ring[e][3]], Vector3(0, 0, -1 if e == 0 else 1), c.darkened(0.3))
	return _b.st.commit_to_arrays()


## As KvBuild.quad, but the grain runs on along the whole board.
func _grain(p: Array, out: Vector3, c: Color, i: int) -> void:
	var turn: bool = (p[1] - p[0]).cross(p[2] - p[0]).dot(out) > 0.0
	var long: float = (p[3] - p[0]).length()
	var uv := [Vector2(i * long, 0), Vector2(i * long, 0.19), Vector2((i + 1) * long, 0.19), Vector2((i + 1) * long, 0)]
	for j: int in [0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]:
		_b.corner(p[j], out, c, uv[j])


func _physics_process(dt: float) -> void:
	bend(dt, feet.call())


## People on it press it down: most in the middle, nothing at the ends. It comes back with one small swing.
func bend(dt: float, people: Array) -> void:
	if _plank == null:
		return
	var load := 0.0
	var at := 0.5
	for p: Vector3 in people:
		if p.x > _plank.lo.x - 0.15 and p.x < _plank.hi.x + 0.15 and p.z > _plank.lo.z and p.z < _plank.hi.z and absf(p.y - _plank.top(p.x, p.z)) < 0.25:
			var t := inverse_lerp(_plank.lo.z, _plank.hi.z, p.z)
			var much := sin(PI * t)
			if much > load:
				load = much
				at = t
	if load == 0.0 and sag == 0.0:
		return
	sag = lerpf(sag, SAG * load, 1.0 - exp(-dt * 14.0))
	if sag < 0.0002 and load == 0.0:
		sag = 0.0
	plank.set_blend_shape_value(0, sag / SAG)
	if _shape:                                                # feet stand on what they see
		_shape.position.y = _shape_y - sag * sin(PI * at)
