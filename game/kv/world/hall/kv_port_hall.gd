class_name KvPortHall
extends Node3D
## A last shelter in the port quarter (S-16): the ferry hall or the hold of the stranded ship. It speaks the language of
## the boat hall: a mast with one lamp for each place, a beam over the bay when the bell rings, a fire, doors that slam.
##   look.setup(plan, "ferry", places); look.open(true); look.light_up(n); look.call_out(true)

signal slammed

const SHUT_S := 1.9
const TALL := 10.5                       ## m, the mast on the roof
const IRON := Color(0.10, 0.11, 0.115, 0.55)
const RUSTY := Color(0.27, 0.13, 0.075, 0.9)
## the house in the plan, where the fire burns (x, z), where the mast stands
const SITES := {
	"ferry": {"house": "ferry_hall", "fire": Vector2(10.0, 119.0), "mast": Vector2(3.4, 117.0)},
	"ship": {"house": "ship", "fire": Vector2(-25.0, 170.0), "mast": Vector2(-22.0, 157.0)},
}

var plan: KvLanePlan
var site := "ferry"
var places := KvBoatHall.MOST
var house := {}
var floor_ := 0.0
var top := 0.0
var shut := 1.0
var fire := OmniLight3D.new()
var _leaves: Array[Dictionary] = []      ## {body, from, along: way it slides}
var _lit: Array[float] = []
var _goal: Array[float] = []
var _glows := ShaderMaterial.new()
var _flames := ShaderMaterial.new()
var _voice := AudioStreamPlayer3D.new()
var _gates: Array[OmniLight3D] = []
var _to_shut := true
var _from := 1.0
var _move_s := -1.0
var _beam := 0.0
var _beam_goal := 0.0
var _full := 0.0
var _t := 0.0


func setup(plan_: KvLanePlan, site_: String, places_: int) -> void:
	plan = plan_
	site = site_
	places = clampi(places_, 1, KvBoatHall.MOST)
	for h: Dictionary in KvQuarterPlan.insides():
		if h.id == SITES[site].house:
			house = h
	var f: Vector2 = SITES[site].fire
	floor_ = plan.level(f.x, f.y)
	top = floor_ + float(house.floors) * KvQuarterPlan.STOREY if house.has("floors") else KvShipPlan.deck(plan, SITES[site].mast.x) - 0.05


func _ready() -> void:
	name = "PortHall"
	_lit.resize(KvBoatHall.MOST)
	_lit.fill(0.0)
	_goal.resize(KvBoatHall.MOST)
	_goal.fill(0.0)
	_glows.shader = preload("res://game/kv/world/hall/kv_hall_light.gdshader")
	_glows.set_shader_parameter("lit", _lit)
	_doors()
	_mast()
	_hearth()
	_voice.bus = KvSound.WORLD
	_voice.unit_size = 11.0
	_voice.max_distance = 90.0
	_voice.position = door(0, -0.5) + Vector3(0, 1.6, 0)
	add_child(_voice)
	_place()


## A point at door `i`, `out` metres before it (below 0: inside), on the floor.
func door(i: int, out: float) -> Vector3:
	var p := KvQuarterPlan.door(house, house.doors[i % house.doors.size()], out)
	return Vector3(p.x, floor_, p.y)


func fire_at() -> Vector3:
	var f: Vector2 = SITES[site].fire
	return Vector3(f.x, floor_, f.y)


func lamp_at(i: int) -> Vector3:
	return _foot() + Vector3(0.0, 1.2 + (TALL - 2.0) * (i + 0.5) / places, 0.2)


func tip() -> Vector3:
	return _foot() + Vector3(0, TALL, 0)


func _foot() -> Vector3:
	var m: Vector2 = SITES[site].mast
	return Vector3(m.x, top, m.y)


# ---------------------------------------------------------------- what the night asks for

func open(yes: bool) -> void:
	if yes != _to_shut:
		return
	_to_shut = not yes
	_from = shut
	_move_s = 0.0
	_voice.stream = KvBoatHall.sound("open" if yes else "shut")
	_voice.play()


func light_up(n: int) -> void:
	for i in KvBoatHall.MOST:
		var on := i < mini(n, places)
		if on and _goal[i] == 0.0:
			_lit[i] = 3.2
		_goal[i] = 1.0 if on else 0.0


func call_out(yes: bool) -> void:
	_beam_goal = 1.0 if yes else 0.0


func _process(dt: float) -> void:
	_t += dt
	for i in KvBoatHall.MOST:
		_lit[i] = lerpf(_lit[i], _goal[i], 1.0 - exp(-dt * 2.6))
	_beam = move_toward(_beam, _beam_goal, dt * 0.7)
	_full = lerpf(_full, _goal.count(1.0) / float(places), 1.0 - exp(-dt * 1.5))
	_glows.set_shader_parameter("lit", _lit)
	_glows.set_shader_parameter("beam", _beam)
	_glows.set_shader_parameter("full", _full)
	_glows.set_shader_parameter("t", _t)
	_flames.set_shader_parameter("t", _t)
	fire.light_energy = 6.0 * (0.86 + 0.09 * sin(_t * 9.1) + 0.06 * sin(_t * 15.7) + 0.05 * sin(_t * 2.3))
	for g in _gates:
		g.light_energy = 3.0 * _beam
		g.visible = _beam > 0.0
	if _move_s < 0.0:
		return
	_move_s += dt
	var k := _move_s / SHUT_S
	if _to_shut:
		shut = _from + (1.0 - _from) * KvBoatHall.falls(k)
		if k >= 1.0:
			_move_s = -1.0
			slammed.emit()
	else:
		shut = _from * (1.0 - smoothstep(0.05, 1.0, k))
		if k >= 1.0:
			_move_s = -1.0
	_place()


func _place() -> void:
	for l in _leaves:
		(l.body as Node3D).position = l.from + l.along * (1.0 - shut)


## Steel leaves on a rail, before every way in.
func _doors() -> void:
	var ship := site == "ship"
	var wide := 3.2 if ship else KvQuarterPlan.DOOR.x + 0.25
	var high := 2.5 if ship else KvQuarterPlan.DOOR.y + 0.12
	for i: int in house.doors.size():
		var out: Vector2 = KvQuarterPlan.OUT[house.doors[i][0]]
		var turn := Basis(Vector3.UP, atan2(out.x, out.y))           # z of the leaf looks out
		var b := KvBuild.new()
		b.uv2 = Vector2(KvBuild.RUST, 0)
		b.box(KvBuild.at(Vector3(0, high * 0.5, 0)), Vector3(wide, high, 0.05), RUSTY)
		for x: float in [-0.5, 0.0, 0.5]:
			b.box(KvBuild.at(Vector3(x * (wide - 0.1), high * 0.5, 0.035)), Vector3(0.09, high, 0.03), IRON)
		for y: float in [0.06, high * 0.5, high - 0.06]:
			b.box(KvBuild.at(Vector3(0, y, 0.035)), Vector3(wide, 0.09, 0.03), IRON)
		b.rod([Vector3(wide * 0.36, 1.0, 0.05), Vector3(wide * 0.36, 1.0, 0.10), Vector3(wide * 0.36, 1.35, 0.10), Vector3(wide * 0.36, 1.35, 0.05)], 0.012, IRON, 5)
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
		body.basis = turn
		var m := MeshInstance3D.new()
		m.mesh = b.mesh(KvThings.material())
		body.add_child(m)
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.shape.size = Vector3(wide, high, 0.10)
		s.position = Vector3(0, high * 0.5, 0)
		body.add_child(s)
		add_child(body)
		var from := door(i, 0.10 if not ship else 0.12 - 0.3)      # the ship's hull ends 30 cm before the edge of its plan
		_leaves.append({"body": body, "from": from, "along": turn * Vector3(wide + 0.08, 0, 0)})
		var rail := KvBuild.new()
		rail.uv2 = Vector2(KvBuild.RUST, 0)
		rail.box(Transform3D(turn, from + turn * Vector3(wide * 0.5, high + 0.05, 0.0)), Vector3(wide * 2.2, 0.07, 0.09), IRON)
		var r := MeshInstance3D.new()
		r.mesh = rail.mesh(KvThings.material())
		add_child(r)
		var g := OmniLight3D.new()
		g.position = door(i, 0.9) + Vector3(0, high + 0.6, 0)
		g.light_color = Color(1.0, 0.70, 0.38)
		g.omni_range = 11.0
		g.visible = false
		add_child(g)
		_gates.append(g)


## It stands before the sky for everybody down in the streets: how many lamps are dark is how many places are left.
func _mast() -> void:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.RUST, 0)
	var f := _foot()
	for q: Vector2 in [Vector2(-0.32, -0.32), Vector2(0.32, -0.32), Vector2(0.32, 0.32), Vector2(-0.32, 0.32)]:
		b.rod([f + Vector3(q.x, 0, q.y), f + Vector3(q.x * 0.35, TALL, q.y * 0.35)], 0.026, IRON, 4)
	for i in 12:
		var k0 := i / 12.0
		var k1 := (i + 1) / 12.0
		var w0 := 0.32 * (1.0 - 0.65 * k0)
		var w1 := 0.32 * (1.0 - 0.65 * k1)
		var s := 1.0 if i % 2 else -1.0
		b.rod([f + Vector3(-w0 * s, TALL * k0, w0), f + Vector3(w1 * s, TALL * k1, w1)], 0.012, IRON, 3)
		b.rod([f + Vector3(-w0 * s, TALL * k0, -w0), f + Vector3(w1 * s, TALL * k1, -w1)], 0.012, IRON, 3)
		b.rod([f + Vector3(w0, TALL * k0, -w0 * s), f + Vector3(w1, TALL * k1, w1 * s)], 0.012, IRON, 3)
	for a in 3:                                       # held by three ropes
		var way := Vector3(sin(TAU * a / 3.0), 0, cos(TAU * a / 3.0))
		b.rod([f + Vector3(0, TALL * 0.8, 0), f + way * 2.6], 0.008, IRON, 3)
	var m := MeshInstance3D.new()
	m.mesh = b.mesh(KvThings.material())
	add_child(m)
	b = KvBuild.new()
	for i in places:
		KvBoatHall._card(b, lamp_at(i), i, KvBoatHall.WARM, 0.95)
	KvBoatHall._card(b, tip() + Vector3(0, 0.3, 0), 200, Color(0.58, 0.56, 0.50), 1.0, 80.0)
	for q: Vector3 in _lanterns():
		KvBoatHall._card(b, q + Vector3(0, 0.12, 0), 100, Color(1.0, 0.60, 0.24), 0.21)
	for i: int in house.doors.size():
		KvBoatHall._card(b, _gates[i].position, 101, Color(1.0, 0.72, 0.38), 0.60)
	var glows := b.mesh(_glows)
	glows.custom_aabb = AABB(Vector3(f.x - 30, floor_, f.z - 30), Vector3(60, 110, 60))
	m = MeshInstance3D.new()
	m.mesh = glows
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _lanterns() -> Array[Vector3]:
	var f := fire_at()
	return [f + Vector3(-3.6, 2.5, -4.4), f + Vector3(3.4, 2.5, -4.6), f + Vector3(-3.4, 2.6, 4.6), f + Vector3(3.6, 2.6, 4.4)]


## The fire in its drum, benches round it, lanterns on chains.
func _hearth() -> void:
	var f := fire_at()
	var b := KvBuild.new()
	b.thing("oil_drum", KvBuild.at(f), 700)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		b.thing("bench", Transform3D(Basis(Vector3.UP, a), f + Vector3(sin(a), 0, cos(a)) * 5.0), 500)
	for i in 3:
		b.thing("crate", Transform3D(Basis(Vector3.UP, i * 0.7), f + Vector3(-5.2 + i * 0.75, 0, -5.4 + 0.2 * i)), 400)
	for q in _lanterns():
		b.thing("lantern", KvBuild.at(q), 700)
		b.uv2 = Vector2(KvBuild.RUST, 0)
		b.rod([q + Vector3(0, 0.25, 0), Vector3(q.x, (top if site != "ship" else KvShipPlan.deck(plan, q.x)) - 0.2, q.z)], 0.006, IRON, 3)
	var m := MeshInstance3D.new()
	m.mesh = b.mesh(KvThings.material())
	m.visibility_range_end = 60.0
	add_child(m)
	var flames := MeshInstance3D.new()
	flames.mesh = KvBoatHall._fire_mesh()
	_flames.shader = preload("res://game/kv/world/court/kv_court_fire.gdshader")
	KvFog.join(_flames)
	flames.material_override = _flames
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames.position = f + Vector3(0, 0.80, 0)
	add_child(flames)
	fire.light_color = Color(1.0, 0.56, 0.24)
	fire.omni_range = 13.0
	fire.position = f + Vector3(0, 1.45, 0)
	fire.light_cull_mask = ~KvLane.OUTSIDE
	add_child(fire)
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	var s := CollisionShape3D.new()
	s.shape = CylinderShape3D.new()
	s.shape.radius = 0.32
	s.shape.height = 0.9
	s.position = f + Vector3(0, 0.45, 0)
	body.add_child(s)
	add_child(body)
	var crackle := AudioStreamPlayer3D.new()
	crackle.bus = KvSound.WORLD
	crackle.stream = KvFire.make_crackle()
	crackle.unit_size = 4.0
	crackle.max_distance = 30.0
	crackle.position = f + Vector3(0, 1, 0)
	add_child(crackle)
	crackle.play()
