class_name KvFolk
extends Node3D
## Gives the people of a place their bodies: who is near the camera walks with a real KvBody, the others are only a
## minute in a timetable (KvResident). Bodies are made a few at a time, so nothing jerks when you turn a corner.

const NEAR := 38.0                       ## m: a body
const FAR := 46.0                        ## m: the body goes again
const MAX_NEAR := 8                      ## bodies at once on a middle phone (contract 7 sets it for each class)
const SMOOTH := 0.25                     ## s

signal met(id: String)                   ## somebody came within 2.5 m for the first time tonight

var minute := 0.0                        ## of the night, the server's clock
var people := {}                         ## id → KvResident
var max_near := MAX_NEAR
var ground := func(p: Vector3) -> Dictionary: return {"y": p.y, "n": Vector3.UP}
var level := func(_p: Vector3) -> float: return 0.0     ## about how high the floor is there, before anybody stood on it
var still := false                       ## 3:17: everybody stands, except those the story moves
signal stepped(id: String, spot: Vector3, weight: float)

var stopped := false                     ## 3:17: they don't even breathe. Only `awake` go on
var awake := ["farid"]
var hands_up := {}                       ## id → true: somebody aims at them
var face := {}                           ## id → yaw: who sits somewhere on purpose
var bodies := {}                         ## id → KvBody
var look := {}                           ## id → place: what somebody looks at on purpose
var elsewhere := {}                      ## id → KvRunner: not in the timetable just now
var _at := {}                            ## id → where the body is
var _yaw := {}
var _met := {}
var _stopped := {}                       ## id → s
var _wait := 0.0


## Lane metres → the world.
static func world(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, -p.y)


func update(dt: float, eye: Vector3, player: Vector3, wet := 0.0) -> void:
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.2
		_choose(eye)
	for id: String in bodies:
		_move(id, dt, player, wet)


## Who is near enough; at most one new body each time.
func _choose(eye: Vector3) -> void:
	var by := []
	for id: String in people:
		if elsewhere.has(id):
			continue
		var w: Dictionary = people[id].where(minute)
		by.append([Vector2(w.at.x - eye.x, -w.at.y - eye.z).length(), id])
	by.sort()
	var want := {}
	for i in mini(by.size(), max_near):
		if by[i][0] < (FAR if bodies.has(by[i][1]) else NEAR):
			want[by[i][1]] = true
	for id: String in bodies.keys():
		if not want.has(id):
			bodies[id].queue_free()
			bodies.erase(id)
	for id: String in want:
		if not bodies.has(id):
			_embody(id)
			return


## The timetable changed while nobody looked: the body comes anew, where the person is now.
func again(id: String) -> void:
	if bodies.has(id):
		bodies[id].queue_free()
		bodies.erase(id)


func _embody(id: String) -> void:
	var b := KvBody.new()
	b.who = id
	b.steps.ground = ground
	add_child(b)
	var w: Dictionary = people[id].where(minute)
	var at := world(w.at)
	at.y = level.call(at)
	at.y = _y(at, at.y)
	_at[id] = at
	_yaw[id] = _toward(w, id)
	b.place(at, _yaw[id])
	b.steps.stepped.connect(func(_f: int, spot: Vector3, weight: float) -> void: stepped.emit(id, spot, weight))
	bodies[id] = b


func _move(id: String, dt: float, player: Vector3, wet: float) -> void:
	var stops := stopped and id not in awake
	if stops:
		_stopped[id] = float(_stopped.get(id, 0.0)) + dt
		if _stopped[id] > 0.45:               # a foot in the air finds the ground first
			return
	else:
		_stopped.erase(id)
	var b: KvBody = bodies[id]
	var was: Vector3 = _at[id]
	var v := Vector3.ZERO
	if not still and not stops:
		var w: Dictionary = people[id].where(minute)
		var to := world(w.at)
		var gap := Vector3(to.x - was.x, 0, to.z - was.z)
		v = (gap / SMOOTH).limit_length(float(people[id].data.get("pace", KvResident.PACE)) * 1.35)
		if gap.length() < 0.02:
			v = Vector3.ZERO
		if gap.length() > 12.0:               # the clock jumped: be there, don't race there
			to.y = level.call(to)
			was = Vector3(to.x, _y(to, to.y), to.z)
			v = Vector3.ZERO
		var yaw := _toward(w, id)
		if v.length() > 0.2:
			yaw = atan2(v.x, v.z)
		_yaw[id] = rotate_toward(_yaw[id], yaw, dt * 4.0)
	var now := was + v * dt
	now.y = lerpf(was.y, _y(now, was.y), 1.0 - exp(-12.0 * dt))
	_at[id] = now
	var far := now.distance_to(player)
	b.look_at_point = look[id] if look.has(id) else player + Vector3.UP * 1.6 if far < 4.0 and not still else Vector3.INF
	if far < 2.5 and not _met.has(id):
		_met[id] = true
		met.emit(id)
	b.set_wet(wet)
	b.hands_up = move_toward(b.hands_up, 1.0 if hands_up.has(id) else 0.0, dt * 2.6)
	b.move(dt, now, _yaw[id], v)


## Standing still, people face what they do: their work is by the wall, so they look out into the lane.
func _toward(w: Dictionary, id: String) -> float:
	if face.has(id) and not w.walking:
		return face[id]
	if w.walking:
		return atan2(w.facing.x, -w.facing.y)
	var out := Vector3(0.0, 0.0, 1.0 if (w.at as Vector2).y > 0.0 else -1.0)
	return atan2(out.x, out.z) + 0.5 * sin(float(hash(id) % 628) / 100.0)


## Where somebody is, with or without a body.
func at(id: String) -> Vector3:
	if elsewhere.has(id):
		return elsewhere[id].at()
	if bodies.has(id):
		return _at[id]
	var p := world(people[id].where(minute).at)
	p.y = level.call(p)
	return p


func _y(p: Vector3, or_else: float) -> float:
	var g: Dictionary = ground.call(Vector3(p.x, or_else, p.z))
	return float(g.get("y", or_else))


## For the one button: everybody in reach can be talked to.
func options() -> Array:
	var out := []
	for id: String in bodies:
		if stopped and id not in awake:
			continue
		out.append(KvOptions.of_person(id, _at[id] + Vector3.UP))
	return out
