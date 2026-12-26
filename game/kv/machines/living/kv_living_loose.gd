class_name KvLivingLoose
extends MeshInstance3D
## What leaves a Living gun for a moment (K-51). Whoever calls adds it to the world; it goes by itself. No lamp, no collision.
##   soul: its creature over the lane for 2 s, high enough that it hides nobody. size 1: a cloud 4 m wide; 6: over the water, when a night begins.
##   line: the thin bolt from its mouth to where the round went (the power Voice).

const SOUL_S := 2.0
const HIGH := 3.4                                        ## m over the ground: under it nobody is hidden
const LINE_S := 0.10
const LINE_M := 16.0

static var _cloud: ArrayMesh

const HOPS := 3.0
const FAR := 3.6                                         ## m the Tin Tiger comes along the lane

var lasts := SOUL_S
var _toy: KvNest
var _s := 0.0
var _seed := 0.0


static func soul(kind: String, at: Vector3, size := 1.0, design := 0) -> KvLivingLoose:
	var n := KvLivingLoose.new()
	if kind != "cloudburst":                                               # it hops along over the heads, as a wound-up toy hops over a table
		n._toy = KvNest.make(kind, design)
		n.add_child(n._toy)
		if kind == "kite_cutter":
			n._toy.alone()
		n.position = at
		n.scale = Vector3.ONE * size
		n._start()
		return n
	if _cloud == null:
		_cloud = _storm()
	n.mesh = _cloud
	n.material_override = KvLiving.air_material(kind, design)
	n.position = at
	n.scale = Vector3.ONE * size
	n._seed = fposmod(at.x * 3.7 + at.z * 1.3, 50.0)
	n._start()
	return n


static func line(kind: String, from: Vector3, to: Vector3, design := 0) -> KvLivingLoose:
	var n := KvLivingLoose.new()
	var way := from.direction_to(to)
	n.mesh = KvLiving.cards([[Vector3.ZERO, way if way != Vector3.ZERO else Vector3.FORWARD, minf(from.distance_to(to), LINE_M), 2.0]], AABB(Vector3.ONE * -LINE_M, Vector3.ONE * LINE_M * 2.0))
	n.material_override = KvLiving.air_material(kind, design)
	n.position = from
	n.lasts = LINE_S
	n._seed = fposmod(to.x * 3.7 + to.z * 1.3, 50.0)
	n._start()
	return n


func _start() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tell()


func _process(dt: float) -> void:
	_s += dt
	if _s >= lasts:
		queue_free()
	_tell()


func _tell() -> void:
	var u := clampf(_s / lasts, 0.0, 1.0)
	if lasts == LINE_S:
		set_instance_shader_parameter("life", Vector4(_seed + _s, 1.0, 0.0, 1.0 - u))
		return
	if _toy and _toy.soars:                                               # the kite: up steeply, one tight loop, and away over the roofs
		var w := TAU * smoothstep(0.30, 0.72, u)
		var at := Vector3((u - 0.5) * FAR + 0.75 * sin(w), HIGH + 1.0 + 1.3 * smoothstep(0.0, 0.3, u) + 0.75 * (1.0 - cos(w)) - 0.9 * smoothstep(0.24, 0.36, u) + 1.4 * smoothstep(0.75, 1.0, u), 0)
		_toy.position = at
		var big := 3.2 * smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.90, u)
		_toy.basis = (Basis(Vector3(0, 0, -1), Vector3(0.85, -0.53, 0), Vector3(-0.53, -0.85, 0)) * Basis(Vector3.UP, w + 0.25 * sin(_s * 9.0))).scaled(Vector3.ONE * maxf(big, 0.01))
		return
	if _toy and _toy.kind == "three_seventeen":                           # the tall clock stands in the air, its hands run back, then it is an hour ago
		var there := smoothstep(0.0, 0.14, u) * smoothstep(1.0, 0.90, u)
		_toy.position = Vector3(0, HIGH + 0.55 + 0.06 * sin(_s * 2.2), 0)
		_toy.basis = (Basis(Vector3.UP, -PI / 2.0 + 0.35 * sin(_s * 1.1)) * Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, -PI / 2.0)).scaled(Vector3.ONE * 1.7 * maxf(there, 0.01))
		_toy.opens(0.5 * smoothstep(0.10, 0.60, u) + 0.4 * smoothstep(0.66, 0.84, u))
		return
	if _toy:
		var hop := fposmod(u * HOPS, 1.0)
		var large := smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.92, u)
		var up := sin(PI * hop)
		_toy.position = Vector3((u - 0.5) * FAR, HIGH + 0.05 + 0.75 * up, 0)
		_toy.basis = (Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -0.35 * cos(PI * hop))).scaled(Vector3(1.0, 1.0 - 0.16 * exp(-up * 8.0), 1.0) * 1.7 * maxf(large, 0.01))
		_toy.opens(smoothstep(0.35, 0.8, up) * 0.6)                       # it snaps in the air
		return
	var there := smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.70, u)
	var strikes := 0.0                                                    # three bolts, the second the brightest
	for q: Array in [[0.24, 0.7], [0.44, 1.0], [0.62, 0.8]]:
		strikes = maxf(strikes, q[1] * exp(-maxf(u - q[0], 0.0) * 22.0) * float(u >= q[0]))
	set_instance_shader_parameter("life", Vector4(_seed + _s, 0.8, there, strikes if strikes > 0.03 else 0.0))


static func _storm() -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var all := []
	for i in 64:                                                          # flat below, heaped above
		var a := dice.randf() * TAU
		var r := sqrt(dice.randf())
		var p := Vector3(cos(a) * r * 1.7, HIGH + 0.60 + dice.randf() * 0.75 * (1.0 - r * r), sin(a) * r * 1.0)
		all.append([p, Vector3(p.x, 0.2, p.z).normalized(), dice.randf_range(1.0, 1.9) * (1.15 - 0.4 * r), 0.0])
	for i in 6:
		all.append([Vector3(dice.randf_range(-0.9, 0.9), HIGH + 0.45, dice.randf_range(-0.4, 0.4)), Vector3(dice.randf_range(-0.35, 0.35), -1.0, dice.randf_range(-0.2, 0.2)).normalized(), dice.randf_range(1.4, 2.4), 1.0])
	return KvLiving.cards(all, AABB(Vector3(-3, 0, -3), Vector3(6, 6, 6)))
