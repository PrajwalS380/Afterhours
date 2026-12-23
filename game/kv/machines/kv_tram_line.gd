class_name KvTramLine
extends Node3D
## Line 1 where it crosses the top of the lane (K-23): rails, wire, gates, and every six minutes a tram that rings, stops and goes on.
##   var line := KvTramLine.new(); line.setup(lane); add_child(line)
##   line.minute = …            # the night's clock, each frame
##   line.still = true          # 3:17: it stands where it is
##   line.people = func() -> Array: return [Vector3, …]      # it brakes for them
## Signals say what is to be heard and when it takes the power from the white lamp at the foot of the steps.

signal rang
signal doors_moved(open: bool)
signal power(share: float)                                ## 1 = the lamp at 104 m has all its light, 0 = the tram has it

const EVERY := 6.0                                        ## minutes, chapters 47 and 51
const FIRST := 2.0                                        ## the first one of the night
const X := 126.0
const END := 46.0                                         ## m from the middle of the street to where nobody sees it
const BEND := 22.2
const RADIUS := 14.0
const GATE := 17.75
const TOP := 5.6                                          ## m/s in the street: 20 km/h. It could do 40
const CURVE := 3.0
const SPEEDUP := 0.8
const BRAKE := 1.1
const STANDS := 14.0                                      ## seconds with open doors
const HALF_LONG := 6.86

enum {AWAY, COMES, STOPS, LEAVES}

var minute := 0.0
var still := false
var people := Callable()
var level_ := 0.0                                         ## height of the street
var tram: KvTram
var way: KvMachine
var body := AnimatableBody3D.new()
var state := AWAY
var gone := -1                                            ## number of the last tram that came
var side := 1.0                                           ## 1: from the south to the north
var at := -END                                            ## m along the way, before `side` is applied
var speed := 0.0
var doors := 0.0
var gates := 0.0
var _wait := 0.0
var _rung := false
var _held := 0.0                                          ## how long somebody has been in its way
var _share := 1.0
var _clock := 0.0
var _kept := []                                           ## shapes, loaded before the first tram comes


static func opening() -> Vector2:
	return Vector2(X - 2.2, X + 2.2)


func setup(lane: KvLane) -> void:
	name = "TramLine"
	level_ = lane.plan.street(121)
	position = Vector3(X, level_, 0)
	way = KvMachine.make("tram_way", "near")
	add_child(way)
	_beyond(lane)
	tram = KvTram.make("middle")
	body.add_child(tram)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.36, 3.0, HALF_LONG * 2.0 - 0.2)
	shape.shape = box
	shape.position.y = 1.7
	body.add_child(shape)
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_away()
	for what: String in ["tram_half", "tram_bogie", "tram_pole"]:
		for l: String in ["middle", "far"] + (["near"] if Graphics.tier > 0 else []):
			_kept.append(load(KvMachine.DIR + "shapes/%s_%s.res" % [what, l]))


## Behind the gates: ground and the backs of houses, so nobody looks into nothing.
func _beyond(lane: KvLane) -> void:
	if not lane.dressed:
		return
	var list := []
	for s: float in [-1.0, 1.0]:
		for q: Array in [["tram street", 118, 156, -1.0, 0.0, 17.6, 40], ["neighbour", 112, 122.2, -1, 7.5, 18, 32], ["neighbour", 116, 124, -1, 9.4, 39.8, 46], ["neighbour", 124, 134, -1, 6.6, 39.8, 46], ["neighbour", 134, 146, -1, 10.2, 39.8, 46]]:
			var b := KvLanePlan.Block.new()
			b.name = q[0]
			b.group = "neighbours"
			var z0: float = q[5] * s
			var z1: float = q[6] * s
			b.lo = Vector3(q[1], level_ + q[3], minf(z0, z1))
			b.hi = Vector3(q[2], level_ + q[4], maxf(z0, z1))
			list.append(b)
	var m := MeshInstance3D.new()
	m.name = "beyond"
	m.mesh = lane.dress.mesh(list)
	m.top_level = true
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


## Where the middle of the rails is, `d` metres north of the middle of the street, and which way they go there.
static func point(d: float) -> Transform3D:
	var s := 1.0 if d >= 0.0 else -1.0
	var r := absf(d)
	var p := Vector3(0, 0, -d)
	var turn := 0.0
	if r > BEND:
		var a := minf((r - BEND) / RADIUS, PI / 2)
		p = Vector3(RADIUS * (1.0 - cos(a)) + maxf(0.0, r - BEND - RADIUS * PI / 2), 0, -s * (BEND + RADIUS * sin(a)))
		turn = -s * a
	return Transform3D(Basis(Vector3.UP, turn), p)


func _physics_process(dt: float) -> void:
	step(dt)


## One moment of the line. Tests call it without waiting for the clock.
func step(dt: float) -> void:
	if still:
		return
	_clock += dt
	if state == AWAY:
		gates = move_toward(gates, 0.0, dt * 0.35)
		_gates()
		_power(1.0, dt)
		var n := int(floorf((minute - FIRST) / EVERY))
		if n < gone:                                      # a new night
			gone = -1
		if n > gone and minute >= FIRST:
			gone = n
			if minute - FIRST - n * EVERY < 0.5:          # who comes later has missed it
				_comes(1.0 if n % 2 == 0 else -1.0)
		return
	var ahead := 0.0 if state == STOPS else INF           # metres to where it has to stand
	if state == COMES:
		ahead = -at
	var person := _in_the_way()
	if person < 9.0:
		if _held == 0.0:
			rang.emit()
		_held += dt
		if fmod(_held, 4.0) < dt:
			rang.emit()
	else:
		_held = 0.0
	ahead = minf(ahead, person - 1.6)
	if gates < 0.98:                                      # it waits for the gates
		ahead = minf(ahead, maxf(0.0, -GATE - HALF_LONG - 0.8 - at) if at < -GATE - HALF_LONG else INF)
	var may := CURVE if absf(at) + 3.0 > BEND else TOP
	may = minf(may, sqrt(2.0 * BRAKE * maxf(ahead - 0.05, 0.0)))
	speed = move_toward(speed, may, dt * (SPEEDUP if may > speed else BRAKE * 2.5))
	at += speed * dt
	match state:
		COMES:
			gates = move_toward(gates, 1.0, dt * 0.4)
			_gates()
			if not _rung and at > -34.0:
				_rung = true
				rang.emit()
			if at > -0.12:
				state = STOPS
				speed = 0.0
				_wait = STANDS
				doors_moved.emit(true)
		STOPS:
			_wait -= dt
			if _wait < 2.0 and _wait + dt >= 2.0:
				doors_moved.emit(false)
				rang.emit()
			doors = move_toward(doors, 1.0 if _wait > 2.0 else 0.0, dt / 1.6)
			tram.doors("left" if side > 0.0 else "right", smoothstep(0.0, 1.0, doors))      # the stop is on the lane's side
			if _wait < 0.0:
				state = LEAVES
		LEAVES:
			if at >= END - 1.0:
				_away()
				return
	_power(0.25 if state == LEAVES and at < 14.0 and speed > 0.1 else 0.7 if speed > 0.5 else 1.0, dt)
	_place()


func _comes(from: float) -> void:
	side = from
	at = -END + 1.0
	speed = CURVE
	doors = 0.0
	_rung = false
	state = COMES
	body.visible = true
	body.process_mode = Node.PROCESS_MODE_INHERIT
	body.get_child(1).disabled = false
	tram.lights(1.0)
	tram.spill_to("left" if side > 0.0 else "right")
	_place()


func _away() -> void:
	state = AWAY
	speed = 0.0
	body.visible = false
	body.get_child(1).set_deferred("disabled", true)
	body.position = Vector3(0, -30, 0)


## The body lies between its two sets of wheels, and each set lies on the rails.
func _place() -> void:
	var a := point((at + KvTram.BOGIE) * side)
	var b := point((at - KvTram.BOGIE) * side)
	var way_ := (a.origin - b.origin).normalized()
	var sway := sin(_clock * 5.1) * 0.0035 * minf(speed / TOP, 1.0)
	body.transform = Transform3D(Basis.looking_at(way_), (a.origin + b.origin) * 0.5) * Transform3D(Basis(Vector3.BACK, sway), Vector3.ZERO)
	var look := atan2(-way_.x, -way_.z)
	var back := 0.0 if side > 0.0 else PI
	tram.steer(wrapf(a.basis.get_euler().y + back - look, -PI, PI), wrapf(b.basis.get_euler().y + back - look, -PI, PI))
	tram.roll(at + END)
	var wheel := body.transform.affine_inverse() * point((at - 4.55) * side).origin           # the pole's wheel stays under the wire
	tram.pole.move("turn", 0.5 + rad_to_deg(atan2(wheel.x, wheel.z)) / 180.0)
	tram.lean(clampf(sin(_clock * 2.3) * speed * 0.05 + (speed - TOP) * 0.02, -1.0, 1.0))


func _gates() -> void:
	var to := smoothstep(0.0, 1.0, gates)
	for g: String in ["gate_north_a", "gate_north_b", "gate_south_a", "gate_south_b"]:
		way.move(g, to)


func _power(to: float, dt: float) -> void:
	var was := _share
	_share = move_toward(_share, to, dt * (6.0 if to < _share else 1.2))
	if _share != was:
		power.emit(_share)


## Metres from the nose to the nearest person on the rails in front of it.
func _in_the_way() -> float:
	var least := INF
	if not people.is_valid():
		return least
	var inv := body.transform.affine_inverse()
	for p: Vector3 in people.call():
		var q := inv * (p - position)
		if absf(q.x) < 1.5 and absf(q.y) < 2.5 and q.z < -HALF_LONG + 1.0 and q.z > -HALF_LONG - 14.0:
			least = minf(least, -q.z - HALF_LONG)
	return least


func wet(much: float) -> void:
	tram.wet(much)
	way.wet(much)


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	way.set_level_once("near" if eye.distance_to(global_position) < 40.0 else "far")
	if body.visible:
		tram.look_from(eye)
