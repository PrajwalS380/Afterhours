class_name KvBuild
extends RefCounted
## Shapes made in code while the game loads: turned things, boxes, rods, sheets. All sides run clockwise seen from outside.
## `uv2` goes into every point: for KvThings.material() it is (what it's made of, pattern), for lamps (which lamp, how much it glows).
## The alpha of a colour is its roughness in KvThings.material().

const MATT := 0
const WOOD := 1
const CLOTH := 2
const PAINT := 3
const METAL := 4
const WOVEN := 9
const RUST := 11

var uv2 := Vector2.ZERO
var st := SurfaceTool.new()
var count := 0                           ## triangles
var _n := 0                              ## points so far


func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


func mesh(material: Material = null) -> ArrayMesh:
	if material:
		st.set_material(material)
	st.deindex()
	st.index()
	return st.commit()


## The same as bare lists, for a helper thread: a mesh itself is only made where the picture is drawn. mesh_of() ends it.
func lists() -> Array:
	st.deindex()
	st.index()
	return st.commit_to_arrays()


static func mesh_of(a: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func at(p: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, p)


func corner(p: Vector3, out: Vector3, c: Color, uv := Vector2.ZERO) -> void:
	st.set_normal(out)
	st.set_color(c)
	st.set_uv(uv)
	st.set_uv2(uv2)
	st.add_vertex(p)
	st.add_index(_n)                                         # `thing` brings its own order of points, so ours needs one too
	_n += 1


## A turned shape round y: [radius, height] from top to bottom, seen from outside.
func turned(where: Transform3D, line: Array, c: Color, sides := 10) -> void:
	for i in line.size() - 1:
		var a: Array = line[i]
		var b: Array = line[i + 1]
		var out := Vector2(a[1] - b[1], b[0] - a[0]).normalized()
		for k in sides:
			var q := []
			for w: Array in [[a, k], [a, k + 1], [b, k + 1], [b, k]]:
				var s := Vector2.from_angle(TAU * w[1] / sides)
				q.append([where * Vector3(s.x * w[0][0], w[0][1], s.y * w[0][0]), (where.basis * Vector3(s.x * out.x, out.y, s.y * out.x)).normalized(), Vector2(w[0][1], float(w[1]) / sides * 0.2)])
			for j: int in [0, 2, 1, 0, 3, 2]:
				corner(q[j][0], q[j][1], c, q[j][2])
			count += 2


func box(where: Transform3D, size: Vector3, c: Color) -> void:
	for f in 6:
		var n := Vector3.ZERO
		n[f / 2] = 1.0 if f % 2 == 0 else -1.0
		var u := Vector3(n.y, n.z, n.x)
		var v := n.cross(u)
		for j: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var p := (n + u * j.x + v * j.y) * size * 0.5
			var flat := Vector2(p.dot(u.abs()), p.dot(v.abs()))
			if absf(size.dot(v)) > absf(size.dot(u)):          # grain runs along the longer side
				flat = Vector2(flat.y, flat.x)
			corner(where * p, (where.basis * n).normalized(), c, flat)
	count += 12


func rod(points: Array, r: float, c: Color, sides := 4) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		if a.distance_to(b) < 0.002:
			continue
		var y := (a - b).normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		turned(Transform3D(Basis(x, y, x.cross(y)), b), [[r, a.distance_to(b)], [r, 0.0]], c, sides)


## Four corners, going round. Seen from the side `out` points to. `cs`: one colour, or one for each corner.
func quad(p: Array, out: Vector3, cs: Variant) -> void:
	var turn: bool = (p[1] - p[0]).cross(p[2] - p[0]).dot(out) > 0.0
	var u: Vector3 = (p[1] - p[0]).normalized()
	var v := out.cross(u).normalized()
	for j: int in [0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]:
		corner(p[j], out, cs[j] if cs is Array else cs, Vector2((p[j] - p[0]).dot(u), (p[j] - p[0]).dot(v)))
	count += 2


## A wavy tin sheet: `a` is a corner, `along` the way the water runs, `across` the waves. Both sides.
func tin(a: Vector3, along: Vector3, across: Vector3, c: Color, wave := 0.076, deep := 0.009) -> void:
	var up := across.cross(along).normalized()
	up = up if up.y > 0.0 else -up
	var steps := int(across.length() / wave * 4.0)
	var side := across.normalized()
	for i in steps:
		var q := []
		for k in 2:
			var t := float(i + k) / steps
			var turn := t * across.length() / wave * TAU
			var n := (up - side * cos(turn) * deep * TAU / wave).normalized()
			q.append([a + across * t + up * sin(turn) * deep, n, t * across.length()])
		for s: float in [1.0, -1.0]:
			var order: Array = [0, 1, 3, 0, 3, 2] if (side.cross(along).dot(up) < 0.0) == (s > 0.0) else [0, 3, 1, 0, 2, 3]
			for j: int in order:
				var e: Array = q[j % 2]
				corner(e[0] + (along if j > 1 else Vector3.ZERO), e[1] * s, c, Vector2(e[2], along.length() if j > 1 else 0.0))
			count += 2


## A slatted crate of 44 × 30 cm, 27 high.
func crate(where: Transform3D, wood := Color(0.21, 0.185, 0.155, 0.85)) -> void:
	uv2 = Vector2(WOOD, 0)
	for k in 3:
		for s: float in [-1.0, 1.0]:
			box(where * at(Vector3(0, 0.045 + k * 0.09, 0.15 * s)), Vector3(0.44, 0.075, 0.012), wood.lightened(0.1 * (k % 2)))
			box(where * at(Vector3(0.214 * s, 0.045 + k * 0.09, 0)), Vector3(0.012, 0.075, 0.29), wood)
	box(where * at(Vector3(0, 0.012, 0)), Vector3(0.42, 0.012, 0.29), wood.darkened(0.3))
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		box(where * at(Vector3(0.195 * c.x, 0.135, 0.13 * c.y)), Vector3(0.03, 0.27, 0.03), wood.darkened(0.2))


## A thing out of our 120, melted into the same drawing. Its glass is left out. `most`: about as many triangles as it may
## have: one of the simpler shapes it has for far away is taken then.
func thing(name: String, where: Transform3D, most := 0) -> void:
	var m := KvThings.shape(name)
	for i in m.get_surface_count():
		if m.surface_get_name(i) != "glass":
			var from := m
			var s := i
			if most > 0 and m.surface_get_array_index_len(i) / 3 > most:
				from = _simpler(m, i, most)
				s = 0
			st.append_from(from, s, where)
			_n += from.surface_get_array_len(s)
			count += from.surface_get_array_index_len(s) / 3


static func _simpler(m: ArrayMesh, surface: int, most: int) -> ArrayMesh:
	var told: Dictionary = m.get("_surfaces")[surface]         # RenderingServer.mesh_get_surface() gives a list that contains itself (Godot 4.5.1)
	var a := m.surface_get_arrays(surface)
	var best: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for raw: Variant in told.get("lods", []):                  # share, triangles, share, triangles, …, from fine to coarse
		if raw is not PackedByteArray:
			continue
		if best.size() / 3 <= most:
			break
		best = PackedInt32Array()
		if int(told.vertex_count) <= 65536:
			for k in raw.size() / 2:
				best.append(raw.decode_u16(k * 2))
		else:
			best = raw.to_int32_array()
	var old := {}                                              # only the points it still needs
	var keep := PackedInt32Array()
	for k in best.size():
		if not old.has(best[k]):
			old[best[k]] = keep.size()
			keep.append(best[k])
		best[k] = old[best[k]]
	var many: int = a[Mesh.ARRAY_VERTEX].size()
	for w in Mesh.ARRAY_INDEX:
		if a[w] == null:
			continue
		var wide: int = a[w].size() / many
		var out: Variant = a[w].duplicate()
		out.resize(keep.size() * wide)
		for k in keep.size():
			for q in wide:
				out[k * wide + q] = a[w][keep[k] * wide + q]
		a[w] = out
	a[Mesh.ARRAY_INDEX] = best
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return r


## A wire that hangs between two points.
static func hang(a: Vector3, b: Vector3, deep: float, parts := 8) -> Array:
	var out := []
	for i in parts + 1:
		var t := float(i) / parts
		out.append(a.lerp(b, t) - Vector3(0, deep * 4.0 * t * (1.0 - t), 0))
	return out
