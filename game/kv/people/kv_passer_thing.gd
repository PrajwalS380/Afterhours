class_name KvPasserThing
extends RefCounted
## What strangers carry that nobody else owns (K-26): an open umbrella, a rain sheet folded into a hood, and the cloth ring
## below a load on the head. Colours are in the corners, like everything of KvThings, so one material draws them.

const CLOTH := 2.0
const METAL := 4.0
const WOOD := 1.0


static func make(what: String) -> Node3D:
	var t: Dictionary = KvPasserLook.THINGS[what]
	if t.has("thing"):
		return KvThings.make(t.thing)
	if t.has("machine"):
		return KvMachine.make(t.machine, "middle")
	var n := MeshInstance3D.new()
	n.mesh = shape(what)
	n.material_override = KvThings.material()
	n.set_instance_shader_parameter("wet", 0.9)
	n.set_instance_shader_parameter("dust", 0.0)
	return n


static func shape(what: String, fine := true) -> ArrayMesh:
	var t: Dictionary = KvPasserLook.THINGS[what]
	match str(t.cut):
		"umbrella":
			return _umbrella(t.dye, t.wide, fine)
		"sheet":
			return _sheet(t.dye, fine)
	return _ring(t.dye, fine)


## The far shape of two things that have too many thin parts.
static func plain(what: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if what == "lunch_tin":
		for k in 3:
			_tube(st, Vector3(0, 0.185 - k * 0.062, 0), Vector3(0, 0.127 - k * 0.062, 0), 0.056, 9, Color(0.20, 0.21, 0.22) * (1.0 - 0.15 * k), METAL)
			_tube(st, Vector3(0, 0.186 - k * 0.062, 0), Vector3(0, 0.185 - k * 0.062, 0), 0.054, 9, Color(0.24, 0.25, 0.26), METAL)
		for x in [-1.0, 1.0]:
			_tube(st, Vector3(x * 0.025, 0.225, 0), Vector3(x * 0.058, 0.0, 0), 0.004, 3, Color(0.16, 0.17, 0.18), METAL)
		return _done(st)
	if what == "crate_head":
		var wood := Color(0.17, 0.115, 0.07)
		var half := Vector3(0.28, 0, 0.18)
		for turn in 4:
			var b := Basis(Vector3.UP, turn * PI / 2)
			var w := half.x if turn % 2 == 0 else half.z
			var d := half.z if turn % 2 == 0 else half.x
			for k in 4:                                              # three slats, and the dark between them
				var y0 := [0.0, 0.058, 0.116, 0.0][k] as float
				var y1 := [0.050, 0.108, 0.166, 0.16][k] as float
				var z := d if k < 3 else d - 0.012
				_skin(st, [[b * Vector3(-w, y1, z), b * Vector3(w, y1, z)], [b * Vector3(-w, y0, z), b * Vector3(w, y0, z)]], func(_p: Vector3, _j: int, _i: int) -> Color: return (wood * (1.0 + 0.25 * sin(k * 3.0 + turn))).linear_to_srgb() if k < 3 else Color(0.03, 0.03, 0.03), WOOD, false)
		var rows := []
		for j in 5:
			var row := []
			for i in 8:
				row.append(Vector3(-0.265 + 0.53 * i / 7.0, 0.125 + 0.022 * sin(i * 2.4 + j * 1.9), -0.165 + 0.33 * j / 4.0))
			rows.append(row)
		_skin(st, rows, func(_p: Vector3, j: int, i: int) -> Color: return Color(0.50, 0.56, 0.60) * (0.55 + 0.45 * float((i * 3 + j * 5) % 4) / 3.0), METAL, false)
		_skin(st, [[Vector3(-0.28, 0, 0.18), Vector3(0.28, 0, 0.18)], [Vector3(-0.28, 0, -0.18), Vector3(0.28, 0, -0.18)]], func(_p: Vector3, _j: int, _i: int) -> Color: return Color(0.2, 0.17, 0.13), WOOD, false)
		return _done(st)
	_tube(st, Vector3(0, 0.87, 0), Vector3(0, 0.70, 0), 0.010, 5, Color(0.13, 0.055, 0.02), WOOD)
	_tube(st, Vector3(0.05, 0.875, 0), Vector3(-0.012, 0.875, 0), 0.010, 5, Color(0.13, 0.055, 0.02), WOOD)
	_tube(st, Vector3(0, 0.72, 0), Vector3(0, 0.45, 0), 0.030, 6, Color(0.012, 0.012, 0.014), CLOTH)
	_tube(st, Vector3(0, 0.45, 0), Vector3(0, 0.08, 0), 0.022, 6, Color(0.012, 0.012, 0.014), CLOTH)
	_tube(st, Vector3(0, 0.09, 0), Vector3(0, 0.0, 0), 0.005, 3, Color(0.05, 0.05, 0.05), METAL)
	return _done(st)


## A skin over rows of points. `rows[j][i]`, seen from outside with i to the right and j downwards.
static func _skin(st: SurfaceTool, rows: Array, dye: Callable, kind: float, round_ := true) -> void:
	var n: int = rows[0].size()
	for j in rows.size() - 1:
		for i in (n if round_ else n - 1):
			var k := (i + 1) % n
			for q: Array in [[j, i], [j, k], [j + 1, k], [j, i], [j + 1, k], [j + 1, i]]:
				var p: Vector3 = rows[q[0]][q[1]]
				st.set_color(dye.call(p, q[0], q[1]))
				st.set_uv(Vector2(float(q[1]) / n, float(q[0]) / rows.size()))
				st.set_uv2(Vector2(kind, 0.0))
				st.add_vertex(p)


static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, r: float, sides: int, dye: Color, kind: float) -> void:
	var y := (a - b).normalized()
	var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var rows := []
	for p in [a, b]:
		var row := []
		for i in sides:
			var w := TAU * i / sides
			row.append(p + (x * cos(w) - x.cross(y) * sin(w)) * r)
		rows.append(row)
	_skin(st, rows, func(_p: Vector3, _j: int, _i: int) -> Color: return dye.linear_to_srgb(), kind)


static func _done(st: SurfaceTool, smooth := true) -> ArrayMesh:
	if smooth:
		st.index()
	st.generate_normals()
	st.generate_tangents()
	var m := st.commit()
	m.surface_set_name(0, "solid")
	return m


## 0 = the hand on the grip. Eight ribs, the cloth hangs between them, the edge is a little darker with water.
static func _umbrella(dye: Color, wide: float, fine: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var top := 0.93
	var deep := wide * 0.42
	var per := 4 if fine else 2
	var turns := 8 * per
	var steps := 7 if fine else 3
	for under in 2:
		var rows := []
		for j in steps + 1:
			var row := []
			var s := maxf(float(j) / steps, 0.02)
			for i in turns:
				var a := TAU * i / turns
				var rib := absf(fposmod(float(i) / per, 1.0) - 0.5) * 2.0          # 1 on a rib, 0 between two
				var sag := (1.0 - rib) * s
				var r := wide * s * (1.0 - 0.055 * sag)
				var y := top - deep * pow(s, 1.9) + 0.030 * sag * (1.0 if s < 0.95 else 0.7) - under * 0.004
				row.append(Vector3(cos(a) * r, y, (-sin(a) if under == 0 else sin(a)) * r))
			rows.append(row)
		var dark := 1.0 if under == 0 else 0.45
		_skin(st, rows, func(_p: Vector3, j: int, i: int) -> Color:
			var c := dye * (1.0 if i % per else 0.72) * lerpf(1.12, 0.80, float(j) / steps) * dark
			return Color(c.r, c.g, c.b).linear_to_srgb(), CLOTH)
	st.set_smooth_group(-1)
	_tube(st, Vector3(0, top + 0.055, 0), Vector3(0, -0.02, 0), 0.0055 if fine else 0.008, 6 if fine else 3, Color(0.035, 0.035, 0.038), METAL)
	_tube(st, Vector3(0, 0.06, 0), Vector3(0, -0.10, 0), 0.013, 7 if fine else 4, Color(0.10, 0.045, 0.02), WOOD)
	if fine:
		for k in 8:
			var a := TAU * k / 8
			var out := Vector3(cos(a), 0, -sin(a))
			_tube(st, Vector3(0, top - 0.26, 0), out * wide * 0.52 + Vector3(0, top - deep * 0.31, 0), 0.0022, 4, Color(0.2, 0.2, 0.21), METAL)
	return _done(st)


## 0 = the crown of the head. A sack or a plastic sheet with one corner pushed into the other: a hood in front, a cape behind.
static func _sheet(dye: Color, fine: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var turns := 26 if fine else 12
	## height below the crown → half width, back, front (m); the front is open below the chin
	var cut := [[0.005, 0.010, -0.045, -0.02], [-0.035, 0.088, -0.120, 0.095], [-0.13, 0.136, -0.160, 0.115], [-0.225, 0.175, -0.185, 0.090], [-0.285, 0.285, -0.215, 0.080],
		[-0.40, 0.330, -0.235, 0.080], [-0.60, 0.345, -0.245, 0.040], [-0.80, 0.345, -0.262, -0.02], [-0.98, 0.330, -0.275, -0.08]]
	if not fine:
		cut = [cut[0], cut[1], cut[2], cut[4], cut[5], cut[6], cut[8]]
	var open := 0.62                                             # rad to each side of the front that is open
	for under in 2:
		var rows := []
		for q: Array in cut:
			var row := []
			for i in turns + 1:
				var gap := open * smoothstep(0.02, -0.08, q[0])
				var a := lerpf(gap, TAU - gap, float(i) / turns)
				if under == 1:
					a = TAU - a
				var fold := 1.0 + 0.045 * sin(a * 7.0 + q[0] * 5.0) * smoothstep(-0.3, -0.9, q[0])
				var mid := (float(q[2]) + float(q[3])) * 0.5
				var deep := (float(q[3]) - float(q[2])) * 0.5
				row.append(Vector3(sin(a) * q[1] * fold, float(q[0]) + 0.05 * smoothstep(-0.7, -0.98, q[0]) * cos(a * 3.0), mid + cos(a) * deep * fold) * (1.0 if under == 0 else 0.985))
			rows.append(row)
		var dark := 1.0 if under == 0 else 0.5
		_skin(st, rows, func(p: Vector3, _j: int, i: int) -> Color:
			var c := dye * (0.86 + 0.14 * sin(i * 2.1 + p.y * 9.0)) * lerpf(0.72, 1.05, smoothstep(-1.0, -0.1, p.y)) * dark
			return Color(c.r, c.g, c.b).linear_to_srgb(), CLOTH, false)
	return _done(st)


## Cloth rolled to a ring, so that a load doesn't press.
static func _ring(dye: Color, fine: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var turns := 18 if fine else 8
	var rows := []
	for j in 5:
		var w := [0.55, 0.15, -0.35, -0.85, -1.2][j] as float
		var row := []
		for i in turns:
			var a := TAU * i / turns
			var r := 0.068 + 0.030 * cos(w * PI * 0.5)
			row.append(Vector3(cos(a) * r, 0.022 + 0.026 * sin(w * PI * 0.5), -sin(a) * r * 1.1))
		rows.append(row)
	_skin(st, rows, func(_p: Vector3, j: int, i: int) -> Color:
		var c := dye * (0.75 + 0.25 * float((i + j) % 2))
		return Color(c.r, c.g, c.b).linear_to_srgb(), CLOTH)
	return _done(st)
