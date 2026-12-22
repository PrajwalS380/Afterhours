class_name FortMap
extends NavigationRegion3D
## The old Fort (DR-021 part 2, D-1106), built from FortLayout's numbers with greybox boxes (one mesh per material):
## a 60 m square of sandstone walls 5 m high with a 2 m walkway and crenellated parapets, timber gates with an iron
## frame, two weak wall sections, ramps up to the walkway inside, a courtyard of ruins (broken columns, a dry fountain,
## low walls for cover) and the keep's clock tower: 8 x 8 m, 18 m to a crenellated top, switchback stairs inside, a lit
## clock face over the door. Torches along the walls. The rules' props are shown here: gates and wall sections vanish
## into rubble when breached, ladders lean on the walls, barricades are sandbag walls, field posts are tents, mounted
## lights are spotlights. The navigation mesh is baked before gates, wall sections and items go in (bots know every
## opening; the solid pieces only block bodies until they fall).

const H := FortLayout.HALF
const T := FortLayout.WALL_T
const WY := FortLayout.WALK_Y
const GATE_H := 4.0

var palette: Greybox
var _batch: GreyboxBatch
var _with_lights := true
var prop_nodes := {}                     ## prop id → Node3D (gates, wall sections and bought items)
var _rubble := {}                        ## prop id → true once its rubble is down
var _merlons := []                       ## where each battlement merlon stands (D-1395)
var _spouts := []                        ## the walls' drain spouts (D-1395)


func build(props: Dictionary, with_nav := true, lights := true) -> void:
	_with_lights = lights
	palette = Greybox.new(self)
	_batch = GreyboxBatch.new(self, palette)
	_ground()
	_walls()
	_ramps()
	_courtyard()
	_tower()
	for g: Vector3 in FortLayout.GATES.values():   # worn stone tracks up the hill to the gates (D-1588)
		var out := g.normalized()
		_batch.box("ground", out * 65.0 + Vector3(0, 0.012, 0), Vector3(5.0, 0.03, 70.0) if out.x == 0.0 else Vector3(70.0, 0.03, 5.0), "flagstone", Vector3.ZERO, false)
	_batch.finish()
	_draw_battlements()
	if lights:
		FortDressing.dress(self)
	if with_nav:
		_bake()
	for id in props:
		_make_prop(id, props[id])
	if lights:
		_torches()


# ---------------------------------------------------------------- ground and walls

func _ground() -> void:
	_batch.box("ground", Vector3(0, -0.5, 0), Vector3(200, 1, 200), "earth")
	for side in [-1, 1]:   # the hill's edge keeps everyone near the Fort
		_batch.box("ground", Vector3(side * 100.5, 2, 0), Vector3(1, 4, 200), "fort_stone")
		_batch.box("ground", Vector3(0, 2, side * 100.5), Vector3(200, 4, 1), "fort_stone")
	_batch.box("courtyard", Vector3(0, 0.02, 0), Vector3(2 * H - 2 * T, 0.04, 2 * H - 2 * T), "flagstone")


## Openings along each wall: [from, to] in the wall's own coordinate (x for north/south, z for east/west).
func _openings(side: String) -> Array:
	var out := []
	for id in FortLayout.GATES:
		var g: Vector3 = FortLayout.GATES[id]
		if _side_of(g) == side:
			var c := g.x if side in ["north", "south"] else g.z
			out.append([c - FortLayout.GATE_W * 0.5, c + FortLayout.GATE_W * 0.5])
	for id in FortLayout.BREACHES:
		var b: Vector3 = FortLayout.BREACHES[id]
		if _side_of(b) == side:
			var c := b.x if side in ["north", "south"] else b.z
			out.append([c - 3.0, c + 3.0])
	out.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	return out


static func _side_of(p: Vector3) -> String:
	if absf(p.z + H) < 0.5: return "north"
	if absf(p.z - H) < 0.5: return "south"
	if absf(p.x - H) < 0.5: return "east"
	return "west"


func _walls() -> void:
	for side in ["north", "south", "east", "west"]:
		var along_x: bool = side in ["north", "south"]
		var sign := -1.0 if side in ["north", "west"] else 1.0
		var c := sign * (H - T * 0.5)            # the wall's centre line
		var pieces := []
		var from := -H
		for o in _openings(side):
			pieces.append([from, o[0]])
			pieces.append([o[0], o[1], true])    # an opening: only a lintel above it
			from = o[1]
		pieces.append([from, H])
		for p in pieces:
			var a: float = p[0]
			var b: float = p[1]
			var mid := (a + b) * 0.5
			var len := b - a
			var opening: bool = p.size() > 2
			var y0 := GATE_H if opening else 0.0
			var hgt := WY - y0
			var pos := Vector3(mid, y0 + hgt * 0.5, c) if along_x else Vector3(c, y0 + hgt * 0.5, mid)
			var size := Vector3(len, hgt, T) if along_x else Vector3(T, hgt, len)
			_batch.box("walls_" + side, pos, size, "fort_stone")
		# the parapet on the outer edge: merlons 1.2 m with 0.8 m gaps (cover for defenders). Each is a kangura drawn
		# instanced (FortParts.merlon, D-1395); its box collides unseen.
		var outer := sign * (H - 0.25)
		var x := -H
		while x < H - 0.1:
			var w := minf(1.2, H - x)
			var pp := Vector3(x + w * 0.5, WY + 0.6, outer) if along_x else Vector3(outer, WY + 0.6, x + w * 0.5)
			var ps := Vector3(w, 1.2, 0.5) if along_x else Vector3(0.5, 1.2, w)
			_batch.box("walls_" + side, pp, ps, GreyboxBatch.HIDDEN + "fort_stone")
			_merlons.append(Transform3D(Basis(Vector3.UP, 0.0 if along_x else PI * 0.5) * Basis.from_scale(Vector3(w / 1.2, 1, 1)),
				pp - Vector3(0, 0.6, 0)))
			x += 2.0
		# A battered plinth along the foot of the outer face, a string course under the walkway, drain spouts.
		var face := sign * H
		for p in pieces:
			if p.size() > 2:
				continue
			var a2: float = p[0]
			var b2: float = p[1]
			var plinth := Vector3((a2 + b2) * 0.5, 0.42, face + sign * 0.12) if along_x else Vector3(face + sign * 0.12, 0.42, (a2 + b2) * 0.5)
			var tilt := Vector3(-sign * 14.0, 0, 0) if along_x else Vector3(0, 0, sign * 14.0)
			_batch.box("walls_" + side, plinth, Vector3(b2 - a2, 0.9, 0.36) if along_x else Vector3(0.36, 0.9, b2 - a2), "fort_stone", tilt, false)
			var sx := a2 + 3.5
			while sx < b2 - 1.0:
				var at := Vector3(sx, WY - 0.45, face) if along_x else Vector3(face, WY - 0.45, sx)
				var yaw := (0.0 if sign > 0 else PI) if along_x else (PI * 0.5 if sign > 0 else -PI * 0.5)
				_spouts.append(Transform3D(Basis(Vector3.UP, yaw), at))
				sx += 7.5
		var course := Vector3(0, WY - 0.12, face + sign * 0.08) if along_x else Vector3(face + sign * 0.08, WY - 0.12, 0)
		_batch.box("walls_" + side, course, Vector3(2 * H + 0.2, 0.2, 0.18) if along_x else Vector3(0.18, 0.2, 2 * H + 0.2), "fort_stone", Vector3.ZERO, false)
	for cx in [-1, 1]:   # corner towers, a little taller
		for cz in [-1, 1]:
			_batch.box("walls_corner", Vector3(cx * (H - 1.5), (WY + 2.0) * 0.5, cz * (H - 1.5)), Vector3(3.4, WY + 2.0, 3.4), "fort_stone")


## The merlons (stone in the walls' own block material, slits in their dark) and spouts, each one instanced draw.
func _draw_battlements() -> void:
	var stone := PartKit.new(false)
	FortParts.merlon(stone, false)
	var slits := PartKit.new(false)
	FortParts.merlon(slits, true)
	var by_side := {}                         # each wall's merlons are one draw, lit by that wall's own lamps (D-1588)
	for xf: Transform3D in _merlons:
		var side := "tower" if xf.origin.y > WY + 3.0 else _side_near(xf.origin)
		if not by_side.has(side):
			by_side[side] = []
		by_side[side].append(xf)
	for side: String in by_side:
		_multi("Merlons_" + side, stone.mesh(), by_side[side]).material_override = palette.material_for("fort_stone")
	_multi("MerlonSlits", slits.mesh(), _merlons)
	var sp := PartKit.new(false)
	FortParts.spout(sp)
	_multi("Spouts", sp.mesh(), _spouts)


static func _side_near(p: Vector3) -> String:
	if absf(p.x) > absf(p.z):
		return "east" if p.x > 0 else "west"
	return "south" if p.z > 0 else "north"


func _multi(node_name: String, mesh: Mesh, xfs: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.visibility_range_end = 160.0
	add_child(mmi)
	return mmi


## Ramps from the courtyard up to the walkway (defenders' way up; 5 m over 10 m).
func _ramps() -> void:
	var run := 10.0
	var ang := rad_to_deg(atan(WY / run))
	var len := sqrt(run * run + WY * WY)
	# along the inside of the north wall, rising westward to the walkway at x = −20
	var nz := -H + T + 1.1
	_batch.box("ramps", Vector3(-15, WY * 0.5 - 0.15, nz), Vector3(len, 0.3, 2.0), GreyboxBatch.HIDDEN + "fort_stone", Vector3(0, 0, ang))
	_batch.box("ramps", Vector3(-15, WY * 0.25, nz + 1.1), Vector3(run, WY * 0.5, 0.25), GreyboxBatch.HIDDEN + "fort_stone")
	# along the inside of the east wall, rising southward to the walkway at z = 20
	var ex := H - T - 1.1
	_batch.box("ramps", Vector3(ex, WY * 0.5 - 0.15, 15), Vector3(2.0, 0.3, len), GreyboxBatch.HIDDEN + "fort_stone", Vector3(ang, 0, 0))
	_batch.box("ramps", Vector3(ex - 1.1, WY * 0.25, 15), Vector3(0.25, WY * 0.5, run), GreyboxBatch.HIDDEN + "fort_stone")
	# D-1420: dressed stone ramps on piers; the piers collide too.
	# (the slabs tilt so the north one climbs eastward and the east one northward)
	_look(self, "fort_ramp_n", func(k: PartKit) -> void: FortParts.ramp(k, run, WY, 2.0, 1.0), Vector3(-20, 0, nz))
	_look(self, "fort_ramp_e", func(k: PartKit) -> void: FortParts.ramp(k, run, WY, 2.0, -1.0), Vector3(ex, 0, 20), PI / 2)
	for f: float in [0.6, 0.86]:
		var ph := run * f * WY / run - 0.3
		_batch.box("ramps", Vector3(-20 + run * f, ph * 0.5, nz - 0.55), Vector3(0.6, ph, 0.6), GreyboxBatch.HIDDEN + "fort_stone")
		_batch.box("ramps", Vector3(ex + 0.55, ph * 0.5, 20 - run * f), Vector3(0.6, ph, 0.6), GreyboxBatch.HIDDEN + "fort_stone")


# ---------------------------------------------------------------- the courtyard of ruins

func _courtyard() -> void:
	var c := FortLayout.COURTYARD
	for i in 8:   # a dry fountain: a ring of low stone
		var a := TAU * i / 8.0
		_batch.box("ruins", c + Vector3(cos(a) * 2.6, 0.4, sin(a) * 2.6), Vector3(2.1, 0.8, 0.5), "fort_stone", Vector3(0, -rad_to_deg(a) + 90, 0))
	_batch.box("ruins", c + Vector3(0, 0.9, 0), Vector3(0.7, 1.8, 0.7), GreyboxBatch.HIDDEN + "fort_stone")
	_look(self, "fort_fountain", FortParts.fountain, c)
	var cols := [Vector3(-9, 0, -12), Vector3(9, 0, -12), Vector3(-11, 0, 2), Vector3(11, 0, 2), Vector3(-6, 0, 6), Vector3(6, 0, 6)]
	for i in cols.size():   # broken columns of different heights (D-1376: fluted shafts; the box only collides)
		var h := [3.2, 1.6, 2.4, 0.9, 2.8, 1.3][i] as float
		_batch.box("ruins", cols[i] + Vector3(0, h * 0.5, 0), Vector3(1.0, h, 1.0), GreyboxBatch.HIDDEN + "fort_stone")
		_look(self, "fort_column_%d" % i, func(k: PartKit) -> void: FortParts.broken_column(k, h, 31 + i * 7), cols[i], i * 0.7)
	var low := [[Vector3(-14, 0, -6), Vector3(5, 0.9, 0.6), 0.0], [Vector3(14, 0, -10), Vector3(4, 1.1, 0.6), 20.0],
		[Vector3(-3, 0, -20), Vector3(3.5, 1.0, 0.6), -10.0], [Vector3(5, 0, -2), Vector3(3, 0.8, 0.6), 75.0],
		[Vector3(-18, 0, 12), Vector3(4, 1.2, 0.6), 90.0], [Vector3(18, 0, 14), Vector3(3, 1.0, 0.6), 0.0]]
	for i in low.size():   # tumbled walls: waist-high cover, coursed stone over invisible boxes (D-1409)
		var w: Array = low[i]
		var sz: Vector3 = w[1]
		_batch.box("ruins", (w[0] as Vector3) + Vector3(0, sz.y * 0.5, 0), sz, GreyboxBatch.HIDDEN + "fort_stone", Vector3(0, w[2], 0))
		_look(self, "fort_tumbled_%d" % i, func(k: PartKit) -> void: FortParts.tumbled_wall(k, sz.x, sz.y, sz.z, 50 + i), w[0], deg_to_rad(w[2]))
	var heaps := [[Vector3(-7, 0, -4), 1.4], [Vector3(8, 0, -16), 1.0], [Vector3(-12, 0, 9), 1.2]]
	for i in heaps.size():   # rubble heaps
		var at: Vector3 = heaps[i][0]
		var s: float = heaps[i][1]
		_batch.box("ruins", at + Vector3(0, s * 0.3, 0), Vector3(2.2 * s, 0.6 * s, 1.6 * s), GreyboxBatch.HIDDEN + "fort_stone", Vector3(0, 25, 8))
		_batch.box("ruins", at + Vector3(0.6, s * 0.2, 0.7), Vector3(1.0 * s, 0.4 * s, 1.1 * s), GreyboxBatch.HIDDEN + "fort_stone", Vector3(10, -30, 0))
		_look(self, "fort_rubble_%d" % i, func(k: PartKit) -> void: FortParts.rubble(k, s, 70 + i), at, deg_to_rad(25.0))


# ---------------------------------------------------------------- the clock tower

func _tower() -> void:
	var t := FortLayout.TOWER
	var half := FortLayout.TOWER_SIZE * 0.5
	var top := FortLayout.TOWER_TOP_Y
	var wt := 0.6
	var n := t.z - half
	var s := t.z + half
	# walls, with the door on the north face over the west lane
	_batch.box("tower", Vector3(t.x, top * 0.5, s - wt * 0.5), Vector3(FortLayout.TOWER_SIZE, top, wt), "fort_stone")
	_batch.box("tower", Vector3(t.x - half + wt * 0.5, top * 0.5, t.z), Vector3(wt, top, FortLayout.TOWER_SIZE), "fort_stone")
	_batch.box("tower", Vector3(t.x + half - wt * 0.5, top * 0.5, t.z), Vector3(wt, top, FortLayout.TOWER_SIZE), "fort_stone")
	var door_a := t.x - half + wt
	var door_b := t.x - 0.6
	_batch.box("tower", Vector3((door_b + t.x + half) * 0.5, top * 0.5, n + wt * 0.5), Vector3(t.x + half - door_b, top, wt), "fort_stone")
	_batch.box("tower", Vector3((door_a + door_b) * 0.5, (top + 3.0) * 0.5, n + wt * 0.5), Vector3(door_b - door_a, top - 3.0, wt), "fort_stone")
	# switchback flights: the west lane rises north → south, the east lane south → north, 3 m each, with landings deep
	# enough at both ends for a body to turn round the spine
	var half_in := half - wt
	var landing := 1.8
	var zn := n + wt + landing
	var zs := s - wt - landing
	var run := zs - zn
	_batch.box("tower", Vector3(t.x, top * 0.5, t.z), Vector3(1.2, top, run - 1.2), "fort_stone")   # the spine (short of the landings)
	var ang := rad_to_deg(atan(3.0 / run))
	var len := sqrt(run * run + 9.0)
	var lane_c := (0.6 + half_in) * 0.5
	var lane_w := half_in - 0.6 - 0.1
	var west := t.x - lane_c
	var east := t.x + lane_c
	for k in 6:
		var y0 := 3.0 * k
		var west_lane := k % 2 == 0
		var x := west if west_lane else east
		var rot := Vector3(-ang if west_lane else ang, 0, 0)
		_batch.box("tower_stairs", Vector3(x, y0 + 1.5 - 0.15, (zn + zs) * 0.5), Vector3(lane_w, 0.3, len), "fort_stone", rot)
		# D-1433: stone steps over the slab, rising the slab's way.
		_look(self, "fort_flight", func(k: PartKit) -> void: FortParts.stone_flight(k, run, 3.0, lane_w, 15),
			Vector3(x, y0, zn if west_lane else zs), 0.0 if west_lane else PI)
		var land_y := y0 + 3.0
		if land_y < top - 0.1:
			var lz := (s - wt) - landing * 0.5 if west_lane else (n + wt) + landing * 0.5
			_batch.box("tower_stairs", Vector3(t.x, land_y - 0.15, lz), Vector3(2 * half_in, 0.3, landing + 0.02), "fort_stone")
	# the top: solid but for the hole above the last flight (east lane), with a rail round it
	_batch.box("tower_top", Vector3(t.x - half * 0.5 + 0.3, top - 0.15, t.z), Vector3(half + 0.6, 0.3, FortLayout.TOWER_SIZE), "fort_stone")
	_batch.box("tower_top", Vector3(east, top - 0.15, (n + zn) * 0.5), Vector3(half_in - 0.6, 0.3, zn - n), "fort_stone")
	_batch.box("tower_top", Vector3(east, top - 0.15, (zs + s) * 0.5), Vector3(half_in - 0.6, 0.3, s - zs), "fort_stone")
	_batch.box("tower_top", Vector3(t.x + half - wt * 0.5, top - 0.15, t.z), Vector3(wt, 0.3, FortLayout.TOWER_SIZE), "fort_stone")
	_batch.box("tower_top", Vector3(t.x + 0.7, top + 0.5, (zn + zs) * 0.5 + 0.4), Vector3(0.12, 1.0, run - 0.8), GreyboxBatch.HIDDEN + "iron")
	_batch.box("tower_top", Vector3(east, top + 0.5, zs), Vector3(half_in - 0.6, 1.0, 0.12), GreyboxBatch.HIDDEN + "iron")
	_look(self, "fort_rail_a", func(k: PartKit) -> void: FortParts.rail_run(k, run - 0.8),
		Vector3(t.x + 0.7, top, (zn + zs) * 0.5 + 0.4), PI * 0.5)   # D-1410
	_look(self, "fort_rail_b", func(k: PartKit) -> void: FortParts.rail_run(k, half_in - 0.6), Vector3(east, top, zs))
	# crenellations round the top
	for side in 4:
		for i in 5:
			var u := -half + 1.0 + i * 2.0
			var p := Vector3(t.x + u, top + 0.7, n + 0.25) if side == 0 else (Vector3(t.x + u, top + 0.7, s - 0.25) if side == 1
				else (Vector3(t.x - half + 0.25, top + 0.7, t.z + u) if side == 2 else Vector3(t.x + half - 0.25, top + 0.7, t.z + u)))
			var sz := Vector3(1.2, 1.4, 0.5) if side < 2 else Vector3(0.5, 1.4, 1.2)
			_batch.box("tower_top", p, sz, GreyboxBatch.HIDDEN + "fort_stone")
			_merlons.append(Transform3D(Basis(Vector3.UP, 0.0 if side < 2 else PI * 0.5) * Basis.from_scale(Vector3(1, 1.4 / 1.2, 1)),
				p - Vector3(0, 0.7, 0)))
	_batch.box("tower_top", Vector3(t.x, top + 3.2, t.z + 1.5), Vector3(0.4, 4.0, 0.4), GreyboxBatch.HIDDEN + "iron")   # the bell frame
	_batch.box("tower_top", Vector3(t.x, top + 5.1, t.z + 1.5), Vector3(2.6, 0.3, 0.4), GreyboxBatch.HIDDEN + "iron")
	_look(self, "fort_bell", func(k: PartKit) -> void:   # D-1410: the bell on a stone pedestal
		k.box("raw", FortParts.STONE, Vector3(0, 0.55, 0), Vector3(0.7, 1.1, 0.7))
		k.box("raw", FortParts.STONE.lightened(0.06), Vector3(0, 1.08, 0), Vector3(0.8, 0.06, 0.8))
		k.push(Transform3D(Basis(), Vector3(0, 1.1, 0)))
		FortParts.bell_frame(k)
		k.pop(), Vector3(t.x, top, t.z + 1.5))
	_clock(Vector3(t.x, 13.5, n - 0.06))


## The clock face: a lit disc under an iron dial (it reads 11:52: almost midnight).
func _clock(at: Vector3) -> void:
	if not _with_lights:
		return
	var face := CylinderMesh.new()
	face.top_radius = 1.6
	face.bottom_radius = 1.6
	face.height = 0.1
	NightKit.mesh(self, face, NightKit.glow_mat(Color("f2e2b0"), 0.9), at, Vector3(PI / 2, 0, 0))
	# D-1449: the same iron tower dial as the intro's, scaled to this 1.6 m face and turned to the north.
	var dial := Node3D.new()
	dial.name = "ClockDial"
	dial.position = at + Vector3(0, 0, -0.05)
	dial.rotation.y = PI
	dial.scale = Vector3.ONE * (1.6 / 3.0)
	add_child(dial)
	var k := PartKit.new()
	if not PartKit.cached("fort_clock"):
		ClockDial.build(k, 11.0 + 52.0 / 60.0, 52.0)
	k.commit(dial, "Look", 300.0, "fort_clock")
	var l := OmniLight3D.new()
	l.light_color = Color("ffd99a")
	l.light_energy = 0.8
	l.omni_range = 6.0
	l.position = at + Vector3(0, 0, -1.0)
	add_child(l)


func _torches() -> void:
	var spots := [Vector3(-8, WY + 1.4, -H + 0.6), Vector3(8, WY + 1.4, -H + 0.6), Vector3(H - 0.6, WY + 1.4, -8),
		Vector3(H - 0.6, WY + 1.4, 8), Vector3(-H + 0.6, WY + 1.4, 6), Vector3(-6.5, 2.6, 14.6), Vector3(6.5, 2.6, 14.6),
		Vector3(-4, 2.4, -H + T + 0.2), Vector3(4, 2.4, -H + T + 0.2)]
	var faces := [Vector3.FORWARD, Vector3.FORWARD, Vector3.RIGHT, Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.BACK,
		Vector3.FORWARD, Vector3.FORWARD]   # which way the wall each torch hangs on lies
	for i in spots.size():
		var p: Vector3 = spots[i]
		var gap := _wall_gap(p, faces[i])
		var yaw := atan2(-(faces[i] as Vector3).x, -(faces[i] as Vector3).z)
		_look(self, "fort_torch_%d" % roundi(gap * 100.0), func(k: PartKit) -> void: FortParts.wall_torch(k, gap), p, yaw)
		var flame := SphereMesh.new()
		flame.radius = 0.06   # D-1376: a tongue of flame over the torch head, not a ball
		flame.height = 0.26
		NightKit.mesh(self, flame, NightKit.glow_mat(Color("ff9a3d"), 3.0), p)
		var l := OmniLight3D.new()
		l.light_color = Color("ff9a4d")
		l.light_energy = 1.4
		l.omni_range = 9.0
		l.position = p + Vector3(0, 0.3, 0)
		l.set_meta("torch", true)
		add_child(l)


func _process(_dt: float) -> void:
	if not _with_lights:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var i := 0
	for c in get_children():   # torches flicker (gently: reduced motion keeps them steady)
		if c is OmniLight3D and c.has_meta("torch"):
			c.light_energy = 1.4 if Settings.reduced_motion() else 1.3 + 0.25 * sin(t * 9.0 + i * 1.7) * sin(t * 5.3 + i)
			i += 1


# ---------------------------------------------------------------- the rules' props

func _make_prop(id: String, p: Dictionary) -> void:
	var at: Vector3 = p.pos
	var node: Node3D
	match str(p.kind):
		"gate":
			var along_x := _side_of(at) in ["north", "south"]
			var c := Vector3(at.x, GATE_H * 0.5, at.z + (T * 0.5 if at.z < 0 else -T * 0.5)) if along_x \
				else Vector3(at.x - T * 0.5 if at.x > 0 else at.x + T * 0.5, GATE_H * 0.5, at.z)
			var size := Vector3(FortLayout.GATE_W, GATE_H, 0.5) if along_x else Vector3(0.5, GATE_H, FortLayout.GATE_W)
			node = palette.box(id, c, size, "timber")
			var plated: bool = p.get("plated", false)
			_hide_box(node)   # D-1376: planks, straps, hinges and (bought) iron plates
			_look(node, "fort_gate_plated" if plated else "fort_gate",
				func(k: PartKit) -> void: FortParts.gate(k, plated), Vector3.ZERO, 0.0 if along_x else PI / 2)
		"wall":
			var along_x := _side_of(at) in ["north", "south"]
			var c := Vector3(at.x, GATE_H * 0.5, at.z + (T * 0.5 if at.z < 0 else -T * 0.5)) if along_x \
				else Vector3(at.x - T * 0.5 if at.x > 0 else at.x + T * 0.5, GATE_H * 0.5, at.z)
			node = palette.box(id, c, Vector3(6.0, GATE_H, T) if along_x else Vector3(T, GATE_H, 6.0), "fort_stone")
		"barricade":
			node = palette.box(id, at + Vector3(0, 0.6, 0), Vector3(3.0, 1.2, 0.8), "sandbag")
			_hide_box(node)
			_look(node, "fort_sandbags", FortParts.sandbags)
		"ladder":
			node = Node3D.new()
			node.name = id
			add_child(node)
			var l := Ladder.new()
			l.height = WY
			node.add_child(l)
			var side := _side_of(_wall_point(at))
			var face := {"north": Vector3(at.x, 0, -H - 0.05), "south": Vector3(at.x, 0, H + 0.05),
				"east": Vector3(H + 0.05, 0, at.z), "west": Vector3(-H - 0.05, 0, at.z)}[side] as Vector3
			l.global_position = face
			l.rotation.y = {"north": PI, "south": 0.0, "east": PI / 2, "west": -PI / 2}[side]
		"field_post":
			node = palette.box(id, at + Vector3(0, 1.1, 0), Vector3(3.0, 2.2, 2.4), "awning")
			_hide_box(node)
			_look(node, "fort_tent", FortParts.field_tent)
			# (its lit first-aid sign is part of the tent's look, D-1470)
		"mounted_light":
			node = Node3D.new()
			node.name = id
			add_child(node)
			node.global_position = at + Vector3(0, 1.2, 0)
			_look(node, "fort_flood_tripod", FortParts.flood_tripod)   # D-1376: a tripod searchlight
			var head := _look(node, "fort_flood_head", FortParts.flood_head)
			head.look_at(Vector3(0, 0, -H - 25) if at.z < 0 else Vector3(H + 25, 0, at.z))
			if _with_lights:
				var sl := SpotLight3D.new()
				sl.light_color = Color("e8f0ff")
				sl.light_energy = 3.0
				sl.spot_range = 35.0
				sl.spot_angle = 22.0
				node.add_child(sl)
				sl.look_at_from_position(node.global_position, Vector3(0, 0, -H - 25) if at.z < 0 else Vector3(H + 25, 0, at.z))
	if node:
		prop_nodes[id] = node


## How far the wall behind a torch is (a ray from the flame along `dir`; 0.3 m when nothing is near).
func _wall_gap(p: Vector3, dir: Vector3) -> float:
	var hit := -1.0
	for c in get_children():
		if c is StaticBody3D:
			for s in c.get_children():
				if s is CollisionShape3D and (s as CollisionShape3D).shape is BoxShape3D:
					var cs := s as CollisionShape3D
					var xf := (c as StaticBody3D).transform * cs.transform
					var half := ((cs.shape as BoxShape3D).size) * 0.5
					var lp := xf.affine_inverse() * p
					var ld := xf.basis.inverse() * dir
					var t := _slab(lp, ld, half)
					if t >= 0.0 and t < 1.0 and (hit < 0.0 or t < hit):
						hit = t
	return hit if hit > 0.0 else 0.3


## Distance along `d` from `o` into an axis-aligned box of half size `h` (−1 when it misses).
static func _slab(o: Vector3, d: Vector3, h: Vector3) -> float:
	var t0 := -INF
	var t1 := INF
	for a in 3:
		if absf(d[a]) < 1e-6:
			if absf(o[a]) > h[a]:
				return -1.0
			continue
		var ta := (-h[a] - o[a]) / d[a]
		var tb := (h[a] - o[a]) / d[a]
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
	return t0 if t0 <= t1 and t1 >= 0.0 else -1.0


func _hide_box(body: Node) -> void:
	for c in body.get_children():
		if c is MeshInstance3D:
			c.visible = false


## A PartKit look under `parent` at `at`, turned `yaw`, built once per key (D-1376).
func _look(parent: Node3D, key: String, build: Callable, at := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", 90.0, key)
	return n


## The nearest point on the outer wall (for which face a ladder leans on).
static func _wall_point(p: Vector3) -> Vector3:
	if absf(absf(p.z) - H) < absf(absf(p.x) - H):
		return Vector3(p.x, 0, signf(p.z) * H)
	return Vector3(signf(p.x) * H, 0, p.z)


## Shows a prop as the rules have it: standing, or knocked down (rubble for gates and walls; gone for the rest).
func show_prop(id: String, p: Dictionary) -> void:
	var node: Node3D = prop_nodes.get(id)
	var up := float(p.hp) > 0.0
	if node == null:
		if up:
			_make_prop(id, p)
		return
	if up:
		return
	prop_nodes.erase(id)
	if str(p.kind) in ["gate", "wall"] and not _rubble.has(id):
		_rubble[id] = true
		var at: Vector3 = p.pos
		# A spill of stone (and the gate's splintered planks), low enough to climb over (D-1470: the Fort's own rubble).
		_look(self, "fort_breach_rubble", func(k: PartKit) -> void: FortParts.rubble(k, 1.3, 404), at, float(id.hash() % 628) / 100.0)
		if str(p.kind) == "gate":
			_look(self, "fort_gate_splinters", FortParts.splinters, at + Vector3(0, 0, 0.4), float(id.hash() % 314) / 100.0)
	node.queue_free()


func _bake() -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 46.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.sample_partition_type = NavigationMesh.SAMPLE_PARTITION_LAYERS   # stacked floors (the tower's flights)
	navigation_mesh = nm
	bake_navigation_mesh(false)
