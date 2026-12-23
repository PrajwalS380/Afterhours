class_name PartKit
extends RefCounted
## Builds detailed hard-surface objects in code, part by part (realism pass, D-1210): tubes, turned parts (lathe),
## lofted shells, rounded blocks, flat cut plates, hex bolts, springs, rings. Every part names a FINISH ("paint",
## "chrome", "cast", "rubber"…). Solid finishes all share one shader (part_finish.gdshader) and carry their metal,
## roughness, clear coat and grain in the vertices, so a whole object is one draw call however many parts it has.
## "glass" is see-through (its own surface); `custom_mats` maps other names (head/tail lamps that switch on and
## off) to the caller's own materials.
## Small parts (bolts, cables, chain links, tread blocks) go into the FINE layer while `fine` is true: a second mesh
## that is only drawn up close (and not built at all on the Low tier).
##
## Coordinates: whatever the caller uses; `xf` (a Transform3D) is applied to every point added, so a part can be built
## around its own origin and placed with `push(xf)` / `pop()`.
## Winding follows Godot (clockwise = front). Smooth normals come from each grid's own neighbours, so separate parts
## never smear into each other.

const FINE_RANGE := 14.0            ## m: the fine layer fades out beyond this

var xf := Transform3D.IDENTITY
var fine := false                   ## true: parts go to the close-up layer
var wear := -1.0                    ## 0..1: how old the prop_finish surfaces that follow are (-1 = as in FINISHES)
var build_fine := true              ## false on the Low tier: fine parts are skipped
var main_words := false             ## true: `words` go into the main layer too (big painted lettering on walls, C-15)
var _stack: Array[Transform3D] = []
var _st := {}                       ## "bucket" or "bucket+fine" → SurfaceTool
var custom_mats := {}               ## finish name → Material (own surface), e.g. lamps
var keep_whole: Array[String] = []   ## buckets never simplified with distance: thin lettering falls apart (D-1553)
var _fp := Vector4.ZERO             ## current finish: metallic, roughness, clear coat, grain

## name: [metallic, roughness, clear coat, grain]
const FINISHES := {
	"paint": [0.3, 0.36, 1.0, 0.0],        # clear-coated paint
	"paint_matte": [0.2, 0.6, 0.0, 0.08],
	"chrome": [1.0, 0.08, 0.0, 0.0],
	"metal_bright": [1.0, 0.18, 0.0, 0.0], # polished or machined steel/aluminium
	"metal": [0.9, 0.36, 0.0, 0.05],
	"metal_dark": [0.7, 0.48, 0.0, 0.15],  # parkerised, black-painted steel
	"cast": [0.85, 0.5, 0.0, 0.55],        # cast aluminium
	"heat": [0.9, 0.42, 0.0, 0.1],         # exhaust steel (colour carries the heat tint)
	"polymer": [0.0, 0.6, 0.0, 0.3],
	"plastic_gloss": [0.0, 0.22, 0.4, 0.0],
	"rubber": [0.0, 0.88, 0.0, 0.35],
	"leather": [0.0, 0.5, 0.0, 0.5],
	"fabric": [0.0, 0.95, 0.0, 0.7],
	"cloth": [0.0, 0.95, 0.0, 0.7],         # fabric that moves in the wind (its own surface, D-1257)
	"wood": [0.0, 0.55, 0.3, 0.3],
	"plaster": [0.0, 0.85, -0.25, 0.3],      # painted lime plaster and cast mouldings (L-518)
	"raw": [0.0, 0.92, 0.0, 1.0],          # bare stone, weathered wood, ash: dull, no coat (D-1274)
	# Shop shutters only (shutter.gdshader): the grain says which part it is (D-3010).
	"shutter_curtain": [0.35, 0.5, 0.0, 10.0],
	"shutter_bar": [0.7, 0.45, 0.0, 20.0],
	"shutter_gap": [0.0, 1.0, 0.0, 30.0],
	"shutter_step": [0.0, 0.7, 0.0, 40.0],
	# Halls only (hall_part.gdshader): it shines by itself, and goes dark in a power cut (D-3012).
	"lit": [0.0, 0.6, 0.0, 60.0],
	# Things that stand outside only (prop_finish.gdshader, C-12): the whole number says what it is, `wear` how old.
	"old_paint": [0.25, 0.42, 0.5, 1.4],
	"zinc": [0.75, 0.5, 0.0, 2.3],             # hot-dip galvanised
	"rusty": [0.7, 0.6, 0.0, 3.7],
	"cast_stone": [0.0, 0.9, 0.0, 4.5],        # concrete
	"stone_paint": [0.0, 0.75, 0.0, 5.5],      # paint on concrete
	"timber_x": [0.0, 0.82, 0.0, 6.4],         # sawn planks, the grain along that axis
	"timber_y": [0.0, 0.82, 0.0, 7.4],
	"timber_z": [0.0, 0.82, 0.0, 8.4],
	"moulded": [0.0, 0.36, 0.0, 9.4],          # injection-moulded plastic
	"film": [0.0, 0.2, 0.0, 10.4],             # bin bags
	"tyre": [0.0, 0.86, 0.0, 11.5],
	# Guns only (gun_finish.gdshader): grain above 1 marks a cut pattern, a coat of -0.75 oiled walnut (D-3005).
	"walnut": [0.0, 0.42, -0.75, 0.12],
	"checkered_wood": [0.0, 0.6, -0.75, 1.8],  # diamonds cut into a wooden grip
	"checkered": [0.0, 0.66, 0.0, 1.7],        # the same moulded into polymer
	"serrated": [0.75, 0.46, 0.0, 2.7],        # fine grooves across, against glare and slipping thumbs
	# Loot too (gun_finish.gdshader, C-11): grain 3 = woven nylon, 4 = open gauze, 5 = printed card, 6 = painted steel that chips.
	"cordura": [0.0, 0.92, 0.0, 3.6],
	"gauze": [0.0, 0.95, 0.0, 4.4],
	"card": [0.0, 0.84, 0.0, 5.3],
	"paint_steel": [0.25, 0.52, 0.0, 6.4],
}

static var _mats := {}
var solid_mat: Material                       ## instead of the shared finish shader (guns have their own), or null


func _init(with_fine := true) -> void:
	build_fine = with_fine


func push(t: Transform3D) -> void:
	_stack.append(xf)
	xf = xf * t


func pop() -> void:
	xf = _stack.pop_back()


func _tool(finish: String) -> SurfaceTool:
	var bucket := finish if (finish == "glass" or custom_mats.has(finish)) else "solid"
	var f: Array = FINISHES.get(finish, [0.0, 0.6, 0.0, 0.0])
	_fp = Vector4(f[0], f[1], f[2], f[3] if wear < 0.0 or f[3] < 1.0 else floorf(f[3]) + clampf(wear, 0.0, 0.98))
	var key := bucket + ("+fine" if fine else "")
	if not _st.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[key] = st
	return _st[key]


func _skip() -> bool:
	return fine and not build_fine


## One triangle (a, b, c in front-face order) with per-vertex normals.
func _tri(st: SurfaceTool, col: Color, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	var basis := xf.basis
	for pair in [[a, na], [b, nb], [c, nc]]:
		st.set_color(col)
		st.set_uv(Vector2(_fp.z, _fp.w))
		st.set_uv2(Vector2(_fp.x, _fp.y))
		st.set_normal((basis * (pair[1] as Vector3)).normalized())
		st.add_vertex(xf * (pair[0] as Vector3))


## A grid of points: rows[v][u]. Triangles between neighbours; smooth normals from the grid itself.
## wrap_u closes each row into a ring. flip reverses the facing.
func grid(bucket: String, col: Color, rows: Array, wrap_u := true, flip := false, want := Callable()) -> void:
	if _skip() or rows.size() < 2:
		return
	var st := _tool(bucket)
	var nv := rows.size()
	var nu: int = (rows[0] as Array).size()
	var cols_u := nu if wrap_u else nu - 1
	# Which way is out? Each quad votes: its normal against `want` (default: away from its row's centre).
	var centres := []
	for v in nv:
		var c := Vector3.ZERO
		for p: Vector3 in rows[v]:
			c += p
		centres.append(c / nu)
	var vote := 0.0
	for v in nv - 1:
		for u in cols_u:
			var u2 := (u + 1) % nu
			var a: Vector3 = rows[v][u]
			var b: Vector3 = rows[v][u2]
			var c: Vector3 = rows[v + 1][u2]
			var d: Vector3 = rows[v + 1][u]
			var n := (c - a).cross(b - a) + (d - a).cross(c - a)
			var mid := (a + b + c + d) * 0.25
			var out: Vector3 = want.call(mid) if want.is_valid() else mid - (centres[v] + centres[v + 1]) * 0.5
			vote += signf(n.dot(out)) * n.length()
	if vote < 0.0:
		flip = not flip
	var normals: Array = []
	for v in nv:
		var r := []
		r.resize(nu)
		r.fill(Vector3.ZERO)
		normals.append(r)
	var quads := []
	for v in nv - 1:
		for u in cols_u:
			var u2 := (u + 1) % nu
			var a: Vector3 = rows[v][u]
			var b: Vector3 = rows[v][u2]
			var c: Vector3 = rows[v + 1][u2]
			var d: Vector3 = rows[v + 1][u]
			var n := (c - a).cross(b - a) + (d - a).cross(c - a)
			if flip:
				n = -n
			normals[v][u] += n
			normals[v][u2] += n
			normals[v + 1][u2] += n
			normals[v + 1][u] += n
			quads.append([v, u, u2])
	for q in quads:
		var v: int = q[0]
		var u: int = q[1]
		var u2: int = q[2]
		var a: Vector3 = rows[v][u]
		var b: Vector3 = rows[v][u2]
		var c: Vector3 = rows[v + 1][u2]
		var d: Vector3 = rows[v + 1][u]
		var na: Vector3 = _safe(normals[v][u])
		var nb: Vector3 = _safe(normals[v][u2])
		var nc: Vector3 = _safe(normals[v + 1][u2])
		var nd: Vector3 = _safe(normals[v + 1][u])
		if flip:
			_tri(st, col, a, c, b, na, nc, nb)
			_tri(st, col, a, d, c, na, nd, nc)
		else:
			_tri(st, col, a, b, c, na, nb, nc)
			_tri(st, col, a, c, d, na, nc, nd)


static func _safe(n: Vector3) -> Vector3:
	return n.normalized() if n.length_squared() > 1e-12 else Vector3.UP


## A flat polygon (points in order) with one normal, facing away from `inside` (caps and plates).
func fan(bucket: String, col: Color, pts: PackedVector3Array, inside: Vector3) -> void:
	if _skip() or pts.size() < 3:
		return
	var st := _tool(bucket)
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	var n := Vector3.ZERO
	for i in pts.size():
		n += (pts[(i + 1) % pts.size()] - c).cross(pts[i] - c)
	var flip := n.dot(c - inside) < 0.0
	if flip:
		n = -n
	n = _safe(n)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if flip:              # front faces wind clockwise seen from outside, as everywhere else in the kit
			_tri(st, col, c, b, a, n, n, n)
		else:
			_tri(st, col, c, a, b, n, n, n)


static func _centre(row: Array) -> Vector3:
	var c := Vector3.ZERO
	for p: Vector3 in row:
		c += p
	return c / maxf(row.size(), 1)


# ---------------------------------------------------------------------------------------------------- primitives


## Two vectors at right angles to `axis` (for rings around it).
static func frame_for(axis: Vector3) -> Array:
	var a := axis.normalized()
	var ref := Vector3.UP if absf(a.y) < 0.9 else Vector3.RIGHT
	var s := ref.cross(a).normalized()
	var t := a.cross(s).normalized()
	return [s, t]


## A ring of `sides` points around `c` in the plane of (s, t).
static func ring(c: Vector3, s: Vector3, t: Vector3, rs: float, rt: float, sides: int, phase := 0.0, power := 1.0) -> Array:
	var out := []
	for i in sides:
		var a := TAU * i / sides + phase
		var cs := cos(a)
		var sn := sin(a)
		if power != 1.0:   # superellipse: power < 1 squares the ring off
			cs = signf(cs) * pow(absf(cs), power)
			sn = signf(sn) * pow(absf(sn), power)
		out.append(c + s * (cs * rs) + t * (sn * rt))
	return out


## A tube along `path` (radius per point or one radius), frames carried along without twisting. Ends capped.
func tube(bucket: String, col: Color, path: PackedVector3Array, radius, sides := 10, caps := true) -> void:
	if _skip() or path.size() < 2:
		return
	var radii := PackedFloat32Array()
	for i in path.size():
		radii.append(float(radius[i]) if radius is PackedFloat32Array or radius is Array else float(radius))
	var t0 := (path[1] - path[0]).normalized()
	var f := frame_for(t0)
	var s: Vector3 = f[0]
	var rows := []
	for i in path.size():
		var tan: Vector3
		if i == 0:
			tan = path[1] - path[0]
		elif i == path.size() - 1:
			tan = path[i] - path[i - 1]
		else:
			tan = (path[i + 1] - path[i - 1])
		tan = tan.normalized()
		s = (s - tan * s.dot(tan)).normalized()      # parallel transport
		var t := tan.cross(s).normalized()
		rows.append(ring(path[i], s, t, radii[i], radii[i], sides))
	grid(bucket, col, rows, true)
	if caps:
		fan(bucket, col, PackedVector3Array(rows[0]), _centre(rows[1]))
		fan(bucket, col, PackedVector3Array(rows[rows.size() - 1]), _centre(rows[rows.size() - 2]))


## A path through the same points without corners (Catmull-Rom), `per` steps between two points: bent pipe and hose.
static func smooth(path: PackedVector3Array, per := 5) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := path.size()
	for i in n - 1:
		var a := path[maxi(i - 1, 0)]
		var d := path[mini(i + 2, n - 1)]
		for j in per:
			out.append(path[i].cubic_interpolate(path[i + 1], a, d, float(j) / per))
	out.append(path[n - 1])
	return out


## A straight cylinder or cone from a to b.
func cyl(bucket: String, col: Color, a: Vector3, b: Vector3, r0: float, r1 := -1.0, sides := 12, caps := true) -> void:
	tube(bucket, col, PackedVector3Array([a, b]), PackedFloat32Array([r0, r1 if r1 >= 0.0 else r0]), sides, caps)


## A turned part: `profile` is (radius, height) pairs along `axis` from `origin`. Radius 0 at an end closes it.
func lathe(bucket: String, col: Color, origin: Vector3, axis: Vector3, profile: PackedVector2Array, sides := 16,
		phase := 0.0, caps := true) -> void:
	if _skip() or profile.size() < 2:
		return
	var a := axis.normalized()
	var f := frame_for(a)
	var rows := []
	for p in profile:
		rows.append(ring(origin + a * p.y, f[0], f[1], maxf(p.x, 0.0), maxf(p.x, 0.0), sides, phase))
	grid(bucket, col, rows, true)
	if not caps:
		return
	var mid_h := (profile[0].y + profile[profile.size() - 1].y) * 0.5
	var inside := origin + a * mid_h
	if profile[0].x > 0.0:
		fan(bucket, col, PackedVector3Array(rows[0]), inside if absf(profile[0].y - mid_h) > 1e-5 else origin - a)
	if profile[profile.size() - 1].x > 0.0:
		var last := profile[profile.size() - 1]
		fan(bucket, col, PackedVector3Array(rows[rows.size() - 1]), inside if absf(last.y - mid_h) > 1e-5 else origin - a)


## A lofted shell: stations along `path`, each a superellipse with half-width hw (along `side`), half-height hh
## (at right angles to the path and side), squareness `power` (1 = ellipse, 0.3 = rounded box) and an offset
## along that up direction. sections[i] = Vector4(hw, hh, power, up_offset). Ends closed.
func loft(bucket: String, col: Color, path: PackedVector3Array, sections: Array, side := Vector3.RIGHT, sides := 16,
		caps := true) -> void:
	if _skip() or path.size() < 2:
		return
	var rows := []
	for i in path.size():
		var tan: Vector3
		if i == 0:
			tan = path[1] - path[0]
		elif i == path.size() - 1:
			tan = path[i] - path[i - 1]
		else:
			tan = path[i + 1] - path[i - 1]
		tan = tan.normalized()
		var sd := (side - tan * side.dot(tan)).normalized()
		var up := sd.cross(tan).normalized()
		var sec: Vector4 = sections[i]
		rows.append(ring(path[i] + up * sec.w, sd, up, sec.x, sec.y, sides, 0.0, sec.z))
	grid(bucket, col, rows, true)
	if caps:
		fan(bucket, col, PackedVector3Array(rows[0]), _centre(rows[1]))
		fan(bucket, col, PackedVector3Array(rows[rows.size() - 1]), _centre(rows[rows.size() - 2]))


## A rounded block (superellipsoid): centre, half sizes, basis, squareness (0.15 = sharp-ish box, 1 = ellipsoid).
func blob(bucket: String, col: Color, c: Vector3, half: Vector3, basis := Basis.IDENTITY, power := 0.3,
		seg_u := 16, seg_v := 10) -> void:
	if _skip():
		return
	var rows := []
	for j in seg_v + 1:
		var v := -PI / 2.0 + PI * j / seg_v
		var cv := cos(v)
		var sv := sin(v)
		var row := []
		for i in seg_u:
			var u := TAU * i / seg_u
			var cu := cos(u)
			var su := sin(u)
			var x := _sp(cv, power) * _sp(cu, power)
			var z := _sp(cv, power) * _sp(su, power)
			var y := _sp(sv, power)
			row.append(c + basis * Vector3(x * half.x, y * half.y, z * half.z))
		rows.append(row)
	grid(bucket, col, rows, true, false, func(p: Vector3) -> Vector3: return p - c)


static func _sp(x: float, p: float) -> float:
	return signf(x) * pow(absf(x), p)


## A sharp box.
## Bevelled edges (D-1283): when `chamfer` > 0, box() cuts every edge at 45° by that much (at most a quarter of the
## box's smallest side), and paints the bevels `edge_wear` of the way toward bare metal — the finish worn through on
## edges the way hands and holsters wear a gun. 0 = sharp boxes (everything that doesn't ask).
var chamfer := 0.0
var edge_wear := 0.0
const WORN := Color(0.4, 0.4, 0.42)


func box(bucket: String, col: Color, c: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	if _skip():
		return
	if chamfer > 0.0:
		var r := minf(chamfer, minf(size.x, minf(size.y, size.z)) * 0.25)
		if r > 0.0003:
			_cbox(bucket, col, c, size, basis, r)
			return
	var h := size * 0.5
	var faces := [
		[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)]]
	for f in faces:
		var n: Vector3 = f[0]
		var a: Vector3 = f[1]
		var b: Vector3 = f[2]
		var o := n * h
		var ea := a * h
		var eb := b * h
		var pts := PackedVector3Array([o - ea - eb, o + ea - eb, o + ea + eb, o - ea + eb])
		for k in pts.size():
			pts[k] = c + basis * pts[k]
		fan(bucket, col, pts, c)


func _cbox(bucket: String, col: Color, c: Vector3, size: Vector3, basis: Basis, r: float) -> void:
	var e := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var h := [size.x * 0.5, size.y * 0.5, size.z * 0.5]
	var worn := col.lerp(WORN, edge_wear)
	var at := func(v: Vector3) -> Vector3: return c + basis * v
	for i in 3:                                   # the six faces, inset by the bevel
		var j := (i + 1) % 3
		var k := (i + 2) % 3
		for si: float in [-1.0, 1.0]:
			var o: Vector3 = e[i] * si * h[i]
			var a: Vector3 = e[j] * (h[j] - r)
			var b: Vector3 = e[k] * (h[k] - r)
			fan(bucket, col, PackedVector3Array([at.call(o - a - b), at.call(o + a - b), at.call(o + a + b), at.call(o - a + b)]), c)
	for pair in [[0, 1], [0, 2], [1, 2]]:         # the twelve edge bevels
		var i: int = pair[0]
		var j: int = pair[1]
		var k: int = 3 - i - j
		for si: float in [-1.0, 1.0]:
			for sj: float in [-1.0, 1.0]:
				var p1: Vector3 = e[i] * si * h[i] + e[j] * sj * (h[j] - r)
				var p2: Vector3 = e[i] * si * (h[i] - r) + e[j] * sj * h[j]
				var t: Vector3 = e[k] * (h[k] - r)
				fan(bucket, worn, PackedVector3Array([at.call(p1 - t), at.call(p1 + t), at.call(p2 + t), at.call(p2 - t)]), c)
	for si: float in [-1.0, 1.0]:                 # the eight corner facets
		for sj: float in [-1.0, 1.0]:
			for sk: float in [-1.0, 1.0]:
				var s := Vector3(si, sj, sk)
				fan(bucket, worn, PackedVector3Array([
					at.call(Vector3(s.x * h[0], s.y * (h[1] - r), s.z * (h[2] - r))),
					at.call(Vector3(s.x * (h[0] - r), s.y * h[1], s.z * (h[2] - r))),
					at.call(Vector3(s.x * (h[0] - r), s.y * (h[1] - r), s.z * h[2]))]), c)


## A flat part cut from a plate: `outline` (2D, in the plane of u, v) pushed `thick` along u × v, centred.
## Good for brackets, levers, triggers, side plates. Corners stay sharp (a small chamfer reads as metal).
func plate(bucket: String, col: Color, origin: Vector3, u: Vector3, v: Vector3, outline: PackedVector2Array,
		thick: float) -> void:
	if _skip() or outline.size() < 3:
		return
	var n := u.cross(v).normalized() * thick * 0.5
	var tris := Geometry2D.triangulate_polygon(outline)
	if tris.is_empty():
		return
	var st := _tool(bucket)
	var ccw := _area(outline) > 0.0
	for side: float in [1.0, -1.0]:
		var off: Vector3 = n * side
		var fn := off.normalized()
		for i in range(0, tris.size(), 3):
			var p := [outline[tris[i]], outline[tris[i + 1]], outline[tris[i + 2]]]
			var q := []
			for pp: Vector2 in p:
				q.append(origin + u * pp.x + v * pp.y + off)
			var face: Vector3 = (q[2] - q[0]).cross(q[1] - q[0])
			if face.dot(fn) < 0.0:
				q = [q[0], q[2], q[1]]
			_tri(st, col, q[0], q[1], q[2], fn, fn, fn)
	for i in outline.size():
		var a2 := outline[i]
		var b2 := outline[(i + 1) % outline.size()]
		var a := origin + u * a2.x + v * a2.y
		var b := origin + u * b2.x + v * b2.y
		var quad := PackedVector3Array([a + n, b + n, b - n, a - n])
		var edge := (b - a).normalized()
		var out_n := edge.cross(n.normalized()) * (1.0 if ccw else -1.0)
		var face2: Vector3 = (quad[2] - quad[0]).cross(quad[1] - quad[0])
		if face2.dot(out_n) < 0.0:
			quad = PackedVector3Array([quad[0], quad[3], quad[2], quad[1]])
		_tri(st, col, quad[0], quad[1], quad[2], out_n, out_n, out_n)
		_tri(st, col, quad[0], quad[2], quad[3], out_n, out_n, out_n)


## A machined block (D-3005): `outline` in the plane of (u, v), each point (x, y, edge radius), cut `half` to each side
## along u × v. Small radii are 45° cuts with the finish worn through; from 3 mm they are round. `holes`: windows and
## pockets, {pts: PackedVector2Array, side: 0 through / 1 / -1, depth, floor: Color}. No two holes may overlap.
## `pull`: how much of the edge radius also eats into each direction (x small = the ends stay flat under a round top).
func slab(bucket: String, col: Color, origin: Vector3, u: Vector3, v: Vector3, outline: Array, half: float,
		holes: Array = [], pull := Vector2.ONE) -> void:
	if _skip() or outline.size() < 3:
		return
	var st := _tool(bucket)
	var w := u.cross(v).normalized()
	var n := outline.size()
	var pts := PackedVector2Array()
	var big := 0.0
	for p: Vector3 in outline:
		pts.append(Vector2(p.x, p.y))
		big = maxf(big, p.z)
	var turn := 1.0 if _area(pts) > 0.0 else -1.0
	var steps := 1 if big < 0.003 else 5
	var worn := col.lerp(WORN, edge_wear) if steps == 1 else col
	var out: Array[Vector2] = []                      # each edge's outward direction
	for i in n:
		var e := (pts[(i + 1) % n] - pts[i]).normalized()
		out.append(Vector2(e.y, -e.x) * turn)
	var miter: Array[Vector2] = []
	var soft: Array[bool] = []
	for i in n:
		var a := out[(i + n - 1) % n]
		miter.append((a + out[i]) / maxf(1.0 + a.dot(out[i]), 0.4) * pull)
		soft.append(a.dot(out[i]) > 0.8)
	var at := func(p: Vector2, d: float) -> Vector3: return origin + u * p.x + v * p.y + w * d
	var dir := func(p: Vector2, d: float) -> Vector3: return (u * p.x + v * p.y + w * d).normalized()
	for i in n:
		var j := (i + 1) % n
		var ni := (out[i] + out[(i + n - 1) % n]).normalized() if soft[i] else out[i]
		var nj := (out[i] + out[j]).normalized() if soft[j] else out[i]
		var ri := (outline[i] as Vector3).z
		var rj := (outline[j] as Vector3).z
		_quad(st, col, at.call(pts[i], ri - half), at.call(pts[j], rj - half), at.call(pts[j], half - rj),
			at.call(pts[i], half - ri), dir.call(ni, 0), dir.call(nj, 0), dir.call(nj, 0), dir.call(ni, 0))
		for side: float in [1.0, -1.0]:
			for s in steps:
				var a0 := PI * 0.5 * s / steps
				var a1 := PI * 0.5 * (s + 1) / steps
				var n0 := a0 if steps > 1 else PI * 0.25
				var n1 := a1 if steps > 1 else PI * 0.25
				_quad(st, worn,
					at.call(pts[i] - miter[i] * ri * (1.0 - cos(a0)), side * (half - ri + ri * sin(a0))),
					at.call(pts[j] - miter[j] * rj * (1.0 - cos(a0)), side * (half - rj + rj * sin(a0))),
					at.call(pts[j] - miter[j] * rj * (1.0 - cos(a1)), side * (half - rj + rj * sin(a1))),
					at.call(pts[i] - miter[i] * ri * (1.0 - cos(a1)), side * (half - ri + ri * sin(a1))),
					dir.call(ni * cos(n0), side * sin(n0)), dir.call(nj * cos(n0), side * sin(n0)),
					dir.call(nj * cos(n1), side * sin(n1)), dir.call(ni * cos(n1), side * sin(n1)))
	var face := PackedVector2Array()
	for i in n:
		face.append(pts[i] - miter[i] * (outline[i] as Vector3).z)
	for side: float in [1.0, -1.0]:
		var cut := []
		for h: Dictionary in holes:
			if float(h.get("side", 0)) != -side:
				cut.append(h.pts)
		for piece: PackedVector2Array in _minus(face, cut):
			_flat(st, col, piece, at.bind(side * half), w * side)
	for h: Dictionary in holes:
		var hp: PackedVector2Array = h.pts
		var hs := float(h.get("side", 0))
		var from := half if hs >= 0.0 else -half
		var to := -from if hs == 0.0 else from - hs * float(h.get("depth", half))
		var ht := 1.0 if _area(hp) > 0.0 else -1.0
		for i in hp.size():
			var a := hp[i]
			var b := hp[(i + 1) % hp.size()]
			var e := (b - a).normalized()
			var inn: Vector3 = dir.call(Vector2(-e.y, e.x) * ht, 0)
			_quad(st, col.lerp(WORN, edge_wear * 0.35), at.call(a, from), at.call(b, from), at.call(b, to), at.call(a, to), inn, inn, inn, inn)
		if hs != 0.0:
			_flat(st, h.get("floor", col), hp, at.bind(to), w * hs)


## A four-cornered face with a normal per corner, wound to face along them.
func _quad(st: SurfaceTool, col: Color, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3,
		nd: Vector3) -> void:
	if ((c - a).cross(b - a) + (d - a).cross(c - a)).dot(na + nb + nc + nd) >= 0.0:
		_tri(st, col, a, b, c, na, nb, nc)
		_tri(st, col, a, c, d, na, nc, nd)
	else:
		_tri(st, col, a, c, b, na, nc, nb)
		_tri(st, col, a, d, c, na, nd, nc)


func _flat(st: SurfaceTool, col: Color, poly: PackedVector2Array, at: Callable, n: Vector3) -> void:
	var t := Geometry2D.triangulate_polygon(poly)
	for i in range(0, t.size(), 3):
		var a: Vector3 = at.call(poly[t[i]])
		var b: Vector3 = at.call(poly[t[i + 1]])
		var c: Vector3 = at.call(poly[t[i + 2]])
		if (c - a).cross(b - a).dot(n) >= 0.0:
			_tri(st, col, a, b, c, n, n, n)
		else:
			_tri(st, col, a, c, b, n, n, n)


## `face` without `holes`, as plain polygons: sliced through the middle of every hole, so none is left inside a piece.
static func _minus(face: PackedVector2Array, holes: Array) -> Array:
	if holes.is_empty():
		return [face]
	var cuts := [-10.0]
	for h: PackedVector2Array in holes:
		var lo := INF
		var hi := -INF
		for p in h:
			lo = minf(lo, p.x)
			hi = maxf(hi, p.x)
		cuts.append((lo + hi) * 0.5)
	cuts.append(10.0)
	cuts.sort()
	var out := []
	for i in cuts.size() - 1:
		if cuts[i + 1] - cuts[i] < 1e-5:
			continue
		var strip := PackedVector2Array([Vector2(cuts[i], -10), Vector2(cuts[i + 1], -10), Vector2(cuts[i + 1], 10), Vector2(cuts[i], 10)])
		var parts := Geometry2D.intersect_polygons(face, strip)
		for h: PackedVector2Array in holes:
			var next := []
			for q: PackedVector2Array in parts:
				next.append_array(Geometry2D.clip_polygons(q, h))
			parts.assign(next)
		out.append_array(parts)
	return out


## Corner points of a rounded rectangle in 2D, for windows and pockets.
static func window(x0: float, x1: float, y0: float, y1: float, r := 0.002, per := 3) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c: Array in [[x1 - r, y1 - r, 0.0], [x0 + r, y1 - r, PI * 0.5], [x0 + r, y0 + r, PI], [x1 - r, y0 + r, PI * 1.5]]:
		for i in per + 1:
			var a: float = c[2] + PI * 0.5 * i / per
			out.append(Vector2(c[0] + cos(a) * r, c[1] + sin(a) * r))
	return out


## A piece of a loft's skin, `lift` above it, between two angles (0 = the side, a quarter turn = up): checkered
## panels, pads. Takes the same path and sections as the loft under it.
func patch(bucket: String, col: Color, path: PackedVector3Array, sections: Array, a0: float, a1: float, lift := 0.0004,
		side := Vector3.RIGHT, per := 10) -> void:
	if _skip() or path.size() < 2:
		return
	var rows := []
	for i in path.size():
		var tan := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var sd := (side - tan * side.dot(tan)).normalized()
		var up := sd.cross(tan).normalized()
		if up.y < 0.0:
			up = -up
		var sec: Vector4 = sections[i]
		var c := path[i] + sd.cross(tan).normalized() * sec.w
		var row := []
		for j in per + 1:
			var a := lerpf(a0, a1, j / float(per))
			row.append(c + sd * _sp(cos(a), sec.z) * (sec.x + lift) + up * _sp(sin(a), sec.z) * (sec.y + lift))
		rows.append(row)
	var mid := path[path.size() / 2]
	grid(bucket, col, rows, false, false, func(p: Vector3) -> Vector3: return p - mid)


## Engraved or printed words, flat on a face: `at` is the middle of the line, u runs along it, v up the letters.
## Always in the fine layer. Codes, calibres and made-up makers only: not translated.
func words(bucket: String, col: Color, text: String, at: Vector3, u: Vector3, v: Vector3, height: float) -> void:
	var was := fine
	fine = not main_words
	if not _skip():
		var tm := TextMesh.new()
		tm.text = text
		tm.font_size = 16
		tm.pixel_size = height / 11.5
		tm.depth = 0.0
		tm.curve_step = 3.0
		var arr := tm.get_mesh_arrays() if tm.get_surface_count() > 0 else []
		if not arr.is_empty():
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vs.size()))
			var st := _tool(bucket)
			var n := u.cross(v).normalized()
			for i in range(0, ix.size(), 3):
				var q := []
				for j in 3:
					q.append(at + u * vs[ix[i + j]].x + v * vs[ix[i + j]].y)
				if (q[2] - q[0]).cross(q[1] - q[0]).dot(n) < 0.0:
					q = [q[0], q[2], q[1]]
				_tri(st, col, q[0], q[1], q[2], n, n, n)
	fine = was


static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].x * p[(i + 1) % p.size()].y - p[(i + 1) % p.size()].x * p[i].y
	return s * 0.5


## A hex bolt head (with a washer) at `p`, facing `n`. Always in the fine layer.
func bolt(p: Vector3, n: Vector3, r := 0.006, col := Color(0.55, 0.56, 0.58)) -> void:
	var was := fine
	fine = true
	var a := n.normalized()
	lathe("metal", col.darkened(0.15), p, a, PackedVector2Array([Vector2(r * 1.5, 0.0), Vector2(r * 1.5, r * 0.25),
			Vector2(0.0, r * 0.25)]), 10)
	lathe("metal_bright", col, p + a * r * 0.25, a, PackedVector2Array([Vector2(r, 0.0), Vector2(r, r * 0.75),
			Vector2(r * 0.8, r * 0.95), Vector2(0.0, r * 0.95)]), 6, PI / 6.0)
	fine = was


## A coil spring from a to b.
func spring(bucket: String, col: Color, a: Vector3, b: Vector3, coil_r: float, wire_r: float, turns: float,
		sides := 6) -> void:
	var ax := b - a
	var f := frame_for(ax)
	var pts := PackedVector3Array()
	var steps := int(turns * 14)
	for i in steps + 1:
		var k := float(i) / steps
		var ang := TAU * turns * k
		pts.append(a + ax * k + (f[0] as Vector3) * cos(ang) * coil_r + (f[1] as Vector3) * sin(ang) * coil_r)
	tube(bucket, col, pts, wire_r, sides, true)


## A torus (rings, o-rings, pinstripes) around `axis`.
func torus(bucket: String, col: Color, c: Vector3, axis: Vector3, big_r: float, small_r: float, seg := 24,
		sides := 8) -> void:
	var f := frame_for(axis)
	var path := PackedVector3Array()
	for i in seg + 1:
		var ang := TAU * i / seg
		path.append(c + (f[0] as Vector3) * cos(ang) * big_r + (f[1] as Vector3) * sin(ang) * big_r)
	tube(bucket, col, path, small_r, sides, false)


## A flat ring (washers, brake rotors, gaskets): inner and outer radius, thickness along `axis`. `outer` can be a
## closure-free wave: pass wave_n > 0 and wave_depth for a wave-cut edge.
func annulus(bucket: String, col: Color, c: Vector3, axis: Vector3, r_in: float, r_out: float, thick: float,
		seg := 32, wave_n := 0, wave_depth := 0.0) -> void:
	if _skip():
		return
	var a := axis.normalized()
	var f := frame_for(a)
	var s: Vector3 = f[0]
	var t: Vector3 = f[1]
	var h := a * thick * 0.5
	var outer_lo := []
	var outer_hi := []
	var inner_lo := []
	var inner_hi := []
	for i in seg:
		var ang := TAU * i / seg
		var ro := r_out - (wave_depth * (0.5 + 0.5 * cos(ang * wave_n)) if wave_n > 0 else 0.0)
		var dir := s * cos(ang) + t * sin(ang)
		outer_lo.append(c + dir * ro - h)
		outer_hi.append(c + dir * ro + h)
		inner_lo.append(c + dir * r_in - h)
		inner_hi.append(c + dir * r_in + h)
	var radial := func(p: Vector3) -> Vector3: return (p - c) - a * (p - c).dot(a)
	grid(bucket, col, [outer_lo, outer_hi], true, false, radial)                                  # outer edge
	grid(bucket, col, [inner_hi, inner_lo], true, false, func(p: Vector3) -> Vector3: return -radial.call(p))
	grid(bucket, col, [outer_hi, inner_hi], true, false, func(_p: Vector3) -> Vector3: return a)  # faces
	grid(bucket, col, [inner_lo, outer_lo], true, false, func(_p: Vector3) -> Vector3: return -a)


## Ends the object: one MeshInstance3D for the main parts and (if any) one for the fine layer, both under `parent`.
## The main mesh gets automatic lower-detail versions that the renderer picks by distance (where the engine can
## make them). `cache_key`: the same object built again (a second bike of the same model) reuses the meshes.
## Returns [main, fine_or_null].
func commit(parent: Node3D, node_name: String, far := 160.0, cache_key := "") -> Array:
	var main: ArrayMesh
	var close: ArrayMesh
	if cache_key != "" and _mats.has("mesh:" + cache_key):
		var pair: Array = _mats["mesh:" + cache_key]
		main = pair[0]
		close = pair[1]
	else:
		main = _mesh_for(false, true)
		close = _mesh_for(true, false)
		if cache_key != "":
			_mats["mesh:" + cache_key] = [main, close]
	var out := [null, null]
	if main:
		var m := MeshInstance3D.new()
		m.name = node_name
		m.mesh = main
		m.visibility_range_end = far
		_own_materials(m)
		parent.add_child(m)
		out[0] = m
	if close:
		var f := MeshInstance3D.new()
		f.name = node_name + "Fine"
		f.mesh = close
		f.visibility_range_end = FINE_RANGE
		f.visibility_range_end_margin = 2.0
		f.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own_materials(f)
		parent.add_child(f)
		out[1] = f
	_st.clear()
	return out


## A shared (cached) mesh still uses this object's own lamp materials, so each bike's lights switch on their own.
func _own_materials(mi: MeshInstance3D) -> void:
	for i in mi.mesh.get_surface_count():
		var nm := (mi.mesh as ArrayMesh).surface_get_name(i)
		if custom_mats.has(nm):
			mi.set_surface_override_material(i, custom_mats[nm])


## True if a mesh for this key was already built (the caller can skip building the parts).
static func cached(cache_key: String) -> bool:
	return _mats.has("mesh:" + cache_key)


func _mesh_for(fine_layer: bool, lods: bool) -> ArrayMesh:
	var keys := _st.keys()
	keys.sort()
	var im := ImporterMesh.new()
	for key: String in keys:
		if key.ends_with("+fine") != fine_layer:
			continue
		var st: SurfaceTool = _st[key]
		st.index()
		var bucket := key.trim_suffix("+fine")
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, material(bucket), bucket)
	if im.get_surface_count() == 0:
		return null
	if lods:
		im.generate_lods(25.0, 0.0, [])
		if not keep_whole.is_empty():
			im = _without_lods(im)
	return im.get_mesh()


## A copy of `im` with the lower-detail versions of the `keep_whole` surfaces left out (D-1553).
func _without_lods(im: ImporterMesh) -> ImporterMesh:
	var out := ImporterMesh.new()
	for s in im.get_surface_count():
		var lod := {}
		if not im.get_surface_name(s) in keep_whole:
			for l in im.get_surface_lod_count(s):
				lod[im.get_surface_lod_size(s, l)] = im.get_surface_lod_indices(s, l)
		out.add_surface(im.get_surface_primitive_type(s), im.get_surface_arrays(s), [], lod, im.get_surface_material(s), im.get_surface_name(s))
	return out


## The built main mesh on its own (no node, no lower-detail versions): for MultiMesh pools (D-1269).
func mesh() -> ArrayMesh:
	return _mesh_for(false, false)


## The material for a surface: the shared finish shader, glass, or the caller's own.
func material(bucket: String) -> Material:
	if custom_mats.has(bucket):
		return custom_mats[bucket]
	if bucket == "solid" and solid_mat:
		return solid_mat
	return shared(bucket)


static func shared(bucket: String) -> Material:
	if _mats.has(bucket):
		return _mats[bucket]
	var m: Material
	if bucket == "glass":   # tint and see-through face-on, a mirror toward grazing angles (D-1484)
		var g := ShaderMaterial.new()
		g.shader = preload("res://game/art/shaders/part_glass.gdshader")
		m = g
	else:
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://game/art/shaders/part_finish.gdshader")
		sm.set_shader_parameter("grain_tex", grain_texture())
		m = sm
	_mats[bucket] = m
	return m


static func grain_texture() -> Texture2D:
	if _mats.has("_grain_tex"):
		return _mats["_grain_tex"]
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n.frequency = 0.09
	n.fractal_octaves = 3
	var img := n.get_seamless_image(128, 128, false, false, 0.1, true)
	img.convert(Image.FORMAT_RGBA8)
	img.bump_map_to_normal_map(3.0)
	img.generate_mipmaps()
	var t := ImageTexture.create_from_image(img)
	_mats["_grain_tex"] = t
	return t


## Surface counts so far (tests): {bucket: triangles}.
func stats() -> Dictionary:
	var out := {}
	for k in _st:
		out[k] = true
	return out
