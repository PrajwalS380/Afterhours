class_name KvPortHalls
extends Node3D
## Fish hall, ferry hall, net sheds, warehouses and the tin corners of the port quarter (K-38). Only looks: walls, posts,
## tables and benches are blocks in tools/kv/quarter/plan.py.
##   halls.roofs["N2s"]: only on level 16, the roofs that can fly (K-41): Node3D whose origin is the roof's middle
##   halls.parts["fish_hall"]: one Node3D for each, so that the fish hall can sink (level 15) and a roof can fly (level 16)

const SIDES := ["-z", "+z", "-x", "+x"]
const WALL := KvQuarterPlan.WALL
const NEAR := [22.0, 32.0, 44.0]         ## m, for each picture setting: nearer than this with everything
const LIGHT := Color(1.0, 0.74, 0.48)
const THINGS := [9.0, 14.0, 22.0]
const FAR := 60.0
const IRON := Color(0.62, 0.66, 0.62)    ## tints of a picture, not colours
const LOOSE_LEVEL := 16                  ## the tin roofs fly on this one (chapter 63)
const LOOSE_SHED := "N2s"                ## a closed one: nobody shelters in it
const LAMPS := {"ferry_hall": [Vector3(10, 4.1, 108.5), Vector3(10, 4.1, 128.0), Vector3(15.0, 2.7, 130.6)], "N3s": [Vector3(9.4, 2.35, 174.4)]}      ## x, above the floor, z

var lane: KvLane
var parts := {}
var roofs := {}
var _loose := false
var seen_as := "hall %d"                ## its name in KvSeen's table
var pieces: Array[Dictionary] = []       ## {box, near: nodes, things: nodes, plain: node}
var _b: KvSheetBuild
var _t: KvBuild
var _fine := true
var _shapes := []
var _raw: Array[Dictionary] = []
var _job := -1


static func covers(b: KvLanePlan.Block) -> bool:
	if b.group == "corners":
		return true
	return b.name != "door step" and plots().any(func(p: Dictionary) -> bool: return p.id == b.group)


static func plots() -> Array:
	return KvQuarterPlan.data().plots.filter(func(p: Dictionary) -> bool: return p.kind != "house")


func setup(lane_: KvLane) -> void:
	begin(lane_)
	finish()


## The shapes are worked out by a helper while the rest of the quarter is built. finish() waits for it and hangs them up.
func begin(lane_: KvLane) -> void:
	lane = lane_
	name = "PortHalls"
	_loose = KvSurviveNight.level == LOOSE_LEVEL
	_job = WorkerThreadPool.add_task(_shape, true, "port halls")


## In another thread: only numbers, nothing that touches the picture.
func _shape() -> void:
	for p: Dictionary in plots():
		var y := KvQuarterPlan.floor_of(lane.plan, p)
		var top: float = y + p.floors * KvQuarterPlan.STOREY
		var raw := {"p": p, "y": y, "top": top, "plain": []}
		for fine: bool in [false, true]:
			_fine = fine
			_b = KvSheetBuild.new()
			_t = KvBuild.new()
			_shapes = []
			if LAMPS.has(p.id):
				var lamps: Array = LAMPS[p.id].map(func(l: Vector3) -> Vector3: return l + Vector3(0, y, 0))
				_b.lit = func(at: Vector3, out: Vector3) -> float: return _reaches(lamps, at, out)
			match p.kind:
				"open_hall": _fish_hall(p, y, top)
				"hall": _ferry_hall(p, y, top)
				"shed": _shed(p, y, top)
				"store": _store(p, y, top)
			raw["near" if fine else "plain"] = _b.lists()
			if _loose and p.id == LOOSE_SHED:
				_b = KvSheetBuild.new()
				_shed_roof(p, top)
				raw["near roof" if fine else "plain roof"] = _b.lists()
		raw.things = _t
		raw.shapes = _shapes
		raw.lit = _b.lit
		_raw.append(raw)
	for c: Dictionary in KvQuarterPlan.data().corners:
		_t = KvBuild.new()
		_corner(c)
		var raw := {"c": c, "things": _t}
		if not _loose:
			_corner_roof(c)
		else:
			_t = KvBuild.new()
			_corner_roof(c)
			raw.roof = _t
		_raw.append(raw)


func finish() -> void:
	WorkerThreadPool.wait_for_task_completion(_job)
	for raw: Dictionary in _raw:
		var n := Node3D.new()
		add_child(n)
		if raw.has("c"):
			var c: Dictionary = raw.c
			n.name = "corner " + c.id
			parts[c.id] = n
			var m := _thing_node(n, raw.things.mesh())
			m.name = "corner"
			var all: Array[MeshInstance3D] = [m]
			if raw.has("roof"):
				var y := KvQuarterPlan.height(lane.plan, c.x - 1.2) - 0.1
				all.append(_thing_node(_loose_roof(n, c.id, Vector3(c.x, y + 2.33, c.z)), raw.roof.mesh()))
				all[1].position = -Vector3(c.x, y + 2.33, c.z)
			for q in all:
				q.set_instance_shader_parameter("wet", 0.8)
				KvThings.outside(q, 0.6)
			pieces.append({"box": AABB(Vector3(c.x - 1.2, KvQuarterPlan.height(lane.plan, c.x), c.z - 1.2), Vector3(2.4, 2.4, 2.4)), "near": [], "things": [], "plain": null})
			continue
		var p: Dictionary = raw.p
		n.name = p.id
		parts[p.id] = n
		var piece := {"box": AABB(Vector3(p.x0, raw.y - 0.8, p.z0), Vector3(p.x1 - p.x0, raw.top - raw.y + 1.6, p.z1 - p.z0)), "things": []}
		piece.near = [KvSheetBuild.node(raw.near, n, "near")]
		piece.plain = KvSheetBuild.node(raw.plain, n, "plain", false)
		if raw.has("near roof"):
			var mid := Vector3((p.x0 + p.x1) * 0.5, raw.top, (p.z0 + p.z1) * 0.5)
			var r := _loose_roof(n, p.id, mid)
			piece.roof = [KvSheetBuild.node(raw["near roof"], r, "near"), KvSheetBuild.node(raw["plain roof"], r, "plain", false)]
			for m: MeshInstance3D in piece.roof:
				m.position = -mid
		for q: Array in raw.shapes:                            # things of the first 120: their shapes come from the graphics chip, so not in the helper
			raw.things.thing(q[0], q[1], q[2])
		if raw.things.count:
			var mesh: ArrayMesh = raw.things.mesh()
			piece.things.append(_thing_node(n, _in_the_light(mesh, raw.lit) if raw.lit.is_valid() else mesh))
		pieces.append(piece)
		if p.kind == "store":                                 # nobody goes in: whatever is behind it needn't be drawn
			var h := OccluderInstance3D.new()
			var o := BoxOccluder3D.new()
			o.size = Vector3(p.x1 - p.x0 - 0.6, raw.top - raw.y - 0.4, p.z1 - p.z0 - 0.6)
			h.occluder = o
			h.position = Vector3((p.x0 + p.x1) * 0.5, (raw.y + raw.top) * 0.5, (p.z0 + p.z1) * 0.5)
			n.add_child(h)
	_raw.clear()
	_b = null
	_t = null


## A roof that can fly: move, turn or hide this node. Its origin is where the roof lies on its walls, in the middle.
func _loose_roof(to: Node3D, id: String, mid: Vector3) -> Node3D:
	var r := Node3D.new()
	r.name = "roof"
	r.position = mid
	to.add_child(r)
	roofs[id] = r
	return r


## Does a lamp of the room reach this point? 0…1
static func _reaches(lamps: Array, at: Vector3, out: Vector3) -> float:
	var k := 0.07
	for l: Vector3 in lamps:
		var d := l - at
		var far := d.length()
		k += maxf(0.0, 0.35 + 0.65 * d.dot(out) / maxf(far, 0.1)) / (1.0 + pow(far / 3.0, 2.0)) * 0.85
	return minf(k, 1.0)


## Things in a lit room: the lamps' light lies in their colours, and they shine with the room (pattern + 16).
static func _in_the_light(from: ArrayMesh, lit: Callable) -> ArrayMesh:
	var a := from.surface_get_arrays(0)
	var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var out: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var made: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in at.size():
		made[i].y += 16.0
		var k := pow(lit.call(at[i], out[i]), 1.0 / 2.2)
		c[i] = Color(c[i].r * k, c[i].g * k, c[i].b * k, c[i].a)
	a[Mesh.ARRAY_TEX_UV2] = made
	a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## A thing of the first 120 goes there. It is fetched in finish().
func _put(what: String, where: Transform3D, most: int) -> void:
	_shapes.append([what, where, most])


func _thing_node(to: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = "things"
	m.mesh = mesh
	m.material_override = KvThings.material()
	m.set_instance_shader_parameter("dust", 0.12)
	to.add_child(m)
	return m


## The city's wire.
func shine(power: float) -> void:
	for p in pieces:
		for m: MeshInstance3D in p.near + p.things + ([p.plain] if p.plain else []):
			m.set_instance_shader_parameter("room_light", Color(LIGHT, KvQuarterLook.GLOW * power))
			if m not in p.things:
				m.set_instance_shader_parameter("lamps_on", power)


func look_from(eye: Vector3, tier: int) -> void:
	var seen := KvSeen.from(eye, lane.plan.level)
	for i in pieces.size():
		var p := pieces[i]
		var gap := KvBoxYard._gap(p.box, eye)
		if p.plain == null:
			continue
		if not p.has("roof") and not KvSeen.has(seen, seen_as % i):      # behind houses; one whose roof may fly is always there
			for m: MeshInstance3D in [p.plain] + p.near + p.things:
				m.visible = false
			continue
		var fine: bool = gap < NEAR[tier] + (2.0 if p.near[0].visible else 0.0)
		p.plain.visible = not fine
		for m: MeshInstance3D in p.near:
			m.visible = fine
		for m: MeshInstance3D in p.things:
			m.visible = gap < THINGS[tier]
		if p.has("roof"):
			p.roof[0].visible = fine
			p.roof[1].visible = not fine


# ---------------------------------------------------------------- walls

## A side of a plot as one sees it from outside: {a: its lower left corner, way, out, long, flip}
static func _side(p: Dictionary, side: String, y: float) -> Dictionary:
	var o: Vector2 = KvQuarterPlan.OUT[side]
	var out := Vector3(o.x, 0, o.y)
	var way := Vector3.UP.cross(out)
	var a := Vector3(p.x0 if side in ["-x", "+z"] else p.x1, y, p.z0 if side in ["-x", "-z"] else p.z1)
	return {"a": a, "way": way, "out": out, "long": absf(p.x1 - p.x0) if o.x == 0.0 else absf(p.z1 - p.z0), "flip": side in ["-z", "+x"], "from": p.x0 if o.x == 0.0 else p.z0}


## The plan's holes in this wall, counted from its left end.
static func _gaps(p: Dictionary, side: String, s: Dictionary) -> Array:
	return KvQuarterPlan.gaps(p, side).map(func(h: Array) -> Array:
		var u0: float = h[0] - s.from
		var u1: float = h[1] - s.from
		return [s.long - u1, s.long - u0, h[2], h[3]] if s.flip else [u0, u1, h[2], h[3]])


static func _on(s: Dictionary, u: float, v: float, out := 0.0) -> Vector3:
	return s.a + s.way * u + Vector3(0, v, 0) + s.out * out


## A box on a wall: from u0 to u1, v0 to v1, from `d0` to `d1` before it.
func _strip(s: Dictionary, u0: float, u1: float, v0: float, v1: float, d0: float, d1: float, c: Color) -> void:
	var a := _on(s, u0, v0, d0)
	var b := _on(s, u1, v1, d1)
	_b.span(a.min(b), a.max(b), c)


## A pane with bars, seen from outside. `glass`: its colour, brighter where the lamp stands.
func _panes(s: Dictionary, h: Array, nu: int, nv: int, deep: float, glass: Color, frame: Color, seed_: int, inside := false) -> void:
	var du: float = (h[1] - h[0]) / nu
	var dv: float = (h[3] - h[2]) / nv
	var out: Vector3 = -s.out if inside else s.out
	for i in nu:
		for k in nv:
			var n := absi(hash(Vector3i(i, k, seed_)))
			var c := glass.darkened([0.0, 0.05, 0.10, 0.24, 0.02, 0.38, 0.07][n % 7]).lerp(Color(0.42, 0.40, 0.33), 0.04 * (n / 7 % 4))
			if n % 71 == 0:
				_b.on("boards", 0.6)                             # one went, a board took its place
				c = Color(0.8, 0.75, 0.7)
			elif n % 47 == 0:
				_b.on(KvSheetBuild.WINDOW, 1.0)
				c = Color(0.01, 0.01, 0.012)
			else:
				_b.on(KvSheetBuild.WINDOW, 1.0)
			_b.quad([_on(s, h[0] + du * i, h[2] + dv * k, -deep), _on(s, h[0] + du * (i + 1), h[2] + dv * k, -deep), _on(s, h[0] + du * (i + 1), h[2] + dv * (k + 1), -deep), _on(s, h[0] + du * i, h[2] + dv * (k + 1), -deep)], out, _behind(s, h, du, dv, i, k, deep, c) if not inside else c)
	_b.on("painted_steel", 0.5)
	for i in nu + 1:
		var w := 0.05 if i % 3 == 0 or i == nu else 0.022
		if _fine or w > 0.03:
			_strip(s, h[0] + du * i - w * 0.5, h[0] + du * i + w * 0.5, h[2], h[3], -deep - 0.02, -deep + 0.03, frame)
	for k in nv + 1:
		var w := 0.06 if k == 0 or k == nv else 0.022
		if _fine or w > 0.03:
			_strip(s, h[0], h[1], h[2] + dv * k - w * 0.5, h[2] + dv * k + w * 0.5, -deep - 0.02, -deep + 0.03, frame)


## What the lamps in the room throw on the four corners of a pane: it glows where one hangs behind it.
func _behind(s: Dictionary, h: Array, du: float, dv: float, i: int, k: int, deep: float, c: Color) -> Array:
	if not _b.lit.is_valid():
		return [c, c, c, c]
	var out := []
	for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		var b: float = pow(clampf(_b.lit.call(_on(s, h[0] + du * (i + q.x), h[2] + dv * (k + q.y), -deep - 1.4), -s.out) * 2.4 - 0.10, 0.03, 1.0), 1.0 / 1.5) * (1.0 - 0.16 * absf(h[2] + dv * (k + q.y) - 2.3))
		out.append(Color(c.r * b, c.g * b, c.b * b))
	return out


# ---------------------------------------------------------------- fish hall

const TILE := Color(0.80, 0.85, 0.84)

func _fish_hall(p: Dictionary, y: float, top: float) -> void:
	_b.on("patched_concrete", 0.62, 0.3)
	_b.sheet(Vector3(p.x0, y, p.z1), Vector3(p.x1 - p.x0, 0, 0), Vector3(0, 0, p.z0 - p.z1), Vector3.UP, Color(0.86, 0.90, 0.90), 6.0)
	for side: String in SIDES:
		_b.on("grindstone", 0.1)
		var s := _side(p, side, y)
		_b.face(_on(s, 0, -0.75), s.way * s.long, 0.75, s.out, [], Color(0.8, 0.8, 0.78), 9.0)
		_strip(s, 0, s.long, -0.14, 0.004, -0.42, 0.02, Color(0.95, 0.94, 0.9))
	var mid: float = (p.x0 + p.x1) * 0.5
	if _fine:                                                 # drains with iron grates run through its whole length
		for x: float in [mid - 5.7, mid + 5.7]:
			_b.on("bakelite", 0.5)
			_b.span(Vector3(x - 0.16, y - 0.02, p.z0 + 0.5), Vector3(x + 0.16, y + 0.003, p.z1 - 0.5), Color(0.25, 0.25, 0.25))
			_b.on("cast_iron", 0.5)
			var z: float = p.z0 + 0.55
			while z < p.z1 - 0.5:
				_b.span(Vector3(x - 0.15, y, z), Vector3(x + 0.15, y + 0.008, z + 0.03), IRON)
				z += 0.16
	var ridge := top + 1.25
	var eave := top + 0.17
	var xs := [p.x0 + 0.4, mid, p.x1 - 0.4]
	for i in 6:
		var z := lerpf(p.z0 + 0.4, p.z1 - 0.4, i / 5.0)
		for x: float in xs:
			_post(Vector3(x, y, z), top - y)
		_b.on("beam_adze", 1.0)
		var wood := Color(0.95, 0.92, 0.88)
		_b.bar(Vector3(p.x0 - 0.45, top - 0.02, z), Vector3(p.x1 + 0.45, top - 0.02, z), Vector2(0.14, 0.22), wood)
		_b.bar(Vector3(p.x0 - 0.5, eave - 0.10, z), Vector3(mid, ridge - 0.12, z), Vector2(0.12, 0.17), wood)
		_b.bar(Vector3(p.x1 + 0.5, eave - 0.10, z), Vector3(mid, ridge - 0.12, z), Vector2(0.12, 0.17), wood)
		if _fine:
			for k: float in [-1.0, 1.0]:
				_b.bar(Vector3(mid + k * 0.1, top, z), Vector3(mid + k * 5.6, lerpf(ridge, eave, 5.6 / (mid - p.x0 + 0.6)) - 0.15, z), Vector2(0.08, 0.11), wood)
				_b.bar(Vector3(mid + k * 5.6, top, z), Vector3(mid + k * 5.6, lerpf(ridge, eave, 5.6 / (mid - p.x0 + 0.6)) - 0.15, z), Vector2(0.08, 0.11), wood)
	_b.on("beam_adze", 1.0)
	if _fine:
		for k in 11:                                           # purlins
			var t := absf(k - 5.0) / 5.0
			_b.span(Vector3(lerpf(p.x0 - 0.45, p.x1 + 0.45, k / 10.0) - 0.04, lerpf(ridge, eave, t) - 0.13, p.z0 - 0.5), Vector3(lerpf(p.x0 - 0.45, p.x1 + 0.45, k / 10.0) + 0.04, lerpf(ridge, eave, t) - 0.03, p.z1 + 0.5), Color(0.85, 0.82, 0.78))
	_tin_roof(p.x0 - 0.62, p.x1 + 0.62, p.z0 - 0.62, p.z1 + 0.62, eave, ridge, mid, 38)
	for x: float in [p.x0 - 0.62, p.x1 + 0.62]:                # a board cut in points along the eaves, as railway halls have it
		_teeth(Vector3(x, eave + 0.02, p.z0 - 0.62), Vector3(0, 0, 1), p.z1 - p.z0 + 1.24, Vector3(signf(x - mid), 0, 0))
	for z: float in [p.z0 - 0.62, p.z1 + 0.62]:                # the gables: boards with gaps
		var out := Vector3(0, 0, signf(z - 50.0))
		_b.on("boards", 0.3)
		_b.turn = true
		for k: float in [-1.0, 1.0]:
			var foot := Vector3(mid + k * (mid - p.x0 + 0.6), eave, z)
			_b.quad([Vector3(mid, eave, z), foot, foot, Vector3(mid, ridge - 0.03, z)], out, Color(0.55, 0.72, 0.72))
			_b.quad([Vector3(mid, eave, z), foot, foot, Vector3(mid, ridge - 0.03, z)], -out, Color(0.5, 0.48, 0.44))
		_teeth(Vector3(p.x0 - 0.62, eave + 0.02, z), Vector3(1, 0, 0), p.x1 - p.x0 + 1.24, out)
	if not _fine:
		return
	for b: Array in KvQuarterPlan.data().furniture.fish_hall:
		var lo := Vector3(b[0], y + b[2], b[4])
		var hi := Vector3(b[1], y + b[3], b[5])
		match b[6]:
			"fish table": _fish_table(lo, hi)
			"ice chest": _ice_chest(lo, hi)
			"scale": _platform_scale(lo, hi)
			"baskets": _baskets(lo, hi)
	_b.on("cast_iron", 1.0)                                    # rails with hooks between the posts, over everybody's head
	for i in 5:
		var z0 := lerpf(p.z0 + 0.4, p.z1 - 0.4, i / 5.0)
		var z1 := lerpf(p.z0 + 0.4, p.z1 - 0.4, (i + 1) / 5.0)
		for x: float in xs:
			if (i + int(x)) % 3 == 0:
				continue
			_b.rod([Vector3(x, y + 2.55, z0), Vector3(x, y + 2.55, z1)], 0.022, IRON, 6)
			var z := z0 + 0.7
			while z < z1 - 0.5:
				_b.rod([Vector3(x, y + 2.58, z), Vector3(x + 0.03, y + 2.50, z), Vector3(x, y + 2.40, z), Vector3(x - 0.035, y + 2.33, z), Vector3(x + 0.01, y + 2.29, z), Vector3(x + 0.05, y + 2.34, z)], 0.007, Color.WHITE, 4)
				z += 0.55
	for x: float in [mid - 5.7, mid + 5.7]:                    # lamps that nobody pays for any more
		for i in 5:
			var z := lerpf(p.z0 + 0.4, p.z1 - 0.4, (i + 0.5) / 5.0)
			_b.on("bakelite", 1.0)
			_b.rod([Vector3(x, top + 0.4, z), Vector3(x, y + 3.75, z)], 0.008, Color(0.4, 0.4, 0.4), 4)
			_b.on("enamel", 1.0)
			_b.turned(KvBuild.at(Vector3(x, y + 3.5, z)), [[0.02, 0.27], [0.06, 0.22], [0.10, 0.12], [0.24, 0.02], [0.25, 0.0]], Color(0.30, 0.42, 0.36), 14)
			_b.turned(KvBuild.at(Vector3(x, y + 3.5, z)), [[0.24, 0.0], [0.09, 0.11], [0.02, 0.2]], Color(0.8, 0.8, 0.76), 14)


## A cast iron post: a foot with four bolts, a fluted shaft, a head with arms.
func _post(at: Vector3, high: float) -> void:
	_b.on("cast_iron", 0.75)
	var c := Color(0.95, 1.0, 0.96)
	if not _fine:
		_b.span(at + Vector3(-0.09, 0, -0.09), at + Vector3(0.09, high, 0.09), c)
		return
	_b.on("patched_concrete", 0.6)
	_b.span(at + Vector3(-0.13, 0, -0.13), at + Vector3(0.13, 0.42, 0.13), Color(0.95, 0.95, 0.92))
	_b.on("cast_iron", 0.8)
	_b.turned(KvBuild.at(at), [[0.075, high - 0.55], [0.078, 2.4], [0.095, 2.36], [0.095, 2.28], [0.08, 2.24], [0.092, 0.9], [0.115, 0.82], [0.115, 0.72], [0.10, 0.66], [0.105, 0.42]], c, 12)
	_b.turned(KvBuild.at(at + Vector3(0, high, 0)), [[0.15, -0.13], [0.15, -0.18], [0.12, -0.24], [0.08, -0.40], [0.095, -0.46], [0.075, -0.55]], c, 12)
	for w: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var arc := []
		for i in 7:
			var a := PI * 0.5 * i / 6.0
			arc.append(at + Vector3(0, high - 1.05 + sin(a) * 0.95, 0) + w * (0.09 + (1.0 - cos(a)) * 0.85))
		_b.rod(arc, 0.024, c, 5)
		_b.rod([at + Vector3(0, high - 0.42, 0) + w * 0.08, at + Vector3(0, high - 0.13, 0) + w * 0.72], 0.014, c, 4)


## Two slopes of tin sheets along z, no two of the same age. Some let the sky's light in, one hangs.
func _tin_roof(x0: float, x1: float, z0: float, z1: float, eave: float, ridge: float, mid: float, seed_: int, along_x := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var n := int((z1 - z0) / 0.95)
	var step := (z1 - z0) / n
	var put := func(x: float, h: float, z: float) -> Vector3: return Vector3(z, h, x) if along_x else Vector3(x, h, z)
	for i in n:
		for s: float in [-1.0, 1.0]:
			var e := x0 if s < 0.0 else x1
			var rows := 2 if _fine else 1
			for r in rows:
				var t0 := float(r) / rows
				var t1 := float(r + 1) / rows
				var za := z0 + step * i - 0.03
				var zb := za + step + 0.05
				var up := 0.012 * ((i + r) % 2) + 0.02 * (rows - r)
				var xa := lerpf(mid, e, t0)
				var xb := lerpf(mid, e, t1 + (0.012 if r == 0 and rows > 1 else 0.0))
				var ya := lerpf(ridge, eave, t0) + up
				var yb := lerpf(ridge, eave, t1) + up
				if _fine and rng.randf() < 0.035:
					yb += 0.09                                     # the wind has begun with this one
				var q := [put.call(xb, yb, za), put.call(xb, yb, zb), put.call(xa, ya, zb), put.call(xa, ya, za)]
				var out: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
				out = out if out.y > 0.0 else -out
				var old := rng.randf()
				var clear := rng.randf() < 0.07
				var c := Color.WHITE.darkened(0.35 * rng.randf())
				_b.on("rusted_tin" if old < 0.62 else "tin", 0.0)
				_b.turn = true
				_b.shift = Vector2(rng.randf() * 3.0, rng.randf() * 3.0)
				_b.quad(q, out, c if old < 0.62 else c.darkened(0.3))
				if _fine:
					_b.on("rusted_tin" if old < 0.4 else "tin", 1.0)
					_b.turn = true
					_b.quad(q.map(func(v: Vector3) -> Vector3: return v - Vector3(0, 0.006, 0)), -out, Color(0.85, 0.95, 1.0) if clear else c.darkened(0.35))
	_b.on("rusted_tin", 0.0)
	for s: float in [-1.0, 1.0]:                                # the cap over the ridge
		var a: Vector3 = put.call(mid, ridge + 0.075, z0)
		var b: Vector3 = put.call(mid, ridge + 0.075, z1)
		var d: Vector3 = put.call(s * 0.24, -0.05, 0.0)
		_b.quad([a, b, b + d, a + d], Vector3(0, 1, 0), Color(0.7, 0.7, 0.7))


func _teeth(a: Vector3, way: Vector3, long: float, out: Vector3) -> void:
	_b.on("boards", 0.2)
	_b.turn = true
	var c := Color(0.55, 0.76, 0.76)
	_b.span((a - Vector3(0, 0.2, 0) - out * 0.012).min(a + way * long + out * 0.012), (a - Vector3(0, 0.2, 0) - out * 0.012).max(a + way * long + out * 0.012), c)
	if not _fine:
		return
	var n := int(long / 0.16)
	var w := long / n
	for i in n:
		if (i * 37) % 29 == 0:
			continue
		var p := a + way * w * i - Vector3(0, 0.2, 0)
		for s: float in [1.0, -1.0]:
			_b.quad([p, p + way * w, p + way * w * 0.5 - Vector3(0, 0.13, 0), p + way * w * 0.5 - Vector3(0, 0.13, 0)], out * s, c.darkened(0.08 * (i % 3)))


## A tiled slab on two walls of brick, a rim, ice on it with a few fish that nobody fetched.
func _fish_table(lo: Vector3, hi: Vector3) -> void:
	var n := absi(hash(lo))
	_b.on(KvSheetBuild.TILES, 0.8)
	for k: float in [0.18, 0.5, 0.82]:
		var x := lerpf(lo.x, hi.x, k)
		_b.span(Vector3(x - 0.12, lo.y, lo.z + 0.12), Vector3(x + 0.12, hi.y - 0.16, hi.z - 0.12), Color(0.52, 0.66, 0.68))
	_b.span(Vector3(lo.x, hi.y - 0.16, lo.z), Vector3(hi.x, hi.y - 0.05, hi.z), TILE.darkened(0.05 * (n % 4)))
	_b.on("grindstone", 0.7, 0.3)
	for z: float in [lo.z, hi.z - 0.05]:
		_b.span(Vector3(lo.x, hi.y - 0.05, z), Vector3(hi.x, hi.y, z + 0.05), Color(1, 1, 1))
	for x: float in [lo.x, hi.x - 0.05]:
		_b.span(Vector3(x, hi.y - 0.05, lo.z + 0.05), Vector3(x + 0.05, hi.y, hi.z - 0.05), Color(1, 1, 1))
	if n % 4 == 0:
		_knife_and_board(Vector3((lo.x + hi.x) * 0.5, hi.y - 0.05, (lo.z + hi.z) * 0.5))
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = n
	var from := lo.x + 0.12 + rng.randf() * 0.4
	var to := hi.x - 0.12 - rng.randf() * 1.2
	_ice(Vector3((from + to) * 0.5, hi.y - 0.05, (lo.z + hi.z) * 0.5), Vector2((to - from) * 0.5, 0.40), 0.11, rng)
	var x := from + 0.25
	while x < to - 0.2:
		if rng.randf() < 0.75:
			var long := rng.randf_range(0.26, 0.44)
			_fish(Transform3D(Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.25, 0.25)) * Basis(Vector3.RIGHT, PI * 0.5 - 0.1), Vector3(x, hi.y + 0.075, (lo.z + hi.z) * 0.5 + rng.randf_range(-0.12, 0.12))), long, rng.randi() % 3)
		x += rng.randf_range(0.11, 0.2)


func _ice(at: Vector3, half: Vector2, high: float, rng: RandomNumberGenerator) -> void:
	_t.uv2 = Vector2(KvBuild.MATT, 0)
	_t.turned(Transform3D(Basis.from_scale(Vector3(half.x, 1, half.y)), at), [[0.0, high], [0.5, high * 0.95], [0.8, high * 0.6], [0.96, high * 0.2], [1.0, 0.0]], Color(0.72, 0.80, 0.83, 0.35), 14)
	_t.uv2 = Vector2(5, 1)
	for k in int(36 * half.x * half.y / 0.4):
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.97
		var s := rng.randf_range(0.02, 0.055)
		_t.box(Transform3D(Basis.from_euler(Vector3(rng.randf() * 3.0, rng.randf() * 3.0, 0)), at + Vector3(cos(a) * r * half.x, high * (1.0 - 0.85 * r * r * r) + 0.005, sin(a) * r * half.y)), Vector3(s, s * 0.7, s * 1.2), Color(0.80, 0.88, 0.92, 0.18).darkened(0.12 * rng.randf()))


## Lies on its side: nose at +x, `long` m.
func _fish(where: Transform3D, long: float, kind: int) -> void:
	var back: Color = [Color(0.36, 0.42, 0.47, 0.28), Color(0.55, 0.34, 0.27, 0.3), Color(0.33, 0.36, 0.30, 0.3)][kind]
	var pale := back.lerp(Color(0.86, 0.86, 0.82, 0.25), 0.75)
	_t.uv2 = Vector2(5, 0)
	var line := [[0.50, 0.012], [0.42, 0.055], [0.28, 0.105], [0.08, 0.125], [-0.14, 0.095], [-0.32, 0.045], [-0.40, 0.028]]
	const N := 8
	for i in line.size() - 1:
		for k in N:
			var q := []
			var mid := Vector3.ZERO
			for w: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var a: float = TAU * w[1] / N
				var r: float = line[w[0]][1] * long
				q.append(where * Vector3(line[w[0]][0] * long, cos(a) * r, sin(a) * r * 0.45))
				mid += Vector3(0, cos(a), sin(a) * 1.6) * 0.25
			var up := cos(TAU * (k + 0.5) / N)
			_t.quad(q, (where.basis * mid).normalized(), back.lerp(pale, smoothstep(0.45, -0.3, up)))
	for s: float in [-1.0, 1.0]:                                # tail, fin, an eye
		for side: float in [-1.0, 1.0]:
			_t.quad([where * Vector3(-0.39 * long, 0, 0.003 * side), where * Vector3(-0.53 * long, 0.11 * long * s, 0.003 * side), where * Vector3(-0.47 * long, 0.01 * long * s, 0.003 * side), where * Vector3(-0.47 * long, 0.01 * long * s, 0.003 * side)], where.basis * Vector3(0, 0, side), back)
	for side: float in [-1.0, 1.0]:
		_t.quad([where * Vector3(0.16 * long, 0.11 * long, 0.003 * side), where * Vector3(-0.02 * long, 0.18 * long, 0.003 * side), where * Vector3(-0.16 * long, 0.08 * long, 0.003 * side), where * Vector3(-0.16 * long, 0.08 * long, 0.003 * side)], where.basis * Vector3(0, 0, side), back.darkened(0.2))
		_t.turned(where * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * side), Vector3(0.39 * long, 0.022 * long, 0.024 * long * side)), [[0.0, 0.004], [0.017 * long, 0.0]], Color(0.02, 0.02, 0.02, 0.1), 6)


func _knife_and_board(at: Vector3) -> void:
	_t.uv2 = Vector2(KvBuild.WOOD, 0)
	_t.box(KvBuild.at(at + Vector3(0.2, 0.03, 0)), Vector3(0.55, 0.06, 0.38), Color(0.46, 0.37, 0.26, 0.85))
	_t.uv2 = Vector2(KvBuild.METAL, 1)
	_t.box(Transform3D(Basis(Vector3.UP, 0.5), at + Vector3(0.2, 0.066, 0.02)), Vector3(0.26, 0.004, 0.07), Color(0.42, 0.42, 0.42, 0.35))
	_t.uv2 = Vector2(KvBuild.WOOD, 0)
	_t.box(Transform3D(Basis(Vector3.UP, 0.5), at + Vector3(0.35, 0.074, -0.06)), Vector3(0.13, 0.024, 0.032), Color(0.25, 0.17, 0.11, 0.7))


## An iron-bound box lined with tin, full of broken ice, its lid leaning at the back.
func _ice_chest(lo: Vector3, hi: Vector3) -> void:
	var c: Color = [Color(0.62, 0.86, 1.0), Color(1.0, 0.9, 0.62), Color(0.72, 1.0, 0.85)][absi(hash(lo)) % 3]
	_b.on("boards", 0.8)
	var t := 0.06
	for q: Array in [[lo, Vector3(hi.x, hi.y, lo.z + t)], [Vector3(lo.x, lo.y, hi.z - t), hi], [Vector3(lo.x, lo.y, lo.z + t), Vector3(lo.x + t, hi.y, hi.z - t)], [Vector3(hi.x - t, lo.y, lo.z + t), Vector3(hi.x, hi.y, hi.z - t)]]:
		_b.span(q[0], q[1], c)
	_b.on("cast_iron", 0.8)
	for v: float in [lo.y + 0.1, hi.y - 0.14]:
		_b.span(Vector3(lo.x - 0.006, v, lo.z - 0.006), Vector3(hi.x + 0.006, v + 0.05, hi.z + 0.006), Color(0.9, 0.9, 0.9))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(lo)
	_ice(Vector3((lo.x + hi.x) * 0.5, hi.y - 0.14, (lo.z + hi.z) * 0.5), Vector2((hi.x - lo.x) * 0.5 - t, (hi.z - lo.z) * 0.5 - t), 0.16, rng)


## A platform on the floor, a pillar, a beam with its weight.
func _platform_scale(lo: Vector3, hi: Vector3) -> void:
	var m := (lo + hi) * 0.5
	_t.uv2 = Vector2(KvBuild.PAINT, 1)
	var red := Color(0.46, 0.17, 0.13, 0.6)
	_t.box(KvBuild.at(Vector3(m.x, lo.y + 0.10, m.z)), Vector3(1.1, 0.14, 1.0), red)
	_t.uv2 = Vector2(KvBuild.METAL, 1)
	_t.box(KvBuild.at(Vector3(m.x, lo.y + 0.185, m.z)), Vector3(1.02, 0.03, 0.92), Color(0.32, 0.31, 0.29, 0.5))
	_t.uv2 = Vector2(KvBuild.PAINT, 1)
	_t.rod([Vector3(m.x - 0.5, lo.y + 0.1, m.z), Vector3(m.x - 0.5, lo.y + 1.35, m.z)], 0.05, red, 8)
	_t.box(KvBuild.at(Vector3(m.x - 0.5, lo.y + 1.36, m.z)), Vector3(0.12, 0.10, 0.62), red)
	_t.uv2 = Vector2(KvBuild.METAL, 0)
	_t.box(KvBuild.at(Vector3(m.x - 0.44, lo.y + 1.46, m.z)), Vector3(0.02, 0.05, 0.72), Color(0.55, 0.43, 0.2, 0.35))
	_t.turned(KvBuild.at(Vector3(m.x - 0.44, lo.y + 1.34, m.z + 0.12)), [[0.0, 0.08], [0.035, 0.07], [0.035, 0.0], [0.0, 0.0]], Color(0.3, 0.29, 0.27, 0.5), 10)


## Round baskets in each other, askew.
func _baskets(lo: Vector3, hi: Vector3) -> void:
	_t.uv2 = Vector2(KvBuild.WOVEN, 3)
	var n := 5
	for i in n:
		var s := 0.05 * sin(i * 2.4 + lo.x)
		_t.turned(Transform3D(Basis(Vector3.RIGHT, 0.05 * sin(i * 1.7)) * Basis(Vector3.BACK, 0.05 * cos(i * 2.3)), Vector3((lo.x + hi.x) * 0.5 + s, lo.y + 0.135 * i, (lo.z + hi.z) * 0.5 - s * 0.5)), [[0.36, 0.30], [0.42, 0.33], [0.45, 0.32], [0.45, 0.29], [0.42, 0.27], [0.33, 0.02], [0.0, 0.0]], Color(0.52, 0.40, 0.23, 0.95).darkened(0.08 * (i % 3)), 18)


# ---------------------------------------------------------------- ferry hall

func _ferry_hall(p: Dictionary, y: float, top: float) -> void:
	var glass := Color(0.92, 0.94, 0.84)
	var frame := Color(1.0, 1.0, 1.0)
	for side: String in SIDES:
		var s := _side(p, side, y)
		var front := side.ends_with("x")
		var gaps := _gaps(p, side, s)
		var bays := 8 if front else 3
		var wide: float = s.long / bays
		var windows := []
		for i in bays:
			var u0 := wide * i + 0.55
			var u1 := wide * (i + 1) - 0.55
			var over: bool = gaps.any(func(g: Array) -> bool: return g[1] > u0 - 0.35 and g[0] < u1 + 0.35)
			windows.append([u0, u1, 2.75 if over else 0.95, 4.75])
		var holes: Array = gaps + windows
		_b.on("lime_wash", 0.12)
		_b.face(_on(s, 0, 0.9), s.way * s.long, top - y - 0.9, s.out, holes.map(func(h: Array) -> Array: return [h[0], h[1], h[2] - 0.9, h[3] - 0.9]), Color(0.88, 0.72, 0.46, 0.13), 9.0)
		_b.on("grindstone", 0.0)
		_b.face(_on(s, 0, -0.95), s.way * s.long, 1.85, s.out, gaps.map(func(h: Array) -> Array: return [h[0], h[1], h[2] + 0.95, h[3] + 0.95]), Color(0.92, 0.9, 0.86), 9.0)
		_b.on("lime_wash", 0.2)
		for h: Array in holes:
			_b.reveal(s.a, s.way, s.out, h, WALL, Color(0.80, 0.68, 0.50, 0.08))
		for i in bays + 1:                                       # flat pillars between the windows, with a foot and a head
			var u: float = clampf(wide * i, 0.32, s.long - 0.32)
			if gaps.any(func(g: Array) -> bool: return g[1] > u - 0.4 and g[0] < u + 0.4 and g[2] == 0.0):
				continue
			_strip(s, u - 0.30, u + 0.30, -0.9, top - y - 0.75, 0.0, 0.10, Color(0.93, 0.88, 0.76, 0.09))
			if _fine:
				_strip(s, u - 0.36, u + 0.36, -0.9, 0.35, 0.0, 0.15, Color(0.85, 0.80, 0.70, 0.22))
				_strip(s, u - 0.36, u + 0.36, top - y - 0.95, top - y - 0.75, 0.0, 0.15, Color(0.93, 0.88, 0.76, 0.05))
		_strip(s, -0.12, s.long + 0.12, top - y - 0.75, top - y - 0.45, 0.0, 0.16, Color(0.93, 0.88, 0.76, 0.09))
		_strip(s, -0.26, s.long + 0.26, top - y - 0.45, top - y - 0.28, 0.0, 0.30, Color(0.90, 0.85, 0.74, 0.18))
		_strip(s, 0, s.long, top - y - 0.28, top - y + 0.62, -0.18, 0.0, Color(0.88, 0.72, 0.46, 0.2))
		_strip(s, -0.05, s.long + 0.05, top - y + 0.62, top - y + 0.72, -0.24, 0.06, Color(0.9, 0.86, 0.76, 0.2))
		for i in windows.size():
			var h: Array = windows[i]
			_panes(s, h, 9 if front else 7, 11 if h[2] < 2.0 else 6, 0.10, glass, frame, hash(side) + i)
			_b.on("lime_wash", 0.2)
			_strip(s, h[0] - 0.1, h[1] + 0.1, h[2] - 0.10, h[2], 0.0, 0.09, Color(0.93, 0.88, 0.76, 0.15))
			_strip(s, h[0] - 0.06, h[1] + 0.06, h[3], h[3] + 0.14, 0.0, 0.06, Color(0.93, 0.88, 0.76, 0.05))
			if _fine:
				_panes(s, h, 9 if front else 7, 11 if h[2] < 2.0 else 6, 0.13, Color(0.05, 0.08, 0.13), frame, hash(side) + i, true)
		if not _fine:
			continue
		for h: Array in gaps:
			_frame(s, h, Color(0.55, 0.85, 0.80))
			if h[2] == 0.0:                                         # a roof of iron and wired glass over the door
				_awning(s, h)
		# inside: tiles as high as a hand reaches, plaster above
		var a := _on(s, s.long, 0, -WALL)
		var mirror := func(h: Array) -> Array: return [s.long - h[1], s.long - h[0], h[2], h[3]]
		var ins: Array = holes.map(mirror)
		_b.on(KvSheetBuild.TILES, 1.0, 0.3, true)
		_b.face(a, -s.way * s.long, 1.5, -s.out, ins, Color(0.42, 0.62, 0.56), 1.3)
		_b.on("teak_door", 1.0, 0.0, true)
		var rail: Array = [0.0]
		for h: Array in holes:
			if h[2] < 1.5 and h[3] > 1.5:
				rail.append_array([h[0], h[1]])
		rail.append(s.long)
		rail.sort()
		for k in rail.size() / 2:
			_strip(s, rail[k * 2] + 0.01, rail[k * 2 + 1] - 0.01, 1.5, 1.57, -WALL - 0.03, -WALL, Color.WHITE)
		_b.on("lime_wash", 1.0, 0.0, true)
		_b.face(a + Vector3(0, 1.5, 0), -s.way * s.long, top - 0.2 - y - 1.5, -s.out, ins.map(func(h: Array) -> Array: return [h[0], h[1], h[2] - 1.5, h[3] - 1.5]), Color(0.90, 0.87, 0.76, 0.10), 1.3)
	_b.on("patched_concrete", 0.0)
	_b.sheet(Vector3(p.x0 + 0.1, top + 0.01, p.z1 - 0.1), Vector3(p.x1 - p.x0 - 0.2, 0, 0), Vector3(0, 0, p.z0 - p.z1 + 0.2), Vector3.UP, Color(0.8, 0.8, 0.78), 12.0)
	if not _fine:
		return
	_checks(p, y)
	_b.on("boards", 1.0, 0.0, true)
	_b.sheet(Vector3(p.x0 + WALL, top - 0.2, p.z0 + WALL), Vector3(p.x1 - p.x0 - 2 * WALL, 0, 0), Vector3(0, 0, p.z1 - p.z0 - 2 * WALL), Vector3.DOWN, Color(0.95, 0.92, 0.82), 1.6)
	_b.on("beam_adze", 1.0, 0.0, true)
	for i in 9:
		var z := lerpf(p.z0 + 0.6, p.z1 - 0.6, i / 8.0)
		for k in 6:                                              # in pieces, or a beam could not be bright in its middle
			var x0 := lerpf(p.x0 + WALL, p.x1 - WALL, k / 6.0)
			_b.span(Vector3(x0, top - 0.52, z - 0.11), Vector3(x0 + (p.x1 - p.x0 - 2 * WALL) / 6.0, top - 0.2, z + 0.11), Color(1, 1, 1))
	for i in LAMPS.ferry_hall.size():
		_lamp(LAMPS.ferry_hall[i] + Vector3(0, y, 0), top - 0.2)
	for z: float in [104.5, 113.7, 124.0]:
		_fan(Vector3(10.0, top - 0.95, z), top - 0.4)
	for b: Array in KvQuarterPlan.data().furniture.ferry_hall:
		var lo := Vector3(b[0], y + b[2], b[4])
		var hi := Vector3(b[1], y + b[3], b[5])
		match b[6]:
			"long bench": _bench(lo, hi, Vector3.RIGHT)
			"back to back": _back_to_back(lo, hi)
			"tea counter": _counter(lo, hi)
			"tea shelf": _tea_shelf(lo, hi)
			"tickets": _tickets(lo, hi)
			"trolley": _trolley(lo, hi)
	_kettles(y)
	for q: Array in [[Vector3(p.x1 - WALL, y + 2.05, 113.6), Vector3.LEFT], [Vector3(p.x0 + WALL, y + 2.05, 114.9), Vector3.RIGHT]]:
		_ring(q[0], q[1])
	_clock(Vector3(10.0, y + 4.0, p.z0 + WALL))


## Floor tiles in two colours, worn grey where people walk from door to door.
func _checks(p: Dictionary, y: float) -> void:
	const S := 0.90
	_b.on(KvSheetBuild.TILES, 1.0, 0.2, true)
	_b.grow = 3.0
	var nx := int(ceil((p.x1 - p.x0 - 2 * WALL) / S))
	var nz := int(ceil((p.z1 - p.z0 - 2 * WALL) / S))
	var a := KvQuarterPlan.door(p, p.doors[0], -0.7)
	var b := KvQuarterPlan.door(p, p.doors[1], -0.7)
	for i in nx:
		for k in nz:
			var x0: float = p.x0 + WALL + S * i
			var z0: float = p.z0 + WALL + S * k
			var x1: float = minf(x0 + S, p.x1 - WALL)
			var z1: float = minf(z0 + S, p.z1 - WALL)
			var m := Vector2(x0 + x1, z0 + z1) * 0.5
			var worn := 1.0 - smoothstep(0.4, 2.2, Geometry2D.get_closest_point_to_segment(m, a, b).distance_to(m))
			var c := Color(0.62, 0.57, 0.47) if (i + k) % 2 else Color(0.44, 0.29, 0.23)
			_b.shift = Vector2(S * i, S * k)
			_b.quad([Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0)], Vector3.UP, c.darkened(0.05 * (hash(Vector2i(i, k)) % 3)).lerp(Color(0.50, 0.45, 0.38), worn * 0.6))


func _frame(s: Dictionary, h: Array, c: Color) -> void:
	_b.on("teak_door", 0.6)
	for u: float in [h[0], h[1] - 0.07]:
		_strip(s, u, u + 0.07, h[2], h[3], -WALL - 0.02, 0.02, c)
	_strip(s, h[0], h[1], h[3] - 0.07, h[3], -WALL - 0.02, 0.02, c)
	if h[2] > 0.0:
		_strip(s, h[0] - 0.05, h[1] + 0.05, h[2], h[2] + 0.05, -WALL - 0.05, 0.08, c)
		_strip(s, (h[0] + h[1]) * 0.5 - 0.02, (h[0] + h[1]) * 0.5 + 0.02, h[2], h[2] + 0.05, -0.2, 0.0, c)


func _awning(s: Dictionary, h: Array) -> void:
	var u0: float = h[0] - 0.9
	var u1: float = h[1] + 0.9
	_b.on("cast_iron", 0.0)
	for u: float in [u0 + 0.1, u1 - 0.1]:
		_b.rod([_on(s, u, 2.62, 0.02), _on(s, u, 2.50, 1.25)], 0.03, Color.WHITE, 5)
		var arc := []
		for i in 7:
			var a := PI * 0.5 * i / 6.0
			arc.append(_on(s, u, 2.30 + 0.28 * sin(a) - 0.02, 0.12 + 0.9 * (1.0 - cos(a))))
		_b.rod(arc, 0.018, Color.WHITE, 4)
	_b.rod([_on(s, u0, 2.50, 1.25), _on(s, u1, 2.50, 1.25)], 0.03, Color.WHITE, 5)
	for k in 6:
		_b.on("tin" if k != 3 else "rusted_tin", 0.0)
		_b.turn = true
		var a := u0 + (u1 - u0) * k / 6.0
		var b := u0 + (u1 - u0) * (k + 1) / 6.0 + 0.03
		var q := [_on(s, a, 2.66, 0.0), _on(s, b, 2.66, 0.0), _on(s, b, 2.53, 1.33), _on(s, a, 2.53, 1.33)]
		_b.quad(q, Vector3.UP, Color.WHITE.darkened(0.1 * (k % 3)))
		_b.quad(q.map(func(v: Vector3) -> Vector3: return v - Vector3(0, 0.01, 0)), Vector3.DOWN, Color(0.6, 0.6, 0.6))


func _lamp(at: Vector3, from: float) -> void:
	_b.on("bakelite", 1.0)
	_b.rod([Vector3(at.x, from, at.z), at + Vector3(0, 0.22, 0)], 0.009, Color(0.5, 0.5, 0.5), 4)
	_b.on("enamel", 1.0, 0.3, true)
	_b.turned(KvBuild.at(at), [[0.02, 0.27], [0.06, 0.22], [0.10, 0.13], [0.27, 0.03], [0.28, 0.0]], Color(0.30, 0.46, 0.40), 16)
	_b.turned(KvBuild.at(at), [[0.27, 0.0], [0.10, 0.12], [0.02, 0.2]], Color(1, 1, 1), 16)
	_b.on(KvSheetBuild.GLASS, 1.0)
	_b.turned(KvBuild.at(at), [[0.02, 0.10], [0.045, 0.05], [0.055, 0.0], [0.04, -0.045], [0.0, -0.06]], Color.WHITE, 10)


func _fan(at: Vector3, from: float) -> void:
	_b.on("cast_iron", 1.0, 0.0, true)
	_b.rod([Vector3(at.x, from, at.z), at], 0.014, Color.WHITE, 5)
	_b.turned(KvBuild.at(at), [[0.0, 0.12], [0.09, 0.09], [0.13, 0.03], [0.13, -0.03], [0.07, -0.08], [0.0, -0.09]], Color(1, 1, 1), 14)
	_b.on("teak_door", 1.0, 0.2, true)
	for k in 4:
		var t := Transform3D(Basis(Vector3.UP, PI * 0.5 * k + at.z), at) * Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0.62, 0, 0))
		_b.box(t, Vector3(0.9, 0.012, 0.15), Color.WHITE)


## Slats on iron feet, its back to the wall that `out` leaves.
func _bench(lo: Vector3, hi: Vector3, out: Vector3) -> void:
	var c := Color(0.95, 0.85, 0.7)
	_b.on("cast_iron", 1.0, 0.0, true)
	for z: float in [lo.z + 0.25, (lo.z + hi.z) * 0.5, hi.z - 0.25]:
		_b.span(Vector3(lo.x + 0.03, lo.y, z - 0.025), Vector3(lo.x + 0.08, hi.y + 0.42, z + 0.025), Color.WHITE)
		_b.span(Vector3(hi.x - 0.08, lo.y, z - 0.025), Vector3(hi.x - 0.03, hi.y - 0.03, z + 0.025), Color.WHITE)
		_b.span(Vector3(lo.x + 0.03, hi.y - 0.08, z - 0.025), Vector3(hi.x - 0.03, hi.y - 0.03, z + 0.025), Color.WHITE)
	_b.on("teak_door", 1.0, 0.2, true)
	for k in 5:
		_b.span(Vector3(lo.x + 0.07 + 0.105 * k, hi.y - 0.03, lo.z), Vector3(lo.x + 0.155 + 0.105 * k, hi.y, hi.z), c.darkened(0.06 * (k % 3)))
	for k in 3:
		_b.span(Vector3(lo.x + 0.08, hi.y + 0.12 + 0.11 * k, lo.z), Vector3(lo.x + 0.10, hi.y + 0.20 + 0.11 * k, hi.z), c.darkened(0.05 * (k % 2)))


func _back_to_back(lo: Vector3, hi: Vector3) -> void:
	var m := (lo.z + hi.z) * 0.5
	_b.on("cast_iron", 1.0, 0.0, true)
	for x: float in [lo.x + 0.2, (lo.x + hi.x) * 0.5, hi.x - 0.2]:
		_b.span(Vector3(x - 0.025, lo.y, m - 0.03), Vector3(x + 0.025, hi.y, m + 0.03), Color.WHITE)
		_b.span(Vector3(x - 0.025, lo.y + 0.36, lo.z + 0.06), Vector3(x + 0.025, lo.y + 0.41, hi.z - 0.06), Color.WHITE)
		for z: float in [lo.z + 0.06, hi.z - 0.11]:
			_b.span(Vector3(x - 0.025, lo.y, z), Vector3(x + 0.025, lo.y + 0.38, z + 0.05), Color.WHITE)
	_b.on("teak_door", 1.0, 0.25, true)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			_b.span(Vector3(lo.x, lo.y + 0.41, m + s * (0.13 + 0.105 * k) - 0.043), Vector3(hi.x, lo.y + 0.44, m + s * (0.13 + 0.105 * k) + 0.043), Color(0.9, 0.7, 0.55).darkened(0.06 * (k % 3)))
		for k in 3:
			_b.span(Vector3(lo.x, lo.y + 0.52 + 0.115 * k, m + s * 0.045 - 0.01), Vector3(hi.x, lo.y + 0.61 + 0.115 * k, m + s * 0.045 + 0.01), Color(0.9, 0.7, 0.55).darkened(0.05 * (k % 2)))


func _counter(lo: Vector3, hi: Vector3) -> void:
	_b.on(KvSheetBuild.TILES, 1.0, 0.4, true)
	_b.span(lo + Vector3(0.04, 0.1, 0.04), hi - Vector3(0.04, 0.06, 0.04), Color(0.80, 0.72, 0.50))
	_b.on("grindstone", 1.0, 0.0, true)
	_b.span(lo, Vector3(hi.x, lo.y + 0.1, hi.z), Color(0.8, 0.8, 0.8))
	_b.on("enamel", 1.0, 0.5, true)
	_b.span(Vector3(lo.x, hi.y - 0.06, lo.z), hi, Color(0.72, 0.70, 0.66))


func _tea_shelf(lo: Vector3, hi: Vector3) -> void:
	_b.on("teak_door", 1.0, 0.1, true)
	var c := Color(0.72, 0.98, 0.90)
	for z: float in [lo.z, (lo.z + hi.z) * 0.5 - 0.02, hi.z - 0.04]:
		_b.span(Vector3(lo.x + 0.75, lo.y, z), Vector3(hi.x, hi.y, z + 0.04), c)
	for v: float in [0.05, 0.62, 1.05, 1.46, 1.86]:
		_b.span(Vector3(lo.x + 0.75, lo.y + v, lo.z), Vector3(hi.x, lo.y + v + 0.03, hi.z), c)
	_b.span(Vector3(lo.x, lo.y + 0.70, lo.z), Vector3(lo.x + 0.75, lo.y + 0.76, hi.z), c)      # the bench where he cooks
	for z: float in [lo.z + 0.05, hi.z - 0.12]:
		_b.span(Vector3(lo.x + 0.03, lo.y, z), Vector3(lo.x + 0.10, lo.y + 0.7, z + 0.07), c)


## A box of boards with two barred openings where people once bought tickets.
func _tickets(lo: Vector3, hi: Vector3) -> void:
	var s := {"a": Vector3(lo.x, lo.y, hi.z), "way": Vector3.RIGHT, "out": Vector3.BACK, "long": hi.x - lo.x}
	var c := Color(0.62, 0.86, 0.80)
	var holes := [[0.7, 1.7, 1.05, 1.75], [2.9, 3.9, 1.05, 1.75]]
	_b.on("teak_door", 1.0, 0.0, true)
	_b.turn = true
	_b.face(s.a, s.way * s.long, hi.y - lo.y, s.out, holes, c, 1.2)
	_b.face(Vector3(hi.x, lo.y, hi.z), Vector3(0, 0, lo.z - hi.z), hi.y - lo.y, Vector3.RIGHT, [], c, 1.2)
	_b.on("teak_door", 1.0, 0.0, true)
	_b.sheet(Vector3(lo.x, hi.y, hi.z), Vector3(hi.x - lo.x, 0, 0), Vector3(0, 0, lo.z - hi.z), Vector3.UP, c.darkened(0.3))
	_strip(s, -0.0, s.long + 0.05, hi.y - lo.y - 0.12, hi.y - lo.y + 0.03, 0.0, 0.06, c.lightened(0.2))
	_strip(s, 0.0, s.long, 0.0, 0.16, 0.0, 0.03, c.darkened(0.2))
	for h: Array in holes:
		_b.reveal(s.a, s.way, s.out, h, 0.10, c)
		_b.on("bakelite", 1.0)
		_b.quad([_on(s, h[0], h[2], -0.10), _on(s, h[1], h[2], -0.10), _on(s, h[1], h[3], -0.10), _on(s, h[0], h[3], -0.10)], s.out, Color(0.12, 0.12, 0.12))
		_b.on("teak_door", 1.0, 0.2, true)
		_strip(s, h[0] - 0.1, h[1] + 0.1, h[2] - 0.05, h[2], 0.0, 0.18, Color.WHITE)
		_b.on("brass", 1.0, 0.0, true)
		for k in 9:
			var u := lerpf(h[0] + 0.05, h[1] - 0.05, k / 8.0)
			_b.rod([_on(s, u, h[2] + (0.14 if k in [3, 4, 5] else 0.0), -0.02), _on(s, u, h[3], -0.02)], 0.008, Color.WHITE, 5)


func _trolley(lo: Vector3, hi: Vector3) -> void:
	_b.on("boards", 1.0, 0.0, true)
	_b.span(Vector3(lo.x + 0.1, lo.y + 0.34, lo.z + 0.1), Vector3(hi.x - 0.1, lo.y + 0.42, hi.z - 0.1), Color(1.0, 0.7, 0.55))
	_b.on("cast_iron", 1.0, 0.0, true)
	for z: float in [lo.z + 0.45, hi.z - 0.45]:
		for x: float in [lo.x + 0.13, hi.x - 0.13]:
			_b.turned(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, lo.y + 0.17, z)), [[0.0, 0.03], [0.17, 0.03], [0.17, -0.03], [0.0, -0.03]], Color.WHITE, 12)
	_b.rod([Vector3(lo.x + 0.15, lo.y + 0.4, lo.z + 0.14), Vector3(lo.x + 0.15, lo.y + 1.0, lo.z + 0.02), Vector3(hi.x - 0.15, lo.y + 1.0, lo.z + 0.02), Vector3(hi.x - 0.15, lo.y + 0.4, lo.z + 0.14)], 0.018, Color.WHITE, 6)
	var m := (lo + hi) * 0.5
	_put("trunk", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(m.x, lo.y + 0.42, m.z + 0.45)), 500)
	_put("mattress_roll", Transform3D(Basis(Vector3.UP, 0.2), Vector3(m.x, lo.y + 0.42, m.z - 0.5)), 400)


func _kettles(y: float) -> void:
	for q: Array in [["sugar_tin", 13.5, 1.08, 128.5, 0.0], ["cup_stand", 13.8, 1.08, 128.55, 0.4], ["lunch_tin", 14.5, 1.08, 128.45, 0.3], ["sugar_tin", 14.8, 1.08, 128.6, 1.0], ["kettle", 15.3, 1.08, 128.55, 0.5], ["coin_box", 16.3, 1.08, 128.55, 0.1],
			["strainer", 15.7, 1.08, 128.6, 2.0], ["tray", 13.55, 1.08, 129.9, 0.0], ["pot", 13.55, 1.08, 131.6, 0.0], ["ledger", 16.75, 1.08, 128.5, 0.2],
			["stove", 16.75, 0.76, 131.0, -1.57], ["kettle", 16.75, 1.06, 131.0, 0.6], ["pot", 16.75, 0.76, 132.3, 0.0], ["kettle", 16.75, 0.76, 133.1, 2.0],
			["pot", 17.4, 0.65, 130.5, 0.0], ["sugar_tin", 17.4, 0.65, 130.9, 0.0], ["sugar_tin", 17.4, 0.65, 131.2, 0.7], ["plate", 17.4, 0.65, 131.6, 0.0], ["lunch_tin", 17.4, 1.08, 130.6, 0.0], ["oil_can", 17.4, 1.08, 131.0, 0.0], ["sugar_tin", 17.4, 1.08, 131.5, 0.0],
			["lunch_tin", 17.4, 1.08, 132.4, 0.0], ["radio", 17.4, 1.49, 130.9, -1.57], ["pot", 17.4, 1.49, 132.5, 0.0], ["plate", 17.4, 0.65, 132.4, 0.0], ["water_can", 17.4, 0.65, 133.0, 0.0], ["sack", 17.3, 0.08, 130.9, 0.3], ["bucket", 17.2, 0.08, 132.6, 0.0]]:
		_put(q[0], Transform3D(Basis(Vector3.UP, q[4]), Vector3(q[1], y + q[2], q[3])), 700)
	for q: Array in [["shoes", 2.75, 0.0, 124.0, 1.6], ["bag", 6.0, 0.44, 128.9, 0.3], ["newspaper", 7.1, 0.445, 129.5, 0.4], ["umbrella", 2.6, 0.47, 128.4, 1.5], ["bag", 11.5, 0.44, 104.3, 1.0]]:
		_put(q[0], Transform3D(Basis(Vector3.UP, q[4]), Vector3(q[1], y + q[2], q[3])), 400)


## A ring of cork and canvas for whoever falls into the water, with its rope.
func _ring(at: Vector3, out: Vector3) -> void:
	_t.uv2 = Vector2(KvBuild.PAINT, 0)
	var side := out.cross(Vector3.UP)
	for k in 8:
		var arc := []
		for i in 4:
			var a := TAU * (k + i / 3.0) / 8.0
			arc.append(at + out * 0.07 + (side * cos(a) + Vector3.UP * sin(a)) * 0.29)
		_t.rod(arc, 0.062, Color(0.62, 0.25, 0.12, 0.7) if k % 2 else Color(0.72, 0.69, 0.60, 0.7), 8)
	_t.uv2 = Vector2(KvBuild.CLOTH, 2)
	var rope := []
	for i in 25:
		var a := TAU * i / 24.0
		rope.append(at + out * 0.10 + (side * cos(a) + Vector3.UP * sin(a)) * (0.36 + 0.03 * absf(sin(a * 4.0))))
	_t.rod(rope, 0.010, Color(0.55, 0.47, 0.33, 0.95), 4)


## A big round clock without a hand to it: the sea air took them.
func _clock(at: Vector3) -> void:
	_t.uv2 = Vector2(KvBuild.WOOD, 0)
	var t := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)
	_t.turned(t, [[0.40, 0.03], [0.44, 0.09], [0.48, 0.07], [0.50, 0.0]], Color(0.28, 0.18, 0.11, 0.6), 28)
	_t.uv2 = Vector2(6, 9)
	_t.turned(t, [[0.0, 0.035], [0.41, 0.03]], Color(0.74, 0.70, 0.58, 0.5), 28)
	_t.uv2 = Vector2(KvBuild.MATT, 0)
	for k in 12:
		var w := Vector3(sin(TAU * k / 12.0), cos(TAU * k / 12.0), 0)
		_t.box(Transform3D(Basis(Vector3.BACK, -TAU * k / 12.0), at + w * 0.34 + Vector3(0, 0, 0.036)), Vector3(0.018, 0.075, 0.004), Color(0.05, 0.05, 0.05, 0.8))


# ---------------------------------------------------------------- net sheds

func _shed(p: Dictionary, y: float, top: float) -> void:
	var k := int(p.id.substr(1, 1))
	var c: Color = [Color(0.62, 0.90, 1.0), Color(0.72, 0.66, 0.58), Color(0.80, 1.0, 0.85), Color(1.0, 0.74, 0.60), Color(0.55, 0.55, 0.56), Color(0.62, 0.84, 0.92)][k - 1]
	var open_: bool = not p.doors.is_empty()
	var out_c := Color(0.92, 0.90, 0.86)
	for side: String in SIDES:
		var s := _side(p, side, y)
		var gaps := _gaps(p, side, s) if open_ else []
		_b.on("boards", 0.1)
		_b.turn = true
		_b.shift = Vector2(k * 0.7, 0)
		_b.face(_on(s, 0, 0.25), s.way * s.long, top - y - 0.25, s.out, gaps.map(func(h: Array) -> Array: return [h[0], h[1], h[2] - 0.25, h[3] - 0.25]), c, 9.0)
		_b.on("grindstone", 0.0)
		_b.face(_on(s, 0, -0.5), s.way * s.long, 0.75, s.out, gaps.map(func(h: Array) -> Array: return [h[0], h[1], h[2] + 0.5, h[3] + 0.5]), Color(0.85, 0.85, 0.82), 9.0)
		_b.on("teak_door", 0.2)
		for u: float in [0.0, s.long - 0.14]:
			_strip(s, u, u + 0.14, 0.0, top - y, 0.0, 0.035, out_c)
		_strip(s, 0, s.long, 0.25, 0.40, 0.0, 0.04, out_c)
		if side == "-x" and not open_:                          # its boats' door looks to the water
			_big_door(s, s.long * 0.5 - 1.7, 3.4, 2.65, c.darkened(0.25), "boards")
		elif not open_ and side == "+x":
			_shutter(s, 2.0, 0.95, 1.2, 1.1, c.darkened(0.3))
			_shutter(s, 6.6, 0.95, 1.2, 1.1, c.darkened(0.3))
		for h: Array in gaps:
			_b.on("teak_door", 0.3)
			_b.reveal(s.a, s.way, s.out, h, WALL, Color(0.9, 0.88, 0.84))
			_frame(s, h, Color(0.75, 0.9, 0.85))
		if open_ and _fine:
			_b.on("boards", 1.0, 0.0, true)
			_b.turn = true
			_b.face(_on(s, s.long, 0, -WALL), -s.way * s.long, top - 0.2 - y, -s.out, gaps.map(func(h: Array) -> Array: return [s.long - h[1], s.long - h[0], h[2], h[3]]), Color(0.86, 0.82, 0.76), 1.1)
		if side.ends_with("x"):                                  # the gables
			var ridge := 0.95
			_b.on("boards", 0.1)
			_b.turn = true
			var m := _on(s, s.long * 0.5, top - y)
			for q: float in [0.0, s.long]:
				_b.quad([m, _on(s, q, top - y), _on(s, q, top - y), m + Vector3(0, ridge, 0)], s.out, c)
			if _fine:
				_strip(s, s.long * 0.5 - 0.06, s.long * 0.5 + 0.06, top - y + 0.38, top - y + 0.52, 0.0, 0.9, out_c)      # a beam with a block to hoist nets
				_t.uv2 = Vector2(KvBuild.METAL, 0)
				var e := _on(s, s.long * 0.5, top - y + 0.24, 0.8)
				_t.turned(Transform3D(Basis(s.out.cross(Vector3.UP), s.out, Vector3.UP), e), [[0.0, 0.03], [0.09, 0.03], [0.07, 0.0], [0.09, -0.03], [0.0, -0.03]], Color(0.2, 0.2, 0.2, 0.6), 12)
		if _fine and side in ["-z", "+z"] and (k + int(side == "+z")) % 2 == 0:
			_hung_net(s, 1.2, 5.8, 2.75, k)
			_oars(s, 8.6 + k * 0.3)
	if _loose and p.id == LOOSE_SHED:                           # what one sees when it's gone: boards over the room, and the beams that held it
		_b.on("boards", 0.0)
		_b.sheet(Vector3(p.x0, top - 0.02, p.z1), Vector3(p.x1 - p.x0, 0, 0), Vector3(0, 0, p.z0 - p.z1), Vector3.UP, Color(0.42, 0.38, 0.34), 9.0)
		_b.on("teak_door", 0.0)
		for i in 6:
			var x := lerpf(p.x0 + 0.1, p.x1 - 0.1, i / 5.0)
			for e: float in [p.z0, p.z1]:
				_b.rod([Vector3(x, top, e), Vector3(x, top + 0.88, (p.z0 + p.z1) * 0.5)], 0.05, Color(0.5, 0.45, 0.4), 4)
	else:
		_shed_roof(p, top)
	if open_ and _fine:
		_net_room(p, y, top)


func _shed_roof(p: Dictionary, top: float) -> void:
	_tin_roof(p.z0 - 0.42, p.z1 + 0.42, p.x0 - 0.38, p.x1 + 0.38, top + 0.0, top + 1.0, (p.z0 + p.z1) * 0.5, 400 + int(p.id.substr(1, 1)), true)


func _big_door(s: Dictionary, u: float, wide: float, high: float, c: Color, what: String) -> void:
	_b.on("cast_iron", 0.0)
	_strip(s, u - 0.5, u + wide + 0.5, high + 0.04, high + 0.11, 0.0, 0.10, Color(1, 1, 1))
	for i in 2:
		var u0 := u + wide * 0.5 * i + 0.01
		var u1 := u0 + wide * 0.5 - 0.02
		_b.on(what, 0.05)
		_b.turn = true
		_strip(s, u0, u1, 0.03, high, 0.0, 0.07, c)
		if not _fine:
			continue
		_b.on("teak_door" if what == "boards" else "painted_steel", 0.0)
		for v: float in [0.25, high * 0.5, high - 0.3]:
			_strip(s, u0 + 0.03, u1 - 0.03, v, v + 0.14, 0.07, 0.10, c.lightened(0.15))
		_b.bar(_on(s, u0 + 0.1, 0.40, 0.083), _on(s, u1 - 0.1, high * 0.5, 0.083), Vector2(0.12, 0.02), c.lightened(0.1))
		_b.on("cast_iron", 0.0)
		for q: float in [u0 + 0.3, u1 - 0.3]:
			_strip(s, q - 0.03, q + 0.03, high - 0.05, high + 0.18, 0.07, 0.115, Color.WHITE)
	if _fine:
		_put("padlock", Transform3D(Basis(s.way, Vector3.UP, s.out), _on(s, u + wide * 0.5, 1.12, 0.12)), 300)


func _shutter(s: Dictionary, u: float, v: float, wide: float, high: float, c: Color) -> void:
	_b.on("teak_door", 0.2)
	_strip(s, u - 0.08, u + wide + 0.08, v - 0.08, v + high + 0.08, 0.0, 0.03, Color(0.95, 0.92, 0.86))
	for i in 2:
		_strip(s, u + wide * 0.5 * i + 0.008, u + wide * 0.5 * (i + 1) - 0.008, v, v + high, 0.03, 0.055, c)
		if _fine:
			for k in 7:
				_strip(s, u + wide * 0.5 * i + 0.06, u + wide * 0.5 * (i + 1) - 0.06, v + 0.08 + k * (high - 0.16) / 7.0, v + 0.08 + (k + 0.6) * (high - 0.16) / 7.0, 0.055, 0.068, c.lightened(0.1))


## A net over a pole along the wall, drawn as threads.
func _hung_net(s: Dictionary, u0: float, long: float, high: float, k: int) -> void:
	_t.uv2 = Vector2(KvBuild.WOOD, 0)
	_t.rod([_on(s, u0 - 0.2, high, 0.12), _on(s, u0 + long + 0.2, high, 0.12)], 0.03, Color(0.42, 0.34, 0.25, 0.85), 6)
	var c: Color = [Color(0.25, 0.45, 0.40, 0.95), Color(0.46, 0.30, 0.20, 0.95), Color(0.28, 0.36, 0.50, 0.95)][k % 3]
	var hangs := func(u: float, v: float) -> Vector3:
		var low: float = 1.7 + 0.35 * sin(u * 1.7 + k)
		return _on(s, u0 + u, high - v * low - 0.12 * v * absf(sin(u * 2.6)), 0.10 + 0.07 * sin(v * PI) * (1.0 + 0.5 * sin(u * 4.0)))
	_t.uv2 = Vector2(KvBuild.CLOTH, 2)
	for way: float in [1.0, -1.0]:
		var n := int((long + 1.8) / 0.17)
		for i in n:
			var line := []
			for j in 7:
				var v := j / 6.0
				var u := i * 0.17 - 1.8 * (1.0 - v if way > 0.0 else v)
				if u >= 0.0 and u <= long:
					line.append(hangs.call(u, v))
			if line.size() > 1:
				_t.rod(line, 0.006, c, 3)
	_t.uv2 = Vector2(KvBuild.PAINT, 0)
	for i in 10:
		_t.turned(KvBuild.at(hangs.call(long * (i + 0.5) / 10.0, 1.0)), [[0.0, 0.05], [0.045, 0.03], [0.045, -0.03], [0.0, -0.05]], [Color(0.68, 0.34, 0.14, 0.6), Color(0.72, 0.69, 0.60, 0.6)][i % 2], 7)


func _oars(s: Dictionary, u: float) -> void:
	_t.uv2 = Vector2(KvBuild.WOOD, 0)
	for i in 3:
		var a := _on(s, u + 0.28 * i, -0.02, 0.30)
		var b := _on(s, u + 0.28 * i + 0.12, 2.75, 0.06)
		_t.rod([a.lerp(b, 0.25), b], 0.024, Color(0.52, 0.42, 0.30, 0.8), 6)
		var w := (b - a).normalized()
		var side: Vector3 = s.way
		_t.box(Transform3D(Basis(side, w, side.cross(w)), a.lerp(b, 0.13)), Vector3(0.14, 0.75, 0.022), [Color(0.55, 0.30, 0.20, 0.7), Color(0.30, 0.42, 0.50, 0.7), Color(0.60, 0.56, 0.46, 0.7)][i])


## Where people mended nets: a bench, a boat on its side, coils, a lantern. Nets hang from the roof like curtains.
func _net_room(p: Dictionary, y: float, top: float) -> void:
	_b.on("boards", 1.0, 0.0, true)
	_b.sheet(Vector3(p.x0, y, p.z1), Vector3(p.x1 - p.x0, 0, 0), Vector3(0, 0, p.z0 - p.z1), Vector3.UP, Color(0.72, 0.66, 0.58), 1.1)
	_b.sheet(Vector3(p.x0, top - 0.2, p.z0), Vector3(p.x1 - p.x0, 0, 0), Vector3(0, 0, p.z1 - p.z0), Vector3.DOWN, Color(0.62, 0.56, 0.48), 1.1)
	_b.on("beam_adze", 1.0, 0.0, true)
	for i in 6:
		var x := lerpf(p.x0 + 0.5, p.x1 - 0.5, i / 5.0)
		for k in 5:
			_b.span(Vector3(x - 0.08, top - 0.40, lerpf(p.z0 + WALL, p.z1 - WALL, k / 5.0)), Vector3(x + 0.08, top - 0.2, lerpf(p.z0 + WALL, p.z1 - WALL, (k + 1) / 5.0)), Color(1, 1, 1))
	_lamp(LAMPS.N3s[0] + Vector3(0, y, 0), top - 0.2)
	for b: Array in KvQuarterPlan.data().furniture.N3s:
		var lo := Vector3(b[0], y + b[2], b[4])
		var hi := Vector3(b[1], y + b[3], b[5])
		match b[6]:
			"net bench":
				_b.on("boards", 1.0, 0.0, true)
				_b.span(Vector3(lo.x, hi.y - 0.07, lo.z), hi, Color(1, 0.95, 0.88))
				for x: float in [lo.x + 0.1, hi.x - 0.2]:
					for z: float in [lo.z + 0.08, hi.z - 0.18]:
						_b.span(Vector3(x, lo.y, z), Vector3(x + 0.1, hi.y - 0.07, z + 0.1), Color(0.85, 0.8, 0.74))
				for q: Array in [["thread_rolls", 0.6, 0.2], ["knife", 1.2, 1.0], ["shears", 1.8, 0.4], ["rope_coil", 2.7, 0.0], ["tool_roll", 3.4, 0.2]]:
					_put(q[0], Transform3D(Basis(Vector3.UP, q[2]), Vector3(lo.x + q[1], hi.y, (lo.z + hi.z) * 0.5)), 500)
			"net shelf":
				_b.on("boards", 1.0, 0.0, true)
				for v: float in [0.1, 0.7, 1.3, 1.86]:
					_b.span(Vector3(lo.x, lo.y + v, lo.z), Vector3(hi.x, lo.y + v + 0.035, hi.z), Color(0.9, 0.86, 0.8))
				for z: float in [lo.z, hi.z - 0.05]:
					for x: float in [lo.x, hi.x - 0.05]:
						_b.span(Vector3(x, lo.y, z), Vector3(x + 0.05, hi.y, z + 0.05), Color(0.8, 0.76, 0.7))
				for q: Array in [["rope_coil", 0.135, 0.5], ["rope_coil", 0.135, 1.5], ["sack", 0.735, 0.5], ["bucket", 0.735, 1.6], ["lantern", 1.335, 0.4], ["oil_can", 1.335, 1.0], ["water_can", 1.335, 1.6]]:
					_put(q[0], KvBuild.at(Vector3((lo.x + hi.x) * 0.5, lo.y + q[1], lo.z + q[2])), 500)
			"net pile": _pile(lo, hi)
			"boat": _boat(lo, hi)
	for q: Array in [[p.x0 + 5.2, 1.6, 0], [p.x0 + 11.6, 1.3, 1]]:      # nets over the beams: they leave a way through
		_curtain(Vector3(q[0], top - 0.42, p.z0 + 0.5), 2.4 if q[2] == 0 else 2.0, 1.0, q[2])
	for i in 9:                                               # floats on a string along the wall
		_t.uv2 = Vector2(KvBuild.PAINT, 0)
		_t.turned(Transform3D(Basis(Vector3.RIGHT, 0.3 * sin(i * 2.0)), Vector3(p.x0 + 9.4 + 0.24 * i, y + 2.05 - 0.10 * sin(PI * i / 8.0), p.z1 - WALL - 0.10)), [[0.0, 0.11], [0.06, 0.09], [0.085, 0.0], [0.06, -0.09], [0.0, -0.11]], [Color(0.68, 0.34, 0.14, 0.6), Color(0.72, 0.69, 0.60, 0.6), Color(0.28, 0.44, 0.48, 0.6)][i % 3], 9)


func _pile(lo: Vector3, hi: Vector3) -> void:
	var m := (lo + hi) * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	_t.uv2 = Vector2(KvBuild.WOVEN, 2)
	var half := Vector2(hi.x - lo.x, hi.z - lo.z) * 0.5
	var high := hi.y - lo.y
	_t.turned(Transform3D(Basis.from_scale(Vector3(half.x, 1, half.y)), Vector3(m.x, lo.y, m.z)), [[0.0, high * 0.9], [0.4, high * 0.85], [0.75, high * 0.5], [0.95, 0.08], [1.0, 0.0]], Color(0.30, 0.42, 0.38, 0.95), 14)
	_t.uv2 = Vector2(KvBuild.CLOTH, 2)
	for k in 22:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.75
		var line := []
		for i in 7:
			var q := a + i * 0.18
			var s := clampf(r + 0.1 * sin(i + k * 2.0), 0.05, 0.95)
			line.append(Vector3(m.x + cos(q) * s * half.x, lo.y + high * (0.94 - 0.8 * s * s) + 0.02, m.z + sin(q) * s * half.y))
		_t.rod(line, 0.02, Color(0.30, 0.45, 0.40, 0.95).lightened(0.2 * rng.randf()), 4)


## A small boat, bottom up on two trestles.
func _boat(lo: Vector3, hi: Vector3) -> void:
	var m := (lo + hi) * 0.5
	var long := hi.x - lo.x
	_b.on("boards", 1.0, 0.0, true)
	for x: float in [lo.x + 1.0, hi.x - 1.0]:
		_b.span(Vector3(x - 0.05, lo.y + 0.38, lo.z + 0.05), Vector3(x + 0.05, lo.y + 0.48, hi.z - 0.05), Color(0.9, 0.85, 0.8))
		for z: float in [lo.z + 0.1, hi.z - 0.2]:
			_b.span(Vector3(x - 0.05, lo.y, z), Vector3(x + 0.05, lo.y + 0.38, z + 0.1), Color(0.8, 0.75, 0.7))
	const NU := 12
	const NV := 8
	var hull := func(i: int, k: int) -> Vector3:
		var t := i / float(NU) * 2.0 - 1.0
		var full := pow(maxf(1.0 - t * t, 0.0), 0.55)
		var a := PI * k / NV
		return Vector3(m.x + t * long * 0.5, lo.y + 0.48 + 0.07 * t * t + sin(a) * 0.58 * (0.25 + 0.75 * full), m.z - cos(a) * 0.62 * full)
	for i in NU:
		for k in NV:
			var q := [hull.call(i, k), hull.call(i + 1, k), hull.call(i + 1, k + 1), hull.call(i, k + 1)]
			var out: Vector3 = (((q[0] + q[1] + q[2] + q[3]) as Vector3) * 0.25 - Vector3((q[0].x + q[1].x) * 0.5, lo.y + 0.5, m.z)).normalized()
			_b.quad(q, out, Color(1.0, 0.62, 0.48) if k in [0, NV - 1] else Color(0.55, 0.85, 0.95).darkened(0.12 * (k % 2)))
	_b.on("beam_adze", 1.0, 0.0, true)
	var keel := []
	for i in range(1, NU):
		keel.append(hull.call(i, NV / 2) + Vector3(0, 0.02, 0))
	for i in keel.size() - 1:
		_b.bar(keel[i], keel[i + 1], Vector2(0.05, 0.08), Color.WHITE)


func _curtain(at: Vector3, long: float, _u: float, k: int) -> void:
	_t.uv2 = Vector2(KvBuild.CLOTH, 2)
	var c := Color(0.42, 0.34, 0.25, 0.95) if k else Color(0.28, 0.44, 0.40, 0.95)
	var hangs := func(u: float, v: float) -> Vector3:
		return at + Vector3(0.10 * sin(u * 5.0 + k) * v, -v * (1.25 + 0.3 * sin(u * 2.0)), u)
	for way: float in [1.0, -1.0]:
		for i in int((long + 1.4) / 0.13):
			var line := []
			for j in 6:
				var v := j / 5.0
				var u := i * 0.13 - 1.4 * (1.0 - v if way > 0.0 else v)
				if u >= 0.0 and u <= long:
					line.append(hangs.call(u, v))
			if line.size() > 1:
				_t.rod(line, 0.005, c, 3)


# ---------------------------------------------------------------- warehouses

## Brick, three floors, a door for lorries, small windows behind iron, a beam with a hook under the roof.
func _store(p: Dictionary, y: float, top: float) -> void:
	var k := int(p.id.substr(1, 1))
	var brick: Color = [Color(0.95, 0.86, 0.80), Color(0.82, 0.78, 0.76), Color(1.0, 0.92, 0.84), Color(0.88, 0.76, 0.70)][k - 1]
	var band := Color(0.86, 0.82, 0.72, 0.45)
	var high := top - y
	for side: String in SIDES:
		var s := _side(p, side, y)
		var bays := int(round(s.long / 4.6))
		var wide: float = s.long / bays
		_b.on("brick", 0.05)
		_b.shift = Vector2(k * 1.3, 0)
		var holes := []
		for i in bays:
			for f in 3:
				if f == 0 and (i in [1, bays - 2]):
					continue
				var u := wide * (i + 0.5)
				holes.append([u - 0.55, u + 0.55, 1.3 + f * 2.85, 2.75 + f * 2.85])
		_b.face(_on(s, 0, 0.75), s.way * s.long, high - 0.75, s.out, holes.map(func(h: Array) -> Array: return [h[0], h[1], h[2] - 0.75, h[3] - 0.75]), brick, 12.0)
		_b.on("grindstone", 0.0)
		_b.face(_on(s, 0, -1.0), s.way * s.long, 1.75, s.out, [], Color(0.75, 0.75, 0.72), 12.0)
		_b.on("brick", 0.05)
		for i in bays + 1:
			var u: float = clampf(wide * i, 0.35, s.long - 0.35)
			_strip(s, u - 0.35, u + 0.35, -1.0, high - 0.6, 0.0, 0.14, brick.darkened(0.06))
		_b.on("lime_wash", 0.0)
		for v: float in [3.62, 6.46]:
			_strip(s, 0, s.long, v, v + 0.16, 0.0, 0.17, band)
		_strip(s, -0.18, s.long + 0.18, high - 0.6, high - 0.35, 0.0, 0.22, band)
		_strip(s, -0.30, s.long + 0.30, high - 0.35, high - 0.2, 0.0, 0.34, band)
		_b.on("brick", 0.0)
		_strip(s, 0, s.long, high - 0.2, high + 0.75, -0.22, 0.0, brick.darkened(0.1))
		_b.on("grindstone", 0.0)
		_strip(s, -0.05, s.long + 0.05, high + 0.75, high + 0.85, -0.3, 0.07, Color(0.9, 0.9, 0.88))
		for i in holes.size():
			var h: Array = holes[i]
			_b.on("brick", 0.3)
			_b.reveal(s.a, s.way, s.out, h, 0.18, brick.darkened(0.2))
			var n := absi(hash(Vector3i(i, k, hash(side))))
			if n % 5 == 0:                                       # bricked up
				_b.on("brick", 0.1)
				_b.shift = Vector2(0.3, 0.1)
				_b.quad([_on(s, h[0], h[2], -0.08), _on(s, h[1], h[2], -0.08), _on(s, h[1], h[3], -0.08), _on(s, h[0], h[3], -0.08)], s.out, Color(0.75, 0.72, 0.72))
			else:
				_panes(s, h, 3, 4, 0.16, Color(0.02, 0.025, 0.03) if n % 9 else Color(0.62, 0.50, 0.34), Color(0.95, 0.95, 0.95), n)
				if _fine and h[2] < 3.0:
					_b.on("cast_iron", 0.2)
					for q in 6:
						_b.rod([_on(s, lerpf(h[0] + 0.1, h[1] - 0.1, q / 5.0), h[2], -0.05), _on(s, lerpf(h[0] + 0.1, h[1] - 0.1, q / 5.0), h[3], -0.05)], 0.011, Color.WHITE, 4)
			_b.on("grindstone", 0.0)
			_strip(s, h[0] - 0.12, h[1] + 0.12, h[2] - 0.11, h[2], 0.0, 0.10, Color(0.95, 0.94, 0.9))
			if _fine:                                             # a flat arch of standing bricks
				_b.on("brick", 0.1)
				_b.turn = true
				_strip(s, h[0] - 0.14, h[1] + 0.14, h[3], h[3] + 0.24, 0.0, 0.03, brick.lightened(0.1))
		for i: int in [1, bays - 2]:
			var u := wide * (i + 0.5)
			_b.on("grindstone", 0.0)
			for q: float in [u - 1.95, u + 1.65]:
				_strip(s, q, q + 0.3, -0.95, 3.3, 0.0, 0.16, Color(0.9, 0.88, 0.84))
			_strip(s, u - 1.95, u + 1.95, 3.0, 3.35, 0.0, 0.17, Color(0.95, 0.93, 0.88))
			_big_door(s, u - 1.62, 3.24, 2.86, [Color(0.75, 0.95, 1.0), Color(1.0, 0.72, 0.58), Color(0.85, 1.0, 0.85)][(k + i) % 3], "rusted_tin" if (k + i) % 2 else "tin")
			if _fine:
				_b.on("cast_iron", 0.0)
				_b.span((_on(s, u - 0.09, high - 1.0, -0.1)).min(_on(s, u + 0.09, high - 0.78, 1.5)), (_on(s, u - 0.09, high - 1.0, -0.1)).max(_on(s, u + 0.09, high - 0.78, 1.5)), Color.WHITE)
				_t.uv2 = Vector2(KvBuild.METAL, 0)
				_t.rod([_on(s, u, high - 1.0, 1.35), _on(s, u, high - 2.3, 1.35)], 0.012, Color(0.2, 0.19, 0.18, 0.6), 4)
				var bend := []
				for q in 9:
					bend.append(_on(s, u + sin(q * 0.55) * 0.09, high - 2.38 - 0.09 * (1.0 - cos(q * 0.55)), 1.35))
				_t.rod(bend, 0.018, Color(0.2, 0.19, 0.18, 0.6), 5)
		if _fine:                                               # pipes from the roof, rusty where they join
			for u: float in [wide * 0.5 + 1.1, s.long - wide * 0.5 - 1.1]:
				_b.on("cast_iron", 0.0)
				_b.rod([_on(s, u, high - 0.6, 0.09), _on(s, u, -0.3, 0.09)], 0.05, Color(1, 1, 1), 7)
				_b.on("rusted_tin", 0.0)
				for v: float in [0.8, 3.2, 5.6]:
					_strip(s, u - 0.08, u + 0.08, v, v + 0.06, 0.0, 0.15, Color.WHITE)
	_b.on("patched_concrete", 0.0)
	_b.sheet(Vector3(p.x0, top + 0.01, p.z1), Vector3(p.x1 - p.x0, 0, 0), Vector3(0, 0, p.z0 - p.z1), Vector3.UP, Color(0.7, 0.7, 0.7), 15.0)


# ---------------------------------------------------------------- tin corners

const CORNER_PAINTS := [Color(0.50, 0.52, 0.52, 0.55), Color(0.46, 0.27, 0.18, 0.9), Color(0.30, 0.44, 0.48, 0.65), Color(0.42, 0.24, 0.16, 0.9), Color(0.56, 0.50, 0.36, 0.75)]

## Four crooked posts, sheets nailed over each other, a roof with stones on it.
func _corner(c: Dictionary) -> void:
	var y := KvQuarterPlan.height(lane.plan, c.x - 1.2) - 0.1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c.id)
	const R := 1.2
	_t.uv2 = Vector2(KvBuild.WOOD, 0)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_t.rod([Vector3(c.x + x * (R - 0.07), y, c.z + z * (R - 0.07)), Vector3(c.x + x * (R - 0.09), y + 2.3, c.z + z * (R - 0.08))], 0.045, Color(0.40, 0.33, 0.25, 0.9), 7)
	var paints := CORNER_PAINTS
	for side: String in SIDES:
		if side == c.open:
			continue
		var o: Vector2 = KvQuarterPlan.OUT[side]
		var out := Vector3(o.x, 0, o.y)
		var way := Vector3.UP.cross(out)
		var a := Vector3(c.x, y, c.z) + out * (R - 0.02) - way * R
		for k in 3:
			var wide := 0.84
			var from := a + way * (0.78 * k) + Vector3(0, 0.02 + rng.randf() * 0.05, 0) + out * 0.008 * (k % 2)
			_t.uv2 = Vector2(KvBuild.PAINT, 0)
			_upright_tin(from, way * wide, Vector3(0, 2.2 - rng.randf() * 0.06, 0), out, paints[rng.randi() % 5], y)
		_t.uv2 = Vector2(KvBuild.WOOD, 0)
		for v: float in [0.35, 1.75]:                             # laths inside, where the sheets are nailed on
			_t.box(Transform3D(Basis(way, Vector3.UP, -out) if way.cross(Vector3.UP).dot(-out) > 0.0 else Basis(-way, Vector3.UP, -out), a + way * R - out * 0.05 + Vector3(0, v, 0)), Vector3(2.34, 0.07, 0.03), Color(0.44, 0.36, 0.27, 0.9))


func _corner_roof(c: Dictionary) -> void:
	var y := KvQuarterPlan.height(lane.plan, c.x - 1.2) - 0.1
	const R := 1.2
	var paints := CORNER_PAINTS
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c.id) + 1
	_t.uv2 = Vector2(KvBuild.PAINT, 0)
	for k in 3:
		_t.tin(Vector3(c.x - R - 0.2 + 0.86 * k, y + 2.335 + 0.01 * (k % 2), c.z - R - 0.2), Vector3(0, 0, 2 * R + 0.4), Vector3(0.96, 0, 0), paints[(k * 3 + 1 + rng.randi() % 2) % 5], 0.12, 0.014)
	_t.uv2 = Vector2(KvBuild.MATT, 0)
	for k in 5:
		_t.turned(Transform3D(Basis.from_scale(Vector3(1.0 + rng.randf(), 0.8, 1.0)), Vector3(c.x + rng.randf_range(-1.1, 1.1), y + 2.35, c.z + rng.randf_range(-1.1, 1.1))), [[0.0, 0.10], [0.07, 0.08], [0.10, 0.02], [0.08, 0.0]], Color(0.40, 0.39, 0.36, 0.9), 6)


## A wavy sheet that stands: both faces, rusty at its foot.
func _upright_tin(a: Vector3, across: Vector3, high: Vector3, out: Vector3, c: Color, foot: float) -> void:
	const WAVE := 0.12
	const DEEP := 0.014
	var side := across.normalized()
	var steps := int(across.length() / WAVE * 4.0)
	var rust := Color(0.33, 0.185, 0.115, 0.95)
	for i in steps:
		var q := []
		var n := []
		for k in 2:
			var t := float(i + k) / steps * across.length()
			q.append(a + side * t + out * sin(t / WAVE * TAU) * DEEP)
			n.append((out - side * cos(t / WAVE * TAU) * DEEP * TAU / WAVE).normalized())
		var mean: Vector3 = ((n[0] + n[1]) as Vector3).normalized()
		var up := Vector3(0, 0.45 + 0.15 * sin(i * 0.9 + foot), 0)
		for s: float in [1.0, -1.0]:
			_t.quad([q[0], q[1], q[1] + up, q[0] + up], mean * s, [c.lerp(rust, 0.85), c.lerp(rust, 0.85), c, c])
			_t.quad([q[0] + up, q[1] + up, q[1] + high, q[0] + high], mean * s, c)
