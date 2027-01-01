class_name KvLampGlass
extends Node3D
## A lamp that a bullet hits (K-36): its glass bursts, sparks fly while there is power, the pieces fall and stay where they land.
## KvLamps makes it with the first lamp that breaks. All pieces of all lamps are one draw, and their fall is worked out in the shader.
##   KvLampGlass.hit(plan, from, to) → which lamps a bullet meets on its way. From the plan alone, so a server without a picture knows it too

## Lamp → [how near a bullet must come (m), half as long as it is along the lane, what it is]. A thumb can't aim at a bulb of 3 cm, so its shade counts.
const TARGETS := {1: [0.16, 0.0, "wire"], 3: [0.17, 0.0, "wire"], 4: [0.15, 0.0, "flame"], 6: [0.18, 0.0, "wire"], 9: [0.30, 0.22, "tube"], 10: [0.28, 0.0, "wire"],
	12: [0.13, 0.0, "wire"], 13: [0.11, 0.46, "tube"], 15: [0.11, 0.0, "flame"], 17: [0.13, 0.0, "wire"], 18: [0.20, 0.0, "wire"], 20: [0.18, 0.0, "wire"]}
const QUARTER := {"sodium": [0.33, 0.0, "wire"], "harbour": [0.21, 0.0, "wire"], "lantern": [0.20, 0.0, "wire"]}      ## the street lamps of the port quarter, by their kind (K-37)
const PIECES: Array[int] = [12, 20, 32]           ## Low, Middle, High
const MOST := 32                         ## lamps that can break in one night: 12 in the lane, 20 in the quarter. As in kv_lamp_shards.gdshader
const FALL := 9.8
const SPITS := [0.35, 0.9, 1.25, 2.4]             ## s after it: the bare wire still spits

var clock := 0.0
var shards: MultiMeshInstance3D
var falls := {}                          ## lamp → [[where from, first speed, how long], …]
var _each := 0
var _n := {}                             ## lamp → its place in the draw
var _began := PackedFloat32Array()
var _quiet_at := 0.0
var _spits: Array = []                   ## [when, where]
var _lands: Array = []                   ## [when, where]
var _sparks: Array[CPUParticles3D] = []
var _puff: CPUParticles3D
var _voices: Array[AudioStreamPlayer3D] = []
var _voice := 0


## How a lamp can be hit. Empty: not at all.
static func target(l: Dictionary) -> Array:
	return QUARTER.get(l.kind, []) if int(l.n) >= KvQuarterLamps.FROM else TARGETS.get(int(l.n), [])


## Numbers of all lamps of this night that can be hit.
static func all(plan: KvLanePlan) -> Array[int]:
	var out: Array[int] = []
	for l in KvLamps.table(plan):
		if not target(l).is_empty():
			out.append(int(l.n))
	return out


## The lamp with this number.
static func lamp(plan: KvLanePlan, n: int) -> Dictionary:
	var list := KvLamps.table(plan)
	return list[n - 1] if n < KvQuarterLamps.FROM else list[KvLamps.PLACE.size() + KvLamps.MORE.size() + (n - KvQuarterLamps.FROM if n < KvTownLamps.FROM else KvQuarterPlan.data().lamps.size() + n - KvTownLamps.FROM)]


## Where the glass is.
static func middle(plan: KvLanePlan, n: int) -> Vector3:
	var at: Vector3 = lamp(plan, n).at
	if n == 9:                                                        # a ring of tube round a sign: the light is before it
		return Vector3(at.x, plan.plot("N5").floor + 2.5, signf(at.z) * (KvLanePlan.HALF - 0.07))
	return at


## Lamps that a bullet from here to there goes through, the first first. `moved`: lamp → how far the wind has it now.
## `loose`: who doesn't know the wind (a server) lets it come this much nearer or farther.
static func hit(plan: KvLanePlan, from: Vector3, to: Vector3, moved := {}, loose := 0.0) -> Array[int]:
	var out: Array[int] = []
	var far := {}
	var way := to - from
	for l in KvLamps.table(plan):
		var n: int = l.n
		var t := target(l)
		if t.is_empty() or n >= KvQuarterLamps.FROM and _beside(l.at, from, way) > 1.0:
			continue
		var p: Vector3 = middle(plan, n) + moved.get(n, Vector3.ZERO)
		var c := Geometry3D.get_closest_points_between_segments(from, to, p - Vector3(t[1] + 0.001, 0, 0), p + Vector3(t[1] + 0.001, 0, 0))
		if c[0].distance_to(c[1]) <= t[0] + (loose if KvLampLook.HANGS.has(n) else 0.0):
			far[n] = from.distance_to(c[0])
			out.append(n)
	out.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b])
	return out


## m from a point to a line, cheap.
static func _beside(p: Vector3, from: Vector3, way: Vector3) -> float:
	return (p - from).cross(way).length() / maxf(way.length(), 0.001)


func _init() -> void:
	name = "Glass"
	_each = PIECES[clampi(Graphics.tier, 0, 2)]
	_began.resize(MOST)
	_began.fill(-99.0)
	shards = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _shard()
	mm.instance_count = _each * TARGETS.size()
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-40, -5, -30), Vector3(190, 50, 270)) if not KvGroundPlan.wanted else AABB(Vector3(-900, -20, -900), Vector3(1800, 200, 1800))
	shards.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://game/kv/light/kv_lamp_shards.gdshader")
	KvFog.join(m)
	shards.material_override = m
	shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shards.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(shards)


## With the port quarter there are more lamps that can break.
func room_for(many: int) -> void:
	shards.multimesh.instance_count = _each * mini(many, MOST)


func _ready() -> void:
	KvRuinSounds.make()
	for i in 4:
		var v := AudioStreamPlayer3D.new()
		v.bus = KvSound.REST
		v.unit_size = 7.0
		v.max_distance = 45.0
		add_child(v)
		_voices.append(v)
	for i in 3:
		_sparks.append(_emitter(14, 0.42, KvCoverShapes.spark(), KvCoverShapes.glow()))
	_puff = _emitter(6, 1.5, QuadMesh.new(), KvCoverShapes.dust())


## It bursts. `at` where it hangs now, `way` where the bullet goes, `live`: there was power on it. `quiet`: long ago, only the pieces lie there.
func burst(n: int, at: Vector3, way: Vector3, plan: KvLanePlan, live: bool, quiet: bool) -> void:
	if not _n.has(n):
		_n[n] = _n.size() if _n.size() < mini(MOST, shards.multimesh.instance_count / _each) else _oldest(n)
	_began[_n[n]] = clock - (60.0 if quiet else 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 77 + n
	var t := target(lamp(plan, n))
	var mm := shards.multimesh
	mm.visible_instance_count = _n.size() * _each
	var last := 0.0
	falls[n] = []
	for i in _each:
		var from := at + Vector3(r.randf_range(-t[1], t[1]), r.randf_range(-0.05, 0.05), r.randf_range(-0.05, 0.05)) + (Vector3(0, r.randf_range(-0.4, 0.4), 0) if n == 9 else Vector3.ZERO)
		var v := way * r.randf_range(0.3, 2.4) + Vector3(r.randf_range(-1.0, 1.0), r.randf_range(-0.4, 1.3), r.randf_range(-1.0, 1.0)) * 0.9
		var end := _land(plan, from, v)
		falls[n].append([from, end[0], end[1]])
		var s := r.randf_range(0.012, 0.030) * (1.5 if n in [3, 10, 18] or n >= KvQuarterLamps.FROM else 1.0)
		var lies := Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3(s, s, s * r.randf_range(0.5, 1.0)))
		mm.set_instance_transform(_n[n] * _each + i, Transform3D(lies, from))
		mm.set_instance_color(_n[n] * _each + i, Color(end[0].x, end[0].y, end[0].z, _n[n]))
		mm.set_instance_custom_data(_n[n] * _each + i, Color(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(9.0, 26.0), end[1]))
		last = maxf(last, end[1])
	var m: ShaderMaterial = shards.material_override
	m.set_shader_parameter("began", _began)
	m.set_shader_parameter("clock", clock)
	if quiet:
		return
	_quiet_at = maxf(_quiet_at, clock + last + 0.1)
	set_process(true)
	_lands.append([clock + last * 0.72, at - Vector3.UP * 0.5 * FALL * last * last * 0.5])
	_say("bulb", at, 2.0, 1.0 if n != 10 and n < KvQuarterLamps.FROM else 0.72)
	if live:
		_blow(_sparks[n % _sparks.size()], at, (way + Vector3.UP * 0.4).normalized(), Color(1.0, 0.80, 0.48), 14)
		for s: float in SPITS.slice(0, 2 + n % 3):
			_spits.append([clock + s, at + Vector3(0, 0.05, 0)])
			_quiet_at = maxf(_quiet_at, clock + s + 0.1)
	if t[2] == "flame" and _puff:
		_blow(_puff, at, Vector3.UP, Color(0.30, 0.31, 0.32, 0.30), 6)


## More lamps than room: the pieces that lie there longest go.
func _oldest(n: int) -> int:
	var old: int = _n.keys()[0]
	for k: int in _n:
		if _began[_n[k]] < _began[_n[old]]:
			old = k
	var at: int = _n[old]
	_n.erase(old)
	falls.erase(old)
	return at


## [its speed at the start, when it lands]: it stays between the walls and lies on the stones, not in them.
static func _land(plan: KvLanePlan, from: Vector3, v: Vector3) -> Array:
	if plan.wide and KvGroundPlan.beyond(from.x, from.z):
		return _land_town(from, v)
	if from.z > KvLanePlan.SOUTH_END:
		return _land_quarter(plan, from, v)
	var wide := KvLanePlan.HALF - 0.05
	var s := 0.8
	for k in 3:
		var p := from + v * s
		if from.x < 41.0 or from.x > 52.0 or from.z > -KvLanePlan.HALF:   # not over the court: there is room on that side
			v.z = (clampf(p.z, -wide, wide) - from.z) / s
			p.z = from.z + v.z * s
		var down := maxf(from.y - plan.level(p.x, p.z) - 0.006, 0.05)
		s = (v.y + sqrt(v.y * v.y + 2.0 * FALL * down)) / FALL
	var end := from + v * s
	if from.x < 41.0 or from.x > 52.0 or from.z > -KvLanePlan.HALF:
		v.z = (clampf(end.z, -wide, wide) - from.z) / s
	v.y = (plan.level(end.x, from.z + v.z * s) + 0.006 - from.y) / s + 0.5 * FALL * s
	return [v, s]


## In a street of the big island: on the floor below it.
static func _land_town(from: Vector3, v: Vector3) -> Array:
	var t := KvTowns.of(from.x, from.z)
	var q: Vector3 = (t.at as Transform3D).affine_inverse() * from if not t.is_empty() else Vector3(0, 3.0, 0)
	var down := maxf(q.y - (KvTowns.floor_below(t.kind, q) if not t.is_empty() else 0.0) - 0.006, 0.05)
	v.x *= 0.5
	v.z *= 0.5
	return [v, (v.y + sqrt(v.y * v.y + 2.0 * FALL * down)) / FALL]


## In the port quarter: whatever would fly into a house falls before it.
static func _land_quarter(plan: KvLanePlan, from: Vector3, v: Vector3) -> Array:
	var s := 1.0
	for k in 4:
		var p := from + v * s
		if not KvQuarterPlan.inside(p.x, p.z).is_empty() or KvQuarterPlan.closed(p.x, p.z):
			v.x *= 0.3
			v.z *= 0.3
			p = from + v * s
		s = (v.y + sqrt(v.y * v.y + 2.0 * FALL * maxf(from.y - plan.level(p.x, p.z) - 0.006, 0.05))) / FALL
	var end := from + v * s
	v.y = (plan.level(end.x, end.z) + 0.006 - from.y) / s + 0.5 * FALL * s
	return [v, s]


## All whole again: a new night in the same lane.
func sweep() -> void:
	_n.clear()
	falls.clear()
	_spits.clear()
	_lands.clear()
	shards.multimesh.visible_instance_count = 0


func _process(dt: float) -> void:
	clock += dt
	(shards.material_override as ShaderMaterial).set_shader_parameter("clock", clock)
	for q: Array in _spits.duplicate():
		if clock >= q[0]:
			_spits.erase(q)
			_blow(_sparks[int(clock * 7.0) % _sparks.size()], q[1], Vector3.DOWN, Color(0.75, 0.86, 1.0), 4)
			_say("spit", q[1], -10.0, 1.0)
	for q: Array in _lands.duplicate():
		if clock >= q[0]:
			_lands.erase(q)
			_say("tinkle", q[1], -9.0, 1.0)
	if clock > _quiet_at:
		set_process(false)


func _emitter(many: int, life: float, mesh: Mesh, m: Material) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = many
	p.lifetime = life
	p.mesh = mesh
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mesh is QuadMesh:                                             # the smoke of a wick
		(mesh as QuadMesh).size = Vector2(0.10, 0.10)
		p.spread = 10.0
		p.explosiveness = 0.2
		p.initial_velocity_min = 0.15
		p.initial_velocity_max = 0.35
		p.gravity = Vector3(0, 0.12, 0)
		p.scale_amount_curve = KvCoverShapes.grows()
		p.color_ramp = KvCoverShapes.goes()
		p.angle_max = 360.0
	else:
		p.spread = 70.0
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 4.5
		p.gravity = Vector3(0, -FALL, 0)
		p.particle_flag_align_y = true
	p.visible = false
	p.finished.connect(p.hide)
	add_child(p)
	return p


func _blow(p: CPUParticles3D, at: Vector3, out: Vector3, colour: Color, many: int) -> void:
	p.global_position = at
	p.direction = out
	p.color = colour
	p.amount = many
	p.visible = true
	p.restart()


func _say(what: String, at: Vector3, db: float, pitch: float) -> void:
	var s := KvRuinSounds.of(what)
	if s == null or not is_inside_tree() or _voices.is_empty():
		return
	var v := _voices[_voice]
	_voice = (_voice + 1) % _voices.size()
	v.stream = s
	v.global_position = at
	v.volume_db = db
	v.pitch_scale = pitch * randf_range(0.95, 1.06)
	v.play()


## A splinter 2 across, bent like the bulb it was, seen from both sides.
static func _shard() -> ArrayMesh:
	var b := KvBuild.new()
	var rim := [Vector3(-0.9, 0.0, -0.4), Vector3(0.1, 0.06, -1.0), Vector3(1.0, 0.0, -0.1), Vector3(0.2, 0.05, 0.9)]
	var top := Vector3(0, 0.30, 0)
	for k in rim.size():
		var a: Vector3 = rim[k]
		var c: Vector3 = rim[(k + 1) % rim.size()]
		var out := (c - top).cross(a - top).normalized()
		out *= signf(out.y)
		for p: Vector3 in [top, a, c]:
			b.corner(p, out, Color.WHITE)
	return b.mesh()
