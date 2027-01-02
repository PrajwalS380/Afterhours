class_name KvCoverThings
extends Node3D
## How the things of KvCoverPlan look (O-4). The ones near the eye are drawn finely, the others simply, each by itself (K-64),
## so what a house hides isn't drawn. Their shadows are one draw for each kind. Bodies and bullets meet the plan's blocks, never these.
##   var t := KvCoverThings.new(); t.setup(lane.quarter); add_child(t); t.look_from(eye)

const KINDS := ["boat", "boat over", "nets", "cart", "trough", "crates"]
const NEAR := [10.0, 13.0, 17.0]         ## m
const SHADES := 32.0                     ## m: up to there they throw shadows, those of the simple shape
const FAR := [70.0, 110.0, 150.0]        ## m: weak, middle, strong phone
const STEP := 2.0                        ## m the eye moves until they are sorted again
## One thing each: old paint of boats, else a little lighter or darker
const PAINTS := [Color(1.0, 1.0, 1.0), Color(0.45, 0.85, 1.15), Color(1.25, 0.62, 0.45), Color(0.72, 1.05, 0.70), Color(1.15, 1.05, 0.62)]

var shade := {}                          ## kind → MultiMeshInstance3D: what the moon and lamps see of them
var drawn: Array[MultiMeshInstance3D] = []      ## one for each thing
var _all := {}                           ## kind → [[Transform3D, Color, its drawn] …]
var land: KvLandCoverLook                ## the same for the open land of the big island (K-66)
var _seen := Vector3.INF

static var _shapes := {}


static func covers(b: KvLanePlan.Block) -> bool:
	return b.group == "cover"


func setup(quarter: bool) -> void:
	name = "CoverThings"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for k: String in KINDS:
		_all[k] = []
	var n := 0
	for p: Dictionary in KvCoverPlan.places(quarter):
		n += 1
		var r := absi(hash(Vector2i(roundi(p.at.x * 4.0), roundi(p.at.z * 4.0))))
		var kind: String = "boat over" if p.kind == "boat" and r % 5 < 2 else p.kind
		var turn: float = p.turn + (PI if r % 2 else 0.0) + (float(r / 7 % 100) / 100.0 - 0.5) * 0.09          # nobody puts things down quite straight
		var c := Color.WHITE.darkened(float(r / 11 % 10) * 0.02)
		if p.kind == "boat":
			c = PAINTS[r / 3 % PAINTS.size()]
		_all[kind].append([Transform3D(Basis(Vector3.UP, turn), p.at), c])
	if quarter and KvGroundPlan.wanted:
		land = KvLandCoverLook.new()
		add_child(land)
	if DisplayServer.get_name() == "headless" and not has_meta("draw"):
		return
	for k: String in KINDS:
		if _all[k].is_empty():
			continue
		for p: Array in _all[k]:
			var one := _made(k, 1, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			_fill(one, [p])
			p.append(one)
			drawn.append(one)
		shade[k] = _made(k, _all[k].size(), GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)


func _made(kind: String, many: int, casts: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = shape(kind, false)
	mm.instance_count = many
	mm.visible_instance_count = 0
	var x := MultiMeshInstance3D.new()
	x.multimesh = mm
	x.material_override = KvThings.material()
	x.cast_shadow = casts
	x.set_instance_shader_parameter("outside", 0.5)
	x.set_instance_shader_parameter("dust", 0.2)
	add_child(x)
	return x


func rain(wet: float) -> void:
	if land:
		land.rain(wet)
	for x in drawn:
		x.set_instance_shader_parameter("wet", wet)


func look_from(eye: Vector3) -> void:
	if land:
		land.look_from(eye)
	if shade.is_empty() or eye.distance_to(_seen) < STEP:
		return
	_seen = eye
	var t := clampi(Graphics.tier, 0, 2)
	for k: String in shade:
		var dark: Array = []
		for p: Array in _all[k]:
			var m := eye.distance_to((p[0] as Transform3D).origin)
			var x: MultiMeshInstance3D = p[2]
			x.visible = m < FAR[t]
			var what := shape(k, m < NEAR[t])
			if x.multimesh.mesh != what:
				x.multimesh.mesh = what
			if m < SHADES:
				dark.append(p)
		_fill(shade[k], dark)


func _fill(x: MultiMeshInstance3D, list: Array) -> void:
	x.visible = not list.is_empty()
	x.multimesh.visible_instance_count = list.size()
	if list.is_empty():
		return
	var box := AABB(list[0][0].origin, Vector3.ZERO)
	for i in list.size():
		x.multimesh.set_instance_transform(i, list[i][0])
		x.multimesh.set_instance_color(i, list[i][1])
		box = box.expand(list[i][0].origin)
	x.multimesh.custom_aabb = box.grow(3.0) if x in shade.values() else (list[0][0] as Transform3D) * x.multimesh.mesh.get_aabb().grow(0.1)


## A kind's shape, made once.
static func shape(kind: String, fine: bool) -> ArrayMesh:
	var key := "%s %s" % [kind, fine]
	if not _shapes.has(key):
		var b := KvBuild.new()
		match kind:
			"boat": _boat(b, fine, false)
			"boat over": _boat(b, fine, true)
			"nets": _nets(b, fine)
			"cart": _cart(b, fine)
			"trough": _trough(b, fine)
			"crates": _crates(b, fine)
		_shapes[key] = b.mesh()
	return _shapes[key]


## A curved sheet: rows of points, smooth both ways. `out`: +1 or −1, the side it is seen from. `colour`: of a row.
static func sheet(b: KvBuild, rows: Array, out: float, colour: Callable, net := false) -> void:
	var normals := []
	for i in rows.size():
		var line := []
		for j in rows[i].size():
			var u: Vector3 = rows[mini(i + 1, rows.size() - 1)][j] - rows[maxi(i - 1, 0)][j]
			var v: Vector3 = rows[i][mini(j + 1, rows[i].size() - 1)] - rows[i][maxi(j - 1, 0)]
			line.append(u.cross(v).normalized() * out)
		normals.append(line)
	for i in rows.size() - 1:
		for j in rows[i].size() - 1:
			var order := [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]] if out < 0.0 else [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]
			for o: Array in order:
				var p: Vector3 = rows[i + o[0]][j + o[1]]
				b.corner(p, normals[i + o[0]][j + o[1]], colour.call(i), Vector2(p.x + p.y + p.z * 0.6, p.x - p.y - p.z * 0.6) * 0.8 if net else Vector2(p.x, p.y + p.z * 0.6))
			b.count += 2


## Half of a rib of the hull, from the keel (0) to the edge (1). `u` −1 … 1 along the boat.
static func _rib(u: float, v: float) -> Vector3:
	var wide := 0.66 * pow(maxf(1.0 - pow(absf(u), 2.8), 0.0), 0.62)
	var keel := 0.30 * pow(absf(u), 5.0)
	var edge := 0.66 + 0.24 * u * u
	var a := v * PI / 2.0
	return Vector3(u * 2.12, keel + (edge - keel) * pow(1.0 - cos(a), 0.86), wide * pow(sin(a), 0.72))


## An open fishing boat of lapped planks, 4.3 m. On trestles with its nets in it, or turned over to be tarred.
static func _boat(b: KvBuild, fine: bool, over: bool) -> void:
	var where := Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 1.30, 0)) if over else Transform3D(Basis.IDENTITY, Vector3(0, 0.38, 0))
	var long := 18 if fine else 6
	var planks := 7 if fine else 3
	var wood := Color(0.24, 0.19, 0.14, 0.72)
	var paint := Color(0.34, 0.33, 0.29, 0.62)
	b.uv2 = Vector2(KvBuild.WOOD, 1)
	for s: float in [-1.0, 1.0]:
		for k in planks:
			var v0 := float(k) / planks
			var v1 := float(k + 1) / planks
			var rows := [[], []]
			var lap := [[], []]
			for i in long + 1:
				var u := -1.0 + 2.0 * i / long
				var p := _rib(u, v0) * Vector3(1, 1, s)
				var q := _rib(u, v1) * Vector3(1, 1, s)
				var thick := Vector3(0, -0.008, 0.016 * s) * (1.0 - u * u * 0.8)
				rows[0].append(where * (p + thick))
				rows[1].append(where * q)
				lap[0].append(where * p)
				lap[1].append(where * (p + thick))
			var tar := v1 < 0.6
			var c := Color(0.075, 0.07, 0.065, 0.42) if tar else paint if k < planks - 1 else Color(0.40, 0.36, 0.27, 0.6)
			c = c.darkened(0.12 * (k % 2))
			sheet(b, rows, -s, func(_i: int) -> Color: return c)
			if fine:
				sheet(b, lap, -s, func(_i: int) -> Color: return c.darkened(0.6))
				if not over:
					sheet(b, rows, s, func(_i: int) -> Color: return wood.darkened(0.25 + 0.1 * (k % 2)))
		if not fine and not over:
			b.quad([where * Vector3(-1.6, 0.42, 0), where * Vector3(1.6, 0.42, 0), where * Vector3(1.6, 0.42, 0.5 * s), where * Vector3(-1.6, 0.42, 0.5 * s)], Vector3.UP, wood.darkened(0.5))
		var edge := []
		for i in long + 1:
			edge.append(where * ((_rib(-1.0 + 2.0 * i / long, 1.0) + Vector3(0, 0.012, 0.008)) * Vector3(1, 1, s)))
		b.rod(edge, 0.026, wood, 5 if fine else 3)
	# keel and stems
	var keel := []
	for i in long + 1:
		keel.append(where * (_rib(-1.0 + 2.0 * i / long, 0.0) + Vector3(0, -0.02, 0)))
	b.rod(keel, 0.035, wood.darkened(0.5), 4)
	for e: float in [-1.0, 1.0]:
		b.rod([where * Vector3(2.10 * e, 0.24, 0), where * Vector3(2.15 * e, 0.98 if not over else 0.92, 0)], 0.045, wood, 4)
	# trestles: two crossed beams under each half
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for x: float in [-1.05, 1.05]:
		var top := 0.40 if over else 0.44
		b.box(KvBuild.at(Vector3(x, top - 0.06, 0)), Vector3(0.11, 0.11, 1.42), wood.darkened(0.2))
		for z: float in [-0.52, 0.52]:
			for lean: float in [-0.16, 0.16]:
				b.rod([Vector3(x + lean * 0.3, top - 0.1, z), Vector3(x + lean, -0.12, z * 1.12)], 0.035, wood.darkened(0.3), 4)
	if over:                                                    # a tar pot and its brush
		if fine:
			b.uv2 = Vector2(KvBuild.METAL, 0)
			b.turned(KvBuild.at(Vector3(0.2, 0, 0.86)), [[0.0, 0.2], [0.10, 0.2], [0.13, 0.24], [0.14, 0.22], [0.15, 0.06], [0.10, 0.0]], Color(0.06, 0.06, 0.06, 0.5), 10)
			b.uv2 = Vector2(KvBuild.WOOD, 0)
			b.rod([Vector3(0.2, 0.12, 0.86), Vector3(0.36, 0.62, 0.74)], 0.012, wood, 5)
		return
	for x: float in [-0.95, 0.1, 1.1]:                           # benches to row from
		var half := _rib(x / 2.12, 0.86).z
		b.box(where * KvBuild.at(Vector3(x, 0.50, 0)), Vector3(0.20, 0.03, half * 2.0), wood.lightened(0.06))
	if fine:
		for k in 9:                                             # ribs
			var u := -0.8 + 0.2 * k
			var line := []
			for j in 13:
				var v := absf(j - 6.0) / 6.0
				line.append(where * (_rib(u, v) * Vector3(1, 1, 0.965 * signf(j - 6.0)) + Vector3(0, 0.012, 0)))
			b.rod(line, 0.014, wood.darkened(0.15), 4)
		for s: float in [-1.0, 1.0]:                            # oars
			b.rod([where * Vector3(-1.5, 0.60, 0.16 * s), where * Vector3(1.25, 0.56, 0.24 * s)], 0.021, wood.lightened(0.15), 6)
			b.box(where * Transform3D(Basis(Vector3.UP, -0.03 * s), Vector3(1.5, 0.555, 0.25 * s)), Vector3(0.52, 0.018, 0.12), wood.lightened(0.12))
	_heap(b, where * Vector3(-0.42, 0.2, 0), Vector3(0.48, 0.42, 0.42), fine, 3)
	b.thing("rope_coil", where * KvBuild.at(Vector3(0.62, 0.16, 0.06)), 400 if fine else 40)


## Nets that somebody threw down.
static func _heap(b: KvBuild, at: Vector3, size: Vector3, fine: bool, seed_: int) -> void:
	b.uv2 = Vector2(KvBuild.CLOTH, 2)
	var rings := 7 if fine else 3
	var sides := 18 if fine else 7
	var rows := []
	for i in rings + 1:
		var line := []
		var h := cos(PI / 2.0 * i / rings)
		var r := sin(PI / 2.0 * i / rings)
		for j in sides + 1:
			var a := TAU * float(j % sides) / sides
			var fold := 1.0 + 0.13 * sin(a * 5.0 + i * 1.7 + seed_) + 0.09 * sin(a * 9.0 - i * 2.3)
			line.append(at + Vector3(cos(a) * r * size.x * fold, h * size.y * (1.0 + 0.10 * sin(a * 3.0 + seed_)), sin(a) * r * size.z * fold))
		rows.append(line)
	sheet(b, rows, -1.0, func(i: int) -> Color: return Color(0.10, 0.17, 0.16, 0.5).lightened(0.05 * (i % 2)), true)
	if fine:
		b.uv2 = Vector2(KvBuild.WOOD, 1)
		for k in 9:
			var a := k * 2.4 + seed_
			var r := 0.35 + 0.05 * (k % 4)
			b.turned(Transform3D(Basis(Vector3(sin(a), 0, cos(a)), 1.2), at + Vector3(cos(a) * r * size.x, sqrt(1.0 - r * r) * size.y + 0.02, sin(a) * r * size.z)), [[0.0, 0.03], [0.036, 0.02], [0.036, -0.02], [0.0, -0.03]], Color(0.38, 0.31, 0.22, 0.85), 7)


## Wet nets over a frame of poles: two hangs of them, so nobody looks through.
static func _nets(b: KvBuild, fine: bool) -> void:
	var pole := Color(0.36, 0.29, 0.17, 0.6)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for x: float in [-1.52, 0.03, 1.54]:
		for z: float in [-1.0, 1.0]:
			b.rod([Vector3(x + 0.05 * z, 1.82 + 0.03 * z, -0.07 * z), Vector3(x, -0.15, 0.24 * z)], 0.032, pole.darkened(0.1 * (1.0 + z)), 7 if fine else 4)
	b.rod([Vector3(-1.72, 1.70, 0.0), Vector3(0.0, 1.655, 0.01), Vector3(1.74, 1.71, 0.0)], 0.036, pole, 7 if fine else 4)
	var n := 40 if fine else 9
	var rows_ := 9 if fine else 3
	for s: float in [-1.0, 1.0]:
		b.uv2 = Vector2(KvBuild.CLOTH, 2)
		var rows := []
		for i in rows_ + 1:
			var d := float(i) / rows_
			var line := []
			for j in n + 1:
				var x := -1.50 + 3.0 * j / n
				var hem := 0.24 + 0.17 * sin(x * 2.3 + s * 1.4) + 0.08 * sin(x * 5.1 + s)
				var fold := (0.012 + 0.034 * d) * (sin(x * 17.0 + s * 1.3 + d * 1.1) + 0.6 * sin(x * 29.0 + s * 2.0 - d * 0.8)) if fine else 0.0
				line.append(Vector3(x * (1.0 - 0.03 * d), lerpf(1.735, hem, d), s * (0.07 + 0.29 * pow(d, 0.8)) + (fold if fine else 0.05 * d * sin(j * 2.5 + s))))
			rows.append(line)
		var c := Color(0.27, 0.45, 0.42, 0.5) if s > 0.0 else Color(0.50, 0.38, 0.22, 0.55)
		sheet(b, rows, s, func(i: int) -> Color: return c.darkened(0.12 + 0.22 * float(i) / rows_), true)
		sheet(b, rows, -s, func(_i: int) -> Color: return c.darkened(0.45), true)
		if fine:
			b.uv2 = Vector2(KvBuild.WOOD, 1)
			for k in 11:                                        # corks along the hem
				var j := 2 + k * 3 + (k % 2)
				var p: Vector3 = rows[-1][j]
				b.turned(Transform3D(Basis(Vector3.BACK, PI / 2.0 + 0.3 * sin(k * 2.0)), p + Vector3(0, -0.01, 0.01 * s)), [[0.0, 0.05], [0.032, 0.036], [0.036, 0.0], [0.032, -0.036], [0.0, -0.05]], Color(0.40, 0.33, 0.24, 0.85), 8)
			b.uv2 = Vector2(KvBuild.CLOTH, 0)
			b.rod(rows[-1], 0.009, Color(0.42, 0.36, 0.24, 0.9), 4)
	if fine:
		for x: float in [-1.52, 0.03, 1.54]:                     # lashings
			b.uv2 = Vector2(KvBuild.CLOTH, 0)
			for k in 3:
				b.turned(Transform3D(Basis(Vector3.RIGHT, 0.4 * (k - 1)), Vector3(x, 1.69 + 0.012 * k, 0)), [[0.062, 0.012], [0.066, 0.0], [0.062, -0.012]], Color(0.40, 0.33, 0.20, 0.9), 8)


## A tea cart: a painted box on two spoked wheels, its stove cold, kettle and glasses left standing.
static func _cart(b: KvBuild, fine: bool) -> void:
	var paint := Color(0.11, 0.25, 0.24, 0.5)
	var red := Color(0.34, 0.12, 0.08, 0.6)
	var wood := Color(0.27, 0.20, 0.13, 0.72)
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	b.box(KvBuild.at(Vector3(0, 0.60, 0)), Vector3(1.50, 0.60, 0.66), paint)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	b.box(KvBuild.at(Vector3(0, 0.925, 0)), Vector3(1.66, 0.05, 0.82), wood)
	b.box(KvBuild.at(Vector3(0, 0.24, 0)), Vector3(1.56, 0.12, 0.56), wood.darkened(0.3))
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.74, 0.74]:
			b.box(KvBuild.at(Vector3(x, 0.44, 0.31 * s)), Vector3(0.07, 0.92, 0.07), wood)
		b.rod([Vector3(0.70, 0.86, 0.33 * s), Vector3(1.0, 0.83, 0.33 * s)], 0.022, wood, 6)      # the handles
		# wheels
		var w := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.28, 0.375, 0.395 * s))
		var sides := 26 if fine else 10
		b.uv2 = Vector2(KvBuild.WOOD, 1)
		b.turned(w, [[0.32, 0.025], [0.365, 0.025], [0.365, -0.025], [0.32, -0.025], [0.32, 0.025]], red, sides)
		b.uv2 = Vector2(KvBuild.METAL, 0)
		b.turned(w, [[0.365, 0.029], [0.376, 0.029], [0.376, -0.029], [0.365, -0.029]], Color(0.17, 0.16, 0.15, 0.55), sides)
		b.turned(w, [[0.0, 0.055], [0.045, 0.05], [0.055, 0.0], [0.045, -0.05], [0.0, -0.055]], Color(0.16, 0.15, 0.14, 0.5), 9 if fine else 5)
		b.uv2 = Vector2(KvBuild.WOOD, 1)
		for k in 12 if fine else 6:
			var a := TAU * k / (12 if fine else 6)
			b.rod([w.origin + Vector3(cos(a), sin(a), 0) * 0.04, w.origin + Vector3(cos(a), sin(a), 0) * 0.33], 0.014 if fine else 0.02, red, 5 if fine else 3)
		if fine:                                                # framed panels, a painted band
			b.uv2 = Vector2(KvBuild.PAINT, 0)
			for x: float in [-0.365, 0.365]:
				for y: float in [0.375, 0.835]:
					b.box(KvBuild.at(Vector3(x, y, 0.338 * s)), Vector3(0.64, 0.05, 0.022), red)
				for q: float in [-0.31, 0.31]:
					b.box(KvBuild.at(Vector3(x + q, 0.605, 0.338 * s)), Vector3(0.05, 0.42, 0.022), red)
				for r: float in [0.0, PI / 2.0]:                    # a lozenge
					b.box(Transform3D(Basis(Vector3.BACK, PI / 4.0 + r), Vector3(x, 0.605, 0.333 * s)), Vector3(0.20, 0.20, 0.012), Color(0.43, 0.36, 0.21, 0.6))
	b.uv2 = Vector2(KvBuild.CLOTH, 1)                                  # the awning, rolled up and tied on top
	b.turned(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.02, 1.02, -0.29)), [[0.0, 0.74], [0.055, 0.735], [0.07, 0.5], [0.062, 0.1], [0.072, -0.3], [0.06, -0.72], [0.0, -0.73]], Color(0.42, 0.36, 0.26, 0.9), 10 if fine else 5)
	b.uv2 = Vector2(KvBuild.METAL, 1)                                  # the stove, let into the top
	b.turned(KvBuild.at(Vector3(-0.42, 0.95, 0.1)), [[0.0, 0.03], [0.12, 0.03], [0.14, 0.09], [0.17, 0.09], [0.18, 0.0]], Color(0.13, 0.12, 0.11, 0.6), 14 if fine else 7)
	b.thing("kettle", KvBuild.at(Vector3(-0.42, 1.035, 0.1)), 1200 if fine else 60)
	if fine:
		b.thing("cup_stand", Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.08, 0.95, 0.12)), 900)
		b.thing("sugar_tin", KvBuild.at(Vector3(0.36, 0.95, 0.18)), 400)
		b.thing("biscuit_jar", KvBuild.at(Vector3(0.58, 0.95, 0.08)), 500)
		b.thing("bucket", KvBuild.at(Vector3(0.52, 0.0, 0.02)), 400)


## A trough out of one stone, worn round, half full of rain, with an iron ring to tie beasts to.
static func _trough(b: KvBuild, fine: bool) -> void:
	b.uv2 = Vector2(0, 0)
	var n := 44 if fine else 14
	var line := func(half: Vector2, y: float, soft: float, rough: float) -> Array:
		var out := []
		for j in n + 1:
			var a := TAU * float(j % n) / n
			var c := Vector2(cos(a), sin(a))
			var p := Vector2(signf(c.x) * pow(absf(c.x), soft), signf(c.y) * pow(absf(c.y), soft)) * half
			var bump := rough * (sin(a * 7.0 + y * 9.0) + sin(a * 13.0 - y * 21.0) * 0.7)
			out.append(Vector3(p.x, y + bump * 0.7, p.y) + Vector3(c.x, 0, c.y) * bump)
		return out
	var stone := Color(0.33, 0.32, 0.29, 0.85)
	var outside := [line.call(Vector2(1.10, 0.425), -0.15, 0.22, 0.004), line.call(Vector2(1.10, 0.425), 0.10, 0.22, 0.007), line.call(Vector2(1.06, 0.395), 0.13, 0.22, 0.005), line.call(Vector2(1.05, 0.39), 0.45, 0.22, 0.007),
		line.call(Vector2(1.06, 0.395), 0.78, 0.22, 0.006), line.call(Vector2(1.10, 0.425), 0.82, 0.22, 0.005), line.call(Vector2(1.09, 0.42), 0.92, 0.24, 0.006), line.call(Vector2(1.05, 0.385), 0.95, 0.26, 0.005), line.call(Vector2(0.96, 0.30), 0.94, 0.28, 0.005), line.call(Vector2(0.92, 0.265), 0.88, 0.3, 0.004), line.call(Vector2(0.90, 0.25), 0.66, 0.3, 0.003)]
	sheet(b, outside, 1.0, func(i: int) -> Color: return [stone.darkened(0.45), stone.darkened(0.2), stone.darkened(0.25), stone.darkened(0.12), stone.darkened(0.2), stone, stone.lightened(0.08), stone.lightened(0.05), stone.darkened(0.2), Color(0.13, 0.16, 0.10, 0.6), Color(0.1, 0.12, 0.08, 0.6)][i])
	b.uv2 = Vector2(8, 0)                                              # water: smooth and dark
	b.quad([Vector3(-0.92, 0.80, -0.27), Vector3(0.92, 0.80, -0.27), Vector3(0.92, 0.80, 0.27), Vector3(-0.92, 0.80, 0.27)], Vector3.UP, Color(0.02, 0.035, 0.035, 0.05))
	if not fine:
		return
	b.uv2 = Vector2(KvBuild.METAL, 1)
	for s: float in [-1.0, 1.0]:                                        # rings
		var ring := []
		for k in 15:
			ring.append(Vector3(0.45 * s + 0.07 * sin(TAU * k / 14.0), 0.50 + 0.07 * cos(TAU * k / 14.0), (0.415 + 0.012 * sin(k)) * s))
		b.rod(ring, 0.009, Color(0.20, 0.12, 0.08, 0.7), 6)
		b.box(KvBuild.at(Vector3(0.45 * s, 0.575, 0.40 * s)), Vector3(0.05, 0.06, 0.05), Color(0.17, 0.11, 0.08, 0.7))
	b.uv2 = Vector2(KvBuild.CLOTH, 0)                                    # a rag over the edge
	var rag := []
	for i in 7:
		var row := []
		for j in 8:
			var d := i / 6.0
			row.append(Vector3(-0.62 + 0.045 * j + 0.01 * sin(i * 2.0), 0.975 - maxf(0.0, d - 0.3) * 0.46 + 0.006 * sin(j * 1.9), 0.33 + minf(d, 0.3) * 0.34 + 0.012 * sin(j * 1.7 + i * 0.4)))
		rag.append(row)
	for o: float in [-1.0, 1.0]:
		sheet(b, rag, o, func(_i: int) -> Color: return Color(0.36, 0.22, 0.17, 0.95))
	b.thing("bucket", KvBuild.at(Vector3(-0.92, 0.0, 0.58)), 500)


## Fish crates, stacked by somebody in a hurry: one row too short, one crate askew, a wet sack over a corner.
static func _crates(b: KvBuild, fine: bool) -> void:
	const S := Vector3(0.62, 0.262, 0.405)
	for y in 5:
		for x in 3:
			for z in 3:
				if x == 1 and z == 1 and y < 4 or y == 4 and (x == 2 and z > 0 or x == 0 and z == 0):
					continue
				var r := absi(hash(Vector3i(x, y, z)))
				var turn := (r % 100 / 100.0 - 0.5) * 0.07 + (0.32 if y == 4 and x == 1 and z == 2 else 0.0)
				var at := Transform3D(Basis(Vector3.UP, turn), Vector3((x - 1) * 0.632 + (r / 7 % 10 - 5) * 0.002, y * 0.268, (z - 1) * 0.416 + (r / 5 % 10 - 5) * 0.002))
				var c := [Color(0.34, 0.27, 0.18, 0.78), Color(0.27, 0.22, 0.16, 0.8), Color(0.20, 0.28, 0.28, 0.7), Color(0.38, 0.31, 0.21, 0.8)][r / 3 % 4] as Color
				b.uv2 = Vector2(KvBuild.WOOD, 0)
				if not fine:
					b.box(at * KvBuild.at(Vector3(0, S.y / 2.0, 0)), S * Vector3(1, 0.96, 1), c.darkened(0.18))
					continue
				for k in 3:
					for s: float in [-1.0, 1.0]:
						if z == 1 + int(s) or y == 4:
							b.box(at * KvBuild.at(Vector3(0, 0.046 + k * 0.088, (S.z / 2.0 - 0.006) * s)), Vector3(S.x, 0.074, 0.012), c.lightened(0.05 * ((k + r) % 3)))
						if x == 1 + int(s) or y == 4:
							b.box(at * KvBuild.at(Vector3((S.x / 2.0 - 0.006) * s, 0.046 + k * 0.088, 0)), Vector3(0.012, 0.074, S.z - 0.024), c.darkened(0.06 * ((k + r) % 3)))
				b.box(at * KvBuild.at(Vector3(0, 0.02, 0)), Vector3(S.x - 0.03, 0.012, S.z - 0.03), c.darkened(0.55))
				for p: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					b.box(at * KvBuild.at(Vector3((S.x / 2.0 - 0.03) * p.x, S.y / 2.0, (S.z / 2.0 - 0.03) * p.y)), Vector3(0.035, S.y, 0.035), c.darkened(0.3))
				if x != 1:                                             # a rope to carry it by
					var e := float(x - 1) * (S.x / 2.0 + 0.004)
					b.uv2 = Vector2(KvBuild.CLOTH, 0)
					b.rod([at * Vector3(e, 0.20, -0.07), at * Vector3(e + 0.02 * (x - 1), 0.14, -0.045), at * Vector3(e + 0.025 * (x - 1), 0.125, 0.0), at * Vector3(e + 0.02 * (x - 1), 0.14, 0.045), at * Vector3(e, 0.20, 0.07)], 0.009, Color(0.42, 0.36, 0.25, 0.9), 5)
	_heap(b, Vector3(-0.5, 1.33, 0.42) if fine else Vector3(-0.5, 1.30, 0.42), Vector3(0.30, 0.10, 0.20), fine, 1)
