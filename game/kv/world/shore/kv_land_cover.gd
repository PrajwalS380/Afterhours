class_name KvLandCover
extends RefCounted
## What one can kneel behind on the big island's open land (K-66): salt under straw mats, sacks, carts, pump huts on the Salt Pans;
## boats, net frames and crates on the river's banks; drift logs and torn-out roots among the mangroves. Stones are KvGrowth's.
## Where they stand comes from tools/kv/island/ground.py, so phone and server have the same.
##   KvLandCover.bodies()       # on the server too

const FILE := "res://game/kv/world/shore/land_cover.json"
const SKINS := {"salt": 0, "sacks": 1, "cart": 2, "roof": 2, "hut": 0, "hut low": 0, "drift": 2, "roots": 2, "boat": 2, "nets": 1, "crates": 2}      ## what a bullet meets: 0 stone, 1 cloth, 2 wood
const HUT := Vector3(4.6, 2.7, 4.0)      ## outside, and how high its ceiling
const WALL := 0.28
const DOOR := 1.4
const STEP := 0.27                       ## m: each of the ten steps up to the flat roof

static var _all := []


## [[kind, x, y, z, turn, size]]: for salt the size is its height in metres
static func all() -> Array:
	if not KvGroundPlan.wanted:
		return []
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _all


static func placed(q: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, q[4]) * (Basis.IDENTITY if q[0] == "salt" else Basis.from_scale(Vector3.ONE * float(q[5]))), Vector3(q[1], q[2], q[3]))


## Half of a heap's width at its foot.
static func salt_r(high: float) -> float:
	return 0.72 + 0.57 * high


## The boxes a thing is made of for bodies and bullets: [middle, size]. Salt, logs, roots and the fallen roof are no boxes: points_of().
static func boxes_of(kind: String) -> Array:
	match kind:
		"boat": return [[Vector3(0, 0.78, 0), Vector3(4.2, 1.04, 1.30)], [Vector3(0, 0.1, 0), Vector3(2.3, 0.5, 1.1)]]
		"nets": return [[Vector3(0, 0.86, 0), Vector3(3.1, 1.62, 0.62)]]
		"crates": return [[Vector3(0, 0.66, 0), Vector3(1.9, 1.36, 1.22)]]
		"sacks": return [[Vector3(0, 0.40, 0), Vector3(2.0, 0.82, 0.96)], [Vector3(0, 0.96, 0), Vector3(1.7, 0.34, 0.8)]]
		"cart": return [[Vector3(0, 0.80, 0), Vector3(1.75, 0.84, 1.06)], [Vector3(0.1, 0.3, 0), Vector3(0.8, 0.6, 1.2)]]
		"hut", "hut low":
			var h := HUT * 0.5
			var side := (HUT.z - DOOR) * 0.5
			var out := []
			for s: float in [-1.0, 1.0]:                        # a door in each narrow side, a window in each long one
				for e: float in [-1.0, 1.0]:
					out.append([Vector3((h.x - WALL * 0.5) * s, h.y, (h.z - side * 0.5) * e), Vector3(WALL, HUT.y, side)])
					out.append([Vector3((h.x + 0.55) * 0.5 * e, h.y, (h.z - WALL * 0.5) * s), Vector3(h.x - 0.55, HUT.y, WALL)])
				out.append([Vector3((h.x - WALL * 0.5) * s, (2.15 + HUT.y) * 0.5, 0), Vector3(WALL, HUT.y - 2.15, DOOR)])
				out.append([Vector3(0, 0.45, (h.z - WALL * 0.5) * s), Vector3(1.1, 0.9, WALL)])
				out.append([Vector3(0, (1.9 + HUT.y) * 0.5, (h.z - WALL * 0.5) * s), Vector3(1.1, HUT.y - 1.9, WALL)])
			out.append([Vector3(0, -0.25, 0), Vector3(HUT.x + 0.3, 0.54, HUT.z + 0.3)])
			out.append([Vector3(0, HUT.y + 0.11, 0), Vector3(HUT.x + 0.2, 0.22, HUT.z + 0.2)])
			out.append([Vector3(1.0, 0.55, -1.05), Vector3(1.3, 1.1, 0.9)])          # the pump
			if kind == "hut":
				for k in 10:
					out.append([Vector3(-h.x + 0.15 + 0.3 * k + (h.x * 2.0 - 0.15 - 0.3 * k) * 0.5, STEP * (k + 1) * 0.5, h.z + 0.45), Vector3(h.x * 2.0 - 0.15 - 0.3 * k, STEP * (k + 1), 0.9)])
				var y := HUT.y + 0.22 + 0.42
				out.append([Vector3(0, y, -h.z), Vector3(HUT.x + 0.2, 0.84, 0.2)])                      # a parapet, open where the steps arrive and at one end
				out.append([Vector3(-h.x, y, 0.35 - 0.6), Vector3(0.2, 0.84, HUT.z - 1.3)])
				out.append([Vector3(-0.95, y, h.z), Vector3(2.7, 0.84, 0.2)])
			return out
	return []


## Corners of what has no straight sides: a list of lumps, each lump its points.
static func points_of(kind: String, size: float) -> Array:
	var out := []
	match kind:
		"salt":
			var p := PackedVector3Array()
			for ring: Array in HEAP:
				for k in 10:
					var a := TAU * k / 10.0
					p.append(Vector3(cos(a) * 1.15, 0, sin(a) * 0.92) * salt_r(size) * ring[0] + Vector3.UP * size * ring[1])
			out.append(p)
		"drift":
			var p := PackedVector3Array()
			for e: Array in [[-1.9, 0.38, 0.50], [-0.6, 0.47, 0.50], [1.9, 0.33, 0.44]]:
				for k in 8:
					p.append(Vector3(e[0], e[2] + sin(TAU * k / 8.0) * e[1], cos(TAU * k / 8.0) * e[1]))
			out.append(p)
		"roots":
			for lump: Array in [[-0.18, 0.18, 0.95, 0.75], [0.1, 1.5, 0.34, 0.52]]:      # the plate that came up with them, the stump
				var p := PackedVector3Array()
				for x: float in [lump[0], lump[1]]:
					for k in 9:
						var a := TAU * k / 9.0
						p.append(Vector3(x, maxf(lump[3] + sin(a) * lump[2] * 0.82, -0.1), cos(a) * lump[2]))
				out.append(p)
		"roof":                                                     # one side lies on the ground, the other still hangs on its posts
			out.append(PackedVector3Array([Vector3(-2.2, -0.1, 1.5), Vector3(2.2, -0.1, 1.5), Vector3(-2.2, 0.16, 1.5), Vector3(2.2, 0.10, 1.5), Vector3(-2.2, 1.62, -0.95), Vector3(2.2, 1.38, -0.95), Vector3(-2.2, -0.1, -0.95), Vector3(2.2, -0.1, -0.95)]))
	return out


const HEAP := [[1.0, 0.0], [0.85, 0.27], [0.62, 0.60], [0.34, 0.88], [0.10, 1.0]]      ## a heap from its foot up: [share of its width, of its height]


static func bodies() -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "land cover"
	b.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	b.set_meta("wide", true)
	var skins := []
	for q: Array in all():
		var w := placed(q)
		for x: Array in boxes_of(q[0]):
			var c := CollisionShape3D.new()
			var s := BoxShape3D.new()
			s.size = x[1] * w.basis.get_scale()
			c.shape = s
			c.transform = Transform3D(w.basis.orthonormalized(), w * (x[0] as Vector3))
			b.add_child(c)
			skins.append(SKINS[q[0]])
		for p: PackedVector3Array in points_of(q[0], q[5]):
			var c := CollisionShape3D.new()
			var s := ConvexPolygonShape3D.new()
			s.points = Transform3D(Basis.from_scale(w.basis.get_scale()), Vector3.ZERO) * p
			c.shape = s
			c.transform = Transform3D(w.basis.orthonormalized(), w.origin)
			b.add_child(c)
			skins.append(SKINS[q[0]])
	b.set_meta("skins", skins)
	return b


## For who fights from behind them (KvHiding.also): [[Rect2 at the height of a crouched head, y of the ground, height]], the island's
## stones too. Long things are several short ones, so no corner of it stands in the air. Made once, while the world is built.
static func hiding() -> Array:
	if not KvGroundPlan.wanted:
		return []
	if _hiding.is_empty():
		for q: Array in all():
			var w := placed(q)
			if q[0] == "salt":
				var high: float = q[5]
				if high < 1.7:
					_square(w, Vector3.ZERO, _wide_at(HEAD / high) * salt_r(high) * 0.95, high)
				else:                                                # behind this one stands: a square inside of the round
					_square(w, Vector3.ZERO, _wide_at(1.45 / high) * salt_r(high) * 0.72, high)
			elif q[0] in ["hut", "hut low"]:                          # its four corners
				_hiding.append([Rect2(w.origin.x - HUT.x * 0.5, w.origin.z - HUT.z * 0.5, HUT.x, HUT.z), q[2], HUT.y])
			elif LONG.has(q[0]):
				var l: Array = LONG[q[0]]                              # half long, half wide, high
				var n := ceili(l[0] / l[1])
				for i in n:
					_square(w, Vector3((2.0 * i + 1.0 - n) / n * l[0], 0, 0), l[1] * 0.95, l[2] * float(q[5]))
		var list := KvGrowth.all()
		for i in list.size():
			if int(list[i][0]) in [KvGrowth.KNEE, KvGrowth.BOULDER]:
				_stone(list[i], i % KvGrowth.SHAPES)
	return _hiding


static func _square(w: Transform3D, at: Vector3, half: float, high: float) -> void:
	var p := w * at
	_hiding.append([Rect2(p.x - half, p.z - half, half * 2.0, half * 2.0), KvGroundPlan.the().level(p.x, p.z), high])


static func _wide_at(t: float) -> float:
	for i in range(1, HEAP.size()):
		if t <= HEAP[i][1]:
			return lerpf(HEAP[i - 1][0], HEAP[i][0], (t - HEAP[i - 1][1]) / (HEAP[i][1] - HEAP[i - 1][1]))
	return 0.1


## A stone is cut at the height of the head: between each corner above and each below.
static func _stone(q: Array, which: int) -> void:
	var w := KvGrowth.placed(q)
	var y := KvGroundPlan.the().level(q[1], q[3])
	var over := PackedVector3Array()
	var under := PackedVector3Array()
	var top := -INF
	for v in KvGrowth._hull(which):
		var p := w * v
		top = maxf(top, p.y - y)
		if p.y - y > HEAD:
			over.append(p)
		else:
			under.append(p)
	if top < 0.75 or under.is_empty():
		return
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for a in over:
		for b in under:
			var p := a.lerp(b, (a.y - y - HEAD) / (a.y - b.y))
			lo = lo.min(Vector2(p.x, p.z))
			hi = hi.max(Vector2(p.x, p.z))
	var half := (hi - lo) * 0.5 * (0.9 if top < 1.7 else 0.72)
	if minf(half.x, half.y) > 0.24:
		_hiding.append([Rect2((lo + hi) * 0.5 - half, half * 2.0), y, top])


const HEAD := 0.65                       ## m: where the head is of who crouches
const LONG := {"boat": [2.05, 0.62, 1.3], "crates": [0.94, 0.60, 1.34], "sacks": [0.98, 0.46, 1.12], "cart": [0.86, 0.53, 1.22], "drift": [1.85, 0.40, 0.95], "nets": [1.5, 0.30, 1.7]}
static var _hiding := []
