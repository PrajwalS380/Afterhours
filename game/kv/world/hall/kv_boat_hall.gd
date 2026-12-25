class_name KvBoatHall
extends Node3D
## The last shelter as it looks (K-30, chapter 58): the old boat hall in the godown at the upper end of the lane. A boat that
## nobody finished, a fire, places for 25, three doors, a yard with light where nobody can hide, and on the roof the boat
## crane with one lamp for each place. Only looks and doors: who may come in is KvLastHall's business.
##   hall.open(true)  hall.open(false)          ## 3 s, with weight; `slammed` when the last one hits
##   hall.light_up(n)                           ## the first n lamps burn
##   hall.call_out(true)                        ## the beam stands in the sky, cold at first, warm when no place is left

signal slammed

const D := KvLanePlan.HALF
const FIRE := Vector2(87.0, 8.2)          ## x, metres behind the front
const SHUT_S := 3.0                       ## s from the first move to the blow
const MOST := 25
const RATE := 22050
const TIMBER := Color(0.23, 0.17, 0.115, 0.85)
const DARK := Color(0.13, 0.10, 0.075, 0.9)
const IRON := Color(0.10, 0.11, 0.115, 0.55)
const RUSTY := Color(0.27, 0.13, 0.075, 0.9)
const HULL := Color(0.10, 0.27, 0.33, 0.7)
const RED_LEAD := Color(0.42, 0.13, 0.07, 0.75)
const ROPE := Color(0.42, 0.34, 0.20, 0.95)
const SAIL := Color(0.33, 0.185, 0.105, 0.95)
const WARM := Color(1.0, 0.56, 0.20)
const CRANE_X := 84.6
## [from deep, to deep, high]: the two side doors
const SIDE := [4.4, 6.8, 2.6]

static var _bank := {}

var plan: KvLanePlan
var places := MOST
var floor_ := 0.0
var shut := 1.0                           ## 1 closed … 0 wide open
var lit: Array[float] = []
var fire := OmniLight3D.new()
var _goal: Array[float] = []
var _leaves: Array[AnimatableBody3D] = []
var _slides: Array[AnimatableBody3D] = []
var _bar := MeshInstance3D.new()
var _bar_s := -1.0
var _move_s := -1.0                       ## s since the doors began to move
var _to_shut := true
var _from := 1.0
var _hook := Node3D.new()
var _inside: Array[GeometryInstance3D] = []
var _glows := ShaderMaterial.new()
var _flames := ShaderMaterial.new()
var _gate := OmniLight3D.new()            ## over the gate, since the bell
var _dust: CPUParticles3D
var _voice := AudioStreamPlayer3D.new()
var _beam := 0.0
var _full := 0.0
var _beam_goal := 0.0
var _t := 0.0


func setup(plan_: KvLanePlan, places_: int) -> void:
	plan = plan_
	places = clampi(places_, 1, MOST)


func _ready() -> void:
	name = "BoatHall"
	floor_ = plan.street(87)
	sound("open")
	lit.resize(MOST)
	lit.fill(0.0)
	_goal.resize(MOST)
	_goal.fill(0.0)
	_glows.shader = preload("res://game/kv/world/hall/kv_hall_light.gdshader")
	_glows.set_shader_parameter("lit", lit)
	_walls()
	_fit_out()
	_solid()
	_doors()
	_crane()
	_lights()
	_voice.bus = KvSound.WORLD
	_voice.unit_size = 11.0
	_voice.max_distance = 90.0
	_voice.position = at(87, 1.6, 1.8)
	add_child(_voice)
	_place_doors()


static func sound(what: String) -> AudioStreamWAV:
	if _bank.is_empty():
		_bank = {"shut": make_shut(), "open": make_open()}
	return _bank[what]


## x, metres above the hall's floor, metres behind the front → the world.
func at(x: float, y: float, deep: float) -> Vector3:
	return Vector3(x, floor_ + y, D + deep)


func fire_at() -> Vector3:
	return at(FIRE.x, 0.0, FIRE.y)


## Where somebody sits: eleven close to the fire, fourteen behind them.
static func seat(i: int) -> Vector2:
	if i < 11:
		var a := TAU * i / 11.0 + 0.3
		return Vector2(FIRE.x + sin(a) * 2.3, FIRE.y + cos(a) * 2.0)
	var b := TAU * (i - 11) / 14.0 + 0.1
	return Vector2(FIRE.x + sin(b) * 3.7, FIRE.y + cos(b) * 2.95)


# ---------------------------------------------------------------- what the night asks for

func open(yes: bool) -> void:
	if yes != _to_shut:
		return
	_to_shut = not yes
	_from = shut
	_move_s = 0.0
	_bar_s = -1.0
	_voice.stream = _bank.open if yes else _bank.shut
	_voice.play()


func light_up(n: int) -> void:
	for i in MOST:
		var on := i < mini(n, places)
		if on and _goal[i] == 0.0:
			lit[i] = 3.2                                       # it goes on with a flash
		_goal[i] = 1.0 if on else 0.0


func call_out(yes: bool) -> void:
	_beam_goal = 1.0 if yes else 0.0


func _process(dt: float) -> void:
	_t += dt
	for i in MOST:
		lit[i] = lerpf(lit[i], _goal[i], 1.0 - exp(-dt * 2.6))
	_beam = move_toward(_beam, _beam_goal, dt * 0.7)
	_glows.set_shader_parameter("lit", lit)
	_glows.set_shader_parameter("beam", _beam)
	_full = lerpf(_full, _goal.count(1.0) / float(places), 1.0 - exp(-dt * 1.5))
	_glows.set_shader_parameter("full", _full)
	_gate.light_energy = 3.2 * _beam
	_gate.visible = _beam > 0.0
	_glows.set_shader_parameter("t", _t)
	_flames.set_shader_parameter("t", _t)
	fire.light_energy = 6.4 * (0.86 + 0.09 * sin(_t * 9.1) + 0.06 * sin(_t * 15.7) + 0.05 * sin(_t * 2.3))
	var blow := KvBody.wind.x
	_hook.rotation.x = 0.004 * blow * sin(_t * 0.9) + 0.02 * sin(_t * 0.7)
	_hook.rotation.z = -0.018 * blow + 0.006 * blow * sin(_t * 1.1)
	if _move_s >= 0.0:
		_move_s += dt
		_swing()
	if _bar_s >= 0.0:
		_bar_s += dt
		_drop()


func _physics_process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var e := cam.global_position                               # inside is drawn when an open door or the hall itself lets you see it
	var here := e.x > 77.0 and e.x < 104.0 and e.y < floor_ + 9.0 and e.z > -D - 0.2
	var seen := here or shut < 0.999 and e.y < floor_ + 6.0 and e.x > 60.0 and e.x < 122.0
	for n in _inside:
		n.visible = seen


# ---------------------------------------------------------------- the doors

## How far shut after k = 0 … 1 of the time. Heavy wood: it hardly wants to begin, and then nothing stops it.
static func falls(k: float) -> float:
	return clampf(k, 0.0, 1.0) ** 2.2


## What a blow leaves: a little back, and still.
static func rebound(s: float) -> float:
	return 0.030 * absf(sin(s * 11.0)) * exp(-s * 6.0) if s > 0.0 else 0.0


func _swing() -> void:
	var k := _move_s / SHUT_S
	if _to_shut:
		var was := shut
		shut = _from + (1.0 - _from) * falls(k) - rebound(_move_s - SHUT_S)
		if k >= 1.0 and _bar_s < 0.0 and was >= 0.0:
			_bar_s = 0.0
			_dust.restart()
			_dust.emitting = true
			slammed.emit()
		if _move_s > SHUT_S + 1.2:
			shut = 1.0
			_move_s = -1.0
	else:
		shut = _from * (1.0 - smoothstep(0.05, 1.0, k))
		if k >= 1.0:
			_move_s = -1.0
	_place_doors()


func _place_doors() -> void:
	for i in 2:
		_leaves[i].rotation.y = (-1.0 if i == 0 else 1.0) * 1.45 * (1.0 - shut)
		_slides[i].position.z = D + (SIDE[0] + SIDE[1]) * 0.5 + (SIDE[1] - SIDE[0] + 0.05) * (1.0 - shut)
	_bar.visible = _to_shut and (_bar_s >= 0.0 or _move_s < 0.0)


## The bar falls into its irons.
func _drop() -> void:
	var s := _bar_s - 0.35
	var y := 1.9 if s < 0.0 else maxf(1.9 - 4.9 * s * s, 1.18)
	if s > 0.383:
		y = 1.18 + 0.05 * absf(sin((s - 0.383) * 14.0)) * exp(-(s - 0.383) * 7.0)
	_bar.position = at(87.0, y, 2.24)
	_bar.rotation.z = 0.10 * smoothstep(0.383, 0.0, s) if s < 0.383 else 0.0
	if s > 1.5:
		_bar_s = 1.9


func _doors() -> void:
	for i in 2:
		var way := 1.0 if i == 0 else -1.0
		var b := KvBuild.new()
		_leaf(b, way)
		_leaves.append(_body(b, at(87.0 - 1.6 * way, 0.0, 2.0), Vector3(1.6, 3.12, 0.11), Vector3(0.8 * way, 1.58, 0.0)))
	for i in 2:
		var b := KvBuild.new()
		var into := 1.0 if i == 0 else -1.0
		_slide(b, into)
		_slides.append(_body(b, at(78.46 + 0.09 if i == 0 else 95.54 - 0.09, 0.0, 5.6), Vector3(0.10, SIDE[2] + 0.1, SIDE[1] - SIDE[0] + 0.24), Vector3(0, SIDE[2] * 0.5 + 0.08, 0)))
	var bar := KvBuild.new()
	bar.uv2 = Vector2(KvBuild.WOOD, 0)
	bar.box(Transform3D.IDENTITY, Vector3(3.1, 0.17, 0.11), TIMBER.lightened(0.05))
	bar.uv2 = Vector2(KvBuild.RUST, 0)
	for x: float in [-1.48, -0.5, 0.5, 1.48]:
		bar.box(KvBuild.at(Vector3(x, 0, 0)), Vector3(0.06, 0.185, 0.125), IRON)
	_bar.mesh = bar.mesh(KvThings.material())
	_bar.position = at(87.0, 1.18, 2.24)
	add_child(_bar)
	_dust = KvShelters._rain(70, 1.7, 2.6)
	(_dust.mesh as QuadMesh).size = Vector2(0.05, 0.05)
	(_dust.material_override as StandardMaterial3D).albedo_color = Color(0.72, 0.62, 0.48, 0.30)
	_dust.gravity = Vector3(0.1, -1.3, 0.25)
	_dust.one_shot = true
	_dust.explosiveness = 0.75
	_dust.position = at(87.0, 3.25, 2.35)
	add_child(_dust)


func _body(b: KvBuild, where: Vector3, size: Vector3, mid: Vector3) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.position = where
	body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	var m := MeshInstance3D.new()
	m.mesh = b.mesh(KvThings.material())
	body.add_child(m)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = mid
	body.add_child(c)
	add_child(body)
	return body


## One of the two leaves to the lane: tarred planks, iron straps with nails, a slanted beam that carries the free corner.
func _leaf(b: KvBuild, way: float) -> void:
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for i in 8:
		var c := TIMBER.lerp(DARK, 0.35 + 0.35 * absf(sin(i * 2.7 + way)))
		b.box(KvBuild.at(Vector3(way * (0.10 + i * 0.2), 1.57 + 0.012 * sin(i * 5.1), 0)), Vector3(0.194, 3.08, 0.055), c)
	for y: float in [0.42, 1.55, 2.72]:
		b.box(KvBuild.at(Vector3(way * 0.8, y, 0.05)), Vector3(1.52, 0.17, 0.05), TIMBER)
	for q: Array in [[0.48, 1.50], [1.61, 2.67]]:              # from the hinge up to the free corner
		var a := Vector3(way * 0.12, q[0], 0.052)
		var z := Vector3(way * 1.46, q[1], 0.052)
		b.box(Transform3D(Basis(Vector3.BACK, (z - a).angle_to(Vector3(way, 0, 0)) * way), (a + z) * 0.5), Vector3(a.distance_to(z), 0.13, 0.044), TIMBER.darkened(0.15))
	b.uv2 = Vector2(KvBuild.RUST, 0)
	for y: float in [0.42, 1.55, 2.72]:
		for s: float in [-1.0, 1.0]:
			b.box(KvBuild.at(Vector3(way * 0.62, y, 0.031 * s if s < 0.0 else 0.079)), Vector3(1.24, 0.085, 0.009), IRON)
			for k in 6:
				b.turned(Transform3D(Basis(Vector3.RIGHT, PI / 2 * s), Vector3(way * (0.10 + k * 0.21), y, 0.036 * s if s < 0.0 else 0.084)), [[0.004, 0.012], [0.017, 0.006], [0.021, 0.0]], IRON.lightened(0.1), 6)
	b.rod([Vector3(0, 0.25, 0), Vector3(0, 0.62, 0)], 0.032, IRON, 8)
	b.rod([Vector3(0, 2.52, 0), Vector3(0, 2.92, 0)], 0.032, IRON, 8)
	var ring := []
	for k in 13:
		ring.append(Vector3(way * 1.42 + 0.085 * sin(TAU * k / 12.0), 1.17 + 0.085 * cos(TAU * k / 12.0), -0.05))
	b.rod(ring, 0.011, IRON.lightened(0.12), 5)
	b.box(KvBuild.at(Vector3(way * 1.25, 1.18, 0.11)), Vector3(0.05, 0.05, 0.10), IRON)        # carries the bar
	b.box(KvBuild.at(Vector3(way * 1.25, 1.13, 0.17)), Vector3(0.05, 0.16, 0.02), IRON)


## A side door that hangs from two wheels on a rail.
func _slide(b: KvBuild, into: float) -> void:
	var wide: float = SIDE[1] - SIDE[0] + 0.2
	var high: float = SIDE[2] + 0.1
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for i in 10:
		b.box(KvBuild.at(Vector3(0, high * 0.5 + 0.02, wide * (-0.5 + (i + 0.5) / 10.0))), Vector3(0.05, high, wide / 10.0 - 0.006), TIMBER.lerp(HULL, 0.45 + 0.2 * sin(i * 3.1)))
	for y: float in [0.35, high * 0.5, high - 0.3]:
		b.box(KvBuild.at(Vector3(0.04 * into, y, 0)), Vector3(0.035, 0.15, wide - 0.05), TIMBER)
	b.uv2 = Vector2(KvBuild.RUST, 0)
	for z: float in [-0.75, 0.75]:
		b.box(KvBuild.at(Vector3(0.035 * into, high + 0.02, z)), Vector3(0.012, 0.5, 0.07), IRON)
		b.turned(Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.02 * into, high + 0.24, z)), [[0.01, 0.02], [0.075, 0.02], [0.06, 0.0], [0.075, -0.02], [0.01, -0.02]], IRON, 12)
	for s: float in [-1.0, 1.0]:
		b.box(KvBuild.at(Vector3(0.05 * s, 1.15, -wide * 0.5 + 0.14)), Vector3(0.03, 0.30, 0.03), IRON)


# ---------------------------------------------------------------- walls, roof and what stands inside

## Old lime over the brick up to 3.4 m, and boards under the roof.
func _walls() -> void:
	var st := SurfaceTool.new()
	var mat := KvSurfaces.material("lime_wash", true, true)
	mat.set_shader_parameter("tint", Color(0.80, 0.77, 0.66))
	mat.set_shader_parameter("painted", true)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := 3.4
	var e := 0.012
	for q: Array in [[at(78.46 + e, 0, 13.54), at(78.46 + e, 0, SIDE[1]), 0.0], [at(78.46 + e, 0, SIDE[0]), at(78.46 + e, 0, 2.2), 0.0], [at(78.46 + e, 0, SIDE[1]), at(78.46 + e, 0, SIDE[0]), SIDE[2]],
			[at(95.54 - e, 0, 2.2), at(95.54 - e, 0, SIDE[0]), 0.0], [at(95.54 - e, 0, SIDE[1]), at(95.54 - e, 0, 13.54), 0.0], [at(95.54 - e, 0, SIDE[0]), at(95.54 - e, 0, SIDE[1]), SIDE[2]],
			[at(95.54, 0, 13.54 - e), at(78.46, 0, 13.54 - e), 0.0], [at(78.46, 0, 2.2 + e), at(85.4, 0, 2.2 + e), 0.0], [at(88.6, 0, 2.2 + e), at(95.54, 0, 2.2 + e), 0.0], [at(85.4, 0, 2.2 + e), at(88.6, 0, 2.2 + e), 3.2]]:
		var along: Vector3 = q[1] - q[0]
		var steps := maxi(ceili(along.length() / 1.4), 1)
		for i in steps:
			for j in 3:
				var y0: float = lerpf(q[2], high, j / 3.0)
				var y1: float = lerpf(q[2], high, (j + 1) / 3.0)
				var a: Vector3 = q[0] + along * (float(i) / steps)
				var b: Vector3 = q[0] + along * (float(i + 1) / steps)
				for v: Array in [[a, y0], [b, y1], [b, y0], [a, y0], [a, y1], [b, y1]]:
					st.set_color(Color(1.0, 0.62 * smoothstep(1.9, 0.0, v[1]) + 0.18 * smoothstep(2.6, 3.4, v[1]), 0.0))
					st.add_vertex(v[0] + Vector3(0, v[1], 0))
	st.generate_normals()
	st.index()
	st.set_material(mat)
	_show_inside(st.commit(), 60.0)


func _show_inside(m: Mesh, far := 45.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.visibility_range_end = far
	add_child(n)
	_inside.append(n)
	return n


func _fit_out() -> void:
	var b := KvBuild.new()
	_roof(b)
	_show_inside(b.mesh(KvThings.material()))
	b = KvBuild.new()
	_boat(b)
	_loft(b)
	_things(b)
	_show_inside(b.mesh(KvThings.material()))
	var c := KvBuild.new()                                      # what carries the doors is seen from outside too
	c.uv2 = Vector2(KvBuild.WOOD, 0)
	for x: float in [85.32, 88.68]:
		c.box(KvBuild.at(at(x, 1.6, 1.90)), Vector3(0.20, 3.2, 0.24), DARK)
	c.box(KvBuild.at(at(87, 3.28, 1.90)), Vector3(3.56, 0.2, 0.24), DARK)
	for i in 2:
		var x := 78.23 if i == 0 else 95.77
		for deep: float in [SIDE[0] - 0.02, SIDE[1] + 0.02]:
			c.box(KvBuild.at(at(x, 1.3, deep)), Vector3(0.52, 2.62, 0.09), DARK)
		c.box(KvBuild.at(at(x, SIDE[2] + 0.03, 5.6)), Vector3(0.52, 0.10, 2.5), DARK)
	c.uv2 = Vector2(KvBuild.RUST, 0)
	for x: float in [78.46 + 0.10, 95.54 - 0.10]:
		c.rod([at(x, SIDE[2] + 0.24, SIDE[0] - 0.15), at(x, SIDE[2] + 0.24, 9.5)], 0.022, IRON, 6)
	# the lamps over the yard and over the gate: enamel shades on iron arms
	for q: Array in [[at(96.0, 3.55, 5.6), Vector3(1.05, 0, 0)], [at(87.0, 3.95, 0.0), Vector3(0, 0, -0.75)]]:
		var y: Vector3 = q[0]
		var o: Vector3 = q[1]
		c.uv2 = Vector2(KvBuild.RUST, 0)
		c.rod([y, y + o * 0.5 + Vector3(0, 0.28, 0), y + o + Vector3(0, 0.22, 0), y + o + Vector3(0, 0.05, 0)], 0.022, IRON, 6)
		c.uv2 = Vector2(KvBuild.PAINT, 0)
		c.turned(KvBuild.at(y + o + Vector3(0, -0.12, 0)), [[0.05, 0.19], [0.09, 0.12], [0.30, 0.0], [0.28, -0.01]], Color(0.12, 0.28, 0.22, 0.4), 16)
		c.turned(KvBuild.at(y + o + Vector3(0, -0.125, 0)), [[0.28, 0.0], [0.08, 0.11], [0.0, 0.12]], Color(0.80, 0.80, 0.74, 0.4), 16)
	var n := MeshInstance3D.new()
	n.mesh = c.mesh(KvThings.material())
	n.visibility_range_end = 90.0
	add_child(n)


## Five trusses of old ship's timber, boards on rafters above them, and chains from which boats once hung.
func _roof(b: KvBuild) -> void:
	var low := 6.1
	var ridge := 7.9
	var mid := 7.87                                            # deep
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for i in 5:
		var x := 79.9 + i * 3.55
		var t := TIMBER.darkened(0.12 * (i % 3))
		_beam_(b, at(x, low, 2.2), at(x, low, 13.54), Vector2(0.17, 0.24), t)
		for s: float in [-1.0, 1.0]:
			_beam_(b, at(x, low + 0.1, mid + 5.67 * s), at(x, ridge - 0.12, mid), Vector2(0.15, 0.20), t)
			_beam_(b, at(x, low + 0.1, mid + 0.3 * s), at(x, low + 0.95, mid + 2.75 * s), Vector2(0.11, 0.13), t.darkened(0.1))
			_beam_(b, at(x, low - 1.0, mid + 5.6 * s), at(x, low, mid + 4.5 * s), Vector2(0.12, 0.14), t)
		_beam_(b, at(x, low, mid), at(x, ridge, mid), Vector2(0.15, 0.17), t)
	for k in 9:                                                # purlins
		var s := (k - 4) / 4.0
		var y := lerpf(ridge, low + 0.16, absf(s))
		_beam_(b, at(78.46, y + 0.02, mid + 5.5 * s), at(95.54, y + 0.02, mid + 5.5 * s), Vector2(0.09, 0.10), DARK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 30
	for i in 62:                                               # boards, some from other roofs
		var x := 78.46 + i * 17.08 / 62.0
		var c := (HULL.lerp(DARK, 0.5) if rng.randf() < 0.07 else DARK.lerp(TIMBER, rng.randf() * 0.5)).darkened(rng.randf() * 0.2)
		for s: float in [-1.0, 1.0]:
			var out := Vector3(0, -5.67, -1.7 * s).normalized()
			b.quad([at(x, low + 0.22, mid + 5.67 * s), at(x + 0.279, low + 0.22, mid + 5.67 * s), at(x + 0.279, ridge + 0.08, mid), at(x, ridge + 0.08, mid)], out, c)
	b.uv2 = Vector2(KvBuild.RUST, 0)
	for q: Vector2 in [Vector2(81.4, 12.45), Vector2(85.6, 12.45)]:        # the chains that hold the boat
		b.rod([at(q.x, low, q.y), at(q.x, 2.5, q.y)], 0.016, IRON, 5)
		b.turned(KvBuild.at(at(q.x, 2.55, q.y)), [[0.03, 0.16], [0.10, 0.10], [0.10, -0.06], [0.03, -0.12]], RUSTY, 10)
	_beam_(b, at(79.4, low + 0.2, 12.45), at(87.4, low + 0.2, 12.45), Vector2(0.10, 0.20), RUSTY)


func _beam_(b: KvBuild, from: Vector3, to: Vector3, thick: Vector2, c: Color) -> void:
	var z := (to - from).normalized()
	var x := Vector3.UP.cross(z).normalized() if absf(z.y) < 0.99 else Vector3.RIGHT
	b.box(Transform3D(Basis(x, z.cross(x), z), (from + to) * 0.5), Vector3(thick.x, thick.y, from.distance_to(to)), c)


## Half a beam wide and how high at `u` (0 stern … 1 bow), `v` (0 keel … 1 rim).
static func _hull(u: float, v: float) -> Vector2:
	var full := pow(sin(PI * clampf(lerpf(0.10, 0.985, u), 0.0, 1.0)), 0.62)
	var rim := 1.10 + 0.62 * pow(absf(u - 0.42) * 1.75, 2.2)
	var keel := 0.30 * pow(maxf(absf(u - 0.45) * 2.0 - 0.55, 0.0) / 0.55, 2.0)
	return Vector2(1.02 * full * pow(v, lerpf(0.42, 1.1, smoothstep(0.55, 1.0, u))), lerpf(keel, rim, v))


## The boat nobody finished: planked to the rim at the stern, bare ribs at the bow.
func _boat(b: KvBuild) -> void:
	var long := 7.7
	var where := func(u: float, v: float, side: float, out := 0.0) -> Vector3:
		var h := _hull(u, v)
		return at(79.6 + u * long, 0.62 + h.y, 12.45 + side * (h.x + out))
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	var rows := 9
	var parts := 18
	for side: float in [-1.0, 1.0]:
		for j in rows:
			var ends := 1.0 if j < 3 else lerpf(0.98, 0.52, (j - 3) / 5.0)      # the upper planks stop earlier
			for i in parts:
				var u0 := float(i) / parts * ends
				var u1 := float(i + 1) / parts * ends
				var p := [where.call(u0, float(j) / rows, side, 0.012), where.call(u1, float(j) / rows, side, 0.012), where.call(u1, (j + 1.0) / rows, side), where.call(u0, (j + 1.0) / rows, side)]
				var out: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
				out = out if out.z * side > 0.0 or out.y < -0.8 else -out
				var c := RED_LEAD if j < 3 else HULL if j < 8 else Color(0.62, 0.55, 0.40, 0.7)
				if ends < 0.75 and u1 > ends - 0.1 or j in [4, 6] and u0 > 0.3 and u0 < 0.55:
					c = Color(0.36, 0.27, 0.17, 0.8)                     # new wood, not yet painted
				c = c.darkened(0.10 * absf(sin(j * 2.1 + floorf(i / 6.0))))
				b.uv2 = Vector2(KvBuild.WOOD if c.r > c.b and j > 2 else KvBuild.PAINT, 0)
				b.quad(p, out, [c.darkened(0.35), c.darkened(0.35), c, c])
				b.uv2 = Vector2(KvBuild.WOOD, 0)
				b.quad(p, -out, TIMBER.darkened(0.2))
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for k in 17:                                               # ribs
		var u := 0.04 + k * 0.057
		for side: float in [-1.0, 1.0]:
			var pts := []
			for j in 7:
				pts.append(where.call(u, j / 6.0 * 1.04, side, -0.035))
			b.rod(pts, 0.030, TIMBER.lightened(0.10 if u > 0.55 else 0.0), 4)
	var keel := []
	for i in 11:
		keel.append(where.call(i / 10.0, 0.0, 0.0) - Vector3(0, 0.07, 0))
	for i in 10:
		_beam_(b, keel[i], keel[i + 1], Vector2(0.10, 0.20), DARK)
	_beam_(b, keel[10] + Vector3(-0.02, 0, 0), where.call(1.0, 1.0, 0.0) + Vector3(0.22, 0.24, 0), Vector2(0.10, 0.20), TIMBER)
	_beam_(b, keel[0], where.call(0.0, 1.0, 0.0) + Vector3(-0.12, 0.12, 0), Vector2(0.10, 0.18), TIMBER)
	for side: float in [-1.0, 1.0]:
		var rim := []
		for i in 13:
			rim.append(where.call(i / 12.0, 1.0, side, 0.0))
		b.rod(rim, 0.034, TIMBER.lightened(0.06), 5)
	for u: float in [0.22, 0.42]:                              # thwarts
		var h := _hull(u, 0.72)
		b.box(KvBuild.at(at(79.6 + u * long, 0.62 + h.y, 12.45)), Vector3(0.24, 0.035, h.x * 2.0), TIMBER)
	for x: float in [80.9, 83.4, 85.9]:                        # it stands on blocks with props
		b.box(KvBuild.at(at(x, 0.24, 12.45)), Vector3(0.22, 0.48, 0.7), DARK)
		for side: float in [-1.0, 1.0]:
			_beam_(b, at(x, 0.0, 12.45 + 1.30 * side) if side < 0.0 else at(x, 0.0, 13.45), at(x, 1.15, 12.45 + 0.86 * side), Vector2(0.08, 0.08), TIMBER.darkened(0.2))


## A loft of planks on posts, with nets, floats and beds. Below it the wood that is still left.
func _loft(b: KvBuild) -> void:
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for deep: float in [8.4, 13.2]:
		b.box(KvBuild.at(at(92.35, 1.28, deep)), Vector3(0.17, 2.56, 0.17), TIMBER)
	for deep: float in [8.4, 10.0, 11.6, 13.2]:
		_beam_(b, at(92.2, 2.6, deep), at(95.54, 2.6, deep), Vector2(0.12, 0.15), DARK)
	for i in 12:
		b.box(KvBuild.at(at(92.32 + i * 0.27, 2.70, 10.85)), Vector3(0.258, 0.035, 5.3), TIMBER.darkened(0.25 * absf(sin(i * 1.9))))
	for deep: float in [8.4, 10.0, 11.6, 13.2]:
		b.box(KvBuild.at(at(92.25, 3.15, deep)), Vector3(0.07, 0.9, 0.07), TIMBER)
	for y: float in [3.05, 3.55]:
		_beam_(b, at(92.25, y, 8.3), at(92.25, y, 13.3), Vector2(0.05, 0.08), TIMBER)
	b.thing("ladder", Transform3D(Basis(Vector3.RIGHT, 0.0).rotated(Vector3.BACK, -0.17).rotated(Vector3.UP, 0.0), at(91.72, 0.0, 12.0)), 700)
	# a net over the rail, with floats
	b.uv2 = Vector2(KvBuild.WOVEN, 0)
	var net := Color(0.16, 0.24, 0.20, 0.95)
	for i in 15:
		var z0 := 9.0 + i * 0.27
		b.rod(KvBuild.hang(at(92.19, 3.58, z0), at(92.14, 1.75 + 0.25 * sin(i * 0.8), z0 + 0.3), 0.03, 4), 0.007, net, 3)
		b.rod(KvBuild.hang(at(92.19, 3.58, z0 + 0.3), at(92.14, 1.75 + 0.25 * sin(i * 0.8 + 0.5), z0), 0.03, 4), 0.007, net, 3)
	for j in 7:
		b.rod(KvBuild.hang(at(92.17, 3.4 - j * 0.24, 9.0), at(92.17, 3.4 - j * 0.24, 13.0), 0.07, 9), 0.006, net, 3)
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	for i in 9:
		b.turned(KvBuild.at(at(92.10, 1.72 + 0.25 * sin(i * 1.3), 9.1 + i * 0.47)), [[0.02, 0.06], [0.065, 0.03], [0.065, -0.03], [0.02, -0.06]], [Color(0.55, 0.16, 0.07, 0.7), Color(0.62, 0.42, 0.10, 0.7), Color(0.58, 0.55, 0.45, 0.7)][i % 3], 9)
	b.uv2 = Vector2(KvBuild.WOOD, 0)                            # planks that wait for the boat
	for i in 14:
		b.box(Transform3D(Basis(Vector3.UP, 0.02 * sin(i * 2.3)), at(93.2 + (i % 7) * 0.31, 0.08 + (i / 7) * 0.06, 11.0 + 0.1 * sin(i * 1.7))), Vector3(0.26, 0.045, 4.4), Color(0.36, 0.27, 0.17, 0.85).darkened(0.25 * absf(sin(i * 3.7))))
	for i in 5:                                                # oars at the wall
		var x := 78.75 + i * 0.05
		var deep := 10.1 + i * 0.36
		b.rod([at(x + 0.42, 0.02, deep), at(x, 3.3, deep + 0.12)], 0.026, TIMBER.lightened(0.12), 7)
		b.box(Transform3D(Basis(Vector3.BACK, 0.13), at(x - 0.02, 3.35, deep + 0.12)), Vector3(0.03, 0.85, 0.17), [HULL, RED_LEAD, TIMBER][i % 3])
	# a tanned sail hung up to dry: it keeps the draught from the beds
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	var wide := 3.4
	var folds := 26
	for s: float in [-1.0, 1.0]:
		for i in folds:
			for j in 5:
				var p := []
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var u := float(i + q.x) / folds
					var v := float(j + q.y) / 5.0
					p.append(at(88.4 + u * wide * (1.0 - 0.10 * v), 6.0 - v * (3.2 + 0.9 * u) - 0.10 * sin(u * PI * 4.0) ** 2 * (1.0 - v), 12.9 + 0.13 * sin(u * 34.0) * (0.35 + 0.65 * v) + 0.16 * sin(u * 9.0 + v)))
				var out: Vector3 = (p[1] - p[0]).cross(p[3] - p[0]).normalized()
				out = out if out.z * s > 0.0 else -out
				b.quad(p, out, SAIL.darkened(0.22 * (0.5 + 0.5 * cos((i + 0.5) / folds * 34.0))))
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	_beam_(b, at(88.2, 6.04, 12.9), at(92.0, 6.04, 12.9), Vector2(0.09, 0.09), TIMBER)


## Benches, crates, beds, water, food. One drawing for all of it.
func _things(b: KvBuild) -> void:
	for t: Array in [["bench", 84.0, 5.9, 0.55], ["bench", 90.0, 5.9, -0.55], ["bench", 82.9, 8.6, PI / 2 + 0.06], ["bench", 91.2, 8.2, PI / 2 - 0.05], ["crate", 84.7, 10.6, 0.3], ["crate", 85.35, 10.8, -0.2], ["crate", 88.9, 10.9, 0.15], ["crate", 88.95, 10.88, 0.5, 0.28], ["stool", 87.0, 11.0, 0.2],
			["mattress_roll", 90.4, 11.5, 0.4], ["mattress_roll", 90.9, 12.0, 0.2], ["blanket", 89.8, 9.9, 0.4], ["blanket", 83.6, 9.9, 1.2], ["blanket", 90.1, 7.0, 2.0], ["lunch_tin", 84.6, 10.7, 0.2, 0.27], ["kettle", 87.75, 7.55, 0.4],
			["sack", 79.3, 3.1, 0.8], ["sack", 79.9, 2.9, 0.1], ["sack", 79.5, 3.0, 1.4, 0.22], ["crate", 80.9, 2.85, 0.1], ["fish_crate", 81.6, 2.9, 0.4], ["fish_crate", 81.65, 2.92, 0.1, 0.16], ["water_drum", 94.6, 3.0, 0.0], ["water_drum", 93.9, 2.8, 0.5], ["bucket", 93.3, 3.0, 0.0],
			["rope_coil", 81.0, 10.9, 0.0], ["rope_coil", 92.7, 7.6, 0.4], ["trunk", 93.6, 9.0, PI / 2], ["oil_drum", 79.3, 9.9, 0.0], ["oil_drum", 87.0, 8.2, 0.0], ["tool_roll", 82.6, 11.0, 0.7], ["umbrella", 89.6, 2.7, 1.4], ["mattress_roll", 94.2, 9.2, 0.1, 2.72], ["mattress_roll", 94.2, 10.0, 0.0, 2.72],
			["blanket", 93.4, 11.2, 0.3, 2.72], ["sack", 94.6, 12.4, 0.3, 2.72], ["bench", 92.6, 5.0, 0.0], ["bag", 90.7, 5.6, 0.8], ["water_can", 83.4, 7.3, 0.4], ["pot", 88.4, 8.9, 0.1]]:
		var where := Transform3D(Basis(Vector3.UP, t[3]), at(t[1], t[4] if t.size() > 4 else 0.0, t[2]))
		if t[0] in ["crate", "fish_crate"]:
			b.crate(where)
		else:
			b.thing(t[0], where, 900 if t[0] in ["kettle", "oil_drum"] else 420)
	b.uv2 = Vector2(KvBuild.WOOD, 0)                            # split wood beside the drum
	for i in 11:
		b.box(Transform3D(Basis(Vector3.UP, 0.4 + 0.25 * sin(i * 2.9)), at(86.1 + 0.06 * sin(i * 4.0), 0.045 + 0.075 * (i / 4), 7.35 + 0.12 * (i % 4))), Vector3(0.45, 0.07, 0.09), TIMBER.lightened(0.12 * absf(sin(i * 1.3))))


## What bodies feel: the boat, the loft's posts, the drum.
func _solid() -> void:
	var body := StaticBody3D.new()
	body.name = "boat, loft and drum"
	body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	for q: Array in [[at(83.45, 0.95, 12.45), Vector3(7.9, 1.9, 1.95)], [at(87.0, 0.45, 8.2), Vector3(0.6, 0.9, 0.6)], [at(92.35, 1.3, 8.4), Vector3(0.2, 2.6, 0.2)], [at(92.35, 1.3, 13.2), Vector3(0.2, 2.6, 0.2)],
			[at(93.95, 2.7, 10.85), Vector3(3.3, 0.08, 5.3)], [at(94.2, 0.12, 11.0), Vector3(2.3, 0.24, 4.4)], [at(79.6, 0.25, 3.0), Vector3(1.0, 0.5, 0.7)], [at(94.2, 0.45, 2.95), Vector3(1.4, 0.9, 0.7)], [at(79.3, 0.45, 9.9), Vector3(0.6, 0.9, 0.6)]]:
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = q[1]
		c.shape = s
		c.position = q[0]
		body.add_child(c)
	add_child(body)


# ---------------------------------------------------------------- the crane and the lights

## Lamp i of n on the jib, from below.
func lamp_at(i: int) -> Vector3:
	var top: float = plan.data.heights.godown
	var k := (i + 0.5) / places
	return Vector3(CRANE_X, top + 1.7, D - 0.1).lerp(Vector3(CRANE_X, top + 11.2, -1.15), k) + Vector3(0, 0, -0.20)


func tip() -> Vector3:
	return Vector3(CRANE_X, float(plan.data.heights.godown) + 11.6, -1.2)


## The boat crane on the roof: an iron jib that leans out over the lane, so it stands before the sky for everybody down there.
func _crane() -> void:
	var top: float = plan.data.heights.godown
	var foot := Vector3(CRANE_X, top, D + 1.0)
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.RUST, 0)
	b.box(KvBuild.at(foot + Vector3(0, 0.10, 0.6)), Vector3(1.5, 0.2, 2.8), RUSTY)
	b.turned(KvBuild.at(foot + Vector3(0, 0.2, 0)), [[0.34, 0.28], [0.42, 0.22], [0.42, 0.0]], IRON, 16)
	var high := tip()
	var low := foot + Vector3(0, 0.45, -0.15)
	var n := 13
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 1)]:       # three tubes and a zigzag between them
		b.rod([low + Vector3(c.x * 0.26, 0, c.y * 0.22), high + Vector3(c.x * 0.07, 0, c.y * 0.07)], 0.034, RUSTY, 5)
	for i in n:
		var k0 := float(i) / n
		var k1 := float(i + 1) / n
		for e: Array in [[Vector2(-1, -1), Vector2(1, -1)], [Vector2(1, -1), Vector2(0, 1)], [Vector2(0, 1), Vector2(-1, -1)]]:
			var a: Vector2 = e[i % 2]
			var z: Vector2 = e[1 - i % 2]
			b.rod([low.lerp(high, k0) + Vector3(a.x * lerpf(0.26, 0.07, k0), 0, a.y * lerpf(0.22, 0.07, k0)), low.lerp(high, k1) + Vector3(z.x * lerpf(0.26, 0.07, k1), 0, z.y * lerpf(0.22, 0.07, k1))], 0.014, RUSTY.darkened(0.15), 3)
	var back := foot + Vector3(0, 3.4, 3.0)                     # the mast behind it with its stays
	for x: float in [-0.5, 0.5]:
		b.rod([foot + Vector3(x, 0.2, 1.9), back], 0.045, RUSTY, 5)
	b.rod([back, high], 0.013, IRON, 3)
	b.rod([back, Vector3(CRANE_X, top, D + 9.0)], 0.013, IRON, 3)
	b.box(KvBuild.at(foot + Vector3(0, 0.55, 1.75)), Vector3(0.7, 0.55, 0.5), IRON)              # winch and its drum
	b.turned(Transform3D(Basis(Vector3.BACK, PI / 2), foot + Vector3(0, 0.95, 1.75)), [[0.02, 0.40], [0.24, 0.40], [0.24, 0.34], [0.15, 0.33], [0.15, -0.33], [0.24, -0.34], [0.24, -0.40], [0.02, -0.40]], RUSTY.lightened(0.05), 14)
	b.turned(Transform3D(Basis(Vector3.BACK, PI / 2), high + Vector3(0, 0.05, -0.05)), [[0.02, 0.05], [0.20, 0.05], [0.16, 0.0], [0.20, -0.05], [0.02, -0.05]], IRON, 14)
	for i in places:                                           # a wire cage and a glass for each
		var p := lamp_at(i)
		b.uv2 = Vector2(KvBuild.RUST, 0)
		b.turned(KvBuild.at(p + Vector3(0, 0.09, 0)), [[0.02, 0.07], [0.085, 0.02], [0.09, 0.0]], IRON, 8)
		b.rod([p + Vector3(0, 0.12, 0), p + Vector3(0, 0.12, 0.20)], 0.012, IRON, 4)
		b.uv2 = Vector2(KvBuild.PAINT, 0)
		b.turned(KvBuild.at(p), [[0.055, 0.08], [0.075, 0.0], [0.05, -0.08], [0.0, -0.10]], Color(0.16, 0.20, 0.21, 0.15), 8)
	var m := MeshInstance3D.new()
	m.mesh = b.mesh(KvThings.material())
	add_child(m)
	# the chain with its hook, over the lane before the gate
	b = KvBuild.new()
	b.uv2 = Vector2(KvBuild.RUST, 0)
	var deep := 17.5
	for x: float in [-0.05, 0.05]:
		b.rod([Vector3(x, 0, 0), Vector3(x, -deep, 0)], 0.011, IRON, 4)
	b.box(KvBuild.at(Vector3(0, -deep - 0.2, 0)), Vector3(0.20, 0.44, 0.12), RED_LEAD)
	b.rod([Vector3(0, -deep - 0.4, 0), Vector3(0, -deep - 0.58, 0), Vector3(0.09, -deep - 0.70, 0), Vector3(0.05, -deep - 0.83, 0), Vector3(-0.07, -deep - 0.82, 0), Vector3(-0.10, -deep - 0.72, 0)], 0.026, IRON, 6)
	var h := MeshInstance3D.new()
	h.mesh = b.mesh(KvThings.material())
	h.visibility_range_end = 90.0
	_hook.position = high + Vector3(0, 0, -0.2)
	_hook.add_child(h)
	add_child(_hook)


static func _card(b: KvBuild, p: Vector3, what: float, c: Color, r: float, high := 0.0) -> void:
	b.uv2 = Vector2(what, high)
	for j: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		b.corner(p, Vector3.UP, Color(c.r, c.g, c.b, r * 0.1), j)


func _lights() -> void:
	var b := KvBuild.new()
	for i in places:
		_card(b, lamp_at(i), i, WARM, 0.95)
	_card(b, tip() + Vector3(0, 0.3, 0), 200, Color(0.58, 0.56, 0.50), 1.0, 80.0)
	var m := b.mesh(_glows)
	m.custom_aabb = AABB(Vector3(70, 10, -12), Vector3(30, 100, 24))
	var n := MeshInstance3D.new()
	n.mesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	b = KvBuild.new()                                          # lanterns in the hall, the lamp of the yard
	var solid := KvBuild.new()
	for q: Vector3 in [Vector3(83.45, 3.1, 6.2), Vector3(90.55, 3.1, 6.2), Vector3(83.45, 3.3, 10.6), Vector3(90.55, 3.5, 10.4)]:
		var p := at(q.x, q.y, q.z)
		_card(b, p + Vector3(0, 0.12, 0), 100, Color(1.0, 0.60, 0.24), 0.21)
		solid.thing("lantern", KvBuild.at(p), 700)
		solid.uv2 = Vector2(KvBuild.RUST, 0)
		solid.rod([p + Vector3(0, 0.25, 0), at(q.x, 6.1, q.z)], 0.006, IRON, 3)
	_card(b, at(97.05, 3.40, 5.6), 100, Color(0.95, 0.90, 0.72), 0.55)
	_card(b, at(87.0, 3.80, -0.75), 101, Color(1.0, 0.72, 0.38), 0.60)
	m = b.mesh(_glows)
	m.custom_aabb = AABB(at(82, 2, -2), Vector3(17, 3, 14))
	n = MeshInstance3D.new()
	n.mesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 70.0
	add_child(n)
	_show_inside(solid.mesh(KvThings.material()))
	fire.light_color = Color(1.0, 0.56, 0.24)
	fire.omni_range = 13.0
	fire.position = fire_at() + Vector3(0, 1.45, 0)
	fire.light_cull_mask = ~KvLane.OUTSIDE                      # a phone has no shadow for it: it would shine through the wall
	add_child(fire)
	for q: Array in [[at(87.0, 3.5, 4.0), Color(1.0, 0.70, 0.40), 11.0, 2.2], [at(84.0, 4.3, 10.6), Color(1.0, 0.62, 0.32), 8.0, 1.8], [at(97.4, 3.2, 5.6), Color(1.0, 0.90, 0.68), 13.0, 6.0]]:
		var o := OmniLight3D.new()
		o.position = q[0]
		o.light_color = q[1]
		o.omni_range = q[2]
		o.light_energy = q[3]
		if q[0].x < 96.0:
			o.light_cull_mask = ~KvLane.OUTSIDE
		add_child(o)
	_gate.position = at(87.0, 3.55, -0.75)
	_gate.light_color = Color(1.0, 0.70, 0.38)
	_gate.omni_range = 12.0
	_gate.visible = false
	add_child(_gate)
	var f := MeshInstance3D.new()
	f.mesh = _fire_mesh()
	_flames.shader = preload("res://game/kv/world/court/kv_court_fire.gdshader")
	KvFog.join(_flames)
	f.material_override = _flames
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.position = fire_at() + Vector3(0, 0.80, 0)
	add_child(f)
	_inside.append(f)
	var crackle := AudioStreamPlayer3D.new()
	crackle.bus = KvSound.WORLD
	crackle.stream = KvFire.make_crackle()
	crackle.unit_size = 4.0
	crackle.max_distance = 30.0
	crackle.position = fire_at() + Vector3(0, 1, 0)
	add_child(crackle)
	crackle.play()


## Tongues of fire over the drum's edge, and sparks. The shader is the one of Farid's fire.
static func _fire_mesh(big := 1.0) -> ArrayMesh:
	var b := KvBuild.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var list := [[0.0, 0.0, 0.24, 0.95, 0.0], [0.13, 0.06, 0.18, 0.72, 0.0], [-0.12, 0.08, 0.19, 0.78, 0.0], [0.04, -0.14, 0.16, 0.60, 0.0], [-0.10, -0.10, 0.14, 0.52, 0.0], [0.16, -0.06, 0.12, 0.44, 0.0]]
	for i in 7:
		list.append([rng.randf_range(-0.15, 0.15), rng.randf_range(-0.15, 0.15), 0.010, 0.012, 2.0])
	for f: Array in list:
		b.uv2 = Vector2(f[4], rng.randf())
		for j: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			b.corner(Vector3(f[0], 0, f[1]) * big, Vector3.UP, Color(f[2] * big, f[3] * big, 0.0), j)
	var m := b.mesh()
	m.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8), Vector3(1.6, 2.8, 1.6))
	return m


# ---------------------------------------------------------------- sounds

## Wheels on a rail and hinges, faster and faster; the three doors hit together at 3.0 s, then the bar falls (at 3.73 s).
static func make_shut() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var low := [0.0, 0.0]
	return KvShelters._wav(int(RATE * 5.6), func(i: int) -> float:
		var s := i / float(RATE)
		var k := clampf(s / SHUT_S, 0.0, 1.0)
		var out := 0.0
		low[0] += (rng.randf_range(-1, 1) - low[0]) * (0.05 + 0.10 * k)
		if s < SHUT_S:
			out += 0.55 * low[0] * (0.25 + 0.9 * k) * (0.7 + 0.3 * sin(TAU * 9.0 * k * k * s))
			var creak := sin(TAU * (74.0 + 30.0 * sin(s * 2.3)) * s + 3.0 * sin(TAU * 31.0 * s))
			out += 0.13 * creak * smoothstep(0.1, 0.5, s) * smoothstep(2.6, 1.6, s) * (0.5 + 0.5 * sin(s * 17.0))
		for hit: Array in [[3.0, 1.0], [3.045, 0.45], [3.21, 0.16], [3.733, 0.45], [3.95, 0.12]]:
			var u: float = s - hit[0]
			if u > 0.0:
				out += hit[1] * (0.75 * sin(TAU * (49.0 + 22.0 * exp(-u * 30.0)) * u) * exp(-5.0 * u) + 0.34 * sin(TAU * 131.0 * u) * exp(-7.0 * u) + 0.20 * sin(TAU * 463.0 * u) * exp(-14.0 * u) + 0.45 * rng.randf_range(-1, 1) * exp(-38.0 * u))
		low[1] += (out - low[1]) * 0.55
		return low[1])


static func make_open() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 10
	var low := [0.0]
	return KvShelters._wav(int(RATE * 3.4), func(i: int) -> float:
		var s := i / float(RATE)
		var u := s - 0.02
		low[0] += (rng.randf_range(-1, 1) - low[0]) * 0.08
		var out: float = 0.40 * low[0] * sin(PI * clampf(s / 3.2, 0.0, 1.0))
		out += 0.16 * sin(TAU * (88.0 + 26.0 * sin(s * 3.1)) * s + 4.0 * sin(TAU * 27.0 * s)) * sin(PI * clampf(s / 3.0, 0.0, 1.0)) * (0.5 + 0.5 * sin(s * 13.0))
		if u > 0.0:
			out += 0.5 * sin(TAU * 95.0 * u) * exp(-9.0 * u) + 0.25 * rng.randf_range(-1, 1) * exp(-40.0 * u)
		return out)
