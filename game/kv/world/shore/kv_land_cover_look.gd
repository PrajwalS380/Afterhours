class_name KvLandCoverLook
extends Node3D
## How KvLandCover's things look (K-66): made in code, one draw for each kind and distance. A child of KvCoverThings.

const NEAR := [11.0, 15.0, 22.0]         ## m
const FAR := [75.0, 105.0, 150.0]        ## m: weak, middle, strong phone
const SMALL := 70.0                      ## m: from here on heaps and huts are a handful of faces
const HIGH_FAR := 420.0                  ## m: the huts and the great heaps are marks in the land, seen from far off
const SHADES := 34.0
const STEP := 2.0
const RAW := Color(0.0, 0.35, 0.0)        ## stone under the open sky
const SALT := Color(0.56, 0.575, 0.585, 0.8)
const MIRRORED := 10                      ## as many as the sea's shader takes

static var _shapes := {}
static var _stone := {}                   ## surface → its material, for the huts

var _all := {}                           ## kind → [Transform3D …]
var _made := {}                          ## "kind near", "kind far", "kind shade" → MultiMeshInstance3D
var _seen := Vector3.INF


## Salt has three shapes, by its height; boats lie on trestles or keel up.
static func kind_of(q: Array) -> String:
	if q[0] == "salt":
		return "salt s" if q[5] < 1.1 else "salt m" if q[5] < 1.75 else "salt l"
	if q[0] == "boat" and int(absf(q[1]) * 7.0) % 5 < 2:
		return "boat over"
	return q[0]


func _init() -> void:
	name = "LandCover"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for q: Array in KvLandCover.all():
		var k := kind_of(q)
		if not _all.has(k):
			_all[k] = []
		var w := KvLandCover.placed(q)
		if q[0] == "salt":
			w = w.scaled_local(Vector3.ONE * float(q[5]) / _high(k))
			if int(absf(q[3]) * 5.0) % 2 == 1:
				w = w.rotated_local(Vector3.UP, PI)
		_all[k].append(w)


static func _high(kind: String) -> float:
	return {"salt s": 0.9, "salt m": 1.3, "salt l": 2.2}[kind]


func _ready() -> void:
	if DisplayServer.get_name() == "headless" and not has_meta("draw"):
		return
	for k: String in _all:
		for d: String in ["near", "far", "shade", "small"]:
			if d == "small" and not _high_one(k):
				continue
			var x := MultiMeshInstance3D.new()
			x.multimesh = MultiMesh.new()
			x.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			x.multimesh.mesh = _tiny(k) if d == "small" else shape(k, d == "near")
			x.multimesh.instance_count = _all[k].size()
			x.multimesh.visible_instance_count = 0
			if not k.begins_with("hut") or d in ["shade", "small"]:
				x.material_override = KvThings.material()
			x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if d == "shade" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			x.layers = KvLane.OUTSIDE
			x.set_instance_shader_parameter("outside", 0.6)
			x.set_instance_shader_parameter("dust", 0.0)
			add_child(x)
			_made[k + " " + d] = x


func rain(wet: float) -> void:
	for m: ShaderMaterial in _stone.values():
		m.set_shader_parameter("wet", wet)
	for x: MultiMeshInstance3D in _made.values():
		x.set_instance_shader_parameter("wet", wet)


func look_from(eye: Vector3) -> void:
	if _made.is_empty() or eye.distance_to(_seen) < STEP:
		return
	_seen = eye
	_mirrors(eye)
	var t := clampi(Graphics.tier, 0, 2)
	for k: String in _all:
		var lists := {"near": [], "far": [], "shade": []}
		if _high_one(k):
			lists.small = []
		var reach: float = HIGH_FAR if _high_one(k) else FAR[t]
		for w: Transform3D in _all[k]:
			var m := eye.distance_to(w.origin)
			if m < reach:
				lists["near" if m < NEAR[t] + (4.0 if k.begins_with("hut") else 0.0) else "small" if m > SMALL and _high_one(k) else "far"].append(w)
			if m < SHADES:
				lists.shade.append(w)
		for d: String in lists:
			_fill(_made[k + " " + d], lists[d])


## The still brine mirrors what stands nearest (KvShoreLook.brine).
func _mirrors(eye: Vector3) -> void:
	if KvShoreLook.brine == null or eye.distance_to(Vector3(110, 2, -190)) > 160.0:
		return
	var list := []
	for q: Array in KvLandCover.all():
		if q[0] in ["salt", "hut", "hut low"]:
			var d := Vector2(q[1] - eye.x, q[3] - eye.z).length()
			list.append([d * (0.6 if q[0] != "salt" else 1.0), Vector4(q[1], q[3], KvLandCover.salt_r(q[5]), minf(q[5], 2.45)) if q[0] == "salt" else Vector4(q[1], q[3], 2.5, 2.9)])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var near := PackedVector4Array()
	for q: Array in list.slice(0, MIRRORED):
		near.append(q[1])
	KvShoreLook.brine.set_shader_parameter("standing", near)
	KvShoreLook.brine.set_shader_parameter("stands", near.size())


func _fill(x: MultiMeshInstance3D, list: Array) -> void:
	x.visible = not list.is_empty()
	x.multimesh.visible_instance_count = list.size()
	if list.is_empty():
		return
	var box := AABB(list[0].origin, Vector3.ZERO)
	for i in list.size():
		x.multimesh.set_instance_transform(i, list[i])
		box = box.expand(list[i].origin)
	x.custom_aabb = box.grow(4.5)


static func _high_one(kind: String) -> bool:
	return kind.begins_with("hut") or kind in ["salt m", "salt l"]


## A heap or a hut a few pixels high.
static func _tiny(kind: String) -> ArrayMesh:
	var key := kind + " tiny"
	if not _shapes.has(key):
		var b := KvBuild.new()
		b.uv2 = Vector2(KvBuild.MATT, 1)
		if kind.begins_with("hut"):
			var s := KvLandCover.HUT
			b.box(KvBuild.at(Vector3(0, s.y * 0.5, 0)), s, Color(0.52, 0.51, 0.46, 0.9))
			for x: float in [-1.0, 1.0]:
				b.quad([Vector3(s.x * 0.5 * x + 0.02 * x, 0.1, -0.7), Vector3(s.x * 0.5 * x + 0.02 * x, 0.1, 0.7), Vector3(s.x * 0.5 * x + 0.02 * x, 2.1, 0.7), Vector3(s.x * 0.5 * x + 0.02 * x, 2.1, -0.7)], Vector3(x, 0, 0), Color(0.05, 0.06, 0.055, 0.9))
			if kind == "hut":
				b.box(KvBuild.at(Vector3(0, s.y + 0.5, -s.z * 0.5)), Vector3(s.x, 1.0, 0.25), Color(0.36, 0.22, 0.17, 0.9))
			else:
				for z: float in [-1.0, 1.0]:
					b.quad([Vector3(-s.x * 0.55, s.y, s.z * 0.58 * z), Vector3(s.x * 0.55, s.y, s.z * 0.58 * z), Vector3(s.x * 0.55, s.y + 1.25, 0), Vector3(-s.x * 0.55, s.y + 1.25, 0)], Vector3(0, 0.85, 0.5 * z).normalized(), Color(0.33, 0.16, 0.10, 0.9))
		else:
			var high := _high(kind)
			var r := KvLandCover.salt_r(high)
			b.turned(Transform3D(Basis.from_scale(Vector3(1.15, 1.0, 0.92)), Vector3.ZERO), [[r * 0.70, high * 0.5], [r, 0.0]], SALT.darkened(0.08), 7)
			b.turned(Transform3D(Basis.from_scale(Vector3(1.15, 1.0, 0.92)), Vector3.ZERO), [[0.0, high * 1.03], [r * 0.45, high * 0.84], [r * 0.72, high * 0.5]], Color(0.36, 0.30, 0.18, 0.95), 7)
		_shapes[key] = b.mesh()
	return _shapes[key]


# --- shapes -------------------------------------------------------------------------------------------------------------

static func shape(kind: String, fine: bool) -> ArrayMesh:
	if kind in KvCoverThings.KINDS and kind != "cart":
		return KvCoverThings.shape(kind, fine)
	var key := "%s %s" % [kind, fine]
	if not _shapes.has(key):
		var b := KvBuild.new()
		match kind:
			"salt s", "salt m", "salt l": _salt(b, fine, _high(kind))
			"sacks": _sacks(b, fine)
			"cart": _cart(b, fine)
			"roof": _roof(b, fine)
			"hut", "hut low": _hut(b, fine, kind == "hut")
			"drift": _drift(b, fine)
			"roots": _roots(b, fine)
		_shapes[key] = b.mesh(KvThings.material())
		if kind.begins_with("hut"):
			_walls(_shapes[key], fine, kind == "hut")
	return _shapes[key]


static func _bump(a: float, t: float, s: float) -> float:
	return sin(a * 3.0 + s) * 0.035 + sin(a * 5.0 - s * 2.0 + t * 4.0) * 0.022 + sin(a * 11.0 + t * 9.0 + s) * 0.012 + sin(a * 8.0 - t * 23.0) * sin(t * 31.0 + a * 3.0) * 0.016


## Where a shovel took some away: 0 beside it, 1 in the middle of the cut.
static func _cut(a: float, t: float, high: float) -> float:
	var wide := 0.62 if high < 1.1 else 0.50
	return smoothstep(wide, wide * 0.72, absf(angle_difference(a, 2.2))) * smoothstep(0.62 if high < 1.1 else 0.46, 0.40 if high < 1.1 else 0.34, t)


## A point on a heap: `a` round it, `t` 0 … 1 up along its side.
static func _on(a: float, t: float, high: float, off := 0.0) -> Vector3:
	var h := KvLandCover.HEAP
	var i := mini(int(t * (h.size() - 1)), h.size() - 2)
	var f := t * (h.size() - 1) - i
	f = f * f * (3.0 - 2.0 * f) * 0.35 + f * 0.65
	var wide: float = lerpf(h[i][0], h[i + 1][0], f) * (1.0 + _bump(a, t, high) * (1.3 - t))
	wide = lerpf(wide, 0.62 - 0.10 * t + 0.02 * sin(a * 23.0), _cut(a, t, high) if off < 0.02 else 0.0)
	var r := KvLandCover.salt_r(high) * wide + off
	return Vector3(cos(a) * r * 1.15, high * lerpf(h[i][1], h[i + 1][1], f) + off * (0.3 + t), sin(a) * r * 0.92)


## Salt raked together, pressed wet and dried hard; straw mats over its head against the rain, ropes with stones hold them down.
## The small ones are fresh and bare, on the middle ones the mat has slipped, the great ones wear two rows of mats.
static func _salt(b: KvBuild, fine: bool, high: float) -> void:
	var sides := 38 if fine else 12
	var rings := 15 if fine else 4
	b.uv2 = Vector2(KvBuild.MATT, 1)
	var rows := []
	for i in rings + 1:
		var line := []
		for j in sides + 1:
			line.append(_on(TAU * float(j % sides) / sides, float(i) / rings, high) - Vector3.UP * (0.12 if i == 0 else 0.0))
		rows.append(line)
	var top := []
	for j in sides + 1:
		top.append(Vector3(0, high * 1.012, 0))
	rows.append(top)
	_grains(b, rows, high, fine)
	if high < 1.1:                                                 # the rake that made it
		if fine:
			b.uv2 = Vector2(KvBuild.WOOD, 0)
			b.rod([Vector3(1.05, 0.0, 0.55), Vector3(0.12, 1.05, 0.10), Vector3(-0.35, 1.62, -0.13)], 0.017, Color(0.38, 0.30, 0.20, 0.7), 6)
			b.box(Transform3D(Basis(Vector3.UP, 0.9), Vector3(1.08, 0.06, 0.57)), Vector3(0.62, 0.11, 0.025), Color(0.33, 0.26, 0.18, 0.75))
		return
	var mats := [[0.50, 1.0, 0.0]] if high < 1.75 else [[0.34, 0.74, 0.0], [0.62, 1.0, 0.0]]
	var across := 48 if fine else 11
	for m: Array in mats:
		b.uv2 = Vector2(KvBuild.WOVEN, 2)
		var mat := []
		var down := 6 if fine else 2
		for i in down + 1:
			var line := []
			for j in across + 1:
				var a := TAU * float(j % across) / across
				var slip := (0.16 * sin(a + 0.7) if high < 1.75 else 0.03 * sin(a * 2.0)) * (1.0 - float(i) / down)
				var hem := (0.022 * sin(a * 17.0) + 0.03 * sin(a * 7.0 + 1.0) if i == 0 else 0.0)
				line.append(_on(a, clampf(lerpf(m[0], m[1], float(i) / down) + slip + hem, 0.06, 1.0), high, 0.045 + 0.012 * sin(a * 23.0) * (1.0 if fine else 0.0) + (0.03 if m[0] > 0.5 else 0.0)))
			mat.append(line)
		if m[1] >= 1.0:
			var head := []
			for j in across + 1:
				head.append(Vector3(0, high + 0.09, 0))
			mat.append(head)
		var n := mat.size()
		_straw(b, mat, func(i: int) -> Color: return Color(0.43, 0.36, 0.21, 0.95).darkened(0.30 * (1.0 - float(i) / n)))
		if fine:                                                    # the hem has a thickness, dark below it
			var under := []
			for j in across + 1:
				under.append(mat[0][j] * Vector3(0.965, 1.0, 0.965) + Vector3(0, -0.006, 0))
			KvCoverThings.sheet(b, [under, mat[0]], 1.0, func(_i: int) -> Color: return Color(0.17, 0.13, 0.08, 0.95))
	b.uv2 = Vector2(KvBuild.WOVEN, 1)
	var ropes := 5 if high < 1.75 else 8
	for k in ropes:
		var a := TAU * k / ropes + 0.3 * sin(k * 2.2)
		var line := []
		var to: float = 0.36 if high < 1.75 else 0.22
		for i in (9 if fine else 3):
			line.append(_on(a + 0.05 * sin(i * 1.3 + k), lerpf(0.985, to, i / (8.0 if fine else 2.0)), high, 0.085))
		b.rod(line, 0.013 if fine else 0.02, Color(0.25, 0.20, 0.12, 0.9), 5 if fine else 3)
		if fine:
			b.uv2 = Vector2(KvBuild.MATT, 1)
			b.turned(Transform3D(Basis(Vector3(sin(a), 0.3, cos(a)).normalized(), 0.5 + k), line[-1] + Vector3(cos(a), 0, sin(a)) * 0.05 - Vector3.UP * 0.07), [[0.0, 0.08], [0.06, 0.055], [0.085, 0.0], [0.06, -0.055], [0.0, -0.07]], Color(0.26, 0.25, 0.23, 0.9), 7)
			b.uv2 = Vector2(KvBuild.WOVEN, 1)
	if fine:                                                        # crumbs that rolled down
		b.uv2 = Vector2(KvBuild.MATT, 1)
		for k in 16:
			var p := _on(k * 2.4, 0.0, high) * (1.04 + 0.05 * (k % 4))
			var r := 0.022 + 0.014 * (k % 3)
			b.turned(Transform3D(Basis(Vector3(1, 0, 0), k), Vector3(p.x, 0.015, p.z)), [[0.0, r], [r, 0.0], [0.0, -r]], SALT.darkened(0.06), 5)


## The heap's skin: grains near the eye, a dark wet foot, greyer where rain ran, clean and steep in the shovel's cut.
static func _grains(b: KvBuild, rows: Array, high: float, fine: bool) -> void:
	b.uv2 = Vector2(KvBuild.MATT, 2)
	var tone := func(i: int, j: int) -> Color:
		var p: Vector3 = rows[i][j]
		var a := atan2(p.z, p.x)
		var h := clampf(p.y / high, 0.0, 1.0)
		var foot := smoothstep(0.24 + 0.06 * sin(a * 5.0) + 0.04 * sin(a * 11.0), 0.0, h)
		var ran := 0.10 * (0.5 + 0.5 * sin(a * 7.0 + sin(h * 6.0))) * (1.0 - h)
		var c := SALT.darkened(0.52 * foot + ran)
		c.r *= 1.0 + 0.10 * foot
		c.b *= 1.0 - 0.10 * foot
		return c.lightened(0.16 * _cut(a, float(i) / (rows.size() - 1), high) * (1.0 - foot)) if fine else c
	for i in rows.size() - 1:
		for j in rows[i].size() - 1:
			for o: Array in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var y: int = i + o[0]
				var x: int = j + o[1]
				var n: int = rows[y].size() - 1
				var u: Vector3 = rows[mini(y + 1, rows.size() - 1)][x] - rows[maxi(y - 1, 0)][x]
				var v: Vector3 = rows[y][(x + 1) % n] - rows[y][(x - 1 + n) % n]
				var out := u.cross(v).normalized()
				var p: Vector3 = rows[y][x]
				b.corner(p, out if out.length() > 0.5 else Vector3.UP, tone.call(y, x), Vector2(p.x + p.y * 0.3, p.z - p.y * 0.8))
			b.count += 2


## Straw lies down the slope, so its stripes run along the rows' other way.
static func _straw(b: KvBuild, rows: Array, colour: Callable) -> void:
	for i in rows.size() - 1:
		for j in rows[i].size() - 1:
			var q := [rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]]
			var n: Vector3 = (q[2] - q[0]).cross(q[3] - q[1])
			if n.length() < 1e-6:
				continue
			n = n.normalized()
			if n.dot(q[0] + q[2] - Vector3(0, 0.8, 0)) < 0.0:
				n = -n
			var turn: bool = ((q[1] - q[0]) as Vector3).cross(q[2] - q[0]).dot(n) > 0.0
			for k: int in [0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]:
				var p: Vector3 = q[k]
				b.corner(p, (n + Vector3(p.x, 0.25, p.z).normalized() * 0.8).normalized(), colour.call(i), Vector2(p.y * 1.3, (j + (1 if k in [1, 2] else 0)) * 0.11))
			b.count += 2


## A filled sack, lying: fat in the middle, its ears tied.
static func _sack(b: KvBuild, w: Transform3D, size: Vector3, c: Color, fine: bool) -> void:
	b.uv2 = Vector2(KvBuild.WOVEN, 0)
	var long := 8 if fine else 3
	var round_ := 11 if fine else 6
	var rows := []
	for i in long + 1:
		var u := -1.0 + 2.0 * i / long
		var f := pow(maxf(1.0 - pow(absf(u), 3.5), 0.0), 0.5) * 0.92 + 0.08
		var line := []
		for j in round_ + 1:
			var a := TAU * float(j % round_) / round_
			var s := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.75), signf(sin(a)) * pow(absf(sin(a)), 0.75))
			var fold := 1.0 + (0.03 * sin(a * 6.0 + u * 5.0) + 0.02 * sin(u * 17.0 + a) if fine else 0.0)
			line.append(w * Vector3(u * size.x * 0.5, s.y * f * size.y * 0.5 * fold, s.x * f * size.z * 0.5 * fold))
		rows.append(line)
	KvCoverThings.sheet(b, rows, -1.0, func(_i: int) -> Color: return c)
	if fine:
		for e: float in [-1.0, 1.0]:
			for z: float in [-0.5, 0.5]:
				b.turned(Transform3D(w.basis * Basis(Vector3.BACK, PI / 2.0 * e), w * Vector3(size.x * 0.5 * e, 0, size.z * 0.32 * z)), [[0.0, 0.05], [0.03, 0.03], [0.022, -0.02]], c.darkened(0.2), 6)


## Sacks of salt ready for the boat, one has burst.
static func _sacks(b: KvBuild, fine: bool) -> void:
	var s := Vector3(0.70, 0.27, 0.44)
	var n := 0
	for y in 4:
		var wide := 3 if y < 3 else 2
		for x in wide:
			for z in 2:
				if y == 3 and x == 1 and z == 1:
					continue
				n += 1
				var at := Transform3D(Basis(Vector3.UP, 0.10 * sin(n * 2.7) + (PI if n % 2 else 0.0)) * Basis(Vector3.BACK, 0.05 * sin(n * 1.9)), Vector3((x - (wide - 1) * 0.5) * 0.655 + 0.03 * sin(n * 3.1), 0.125 + y * 0.262, (z - 0.5) * 0.45 + 0.02 * sin(n * 4.3)))
				_sack(b, at, s, [Color(0.52, 0.46, 0.34, 0.92), Color(0.46, 0.40, 0.29, 0.92), Color(0.58, 0.54, 0.44, 0.92)][n % 3], fine)
	b.uv2 = Vector2(KvBuild.MATT, 1)                                 # what ran out of it
	var rows := []
	for i in 4 if fine else 2:
		var line := []
		for j in 11:
			var a := TAU * (j % 10) / 10.0
			var r := (0.42 + 0.06 * sin(a * 3.0)) * (1.0 - i / (4.0 if fine else 2.0))
			line.append(Vector3(0.95 + cos(a) * r, 0.15 * i / (4.0 if fine else 2.0) - 0.02, 0.62 + sin(a) * r * 0.8))
		rows.append(line)
	rows.append(rows[0].map(func(_p: Vector3) -> Vector3: return Vector3(0.95, 0.14, 0.62)))
	KvCoverThings.sheet(b, rows, 1.0, func(_i: int) -> Color: return SALT)


## A two-wheeled cart for salt, its shafts on the ground.
static func _cart(b: KvBuild, fine: bool) -> void:
	var wood := Color(0.34, 0.28, 0.20, 0.8)
	var t := Transform3D(Basis(Vector3.BACK, 0.10), Vector3(0, 0.62, 0))
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	b.box(t * KvBuild.at(Vector3(0, -0.04, 0)), Vector3(1.80, 0.07, 1.02), wood.darkened(0.25))
	for s: float in [-1.0, 1.0]:
		for k in 3 if fine else 1:
			b.box(t * KvBuild.at(Vector3(0, 0.10 + k * 0.165 if fine else 0.25, 0.52 * s)), Vector3(1.82, 0.145 if fine else 0.48, 0.03), wood.lightened(0.05 * k))
		for x: float in [-0.82, 0.0, 0.82]:
			b.box(t * KvBuild.at(Vector3(x, 0.24, 0.55 * s)), Vector3(0.06, 0.60, 0.05), wood.darkened(0.2))
		for k in 3 if fine else 1:
			b.box(t * KvBuild.at(Vector3(0.90 * s, 0.10 + k * 0.165 if fine else 0.25, 0)), Vector3(0.03, 0.145 if fine else 0.48, 1.04), wood.darkened(0.05 * k))
		b.rod([t * Vector3(-0.7, -0.10, 0.40 * s), t * Vector3(-1.5, -0.12, 0.38 * s), Vector3(-2.15, 0.03, 0.34 * s)], 0.035, wood, 7 if fine else 4)      # shafts
		var w := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.10, 0.50, 0.66 * s))
		var sides := 28 if fine else 10
		b.uv2 = Vector2(KvBuild.WOOD, 1)
		b.turned(w, [[0.42, 0.035], [0.49, 0.035], [0.49, -0.035], [0.42, -0.035], [0.42, 0.035]], wood.darkened(0.1), sides)
		b.uv2 = Vector2(KvBuild.RUST, 0)
		b.turned(w, [[0.49, 0.036], [0.503, 0.036], [0.503, -0.036], [0.49, -0.036]], Color(0.2, 0.12, 0.08, 0.8), sides)
		b.uv2 = Vector2(KvBuild.WOOD, 1)
		b.turned(w, [[0.0, 0.12], [0.06, 0.11], [0.09, 0.03], [0.09, -0.03], [0.06, -0.11], [0.0, -0.12]], wood.darkened(0.3), 10 if fine else 5)
		for k in 10 if fine else 5:
			var a := TAU * k / (10 if fine else 5)
			b.rod([w.origin + Vector3(cos(a), sin(a), 0) * 0.07, w.origin + Vector3(cos(a), sin(a), 0) * 0.44], 0.022, wood, 5 if fine else 3)
	b.uv2 = Vector2(KvBuild.METAL, 0)
	b.rod([Vector3(0.10, 0.50, -0.7), Vector3(0.10, 0.50, 0.7)], 0.03, Color(0.15, 0.14, 0.13, 0.6), 6)
	b.uv2 = Vector2(KvBuild.MATT, 1)                                 # its load
	var n := 12 if fine else 5
	var m := 8 if fine else 3
	var rows := []
	for i in m + 1:
		var line := []
		for j in n + 1:
			var u := Vector2(-1.0 + 2.0 * j / n, -1.0 + 2.0 * i / m)
			var y := 0.46 + 0.22 * (1.0 - u.x * u.x) * (1.0 - u.y * u.y) + 0.02 * sin(u.x * 9.0 + u.y * 5.0)
			line.append(t * Vector3(u.x * 0.88, y, u.y * 0.5))
		rows.append(line)
	KvCoverThings.sheet(b, rows, -1.0, func(_i: int) -> Color: return SALT)
	if fine:
		b.uv2 = Vector2(KvBuild.WOOD, 0)                             # a shovel stands in it
		b.rod([t * Vector3(0.3, 0.55, 0.1), t * Vector3(0.62, 1.45, 0.32)], 0.018, wood.lightened(0.1), 6)


## A shed that has given way: on one side its roof lies on the ground.
static func _roof(b: KvBuild, fine: bool) -> void:
	var wood := Color(0.27, 0.22, 0.16, 0.85)
	var a := Vector3(-2.2, 1.62, -0.95)
	var c := Vector3(2.2, 1.38, -0.95)
	var e := Vector3(-2.2, 0.14, 1.5)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for x: float in [-2.05, -0.7, 0.75, 2.05]:
		var y := lerpf(1.62, 1.38, (x + 2.2) / 4.4)
		b.rod([Vector3(x, y - 0.08, -1.05), Vector3(x + 0.05, 0.03, 1.42)], 0.05, wood, 7 if fine else 4)
		if x != 0.75:
			b.rod([Vector3(x, y - 0.04, -0.92), Vector3(x + 0.1 * sin(x), -0.2, -0.98)], 0.07, wood.darkened(0.15), 8 if fine else 4)
	b.rod([Vector3(0.9, 1.1, -1.1), Vector3(1.25, 0.06, -1.9)], 0.065, wood, 7 if fine else 4)      # the post that broke
	b.rod([a + Vector3(-0.15, -0.14, 0.02), c + Vector3(0.15, -0.14, 0.02)], 0.06, wood.darkened(0.1), 7 if fine else 4)
	b.uv2 = Vector2(KvBuild.WOVEN, 2)                                # thatch on laths, holes in it
	var rows_ := 5
	for i in rows_:
		var t0 := float(i) / rows_
		var t1 := minf(t0 + 0.30, 1.03)
		for k in 11 if fine else 4:
			if (i * 5 + k * 3) % 13 == 4 and fine:
				continue
			var u0 := k / (11.0 if fine else 4.0)
			var u1 := (k + 1) / (11.0 if fine else 4.0)
			var q := []
			for p: Vector2 in [Vector2(u0, t0), Vector2(u1, t0), Vector2(u1 + 0.008, t1 + 0.02 * sin(k * 2.0 + i)), Vector2(u0 - 0.008, t1 + 0.02 * sin(k * 3.0))]:
				var at := a.lerp(c, p.x).lerp(Vector3(lerpf(-2.2, 2.2, p.x), lerpf(0.14, 0.08, p.x), 1.5), p.y)
				q.append(at + Vector3.UP * (0.05 + 0.05 * (0.0 if p.y == t0 else 1.0) - 0.05 * sin(p.x * PI) * sin(p.y * PI) + 0.02 * sin(k * 2.3 + i * 1.7)))
			for s: float in [1.0, -1.0]:
				var n: Vector3 = ((q[1] - q[0]) as Vector3).cross(q[3] - q[0]).normalized()
				n = n * signf(n.y) * s
				var turn: bool = ((q[1] - q[0]) as Vector3).cross(q[2] - q[0]).dot(n) > 0.0
				for j: int in [0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]:
					b.corner(q[j], n, Color(0.40, 0.34, 0.22, 0.95).darkened(0.12 * ((i + k) % 3) + (0.45 if s < 0.0 else 0.0)), Vector2((q[j] as Vector3).z * 1.1, (q[j] as Vector3).x + k * 0.37))
				b.count += 2
	b.uv2 = Vector2(KvBuild.WOVEN, 2)
	_heap_of(b, Vector3(0.5, 0.0, 1.72), Vector3(1.5, 0.16, 0.34), Color(0.36, 0.30, 0.19, 0.95), fine)


static func _heap_of(b: KvBuild, at: Vector3, size: Vector3, c: Color, fine: bool) -> void:
	var rows := []
	var sides := 16 if fine else 7
	for i in 5:
		var line := []
		for j in sides + 1:
			var a := TAU * (j % sides) / float(sides)
			var f := 1.0 + 0.14 * sin(a * 3.0 + i) + 0.08 * sin(a * 7.0)
			line.append(at + Vector3(cos(a) * size.x * f * cos(i * PI / 8.0), size.y * sin(i * PI / 8.0) - 0.02, sin(a) * size.z * f * cos(i * PI / 8.0)))
		rows.append(line)
	KvCoverThings.sheet(b, rows, 1.0, func(_i: int) -> Color: return c)


## The pump hut: stone, white once; two doors, two windows, a pump inside that lifted the sea into the pans.
static func _hut(b: KvBuild, fine: bool, flat: bool) -> void:
	var stone := Color(0.36, 0.35, 0.32, 0.9)
	var wood := Color(0.17, 0.20, 0.175, 0.8)
	var h := KvLandCover.HUT * 0.5
	if fine:
		b.uv2 = Vector2(KvBuild.WOOD, 0)
		for s: float in [-1.0, 1.0]:                                  # frames, a door that hangs open, shutters
			var x := (h.x - 0.14) * s
			for z: float in [-0.74, 0.74]:
				b.box(KvBuild.at(Vector3(x, 1.08, z)), Vector3(0.34, 2.16, 0.09), wood)
			b.box(KvBuild.at(Vector3(x, 2.19, 0)), Vector3(0.34, 0.10, 1.57), wood)
			for k in 2:
				b.box(Transform3D(Basis(Vector3.UP, 0.25 * s), Vector3(-0.85 + 1.7 * k, 1.40, (h.z + 0.05) * s)), Vector3(0.52, 0.98, 0.035), wood.darkened(0.1 * k))
			b.box(KvBuild.at(Vector3(0, 0.92, (h.z - 0.10) * s)), Vector3(1.28, 0.06, 0.42), stone.lightened(0.1))
		b.box(Transform3D(Basis(Vector3.UP, 0.35), Vector3(h.x + 0.55, 1.05, 0.95)), Vector3(1.2, 2.0, 0.045), wood.darkened(0.15))
	# the pump: a boiler plate case, a wheel, pipes through the wall
	b.uv2 = Vector2(KvBuild.RUST, 1)
	var iron := Color(0.17, 0.24, 0.22, 0.6)
	b.box(KvBuild.at(Vector3(1.0, 0.30, -1.05)), Vector3(1.25, 0.60, 0.8), iron)
	b.turned(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(1.0, 0.78, -1.05)), [[0.0, 0.6], [0.30, 0.6], [0.32, 0.55], [0.32, -0.55], [0.30, -0.6], [0.0, -0.6]], iron, 20 if fine else 8)
	if fine:
		var w := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.62, 0.72, -0.55))
		b.turned(w, [[0.36, 0.03], [0.42, 0.03], [0.42, -0.03], [0.36, -0.03], [0.36, 0.03]], iron.darkened(0.3), 24)
		for k in 5:
			var a := TAU * k / 5.0
			b.rod([w.origin, w.origin + Vector3(cos(a), sin(a), 0) * 0.38], 0.02, iron.darkened(0.3), 6)
	b.rod([Vector3(1.5, 0.45, -1.3), Vector3(1.5, 0.45, -h.z - 0.5), Vector3(1.5, -0.3, -h.z - 1.3)], 0.11, Color(0.22, 0.17, 0.14, 0.8), 12 if fine else 5)
	if flat:
		return
	var y := KvLandCover.HUT.y + 0.2
	var e := 0.35
	for s: float in [-1.0, 1.0]:
		var up := Vector3(0, h.z + e, (1.1 + 0.18) * s).normalized()
		b.uv2 = Vector2(KvBuild.MATT, 1)
		var n := 9 if fine else 1
		for k in n:
			var z0 := (h.z + e) * (1.0 - float(k) / n)
			var z1 := maxf((h.z + e) * (1.0 - float(k + 1) / n) - 0.02, 0.0)
			var y0 := y - 0.16 + (1.28) * (1.0 - z0 / (h.z + e)) + 0.05
			var y1 := y - 0.16 + (1.28) * (1.0 - z1 / (h.z + e)) + (0.015 if n > 1 else 0.05)
			b.quad([Vector3(-h.x - e, y0, z0 * s), Vector3(h.x + e, y0, z0 * s), Vector3(h.x + e, y1, z1 * s), Vector3(-h.x - e, y1, z1 * s)], up, Color(0.36, 0.17, 0.10, 0.9).darkened(0.10 * (k % 3)))
			if fine:
				b.quad([Vector3(-h.x - e, y0, z0 * s), Vector3(h.x + e, y0, z0 * s), Vector3(h.x + e, y0 - 0.045, z0 * s), Vector3(-h.x - e, y0 - 0.045, z0 * s)], Vector3(0, 0, s), Color(0.20, 0.10, 0.06, 0.9))
		b.quad([Vector3(-h.x - e, y - 0.13, (h.z + e) * s), Vector3(h.x + e, y - 0.13, (h.z + e) * s), Vector3(h.x + e, y + 1.1, 0), Vector3(-h.x - e, y + 1.1, 0)], -up, Color(0.16, 0.12, 0.08, 0.9))
	b.rod([Vector3(-h.x - e, y + 1.18, 0), Vector3(h.x + e, y + 1.18, 0)], 0.11, Color(0.34, 0.16, 0.10, 0.9), 8 if fine else 4)


static func _surface(id: String, tint: Color) -> ShaderMaterial:
	if not _stone.has(id):
		var m := KvSurfaces.material(id, true, true)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("painted", true)                  # its colours say: how sheltered, how dirty, how touched
		_stone[id] = m
	return _stone[id]


## The hut's masonry: brick, over it a hand of plaster that has come off from below and round the corners; stone to walk on.
static func _walls(into: ArrayMesh, fine: bool, flat: bool) -> void:
	var brick := KvBuild.new()
	var lime := KvBuild.new()
	var slab := KvBuild.new()
	var h := KvLandCover.HUT * 0.5
	var list := KvLandCover.boxes_of("hut" if flat else "hut low")
	for i in list.size():
		var at: Vector3 = list[i][0]
		var size: Vector3 = list[i][1]
		if size == Vector3(1.3, 1.1, 0.9):
			continue
		if i >= 14 and size.y != 0.84:
			if i > 15 and fine:                                       # a step: its tread stands out a little over brick
				brick.box(KvBuild.at(at - Vector3(0, 0.04, 0)), size - Vector3(0, 0.08, 0.02), RAW)
				slab.box(KvBuild.at(at + Vector3(-0.02, size.y * 0.5 - 0.035, 0.01)), Vector3(size.x, 0.07, size.z + 0.03), RAW)
			else:
				slab.box(KvBuild.at(at), size, RAW)
			continue
		brick.box(KvBuild.at(at), size, RAW)
		if size.y == 0.84 and fine:                                   # coping stones
			slab.box(KvBuild.at(at + Vector3(0, 0.445, 0)), Vector3(size.x + 0.08, 0.07, size.z + 0.08), RAW)
		var along := Vector3.RIGHT if size.x > size.z else Vector3.BACK
		var out := Vector3.BACK if size.x > size.z else Vector3.RIGHT
		for s: float in [-1.0, 1.0]:
			_plaster(lime, at, along, maxf(size.x, size.z), out * s, minf(size.x, size.z) * 0.5, size.y, at.y - size.y * 0.5 < 0.05 or size.y == 0.84, fine)
	if not flat:
		for s: float in [-1.0, 1.0]:
			var y := KvLandCover.HUT.y + 0.2
			var tri := [Vector3(h.x * s, y, -h.z), Vector3(h.x * s, y, h.z), Vector3(h.x * s, y + 1.1, 0)]
			for k: int in [0, 1, 2] if s < 0.0 else [0, 2, 1]:
				lime.corner(tri[k], Vector3(s, 0, 0), RAW)
			lime.count += 1
	for q: Array in [[brick, "brick", Color(0.80, 0.74, 0.70)], [lime, "lime_wash", Color(0.86, 0.84, 0.78)], [slab, "slab", Color(0.95, 0.92, 0.88)]]:
		var st: SurfaceTool = q[0].st
		st.set_material(_surface(q[1], q[2]))
		st.deindex()
		st.index()
		st.commit(into)


## One face of plaster 2 cm thick before a wall. `foot`: it ends ragged above the ground, where salt has eaten it, and has holes.
static func _plaster(b: KvBuild, at: Vector3, along: Vector3, long: float, out: Vector3, deep: float, high: float, foot: bool, fine: bool) -> void:
	var inside := high != 0.84 and out.dot(at) < 0.0
	var c := Color(1.0, 0.55, 0.2) if inside else RAW
	var n := maxi(1, int(long / 0.09)) if fine else 1
	var face := at + out * (deep + 0.02)
	var seed_ := at.x * 3.1 + at.z * 5.3 + out.x * 2.0 + out.z
	var edge := func(k: int) -> float:
		var u := (float(k) / n - 0.5) * long
		if not foot:
			return -high * 0.5
		var w := 0.30 + 0.16 * sin(u * 2.3 + seed_) + 0.10 * sin(u * 5.9 - seed_) + 0.05 * sin(u * 17.0 + seed_ * 2.0) + 0.03 * sin(u * 41.0)
		if high < 1.0:
			w = w * 0.5 - 0.08
		var e := minf(u + long * 0.5, long * 0.5 - u)                  # more is gone at the corners
		return -high * 0.5 + clampf(w + 0.5 * exp(-e * 6.0) * (0.5 + 0.5 * sin(seed_ * 3.0)), 0.0, high * 0.8)
	for k in n:
		var u0 := (float(k) / n - 0.5) * long
		var u1 := (float(k + 1) / n - 0.5) * long
		var y0: float = edge.call(k)
		var y1: float = edge.call(k + 1)
		b.quad([face + along * u0 + Vector3.UP * high * 0.5, face + along * u1 + Vector3.UP * high * 0.5, face + along * u1 + Vector3.UP * y1, face + along * u0 + Vector3.UP * y0], out, c)
		if fine and foot:
			b.quad([face + along * u0 + Vector3.UP * y0, face + along * u1 + Vector3.UP * y1, face + along * u1 + Vector3.UP * y1 - out * 0.025, face + along * u0 + Vector3.UP * y0 - out * 0.025], Vector3.DOWN, c)


## Rows round a bent line of points: bark, grey from salt and sun.
static func _limb(b: KvBuild, pts: Array, r0: float, r1: float, c: Color, sides: int, rough := 0.10) -> void:
	var rows := []
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := d.cross(Vector3.UP if absf(d.y) < 0.85 else Vector3.RIGHT).normalized()
		var y := x.cross(d)
		var r := lerpf(r0, r1, float(i) / (pts.size() - 1))
		var line := []
		for j in sides + 1:
			var a := TAU * (j % sides) / float(sides)
			line.append(pts[i] + (x * cos(a) + y * sin(a)) * r * (1.0 + rough * (sin(a * 3.0 + i * 0.9) + 0.6 * sin(a * 5.0 - i * 1.7))))
		rows.append(line)
	var n := 0
	for i in rows.size() - 1:
		for j in sides:
			var q := [rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]]
			for k: int in [0, 2, 1, 0, 3, 2]:
				var p: Vector3 = q[k]
				var mid: Vector3 = pts[i + (1 if k > 1 else 0)]
				b.corner(p, (p - mid).normalized(), c, Vector2(i * 0.35 + (0.35 if k > 1 else 0.0), (j + (1 if k in [1, 2] else 0)) * 0.9 / sides))
			n += 2
	b.count += n
	for end: int in [0, rows.size() - 1]:                            # the broken ends
		var d: Vector3 = (pts[0] - pts[1]).normalized() if end == 0 else (pts[-1] - pts[-2]).normalized()
		for j in sides:
			for k: Vector3 in [pts[end], rows[end][j], rows[end][j + 1]] if end == 0 else [pts[end], rows[end][j + 1], rows[end][j]]:
				b.corner(k, d, c.darkened(0.25), Vector2(k.y * 0.2, k.z))
		b.count += sides


## A trunk the storm threw ashore, half sunk in the mud, its branches broken off.
static func _drift(b: KvBuild, fine: bool) -> void:
	var c := Color(0.36, 0.335, 0.295, 0.9)
	b.uv2 = Vector2(KvBuild.WOOD, 1)
	var sides := 16 if fine else 7
	_limb(b, [Vector3(-1.95, 0.44, 0.05), Vector3(-1.5, 0.48, 0.0), Vector3(-0.6, 0.47, -0.05), Vector3(0.4, 0.45, 0.02), Vector3(1.2, 0.43, 0.06), Vector3(1.95, 0.41, 0.0)], 0.47, 0.33, c, sides, 0.05 if fine else 0.03)
	for q: Array in [[Vector3(-0.9, 0.75, 0.1), Vector3(-1.1, 1.22, 0.22), Vector3(-1.5, 1.52, 0.30), 0.11], [Vector3(0.6, 0.55, 0.25), Vector3(0.9, 0.72, 0.75), Vector3(1.2, 0.50, 1.15), 0.10], [Vector3(1.3, 0.62, -0.12), Vector3(1.55, 0.98, -0.30), Vector3(2.05, 1.16, -0.38), 0.08], [Vector3(0.0, 0.6, -0.3), Vector3(-0.1, 0.55, -0.62), Vector3(-0.2, 0.40, -0.80), 0.09]]:
		_limb(b, q.slice(0, 3), q[3], q[3] * 0.45, c.darkened(0.08), 8 if fine else 4)
	if fine:                                                        # weed that stayed hanging
		b.uv2 = Vector2(KvBuild.CLOTH, 5)
		for k in 26:
			var x := -1.5 + 0.12 * k + 0.05 * sin(k * 2.9)
			var s := 1.0 if k % 2 else -1.0
			var top := Vector3(x, 0.80, 0.28 * s)
			for o: float in [-1.0, 1.0]:
				b.quad([top, top + Vector3(0.035, 0.0, 0.0), top + Vector3(0.03, -0.22 - 0.06 * (k % 4), 0.19 * s), top + Vector3(0.015, -0.27 - 0.06 * (k % 4), 0.19 * s)], Vector3(0, 0.3, s * o).normalized(), Color(0.13, 0.16, 0.09, 0.8))


## Mangrove roots, torn out with the mud between them: a plate that stands up, and the stump behind it.
static func _roots(b: KvBuild, fine: bool) -> void:
	var c := Color(0.30, 0.25, 0.20, 0.9)
	b.uv2 = Vector2(KvBuild.WOOD, 1)
	_limb(b, [Vector3(-0.05, 0.66, 0), Vector3(0.5, 0.58, 0.03), Vector3(1.05, 0.50, 0.0), Vector3(1.5, 0.47, -0.05)], 0.36, 0.27, c.lightened(0.05), 14 if fine else 6, 0.06)
	b.uv2 = Vector2(KvBuild.MATT, 1)                                 # mud
	var rows := []
	var sides := 18 if fine else 8
	for i in 5:
		var line := []
		for j in sides + 1:
			var a := TAU * (j % sides) / float(sides)
			var r: float = [0.30, 0.74, 0.84, 0.72, 0.28][i] * (1.0 + 0.10 * sin(a * 3.0 + i) + 0.06 * sin(a * 7.0 - i))
			line.append(Vector3([-0.20, -0.16, 0.0, 0.14, 0.20][i], maxf(0.70 + sin(a) * r * 0.86, -0.08), cos(a) * r))
		rows.append(line)
	rows.push_front(rows[0].map(func(_p: Vector3) -> Vector3: return Vector3(-0.21, 0.7, 0)))
	rows.append(rows[1].map(func(_p: Vector3) -> Vector3: return Vector3(0.21, 0.7, 0)))
	KvCoverThings.sheet(b, rows, -1.0, func(i: int) -> Color: return Color(0.17, 0.14, 0.11, 0.85).darkened(0.1 * (i % 2)))
	b.uv2 = Vector2(KvBuild.WOOD, 1)
	for k in 17 if fine else 9:
		var a := TAU * k / (17.0 if fine else 9.0) + 0.2 * sin(k * 2.0)
		var r := 0.95 + 0.20 * sin(k * 3.7)
		var bend := 0.25 * sin(k * 1.9)
		var pts := []
		for i in 5 if fine else 3:
			var t := i / (4.0 if fine else 2.0)
			pts.append(Vector3(-0.12 - 0.22 * t * (1.0 + bend) + 0.10 * (k % 2), maxf(0.68 + sin(a + bend * t) * r * t * 0.88, -0.05), cos(a + bend * t) * r * t))
		_limb(b, pts, 0.085, 0.022, c.darkened(0.06 * (k % 3)), 7 if fine else 3)
