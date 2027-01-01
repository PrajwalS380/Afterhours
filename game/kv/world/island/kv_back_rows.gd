class_name KvBackRows
extends KvPortHalls
## What the big island sees of the lane's neighbours (chapter 70): the backs of its rows are houses with fronts of their own,
## and the tram has real sheds. The houses are the port's, wider or narrower, so they cost no new shapes. Bodies and bullets
## meet the plan's blocks: fit() makes those as high as the houses.
##   KvBackRows.fit(plan)                                 # while the plan is made
##   var r := KvBackRows.new(); r.setup(lane); add_child(r); r.look_from(eye, tier)

const HOUSES := ["B1", "B2", "B3", "B4", "B5", "B7", "B8", "B10", "R3", "R4", "R6", "T1", "T2", "T3", "T4", "T6"]
const FAR_FILES := "res://game/kv/world/island/looks/back_%s.res"      ## baked by tests/tools/kv_port_far_bake.tscn -- --back
const CLOSE := [10.0, 14.0, 22.0]        ## m, for each picture setting: up to here the fine one
const MIDDLE := [18.0, 26.0, 45.0]
const SMALL := [6.0, 9.0, 16.0]
const PLINTH := 0.3
const SHED := KvShorePlan.SHED

var rows: Array[Dictionary] = []         ## {house, far, box}
var _eye := Vector3.INF


static func ours(b: KvLanePlan.Block) -> bool:
	return b.group == "tram shed" or b.name == "neighbour"


## [{block, id, front: a side, floor, stands: Transform3D}]
static func places(plan: KvLanePlan) -> Array:
	var out := []
	var used := {}
	for b in plan.blocks:
		if b.name != "neighbour":
			continue
		var front := "-x" if b.lo.x > 129.0 else "-z" if b.hi.z < 0.0 else "+z"
		var wide := b.hi.z - b.lo.z if front == "-x" else b.hi.x - b.lo.x
		var deep := b.hi.x - b.lo.x if front == "-x" else b.hi.z - b.lo.z
		var best := ""
		var least := INF
		for id: String in HOUSES:
			var p := KvQuarterLook.plot(id)
			var off := absf(log(wide / (p.x1 - p.x0))) + 0.5 * absf(log(deep / (p.z1 - p.z0))) + 0.32 * int(used.get(id, 0)) + absi(hash([id, roundi(b.lo.x)])) % 100 * 0.002
			if off < least:
				least = off
				best = id
		used[best] = int(used.get(best, 0)) + 1
		var y := -INF                                    # as high as the ground before it, at its highest place
		for i in 5:
			var u := wide * i / 4.0
			var at := Vector2(b.lo.x - 0.6, b.lo.z + u) if front == "-x" else Vector2(b.lo.x + u, b.lo.z - 0.6 if front == "-z" else b.hi.z + 0.6)
			y = maxf(y, KvGroundPlan.the().level(at.x, at.y) if KvGroundPlan.beyond(at.x, at.y) else plan.street(clampf(at.x, 0.0, 120.0)))
		y += PLINTH
		var q := KvQuarterLook.plot(best)
		var s := Basis.from_scale(Vector3(wide / (q.x1 - q.x0), 1.0, deep / (q.z1 - q.z0)))
		var t := Transform3D(Basis(Vector3.UP, PI) * s, Vector3(b.hi.x, y, b.lo.z))
		if front == "+z":
			t = Transform3D(s, Vector3(b.lo.x, y, b.hi.z))
		elif front == "-x":
			t = Transform3D(Basis(Vector3.UP, -PI / 2.0) * s, Vector3(b.lo.x, y, b.lo.z))
		out.append({"block": b, "id": best, "front": front, "floor": y, "stands": t, "high": q.floors * KvQuarterPlan.STOREY})
	return out


static func fit(plan: KvLanePlan) -> void:
	for p: Dictionary in places(plan):
		(p.block as KvLanePlan.Block).hi.y = p.floor + p.high


func setup(lane_: KvLane) -> void:
	lane = lane_
	name = "BackRows"
	var foot := KvBuild.new()
	foot.uv2 = Vector2(KvBuild.MATT, 0)
	for p: Dictionary in places(lane.plan):
		var b: KvLanePlan.Block = p.block
		var h := KvHouse.read(KvQuarterLook.HOUSES + p.id)
		h.transform = p.stands
		h.hides.visible = false                          # its box is as wide as the unscaled house
		add_child(h)
		foot.box(KvBuild.at(Vector3((b.lo.x + b.hi.x) * 0.5, p.floor - 1.75, (b.lo.z + b.hi.z) * 0.5)), Vector3(b.hi.x - b.lo.x + 0.1, 3.5, b.hi.z - b.lo.z + 0.1), Color(0.36, 0.34, 0.31, 0.9))
		var o := BoxOccluder3D.new()                     # the lane and the port behind them needn't be drawn
		o.size = Vector3(b.hi.x - b.lo.x + 0.1, p.high + 2.0, b.hi.z - b.lo.z - 1.0)
		if p.front == "-x":
			o.size = Vector3(b.hi.x - b.lo.x - 1.0, p.high + 2.0, b.hi.z - b.lo.z + 0.1)
		var hides := OccluderInstance3D.new()
		hides.occluder = o
		hides.position = Vector3((b.lo.x + b.hi.x) * 0.5, p.floor + p.high * 0.5 - 1.2, (b.lo.z + b.hi.z) * 0.5)
		add_child(hides)
		var f := MeshInstance3D.new()
		f.name = "far %d" % rows.size()
		var file: String = FAR_FILES % p.id
		f.mesh = load(file) if ResourceLoader.exists(file) else h.parts.middle.mesh
		f.material_override = KvHouseSheet.material()
		f.set_instance_shader_parameter("under", Color(0.62, 0.58, 0.50, 0.25))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.transform = p.stands
		add_child(f)
		rows.append({"house": h, "far": f, "box": AABB(Vector3(b.lo.x, p.floor - 3.0, b.lo.z), Vector3(b.hi.x - b.lo.x, p.high + 3.0, b.hi.z - b.lo.z)), "id": p.id})
	_ends()
	var m := _thing_node(self, foot.mesh())
	m.name = "feet"
	KvThings.outside(m, 0.6)
	for s: float in [-1.0, 1.0]:
		_tram_shed(s)
	shine(1.0)


## Houses of a row have no walls of their own between them. Where a row ends or steps, one would look into the rooms.
func _ends() -> void:
	_b = KvSheetBuild.new()
	for p: Dictionary in places(lane.plan):
		var b: KvLanePlan.Block = p.block
		var box := {"x0": b.lo.x, "x1": b.hi.x, "z0": b.lo.z, "z1": b.hi.z}
		for side: String in (["-z", "+z"] if p.front == "-x" else ["-x", "+x"]):
			var s := _side(box, side, p.floor)
			_b.on("brick", 0.05)
			_b.face(_on(s, 0, 0, -0.02), s.way * s.long, p.high, s.out, [], Color(0.86, 0.78, 0.72), 9.0)
			_b.on("lime_wash", 0.9)
			_b.face(_on(s, s.long, 0, -0.10), -s.way * s.long, p.high, -s.out, [], Color(0.40, 0.38, 0.34), 5.0)
	KvSheetBuild.node(_b.lists(), self, "ends")
	_b = null


func shine(power: float) -> void:
	super.shine(power)
	for r in rows:
		(r.house as KvHouse).shine(power, KvQuarterLook.GLOW * power, KvQuarterLook.BULB)
		r.far.set_instance_shader_parameter("room_light", Color(KvQuarterLook.BULB, KvQuarterLook.GLOW * power))


func look_from(eye: Vector3, tier: int) -> void:
	if eye.distance_squared_to(_eye) < 0.04:
		return
	_eye = eye
	super.look_from(eye, tier)
	for r in rows:
		var out: float = KvBoxYard._gap(r.box, eye)
		var h: KvHouse = r.house
		var far: bool = out > MIDDLE[tier]
		h.visible = not far
		r.far.visible = far
		if far:
			continue
		var goes := clampf((out - CLOSE[tier]) / KvHouse.FADE + 1.0, 0.0, 1.0)
		for n: String in h.parts:
			var part: MeshInstance3D = h.parts[n]
			match KvHouse.kind_of(n):
				"near":
					part.visible = goes < 1.0
				"middle":
					part.visible = goes > 0.0
					h._fade(part, goes)
				"things":
					part.visible = out < SMALL[tier]
				"outside":
					part.visible = out < 20.0
				"wear":
					part.visible = out < 12.0
				_:
					part.visible = false
		h.leave_out(h.transform.affine_inverse() * eye)


# ---------------------------------------------------------------- tram sheds

## Brick between iron-bound corners, tall windows with small panes, a tin roof with a lantern, open where the rails go in.
func _tram_shed(s: float) -> void:
	var y := lane.plan.street(120.0)
	var top := y + 6.6
	var half: float = SHED[3] + 0.35
	var p := {"id": "tram %d" % int(s), "x0": SHED[0], "x1": SHED[1], "z0": s * SHED[2] - half, "z1": s * SHED[2] + half}
	var n := Node3D.new()
	n.name = p.id
	add_child(n)
	parts[p.id] = n
	var piece := {"box": AABB(Vector3(p.x0, y, p.z0), Vector3(p.x1 - p.x0, 8.0, p.z1 - p.z0)), "things": []}
	for fine: bool in [true, false]:
		_fine = fine
		_b = KvSheetBuild.new()
		_t = KvBuild.new()
		_shapes = []
		for side: String in SIDES:
			_shed_side(p, side, y, 6.6)
		_tin_roof(p.z0 - 0.4, p.z1 + 0.4, p.x0 - 0.5, p.x1 + 0.4, top + 0.02, top + 1.35, s * SHED[2], 70 + int(s), true)
		_b.on("patched_concrete", 0.9)
		for z: float in [-1.0, 1.0]:                     # beside the rails
			_b.sheet(Vector3(p.x0 + 0.35, y + 0.02, s * SHED[2] + (0.95 if z > 0.0 else -2.5)), Vector3(SHED[1] - SHED[0] - 0.7, 0, 0), Vector3(0, 0, 1.55), Vector3.UP, Color(0.7, 0.7, 0.68), 4.0)
		if fine:
			for i in 4:                                  # iron ties under the roof
				var x: float = p.x0 + 2.0 + i * 3.6
				_b.on("cast_iron", 0.9)
				_b.span(Vector3(x - 0.05, top - 0.12, p.z0 + 0.3), Vector3(x + 0.05, top + 0.02, p.z1 - 0.3), Color.WHITE)
				_b.bar(Vector3(x, top, p.z0 + 0.6), Vector3(x, top + 1.1, s * SHED[2]), Vector2(0.07, 0.07), Color.WHITE)
				_b.bar(Vector3(x, top, p.z1 - 0.6), Vector3(x, top + 1.1, s * SHED[2]), Vector2(0.07, 0.07), Color.WHITE)
		if fine:
			piece.near = [KvSheetBuild.node(_b.lists(), n, "near")]
		else:
			piece.plain = KvSheetBuild.node(_b.lists(), n, "plain", false)
	pieces.append(piece)
	_b = null
	_t = null


func _shed_side(p: Dictionary, side: String, y: float, high: float) -> void:
	var s := _side(p, side, y)
	var brick := Color(0.92, 0.82, 0.76)
	var stone := Color(0.88, 0.86, 0.80)
	var open_ := side == "-x"
	var bays := 1 if side.ends_with("x") else 4
	var wide: float = s.long / bays
	var holes := []
	if not open_:
		for i in bays:
			var u := wide * (i + 0.5)
			holes.append([u - 0.75, u + 0.75, 1.5, 4.9])
	var gap := [[0.35, s.long - 0.35, 0.0, 6.1]] if open_ else holes
	_b.on("brick", 0.05)
	_b.face(_on(s, 0, 0), s.way * s.long, high, s.out, gap, brick, 9.0)
	_b.on("grindstone", 0.0)
	_b.face(_on(s, 0, -2.5), s.way * s.long, 2.5, s.out, [], Color(0.75, 0.75, 0.72), 9.0)
	if not open_:
		_strip(s, 0, s.long, 0.0, 0.55, 0.0, 0.07, Color(0.75, 0.75, 0.72))
	_b.on("lime_wash", 0.9)                              # inside
	_b.face(_on(s, s.long, 0, -0.35), -s.way * s.long, high, -s.out, gap.map(func(h: Array) -> Array: return [s.long - h[1], s.long - h[0], h[2], h[3]]), Color(0.40, 0.38, 0.34), 5.0)
	_b.on("brick", 0.05)
	for i in bays + 1:                                   # piers
		var u: float = clampf(wide * i, 0.3, s.long - 0.3)
		_strip(s, u - 0.3, u + 0.3, 0.0, high - 0.35, 0.0, 0.12, brick.darkened(0.08))
		_b.on("grindstone", 0.0)
		_strip(s, u - 0.35, u + 0.35, high - 0.5, high - 0.3, 0.0, 0.17, stone)
		_b.on("brick", 0.05)
	_b.on("grindstone", 0.0)
	_strip(s, -0.1, s.long + 0.1, high - 0.22, high, 0.0, 0.16, stone)
	if side.ends_with("x"):                              # gables
		_b.on("brick", 0.05)
		var m := _on(s, s.long * 0.5, high)
		for q: float in [0.0, s.long]:
			_b.quad([m, _on(s, q, high), _on(s, q, high), m + Vector3(0, 1.3, 0)], s.out, brick)
			_b.quad([m - s.out * 0.35, _on(s, q, high, -0.35), _on(s, q, high, -0.35), m - s.out * 0.35 + Vector3(0, 1.3, 0)], -s.out, brick.darkened(0.2))
	for i in holes.size():
		var h: Array = holes[i]
		_b.on("brick", 0.3)
		_b.reveal(s.a, s.way, s.out, h, 0.2, brick.darkened(0.2))
		_panes(s, h, 4, 8 if _fine else 4, 0.18, Color(0.022, 0.026, 0.03), Color(0.62, 0.78, 0.72), hash([side, i]))
		_b.on("grindstone", 0.0)
		_strip(s, h[0] - 0.14, h[1] + 0.14, h[2] - 0.14, h[2], 0.0, 0.13, stone)
		_b.on("brick", 0.1)
		_b.turn = true
		_strip(s, h[0] - 0.16, h[1] + 0.16, h[3], h[3] + 0.3, 0.0, 0.05, brick.lightened(0.12))
	if open_:                                            # an iron frame, and doors that stand open on their rail
		_b.on("painted_steel", 0.2)
		var green := Color(0.42, 0.62, 0.52)
		for u: float in [0.35, s.long - 0.5]:
			_strip(s, u, u + 0.15, 0.0, 6.1, -0.35, 0.05, green)
		_strip(s, 0.0, s.long, 5.95, 6.2, 0.0, 0.16, green)
