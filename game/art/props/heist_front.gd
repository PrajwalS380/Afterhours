class_name HeistFront
extends RefCounted
## The outside of a heist target (D-1594): each kind of building gets its own street front, built as 10 m bays over the
## plain walls, with upper floors, a roof line, its name over the first door, and the city standing round the lot. The
## bank is cut sandstone behind iron grilles, the depot corrugated steel, the jeweller dark granite with lit show
## windows, the ship a riveted white hull with a bridge deck and a funnel, the museum pale stone with columns. Looks only:
## nobody can climb there, and the walls under it still collide. Colours are linear.

const BAY := 10.0
const BASE := 4.3                           ## top of the ground floor (walls and roof slab)
const UP := 3.5                             ## an upper storey
const IRON := Color(0.025, 0.026, 0.03)
const STEEL := Color(0.3, 0.31, 0.32)
const BRASS := Color(0.45, 0.3, 0.08)

## template → [upper storeys, stone or cladding colour, the name on the sign]
const KINDS := {
	"bank_vault": [2, Color(0.36, 0.27, 0.17), "HARBOUR MERCANTILE BANK"],
	"syndicate_warehouse": [0, Color(0.09, 0.14, 0.15), "GODOWN 9"],
	"jewellery_exchange": [1, Color(0.03, 0.032, 0.036), "KALAPUR JEWELLERY EXCHANGE"],
	"cargo_ship": [1, Color(0.42, 0.44, 0.43), "SALT MONSOON"],
	"museum": [1, Color(0.27, 0.25, 0.21), "OLD PORT MARITIME MUSEUM"],
}


static func kind(b: HeistBuilding) -> String:
	return b.layout.template if KINDS.has(b.layout.template) else "bank_vault"


static func dress(b: HeistBuilding) -> void:
	var id := kind(b)
	var info: Array = KINDS[id]
	var stories: int = info[0]
	var bays := {}                                               # "part/side" → transforms
	var roofs: Array[Rect2] = []
	for r in b.cells:
		var open := HeistRooms.is_open(b.layout.rooms[r])
		var rect: Rect2i = b.cells[r]
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				var cell := Vector2i(x, y)
				if not open:
					roofs.append(Rect2(Vector2(cell) * BAY, Vector2.ONE * BAY))
				for s in 4:
					var d: Vector2i = HeistBuilding.DIRS[s]
					var other: int = b._owner.get(cell + d, -1)
					var out := Vector3(d.x, 0, d.y)
					var xf := Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), b.cell_center(cell) + out * (BAY * 0.5 + 0.15))
					if other < 0:
						var ex: Array = b.exits.get(r, [])
						var door: bool = not ex.is_empty() and ex[0] == cell and ex[1] == d
						_put(bays, "door" if door else ("wall%d" % posmod(x + y * 3 + s, 2)), s, xf)
					if open:
						if other < 0:
							_put(bays, "cope", s, xf)
						continue
					if other < 0 or HeistRooms.is_open(b.layout.rooms[other]):   # the upper floors look out here
						for u in stories:
							_put(bays, "upper%d" % posmod(x + y + s + u, 2), s, xf.translated_local(Vector3(0, BASE + u * UP, 0)))
						_put(bays, "crown", s, xf.translated_local(Vector3(0, BASE + stories * UP, 0)))
	for key: String in bays:
		var part := key.get_slice("/", 0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _bay(id, part)
		var xfs: Array = bays[key]
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Front_" + key.replace("/", "_")
		mi.multimesh = mm
		b.add_child(mi)
	_roof(b, id, roofs, BASE + stories * UP)
	_sign(b, info[2], id)
	if b.palette.realistic:   # Low keeps its plain lot
		_lot(b, id)


static func _put(bays: Dictionary, part: String, side: int, xf: Transform3D) -> void:
	var key := "%s/%d" % [part, side]
	if not bays.has(key):
		bays[key] = []
	bays[key].append(xf)


static var _meshes := {}


static func _bay(id: String, part: String) -> ArrayMesh:
	var key := id + part
	if not _meshes.has(key):
		var k := PartKit.new(false)
		k.custom_mats["pane"] = NightKit.glow_mat(Color(0.95, 0.66, 0.34), 0.9)
		k.custom_mats["show"] = NightKit.glow_mat(Color(1.0, 0.82, 0.56), 1.6)
		k.custom_mats["dim"] = NightKit.glow_mat(Color(0.1, 0.13, 0.17), 0.35)
		var col: Color = KINDS[id][1]
		var v := 1 if part.ends_with("1") else 0
		var what := part.rstrip("01")
		match id:
			"bank_vault", "museum": _stone(k, what, v, col, id == "museum")
			"syndicate_warehouse": _depot(k, what, v, col)
			"jewellery_exchange": _jeweller(k, what, v, col)
			"cargo_ship": _ship(k, what, v, col)
		_meshes[key] = k.mesh()
	return _meshes[key]


## The spans of a ground-floor bay either side of its doorway (or the whole bay): [[x from, x to], …].
static func _spans(what: String) -> Array:
	var g := HeistBuilding.DOOR_W * 0.5 + 0.12
	return [[-BAY * 0.5, -g], [g, BAY * 0.5]] if what == "door" else [[-BAY * 0.5, BAY * 0.5]]


## A window: glass (lit or dark) in a frame with glazing bars, its middle at `at`, facing +z.
static func _window(k: PartKit, at: Vector3, w: float, h: float, lit: bool, frame: Color, bars := Vector2i(2, 3)) -> void:
	k.box("pane" if lit else "dim", Color.WHITE, at, Vector3(w, h, 0.02))
	for i in bars.x + 1:
		k.box("paint", frame, at + Vector3(-w * 0.5 + w * i / bars.x, 0, 0.025), Vector3(0.05, h, 0.04))
	for i in bars.y + 1:
		k.box("paint", frame, at + Vector3(0, -h * 0.5 + h * i / bars.y, 0.025), Vector3(w, 0.045, 0.04))
	if lit:                                                      # a curtain or a blind part-way down
		k.box("fabric", Color(0.3, 0.24, 0.16), at + Vector3(0, h * 0.36, 0.012), Vector3(w * 0.96, h * 0.26, 0.012))


# ---------------------------------------------------------------- bank and museum: cut stone

static func _stone(k: PartKit, what: String, v: int, stone: Color, museum: bool) -> void:
	var pale := stone * 1.18
	match what:
		"wall", "door":
			for sp in _spans(what):
				var l: float = sp[1] - sp[0]
				var mid: float = (sp[0] + sp[1]) * 0.5
				k.box("raw", stone * 0.86, Vector3(mid, BASE * 0.5, 0.03), Vector3(l, BASE, 0.06))
				k.box("raw", stone * 0.7, Vector3(mid, 0.3, 0.12), Vector3(l, 0.6, 0.24))       # plinth
				k.box("raw", stone * 0.8, Vector3(mid, 0.63, 0.13), Vector3(l, 0.07, 0.28))
				for row in 6:                                    # rusticated courses with staggered joints
					var y := 0.98 + row * 0.56
					var x: float = sp[0]
					var first := true
					while x < sp[1] - 0.02:
						var w := (0.55 if first and row % 2 == 1 else 1.1)
						first = false
						var to := minf(x + w, sp[1])
						var c := Vector3((x + to) * 0.5, y, 0.1)
						var in_window := what == "wall" and absf(absf(c.x) - 3.0) < 0.95 + (to - x) * 0.5 - 0.3 and y > 1.0 and y < 3.6
						if not in_window:
							k.box("raw", stone * (0.92 + 0.13 * fposmod(sin(x * 7.3 + row * 3.1) * 91.7, 1.0)), c, Vector3(to - x - 0.03, 0.53, 0.09))
						x = to
				k.box("raw", pale, Vector3(mid, 4.18, 0.16), Vector3(l, 0.24, 0.32))            # string course
				k.box("raw", pale * 0.8, Vector3(mid, 4.02, 0.12), Vector3(l, 0.08, 0.22))
			if what == "wall":
				for sx: float in [-3.0, 3.0]:
					var at := Vector3(sx, 2.25, 0.05)
					_window(k, at, 1.35, 2.3, (v == 0) == (sx < 0), Color(0.05, 0.07, 0.06))
					for s: float in [-1.0, 1.0]:
						k.box("raw", pale, at + Vector3(s * 0.78, 0, 0.1), Vector3(0.24, 2.5, 0.16))
					k.box("raw", pale, at + Vector3(0, 1.28, 0.11), Vector3(1.9, 0.26, 0.2))
					k.box("raw", pale * 1.05, at + Vector3(0, 1.36, 0.16), Vector3(0.26, 0.42, 0.22))   # keystone
					k.box("raw", pale, at + Vector3(0, -1.24, 0.17), Vector3(1.95, 0.14, 0.34))
					for i in 7:                                  # the iron grille
						var x := sx - 0.6 + i * 0.2
						k.cyl("paint", IRON, Vector3(x, 1.12, 0.2), Vector3(x, 3.36, 0.2), 0.012, -1.0, 7)
					for y: float in [1.35, 2.25, 3.15]:
						k.box("paint", IRON, Vector3(sx, y, 0.2), Vector3(1.3, 0.035, 0.012))
					for i in 6:
						k.torus("paint", IRON, Vector3(sx - 0.5 + i * 0.2, 2.42, 0.2), Vector3.BACK, 0.07, 0.007, 14, 5)
				if museum:
					_column(k, Vector3(0, 0, 0.42), pale, 4.05)
				else:
					k.box("raw", pale, Vector3(0, 2.3, 0.16), Vector3(0.9, 3.4, 0.14))   # a pilaster
					k.box("raw", pale * 1.05, Vector3(0, 3.88, 0.2), Vector3(1.1, 0.24, 0.24))
			else:
				for s: float in [-1.0, 1.0]:
					if museum:
						_column(k, Vector3(s * 1.9, 0, 0.62), pale, 4.05)
						_column(k, Vector3(s * 3.4, 0, 0.62), pale, 4.05)
					else:
						k.box("raw", pale, Vector3(s * 1.62, 1.7, 0.24), Vector3(0.5, 3.2, 0.3))
						k.box("raw", pale * 1.05, Vector3(s * 1.62, 3.3, 0.3), Vector3(0.64, 0.24, 0.42))
					k.push(Transform3D(Basis(), Vector3(s * 2.5, 2.3, 0.2)))   # a lantern on a bracket
					k.box("paint", IRON, Vector3(0, 0.3, 0.12), Vector3(0.03, 0.03, 0.3))
					k.box("show", Color.WHITE, Vector3(0, 0, 0.26), Vector3(0.15, 0.32, 0.15))
					for a: float in [-0.08, 0.08]:
						for c: float in [-0.08, 0.08]:
							k.box("paint", IRON, Vector3(a, 0, 0.26 + c), Vector3(0.018, 0.36, 0.018))
					k.lathe("paint", IRON, Vector3(0, 0.17, 0.26), Vector3.UP, PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.05, 0.1), Vector2(0.0, 0.18)]), 10)
					k.pop()
				k.box("raw", pale, Vector3(0, 3.7, 0.42), Vector3(4.6 if not museum else 7.8, 0.5, 0.75))
				k.box("raw", stone, Vector3(0, 3.28, 0.06), Vector3(2.7, 1.36, 0.1))
				if museum:                                       # the pediment over the door
					k.plate("raw", pale, Vector3(0, BASE, 0.1), Vector3.RIGHT, Vector3.UP, PackedVector2Array([Vector2(-4.2, 0), Vector2(4.2, 0), Vector2(0, 1.7)]), 0.7)
					k.torus("raw", pale * 0.7, Vector3(0, BASE + 0.62, 0.82), Vector3.BACK, 0.34, 0.05, 26, 7)
		"upper":
			k.box("raw", stone, Vector3(0, UP * 0.5, 0.03), Vector3(BAY, UP, 0.06))
			for i in 7:                                          # ashlar joints
				k.box("raw", stone * 0.6, Vector3(0, i * 0.5 + 0.2, 0.062), Vector3(BAY, 0.018, 0.006))
			for i in 3:
				var at := Vector3((i - 1) * 3.2, 1.65, 0.06)
				_window(k, at, 1.2, 1.9, (i + v * 2) % 3 == 0, Color(0.05, 0.07, 0.06), Vector2i(2, 2))
				for s: float in [-1.0, 1.0]:
					k.box("raw", pale, at + Vector3(s * 0.7, 0, 0.04), Vector3(0.2, 2.1, 0.12))
				k.box("raw", pale, at + Vector3(0, 1.1, 0.07), Vector3(1.75, 0.2, 0.18))
				k.box("raw", pale, at + Vector3(0, -1.03, 0.1), Vector3(1.7, 0.12, 0.24))
				if v == 1 and i == 1:                            # an air conditioner somebody added
					k.box("paint", Color(0.42, 0.42, 0.4), at + Vector3(0, -1.4, 0.3), Vector3(0.8, 0.5, 0.36))
					k.cyl("polymer", IRON, at + Vector3(-0.12, -1.4, 0.48), at + Vector3(-0.12, -1.4, 0.49), 0.19, -1.0, 20)
			k.cyl("metal", STEEL * 0.5, Vector3(4.6, 0, 0.14), Vector3(4.6, UP, 0.14), 0.055, -1.0, 10)
			k.box("raw", pale, Vector3(0, UP - 0.08, 0.1), Vector3(BAY, 0.16, 0.2))
		"crown":
			k.box("raw", pale, Vector3(0, 0.12, 0.2), Vector3(BAY, 0.24, 0.46))
			k.box("raw", pale * 1.05, Vector3(0, 0.3, 0.28), Vector3(BAY, 0.12, 0.62))
			for i in 20:                                         # dentils under it
				k.box("raw", pale, Vector3(-4.75 + i * 0.5, -0.05, 0.16), Vector3(0.22, 0.14, 0.24))
			k.box("raw", stone, Vector3(0, 1.2, 0.06), Vector3(BAY, 0.12, 0.28))
			k.box("raw", stone, Vector3(0, 0.45, 0.06), Vector3(BAY, 0.18, 0.24))
			for i in 25:                                         # a balustrade
				if i % 12 == 0:
					k.box("raw", stone, Vector3(-4.8 + i * 0.4, 0.8, 0.06), Vector3(0.4, 0.9, 0.3))
				else:
					k.lathe("raw", stone, Vector3(-4.8 + i * 0.4, 0.52, 0.06), Vector3.UP, PackedVector2Array([Vector2(0.07, 0), Vector2(0.04, 0.08), Vector2(0.085, 0.24), Vector2(0.035, 0.5), Vector2(0.07, 0.63)]), 8)
		"cope": k.box("raw", pale, Vector3(0, BASE + 0.08, -0.1), Vector3(BAY, 0.18, 0.6))


## A fluted column, `h` tall, its foot at `at`.
static func _column(k: PartKit, at: Vector3, stone: Color, h: float) -> void:
	k.box("raw", stone * 0.85, at + Vector3(0, 0.15, 0), Vector3(0.95, 0.3, 0.95))
	k.torus("raw", stone, at + Vector3(0, 0.38, 0), Vector3.UP, 0.33, 0.08, 26, 8)
	k.cyl("raw", stone, at + Vector3(0, 0.36, 0), at + Vector3(0, h - 0.5, 0), 0.33, 0.27, 26)
	for i in 14:
		var a := i * TAU / 14
		var d := Vector3(cos(a), 0, sin(a))
		k.cyl("raw", stone * 0.6, at + d * 0.322 + Vector3(0, 0.55, 0), at + d * 0.266 + Vector3(0, h - 0.65, 0), 0.02, 0.016, 5)
	k.torus("raw", stone, at + Vector3(0, h - 0.5, 0), Vector3.UP, 0.27, 0.05, 24, 7)
	k.lathe("raw", stone, at + Vector3(0, h - 0.46, 0), Vector3.UP, PackedVector2Array([Vector2(0.28, 0), Vector2(0.36, 0.14), Vector2(0.42, 0.2)]), 24)
	k.box("raw", stone, at + Vector3(0, h - 0.16, 0), Vector3(0.95, 0.2, 0.95))


# ---------------------------------------------------------------- the depot: corrugated steel

static func _depot(k: PartKit, what: String, v: int, col: Color) -> void:
	match what:
		"wall", "door":
			for sp in _spans(what):
				var l: float = sp[1] - sp[0]
				var mid: float = (sp[0] + sp[1]) * 0.5
				k.box("raw", Color(0.2, 0.2, 0.19), Vector3(mid, 0.5, 0.1), Vector3(l, 1.0, 0.2))   # block base
				k.box("raw", Color(0.13, 0.13, 0.125), Vector3(mid, 0.5, 0.202), Vector3(l, 0.012, 0.004))
				k.box("paint", col * 0.75, Vector3(mid, 2.6, 0.05), Vector3(l, 3.3, 0.06))
				var x: float = sp[0] + 0.1
				while x < sp[1]:
					k.box("paint", col * (0.95 + 0.12 * sin(x * 3.7)), Vector3(x, 2.6, 0.1), Vector3(0.11, 3.3, 0.06))
					x += 0.22
				k.box("metal", STEEL * 0.6, Vector3(mid, 1.02, 0.15), Vector3(l, 0.06, 0.12))
			if what == "wall":
				k.box("metal_dark", IRON, Vector3(0, 3.25, 0.12), Vector3(6.2, 1.0, 0.1))     # a strip of high windows
				for i in 6:
					_window(k, Vector3(-2.5 + i * 1.0, 3.25, 0.17), 0.9, 0.8, (i * 5 + v * 3) % 7 < 3, IRON, Vector2i(1, 2))
				if v == 0:                                       # a roller door, shut
					k.box("metal", STEEL * 0.55, Vector3(-3.4, 1.35, 0.18), Vector3(2.9, 2.7, 0.06))
					for i in 26:
						k.cyl("metal", STEEL * 0.62, Vector3(-4.8, 0.06 + i * 0.102, 0.21), Vector3(-2.0, 0.06 + i * 0.102, 0.21), 0.036, -1.0, 7)
					for s: float in [-1.5, 1.5]:
						k.box("paint", Color(0.42, 0.28, 0.02), Vector3(-3.4 + s, 1.4, 0.24), Vector3(0.14, 2.8, 0.12))
						k.cyl("paint", Color(0.42, 0.28, 0.02), Vector3(-3.4 + s * 1.1, 0, 0.75), Vector3(-3.4 + s * 1.1, 0.95, 0.75), 0.075, -1.0, 14)
						k.cyl("paint", IRON, Vector3(-3.4 + s * 1.1, 0.6, 0.75), Vector3(-3.4 + s * 1.1, 0.75, 0.75), 0.077, -1.0, 14)
				else:                                            # meters, a conduit, a downpipe
					k.box("paint", Color(0.3, 0.31, 0.3), Vector3(3.6, 1.5, 0.22), Vector3(0.7, 0.9, 0.22))
					k.cyl("metal", STEEL * 0.7, Vector3(3.6, 1.95, 0.2), Vector3(3.6, 4.2, 0.2), 0.025, -1.0, 8)
			else:
				k.box("paint", Color(0.42, 0.28, 0.02), Vector3(0, 2.62, 0.2), Vector3(2.9, 0.16, 0.16))
				k.box("metal", STEEL * 0.6, Vector3(0, 3.05, 0.75), Vector3(3.6, 0.06, 1.4), Basis(Vector3.RIGHT, 0.12))
				k.box("show", Color.WHITE, Vector3(0, 2.92, 0.7), Vector3(1.1, 0.04, 0.12))
			k.cyl("metal", STEEL * 0.5, Vector3(4.85, 0.1, 0.22), Vector3(4.85, 4.3, 0.22), 0.06, -1.0, 10)
		"crown":
			k.box("metal", STEEL * 0.5, Vector3(0, 0.05, 0.24), Vector3(BAY, 0.18, 0.26))         # gutter
			k.box("paint", col * 1.1, Vector3(0, 0.4, 0.05), Vector3(BAY, 0.6, 0.1))
			k.box("metal", STEEL * 0.6, Vector3(0, 0.72, 0.05), Vector3(BAY, 0.06, 0.2))
			for i in 2:                                          # roof ventilators behind the parapet
				k.cyl("metal", STEEL * 0.7, Vector3(-2.5 + i * 5.0, 0.3, -2.4), Vector3(-2.5 + i * 5.0, 1.3, -2.4), 0.3, -1.0, 16)
				k.blob("metal", STEEL * 0.8, Vector3(-2.5 + i * 5.0, 1.45, -2.4), Vector3(0.5, 0.32, 0.5), Basis(), 0.8, 18, 8)
		"cope":
			k.box("metal", STEEL * 0.6, Vector3(0, BASE - 0.25, -0.1), Vector3(BAY, 0.08, 0.5))
			for i in 5:                                          # razor wire on brackets
				k.cyl("metal", STEEL * 0.6, Vector3(-4.5 + i * 2.25, BASE - 0.25, 0.0), Vector3(-4.5 + i * 2.25, BASE + 0.35, 0.15), 0.018, -1.0, 6)
			for i in 26:
				k.torus("metal", STEEL * 0.9, Vector3(-4.8 + i * 0.385, BASE + 0.12, 0.08), Vector3(1, 0, 0.25).normalized(), 0.22, 0.006, 14, 4)


# ---------------------------------------------------------------- the jeweller: granite, brass and lit show windows

static func _jeweller(k: PartKit, what: String, v: int, col: Color) -> void:
	match what:
		"wall", "door":
			for sp in _spans(what):
				var l: float = sp[1] - sp[0]
				var mid: float = (sp[0] + sp[1]) * 0.5
				k.box("paint", col, Vector3(mid, BASE * 0.5, 0.04), Vector3(l, BASE, 0.08))
				var n := maxi(1, roundi(l / 1.25))
				for i in n:
					for row in 3:
						k.box("paint", col * (1.05 + 0.25 * fposmod(sin(i * 5.1 + row * 2.3 + v) * 43.0, 1.0)), Vector3(sp[0] + (i + 0.5) * l / n, 0.75 + row * 1.42, 0.09), Vector3(l / n - 0.015, 1.4, 0.03))
				k.box("metal", BRASS, Vector3(mid, 0.06, 0.12), Vector3(l, 0.12, 0.05))
				k.box("metal", BRASS, Vector3(mid, 4.24, 0.14), Vector3(l, 0.08, 0.14))
			if what == "wall":
				for sx: float in [-2.6, 2.6]:                    # a show window: a lit box with busts and trays in it
					k.box("show", Color.WHITE, Vector3(sx, 2.72, 0.115), Vector3(3.0, 0.06, 0.04))
					k.box("fabric", Color(0.09, 0.08, 0.12), Vector3(sx, 1.9, 0.11), Vector3(3.0, 1.7, 0.02))
					k.box("fabric", Color(0.2, 0.18, 0.15), Vector3(sx, 1.13, 0.19), Vector3(3.0, 0.1, 0.16))
					for i in 5:
						var at := Vector3(sx - 1.15 + i * 0.575, 1.36 + 0.14 * (i % 2), 0.17)
						k.box("fabric", Color(0.03, 0.035, 0.07), at - Vector3(0, 0.12, 0), Vector3(0.2, 0.2 + 0.2 * (i % 2), 0.09))
						k.blob("fabric", Color(0.36, 0.33, 0.28), at + Vector3(0, 0.12, 0), Vector3(0.1, 0.12, 0.05), Basis(), 0.7, 12, 7)
						for j in 9:
							var a := PI * (0.12 + 0.76 * j / 8.0)
							k.blob("metal", Color(0.8, 0.48, 0.1), at + Vector3(cos(a) * 0.075, 0.17 - sin(a) * 0.1, 0.052), Vector3.ONE * 0.011, Basis(), 1.0, 6, 4)
					k.box("glass", Color(0.4, 0.5, 0.5, 0.1), Vector3(sx, 1.92, 0.27), Vector3(3.0, 1.66, 0.012))
					for s: float in [-1.52, 1.52]:
						k.box("metal", BRASS, Vector3(sx + s, 1.92, 0.2), Vector3(0.05, 1.78, 0.2))
					for y: float in [1.05, 2.8]:
						k.box("metal", BRASS, Vector3(sx, y, 0.2), Vector3(3.1, 0.05, 0.2))
			else:
				for s: float in [-1.0, 1.0]:
					k.box("metal", BRASS, Vector3(s * 1.42, 1.45, 0.16), Vector3(0.12, 2.9, 0.18))
					k.box("show", Color.WHITE, Vector3(s * 2.0, 2.0, 0.13), Vector3(0.1, 1.5, 0.04))
				k.box("metal", BRASS, Vector3(0, 2.86, 0.4), Vector3(3.4, 0.12, 0.8))
				k.box("show", Color.WHITE, Vector3(0, 2.79, 0.45), Vector3(2.6, 0.02, 0.3))
				k.box("paint", col, Vector3(0, 3.55, 0.06), Vector3(2.7, 1.3, 0.08))
		"upper":
			k.box("paint", col * 1.2, Vector3(0, UP * 0.5, 0.03), Vector3(BAY, UP, 0.06))
			for i in 8:                                          # tall windows between brass fins
				var x := -4.375 + i * 1.25
				k.box("pane" if (i * 3 + v * 4) % 5 < 2 else "dim", Color.WHITE, Vector3(x, 1.75, 0.07), Vector3(0.98, 2.8, 0.02))
				k.box("metal", STEEL * 0.4, Vector3(x, 1.2, 0.09), Vector3(0.98, 0.04, 0.03))
				k.box("metal", BRASS, Vector3(x + 0.625, UP * 0.5, 0.2), Vector3(0.05, UP, 0.34))
		"crown":
			k.box("metal", BRASS, Vector3(0, 0.08, 0.22), Vector3(BAY, 0.12, 0.5))
			k.box("paint", col, Vector3(0, 0.55, 0.06), Vector3(BAY, 0.9, 0.14))
			k.box("metal", BRASS, Vector3(0, 1.02, 0.08), Vector3(BAY, 0.05, 0.2))
		"cope": k.box("metal", BRASS, Vector3(0, BASE + 0.05, -0.1), Vector3(BAY, 0.1, 0.6))


# ---------------------------------------------------------------- the ship: a white hull, portholes, rails

static func _ship(k: PartKit, what: String, v: int, col: Color) -> void:
	match what:
		"wall", "door":
			for sp in _spans(what):
				var l: float = sp[1] - sp[0]
				var mid: float = (sp[0] + sp[1]) * 0.5
				k.box("paint", Color(0.02, 0.05, 0.075), Vector3(mid, 0.75, 0.05), Vector3(l, 1.5, 0.1))    # the dark lower hull
				k.box("paint", col, Vector3(mid, 2.9, 0.045), Vector3(l, 2.85, 0.09))
				k.box("rubber", IRON, Vector3(mid, 1.52, 0.14), Vector3(l, 0.14, 0.14))                      # rubbing strake
				var n := maxi(1, roundi(l / 2.5))
				for i in n + 1:                                  # plate seams with their rivets
					var x: float = clampf(sp[0] + i * l / n, sp[0] + 0.02, sp[1] - 0.02)
					k.box("paint", col * 0.8, Vector3(x, 2.9, 0.095), Vector3(0.05, 2.8, 0.012))
					for j in 14:
						k.blob("paint", col * 0.9, Vector3(x + 0.05, 1.7 + j * 0.19, 0.098), Vector3(0.012, 0.012, 0.008), Basis(), 1.0, 6, 4)
				k.box("paint", col * 0.8, Vector3(mid, 2.95, 0.095), Vector3(l, 0.05, 0.012))
				k.box("paint", col * 0.9, Vector3(mid, 4.25, 0.1), Vector3(l, 0.12, 0.2))
			if what == "wall":
				for i in 4:
					var at := Vector3(-3.6 + i * 2.4, 2.45, 0.1)
					k.cyl("pane" if (i + v) % 3 == 0 else "dim", Color.WHITE, at, at + Vector3(0, 0, 0.01), 0.24, -1.0, 22)
					k.torus("metal", BRASS, at + Vector3(0, 0, 0.02), Vector3.BACK, 0.27, 0.035, 24, 7)
					for b in 6:
						var a := b * TAU / 6
						k.bolt(at + Vector3(cos(a) * 0.27, sin(a) * 0.27, 0.05), Vector3.BACK, 0.014)
					k.box("paint", col * 0.75, at + Vector3(0, -0.75, -0.003), Vector3(0.05, 0.8, 0.004))   # water marks
				if v == 0:
					k.torus("paint", Color(0.5, 0.13, 0.012), Vector3(0.0, 3.55, 0.17), Vector3.BACK, 0.3, 0.07, 26, 9)   # a lifebuoy
			else:
				for s: float in [-1.0, 1.0]:                     # the gangway's rails
					for y: float in [0.55, 1.05]:
						k.cyl("paint", Color(0.5, 0.5, 0.48), Vector3(s * 1.35, y, 0.1), Vector3(s * 1.35, y, 2.2), 0.022, -1.0, 8)
					for i in 3:
						k.cyl("paint", Color(0.5, 0.5, 0.48), Vector3(s * 1.35, 0, 0.3 + i * 0.9), Vector3(s * 1.35, 1.05, 0.3 + i * 0.9), 0.022, -1.0, 8)
				k.box("metal", STEEL * 0.6, Vector3(0, 0.03, 1.2), Vector3(2.7, 0.06, 2.2))
				k.box("show", Color.WHITE, Vector3(0, 2.75, 0.2), Vector3(0.7, 0.08, 0.14))
				k.box("paint", col, Vector3(0, 3.4, 0.05), Vector3(2.7, 1.7, 0.09))
		"upper":
			k.box("paint", col, Vector3(0, UP * 0.5, -0.75), Vector3(BAY, UP, 0.1))                      # the house stands back from the rail
			k.box("paint", col * 0.55, Vector3(0, 0.02, -0.35), Vector3(BAY, 0.05, 0.9))
			for i in 5:
				var at := Vector3(-4.0 + i * 2.0, 1.95, -0.68)
				k.box("pane" if (i * 2 + v) % 5 < 2 else "dim", Color.WHITE, at, Vector3(1.4, 0.95, 0.03))
				for s: float in [-0.74, 0.74]:
					k.box("paint", IRON, at + Vector3(s, 0, 0.01), Vector3(0.07, 1.05, 0.05))
				for s: float in [-0.5, 0.5]:
					k.box("paint", IRON, at + Vector3(0, s, 0.01), Vector3(1.5, 0.07, 0.05))
			_rail(k, 0.0)
		"crown":
			k.box("paint", col * 0.95, Vector3(0, 0.05, -0.4), Vector3(BAY, 0.12, 1.1))
			_rail(k, 0.1)
		"cope": _rail(k, BASE)


static func _rail(k: PartKit, y: float) -> void:
	var white := Color(0.5, 0.5, 0.48)
	for i in 6:
		k.cyl("paint", white, Vector3(-5.0 + i * 2.0, y, 0.02), Vector3(-5.0 + i * 2.0, y + 1.05, 0.02), 0.024, -1.0, 8)
	for h: float in [0.35, 0.7, 1.05]:
		k.cyl("paint", white, Vector3(-5.0, y + h, 0.02), Vector3(5.0, y + h, 0.02), 0.018, -1.0, 7)


# ---------------------------------------------------------------- roof, sign and the lot

static func _roof(b: HeistBuilding, id: String, roofs: Array[Rect2], y: float) -> void:
	var k := PartKit.new(false)
	for r in roofs:
		var c := r.get_center()
		k.box("raw", Color(0.07, 0.07, 0.072), Vector3(c.x, y + 0.02, c.y), Vector3(r.size.x, 0.1, r.size.y))
	if roofs.is_empty():
		return
	var top := roofs[roofs.size() / 2].get_center()
	k.push(Transform3D(Basis(), Vector3(top.x, y, top.y)))
	if id == "cargo_ship":                                       # the funnel with its band, a mast with a radar and lights
		k.custom_mats["show"] = NightKit.glow_mat(Color(1.0, 0.82, 0.56), 1.6)
		k.lathe("paint", Color(0.03, 0.09, 0.13), Vector3(0, 0, 0), Vector3(0.08, 1, 0).normalized(), PackedVector2Array([Vector2(1.5, 0), Vector2(1.35, 3.6), Vector2(1.4, 3.65), Vector2(1.4, 4.0), Vector2(1.2, 4.0), Vector2(1.1, 3.0)]), 30)
		k.cyl("paint", Color(0.55, 0.36, 0.05), Vector3(0.16, 2.0, 0), Vector3(0.23, 2.9, 0), 1.44, 1.42, 30)
		k.cyl("paint", Color(0.5, 0.5, 0.48), Vector3(-6, 0, 0), Vector3(-6, 8.0, 0), 0.14, 0.07, 12)
		k.box("paint", Color(0.5, 0.5, 0.48), Vector3(-6, 5.6, 0), Vector3(0.1, 0.1, 3.4))
		k.box("paint", Color(0.5, 0.5, 0.48), Vector3(-6, 6.6, 0), Vector3(0.24, 0.16, 2.0), Basis(Vector3.UP, 0.5))
		for s: float in [-1.6, 1.6]:
			k.blob("show", Color.WHITE, Vector3(-6, 5.75, s), Vector3.ONE * 0.09, Basis(), 1.0, 10, 7)
		for s: float in [-1.0, 1.0]:
			k.cyl("metal", STEEL * 0.6, Vector3(-6, 7.4, 0), Vector3(-6 + 5.4, 0.1, s * 3.0), 0.012, -1.0, 5)
	else:                                                        # a water tank on legs, a stair head, a dish
		k.cyl("polymer", Color(0.02, 0.022, 0.024), Vector3(-2, 0.9, 1), Vector3(-2, 2.4, 1), 0.75, 0.72, 24)
		k.lathe("polymer", Color(0.02, 0.022, 0.024), Vector3(-2, 2.4, 1), Vector3.UP, PackedVector2Array([Vector2(0.72, 0), Vector2(0.4, 0.22), Vector2(0.2, 0.26), Vector2(0.0, 0.32)]), 24)
		for sx: float in [-0.55, 0.55]:
			for sz: float in [-0.55, 0.55]:
				k.box("metal", STEEL * 0.5, Vector3(-2 + sx, 0.45, 1 + sz), Vector3(0.08, 0.9, 0.08))
		k.box("raw", Color(0.24, 0.22, 0.19), Vector3(2.4, 1.2, -1), Vector3(2.4, 2.4, 2.8))
		k.lathe("paint", Color(0.42, 0.42, 0.4), Vector3(0.2, 1.2, 3), Vector3(0.4, 0.7, 0.6).normalized(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.3, 0.05), Vector2(0.6, 0.2)]), 22)
	k.pop()
	var mi := MeshInstance3D.new()
	mi.name = "RoofTop"
	mi.mesh = k.mesh()
	b.add_child(mi)


## The building's name over its first street door.
static func _sign(b: HeistBuilding, text: String, id: String) -> void:
	if b.layout.entries.is_empty() or not b.exits.has(b.layout.entries[0]):
		return
	var u: Array = b.exits[b.layout.entries[0]]
	var out := Vector3(u[1].x, 0, u[1].y)
	var l := Label3D.new()
	l.name = "NameSign"
	l.text = text
	l.font_size = 96
	l.outline_size = 0
	l.pixel_size = 0.0036 if text.length() < 14 else minf(0.0036, 6.6 / (text.length() * 62.0))
	l.modulate = {"bank_vault": Color(0.62, 0.44, 0.16), "museum": Color(0.12, 0.11, 0.1), "jewellery_exchange": Color(1.0, 0.82, 0.5)}.get(id, Color(0.86, 0.86, 0.8))
	var deep: float = {"bank_vault": 0.98, "museum": 0.98, "syndicate_warehouse": 0.3, "jewellery_exchange": 0.28}.get(id, 0.27)
	l.transform = Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), b.entry_door(b.layout.entries[0]) + out * deep + Vector3(0, 3.7, 0))
	b.add_child(l)


## The lot: drier ground in tiles, painted bays with parked cars' spaces, four flood masts, and the city over the wall.
static func _lot(b: HeistBuilding, _id: String) -> void:
	var r := b.bounds()
	var c := Vector3((r.position.x + r.size.x * 0.5) * BAY, 0, (r.position.y + r.size.y * 0.5) * BAY)
	var half := Vector2(r.size.x * BAY + 60.0, r.size.y * BAY + 60.0) * 0.5
	var root := Node3D.new()
	root.name = "Lot"
	root.position = c
	b.add_child(root)
	var ground := YardView.concrete()
	for n in b.get_children():
		if n is RoadLights:
			(n as RoadLights).roads.append(ground)
	var nx := roundi(half.x / 8.0)
	var nz := roundi(half.y / 8.0)
	var pm := PlaneMesh.new()
	pm.size = Vector2(half.x * 2.0 / nx, half.y * 2.0 / nz)
	for i in nx:
		for j in nz:
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.material_override = ground
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3((i - (nx - 1) * 0.5) * pm.size.x, 0.0, (j - (nz - 1) * 0.5) * pm.size.y)
			root.add_child(mi)
	PortView.masts(root, half.x - 1.2, half.y - 1.2, 12.0)
	YardView.town_round(root, half)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1594
	for side: float in [-1.0, 1.0]:                              # parking bays along two walls
		var n := int((half.x * 2.0 - 20.0) / 2.7)
		for i in n + 1:
			var x := (i - n * 0.5) * 2.7
			DockMarkings._stroke(st, rng, Vector3(x, DockMarkings.Y, side * (half.y - 1.0)), Vector3(x, DockMarkings.Y, side * (half.y - 6.0)), 0.1, DockMarkings.WHITE)
	var paint := MeshInstance3D.new()
	paint.name = "BayPaint"
	paint.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/ground_paint.gdshader")
	paint.material_override = m
	root.add_child(paint)
