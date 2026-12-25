class_name KvQuay
extends Node3D
## What stands on the quay and hangs over the streets of the port quarter (K-37): two cranes, bollards, tyres, nets, wires,
## and the brick wall that ends the ground. Only looks: legs, bollards and heaps are blocks in tools/kv/quarter/plan.py.
##   quay.cranes[0].rotation.y = …    the upper part of a crane turns, its hook hangs from it (level 10)

const EDGE := -18.0
const IRON := Color(0.10, 0.115, 0.12, 0.55)
const PAINTED := Color(0.27, 0.40, 0.40, 0.5)            ## the blue-green of the port, half gone
const RUSTY := Color(0.30, 0.15, 0.09, 0.9)
const TYRE := Color(0.028, 0.028, 0.03, 0.85)
const STONE := Color(0.27, 0.265, 0.25, 0.8)
const ROPE := Color(0.42, 0.33, 0.20, 0.95)
const PIECE := 42.0                      ## m of quay in one mesh: the engine gives each only 8 lamps
const TOP := 7.6                         ## m, the platform of a crane
const JIB := 27.0
const LEAN := 0.98                       ## rad, how steep the jib stands

var lane: KvLane
var cranes: Array[Node3D] = []           ## their upper parts
var _red: StandardMaterial3D
var _b: KvBuild


func setup(lane_: KvLane) -> void:
	lane = lane_
	name = "Quay"
	_red = StandardMaterial3D.new()
	_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_red.albedo_color = Color.WHITE
	_red.vertex_color_use_as_albedo = true
	var d := KvQuarterPlan.data()
	var z := KvLanePlan.SOUTH_END
	while z < d.far[1]:
		_b = KvBuild.new()
		_edge(z, minf(z + PIECE, d.far[1]))
		for b in lane.plan.blocks:
			if b.group == "quay things" and b.lo.z >= z and b.lo.z < z + PIECE:
				match b.name:
					"bollard": _bollard(b)
					"net heap": _heap(b)
					"net post": _net(b)
		_put("quay %d" % int(z))
		z += PIECE
	for c: Array in d.cranes:
		_b = KvBuild.new()
		_portal(c[0], c[1], c[2])
		_put("portal")
		cranes.append(_upper(Vector3((c[0] + c[1]) * 0.5, _y() + TOP, c[2]), c[3]))
	for half in 2:
		_b = KvBuild.new()
		_over_the_streets(half)
		_put("wires %d" % half).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall()


## The red lamps on the cranes and the light in their cabins hang on the city's wire.
func shine(power: float) -> void:
	_red.albedo_color = Color(0.08, 0.08, 0.08).lerp(Color.WHITE * 2.2, power)


func _y() -> float:
	return lane.plan.data.foot


func _put(n: String, to: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = _b.mesh()
	m.material_override = KvThings.material()
	m.set_instance_shader_parameter("dust", 0.05)
	m.set_instance_shader_parameter("wet", 0.9)
	to.add_child(m)
	return m


# ---------------------------------------------------------------- the quay

func _edge(z0: float, z1: float) -> void:
	var y := _y()
	_b.uv2 = Vector2(KvBuild.MATT, 0)
	var z := z0
	var k := 0
	while z < z1 - 0.1:                                       # the kerb of big stones that every quay has
		var long := minf(1.9, z1 - z)
		_b.box(KvBuild.at(Vector3(EDGE + 0.31, y - 0.18, z + long * 0.5)), Vector3(0.66, 0.41 + 0.006 * (k % 3), long - 0.025), STONE.lightened(0.05 * (k * 7 % 4)))
		z += long
		k += 1
	_b.uv2 = Vector2(KvBuild.METAL, 0)
	for x: float in [KvQuarterPlan.data().cranes[0][0], KvQuarterPlan.data().cranes[0][1]]:      # the rails of the cranes, sunk into the stones
		_b.box(KvBuild.at(Vector3(x, y - 0.02, (z0 + z1) * 0.5)), Vector3(0.24, 0.046, z1 - z0), Color(0.035, 0.035, 0.04, 0.9))
		_b.box(KvBuild.at(Vector3(x, y - 0.01, (z0 + z1) * 0.5)), Vector3(0.07, 0.05, z1 - z0), Color(0.24, 0.23, 0.22, 0.35))
	z = ceilf(z0 / 7.0) * 7.0
	while z < z1:
		if int(z / 7.0) % 3 == 1:                               # an iron ladder down to the water
			_b.uv2 = Vector2(KvBuild.RUST, 0)
			for s: float in [-0.2, 0.2]:
				_b.rod([Vector3(EDGE + 0.28, y + 0.035, z + s), Vector3(EDGE - 0.09, y + 0.035, z + s), Vector3(EDGE - 0.09, y - 2.6, z + s)], 0.022, RUSTY, 5)
			for i in 9:
				_b.rod([Vector3(EDGE - 0.09, y - 0.22 - 0.28 * i, z - 0.2), Vector3(EDGE - 0.09, y - 0.22 - 0.28 * i, z + 0.2)], 0.013, RUSTY, 4)
		else:                                                   # a lorry tyre on a chain, so that no boat scrapes
			_b.uv2 = Vector2(KvBuild.MATT, 0)
			var c := Vector3(EDGE - 0.14, y - 0.95, z)
			var ring := []
			for i in 15:
				ring.append(c + Vector3(0, cos(TAU * i / 14.0), sin(TAU * i / 14.0)) * 0.40)
			_b.rod(ring, 0.13, TYRE, 7)
			_b.uv2 = Vector2(KvBuild.RUST, 0)
			for s: float in [-0.16, 0.16]:
				_b.rod([c + Vector3(0, 0.36, s), Vector3(EDGE - 0.04, y + 0.03, z + s), Vector3(EDGE + 0.35, y + 0.03, z + s)], 0.014, RUSTY, 4)
		z += 7.0


## Two iron heads on one foot, and round every second one a rope that goes over the edge.
func _bollard(b: KvLanePlan.Block) -> void:
	var c := Vector3((b.lo.x + b.hi.x) * 0.5, b.lo.y, (b.lo.z + b.hi.z) * 0.5)
	c.y = _y()
	_b.uv2 = Vector2(KvBuild.METAL, 0)
	_b.box(KvBuild.at(c + Vector3(0, 0.03, 0)), Vector3(0.44, 0.07, 1.06), IRON)
	for s: float in [-0.3, 0.3]:
		_b.turned(KvBuild.at(c + Vector3(0, 0.06, s)), [[0.0, 0.50], [0.10, 0.49], [0.17, 0.44], [0.175, 0.40], [0.13, 0.35], [0.115, 0.28], [0.125, 0.08], [0.17, 0.0]], IRON.lightened(0.06), 12)
		for k in 2:
			_b.turned(KvBuild.at(c + Vector3(0.17 if k else -0.17, 0.06, s * 1.5)), [[0.0, 0.03], [0.022, 0.025], [0.026, 0.0]], RUSTY, 6)
	if int(c.z / 13.0) % 2 == 0:
		_b.uv2 = Vector2(KvBuild.CLOTH, 2)
		for k in 4:                                             # in an eight round both
			var eight := []
			for i in 25:
				var t := TAU * i / 24.0
				eight.append(c + Vector3(sin(2.0 * t) * 0.18, 0.17 + 0.052 * k + 0.012 * sin(t * 3.0), sin(t) * 0.44))
			_b.rod(eight, 0.027, ROPE.darkened(0.08 * (k % 2)), 5)
		_b.rod([c + Vector3(-0.12, 0.20, 0.42), c + Vector3(-0.45, 0.06, 0.9), Vector3(EDGE - 0.03, _y() + 0.06, c.z + 1.4), Vector3(EDGE - 0.10, _y() - 1.0, c.z + 1.6), Vector3(EDGE - 0.6, _y() - 2.5, c.z + 2.4)], 0.027, ROPE, 5)


## Nets thrown on each other, with their floats.
func _heap(b: KvLanePlan.Block) -> void:
	var c := Vector3((b.lo.x + b.hi.x) * 0.5, _y(), (b.lo.z + b.hi.z) * 0.5)
	var half := Vector2(b.hi.x - b.lo.x, b.hi.z - b.lo.z) * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c)
	var colour: Color = [Color(0.10, 0.24, 0.21, 0.95), Color(0.24, 0.12, 0.07, 0.95), Color(0.10, 0.16, 0.27, 0.95)][rng.randi() % 3]
	_b.uv2 = Vector2(KvBuild.WOVEN, 2)
	var high := b.hi.y - _y()
	_b.turned(Transform3D(Basis.from_scale(Vector3(half.x, 1, half.y)), c), [[0.0, high * 0.86], [0.35, high * 0.82], [0.62, high * 0.62], [0.82, high * 0.34], [0.93, 0.06], [0.97, 0.0]], colour, 16)
	_b.uv2 = Vector2(KvBuild.CLOTH, 2)
	for k in 26:                                              # folds: loops of net that lie over each other
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.75
		var line := []
		for i in 8:
			var q := a + i * 0.16 + 0.1 * sin(i * 1.7 + k)
			var s := clampf(r + 0.10 * sin(i * 0.9 + k * 2.0), 0.05, 0.96)
			line.append(c + Vector3(cos(q) * s * half.x, high * (0.90 - 0.80 * s * s) + 0.03, sin(q) * s * half.y))
		_b.rod(line, 0.018 + 0.014 * rng.randf(), colour.lightened(0.16 * rng.randf()), 4)
	_b.uv2 = Vector2(KvBuild.PAINT, 0)
	for k in 11:
		var a := rng.randf() * TAU
		var r := 0.25 + 0.6 * rng.randf()
		var p := c + Vector3(cos(a) * r * half.x, high * (0.90 - 0.80 * r * r) + 0.05, sin(a) * r * half.y)
		_b.turned(Transform3D(Basis(Vector3(1, 0, 0), rng.randf() * PI) * Basis(Vector3.FORWARD, 1.2), p), [[0.0, 0.055], [0.04, 0.045], [0.055, 0.0], [0.04, -0.045], [0.0, -0.055]], [Color(0.62, 0.24, 0.06, 0.6), Color(0.72, 0.69, 0.6, 0.6)][k % 3 / 2], 7)


## Between this post and the next one a net hangs to dry.
func _net(b: KvLanePlan.Block) -> void:
	var y := _y()
	var p := Vector3((b.lo.x + b.hi.x) * 0.5, y, (b.lo.z + b.hi.z) * 0.5)
	_b.uv2 = Vector2(KvBuild.WOOD, 0)
	_b.rod([p, p + Vector3(0.03, b.hi.y - y, 0)], 0.055, Color(0.20, 0.16, 0.12, 0.85), 7)
	var other: KvLanePlan.Block = null
	for q in lane.plan.blocks:
		if q.name == "net post" and q.lo.z > b.lo.z + 0.5 and q.lo.z < b.lo.z + 4.0:
			other = q
	if other == null:
		return
	var e := Vector3((other.lo.x + other.hi.x) * 0.5, y, (other.lo.z + other.hi.z) * 0.5)
	var high := b.hi.y - y - 0.08
	var wide := e.z - p.z
	_b.rod([p + Vector3(0.03, high, 0), e + Vector3(0.03, high, 0)], 0.022, Color(0.22, 0.18, 0.13, 0.85), 5)
	var colour := Color(0.12, 0.27, 0.24, 0.95) if int(p.z) % 2 else Color(0.28, 0.17, 0.10, 0.95)
	var hangs := func(u: float, v: float) -> Vector3:          # u along, v down: it bulges and its foot is uneven
		var low := high - 0.35 - 0.22 * sin(u * 2.3 + p.z)
		return Vector3(p.x + 0.06 + 0.16 * sin(v * PI) * sin(u * 3.1 + 1.0), y + high - v * low - 0.10 * v * absf(sin(u * PI / 0.7)), p.z + u)
	_b.uv2 = Vector2(KvBuild.CLOTH, 2)
	var step := 0.13
	var n := int((wide + high) / step)
	for way: float in [1.0, -1.0]:
		for k in n:
			var line := []
			for i in 9:
				var v := i / 8.0
				var u := (k * step - high * (1.0 - v)) if way > 0 else (k * step - high * v)
				if u >= 0.0 and u <= wide:
					line.append(hangs.call(u, v))
			if line.size() > 1:
				_b.rod(line, 0.0045, colour, 3)
	var foot := []
	for i in 13:
		foot.append(hangs.call(wide * i / 12.0, 1.0))
	_b.rod(foot, 0.013, ROPE, 4)
	_b.uv2 = Vector2(KvBuild.PAINT, 0)
	for i in range(1, 12, 2):
		_b.turned(KvBuild.at(foot[i]), [[0.0, 0.05], [0.04, 0.03], [0.045, -0.03], [0.0, -0.05]], Color(0.62, 0.24, 0.06, 0.6), 7)


# ---------------------------------------------------------------- the cranes

## Four legs on wheels, a frame over the quay, a stair, and the platform.
func _portal(x0: float, x1: float, z: float) -> void:
	var y := _y()
	for x: float in [x0, x1]:
		for s: float in [-4.5, 4.5]:
			_b.uv2 = Vector2(KvBuild.METAL, 0)
			_b.box(KvBuild.at(Vector3(x, y + 0.56, z + s)), Vector3(0.46, 0.5, 1.7), IRON)
			for k: float in [-0.5, 0.5]:
				_b.turned(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x, y + 0.27, z + s + k)), [[0.0, 0.10], [0.27, 0.10], [0.27, 0.05], [0.23, 0.05], [0.23, -0.05], [0.27, -0.05], [0.27, -0.10], [0.0, -0.10]], RUSTY, 14)
			_b.uv2 = Vector2(KvBuild.RUST, 0)
			var foot := Vector3(x, y + 0.8, z + s)
			var head := Vector3(x, y + TOP - 0.7, z + s * 0.62)
			_beam(foot, head, 0.42, PAINTED)
	_b.uv2 = Vector2(KvBuild.RUST, 0)
	for s: float in [-2.8, 2.8]:
		_beam(Vector3(x0 - 0.3, y + TOP - 0.4, z + s), Vector3(x1 + 0.3, y + TOP - 0.4, z + s), 0.62, PAINTED)
	for x: float in [x0, x1]:
		_beam(Vector3(x, y + TOP - 0.4, z - 2.8), Vector3(x, y + TOP - 0.4, z + 2.8), 0.5, PAINTED)
		_beam(Vector3(x, y + 4.3, z - 3.65), Vector3(x, y + 4.3, z + 3.65), 0.22, PAINTED)
		for s: float in [-1.0, 1.0]:
			_b.rod([Vector3(x, y + 4.3, z), Vector3(x, y + TOP - 0.7, z + 2.8 * s)], 0.07, PAINTED, 5)
	var mid := (x0 + x1) * 0.5
	for s: float in [-1.0, 1.0]:                               # slanting stays between leg and frame
		for x: float in [x0, x1]:
			var to := x + (3.0 if x == x0 else -3.0)
			_b.rod([Vector3(x, y + 4.6, z + s * 3.6), Vector3(to, y + TOP - 0.65, z + s * 2.8)], 0.09, PAINTED, 6)
	_b.box(KvBuild.at(Vector3(mid, y + TOP - 0.06, z)), Vector3(4.6, 0.06, 5.6), PAINTED.darkened(0.3))
	_b.turned(KvBuild.at(Vector3(mid, y + TOP - 0.02, z)), [[0.0, 0.32], [1.5, 0.32], [1.5, 0.0]], IRON, 24)
	for i in 20:                                              # a ladder at the leg away from the water
		_b.rod([Vector3(x1 + 0.30, y + 2.3 + 0.26 * i, z + 3.7 - 0.09 * i), Vector3(x1 + 0.30, y + 2.3 + 0.26 * i, z + 4.1 - 0.09 * i)], 0.012, IRON, 4)
	for s: float in [3.7, 4.1]:
		_b.rod([Vector3(x1 + 0.30, y + 2.1, z + s + 0.07), Vector3(x1 + 0.30, y + TOP, z + s - 1.8)], 0.02, IRON, 5)
	for s: float in [-2.75, 2.75]:                            # a rail round the platform
		for h: float in [0.5, 1.0]:
			_b.rod([Vector3(mid - 2.3, y + TOP + h, z + s), Vector3(mid + 2.3, y + TOP + h, z + s)], 0.018, IRON, 4)
		for k in 5:
			_b.rod([Vector3(mid - 2.3 + 1.15 * k, y + TOP, z + s), Vector3(mid - 2.3 + 1.15 * k, y + TOP + 1.0, z + s)], 0.018, IRON, 4)


func _beam(a: Vector3, b: Vector3, wide: float, c: Color) -> void:
	var w := (b - a).normalized()
	var side := w.cross(Vector3.UP if absf(w.y) < 0.9 else Vector3.RIGHT).normalized()
	_b.box(Transform3D(Basis(side, w.cross(side), w), (a + b) * 0.5), Vector3(wide, wide, a.distance_to(b)), c)


## What turns: engine house with the driver's window, the weight behind, the jib out to -X, its ropes and the hook.
func _upper(at: Vector3, turn: float) -> Node3D:
	var n := Node3D.new()
	n.name = "crane %d" % cranes.size()
	n.position = at
	n.rotation.y = turn
	add_child(n)
	_b = KvBuild.new()
	_b.uv2 = Vector2(KvBuild.RUST, 0)
	_b.box(KvBuild.at(Vector3(0.9, 0.52, 0)), Vector3(6.2, 0.36, 2.7), IRON)
	_b.box(KvBuild.at(Vector3(1.6, 1.95, 0)), Vector3(4.2, 2.5, 2.5), PAINTED.lightened(0.08))
	for k in 9:                                               # sheets with standing seams
		for s: float in [-1.265, 1.265]:
			_b.box(KvBuild.at(Vector3(-0.4 + 0.5 * k, 1.95, s)), Vector3(0.045, 2.46, 0.05), PAINTED)
	_b.box(Transform3D(Basis(Vector3.FORWARD, 0.05), Vector3(1.6, 3.26, 0)), Vector3(4.6, 0.08, 2.9), RUSTY)
	_b.uv2 = Vector2(KvBuild.MATT, 0)
	_b.box(KvBuild.at(Vector3(4.2, 1.1, 0)), Vector3(1.0, 1.6, 2.5), STONE.darkened(0.25))      # concrete against the load
	_b.uv2 = Vector2(KvBuild.RUST, 0)
	_b.box(KvBuild.at(Vector3(-1.25, 1.75, -0.85)), Vector3(1.4, 2.1, 1.3), PAINTED.lightened(0.14))      # the driver sits here
	_b.uv2 = Vector2(KvBuild.PAINT, 0)
	_b.box(KvBuild.at(Vector3(-1.96, 2.05, -0.85)), Vector3(0.03, 1.1, 1.1), Color(0.03, 0.045, 0.05, 0.12))
	_b.box(KvBuild.at(Vector3(-1.25, 2.05, -1.51)), Vector3(1.1, 0.9, 0.03), Color(0.03, 0.045, 0.05, 0.12))
	_b.uv2 = Vector2(KvBuild.RUST, 0)
	var foot := Vector3(-1.5, 0.9, 0.45)
	var way := Vector3(-cos(LEAN), sin(LEAN), 0)
	var up := Vector3(sin(LEAN), cos(LEAN), 0)
	var tip := foot + way * JIB
	var chord := func(s: float, t: float, u: float) -> Vector3:      # four lines that come together at both ends
		var w := 0.62 * minf(1.0, minf(t / 0.16 * 0.75 + 0.25, (1.0 - t) / 0.55 * 0.8 + 0.2))
		return foot + way * JIB * t + Vector3(0, 0, s * w) + up * (u * w)
	for s: float in [-1.0, 1.0]:
		for u: float in [-1.0, 1.0]:
			_b.rod([chord.call(s, 0.0, u), chord.call(s, 0.16, u), chord.call(s, 0.45, u), chord.call(s, 1.0, u)], 0.055, PAINTED, 5)
	var steps := 24
	for i in steps:
		var a := float(i) / steps
		var b := float(i + 1) / steps
		var f := 1.0 if i % 2 else -1.0
		for s: float in [-1.0, 1.0]:
			_b.rod([chord.call(s, a, f), chord.call(s, b, -f)], 0.024, PAINTED.lightened(0.05), 4)
			_b.rod([chord.call(f, a, s), chord.call(-f, b, s)], 0.024, PAINTED.lightened(0.05), 4)
	var mast := Vector3(1.3, 7.2, 0)                           # the frame over which the ropes of the jib run
	for s: float in [-0.9, 0.9]:
		_b.rod([Vector3(-0.4, 3.2, s), mast + Vector3(0, 0, s * 0.3)], 0.08, PAINTED, 6)
		_b.rod([Vector3(3.6, 3.2, s), mast + Vector3(0, 0, s * 0.3)], 0.08, PAINTED, 6)
		_b.uv2 = Vector2(KvBuild.METAL, 0)
		_b.rod([mast + Vector3(0, 0, s * 0.25), chord.call(signf(s), 0.93, 1.0)], 0.014, IRON, 3)
		_b.rod([Vector3(3.4, 3.2, s * 0.4), mast + Vector3(0, 0, s * 0.25)], 0.014, IRON, 3)
		_b.uv2 = Vector2(KvBuild.RUST, 0)
	_b.turned(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), tip), [[0.0, 0.09], [0.36, 0.09], [0.31, 0.0], [0.36, -0.09], [0.0, -0.09]], IRON, 14)
	var hook := tip + Vector3(-0.3, -15.0, 0)
	_b.uv2 = Vector2(KvBuild.METAL, 0)
	for s: float in [-0.07, 0.07]:
		_b.rod([tip + Vector3(-0.3, 0, s), hook + Vector3(0, 0.6, s)], 0.012, IRON, 3)
	_b.rod([mast + Vector3(0, 0.1, 0), tip + Vector3(0, 0.3, 0)], 0.012, IRON, 3)
	_b.box(KvBuild.at(hook + Vector3(0, 0.35, 0)), Vector3(0.34, 0.62, 0.26), Color(0.42, 0.30, 0.05, 0.6))
	var bend := []
	for i in 11:
		bend.append(hook + Vector3(sin(i * 0.46) * 0.2, -0.2 - 0.2 * (1.0 - cos(i * 0.46)), 0))
	_b.rod([hook + Vector3(0, 0.05, 0)] + bend, 0.045, IRON, 6)
	_put("upper", n)
	var lamps := KvBuild.new()
	for p: Vector3 in [tip + Vector3(0, 0.55, 0), foot + way * JIB * 0.5 + up * 0.8, mast + Vector3(0, 0.35, 0)]:
		lamps.turned(KvBuild.at(p), [[0.0, 0.16], [0.12, 0.11], [0.15, 0.0], [0.10, -0.12], [0.0, -0.13]], Color(0.9, 0.06, 0.03), 8)
	lamps.box(KvBuild.at(Vector3(-1.975, 2.05, -0.85)), Vector3(0.02, 0.98, 0.98), Color(0.62, 0.36, 0.12))      # somebody left the light on up there
	lamps.box(KvBuild.at(Vector3(-1.25, 2.05, -1.525)), Vector3(0.98, 0.78, 0.02), Color(0.50, 0.28, 0.09))
	var m := MeshInstance3D.new()
	m.mesh = lamps.mesh()
	m.material_override = _red
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(m)
	return n


# ---------------------------------------------------------------- between the houses

## Wires from house to house, thin and thick, some with a tangle where three meet, and the iron lids and grates in the stones.
func _over_the_streets(half: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 37 + half
	var black := Color(0.02, 0.02, 0.022, 0.6)
	var x := 30.0 + 38.0 * half
	while x < 66.0 + 34.0 * half:
		for street: Array in [["R", 75.4, "T", 80.6], ["B", 33.6, "M", 41.4]]:
			var u := x + rng.randf_range(-1.5, 1.5)
			var a := _house_at(street[0], u)
			var v := clampf(u + rng.randf_range(-7.0, 7.0), 30.0, 100.0)
			var b := _house_at(street[2], v)
			if a.is_empty() or b.is_empty():
				continue
			var ya := KvQuarterPlan.floor_of(lane.plan, a) + minf(a.floors * 3.0 - 0.5, 5.6)
			var yb := KvQuarterPlan.floor_of(lane.plan, b) + minf(b.floors * 3.0 - 0.5, 5.6)
			_b.uv2 = Vector2(KvBuild.MATT, 0)
			for k in 1 + rng.randi() % 3:
				_b.rod(KvBuild.hang(Vector3(u + 0.05 * k, ya + 0.08 * k, street[1]), Vector3(v + 0.12 * k, yb + 0.05 * k, street[3]), rng.randf_range(0.10, 0.45), 8), rng.randf_range(0.006, 0.013), black, 3)
			_b.uv2 = Vector2(KvBuild.METAL, 0)
			for e: Vector3 in [Vector3(u, ya, street[1]), Vector3(v, yb, street[3])]:
				_b.box(KvBuild.at(e), Vector3(0.10, 0.22, 0.10), IRON)
		x += 5.5
	x = 8.0 + 48.0 * half
	while x < 56.0 + 48.0 * half:
		var y := KvQuarterPlan.height(lane.plan, x)
		_b.uv2 = Vector2(KvBuild.METAL, 0)
		var tilt := Basis(Vector3.BACK, atan(lane.plan.data.slope))
		_b.turned(Transform3D(tilt, Vector3(x, y, 78.0)), [[0.0, 0.012], [0.31, 0.012], [0.33, 0.004], [0.36, 0.0]], IRON, 20)      # a lid over the drain
		for r: float in [0.1, 0.2, 0.28]:
			_b.turned(Transform3D(tilt, Vector3(x, y, 78.0)), [[r - 0.012, 0.019], [r + 0.012, 0.019], [r + 0.016, 0.012]], IRON.lightened(0.1), 20)
		for z: float in [75.75, 80.25]:                        # grates where the street meets the houses
			var g := Transform3D(tilt, Vector3(x + 5.0, KvQuarterPlan.height(lane.plan, x + 5.0) + 0.006, z))
			_b.box(g, Vector3(0.62, 0.012, 0.34), Color(0.015, 0.015, 0.018, 0.9))
			for k in 9:
				_b.box(g * KvBuild.at(Vector3(-0.27 + 0.0675 * k, 0.008, 0)), Vector3(0.028, 0.014, 0.32), IRON)
		x += 12.0


func _house_at(row: String, x: float) -> Dictionary:
	for p: Dictionary in KvQuarterPlan.data().plots:
		if p.kind == "house" and p.id[0] == row and p.x0 + 0.4 < x and p.x1 - 0.4 > x:
			return p
	return {}


## The backs of the godowns that close the ground: piers, a ledge, windows bricked up long ago.
func _wall() -> void:
	var walls := lane.plan.blocks.filter(func(b: KvLanePlan.Block) -> bool: return b.name == "quarter wall")
	for w: KvLanePlan.Block in walls:
		var along_x := w.hi.x - w.lo.x > w.hi.z - w.lo.z
		var from := w.lo.x if along_x else w.lo.z
		var to := w.hi.x if along_x else w.hi.z
		var face := w.lo.z if along_x else w.lo.x                 # both look towards the small numbers
		var parts := ceili((to - from) / 72.0)
		for k in parts:
			var a := lerpf(from, to, float(k) / parts)
			var b := lerpf(from, to, float(k + 1) / parts)
			var list := []
			var add := func(n: String, u0: float, u1: float, y0: float, y1: float, out: float, deep := 0.0) -> void:
				var q := KvLanePlan.Block.new()
				q.name = n
				q.group = "quarter wall"
				q.lo = Vector3(u0, y0, face - out) if along_x else Vector3(face - out, y0, u0)
				q.hi = Vector3(u1, y1, face + deep) if along_x else Vector3(face + deep, y1, u1)
				list.append(q)
			var step := (b - a) / roundf((b - a) / 6.0)
			add.call("quarter wall", a, b, w.lo.y, w.hi.y, 0.0, 0.4)
			add.call("ledge", a, b, w.hi.y, w.hi.y + 0.16, 0.22, 0.6)
			add.call("ledge", a, b, 7.3, 7.42, 0.10)
			for i in roundi((b - a) / step):
				var u := a + step * i
				add.call("quarter wall", u, u + 0.8, w.lo.y, w.hi.y - 0.3, 0.20)
				for h: float in [4.3, 8.6]:
					if (i * 5 + int(h) + k) % 7 == 0:
						continue
					add.call("closed", u + 2.5, u + 3.9, h, h + 1.9, 0.03)
					add.call("ledge", u + 2.35, u + 4.05, h - 0.12, h, 0.12)
					add.call("ledge", u + 2.35, u + 4.05, h + 1.9, h + 2.12, 0.05)
			var m := MeshInstance3D.new()
			m.name = "wall"
			m.mesh = lane.dress.mesh(list)
			add_child(m)
