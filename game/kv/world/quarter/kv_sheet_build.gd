class_name KvSheetBuild
extends KvBuild
## KvBuild for the houses' one material (KvHouseSheet): each corner says which surface it wears, how dry it stands, how
## much it shines and whether a lamp in the room lights it. A whole hall is one draw that way (K-38).
##   var b := KvSheetBuild.new(); b.on("brick", 0.2); b.wall(…); KvSheetBuild.node(b.lists(), self, "store")

const TILES := 16
const GLASS := 15
const WINDOW := 17

var shift := Vector2.ZERO                ## m: where in its picture a surface begins
var grow := 1.0                          ## tiles twice as big: 2
var turn := false                        ## boards that stand instead of lie
var lit := Callable()                    ## (where, out) → 0…1: how much of the room's lamps reaches a point there. Only with `room`


## From here on: this surface. `dry`: 0 open sky … 1 under a roof.
func on(surface: Variant, dry := 0.0, shine := 0.0, room := false) -> KvSheetBuild:
	uv2 = Vector2(KvHouseSheet.LAYERS.find(surface) if surface is String else surface, (16.0 if room else 0.0) + floorf(shine * 15.0) + dry * 0.9)
	shift = Vector2.ZERO
	turn = false
	grow = 1.0
	return self


func corner(p: Vector3, out: Vector3, c: Color, uv := Vector2.ZERO) -> void:
	if lit.is_valid() and uv2.y >= 16.0:                     # the lamps' light lies in the colours: it costs nothing
		var k := pow(clampf(lit.call(p, out), 0.05, 1.0), 1.0 / 2.2)
		c = Color(c.r * k, c.g * k, c.b * k, c.a)
	if c.a == 1.0:                                           # whole paint, unless somebody says how broken it is
		c.a = 0.0
	if absf(out.x) > 0.9999:                                 # a side that looks exactly along x leaves the picture's grain without a direction: in a leaning thing it burns white
		out = Vector3(out.x, 0.0, 0.004).normalized()
	uv = (uv + shift) / grow
	super.corner(p, out, c, Vector2(uv.y, uv.x) if turn else uv)


## A quad cut into pieces of `most` m, so that light can lie on it.
func sheet(a: Vector3, u: Vector3, v: Vector3, out: Vector3, c: Color, most := 1.6) -> void:
	var nu := maxi(1, ceili(u.length() / most))
	var nv := maxi(1, ceili(v.length() / most))
	var was := shift
	for i in nu:
		for k in nv:
			var p := a + u * i / nu + v * k / nv
			shift = was + Vector2(u.length() * i / nu, v.length() * k / nv * (1.0 if out.cross(u.normalized()).dot(v) > 0.0 else -1.0))
			quad([p, p + u / nu, p + u / nu + v / nv, p + v / nv], out, c)
	shift = was


## A wall with holes, one face of it. `a`: its lower left corner seen from outside, `u` along it. holes: [u0, u1, v0, v1]
func face(a: Vector3, u: Vector3, high: float, out: Vector3, holes: Array, c: Color, most := 1.6) -> void:
	var long := u.length()
	var way := u / long
	var us := [0.0, long]
	var vs := [0.0, high]
	for h: Array in holes:
		us.append_array([clampf(h[0], 0.0, long), clampf(h[1], 0.0, long)])
		vs.append_array([clampf(h[2], 0.0, high), clampf(h[3], 0.0, high)])
	us.sort()
	vs.sort()
	var was := shift
	for i in us.size() - 1:
		for k in vs.size() - 1:
			if us[i + 1] - us[i] < 0.002 or vs[k + 1] - vs[k] < 0.002:
				continue
			var m := Vector2((us[i] + us[i + 1]) * 0.5, (vs[k] + vs[k + 1]) * 0.5)
			if holes.any(func(h: Array) -> bool: return m.x > h[0] and m.x < h[1] and m.y > h[2] and m.y < h[3]):
				continue
			var s := 1.0 if out.cross(way).y > 0.0 else -1.0
			shift = was + Vector2(us[i], vs[k] * s)
			sheet(a + way * us[i] + Vector3(0, vs[k], 0), way * (us[i + 1] - us[i]), Vector3(0, vs[k + 1] - vs[k], 0), out, c, most)
	shift = was


## The four sides of a hole, `deep` m into the wall.
func reveal(a: Vector3, way: Vector3, out: Vector3, h: Array, deep: float, c: Color) -> void:
	var p := [a + way * h[0] + Vector3(0, h[2], 0), a + way * h[1] + Vector3(0, h[2], 0), a + way * h[1] + Vector3(0, h[3], 0), a + way * h[0] + Vector3(0, h[3], 0)]
	for i in 4:
		var q: Vector3 = p[(i + 1) % 4] - p[i]
		var inward := Vector3.UP if i == 0 else Vector3.DOWN if i == 2 else way * (-1.0 if i == 1 else 1.0)
		if i == 0 and h[2] <= 0.01:
			continue
		quad([p[i], p[i] + q, p[i] + q - out * deep, p[i] - out * deep], inward, c)


## A box between two corners.
func span(lo: Vector3, hi: Vector3, c: Color) -> void:
	box(at((lo + hi) * 0.5), hi - lo, c)


## A bar from a to b, as wide and deep as `s`.
func bar(a: Vector3, b: Vector3, s: Vector2, c: Color) -> void:
	var w := (b - a).normalized()
	var side := w.cross(Vector3.UP if absf(w.y) < 0.9 else Vector3.RIGHT).normalized()
	box(Transform3D(Basis(side, side.cross(w) * -1.0, w), (a + b) * 0.5), Vector3(s.x, s.y, a.distance_to(b)), c)


static func node(a: Array, to: Node3D, n: String, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = mesh_of(a)
	m.material_override = KvHouseSheet.material()
	m.set_instance_shader_parameter("under", Color(0.62, 0.58, 0.50, 0.25))
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m
