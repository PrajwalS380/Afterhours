class_name KvLastHall
extends Node3D
## The last shelter of the lane (chapter 58, S-05): the godown at the upper end. When the bell rings, a beam of light
## stands above its roof and a row of lamps comes out over the lane, one for each place. Every place that is taken lights
## one. Inside: a fire, crates, blankets. Two iron doors close it for good. Agent C's boat hall (K-30) can take its place.

const GATE := Vector2(87.0, 0.0)          ## x of the gate's middle
const WIDE := 3.2
const SHUT_S := 3.0
const RATE := 22050

static var _bank := {}

var plan: KvLanePlan
var rules: KvSurvive
var floor_ := 0.0
var _lamps: Array[MeshInstance3D] = []
var _doors: Array[AnimatableBody3D] = []
var _beam := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _gate_light := OmniLight3D.new()
var _fire := OmniLight3D.new()
var _bell := AudioStreamPlayer3D.new()
var _open := 0.0
var _t := 0.0
var _bell_in := INF
var _flames := MeshInstance3D.new()
var _fire_look := ShaderMaterial.new()


func _ready() -> void:
	floor_ = plan.street(87)
	if _bank.is_empty():
		_bank = {"bell": make_bell(), "slam": make_slam()}
	_furnish()
	_make_doors()
	_make_lamps()
	_beam.mesh = _beam_mesh()
	_beam.position = Vector3(89.5, float(plan.data.heights.godown) + 2.2, KvLanePlan.HALF + 8.8)
	_beam.visible = false
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_bell.bus = KvSound.WORLD
	_bell.stream = _bank.bell
	_bell.unit_size = 30.0
	_bell.max_distance = 400.0
	_bell.position = _beam.position
	add_child(_bell)
	rules.wave.connect(_wave)
	rules.came_in.connect(func(_who: String, n: int) -> void: _light_lamp(n - 1))


func _wave(what: String) -> void:
	match what:
		"bell":
			_beam.visible = true
			_gate_light.visible = true
			_bell_in = 0.0
		"still": _bell_in = INF
		"storm":
			_bell_in = 1.0
			_open = 1.0
		"call": _bell_in = 0.0
		"closed":
			_bell_in = INF
			_open = 0.0
			_bell.stream = _bank.slam
			_bell.unit_size = 12.0
			_bell.play()


func inside(p: Vector3) -> bool:
	return p.x > 78.4 and p.x < 95.6 and p.z > KvLanePlan.HALF + 2.3 and p.z < KvLanePlan.HALF + 13.6


## A place to go to: before the gate, or through it.
func spot(may_go_in: bool, rng: RandomNumberGenerator) -> Vector2:
	if may_go_in:
		return Vector2(87.0 + rng.randf_range(-0.8, 0.8), -(KvLanePlan.HALF + 4.0))
	return Vector2(rng.randf_range(80, 95), rng.randf_range(-0.9, 1.0))


## Round the fire.
func seat(i: int) -> Vector2:
	var a := TAU * i / 11.0 + 0.3
	return Vector2(87.0 + sin(a) * 2.3, -(KvLanePlan.HALF + 8.2 + cos(a) * 2.0))


func fire_at() -> Vector3:
	return Vector3(87.0, floor_, KvLanePlan.HALF + 8.2)


func _process(dt: float) -> void:
	_t += dt
	_bell_in -= dt
	if _bell_in <= 0.0:
		_bell_in = 4.2 if not rules.called else 1.6
		_bell.play()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var want := 1.45 if _open > 0.0 else 0.0
		_doors[i].rotation.y = move_toward(_doors[i].rotation.y, side * want, dt * 1.45 / SHUT_S)
	var f := 0.85 + 0.10 * sin(_t * 9.1) + 0.07 * sin(_t * 15.7)
	_fire.light_energy = 7.0 * f
	_fire_look.set_shader_parameter("t", _t)
	_beam.rotation.y = _t * 0.25


func _make_doors() -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.15, 0.20, 0.20)
	iron.metallic = 0.6
	iron.roughness = 0.45
	for i in 2:
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.position = Vector3(87.0 + (-WIDE * 0.5 if i == 0 else WIDE * 0.5), floor_, KvLanePlan.HALF + 2.0)
		var way := 1.0 if i == 0 else -1.0
		for part: Array in [[Vector3(WIDE * 0.5, 3.1, 0.06), Vector3(WIDE * 0.25 * way, 1.55, 0)], [Vector3(WIDE * 0.5, 0.12, 0.12), Vector3(WIDE * 0.25 * way, 0.5, 0)],
				[Vector3(WIDE * 0.5, 0.12, 0.12), Vector3(WIDE * 0.25 * way, 2.5, 0)], [Vector3(0.05, 0.5, 0.14), Vector3(WIDE * 0.44 * way, 1.2, 0)]]:
			b.add_child(_box(part[0], part[1], iron))
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(WIDE * 0.5, 3.1, 0.12)
		c.shape = s
		c.position = Vector3(WIDE * 0.25 * way, 1.55, 0)
		b.add_child(c)
		add_child(b)
		_doors.append(b)


static func _box(size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var x := BoxMesh.new()
	x.size = size
	m.mesh = x
	m.material_override = mat
	m.position = at
	return m


## An iron arm over the lane with one lamp for each place, seen from far down the street.
func _make_lamps() -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.10, 0.11, 0.11)
	iron.roughness = 0.6
	var y := floor_ + 4.6
	add_child(_box(Vector3(0.07, 0.07, 3.2), Vector3(87.0, y + 0.35, 0.0), iron))
	add_child(_box(Vector3(0.05, 0.05, 1.7), Vector3(87.0, y + 0.95, 1.0), iron))
	var n := rules.places
	for i in n:
		var row := i % 2 if n > 8 else 0
		var k := (i / 2 if n > 8 else i) / float(maxi((ceili(n / 2.0) if n > 8 else n) - 1, 1))
		var p := Vector3(87.0, y + 0.12 - 0.4 * row, lerpf(1.45, -1.45, k))
		var holder := KvThings.make("lantern")
		holder.position = p - Vector3(0, 0.12, 0)
		add_child(holder)
		var g := KvShelters._ball(0.085, Color(0.10, 0.11, 0.11))
		g.position = p
		add_child(g)
		_lamps.append(g)
	_gate_light.light_color = Color(1.0, 0.78, 0.48)
	_gate_light.omni_range = 11.0
	_gate_light.light_energy = 2.4
	_gate_light.position = Vector3(87.0, y - 0.6, 0.2)
	_gate_light.visible = false
	add_child(_gate_light)


func _light_lamp(i: int) -> void:
	if i >= _lamps.size():
		return
	var g := _lamps[i]
	(g.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.66, 0.25) * 2.4
	var t := create_tween()
	t.tween_property(g, "scale", Vector3.ONE * 1.9, 0.12)
	t.tween_property(g, "scale", Vector3.ONE, 0.5)


func _furnish() -> void:
	var at := fire_at()
	var drum := KvThings.make("oil_drum")
	drum.position = at
	add_child(drum)
	_fire.light_color = Color(1.0, 0.58, 0.25)
	_fire.omni_range = 14.0
	_fire.position = at + Vector3(0, 1.5, 0)
	add_child(_fire)
	_flames.mesh = _fire_mesh()
	_fire_look.shader = preload("res://game/kv/world/court/kv_court_fire.gdshader")
	KvFog.join(_fire_look)
	_flames.material_override = _fire_look
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames.position = at + Vector3(0, 0.80, 0)
	add_child(_flames)
	var crackle := AudioStreamPlayer3D.new()
	crackle.bus = KvSound.WORLD
	crackle.stream = KvFire.make_crackle()
	crackle.unit_size = 4.0
	crackle.max_distance = 30.0
	crackle.position = at + Vector3(0, 1, 0)
	add_child(crackle)
	crackle.play()
	_light.light_color = Color(1.0, 0.72, 0.42)
	_light.omni_range = 12.0
	_light.light_energy = 2.6
	_light.position = Vector3(87.0, floor_ + 3.6, KvLanePlan.HALF + 3.6)
	add_child(_light)
	var z := KvLanePlan.HALF
	for t: Array in [["crate", 84.9, 11.3, 0.2], ["crate", 85.6, 11.6, -0.4], ["mattress_roll", 84.6, 6.0, 0.5], ["blanket", 90.4, 9.3, 0.4], ["blanket", 83.5, 9.4, 1.2], ["lunch_tin", 90.1, 7.0, 0.2], ["stool", 88.9, 6.3, 0.7], ["stool", 85.3, 6.6, 0.1], ["umbrella", 90.9, 5.4, 1.4], ["crate", 80.0, 12.4, 0.2], ["crate", 81.1, 12.7, -0.1], ["fish_crate", 80.4, 11.4, 0.4], ["sack", 82.6, 12.8, 0.8], ["sack", 83.3, 12.6, 0.1], ["bench", 83.6, 8.4, PI / 2], ["bench", 90.3, 8.0, PI / 2],
			["mattress_roll", 93.6, 12.3, 0.3], ["blanket", 92.6, 11.6, 0.6], ["trunk", 94.3, 10.0, PI / 2], ["water_drum", 94.4, 4.0, 0.0], ["bucket", 93.6, 4.2, 0.0], ["crate", 79.6, 4.4, 0.1], ["rope_coil", 80.8, 4.0, 0.0], ["kettle", 88.0, 7.2, 0.4], ["lantern", 83.6, 7.9, 0.0]]:
		var n := KvThings.make(t[0])
		n.position = Vector3(t[1], floor_ + (0.46 if t[0] == "lantern" else 0.0), z + t[2])
		n.rotation.y = t[3]
		add_child(n)


## Tongues of fire over the drum's edge, and sparks. The shader is the one of Farid's fire.
static func _fire_mesh() -> ArrayMesh:
	var b := KvBuild.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var list := [[0.0, 0.0, 0.24, 0.95, 0.0], [0.13, 0.06, 0.18, 0.72, 0.0], [-0.12, 0.08, 0.19, 0.78, 0.0], [0.04, -0.14, 0.16, 0.60, 0.0], [-0.10, -0.10, 0.14, 0.52, 0.0], [0.16, -0.06, 0.12, 0.44, 0.0]]
	for i in 7:
		list.append([rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15), 0.010, 0.012, 2.0])
	for f: Array in list:
		b.uv2 = Vector2(f[4], rng.randf())
		for j: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			b.corner(Vector3(f[0], 0, f[1]), Vector3.UP, Color(f[2], f[3], 0.0), j)
	var m := b.mesh()
	m.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8), Vector3(1.6, 2.8, 1.6))
	return m


## A column of light in the rain: a cross of two soft sheets, seen from every side.
static func _beam_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var a := PI * k / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		for s: float in [-1.0, 1.0]:
			var p := [Vector3.ZERO, d * 0.5 * s, d * 7.0 * s + Vector3.UP * 90.0, Vector3.UP * 90.0]
			var c := [Color(1, 0.86, 0.6, 0.30), Color(1, 0.86, 0.6, 0.0), Color(1, 0.9, 0.7, 0.0), Color(1, 0.9, 0.7, 0.0)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(c[i])
				st.add_vertex(p[i])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	st.set_material(m)
	return st.commit()


## A ship's bell, cracked once and still loud.
static func make_bell() -> AudioStreamWAV:
	return KvShelters._wav(int(RATE * 3.6), func(i: int) -> float:
		var s := i / float(RATE)
		var out := 0.0
		for p: Array in [[1.0, 0.40, 0.9], [2.01, 0.26, 1.4], [2.42, 0.22, 1.8], [2.99, 0.14, 2.4], [4.1, 0.09, 3.6], [0.5, 0.20, 0.7]]:
			out += p[1] * sin(TAU * 392.0 * p[0] * s) * exp(-p[2] * s)
		return out * smoothstep(0.0, 0.003, s))


static func make_slam() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	return KvShelters._wav(int(RATE * 5.0), func(i: int) -> float:
		var s := i / float(RATE)
		var out := 0.06 * sin(TAU * (90.0 + 40.0 * sin(s * 3.0)) * s) * rng.randf() * smoothstep(3.0, 2.7, s)      # hinges
		var u := s - 2.9
		if u > 0.0:
			out += 0.8 * sin(TAU * 52.0 * u) * exp(-4.0 * u) + 0.5 * sin(TAU * 143.0 * u) * exp(-3.0 * u) + 0.3 * rng.randf_range(-1, 1) * exp(-20.0 * u)
		return out)
