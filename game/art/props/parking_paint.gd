class_name ParkingPaint
extends RefCounted
## The Harbour's car park, painted (realism pass, D-1291): each parked car stands in its bay, outlined in worn white
## road paint with a tick at every corner, a dark oil stain where its engine sits, a faded bay number block at its
## head, arrows down the lane between the rows, and a blue "P" sign on a steel post at the entrance.
## Looks only (flat paint a few millimetres proud of the ground, a thin post nobody needs to walk round): merged into
## one mesh in the shared part material plus the sign's own small mesh. Screens only.

const BAY_LONG := 6.0          ## a parallel bay: along the car
const BAY_WIDE := 2.6
const LINE := 0.1
const Y := 0.006
const PAINT := Color(0.8, 0.8, 0.76)
const OIL := Color(0.035, 0.033, 0.03)
const FAR_M := 120.0


## `cars`: the parked cars' feet; `yaw`: their heading in radians (all the same in a lot); `lane`: a point on the
## lane's middle line; `entrance`: where the sign stands. Returns the nodes added.
static func add(root: Node3D, cars: Array, yaw: float, lane: Vector3, entrance: Vector3) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6161
	var along := Basis(Vector3.UP, yaw) * Vector3.FORWARD          # the cars' noses
	var side := along.cross(Vector3.UP)
	for p: Vector3 in cars:
		var hl := BAY_LONG * 0.5
		var hw := BAY_WIDE * 0.5
		# The outline, each side drawn in a few strokes so the paint wears in patches.
		for s: float in [-1.0, 1.0]:
			_worn_line(st, rng, p + side * s * hw - along * hl, p + side * s * hw + along * hl, side)
			_worn_line(st, rng, p + along * s * hl - side * hw, p + along * s * hl + side * hw, along)
		for sa: float in [-1.0, 1.0]:                                # corner ticks out into the lane
			for sb: float in [-1.0, 1.0]:
				var c := p + along * sa * hl + side * sb * hw
				_quad(st, c, c + side * sb * 0.35, along, LINE, PAINT * rng.randf_range(0.8, 1.0))
		# The oil stain under the engine: a blotch of a few overlapping rough discs, darkest in the middle.
		var eng := p + along * 1.2
		for k in 4:
			var o := eng + side * rng.randf_range(-0.25, 0.25) + along * rng.randf_range(-0.3, 0.3)
			_blot(st, o, rng.randf_range(0.18, 0.4), OIL.lerp(Color(0.12, 0.11, 0.1), k * 0.2), rng, Y - 0.002 + k * 0.0003)
		# A faded number block at the bay's head (a painted panel, no digits drawn).
		var head := p + along * (hl - 0.45)
		_quad(st, head - side * 0.35, head + side * 0.35, along, 0.4, PAINT.darkened(0.35), Y + 0.0004)
	# Arrows down the lane: one way, in at the sign's end.
	for k in 3:
		var at := lane + along * (-8.0 + k * 8.0)
		_arrow(st, at, along, side)
	st.index()
	var mi := MeshInstance3D.new()
	mi.name = "ParkingPaint"
	mi.mesh = st.commit()
	mi.material_override = PartKit.shared("solid")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = FAR_M
	root.add_child(mi)
	var sign := Node3D.new()
	sign.name = "ParkingSign"
	sign.position = entrance
	sign.rotation.y = yaw
	root.add_child(sign)
	var k := PartKit.new(true)
	_sign(k)
	k.commit(sign, "Sign", 90.0, "parking_sign")
	return [mi, sign]


static func _vert(st: SurfaceTool, p: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_uv(Vector2(0.0, 0.2))           # no clear coat, a little grain
	st.set_uv2(Vector2(0.0, 0.7))          # metallic, roughness: dry road paint
	st.set_normal(Vector3.UP)
	st.add_vertex(p)


## One triangle facing up (the same winding rule as StreetSurface._quad).
static func _tri_up(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var order := [a, c, b] if (b - a).cross(c - a).y > 0.0 else [a, b, c]
	for p: Vector3 in order:
		_vert(st, p, col)


## A strip from a to b, `w` wide (across `dir_w`'s perpendicular in the ground plane).
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, _unused: Vector3, w: float, col: Color, y := Y) -> void:
	var d := (b - a)
	d.y = 0.0
	var n := Vector3(-d.z, 0, d.x).normalized() * w * 0.5
	var pts := [a - n, b - n, b + n, a + n]
	for i in pts.size():
		pts[i] = Vector3(pts[i].x, y, pts[i].z)
	_tri_up(st, pts[0], pts[1], pts[2], col)
	_tri_up(st, pts[0], pts[2], pts[3], col)


static func _worn_line(st: SurfaceTool, rng: RandomNumberGenerator, a: Vector3, b: Vector3, dir: Vector3) -> void:
	var n := 5
	for i in n:
		if rng.randf() < 0.12:
			continue                               # worn right through
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		_quad(st, a.lerp(b, t0), a.lerp(b, t1), dir, LINE * rng.randf_range(0.85, 1.0), PAINT * rng.randf_range(0.7, 1.0))


static func _blot(st: SurfaceTool, c: Vector3, r: float, col: Color, rng: RandomNumberGenerator, y: float) -> void:
	var n := 9
	var rim := []
	for i in n:
		var a := TAU * i / n
		rim.append(Vector3(c.x + cos(a) * r * rng.randf_range(0.7, 1.2), y, c.z + sin(a) * r * rng.randf_range(0.7, 1.2)))
	var mid := Vector3(c.x, y, c.z)
	for i in n:
		_tri_up(st, mid, rim[i], rim[(i + 1) % n], col)


## A painted lane arrow pointing along `dir`: a shaft and a head.
static func _arrow(st: SurfaceTool, at: Vector3, dir: Vector3, side: Vector3) -> void:
	_quad(st, at - dir * 1.4, at + dir * 0.4, dir, 0.25, PAINT * 0.9)
	var tip := at + dir * 1.4
	var l := at + dir * 0.4 - side * 0.5
	var r := at + dir * 0.4 + side * 0.5
	_tri_up(st, Vector3(tip.x, Y, tip.z), Vector3(l.x, Y, l.z), Vector3(r.x, Y, r.z), PAINT * 0.9)


## The sign: a steel post set in a concrete collar, a blue enamel board with a white border and a white P made of
## bars, a bracket and two bolts.
static func _sign(k: PartKit) -> void:
	var steel := Color(0.55, 0.56, 0.57)
	k.cyl("cast", Color(0.45, 0.44, 0.42), Vector3(0, 0, 0), Vector3(0, 0.12, 0), 0.09, 0.08, 12)
	k.cyl("metal", steel, Vector3(0, 0.1, 0), Vector3(0, 2.6, 0), 0.03, -1.0, 10)
	k.cyl("metal", steel.darkened(0.2), Vector3(0, 2.6, 0), Vector3(0, 2.62, 0), 0.034, -1.0, 10)   # cap
	var y := 2.25
	var blue := Color(0.08, 0.25, 0.6)
	var white := Color(0.92, 0.92, 0.9)
	k.box("paint", blue, Vector3(0, y, -0.035), Vector3(0.5, 0.6, 0.012))
	for s: float in [-1.0, 1.0]:
		k.box("paint", white, Vector3(s * 0.225, y, -0.042), Vector3(0.02, 0.56, 0.003))
		k.box("paint", white, Vector3(0, y + s * 0.27, -0.042), Vector3(0.47, 0.02, 0.003))
	# The P: a stem and a bowl of three bars and a rounded end.
	k.box("paint", white, Vector3(-0.08, y, -0.043), Vector3(0.07, 0.38, 0.003))
	k.box("paint", white, Vector3(0.0, y + 0.155, -0.043), Vector3(0.16, 0.07, 0.003))
	k.box("paint", white, Vector3(0.0, y + 0.005, -0.043), Vector3(0.16, 0.07, 0.003))
	k.box("paint", white, Vector3(0.085, y + 0.08, -0.043), Vector3(0.07, 0.15, 0.003))
	for s: float in [-1.0, 1.0]:
		k.box("metal_dark", Color(0.2, 0.2, 0.2), Vector3(0, y + s * 0.18, -0.02), Vector3(0.08, 0.03, 0.03))   # bracket
		k.cyl("metal_bright", steel, Vector3(0, y + s * 0.18, -0.042), Vector3(0, y + s * 0.18, -0.046), 0.008, -1.0, 6)
