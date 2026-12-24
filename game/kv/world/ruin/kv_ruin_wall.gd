class_name KvRuinWall
extends KvRuin
## A side wall that water pushes in: the harbour from the slipway, or the lane's flood through the gap between two houses.
## Signs: a crack and a wet stain; the crack opens and water shoots through; bricks stand out and three jets come. Then it goes.

const COURSE := 0.075
const BRICK := Vector3(0.105, 0.066, 0.215)
const THICK := 0.23

var side := 1.0                           ## +1: the wall at the large x of the house, -1: at x = 0
var mid := -1.75                          ## z of the hole's middle
var low := 0.30
var courses := 26
var half := 1.05

var _face := 0.0                          ## x of the inner face
var _rows := []
var _lining: MeshInstance3D
var _heap: MeshInstance3D
var _cracks: Array[MeshInstance3D] = []
var _bulge: Array[MeshInstance3D] = []
var _jets: Array[MeshInstance3D] = []
var _gush: MeshInstance3D
var _wet: MeshInstance3D
var _spray: CPUParticles3D
var _dust: CPUParticles3D


func build() -> void:
	lands = "brick"
	_face = house.told.size.wide - THICK if side > 0.0 else THICK
	var high := courses * COURSE
	var bend := [rng.randf_range(0, 9.0), rng.randf_range(0, 9.0)]
	for i in courses:                                      # wide at the foot, a ragged slope to the top, both sides differ
		var u := (i + 0.5) / courses
		var top := 1.0 - smoothstep(0.45, 1.0, u)
		var l := half * (0.24 + 0.76 * top) * (0.90 + 0.13 * sin(u * 9.0 + bend[0]))
		var r := half * (0.36 + 0.64 * sqrt(top)) * (0.88 + 0.13 * sin(u * 12.0 + bend[1]))
		var tooth := 0.055 if i % 2 == 0 else -0.055
		_rows.append([mid - l - tooth + rng.randf_range(-0.05, 0.05), mid + r + tooth + rng.randf_range(-0.05, 0.05)])
	var x0 := minf(_face - side * 0.03, _face + side * (THICK + 0.10))
	house.cut(AABB(Vector3(x0, low, mid - half - 0.3), Vector3(THICK + 0.13, courses * COURSE, 2.0 * half + 0.6)), Vector3.UP, Vector3.BACK, COURSE, _rows)
	var rim := []
	var x := _face + side * THICK * 0.5
	for i in courses:                                      # broken bricks all along the edge
		var y := low + (i + 0.5) * COURSE
		for e: int in [0, 1]:
			var s := -1.0 if e == 0 else 1.0
			for d: float in [-0.057, 0.057]:
				rim.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.06, 0.06)), Vector3(x + d, y, _rows[i][e] + s * (0.045 - rng.randf_range(0.0, 0.07)))), Vector3(0.113, COURSE - 0.004, 0.13)])
	for i: int in [0, courses - 1]:
		var z: float = _rows[i][0]
		while z < _rows[i][1]:
			rim.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)), Vector3(x, low + (0.0 if i == 0 else courses) * COURSE + (rng.randf_range(-0.03, 0.01) if i == 0 else rng.randf_range(0.0, 0.03)), z + 0.05)), Vector3(THICK - 0.006, 0.07, 0.10)])
			z += 0.105
	_lining = seen(solid(rim, "brick"), self)
	_lining.visible = false
	var heap := []
	for i in 95:                                           # what lies under the hole
		var d := pow(rng.randf(), 1.4) * 1.15
		var z := mid + rng.randfn(0.0, half * 0.52)
		var top := 0.42 * (1.0 - d / 1.15) * exp(-pow((z - mid) / half, 2.0))
		heap.append([Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0, TAU), rng.randf_range(-0.5, 0.5))), Vector3(_face - side * (d - 0.12), rng.randf_range(0.0, 1.0) * top + 0.02, z)), Vector3(BRICK.x, BRICK.y, BRICK.z * rng.randf_range(0.45, 1.0))])
	_heap = seen(solid(heap, "brick"), self)
	_heap.visible = false
	var lumps := []                                        # bricks that hold together, some with their plaster
	for k in 4:
		var list := []
		var n: int = [1, 2, 4, 6][k]
		for i in n:
			list.append([Transform3D(Basis.IDENTITY, Vector3(0, (i / 2) * COURSE - (n / 2) * COURSE * 0.4, (i % 2) * 0.22 - 0.11 * float(n > 1) + 0.05 * ((i / 2) % 2))), BRICK * Vector3(1.0, 1.0, rng.randf_range(0.8, 1.0))])
		lumps.append([solid(list, "brick"), Vector3(BRICK.x, COURSE * maxf(1.0, n / 2), 0.215 if n == 1 else 0.44)])
	for i in 26:
		var l: Array = lumps[[0, 1, 0, 2, 1, 3][i % 6]]
		pieces.lay(l[0], l[1], Transform3D.IDENTITY)
	for k in 3:
		_cracks.append(_crack(k))
		var list := []
		var c := Vector2(mid + [0.0, -0.25, 0.3][k] * half, 4 + 2 * k)
		for i in 4 + 5 * k:                                # where the plaster has burst off: bricks side by side, some pushed out
			var r := int(c.y) + int(i / 3.0) - k
			list.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.10, 0.10)), Vector3(_face + side * (0.052 - 0.022 * rng.randf() * (k + 1)), low + (r + 0.5) * COURSE, c.x + 0.225 * (i % 3 - 1) + 0.11 * (r % 2) + rng.randf_range(-0.01, 0.01))), Vector3(0.12, 0.066, 0.21)])
		var m := seen(solid(list, "brick"), self)
		m.visible = false
		_bulge.append(m)
		var z: float = mid + [0.25, -0.45, 0.5][k] * half
		var y: float = [0.95, 1.35, 0.62][k]
		var way := Vector3(-side, 0, 0)
		var line := []
		for i in 7:
			var t := i / 6.0 * sqrt(2.0 * y / 9.8) * 0.99
			line.append(Vector3(_face, y, z) + way * (1.9 + 0.5 * k) * t + Vector3(0, -4.9 * t * t, 0.12 * t * (k - 1)))
		var jet := water(line, Vector2(0.03, 0.16))
		add_child(jet)
		_jets.append(jet)
	var line := []
	for i in 9:
		var t := i / 8.0
		line.append(Vector3(_face + side * 0.25 - side * 2.3 * t, lerpf(low + 0.62, 0.05, pow(t, 1.7)), mid))
	_gush = water(line, Vector2(1.1, 2.0), true)
	add_child(_gush)
	var w: float = house.told.size.wide
	_wet = pool(Vector2(minf(w - 0.5, 6.0), 3.0), Vector2(side * (minf(w - 0.5, 6.0) * 0.5 - 0.1), 0.0))
	_wet.position = Vector3(_face - side * minf(w - 0.5, 6.0) * 0.5, 0.007, -1.73)
	add_child(_wet)
	_spray = puffs(40, 0.8, Color(0.55, 0.60, 0.62, 0.30), 0.55)
	_spray.position = Vector3(_face - side * 0.4, low + 0.5, mid)
	_spray.emission_box_extents = Vector3(0.2, 0.4, half * 0.7)
	_spray.direction = Vector3(-side, 0.5, 0)
	_spray.spread = 25.0
	_spray.initial_velocity_min = 1.5
	_spray.initial_velocity_max = 4.5
	_spray.gravity = Vector3(0, -6.0, 0)
	add_child(_spray)
	_dust = puffs(34, 2.8, Color(0.46, 0.38, 0.33, 0.36), 1.0)
	_dust.one_shot = true
	_dust.explosiveness = 0.9
	_dust.initial_velocity_min = 0.8
	_dust.initial_velocity_max = 3.0
	_dust.direction = Vector3(-side, 0.25, 0)
	_dust.emission_box_extents = Vector3(0.2, 0.8, half * 0.8)
	_dust.position = Vector3(_face - side * 0.3, 1.2, mid)
	add_child(_dust)


## A crack that climbs in steps along the joints, on the inner face.
func _crack(k: int) -> MeshInstance3D:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.MATT, 0)
	var p := Vector2(mid + [0.1, -0.35, 0.4][k] * half, low + [0.1, 0.35, 0.2][k])
	var lean := [1.0, -0.8, -1.0][k] as float
	for i in 13 + 4 * k:
		var q := p + Vector2(lean * rng.randf_range(0.0, 0.09), rng.randf_range(0.05, 0.11)) if i % 3 else p + Vector2(lean * rng.randf_range(0.05, 0.14), 0.012)
		var w := (0.0035 + 0.0045 * k) * rng.randf_range(0.6, 1.5) * (1.0 - 0.6 * absf(i / 16.0 - 0.4))
		var way := (q - p).normalized()
		var n := Vector2(-way.y, way.x) * w
		var c := []
		for s: Vector2 in [p - n, q - n, q + n, p + n]:
			c.append(Vector3(_face - side * 0.004, s.y, s.x))
		b.quad(c, Vector3(-side, 0, 0), Color(0.015, 0.012, 0.010, 1.0))
		if rng.randf() < 0.28:                             # a side branch
			var e := p + Vector2(-lean * rng.randf_range(0.05, 0.2), rng.randf_range(-0.02, 0.12))
			b.quad([c[0], Vector3(_face - side * 0.004, e.y, e.x), Vector3(_face - side * 0.004, e.y + 0.003, e.x), c[3]], Vector3(-side, 0, 0), Color(0.02, 0.016, 0.013, 1.0))
		p = q
	var m := seen(b.mesh(KvThings.material()), self, false)
	m.visible = false
	return m


func ready_hole() -> void:
	house.use_hole()


func signs(n: int) -> void:
	_cracks[n - 1].visible = true
	if n > 1:
		_bulge[n - 2].visible = true
	say("grind", [-5.0, -1.0, 4.0][n - 1], [1.2, 1.0, 0.8][n - 1], Vector3(_face, 1.2, mid))


func breaks() -> void:
	say("burst", 7.0, 1.0, Vector3(_face, 1.2, mid))
	house.open_hole()
	for list: Array in [_cracks, _bulge, _jets]:
		for m: MeshInstance3D in list:
			m.visible = false
	_lining.visible = true
	_heap.visible = true
	_heap.scale.y = 0.15
	_dust.restart()
	_spray.emitting = true
	for i in pieces.all.size():
		var r := rng.randi_range(1, courses - 2)
		var z := lerpf(_rows[r][0], _rows[r][1], rng.randf_range(0.12, 0.88))
		pieces.hold(i, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.3))), Vector3(_face - side * rng.randf_range(0.02, 0.2), low + r * COURSE, z)))
		pieces.let_go(i, Vector3(-side * rng.randf_range(1.2, 4.6), rng.randf_range(-0.5, 1.6), (z - mid) * rng.randf_range(0.2, 1.2)), Vector3(rng.randf_range(-6, 6), rng.randf_range(-4, 4), rng.randf_range(-6, 6)))


func move(_dt: float) -> void:
	if stage < 4:
		for k in 3:
			var on := smoothstep(0.0, 1.5, since) if k == stage - 1 else (1.0 if k < stage - 1 else 0.0)
			pour(_jets[k], on * [0.0, 0.0, 0.62, 0.85][stage] * (0.85 + 0.15 * sin(since * 11.0 + k)))
		spread(_wet, [0.0, 0.35, 0.35, 1.3][stage] + [0.0, 0.0, 0.95, 0.75][stage] * (1.0 - exp(-since / 9.0)))
		if stage == 3 and not voice.playing:
			say("grind", 1.0, rng.randf_range(0.7, 0.9), Vector3(_face, 1.2, mid))
		return
	_heap.scale.y = lerpf(0.15, 1.0, smoothstep(0.05, 0.55, since))
	pour(_gush, lerpf(1.0, 0.42, smoothstep(2.0, 9.0, since)))
	_gush.scale.y = lerpf(1.35, 0.8, smoothstep(1.0, 8.0, since))
	spread(_wet, lerpf(2.0, 7.0, 1.0 - exp(-since / 2.6)))
	if since > 3.5:
		_spray.emitting = false
