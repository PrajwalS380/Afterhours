class_name Traffic
extends Node3D
## City life (SYS-W11, D-1165): ambient traffic on the phone only. Cars, vans, bikes and auto-rickshaws (the same
## fictional models players drive, AC4) pass along straight lanes with their lights on, keep a gap to the vehicle
## ahead and ease off before the end. Never solid, never on servers; they don't take part in gameplay. Size by tier:
## at most Low 1, Medium 3, High 5 on the road at once. No headlight beams (emissive lamps only) to keep lights cheap.

const MAX := {0: 1, 1: 3, 2: 5}
const MODELS := ["pikoo", "pikoo", "saranga", "saranga", "dabba", "tez", "tez", "tuk", "tuk", "tuk"]
const GAP := 9.0                       ## m kept to the vehicle ahead
const GAP_S := Vector2(2.5, 7.0)       ## seconds between vehicles entering a lane

var lanes: Array = []                   ## [{from: Vector3, to: Vector3}] — vehicles drive from → to, facing along it
var cars: Array = []                    ## [{vehicle, lane, t (m along), speed, cruise}]
var max_cars := 4
var _next_in: Array = []
var _rng := RandomNumberGenerator.new()
var _data := {}
var drivers: Array[StandInHuman] = []   ## D-1608: the people at the wheel, made while the scene loads and used in turn
var drive_everything := true            ## false on Low: only bikes and autos show their driver (cars have dark glass)


func start(seed_value: int, cap := -1) -> void:
	_rng.seed = seed_value
	if cap < 0:
		var g: Node = get_node_or_null("/root/Graphics")
		cap = MAX.get(int(g.get("tier")) if g else 1, 4)
	max_cars = cap
	if DisplayServer.get_name() != "headless":
		VehicleLook.prewarm(MODELS)     # build each model's meshes now, while the scene loads, not mid-drive
		drive_everything = cap > 1
		_hire(cap)
	_next_in.clear()
	for l in lanes:
		_next_in.append(_rng.randf_range(0.0, GAP_S.y))


## People to drive: ordinary passers-by, each their own look, waiting out of sight between trips.
func _hire(count: int) -> void:
	for d in drivers:
		d.queue_free()
	drivers.clear()
	for i in count:
		var h := StandInHuman.new()
		h.driven = true
		AvatarRecipe.random(_rng).apply_to(h)
		h.accent = h.jacket.darkened(0.3)
		h.visible = false
		h.animate = false
		add_child(h)
		drivers.append(h)


func _process(delta: float) -> void:
	step(delta)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	for c: Dictionary in cars:
		var h: StandInHuman = c.driver
		if h == null:
			continue
		var v: Vehicle = c.vehicle
		v.look.seat_person(h, 0, v)
		c.settle = maxf(0.0, c.settle - delta)                       # long enough to take the pose, then only up close
		h.animate = c.settle > 0.0 or (cam != null and cam.global_position.distance_to(h.global_position) < 30.0)


func step(delta: float) -> void:
	for i in lanes.size():
		_next_in[i] -= delta
		if _next_in[i] <= 0.0 and cars.size() < max_cars and _lane_clear_at_start(i):
			_spawn(i)
			_next_in[i] = _rng.randf_range(GAP_S.x, GAP_S.y)
	for c: Dictionary in cars.duplicate():
		var lane: Dictionary = lanes[c.lane]
		var length: float = (lane.from as Vector3).distance_to(lane.to)
		var ahead := _gap_ahead(c)
		var want: float = c.cruise if ahead > GAP * 2.0 else c.cruise * clampf((ahead - GAP) / GAP, 0.0, 1.0)
		c.speed = move_toward(c.speed, want, (4.0 if want < c.speed else 2.0) * delta)
		c.t += c.speed * delta
		var v: Vehicle = c.vehicle
		v.speed = c.speed
		v.braking = want < c.speed - 0.5
		if c.t >= length:
			cars.erase(c)
			if c.driver:
				(c.driver as StandInHuman).visible = false
			v.queue_free()
			continue
		v.global_position = (lane.from as Vector3).lerp(lane.to, c.t / length)


func _gap_ahead(c: Dictionary) -> float:
	var best := INF
	for o: Dictionary in cars:
		if o != c and o.lane == c.lane and o.t > c.t:
			best = minf(best, o.t - c.t)
	return best


func _lane_clear_at_start(i: int) -> bool:
	for o: Dictionary in cars:
		if o.lane == i and o.t < GAP * 1.5:
			return false
	return true


func _spawn(i: int) -> void:
	var id: String = MODELS[_rng.randi() % MODELS.size()]
	if not _data.has(id):
		_data[id] = load("res://game/data/vehicles/%s.tres" % id)
	var d: VehicleData = _data[id]
	var v := Vehicle.create(d, DisplayServer.get_name() != "headless")
	v.ambient = true
	v.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF     # moved every frame, not every tick: nothing to smooth
	var lane: Dictionary = lanes[i]
	var dir: Vector3 = ((lane.to as Vector3) - lane.from).normalized()
	add_child(v)
	if v.look:                         # far beyond the arch: no shadows (each would be drawn twice)
		for g in v.look.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.global_position = lane.from
	v.rotation.y = atan2(-dir.x, -dir.z)
	var cruise := minf(d.max_speed * 0.45, _rng.randf_range(7.0, 12.0))
	var who: StandInHuman = null
	if v.look and (drive_everything or d.kind != "car"):
		for h in drivers:
			if not h.visible:
				who = h
				break
	if who:
		who.visible = true
		v.look.seat_person(who, 0, v)
	cars.append({"driver": who, "settle": 1.0, "vehicle": v, "lane": i, "t": 0.0, "speed": cruise, "cruise": cruise})
