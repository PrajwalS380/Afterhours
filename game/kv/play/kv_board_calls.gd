class_name KvBoardCalls
extends Node3D
## Your room shows you the third board itself (chapter 44, 1:40 and "doesn't find the board", D-1779). It sounds hollow
## under a foot. After a while a mouse comes out from under the bed, runs over it, stops there, listens, and is gone. Later
## the roof leaks: drops fall on that board, each with a hollow sound. All of it ends when you've looked below.

const MOUSE_AT := [9.0, 36.0]            ## s in the room without looking there
const DRIPS_S := 55.0
const EVERY_S := 1.35
const RUN := 1.5                         ## m/s
const LISTENS_S := 1.9
const SCARED_M := 0.75
## The room's metres: out from under the bed, onto the board, behind the bucket.
const WAY := [Vector3(5.05, 0.004, -0.72), Vector3(5.62, 0.004, -0.92), Vector3(6.02, 0.004, -0.85), Vector3(6.75, 0.004, -0.74), Vector3(7.45, 0.004, -0.62), Vector3(7.74, 0.004, -0.28)]
const STOPS_AT := 2
const RATE := 22050

static var _bank := {}

var night: KvNight
var t := 0.0                             ## s in here tonight without having looked
var mouse := Node3D.new()
var runs := -1.0                         ## metres along WAY, -1: not out
var drops := 0
var _came := 0
var _listens := 0.0
var _head := Node3D.new()
var _tail: Array[Node3D] = []
var _next := 0.0
var _drop := MeshInstance3D.new()
var _falls := -1.0
var _from := 3.0
var _wet := MeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _ringed := 9.0
var _voice := AudioStreamPlayer3D.new()
var _feet := AudioStreamPlayer3D.new()


func _ready() -> void:
	if night.lane.room == null:
		set_process(false)
		return
	transform = night.lane.room.global_transform
	_make_mouse()
	_make_drop()
	if _bank.is_empty():
		_bank = {"hollow": make_hollow(), "drip": make_drip(), "paws": make_paws()}
	for v: AudioStreamPlayer3D in [_voice, _feet]:
		v.bus = KvSound.WORLD
		v.unit_size = 2.0
		add_child(v)
	_voice.position = _board()
	_feet.stream = _bank.paws
	_feet.unit_size = 1.0
	night.lane.room.creaked.connect(func(_at: Vector3, _share: float) -> void: _sound("hollow", -2.0))


func new_night() -> void:
	t = 0.0
	_came = 0
	drops = 0
	_wet.visible = false
	_gone()


## Until you looked below it.
func calls() -> bool:
	var c := night.case
	return c.book.state == "open" and not c.book.has_clue("c0") and not c.away and not night.in_past() and not night.wake.is_on() and not night.home.is_on() and night.doorway.in_room()


func _board() -> Vector3:
	return to_local(KvPlaces.at(KvPlaces.ROOM, "c0", night.lane)) if is_inside_tree() else Vector3(6.1, 0, -0.85)


func _process(dt: float) -> void:
	var on := calls()
	if on:
		t += dt
		if runs < 0.0 and _came < MOUSE_AT.size() and t > MOUSE_AT[_came]:
			_came += 1
			runs = 0.0
			_listens = 0.0
			mouse.visible = true
			_feet.play()
		if t > DRIPS_S and _falls < 0.0 and t > _next:
			_next = t + EVERY_S * (0.85 + 0.3 * fposmod(drops * 0.618, 1.0))
			_falls = 0.0
			_drop.visible = true
			_from = _roof()
	if runs >= 0.0:
		_run(dt)
	if _falls >= 0.0:
		_falls += dt
		var y := _from - 4.9 * _falls * _falls
		_drop.position = _board() + Vector3(0, maxf(y, 0.0), 0)
		if y <= 0.0:
			_falls = -1.0
			_drop.visible = false
			_lands()
	_ringed += dt
	_ring.visible = _ringed < 0.35
	if _ring.visible:
		_ring.scale = Vector3.ONE * (0.25 + 2.6 * _ringed)
		(_ring.material_override as StandardMaterial3D).albedo_color.a = 0.5 * (1.0 - _ringed / 0.35)


# ---------------------------------------------------------------- the mouse

static func long() -> float:
	var sum := 0.0
	for i in WAY.size() - 1:
		sum += WAY[i].distance_to(WAY[i + 1])
	return sum


## [where, which way] after so many metres.
static func on_way(m: float) -> Array:
	for i in WAY.size() - 1:
		var d: float = WAY[i].distance_to(WAY[i + 1])
		if m <= d or i == WAY.size() - 2:
			var a: Vector3 = WAY[i]
			var b: Vector3 = WAY[i + 1]
			return [a.lerp(b, clampf(m / d, 0.0, 1.0)), (b - a).normalized()]
		m -= d
	return []


func _stop_at() -> float:
	return WAY[0].distance_to(WAY[1]) + WAY[1].distance_to(WAY[2])


func _run(dt: float) -> void:
	var you := to_local(night.walker.body.global_position)
	var near := Vector2(you.x - mouse.position.x, you.z - mouse.position.z).length() < SCARED_M
	var waits := runs >= _stop_at() and _listens < LISTENS_S and not near
	if waits:
		if _listens == 0.0:
			_feet.stop()
		_listens += dt
		if _listens >= LISTENS_S:
			_feet.play()
	else:
		if near:
			_listens = LISTENS_S
		var before := runs
		runs += dt * RUN * (1.5 if _listens > 0.0 else 1.0)
		if before < _stop_at() and runs >= _stop_at() and _listens == 0.0:
			runs = _stop_at()
	var p := on_way(runs)
	mouse.position = p[0]
	var to := atan2(p[1].x, p[1].z)
	mouse.rotation.y = lerp_angle(mouse.rotation.y, to, 1.0 - exp(-14.0 * dt))
	var up := 1.0 if waits and _listens > 0.35 and _listens < LISTENS_S - 0.3 else 0.0
	mouse.rotation.x = lerpf(mouse.rotation.x, -0.55 * up, 1.0 - exp(-10.0 * dt))       # it sits up and listens
	mouse.position.y += 0.034 * sin(-mouse.rotation.x)                                   # on its hind feet, the tail stays down
	_tail[0].rotation.x = -mouse.rotation.x
	mouse.position.y += 0.0 if waits else 0.003 * absf(sin(runs * 60.0))
	_head.rotation = Vector3(0.05 * sin(t * 41.0) * up, 0.5 * sin(t * 3.1) * up, 0)
	for i in _tail.size():
		_tail[i].rotation.y = 0.22 * sin(t * (4.0 if waits else 15.0) - i * 0.8)
	_feet.position = mouse.position
	if runs >= long():
		_gone()


func _gone() -> void:
	runs = -1.0
	mouse.visible = false
	_feet.stop()


func _make_mouse() -> void:
	var fur := Color(0.27, 0.205, 0.15, 0.95)
	var pink := Color(0.38, 0.22, 0.19, 0.6)
	var lying := Basis(Vector3.RIGHT, PI / 2)            # what is turned round y looks along z
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	b.turned(Transform3D(lying.scaled_local(Vector3(1.0, 1.0, 1.05)), Vector3(0, 0.0165, 0)), [[0.0004, 0.034], [0.0075, 0.030], [0.0125, 0.020], [0.0150, 0.004], [0.0160, -0.014], [0.0140, -0.027], [0.0080, -0.036], [0.0004, -0.039]], fur, 22)
	b.uv2 = Vector2(KvBuild.MATT, 0)
	for q: Array in [[0.009, 0.022], [-0.009, 0.022], [0.011, -0.022], [-0.011, -0.022]]:
		b.rod([Vector3(q[0], 0.010, q[1] - 0.004), Vector3(q[0] * 1.1, 0.002, q[1]), Vector3(q[0] * 1.1, 0.0012, q[1] + 0.008)], 0.0017, pink, 5)
	mouse.add_child(_shape(b))
	var h := KvBuild.new()
	h.uv2 = Vector2(KvBuild.CLOTH, 0)
	h.turned(Transform3D(lying, Vector3.ZERO), [[0.0004, 0.0275], [0.0022, 0.0262], [0.0052, 0.018], [0.0085, 0.009], [0.0098, 0.0], [0.0080, -0.008], [0.0004, -0.013]], fur, 18)
	h.uv2 = Vector2(KvBuild.MATT, 0)
	for s: float in [-1.0, 1.0]:
		var ear := Transform3D(Basis(Vector3.UP, s * 0.45) * Basis(Vector3.RIGHT, PI / 2 - 0.35) * Basis(Vector3.BACK, 0.0), Vector3(s * 0.0085, 0.0115, -0.004))
		h.turned(ear, [[0.0003, 0.0006], [0.0060, 0.0010], [0.0078, 0.0004], [0.0078, -0.0002], [0.0003, -0.0008]], pink.lerp(fur, 0.45), 12)
		h.turned(KvBuild.at(Vector3(s * 0.0066, 0.0045, 0.0115)), [[0.0003, 0.0021], [0.0016, 0.0014], [0.0021, 0.0], [0.0016, -0.0014], [0.0003, -0.0021]], Color(0.006, 0.005, 0.005, 0.05), 8)
		for k in 3:
			h.rod([Vector3(s * 0.0025, 0.0004 * k, 0.0240), Vector3(s * 0.0150, 0.003 * (k - 1), 0.0225 + 0.002 * k)], 0.00016, Color(0.5, 0.46, 0.4, 0.8), 3)
	h.turned(KvBuild.at(Vector3(0, 0.0002, 0.0272)), [[0.0003, 0.0016], [0.0015, 0.0], [0.0003, -0.0016]], pink, 8)
	_head.position = Vector3(0, 0.0205, 0.034)
	_head.add_child(_shape(h))
	mouse.add_child(_head)
	var hangs: Node3D = mouse
	for i in 7:
		var n := Node3D.new()
		n.position = Vector3(0, 0.009, -0.036) if i == 0 else Vector3(0, -0.0014, -0.0125)
		var c := KvBuild.new()
		c.uv2 = Vector2(KvBuild.MATT, 0)
		c.rod([Vector3.ZERO, Vector3(0, -0.0014, -0.0130)], 0.0019 - 0.00021 * i, pink.darkened(0.25), 5)
		n.add_child(_shape(c))
		hangs.add_child(n)
		_tail.append(n)
		hangs = n
	mouse.visible = false
	mouse.scale = Vector3.ONE * 1.35
	add_child(mouse)


static func _shape(b: KvBuild) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = KvThings.material()
	return m


# ---------------------------------------------------------------- the leak

func _roof() -> float:
	var from := to_global(_board() + Vector3.UP * 0.3)
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 5.0, 1))
	return clampf(r.position.y - to_global(_board()).y, 1.5, 4.5) if not r.is_empty() else 3.0


func _lands() -> void:
	drops += 1
	_ringed = 0.0
	_wet.visible = true
	_wet.scale = Vector3.ONE * minf(0.45 + 0.09 * drops, 1.25)
	_sound("drip", -4.0)


func _make_drop() -> void:
	var water := StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color(0.75, 0.86, 0.95, 0.75)
	water.roughness = 0.05
	water.emission_enabled = true
	water.emission = Color(0.30, 0.36, 0.42)
	var b := KvBuild.new()
	b.turned(Transform3D.IDENTITY, [[0.0004, 0.075], [0.0012, 0.030], [0.0032, 0.008], [0.0036, 0.002], [0.0024, -0.003], [0.0003, -0.0045]], Color.WHITE, 8)
	_drop.mesh = b.mesh()
	_drop.material_override = water
	var damp := StandardMaterial3D.new()
	damp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	damp.albedo_color = Color(0.012, 0.014, 0.017, 0.60)
	damp.roughness = 0.05
	var pool := KvBuild.new()
	var edge := []
	for i in 28:
		var a := TAU * i / 28.0
		edge.append(Vector3(cos(a) * 1.5, 0, sin(a) * 0.72) * (0.062 + 0.009 * sin(a * 3.0 + 0.7) + 0.005 * sin(a * 7.0)))      # along the grain
	for i in 28:
		for p: Vector3 in [Vector3.ZERO, edge[i], edge[(i + 1) % 28]]:
			pool.corner(p, Vector3.UP, Color.WHITE)
	_wet.mesh = pool.mesh()
	_wet.material_override = damp
	_wet.position = _board() + Vector3(0, 0.0045, 0)
	var thin := StandardMaterial3D.new()
	thin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	thin.albedo_color = Color(0.8, 0.9, 1.0, 0.5)
	thin.roughness = 0.1
	var ring := TorusMesh.new()
	ring.inner_radius = 0.030
	ring.outer_radius = 0.033
	ring.rings = 20
	ring.ring_segments = 4
	_ring.mesh = ring
	_ring.material_override = thin
	_ring.position = _board() + Vector3(0, 0.006, 0)
	for m: MeshInstance3D in [_drop, _wet, _ring]:
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	damp.cull_mode = BaseMaterial3D.CULL_DISABLED


func _sound(what: String, db: float) -> void:
	_voice.stream = _bank[what]
	_voice.volume_db = db
	_voice.play()
	if what == "drip" and drops % 4 == 1:
		night.heard.hear("knock", to_global(_board()), 0.5)


# ---------------------------------------------------------------- made here

## A board with nothing below it: low, and it rings on.
static func make_hollow() -> AudioStreamWAV:
	return KvHome._wave(0.5, func(t: float) -> float: return 0.75 * sin(TAU * 84.0 * t) * exp(-t * 11.0) + 0.35 * sin(TAU * 171.0 * t) * exp(-t * 17.0) + 0.15 * sin(TAU * 420.0 * t) * exp(-t * 60.0))


static func make_drip() -> AudioStreamWAV:
	return KvHome._wave(0.42, func(t: float) -> float: return 0.35 * sin(TAU * (900.0 + 1400.0 * t) * t) * exp(-t * 55.0) + 0.55 * sin(TAU * 118.0 * t) * exp(-t * 14.0) + 0.25 * sin(TAU * 236.0 * t) * exp(-t * 21.0))


static func make_paws() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var at := []
	var x := 0.02
	while x < 1.0:
		at.append([x, rng.randf_range(0.5, 1.0), rng.randf_range(1500.0, 2300.0)])
		x += rng.randf_range(0.035, 0.06)
	return KvHome._wave(1.05, func(t: float) -> float:
		var v := 0.0
		for q: Array in at:
			var s: float = t - q[0]
			if s >= 0.0 and s < 0.03:
				v += q[1] * 0.22 * sin(TAU * q[2] * s) * exp(-s * 190.0)
		return v, true)
