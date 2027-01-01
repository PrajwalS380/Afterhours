class_name KvPieceShapes
extends RefCounted
## The shapes of found clothes that aren't cut from somebody's own (K-32): hats, hoods, bags, and every piece as it hangs on a
## hook or a line and as it lies folded. All made here from a few curves.

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _m := PackedVector2Array()
var _r := PackedFloat32Array()
var _i := PackedInt32Array()
var neck := Vector3.ZERO                         ## what the pattern counts from

static var _made := {}


## A surface: p(u, v), both 0…1. `size`: metres of cloth along u and v. It looks away from `inside`, a point or a Callable(p).
func sheet(p: Callable, nu: int, nv: int, size: Vector2, inside: Variant, colour := Color(1, 1, 1, 0), arm := -1.0) -> void:
	var first := _v.size()
	var out := 0.0
	var normals := PackedVector3Array()
	for y in nv + 1:
		for x in nu + 1:
			var u := float(x) / nu
			var v := float(y) / nv
			var at: Vector3 = p.call(u, v)
			var e := 0.004
			var du: Vector3 = p.call(minf(u + e, 1.0), v) - p.call(maxf(u - e, 0.0), v)
			var dv: Vector3 = p.call(u, minf(v + e, 1.0)) - p.call(u, maxf(v - e, 0.0))
			var n := du.cross(dv)
			n = n.normalized() if n.length() > 1e-9 else Vector3.ZERO
			var c: Vector3 = inside.call(at) if inside is Callable else inside
			out += n.dot((at - c).normalized())
			normals.append(n)
			_v.append(at)
			_c.append(colour)
			_m.append(Vector2(u, v) * size)
			var r := at - neck
			_r.append_array([r.x, r.y, r.z, arm if arm < 0.0 else maxf(v * size.y, 0.001)])
	var s := signf(out)
	for k in normals.size():
		if normals[k] == Vector3.ZERO:                         # the tip of a dome
			var c: Vector3 = inside.call(_v[first + k]) if inside is Callable else inside
			normals[k] = (_v[first + k] - c).normalized() * s
		_n.append(normals[k] * s)
	for y in nv:
		for x in nu:
			var k := first + y * (nu + 1) + x
			for q: int in ([k, k + nu + 2, k + 1, k, k + nu + 1, k + nu + 2] if s > 0.0 else [k, k + 1, k + nu + 2, k, k + nu + 2, k + nu + 1]):
				_i.append(q)


func done() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_TEX_UV2] = _m
	a[Mesh.ARRAY_CUSTOM0] = _r
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


const SECOND := Color(1, 1, 1, 1)


## A soft body: `hard` 1 = round, 0.3 = nearly a box.
func pillow(at: Transform3D, half: Vector3, hard: float, colour := Color(1, 1, 1, 0), layers := 0.0, nu := 24, nv := 12) -> void:
	var f := func(s: float) -> float: return signf(s) * pow(absf(s), hard)
	sheet(func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var b := PI * (v - 0.5)
		var belly := 1.0 if layers == 0.0 else 0.93 + 0.07 * absf(sin(PI * layers * v)) + 0.010 * sin(a * 3.0 + v * 5.0)
		return at * Vector3(f.call(sin(a)) * f.call(cos(b)) * half.x * belly, f.call(sin(b)) * half.y, f.call(cos(a)) * f.call(cos(b)) * half.z * belly),
		nu, nv, Vector2.ONE, at.origin, colour)
	var turn := at.basis.orthonormalized().inverse()
	for k in range(_v.size() - (nu + 1) * (nv + 1), _v.size()):      # the pattern lies flat on it: no star at the ends
		var p := turn * (_v[k] - at.origin)
		var n := (turn * _n[k]).abs()
		_m[k] = Vector2(p.x, p.z) if n.y > 0.6 else Vector2(p.x if n.z > n.x else p.z, p.y * (0.078 * 3.0 / (half.y * 2.0) if layers == 3.0 else 1.0))


## A tube through points [[place, radius x, radius z]…].
func tube(line: Array, sides := 10, colour := Color(1, 1, 1, 0), arm := -1.0) -> void:
	var long := 0.0
	for k in line.size() - 1:
		long += (line[k + 1][0] as Vector3).distance_to(line[k][0])
	var place := func(v: float) -> Array:
		var k := clampf(v * (line.size() - 1), 0.0, line.size() - 1.0001)
		var a: Array = line[int(k)]
		var b: Array = line[int(k) + 1]
		var t := k - int(k)
		return [(a[0] as Vector3).lerp(b[0], t), lerpf(a[1], b[1], t), lerpf(a[2], b[2], t)]
	sheet(func(u: float, v: float) -> Vector3:
		var q: Array = place.call(v)
		return q[0] + Vector3(sin(TAU * u) * q[1], 0, cos(TAU * u) * q[2]),
		sides, (line.size() - 1) * 3, Vector2(TAU * line[0][1], long), func(p: Vector3) -> Vector3:
			var best: Vector3 = line[0][0]
			for k in 13:
				var c: Vector3 = place.call(k / 12.0)[0]
				if c.distance_to(p) < best.distance_to(p):
					best = c
			return best, colour, arm)


# ---------------------------------------------------------------- on the head

## In the resting body's metres.
static func hat(kind: String, h: KvHead) -> ArrayMesh:
	var s := KvPieceShapes.new()
	s.neck = Vector3(0, h.low, 0)
	var heart := Vector3(0, h.eyes, h.mid)
	var brow := func(a: float) -> float: return h.reach(h.eyes + 0.045, a)
	match kind:
		"cap":
			var crown := func(u: float, v: float) -> Vector3:                # band, out to its fullness, in to the button
				var a := TAU * u
				var y0 := h.rim("cap", a)
				var r: float = brow.call(a) + 0.009
				var full := 0.026 + 0.016 * maxf(cos(a), 0.0)
				if v < 0.2:
					return h.at(y0 + 0.022 * v / 0.2, a, r)
				if v < 0.6:
					var t := (v - 0.2) / 0.4
					return h.at(y0 + 0.022 + (0.036 - 0.018 * maxf(cos(a), 0.0)) * sin(t * PI / 2), a, r + full * sin(t * PI * 0.62) / sin(PI * 0.62))
				var t := (v - 0.6) / 0.4
				var seam := 1.0 - 0.012 * pow(absf(cos(a * 4.0)), 12.0)
				return h.at(lerpf(y0 + 0.058 - 0.018 * maxf(cos(a), 0.0), h.top + 0.020, sin(t * PI / 2)) * 1.0, a, (r + full) * pow(1.0 - t, 0.75) * seam)
			s.sheet(crown, 40, 20, Vector2(0.60, 0.24), heart)
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := (u - 0.5) * 2.3
				var y0 := h.rim("cap", a) + 0.006
				return h.at(y0 - 0.016 * v - 0.012 * v * a * a, a * lerpf(1.0, 0.86, v), brow.call(a) + 0.008 + 0.060 * v * sqrt(maxf(1.0 - pow(a / 1.16, 2.0), 0.0))), 18, 4, Vector2(0.24, 0.06), heart, Color(0.75, 0.75, 0.75, 0))
			s.pillow(Transform3D(Basis.IDENTITY, Vector3(0, h.top + 0.021, h.mid)), Vector3(0.011, 0.005, 0.011), 1.0, SECOND, 0.0, 10, 5)
		"woolcap":
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				var y0 := h.rim(kind, a) + 0.004
				var t := v * PI / 2
				var y := lerpf(y0, h.top + 0.026, sin(t))
				return h.at(y, a, maxf(h.reach(minf(y, h.top - 0.03), a) + 0.012, brow.call(a) * 0.9) * pow(cos(t), 0.55)), 40, 16, Vector2(0.60, 0.22), heart)
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				var y := h.rim(kind, a) + 0.052 * v - 0.003
				return h.at(y, a, h.reach(y, a) + 0.013 + 0.010 * sin(PI * v)), 40, 6, Vector2(0.60, 0.05), heart, SECOND)
			s.pillow(Transform3D(Basis.IDENTITY, Vector3(0, h.top + 0.036, h.mid - 0.01)), Vector3(0.020, 0.018, 0.020), 0.95, SECOND, 5.0, 16, 10)
		"headcloth":
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				var t := v * PI / 2
				return h.at(lerpf(h.rim(kind, a) + 0.02, h.top + 0.012, sin(t)), a, (brow.call(a) + 0.008) * pow(cos(t), 0.6)), 32, 10, Vector2(0.60, 0.20), heart)
			for k in 3:                                                   # wound round, thick and uneven
				s.sheet(func(u: float, v: float) -> Vector3:
					var a := TAU * u
					var b := TAU * v
					var twist := 0.0045 * sin(b * 3.0 + a * 9.0 + k)
					var up: float = [0.012, 0.034, 0.053][k] + 0.012 * sin(a + k * 2.1)
					var fat: float = [0.021, 0.022, 0.017][k] + twist
					return h.at(h.rim(kind, a) + up + sin(b) * fat, a, brow.call(a) + [0.020, 0.018, 0.004][k] + cos(b) * fat * 0.85), 44, 10, Vector2(0.66, 0.15), func(p: Vector3) -> Vector3:
						var a := atan2(p.x, p.z - h.mid)
						return h.at(h.rim(kind, a) + [0.012, 0.034, 0.053][k] + 0.012 * sin(a + k * 2.1), a, brow.call(a) + [0.020, 0.018, 0.004][k]))
			s.sheet(func(u: float, v: float) -> Vector3:                  # the end hangs down behind the ear
				return h.at(h.rim(kind, 2.4) + 0.02 - 0.17 * v, 2.4 + (u - 0.5) * (0.35 + 0.35 * v), brow.call(2.4) + 0.030 + 0.010 * sin(u * 9.0) + 0.012 * sin(v * 3.0)), 8, 8, Vector2(0.08, 0.17), heart)
		"hardhat":
			var ribs := func(x: float) -> float: return 0.006 * exp(-pow(x / 0.009, 2.0)) + 0.004 * exp(-pow((absf(x) - 0.034) / 0.007, 2.0))
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				var t := v * PI / 2
				var r: float = (brow.call(a) + 0.026) * pow(cos(t), 0.72)
				return h.at(lerpf(h.rim(kind, a), h.top + 0.036, sin(t)) + ribs.call(sin(a) * r) * smoothstep(0.15, 0.5, v), a, r), 48, 16, Vector2(0.72, 0.24), heart)
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				return h.at(h.rim(kind, a) - 0.010 * v, a, brow.call(a) + 0.025 + (0.012 + 0.040 * pow(maxf(cos(a), 0.0), 2.0)) * v), 48, 2, Vector2(0.72, 0.04), heart - Vector3(0, 0.3, 0))
		"strawhat":
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				var r: float = brow.call(a) + 0.012
				if v < 0.6:
					return h.at(lerpf(h.rim(kind, a), h.top + 0.016, v / 0.6), a, r * (1.0 - 0.10 * v / 0.6))
				var t := (v - 0.6) / 0.4
				return h.at(h.top + 0.016 + 0.012 * sin(t * PI / 2) - 0.010 * smoothstep(0.7, 1.0, t), a, r * 0.90 * (1.0 - t)), 40, 14, Vector2(0.64, 0.22), heart)
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				return h.at(h.rim(kind, a) + 0.004 - 0.028 * v * v + 0.010 * v * sin(a * 2.0 + 0.7) + 0.005 * v * sin(a * 5.0), a, brow.call(a) + 0.010 + 0.135 * v), 48, 8, Vector2(0.95, 0.14), heart - Vector3(0, 1, 0))
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				return h.at(h.rim(kind, a) + 0.004 + 0.028 * v, a, brow.call(a) + 0.0155), 40, 1, Vector2(0.64, 0.03), heart, SECOND)
		"scarf":
			s.sheet(func(u: float, v: float) -> Vector3:                  # from the nose to the collar, wound loosely
				var a := TAU * u
				var y := lerpf(h.eyes - 0.022 - 0.020 * (1.0 - cos(a)) * 0.5, h.low - 0.022, v)
				var r := maxf(h.reach(y, a), 0.062) + 0.010 + 0.030 * v * v
				r += 0.0045 * sin(v * 26.0 + a * 1.5 + sin(a * 2.0)) * smoothstep(0.0, 0.2, v)
				return h.at(y, a, maxf(r, h.reach(h.eyes - 0.05, a) * (1.0 - 0.32 * v) + 0.008)), 40, 24, Vector2(0.55, 0.17), heart - Vector3(0, 0.08, 0))
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				var b := TAU * v
				var fat := 0.022 + 0.004 * sin(b * 2.0 + a * 7.0)
				return h.at(h.low + 0.004 - 0.020 * cos(a) + sin(b) * fat, a, 0.088 + cos(b) * fat), 36, 10, Vector2(0.60, 0.13), func(p: Vector3) -> Vector3:
					var a := atan2(p.x, p.z - h.mid)
					return h.at(h.low + 0.004 - 0.020 * cos(a), a, 0.088), SECOND)
			for k in 2:                                                    # two ends down the back
				s.sheet(func(u: float, v: float) -> Vector3:
					return Vector3((k * 2 - 1) * 0.035 + (u - 0.5) * (0.06 + 0.03 * v), h.low - 0.01 - (0.24 + 0.05 * k) * v, h.mid - 0.125 - 0.045 * sin(minf(v * 2.2, 1.0) * PI / 2) - 0.004 * sin(u * 12.0)), 8, 10, Vector2(0.08, 0.26), heart, Color(1, 1, 1, k))
		"hood":
			s.sheet(func(u: float, v: float) -> Vector3:                  # u: from one side of the face over the top to the other. v: to the back
				var a := (u - 0.5) * 2.0 * 2.55
				var shut := pow(maxf((v - 0.30) / 0.70, 0.0), 2.3)
				var k := sqrt(maxf(1.0 - shut, 0.0))
				var high := h.top - h.eyes
				var y := cos(a)
				var hang := maxf(absf(a) - 1.75, 0.0) / 0.8
				var x := sin(minf(absf(a), 1.75)) * signf(a) * (0.100 - 0.030 * hang) * k
				var up := (high + 0.020) * maxf(y, 0.0) * k + minf(y, 0.0) * 0.06 - hang * 0.125
				return Vector3(x, h.eyes + up - 0.02 * v * maxf(y, 0.0), lerpf(h.front + 0.012 - 0.030 * absf(y - 0.2) - 0.075 * hang, h.back - 0.055 + 0.035 * hang, v) + 0.004 * sin(u * 30.0) * v), 36, 14, Vector2(0.70, 0.30), heart)
			s.sheet(func(u: float, v: float) -> Vector3:                  # its rim, a little roll
				var a := (u - 0.5) * 2.0 * 2.55
				var y := cos(a)
				var hang := maxf(absf(a) - 1.75, 0.0) / 0.8
				var b := TAU * v
				var x := sin(minf(absf(a), 1.75)) * signf(a) * (0.100 - 0.030 * hang)
				return Vector3(x * (1.0 + 0.05 * cos(b)), h.eyes + (h.top - h.eyes + 0.020) * maxf(y, 0.0) + minf(y, 0.0) * 0.06 - hang * 0.125 + 0.007 * cos(b) * signf(y), h.front + 0.012 - 0.030 * absf(y - 0.2) - 0.075 * hang + 0.008 * sin(b)), 36, 6, Vector2(0.70, 0.04), heart, Color(0.8, 0.8, 0.8, 0))
	return s.done()


# ---------------------------------------------------------------- on the back: the origin is on the back, between the shoulders

static func bag(kind: String) -> ArrayMesh:
	var s := KvPieceShapes.new()
	s.neck = Vector3(0, 0.25, 0)
	if kind == "rucksack":
		s.pillow(Transform3D(Basis.IDENTITY, Vector3(0, -0.07, -0.095)), Vector3(0.150, 0.205, 0.090), 0.52)
		s.pillow(Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 0.075, -0.105)), Vector3(0.156, 0.075, 0.096), 0.55, Color(0.82, 0.82, 0.82, 0))      # the flap
		for x: float in [-0.055, 0.055]:
			s.pillow(Transform3D(Basis.IDENTITY, Vector3(x, 0.00, -0.200)), Vector3(0.010, 0.075, 0.005), 0.4, SECOND, 0.0, 8, 6)
		for x: float in [-1.0, 1.0]:
			s.pillow(Transform3D(Basis.IDENTITY, Vector3(x * 0.158, -0.15, -0.090)), Vector3(0.036, 0.090, 0.062), 0.6, Color(0.9, 0.9, 0.9, 0), 0.0, 14, 8)
		s.pillow(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.185, -0.085)), Vector3(0.058, 0.185, 0.058), 0.5, Color(0.42, 0.62, 0.95, 0), 0.0, 18, 12)      # a blanket rolled on top
		for x: float in [-0.10, 0.10]:
			s.pillow(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x, 0.185, -0.085)), Vector3(0.061, 0.010, 0.061), 0.6, SECOND, 0.0, 16, 4)
	else:
		s.pillow(Transform3D(Basis(Vector3.BACK, 0.5), Vector3(-0.05, -0.22, -0.105)), Vector3(0.175, 0.135, 0.115), 0.86, Color(1, 1, 1, 0), 2.0, 28, 16)
		s.pillow(Transform3D(Basis(Vector3.BACK, 0.9), Vector3(0.045, -0.085, -0.100)), Vector3(0.045, 0.028, 0.035), 0.9, Color(0.85, 0.85, 0.85, 0), 0.0, 12, 8)
		for k in 2:
			s.pillow(Transform3D(Basis(Vector3.BACK, 0.4 + 1.3 * k), Vector3(0.075 + 0.02 * k, -0.045 - 0.05 * k, -0.105)), Vector3(0.052, 0.008, 0.026), 0.8, Color(1, 1, 1, 0), 0.0, 10, 5)
	return s.done()


# ---------------------------------------------------------------- on a hook or a line. The origin is the hook

static func hung(kind: String) -> ArrayMesh:
	var key := "hung/" + kind
	if _made.has(key):
		return _made[key]
	var s := KvPieceShapes.new()
	var p := KvWardrobe.of(kind)
	match str(p.shape):
		"coat":
			s._coat(p)
		"cape":
			var long: float = 1.51 * p.long
			s.neck = Vector3(0, -0.03, 0)
			s.sheet(func(u: float, v: float) -> Vector3:                  # gathered at the hook, it falls in deep folds
				var a := TAU * u
				var r := 0.035 + 0.155 * smoothstep(0.0, 0.30, v) + 0.05 * v
				var fold := 1.0 + 0.24 * sin(a * 7.0 + 1.3 * sin(a * 2.0)) * smoothstep(0.05, 0.5, v)
				var hem: float = long * (1.0 + p.get("corners", 0.0) * pow(absf(sin(2.0 * a)), 2.0) + 0.5 * p.get("back", 0.0) * maxf(-cos(a), 0.0))
				return Vector3(sin(a) * r * fold * 1.15, -0.03 - hem * v, cos(a) * r * fold * 0.62), 70, 18, Vector2(1.7, long), func(q: Vector3) -> Vector3: return Vector3(0, q.y, 0))
			if p.get("hood", false):
				s.pillow(Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0, -0.20, -0.075)), Vector3(0.11, 0.13, 0.030), 0.8, Color(0.92, 0.92, 0.92, 0), 2.0)
		"lungi", "scarf":
			var wide := 0.62 if kind == "lungi" else 0.20
			for k in 2:                                                    # over the line, one side longer
				s.sheet(func(u: float, v: float) -> Vector3:
					var z := (k * 2 - 1) * (0.010 + 0.022 * v)
					return Vector3((u - 0.5) * wide * (1.0 - 0.04 * v) , 0.006 - [0.62, 0.48][k] * v, z * minf(v * 9.0, 1.0) + 0.014 * sin(u * wide * 34.0 + k) * v), 40, 14, Vector2(wide * 1.4, 0.62), func(q: Vector3) -> Vector3: return q - Vector3(0, 0, k * 2 - 1))
		"gloves":
			for k in 2:
				s._glove(Transform3D(Basis(Vector3.BACK, PI + 0.12 * (k * 2 - 1)) * Basis(Vector3.UP, 0.4 * k), Vector3(0.055 * (k * 2 - 1), -0.02, 0.02 * k)), k * 2 - 1)
		"boots":
			for k in 2:
				s._boot(Transform3D(Basis(Vector3.UP, 0.15 * (k * 2 - 1)), Vector3(0.075 * (k * 2 - 1), -0.40, 0)))
		"waders":
			s.neck = Vector3(0, 0.05, 0)
			s.sheet(func(u: float, v: float) -> Vector3:
				var a := TAU * u
				return Vector3(sin(a) * (0.17 + 0.03 * v), -0.10 - 0.62 * v, cos(a) * (0.05 + 0.05 * v + 0.012 * sin(a * 5.0) * v)), 32, 10, Vector2(0.8, 0.62), func(q: Vector3) -> Vector3: return Vector3(0, q.y, 0))
			for k in 2:
				var x := 0.095 * (k * 2 - 1)
				s.tube([[Vector3(x, -0.66, 0), 0.105, 0.095], [Vector3(x, -1.0, 0.01), 0.088, 0.08], [Vector3(x, -1.32, 0), 0.075, 0.07]], 16)
				s._boot(Transform3D(Basis(Vector3.UP, 0.12 * (k * 2 - 1)), Vector3(x, -1.62, 0)))
				s.tube([[Vector3(0, 0, 0), 0.014, 0.004], [Vector3(x, -0.12, 0.03), 0.016, 0.004]], 6, SECOND)
		"rucksack", "bundle":
			_made[key] = bag(kind)
			return _made[key]
		_:
			var h := KvHead.new()
			var m := hat(kind, h)
			var a := m.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in v.size():
				v[i] -= Vector3(0, h.top + 0.01, h.mid)
			a[Mesh.ARRAY_VERTEX] = v
			var out := ArrayMesh.new()
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			_made[key] = out
			return out
	_made[key] = s.done()
	return _made[key]


## A coat, jacket, shirt, vest or apron: a flat tube with shoulders, sleeves that hang, a collar.
func _coat(p: Dictionary) -> void:
	neck = Vector3(0, -0.045, 0)
	var long: float = 0.47 + 1.045 * p.long
	var fat: float = 0.055 + p.get("grow", 0.016) * 0.9
	var flare: float = p.flare
	var bare: bool = p.style == KvWardrobe.APRON
	sheet(func(u: float, v: float) -> Vector3:
		var a := TAU * u
		var y := long * v
		var wide := lerpf(0.055, 0.205, smoothstep(0.0, 0.075, y)) - 0.022 * smoothstep(0.10, 0.36, y) + (0.02 + flare * 0.75) * smoothstep(0.40, 1.1, y)
		var deep := lerpf(0.030, fat, smoothstep(0.0, 0.12, y)) + flare * 0.32 * smoothstep(0.40, 1.1, y)
		var slope := 0.065 * smoothstep(0.05, 0.21, absf(sin(a)) * wide) * (1.0 - smoothstep(0.0, 0.25, y))
		var fold := 0.013 * sin(a * 6.0 + y * 2.0 + sin(a * 2.0)) * smoothstep(0.30, 0.9, y)
		return Vector3(signf(sin(a)) * pow(absf(sin(a)), 0.8) * wide, -0.045 - y - slope, signf(cos(a)) * pow(absf(cos(a)), 0.7) * (deep + fold)),
		56, 26, Vector2(0.94, long), func(q: Vector3) -> Vector3: return Vector3(0, q.y - 0.02, 0))
	var sleeve: float = minf(p.get("sleeve", 9.0), 0.60)
	if sleeve > 0.1:
		for k: float in [-1.0, 1.0]:
			var end := 0.10 + sleeve
			tube([[Vector3(k * 0.140, -0.066, 0), 0.020, 0.030], [Vector3(k * 0.176, -0.100, 0), 0.046 + fat * 0.2, 0.050 + fat * 0.2], [Vector3(k * 0.190, -0.16, 0.004), 0.050 + fat * 0.2, 0.052 + fat * 0.2], [Vector3(k * 0.222, -0.105 - sleeve * 0.45, 0.012), 0.048 + fat * 0.2, 0.046 + fat * 0.2], [Vector3(k * 0.232, -0.105 - sleeve, 0.045), 0.046 + fat * 0.1, 0.044 + fat * 0.1]], 16, Color(1, 1, 1, 0), end)
	var collar: float = p.get("collar", 1.0)
	if collar > 0.0 and not bare:
		sheet(func(u: float, v: float) -> Vector3:
			var a := lerpf(0.42, TAU - 0.42, u)
			return Vector3(sin(a) * (0.066 + 0.010 * v), -0.052 + 0.050 * collar * v, cos(a) * (0.040 + 0.008 * v)), 24, 3, Vector2(0.40, 0.07), Vector3(0, -0.03, 0), Color(0.92, 0.92, 0.92, 0))
	if p.get("hood", false):
		pillow(Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, -0.13, -0.085)), Vector3(0.115, 0.125, 0.045), 0.75, Color(0.9, 0.9, 0.9, 0), 2.0)


func _glove(at: Transform3D, side: float) -> void:
	pillow(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.09, 0)), Vector3(0.050, 0.095, 0.022), 0.6, Color(0.92, 0.92, 0.92, 0), 0.0, 16, 10)
	pillow(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.195, 0)), Vector3(0.046, 0.052, 0.018), 0.6, Color(1, 1, 1, 0), 0.0, 14, 8)
	for f in 4:
		pillow(at * Transform3D(Basis(Vector3.BACK, 0.05 * (1.5 - f)), Vector3(-0.034 + 0.0225 * f, 0.262 + 0.010 * sin(f * 1.1), 0.004)), Vector3(0.0105, 0.044, 0.0115), 0.75, Color(1, 1, 1, 0), 0.0, 10, 7)
	pillow(at * Transform3D(Basis(Vector3.BACK, -0.7 * side), Vector3(0.056 * side, 0.195, 0.008)), Vector3(0.012, 0.040, 0.013), 0.75, Color(1, 1, 1, 0), 0.0, 10, 7)


## Stands on the origin.
func _boot(at: Transform3D) -> void:
	tube([[at * Vector3(0, 0.375, -0.012), 0.066, 0.070], [at * Vector3(0, 0.20, -0.012), 0.055, 0.060], [at * Vector3(0, 0.07, 0.0), 0.046, 0.062]], 18)
	pillow(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.045, 0.055)), Vector3(0.049, 0.048, 0.132), 0.62, Color(1, 1, 1, 0), 0.0, 22, 10)
	pillow(at * Transform3D(Basis.IDENTITY, Vector3(0, 0.011, 0.055)), Vector3(0.053, 0.013, 0.138), 0.5, SECOND, 0.0, 22, 6)


# ---------------------------------------------------------------- folded, on the ground or in a hand. The origin is under its middle

static func folded(kind: String) -> ArrayMesh:
	var key := "folded/" + kind
	if _made.has(key):
		return _made[key]
	var p := KvWardrobe.of(kind)
	var s := KvPieceShapes.new()
	match str(p.shape):
		"boots":
			for k in 2:
				s._boot(Transform3D(Basis(Vector3.UP, 0.2 * (k * 2 - 1)), Vector3(0.07 * (k * 2 - 1), 0, 0)))
		"gloves":
			for k in 2:
				s._glove(Transform3D(Basis(Vector3.UP, 0.5 * k) * Basis(Vector3.RIGHT, PI / 2), Vector3(0.03 * k - 0.05, 0.024 + 0.040 * k, -0.15)), k * 2 - 1)
		"cap", "woolcap", "headcloth", "hardhat", "strawhat", "rucksack", "bundle":
			var m := hung(kind).surface_get_arrays(0)
			var v: PackedVector3Array = m[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = m[Mesh.ARRAY_NORMAL]
			var low := INF
			var lay := Basis(Vector3.RIGHT, -PI / 2) if p.slot == "back" else Basis.IDENTITY
			for i in v.size():
				v[i] = lay * v[i]
				n[i] = lay * n[i]
				low = minf(low, v[i].y)
			for i in v.size():
				v[i].y -= low
			m[Mesh.ARRAY_VERTEX] = v
			m[Mesh.ARRAY_NORMAL] = n
			var out := ArrayMesh.new()
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			_made[key] = out
			return out
		_:
			var much: float = clampf(sqrt(p.get("kg", 2.0)) * 0.75, 0.42, 1.25)          # heavy cloth makes a thick parcel
			var half := Vector3(0.19, 0.046 * much, 0.14) if kind != "scarf" else Vector3(0.12, 0.030, 0.09)
			s.pillow(Transform3D(Basis.IDENTITY, Vector3(0, half.y, 0)), half, 0.36, Color(1, 1, 1, 0), 3.0, 44, 20)
			s.pillow(Transform3D(Basis(Vector3.UP, 0.06), Vector3(-half.x * 0.22, half.y * 2.0, 0.008)), Vector3(half.x * 0.30, half.y * 0.32, half.z * 0.94), 0.45, Color(0.94, 0.94, 0.94, 0), 1.0, 28, 10)
			if p.get("collar", 0.0) > 0.0:
				s.pillow(Transform3D(Basis.IDENTITY, Vector3(half.x * 0.35, half.y * 2.02, -half.z * 0.5)), Vector3(half.x * 0.42, half.y * 0.30, half.z * 0.34), 0.6, Color(0.88, 0.88, 0.88, 0), 1.0, 20, 8)
			if p.has("yoke"):
				s.pillow(Transform3D(Basis.IDENTITY, Vector3(half.x * 0.35, half.y * 2.0, half.z * 0.4)), Vector3(half.x * 0.5, half.y * 0.16, half.z * 0.5), 0.4, SECOND, 0.0, 20, 8)
	_made[key] = s.done()
	return _made[key]


## A drawing of a piece that nobody wears. `how`: hung or folded.
static func thing(kind: String, how := "hung") -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = hung(kind) if how == "hung" else folded(kind)
	var m := ShaderMaterial.new()
	m.shader = KvWorn.PieceShader
	KvWardrobe.dress(m, kind)
	var p := KvWardrobe.of(kind)
	m.set_shader_parameter("sleeve", 9.0)
	if how != "hung" or p.shape != "coat":
		m.set_shader_parameter("style", KvWardrobe.PLAIN)
	n.material_override = m
	return n
