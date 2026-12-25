class_name KvShipLook
extends Node3D
## How the stranded ship looks (K-39): an old coaster of 92 m that leans 9° onto the quay. Its torn side, its deck with
## hatches and derricks, its house, its hold. Only looks: what stops a body are the blocks of the group "ship" in the plan.
##   look.begin(lane); look.finish(); look.look_from(eye, tier); look.hull.transform = …    while it comes (KvShip)

const NEAR := [26.0, 38.0, 55.0]         ## m, for each picture setting: nearer than this with everything
const THINGS := [10.0, 16.0, 24.0]
const PIECES := [[0.0, 29.0], [29.0, 57.0], [57.0, 92.0]]          ## m from the bow
const TEAR := Rect2(39.75, 0.72, 3.5, 2.95)                       ## (m from the bow, m over the quay): the hole
const PLATE := Color(0.47, 0.52, 0.55)   ## tints of a picture, not colours
const RED := Color(0.62, 0.27, 0.20)
const WHITE := Color(1.0, 0.99, 0.92)
const BUFF := Color(0.95, 0.76, 0.45)
const OXIDE := Color(0.68, 0.42, 0.33)
const RUSTY := Color(0.62, 0.42, 0.32)
const LIGHT := Color(1.0, 0.70, 0.40)
const LANTERNS := [Vector3(-20.6, 2.55, 165.6), Vector3(-29.4, 2.55, 159.2), Vector3(-22.2, 2.55, 150.4), Vector3(-29.0, 2.55, 141.4), Vector3(-22.4, 2.55, 182.6), Vector3(-29.0, 2.55, 191.4)]      ## x, above the floor of the hold, z

var lane: KvLane
var hull := Node3D.new()                 ## in the ship's own metres (KvShipPlan): this one moves
var hold := Node3D.new()                 ## what lies level in it, in the world's metres. Only drawn when the ship lies
var near: Array[MeshInstance3D] = []
var plain: Array[MeshInstance3D] = []
var things: Array[MeshInstance3D] = []
var torn := true                         ## false until its side bursts on the night it comes (KvShip)
var tear: MeshInstance3D
var gloom := MeshInstance3D.new()        ## from outside one sees dark in the hole: fog has no light in there. Gone when one is near
var whole: MeshInstance3D                ## the plates that were there before
var _b: KvSheetBuild
var _t: KvBuild
var _fine := true
var _raw := {}
var _shapes := []
var _job := -1


static func covers(b: KvLanePlan.Block) -> bool:
	return b.group in ["ship", "ship rubble"]


func begin(lane_: KvLane) -> void:
	lane = lane_
	name = "Ship"
	_job = WorkerThreadPool.add_task(_shape, true, "the ship")


func finish() -> void:
	WorkerThreadPool.wait_for_task_completion(_job)
	hull.name = "hull"
	hull.transform = KvShipPlan.lies(lane.plan)
	add_child(hull)
	hold.name = "hold"
	add_child(hold)
	for i in PIECES.size():
		near.append(KvSheetBuild.node(_raw["near%d" % i], hull, "near %d" % i))
	plain.append(KvSheetBuild.node(_raw.plain, hull, "plain", false))
	tear = KvSheetBuild.node(_raw.tear, hull, "tear", false)
	if lane.plan.ship == "comes":
		whole = KvSheetBuild.node(_raw.whole, hull, "whole side", false)
	gloom.name = "gloom"
	gloom.mesh = QuadMesh.new()
	(gloom.mesh as QuadMesh).size = Vector2(9.0, 4.0)
	gloom.basis = Basis(Vector3.UP, PI * 0.5)
	gloom.position = Vector3(-0.6, TEAR.get_center().y, TEAR.get_center().x)
	gloom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	black.disable_fog = true
	black.albedo_color = Color(0.012, 0.010, 0.008, 0.0)
	gloom.material_override = black
	hull.add_child(gloom)
	near.append(KvSheetBuild.node(_raw.ribs, hull, "ribs", false))
	near.append(KvSheetBuild.node(_raw.hold, hold, "floor", false))
	var gear: KvBuild = _raw.gear
	things.append(_thing(gear.mesh(), hull, "gear"))
	var cargo: KvBuild = _raw.cargo
	for q: Array in _shapes:                                    # things of the first 120 come from the graphics chip, so not in the helper
		cargo.thing(q[0], q[1], q[2])
	things.append(_thing(KvPortHalls._in_the_light(cargo.mesh(), _raw.lit), hold, "cargo"))
	var broken: KvBuild = _raw.broken
	var m := _thing(broken.mesh(), self, "broken quay")
	things.append(m)
	for n: MeshInstance3D in near + plain + things + [tear]:
		n.set_instance_shader_parameter("room_light", Color(LIGHT, 1.45))
	near[-1].set_instance_shader_parameter("lamps_on", 1.0)      # the flames of its lanterns burn oil, not the city's wire
	burns(0.0)
	_raw = {}
	_b = null
	_t = null


func _thing(mesh: ArrayMesh, to: Node3D, n: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = mesh
	m.material_override = KvThings.material()
	m.set_instance_shader_parameter("dust", 0.08)
	if n != "cargo":
		m.set_instance_shader_parameter("wet", 0.85)
		KvThings.outside(m, 0.6)
	to.add_child(m)
	return m


## The windows of its bridge, as long as its engine runs. Afterwards it is dark for ever.
func burns(power: float) -> void:
	for m: MeshInstance3D in near + plain:
		if m.get_parent() == hull and m.name != "ribs":
			m.set_instance_shader_parameter("room_light", Color(LIGHT, 1.6 * power))


func look_from(eye: Vector3, tier: int) -> void:
	var e := hull.global_transform.affine_inverse() * eye if is_inside_tree() else KvShipPlan.lies(lane.plan).affine_inverse() * eye
	var out := Vector2(maxf(maxf(-13.4 - e.x, e.x), 0.0), 0.0)
	var least := INF
	for i in PIECES.size():
		var gap := Vector3(out.x, maxf(e.y - 12.0, 0.0), maxf(maxf(PIECES[i][0] - e.z, e.z - PIECES[i][1]), 0.0)).length()
		least = minf(least, gap)
	var fine: bool = least < NEAR[tier] + (2.0 if near[0].visible else 0.0)
	for m in near:
		m.visible = fine
	for m in plain:
		m.visible = not fine
	tear.visible = fine and torn
	if whole:
		whole.visible = fine and not torn
	var inside := e.x < 0.6 and e.x > -14.0 and e.z > 10.0 and e.z < 84.0 and e.y < KvShipPlan.DECK - 0.1
	var before_it := torn and e.x > -0.5 and absf(e.z - 41.5) < 4.0 + e.x * 2.5       # one looks in through the hole
	hold.visible = fine and (inside or before_it or _over_the_way_down(eye))
	near[PIECES.size()].visible = hold.visible                 # the ribs
	var hides := 0.82 * smoothstep(3.0, 13.0, Vector2(e.x, e.z - 41.5).length())
	gloom.visible = tear.visible and e.x > 0.0 and hides > 0.01
	(gloom.material_override as StandardMaterial3D).albedo_color.a = hides
	things[0].visible = least < THINGS[tier] + 14.0
	things[1].visible = hold.visible and (inside or least < 12.0)
	things[2].visible = least < 45.0


func _over_the_way_down(eye: Vector3) -> bool:
	return Vector2(eye.x, eye.z).distance_to(KvShipPlan.WAY_DOWN) < 7.0


# ---------------------------------------------------------------- in a helper: only numbers

func _shape() -> void:
	var lamps: Array = LANTERNS.map(func(l: Vector3) -> Vector3: return l + Vector3(0, _floor(), 0))
	var lies := KvShipPlan.lies(lane.plan)
	var lit := func(at: Vector3, out: Vector3) -> float: return KvPortHalls._reaches(lamps, at, out)
	for i in PIECES.size():
		_begin(true)
		_skin(PIECES[i][0], PIECES[i][1])
		_deck(PIECES[i][0], PIECES[i][1])
		if i == 2:
			_house()
		_raw["near%d" % i] = _b.lists()
	_begin(true)
	_tear()
	_raw.tear = _b.lists()
	if lane.plan.ship == "comes":                                   # while it comes, its side is still whole
		_begin(true)
		for q: Array in [[39.0, 41.0], [41.0, 43.0], [43.0, 45.0]]:
			for v: Array in [[-0.55, 0.7], [0.7, 2.2], [2.2, 3.7]]:
				_plate(q[0], q[1], v[0], v[1], 1.0, _paint(v[0], v[1]), 0.16 if v[0] > 0.0 else 0.34)
		_raw.whole = _b.lists()
	_begin(false)
	_skin(0.0, KvShipPlan.LONG)
	_deck(0.0, KvShipPlan.LONG)
	_house()
	_raw.plain = _b.lists()
	_begin(true)
	_b.lit = func(at: Vector3, out: Vector3) -> float: return lit.call(lies * at, lies.basis * out)
	_ribs()
	_raw.ribs = _b.lists()
	_begin(true)
	_b.lit = lit
	_t = KvBuild.new()
	_hold()
	_raw.hold = _b.lists()
	_raw.cargo = _t
	_raw.lit = lit
	_t = KvBuild.new()
	_gear()
	_raw.gear = _t
	_t = KvBuild.new()
	_broken_quay()
	_raw.broken = _t


func _begin(fine: bool) -> void:
	_fine = fine
	_b = KvSheetBuild.new()


func _floor() -> float:
	return lane.plan.data.foot + KvQuarterPlan.SHIP_UP


## Between m from the bow, as fine as the shape bends there.
func _ribs_at(z0: float, z1: float) -> Array:
	var out := [z0]
	var z := z0
	while z < z1 - 0.01:
		z += (1.0 if _fine else 2.5) if z < 14.0 or z >= 84.0 else (3.0 if _fine else 14.0)
		for stop: float in [14.0, 39.0, 45.0, 84.0]:
			if out[-1] < stop - 0.01 and z > stop:
				z = stop
		out.append(minf(z, z1))
	return out


## The steel of both sides, from below the water to the rail.
func _skin(z0: float, z1: float) -> void:
	var vs := [KvShipPlan.KEEL, -1.5, -0.7, -0.55, 0.7, 2.2, 3.7, KvShipPlan.DECK] if _fine else [KvShipPlan.KEEL, -0.7, -0.55, 2.2, KvShipPlan.DECK]
	var zs := _ribs_at(z0, z1)
	for s: float in [1.0, -1.0]:
		for i in zs.size() - 1:
			for k in vs.size() - 1:
				if s > 0.0 and _fine and zs[i] > 38.9 and zs[i + 1] < 45.1 and vs[k] > -0.6 and vs[k + 1] < 4.0:
					continue                                    # here it is torn
				var c := _paint(vs[k], vs[k + 1])
				_plate(zs[i], zs[i + 1], vs[k], vs[k + 1], s, c, 0.16 if vs[k] > 0.0 else 0.34)
		for i in zs.size() - 1:                                # above the deck: the raised front, the bulwark
			var high := _rail(zs[i], zs[i + 1])
			_plate(zs[i], zs[i + 1], KvShipPlan.DECK, KvShipPlan.DECK + high, s, PLATE if high > 2.0 else WHITE.darkened(0.25), 0.2, s > 0.0 and high < 2.0 and absf(LADDER_Z - (zs[i] + zs[i + 1]) * 0.5) < 2.0)
	if not _fine:
		return
	_b.on("rusted_tin", 0.0)
	for s: float in [1.0, -1.0]:
		for v: float in [KvShipPlan.DECK - 0.05, 2.2, -0.55]:       # the edges where one row of plates lies on the next, and the rubbing strake
			var deep := 0.10 if v > 3.0 else 0.022
			for i in zs.size() - 1:
				if s > 0.0 and v < 4.0 and zs[i] > 38.9 and zs[i + 1] < 45.1:
					continue
				var a := KvShipPlan.side(zs[i], v, s, deep * 0.5 - 0.01)
				var b := KvShipPlan.side(zs[i + 1], v, s, deep * 0.5 - 0.01)
				_b.on("painted_steel", 0.0)
				_b.bar(a, b, Vector2(deep, 0.16 if v > 3.0 else 0.07), PLATE.darkened(0.2) if v > 0.0 else RED)
	var rng := RandomNumberGenerator.new()
	rng.seed = 39 + int(z0)
	var z := z0 + 1.5
	while z < z1 - 1.0:                                         # rust runs down where water leaves the deck
		for s: float in [1.0, -1.0]:
			var at := z + rng.randf_range(-0.7, 0.7)
			if at < 2.0 or at > 88.0:
				continue
			var from := KvShipPlan.DECK - 0.1
			var long := rng.randf_range(1.2, 4.4)
			if s > 0.0 and at > 38.0 and at < 46.0:
				long = 0.9
			_streak(at, from, rng.randf_range(0.10, 0.34), long, s)
			if rng.randf() < 0.5:
				_streak(at + rng.randf_range(0.4, 1.0), rng.randf_range(1.2, 3.4) if at < 37.0 or at > 47.0 else 4.6, rng.randf_range(0.05, 0.12), rng.randf_range(0.4, 1.0), s)
		z += rng.randf_range(1.6, 3.2)
	for i in range(int(z0 / 6.0), int(z1 / 6.0)):                 # upright seams
		for s: float in [1.0, -1.0]:
			var at := i * 6.0 + 2.0
			if at < 3.0 or s > 0.0 and at > 38.9 and at < 45.1:
				continue
			_b.on("painted_steel", 0.0)
			_b.bar(KvShipPlan.side(at, -0.5, s, 0.0), KvShipPlan.side(at, KvShipPlan.DECK - 0.1, s, 0.0), Vector2(0.06, 0.03), PLATE.darkened(0.25))


const LADDER_Z := KvShipPlan.LADDER - 120.0


static func _paint(v0: float, v1: float) -> Color:
	return RED if v1 < -0.6 else WHITE if v1 < -0.5 else PLATE


## How high its side goes on above the main deck.
static func _rail(z0: float, z1: float) -> float:
	return KvShipPlan.FORE_HIGH + (0.9 if z1 < 5.0 else 0.0) if z1 <= KvShipPlan.FORE + 0.01 else KvShipPlan.BULWARK


## One piece of the skin. `gap`: leave 1 m free for the ladder.
func _plate(z0: float, z1: float, v0: float, v1: float, s: float, c: Color, broken: float, gap := false) -> void:
	if gap:
		var a := LADDER_Z - 0.55
		var b := LADDER_Z + 0.55
		if z0 < a:
			_plate(z0, a, v0, v1, s, c, broken)
		if z1 > b:
			_plate(b, z1, v0, v1, s, c, broken)
		return
	var p := [KvShipPlan.side(z0, v0, s), KvShipPlan.side(z1, v0, s), KvShipPlan.side(z1, v1, s), KvShipPlan.side(z0, v1, s)]
	var out: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
	out = out if out.x * s > 0.0 or absf(out.x) < 0.02 and out.z < 0.0 else -out
	if out.x * s < 0.0:
		out = -out
	_b.on("painted_steel", 0.4, 0.25)
	_b.grow = 2.0
	_b.shift = Vector2(z0, v0 * s)
	_b.quad(p, out, Color(c, 1.0 - broken))
	if v0 >= KvShipPlan.DECK - 0.01:                             # one sees its inner side from the deck, and its rail
		_b.quad(p, -out, Color(c.darkened(0.1), 1.0 - broken))
		_b.on("painted_steel", 0.0)
		_b.bar(p[3], p[2], Vector2(0.16, 0.07), c.darkened(0.2))


func _streak(z: float, from: float, wide: float, long: float, s: float) -> void:
	var c := Color(0.75, 0.50, 0.36)
	_b.on("rusted_tin", 0.0)
	_b.turn = true
	var n := 3
	for i in n:
		var v1 := from - long * i / n
		var v0 := from - long * (i + 1) / n
		var w1 := wide * (1.0 - 0.75 * i / n)
		var w0 := wide * (1.0 - 0.75 * (i + 1) / n)
		var out := Vector3(s, 0, 0)
		_b.quad([KvShipPlan.side(z - w0 * 0.5, v0, s, 0.006), KvShipPlan.side(z + w0 * 0.5, v0, s, 0.006), KvShipPlan.side(z + w1 * 0.5, v1, s, 0.006), KvShipPlan.side(z - w1 * 0.5, v1, s, 0.006)], out, c.lerp(PLATE, 0.25 * i))


# ---------------------------------------------------------------- where the quay tore it open

## The hole goes round the door that the plan has there. Its edge is torn, tongues of steel are bent outwards.
func _tear() -> void:
	const N := 44
	var mid := TEAR.get_center()
	var out := Vector3(1, 0, 0)
	var ring := [[], [], [], []]                                # frame of the missing plates, half way, edge, tongue
	for i in N:
		var a := TAU * i / N
		var way := Vector2(cos(a), sin(a))
		var box := Vector2(3.0, 0.0)
		var up := 3.7 - mid.y if way.y > 0.0 else mid.y + 0.55
		var aside := 45.0 - mid.x if way.x > 0.0 else mid.x - 39.0
		var k := minf(aside / maxf(absf(way.x), 0.001), up / maxf(absf(way.y), 0.001))
		var e := pow(pow(absf(way.x) / (TEAR.size.x * 0.5), 6.0) + pow(absf(way.y) / (TEAR.size.y * 0.5), 6.0), -1.0 / 6.0)
		e += 0.20 * absf(sin(i * 2.3)) + 0.10 * absf(sin(i * 5.1 + 1.0))
		e = minf(e, k - 0.05)
		var bent := 0.10 + 0.14 * absf(sin(i * 1.7))
		box = way * k + mid
		for r: Array in [[ring[0], box, 0.0], [ring[1], box.lerp(way * e + mid, 0.55), 0.015], [ring[2], way * e + mid, bent * 0.45], [ring[3], way * (e + 0.05 + 0.16 * absf(sin(i * 3.1))) + mid, bent]]:
			r[0].append(KvShipPlan.side(r[1].x, r[1].y, 1.0, r[2]))
	for i in N:
		var j := (i + 1) % N
		for q in 2:
			_b.on("painted_steel", 0.0, 0.2)
			_b.grow = 2.0
			_b.shift = Vector2(ring[q][i].z, ring[q][i].y)
			var c0 := Color(PLATE, 0.82) if q == 0 else Color(PLATE.lerp(RUSTY, 0.4), 0.35)
			var c1 := Color(PLATE.lerp(RUSTY, 0.4), 0.35) if q == 0 else Color(RUSTY, 0.05)
			_b.quad([ring[q][i], ring[q][j], ring[q + 1][j], ring[q + 1][i]], out, [c0, c0, c1, c1])
		_b.on("rusted_tin", 0.1)
		var n: Vector3 = (ring[2][j] - ring[2][i]).cross(ring[3][i] - ring[2][i]).normalized()
		var tip: Array = [ring[2][i], ring[2][j], ring[3][j] if i % 3 else ring[3][i], ring[3][i]]
		_b.quad(tip, n, RUSTY.lightened(0.1))
		_b.quad(tip, -n, RUSTY)
	# the plan's sill of the hole, and boards laid over blocks that lead up to it
	var back := KvShipPlan.lies(lane.plan).affine_inverse()
	for b in lane.plan.blocks:
		if b.group == "ship" and b.name == "door step":
			var x0 := b.lo.x
			var y := b.hi.y
			for k in 4:
				var z := lerpf(b.lo.z, b.hi.z, (k + 0.5) / 4.0)
				var wide := (b.hi.z - b.lo.z) / 4.0 - 0.012
				_b.on("beam_adze", 0.0)
				_b.box(back * KvBuild.at(Vector3((x0 + b.hi.x) * 0.5, y - 0.035 - 0.004 * (k % 2), z)), Vector3(b.hi.x - x0 + 0.015 * (k % 3), 0.07, wide), Color(0.62, 0.56, 0.48).darkened(0.09 * (k * 7 % 3)))
			_b.on("beam_adze", 0.0)
			for z: float in [b.lo.z + 0.15, b.hi.z - 0.15]:
				_b.box(back * KvBuild.at(Vector3((x0 + b.hi.x) * 0.5, (lane.plan.data.foot + y - 0.07) * 0.5, z)), Vector3(0.24, maxf(y - 0.07 - lane.plan.data.foot, 0.02), 0.22), Color(0.45, 0.40, 0.34))


# ---------------------------------------------------------------- deck

func _deck(z0: float, z1: float) -> void:
	var d := KvShipPlan.DECK
	var zs := _ribs_at(z0, z1)
	for i in zs.size() - 1:
		var v := d + (KvShipPlan.FORE_HIGH if zs[i + 1] <= KvShipPlan.FORE + 0.01 else 0.0)
		var a := [KvShipPlan.side(zs[i], v, -1.0), KvShipPlan.side(zs[i], v, 1.0), KvShipPlan.side(zs[i + 1], v, 1.0), KvShipPlan.side(zs[i + 1], v, -1.0)]
		_b.on("painted_steel", 0.0, 0.2)
		_b.grow = 1.6
		_b.shift = Vector2(0, zs[i])
		var down := _hole_in(zs[i], zs[i + 1]) if _fine else {}
		if down.is_empty():
			_b.quad(a, Vector3.UP, Color(OXIDE, 0.55))
			continue
		for h: Array in [[a[0].x, down.x0, zs[i], zs[i + 1]], [down.x1, a[1].x, zs[i], zs[i + 1]], [down.x0, down.x1, zs[i], down.z0], [down.x0, down.x1, down.z1, zs[i + 1]]]:
			if h[1] - h[0] > 0.01 and h[3] - h[2] > 0.01:
				_b.on("painted_steel", 0.0, 0.2)
				_b.quad([Vector3(h[0], v, h[2]), Vector3(h[1], v, h[2]), Vector3(h[1], v, h[3]), Vector3(h[0], v, h[3])], Vector3.UP, Color(OXIDE, 0.55))
	if z0 < KvShipPlan.FORE and z1 > KvShipPlan.FORE:                # the wall under the raised front, with two doors that are shut
		var w := KvShipPlan.half(KvShipPlan.FORE, d)
		_b.on("painted_steel", 0.2, 0.2)
		_b.sheet(Vector3(-KvShipPlan.HALF - w, d, KvShipPlan.FORE), Vector3(2.0 * w, 0, 0), Vector3(0, KvShipPlan.FORE_HIGH, 0), Vector3(0, 0, 1), Color(WHITE.darkened(0.15), 0.6), 3.0)
		for u: float in [-3.2, 3.2]:
			_iron_door(Vector3(-KvShipPlan.HALF + u, d, KvShipPlan.FORE), Vector3(0, 0, 1))
	for t: Array in KvQuarterPlan.data().ship.deck_things:
		if t[4] - 120.0 >= z0 and t[4] - 120.0 < z1:
			match t[0]:
				"hatch": _hatch(t[1], t[2], t[3], t[4] - 120.0, t[5] - 120.0)
				"derrick": _derrick((t[1] + t[2]) * 0.5, (t[4] + t[5]) * 0.5 - 120.0)
				"companion": _companion(t)


## The way down into the hold, if it is in this part of the deck: {x0, x1, z0, z1} in the ship's metres.
func _hole_in(z0: float, z1: float) -> Dictionary:
	var w := KvQuarterPlan.way_down(lane.plan)
	var a := KvShipPlan.lies(lane.plan).affine_inverse()
	var m := a * Vector3((w.x0 + w.x1) * 0.5, KvShipPlan.deck(lane.plan, (w.x0 + w.x1) * 0.5), (w.z0 + w.z1) * 0.5)
	if m.z < z0 or m.z > z1 or lane.plan.last == "ship":
		return {}
	return {"x0": m.x - (w.x1 - w.x0) * 0.5, "x1": m.x + (w.x1 - w.x0) * 0.5, "z0": maxf(w.z0 - 120.0, z0), "z1": minf(w.z1 - 120.0, z1)}


func _iron_door(foot: Vector3, out: Vector3) -> void:
	var way := Vector3.UP.cross(out)
	_b.on("painted_steel", 0.2, 0.2)
	var where := Transform3D(Basis(way, Vector3.UP, out), foot)
	_b.box(where * KvBuild.at(Vector3(0, 1.10, 0.02)), Vector3(0.86, 1.72, 0.06), Color(WHITE.darkened(0.35), 0.5))
	_b.box(where * KvBuild.at(Vector3(0, 1.10, 0.055)), Vector3(0.72, 1.58, 0.03), Color(WHITE.darkened(0.28), 0.5))
	if _fine:
		_b.on("cast_iron", 0.2)
		for y: float in [0.5, 1.7]:
			for x: float in [-0.4, 0.4]:
				_b.box(where * KvBuild.at(Vector3(x, y, 0.09)), Vector3(0.16, 0.045, 0.04), Color.WHITE)


## A coaming of steel, boards over it, a tarpaulin with wedges. `u`: m from the ship's middle line, + to the quay.
func _hatch(u0: float, u1: float, high: float, z0: float, z1: float) -> void:
	var d := KvShipPlan.DECK
	var m := -KvShipPlan.HALF
	_b.on("painted_steel", 0.0, 0.2)
	var c := Color(PLATE.lightened(0.12), 0.45)
	for x: float in [m + u0, m + u1]:
		_b.span(Vector3(x - 0.05, d, z0), Vector3(x + 0.05, d + high - 0.12, z1), c)
	for z: float in [z0, z1]:
		_b.span(Vector3(m + u0, d, z - 0.05), Vector3(m + u1, d + high - 0.12, z + 0.05), c)
	if _fine:
		var z := z0 + 0.8
		while z < z1:                                           # stays along the coaming
			for x: float in [m + u0 - 0.13, m + u1 + 0.13]:
				_b.span(Vector3(x - 0.09, d, z - 0.012), Vector3(x + 0.09, d + high - 0.25, z + 0.012), c)
			z += 1.5
		_b.span(Vector3(m + u0 - 0.16, d + high - 0.24, z0), Vector3(m + u0, d + high - 0.18, z1), c)
		_b.span(Vector3(m + u1, d + high - 0.24, z0), Vector3(m + u1 + 0.16, d + high - 0.18, z1), c)
	var n := int((z1 - z0) / 0.62) if _fine else 1
	for i in n:                                                 # boards across, some of them under the cloth
		var a := lerpf(z0, z1, float(i) / n)
		var b := lerpf(z0, z1, (i + 1.0) / n) - (0.012 if _fine else 0.0)
		_b.on("boards", 0.0)
		_b.turn = false
		var k := 0.012 * sin(i * 2.3)
		_b.span(Vector3(m + u0 - 0.04, d + high - 0.13, a), Vector3(m + u1 + 0.04, d + high - 0.02 + k, b), Color(0.60, 0.55, 0.48).darkened(0.07 * (i * 5 % 4)))


## A mast between two hatches with a boom to each side, winches at its foot.
func _derrick(u: float, z: float) -> void:
	var foot := Vector3(-KvShipPlan.HALF + u, KvShipPlan.DECK, z)
	_b.on("painted_steel", 0.0, 0.25)
	var c := Color(BUFF, 0.62)
	_b.turned(KvBuild.at(foot), [[0.0, 13.2], [0.13, 13.15], [0.15, 9.0], [0.24, 0.0]], c, 12 if _fine else 6)
	_b.span(foot + Vector3(-1.5, 8.9, -0.16), foot + Vector3(1.5, 9.05, 0.16), c)
	for s: float in [-1.0, 1.0]:
		var heel := foot + Vector3(0.55 * s, 1.5, 0.35 * s)
		var tip := foot + Vector3(1.1 * s, 8.2, 9.6 * s)
		_b.on("painted_steel", 0.0, 0.25)
		_b.rod([heel, tip], 0.10, c, 8 if _fine else 4)
		_b.on("cast_iron", 0.0)
		_b.rod([tip, foot + Vector3(1.3 * s, 8.95, 0)], 0.014, Color(0.5, 0.5, 0.5), 3)
		_b.rod([tip, tip + Vector3(0.25, -2.6, 0.2 * s)], 0.012, Color(0.5, 0.5, 0.5), 3)
		for q: float in [-5.6, 5.6]:                               # shrouds to both rails
			_b.rod([foot + Vector3(0.1 * s, 12.6, 0), foot + Vector3(6.3 * s, 0.9, q * 0.35)], 0.014, Color(0.5, 0.5, 0.5), 3)
	if not _fine:
		return
	for s: float in [-1.0, 1.0]:
		var w := foot + Vector3(1.75 * s, 0, 0)
		_b.on("painted_steel", 0.0, 0.25)
		_b.span(w + Vector3(-0.55, 0, -0.62), w + Vector3(0.55, 0.16, 0.62), Color(PLATE.lightened(0.1), 0.4))
		for x: float in [-0.45, 0.45]:
			_b.span(w + Vector3(x - 0.05, 0.16, -0.5), w + Vector3(x + 0.05, 0.86, 0.5), Color(PLATE.lightened(0.15), 0.4))
		_b.on("cast_iron", 0.0)
		var across := Basis(Vector3.BACK, PI * 0.5)
		_b.turned(Transform3D(across, w + Vector3(0.40, 0.55, 0.05)), [[0.0, 0.80], [0.32, 0.80], [0.32, 0.76], [0.20, 0.74], [0.20, 0.06], [0.32, 0.04], [0.32, 0.0], [0.0, 0.0]], Color(0.8, 0.8, 0.8), 14)
		_b.turned(Transform3D(across, w + Vector3(0.78, 0.55, 0.05)), [[0.0, 0.3], [0.2, 0.3], [0.13, 0.15], [0.2, 0.0]], Color(0.8, 0.8, 0.8), 10)


## A steel hood over the way down. Its lid is open unless the hold is tonight's last shelter.
func _companion(t: Array) -> void:
	var a := KvShipPlan.lies(lane.plan).affine_inverse()
	var w := KvQuarterPlan.way_down(lane.plan)
	var m := a * Vector3((w.x0 + w.x1) * 0.5, KvShipPlan.deck(lane.plan, (w.x0 + w.x1) * 0.5), (w.z0 + w.z1) * 0.5)
	var h := Vector2(w.x1 - w.x0, w.z1 - w.z0) * 0.5
	_b.on("painted_steel", 0.0, 0.2)
	var c := Color(PLATE.lightened(0.15), 0.45)
	var high := 0.16
	for s: float in [-1.0, 1.0]:
		_b.span(Vector3(m.x - h.x - 0.06, m.y, m.z + s * (h.y + 0.03) - 0.03), Vector3(m.x + h.x + 0.06, m.y + high, m.z + s * (h.y + 0.03) + 0.03), c)
		_b.span(Vector3(m.x + s * (h.x + 0.03) - 0.03, m.y, m.z - h.y), Vector3(m.x + s * (h.x + 0.03) + 0.03, m.y + high, m.z + h.y), c)
	var lid := Color(OXIDE.lightened(0.05), 0.4)
	if lane.plan.last == "ship":
		_b.span(Vector3(m.x - h.x - 0.08, m.y + high, m.z - h.y - 0.08), Vector3(m.x + h.x + 0.08, m.y + high + 0.05, m.z + h.y + 0.08), lid)
	else:                                                       # it stands open, held by a bar
		_b.box(Transform3D(Basis(Vector3.RIGHT, -1.25), Vector3(m.x, m.y + high + 0.62, m.z + h.y + 0.26)), Vector3(h.x * 2.0 + 0.16, 0.05, h.y * 2.0 + 0.16), lid)


# ---------------------------------------------------------------- the house at its end

func _house() -> void:
	var d := KvShipPlan.DECK
	var z0 := KvShipPlan.HOUSE
	var m := -KvShipPlan.HALF
	var storeys := [[5.7, z0, 89.0, 0.0, 2.6], [5.0, z0 + 0.3, 88.0, 2.6, 5.1], [4.4, z0 + 0.6, 85.6, 5.1, 7.6]]
	for i in storeys.size():
		var s: Array = storeys[i]
		var lo := Vector3(m - s[0], d + s[3], s[1])
		var hi := Vector3(m + s[0], d + s[4], s[2])
		var c := Color(WHITE, 0.55)
		var high: float = s[4] - s[3]
		var front := []
		if i == 2:
			for k in 7:
				front.append([0.35 + k * 1.2, 1.25 + k * 1.2, 1.0, 1.95])
		_b.on("painted_steel", 0.1, 0.25)
		_b.face(lo, Vector3(hi.x - lo.x, 0, 0), high, Vector3(0, 0, -1), front, c, 3.0)
		_b.on("painted_steel", 0.1, 0.25)
		_b.face(Vector3(lo.x, lo.y, hi.z), Vector3(hi.x - lo.x, 0, 0), high, Vector3(0, 0, 1), [], c, 4.0)
		for q: float in [lo.x, hi.x]:
			_b.on("painted_steel", 0.1, 0.25)
			_b.face(Vector3(q, lo.y, lo.z), Vector3(0, 0, hi.z - lo.z), high, Vector3(signf(q - m), 0, 0), [], c, 4.0)
		_b.on("painted_steel", 0.0, 0.2)
		var over := 0.9 if i < 2 else 0.25                      # each floor sticks out and carries a rail
		_b.span(Vector3(lo.x - over, hi.y - 0.10, lo.z - over), Vector3(hi.x + over, hi.y, hi.z + 0.3), Color(WHITE.darkened(0.12), 0.5))
		if i < 2:
			_railing(Vector3(lo.x - over, hi.y, lo.z - over), Vector3(hi.x + over, hi.y, lo.z - over))
			for q: float in [lo.x - over, hi.x + over]:
				_railing(Vector3(q, hi.y, lo.z - over), Vector3(q, hi.y, hi.z + 0.3))
		if i == 2:                                              # the windows of the bridge
			for h: Array in front:
				_b.on(KvSheetBuild.WINDOW, 1.0)
				var a := lo + Vector3(h[0], h[2], 0.06)
				_b.quad([a, a + Vector3(0.9, 0, 0), a + Vector3(0.9, 0.95, 0), a + Vector3(0, 0.95, 0)], Vector3(0, 0, -1), Color(0.55, 0.42, 0.24))
		else:
			var n := 6 - i
			for k in n:
				var x := lerpf(lo.x + 0.9, hi.x - 0.9, float(k) / (n - 1))
				if i == 0 and k in [1, 4]:
					_iron_door(Vector3(x, lo.y, lo.z), Vector3(0, 0, -1))
				else:
					_porthole(Vector3(x, lo.y + 1.6, lo.z), Vector3(0, 0, -1), k == 2)
			for q: float in [lo.x, hi.x]:
				for k in 3:
					_porthole(Vector3(q, lo.y + 1.6, lo.z + 1.4 + k * 2.1), Vector3(signf(q - m), 0, 0), k == 1 and i == 1)
	var top := d + 7.6
	_b.on("painted_steel", 0.0, 0.25)                            # the chimney: black top, one plain band
	var f := Transform3D(Basis.from_scale(Vector3(0.75, 1, 1.15)), Vector3(m, d + 5.1, 87.0))
	_b.turned(f, [[0.0, 5.3], [1.2, 5.3], [1.22, 4.3]], Color(PLATE, 0.6), 18 if _fine else 8)
	_b.turned(f, [[1.22, 4.3], [1.24, 3.5]], Color(WHITE, 0.6), 18 if _fine else 8)
	_b.turned(f, [[1.24, 3.5], [1.3, 0.0]], Color(BUFF, 0.55), 18 if _fine else 8)
	_b.on("painted_steel", 0.0, 0.2)                             # a mast on the bridge, its arms, its lamps
	_b.rod([Vector3(m, top, 83.4), Vector3(m, top + 5.4, 83.6)], 0.09, Color(BUFF, 0.6), 8 if _fine else 4)
	_b.rod([Vector3(m - 1.6, top + 3.9, 83.5), Vector3(m + 1.6, top + 3.9, 83.5)], 0.04, Color(BUFF, 0.6), 5)
	for s: float in [-1.0, 1.0]:                                  # a boat on each side, the one to the quay hangs by one rope
		_boat(Vector3(m + 5.35 * s, d + 5.35 - (0.0 if s < 0.0 else 0.55), 85.2), 0.0 if s < 0.0 else 0.30)
		if _fine:
			_b.on("painted_steel", 0.0, 0.2)
			for z: float in [83.2, 87.2]:
				_b.rod([Vector3(m + 4.9 * s, d + 5.1, z), Vector3(m + 4.9 * s, d + 7.0, z), Vector3(m + 5.4 * s, d + 7.5, z)], 0.07, Color(WHITE, 0.6), 6)
				_b.on("cast_iron", 0.0)
				if s < 0.0 or z < 85.0:
					_b.rod([Vector3(m + 5.4 * s, d + 7.5, z), Vector3(m + 5.4 * s, d + 5.9, z)], 0.012, Color(0.5, 0.5, 0.5), 3)
				_b.on("painted_steel", 0.0, 0.2)


func _boat(at: Vector3, tips: float) -> void:
	var where := Transform3D(Basis(Vector3.RIGHT, tips), at)
	_b.on("boards", 0.0)
	var c := Color(0.95, 0.88, 0.76)
	var n := 8 if _fine else 4
	for s: float in [-1.0, 1.0]:
		for i in n:
			var q := []
			for e: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 0.85], [i, 0.85]]:
				var z: float = lerpf(-2.6, 2.6, float(e[0]) / n)
				var w: float = 0.85 * sqrt(maxf(0.0, 1.0 - pow(z / 2.62, 2.0))) * (0.25 if e[1] == 0.0 else 1.0)
				q.append(where * Vector3(s * w, e[1] + 0.10 * pow(absf(z) / 2.6, 2.0), z))
			var out: Vector3 = where.basis * Vector3(s, -0.35, 0).normalized()
			_b.quad(q, out, c)
	_b.on("tin", 0.0)
	for i in n:                                                 # its cloth
		var q := []
		for e: Array in [[i, -1.0], [i + 1, -1.0], [i + 1, 1.0], [i, 1.0]]:
			var z: float = lerpf(-2.6, 2.6, float(e[0]) / n)
			q.append(where * Vector3(e[1] * 0.85 * sqrt(maxf(0.0, 1.0 - pow(z / 2.62, 2.0))), 0.90 + 0.10 * pow(absf(z) / 2.6, 2.0), z))
		_b.quad(q, where.basis * Vector3.UP, Color(0.42, 0.44, 0.36))


func _porthole(at: Vector3, out: Vector3, lit: bool) -> void:
	var where := Transform3D(Basis(Vector3.UP.cross(out), out, Vector3.UP.cross(out).cross(out)), at)
	if _fine:
		_b.on("brass", 0.1, 0.3)
		_b.turned(where, [[0.15, 0.03], [0.20, 0.03], [0.22, 0.0]], Color(0.7, 0.65, 0.55), 12)
	_b.on(KvSheetBuild.WINDOW, 1.0)
	_b.turned(where, [[0.0, 0.012], [0.16, 0.012]], Color(0.55, 0.42, 0.24) if lit else Color(0.02, 0.02, 0.022), 12 if _fine else 6)


func _railing(a: Vector3, b: Vector3) -> void:
	_b.on("painted_steel", 0.0, 0.2)
	var c := Color(WHITE, 0.55)
	for y: float in [1.02, 0.68, 0.34] if _fine else [1.02]:
		_b.rod([a + Vector3(0, y, 0), b + Vector3(0, y, 0)], 0.024 if y > 1.0 else 0.013, c, 5 if _fine else 3)
	if _fine:
		var n := ceili(a.distance_to(b) / 1.5)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			_b.rod([p, p + Vector3(0, 1.02, 0)], 0.02, c, 5)


# ---------------------------------------------------------------- the hold

## Seen from inside: rusty plates, a rib every 80 cm, beams under the deck. In the ship's own metres, so all of it leans.
func _ribs() -> void:
	var from := float(KvQuarterPlan.data().ship.hold[0]) - 120.0
	var to := float(KvQuarterPlan.data().ship.hold[1]) - 120.0
	var d := KvShipPlan.DECK - 0.13
	var foot := -2.4
	var cold := Color(OXIDE.lerp(RUSTY, 0.3), 0.25)
	var stops := [from, 20.0, 26.0, 32.0, 39.0, 45.0, 51.0, 57.0, 63.0, 69.0, to]
	for s: float in [1.0, -1.0]:
		for i in stops.size() - 1:
			if s > 0.0 and stops[i] == 39.0:
				for h: Array in [[39.0, 45.0, 3.72, d], [39.0, 39.7, foot, 3.72], [43.3, 45.0, foot, 3.72], [39.7, 43.3, foot, 0.70]]:
					_inner(h[0], h[1], h[2], h[3], s, cold)
			else:
				_inner(stops[i], stops[i + 1], foot, d, s, cold)
	var z := from + 0.6
	var k := 0
	while z < to:
		for s: float in [1.0, -1.0]:
			if s > 0.0 and z > 39.5 and z < 43.5:
				_b.on("painted_steel", 1.0, 0.0, true)
				_b.bar(KvShipPlan.side(z, 3.85, s, -0.20), KvShipPlan.side(z, d, s, -0.20), Vector2(0.13, 0.26), cold)
				continue
			_b.on("painted_steel", 1.0, 0.0, true)
			_b.bar(KvShipPlan.side(z, foot, s, -0.18), KvShipPlan.side(z, d, s, -0.18), Vector2(0.10, 0.22) if k % 3 else Vector2(0.16, 0.34), cold.darkened(0.1 * (k % 2)))
		if k % 3 == 0:
			_b.on("painted_steel", 1.0, 0.0, true)
			_b.span(Vector3(-13.3, d - 0.34, z - 0.07), Vector3(-0.1, d, z + 0.07), cold)
		z += 0.8
		k += 1
	_b.on("painted_steel", 1.0, 0.0, true)
	for u: float in [-3.4, 3.4]:                                   # two long beams that carry the deck
		_b.span(Vector3(-KvShipPlan.HALF + u - 0.10, d - 0.52, from), Vector3(-KvShipPlan.HALF + u + 0.10, d - 0.02, to), cold)
	var hole := _hole_in(from, to)                                 # the deck from below
	var under := [[-13.4, 0.0, from, to]] if hole.is_empty() else [[-13.4, 0.0, from, hole.z0], [-13.4, 0.0, hole.z1, to], [-13.4, hole.x0, hole.z0, hole.z1], [hole.x1, 0.0, hole.z0, hole.z1]]
	for h: Array in under:
		_b.on("painted_steel", 1.0, 0.0, true)
		_b.sheet(Vector3(h[0], d, h[2]), Vector3(h[1] - h[0], 0, 0), Vector3(0, 0, h[3] - h[2]), Vector3.DOWN, cold, 1.9)
	for e: Array in [[from, 1.0], [to, -1.0]]:                    # a steel wall at each end
		_b.on("painted_steel", 1.0, 0.0, true)
		_b.sheet(Vector3(-13.4, foot, e[0]), Vector3(13.4, 0, 0), Vector3(0, d - foot, 0), Vector3(0, 0, e[1]), cold, 1.8)
		for i in 9:
			_b.span(Vector3(-12.9 + i * 1.55, foot, e[0] - 0.01 if e[1] < 0.0 else e[0]), Vector3(-12.8 + i * 1.55, d, e[0] + 0.14 * e[1]) if e[1] > 0.0 else Vector3(-12.8 + i * 1.55, d, e[0] + 0.01), cold)


func _inner(z0: float, z1: float, v0: float, v1: float, s: float, c: Color) -> void:
	_b.on("rusted_tin", 1.0, 0.0, true)
	_b.turn = true
	_b.grow = 2.0
	var a := KvShipPlan.side(z0, v0, s, -0.05)
	_b.sheet(a, KvShipPlan.side(z1, v0, s, -0.05) - a, KvShipPlan.side(z0, v1, s, -0.05) - a, Vector3(-s, 0, 0), Color(0.66, 0.78, 0.84), 1.8)


## What people laid level in there: boards on blocks, their cargo, their lanterns.
func _hold() -> void:
	var y := _floor()
	var s: Dictionary = KvQuarterPlan.data().ship
	_b.on("boards", 1.0, 0.1, true)
	_b.turn = true
	_b.sheet(Vector3(-32.1, y, s.hold[1]), Vector3(13.75, 0, 0), Vector3(0, 0, s.hold[0] - s.hold[1]), Vector3.UP, Color(0.74, 0.68, 0.60), 1.7)
	_b.on("beam_adze", 1.0, 0.0, true)
	for x: float in [-31.4, -18.95]:                              # a beam along both edges, where the boards end at the steel
		_b.span(Vector3(x - 0.12, y - 0.05, s.hold[0]), Vector3(x + 0.12, y + 0.10, 159.9 if x > -20.0 else float(s.hold[1])), Color(0.55, 0.50, 0.44))
	_b.span(Vector3(-19.07, y - 0.05, 163.1), Vector3(-18.83, y + 0.10, s.hold[1]), Color(0.55, 0.50, 0.44))
	for l: Vector3 in LANTERNS:
		_shapes.append(["lantern", KvBuild.at(l + Vector3(0, y - 0.25, 0)), 700])
		_b.on(KvSheetBuild.GLASS, 1.0)
		_b.box(KvBuild.at(l + Vector3(0, y - 0.13, 0)), Vector3(0.03, 0.06, 0.03), Color.WHITE)
		_t.uv2 = Vector2(KvBuild.RUST, 0)
		_t.rod([l + Vector3(0, y, 0), Vector3(l.x, KvShipPlan.deck(lane.plan, l.x) - 0.4, l.z)], 0.006, Color(0.1, 0.1, 0.1, 0.6), 3)
	for q: Array in s.things:
		var lo := Vector3(q[0], y + q[2], q[4])
		var hi := Vector3(q[1], y + q[3], q[5])
		var n := absi(hash(Vector2(q[0], q[4])))
		match q[6]:
			"pillar":
				var mid := (lo + hi) * 0.5
				_b.on("painted_steel", 1.0, 0.0, true)
				_b.turned(KvBuild.at(Vector3(mid.x, y, mid.z)), [[0.09, KvShipPlan.deck(lane.plan, mid.x) - y - 0.4], [0.09, 0.0]], Color(OXIDE, 0.4), 12)
				_b.span(Vector3(mid.x - 0.2, y, mid.z - 0.2), Vector3(mid.x + 0.2, y + 0.03, mid.z + 0.2), Color(OXIDE, 0.3))
			"cases": _cases(lo, hi, n)
			"sacks": _sacks(lo, hi, n)
			"drums":
				var across := hi.x - lo.x > hi.z - lo.z
				var many := roundi(maxf(hi.x - lo.x, hi.z - lo.z) / 0.62)
				for i in many:
					var p := lo.lerp(hi, (i + 0.5) / many)
					_shapes.append(["oil_drum", Transform3D(Basis(Vector3.UP, i * 2.1 + n % 7), Vector3(p.x if across else (lo.x + hi.x) * 0.5, y, p.z if not across else (lo.z + hi.z) * 0.5)), 700])
			"timber":
				for i in 5:
					for k in 5:
						_b.on("boards", 1.0, 0.0, true)
						_b.span(Vector3(lerpf(lo.x, hi.x, i / 5.0), lerpf(lo.y, hi.y, k / 5.0) + 0.01, lo.z + 0.1 * ((i * 3 + k) % 4)), Vector3(lerpf(lo.x, hi.x, (i + 1) / 5.0) - 0.02, lerpf(lo.y, hi.y, (k + 1) / 5.0) - 0.02, hi.z - 0.1 * ((i + k * 2) % 4)), Color(0.86, 0.76, 0.62).darkened(0.05 * ((i + k) % 4)))
	_way_down(y)


## Wooden cases with bands of steel, stacked by hand.
func _cases(lo: Vector3, hi: Vector3, n: int) -> void:
	var nx := maxi(1, roundi((hi.x - lo.x) / 1.15))
	var nz := maxi(1, roundi((hi.z - lo.z) / 1.15))
	var ny := maxi(1, roundi((hi.y - lo.y) / 0.85))
	var s := Vector3((hi.x - lo.x) / nx, (hi.y - lo.y) / ny, (hi.z - lo.z) / nz)
	for i in nx:
		for k in nz:
			for h in ny:
				var r := absi(hash(Vector3i(i + n, h, k)))
				if h == ny - 1 and ny > 1 and r % 5 == 0:
					continue                                    # somebody took it
				var where := Transform3D(Basis(Vector3.UP, 0.05 * ((r % 7) - 3) / 3.0), lo + Vector3((i + 0.5) * s.x, (h + 0.5) * s.y, (k + 0.5) * s.z))
				var c := Color(0.86, 0.76, 0.62).darkened(0.07 * (r % 4))
				_b.on("boards", 1.0, 0.0, true)
				_b.turn = r % 2 == 0
				_b.shift = Vector2(r % 11, r % 5) * 0.31
				_b.box(where, s - Vector3(0.05, 0.02, 0.05), c)
				_b.on("beam_adze", 1.0, 0.0, true)
				for z: float in [-1.0, 1.0]:
					for y: float in [-0.42, 0.42]:
						_b.box(where * KvBuild.at(Vector3(0, y * s.y, z * (s.z * 0.5 - 0.015))), Vector3(s.x - 0.05, 0.09, 0.03), c.darkened(0.12))
						_b.box(where * KvBuild.at(Vector3(z * (s.x * 0.5 - 0.015), y * s.y, 0)), Vector3(0.03, 0.09, s.z - 0.05), c.darkened(0.12))


## Rice sacks in layers, a few thrown on top.
func _sacks(lo: Vector3, hi: Vector3, n: int) -> void:
	var nx := maxi(1, roundi((hi.x - lo.x) / 0.80))
	var nz := maxi(1, roundi((hi.z - lo.z) / 0.50))
	var ny := maxi(1, roundi((hi.y - lo.y) / 0.21))
	_t.uv2 = Vector2(KvBuild.WOVEN, 1)
	for h in ny:
		for i in nx:
			for k in nz:
				if h < ny - 1 and i > 0 and i < nx - 1 and k > 0 and k < nz - 1:
					continue                                    # nobody sees those
				var r := absi(hash(Vector3i(i + n, h * 3, k)))
				if h == ny - 1 and r % 3 == 0:
					continue
				var c := lo + Vector3((i + 0.5 + 0.10 * (h % 2)) * (hi.x - lo.x) / (nx + 0.1), (h + 0.5) * (hi.y - lo.y) / ny, (k + 0.5) * (hi.z - lo.z) / nz)
				var where := Transform3D(Basis(Vector3.UP, 0.10 * ((r % 7) - 3) / 3.0 + PI * 0.5) * Basis.from_scale(Vector3(0.27, 0.125, 0.43)), c)
				_t.turned(where, [[0.0, 1.0], [0.55, 0.86], [0.92, 0.42], [1.0, 0.0], [0.92, -0.42], [0.55, -0.86], [0.0, -1.0]], Color(0.46, 0.39, 0.27, 0.95).darkened(0.07 * (r % 4)), 8)


## The ladder from the deck.
func _way_down(y: float) -> void:
	for l: Array in lane.plan.climbs:
		if l[0].z == KvShipPlan.WAY_DOWN.y and l[0].x == KvShipPlan.WAY_DOWN.x:
			KvBoxYard.ladder(_t, Vector3(l[0].x, y, l[0].z), l[1].y, l[2])


# ---------------------------------------------------------------- small things on deck, and what it did to the quay

func _gear() -> void:
	var d := KvShipPlan.DECK
	var m := -KvShipPlan.HALF
	var back := KvShipPlan.lies(lane.plan).affine_inverse()
	for l: Array in lane.plan.climbs:                            # the ladder over its side hangs straight down
		if l[0].z == KvShipPlan.LADDER:
			var b := KvBuild.new()
			KvBoxYard.ladder(b, l[0], l[1].y + 0.95, l[2])
			var made := b.mesh()
			_t.st.append_from(made, 0, back)
			_t._n += made.surface_get_array_len(0)
			_t.count += b.count
	_t.uv2 = Vector2(KvBuild.PAINT, 0)
	for z: float in [9.0, 76.6]:                                  # bitts at both ends, ropes that lead ashore
		for s: float in [-1.0, 1.0]:
			var up := KvShipPlan.FORE_HIGH if z < KvShipPlan.FORE else 0.0
			var w := KvShipPlan.half(z, d) - 0.9
			for q: float in [-0.28, 0.28]:
				_t.turned(KvBuild.at(Vector3(m + s * w, d + up, z + q)), [[0.0, 0.50], [0.17, 0.49], [0.17, 0.42], [0.12, 0.40], [0.12, 0.0]], Color(0.10, 0.11, 0.12, 0.6), 10)
	for t: Array in KvQuarterPlan.data().ship.deck_things:
		if t[0] == "vent":                                        # a cowl that once caught the wind
			var p := Vector3(m + (t[1] + t[2]) * 0.5, d, (t[4] + t[5]) * 0.5 - 120.0)
			var c := Color(0.50, 0.48, 0.42, 0.65)
			_t.uv2 = Vector2(KvBuild.PAINT, 0)
			_t.turned(KvBuild.at(p), [[0.20, 1.25], [0.20, 0.08], [0.30, 0.0]], c, 12)
			var faces := Basis(Vector3.UP, p.z * 1.7) * Basis(Vector3.RIGHT, PI * 0.5)
			_t.turned(Transform3D(faces, p + Vector3(0, 1.38, 0)), [[0.30, 0.36], [0.42, 0.40], [0.40, 0.26], [0.30, 0.05], [0.16, -0.14], [0.0, -0.18]], c, 14)
			_t.turned(Transform3D(faces, p + Vector3(0, 1.38, 0)), [[0.0, 0.10], [0.30, 0.12], [0.36, 0.34]], Color(0.32, 0.07, 0.04, 0.8), 14)
	_t.uv2 = Vector2(KvBuild.CLOTH, 2)
	for q: Array in [[Vector3(m + 4.9, d, 33.6), 0.42], [Vector3(m - 5.0, d, 58.0), 0.46], [Vector3(m + 4.8, d, 78.4), 0.4]]:      # coils of rope
		for k in 4:
			var ring := []
			for i in 15:
				ring.append(q[0] + Vector3(cos(TAU * i / 14.0) * (q[1] - 0.02 * k), 0.035 + 0.06 * k, sin(TAU * i / 14.0) * (q[1] - 0.02 * k)))
			_t.rod(ring, 0.032, Color(0.42, 0.33, 0.20, 0.95).darkened(0.08 * (k % 2)), 5)
	_t.uv2 = Vector2(KvBuild.METAL, 0)
	for s: float in [-1.0, 1.0]:                                  # the anchors in their eyes
		var p := KvShipPlan.side(4.6, 3.6, s, 0.10)
		_t.box(Transform3D(Basis(Vector3.UP, s * 0.35), p), Vector3(0.20, 1.5, 0.24), Color(0.10, 0.09, 0.08, 0.8))
		_t.box(Transform3D(Basis(Vector3.UP, s * 0.35), p + Vector3(0.05 * s, -0.72, 0)), Vector3(0.24, 0.34, 1.35), Color(0.10, 0.09, 0.08, 0.8))
		_t.uv2 = Vector2(KvBuild.RUST, 0)
		for k in 7:
			_t.box(Transform3D(Basis(Vector3.UP, PI * 0.5 * (k % 2)), p + Vector3(0, 0.80 + 0.17 * k, 0)), Vector3(0.05, 0.21, 0.13), Color(0.2, 0.12, 0.08, 0.9))
		_t.uv2 = Vector2(KvBuild.METAL, 0)


## The kerb it broke: slabs that stand on edge, stones, and what was under them. The blocks say where.
func _broken_quay() -> void:
	var foot: float = lane.plan.data.foot
	var rng := RandomNumberGenerator.new()
	rng.seed = 139
	_t.uv2 = Vector2(KvBuild.MATT, 0)
	for b in lane.plan.blocks:
		if b.group == "ship rubble":
			var mid := (b.lo + b.hi) * 0.5
			var s := b.hi - Vector3(b.lo.x, foot, b.lo.z)
			for k in 3:                                         # slabs that lean on each other inside of the block
				var turn := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, rng.randf_range(0.25, 0.6) * (1.0 if k % 2 else -1.0)) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
				_t.box(Transform3D(turn, Vector3(mid.x + rng.randf_range(-0.2, 0.2) * s.x, foot + s.y * (0.30 + 0.22 * k), lerpf(b.lo.z, b.hi.z, (k + 0.5) / 3.0))), Vector3(s.x * 0.80, 0.24, s.z * 0.42), Color(0.27, 0.262, 0.245, 0.9).lightened(rng.randf() * 0.1))
			_t.uv2 = Vector2(KvBuild.MATT, 2)
			_t.turned(Transform3D(Basis.from_scale(Vector3(s.x * 0.62, 1, s.z * 0.60)), Vector3(mid.x, foot, mid.z)), [[0.0, s.y * 0.40], [0.4, s.y * 0.33], [0.75, s.y * 0.15], [1.0, 0.0]], Color(0.23, 0.215, 0.19, 0.95), 14)
			_t.uv2 = Vector2(KvBuild.MATT, 0)
	var bite := KvShipPlan.BITE
	for i in 150:                                                # crumbs, thicker near the edge
		var at := Vector2(bite.end.x - 0.4 - bite.size.x * sqrt(rng.randf()) * 0.86, rng.randf_range(bite.position.y - 1.5, bite.end.y + 1.5))
		if at.x < -17.9:
			continue
		var r := rng.randf_range(0.04, 0.20) * (1.0 if i % 6 else 1.8)
		var turn := Basis(Vector3(rng.randf_range(-1, 1), 1, rng.randf_range(-1, 1)).normalized(), rng.randf() * TAU)
		_t.box(Transform3D(turn, Vector3(at.x, foot + r * 0.25, at.y)), Vector3(r * 1.3, r * 0.8, r), Color(0.24, 0.235, 0.22, 0.95).lightened(rng.randf() * 0.12))
	for i in 9:                                                  # slabs pushed up out of the ground, one behind the other
		var z := lerpf(bite.position.y + 1.0, bite.end.y - 1.0, i / 8.0)
		for k in 2:
			var x := -17.2 + 1.35 * k + 0.2 * sin(i * 2.7)
			var up := 0.16 * (1.0 - 0.45 * k) * (0.6 + 0.4 * sin(i * 1.9 + k))
			_t.box(Transform3D(Basis(Vector3.BACK, -absf(up)) * Basis(Vector3.UP, 0.12 * sin(i * 3.1 + k)), Vector3(x, foot + absf(up) * 0.45 - 0.05, z)), Vector3(1.25, 0.16, 1.7), Color(0.26, 0.25, 0.235, 0.88).lightened(0.05 * ((i + k) % 3)))
