class_name KvStopped
extends Node3D
## The Stopped (K-34, chapter 58): people who were outside when time stopped. Pale, dry and silent they stand along the walls
## in the pose they had, with the rain hanging still around them. In the great storm they wake, one after the other from
## the sea on, and walk up the lane to the last shelter. Before it they stop again.
##   var stopped := KvStopped.new()
##   stopped.setup(lane, rain)                       # before add_child
##   stopped.new_night(seed, 12)                     # the same seed is the same night, on every phone
##   stopped.update(dt, storm_s, eye)                # each picture. storm_s: seconds since the storm began, below 0 before
##   KvStopped.way(who, storm_s, plan) → {at, yaw, walked, walks}      # where one is: from seed and time alone
## Only looked at: no body, no rule, no sound of their own. Two draws for all of them, and real bodies nearer than 8 m.

const NEAR := 8.0                        ## m: nearer than this a real KvBody
const BACK := 9.2
const FADE := 0.30
const BODIES := [2, 3, 4]                ## at once: weak, middle, strong phone
const SETTLE := 26                       ## moves before a body that stands is shown: nobody may see it find its pose
const SEA_MPS := 6.0                     ## the waking runs up the lane that fast
const RISE_S := 2.4
const FROM := 5.0                        ## x, along the lane
const TO := 76.0
const END := [66.0, 85.0]                ## there they stop, along both walls, and leave a way between them
const DROPS := [22, 40, 60]
const SIDE := 0.62                       ## m from the middle they walk, beside the steps of the doors
const WALL := 1.18                       ## and stand, at both ends
const APART := 0.85                      ## between two of them beside each other
const OFF_M := 2.2                       ## of way from the wall to the line they walk

class One:
	var i := 0                           ## number of the pose
	var own := 0.0
	var at := Vector2.ZERO               ## x, z
	var yaw := 0.0
	var side := 1.0                      ## z they walk at, + or −
	var goal := 0.0
	var wakes := 0.0                     ## s after the storm began
	var pace := 0.6
	var body: KvBody
	var things: Array[Node3D] = []
	var moved := 0
	var shown := 1.0                     ## of the light figure
	var last := Vector3.INF
	var seen := Vector2.INF              ## online: where it is drawn
	var turn := 0.0
	var berth := Vector3.INF             ## one of a wreck's crew: where it sits, in the rock's metres
	var here := Vector3.INF              ## where it is drawn

var crew: KvCrew                         ## for where the ship is
var people: Array[One] = []
var where := Callable()                  ## (i) -> {at, yaw, walked, walks, speed}: from the brain, once they walk (D-1833)
var _heard := {}                         ## online: the last that the server said
var figures := KvStoppedFigures.new()
var drops := MultiMeshInstance3D.new()
var lane: KvLane
var plan: KvLanePlan
var ground := Callable()                 ## for the feet of a real body, as KvFolk.ground
var most := 3
var _air: Environment
var _moon: DirectionalLight3D
var _light_in := 0.0
var _room := PackedVector2Array()


func setup(l: KvLane, rain: KvRain = null) -> void:
	name = "Stopped"
	lane = l
	plan = l.plan
	var tier := clampi(Graphics.tier, 0, 2)
	most = BODIES[tier]
	add_child(figures)
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/stopped/kv_stopped_drops.gdshader")
	if rain:
		rain.give_to(m)
	KvFog.join(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _ring(DROPS[tier])
	mm.instance_count = KvStoppedLook.POSES.size()
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-10, -2, -10), Vector3(140, 20, 20))
	drops.multimesh = mm
	drops.material_override = m
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(drops)


func sky(air: Environment, moon: DirectionalLight3D) -> void:
	_air = air
	_moon = moon


func new_night(seed_: int, many: int) -> void:
	for o in people:
		_unbody(o)
	people = who(seed_, many, plan)


## Who stands where tonight. The same on every phone and on a server.
static func who(seed_: int, many: int, plan_: KvLanePlan) -> Array[One]:
	var out: Array[One] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_, "stopped"])
	many = clampi(many, 0, KvStoppedLook.POSES.size())
	var which := range(KvStoppedLook.POSES.size())
	for j in range(which.size() - 1, 0, -1):
		var q := rng.randi_range(0, j)
		var was: int = which[j]
		which[j] = which[q]
		which[q] = was
	var near := _near(plan_)
	var last := [Vector2(-9, -9), Vector2(-9, -9)]                    # x and goal of the one before, on each side
	for n in many:
		var o := One.new()
		o.i = which[n]
		o.own = rng.randf()
		o.side = 1.0 if n % 2 else -1.0
		var x := FROM + (TO - FROM) * (n + 0.2 + 0.6 * rng.randf()) / many
		o.goal = lerpf(END[0], END[1], float(n / 2) / maxf(many / 2.0 - 1.0, 1.0))
		var first := maxf(x, last[n % 2].x + 2.0)
		for j in 80:                                                 # not before a door or in a thing, and with a way out that is free
			x = first + ceili(j * 0.5) * (0.3 if j % 2 else -0.3)
			o.at = Vector2(x, WALL * o.side)
			if x >= last[n % 2].x + 2.0 and _free(x, o.side) and _way_is_clear(near, plan_, o):
				break
		o.goal = maxf(maxf(o.goal, x + 3.0), last[n % 2].y + APART)
		for j in 60:
			if _end_is_clear(near, plan_, o):
				break
			o.goal += 0.1
		last[n % 2] = Vector2(x, o.goal)
		var p: Dictionary = KvStoppedLook.POSES[o.i]
		if p.has("wall"):
			o.yaw = 0.0 if o.side > 0.0 else PI
		else:
			o.yaw = (PI if o.side > 0.0 else 0.0) + rng.randf_range(-1.25, 1.25)      # the back to the wall, more or less
		if p.id == "stride":                                         # runs along the lane, away from the sea
			o.yaw = PI / 2 + rng.randf_range(-0.2, 0.2)
		o.wakes = 1.0 + o.at.x / SEA_MPS + 5.0 * o.own
		o.pace = KvStoppedLook.look_of(o.i).pace
		out.append(o)
	for n in range(out.size() - 3, -1, -1):                          # nobody walks through whoever is before them
		out[n].pace = minf(out[n].pace, out[n + 2].pace)
		out[n].wakes = maxf(out[n].wakes, out[n + 2].wakes - (out[n + 2].at.x - out[n].at.x - 1.4) / out[n].pace)
	return out


## Everything of the lane that somebody would stand in, steps before the doors too.
static func _near(plan_: KvLanePlan) -> Array:
	return plan_.blocks.filter(func(b: KvLanePlan.Block) -> bool:
		return b.hi.z > -2.0 and b.lo.z < 2.0 and b.hi.x > -1.0 and b.lo.x < 100.0 and b.name not in ["street", "drain"])


static func _clear(near: Array, plan_: KvLanePlan, x: float, z: float, radius: float) -> bool:
	var y := KvPasserPlan.height(plan_, x, z)
	for b: KvLanePlan.Block in near:
		if x > b.lo.x - radius and x < b.hi.x + radius and z > b.lo.z - radius and z < b.hi.z + radius \
				and b.top(x, clampf(z, b.lo.z, b.hi.z)) > y + 0.06 and b.bottom(x, z) < y + 1.95:
			return false
	return true


static func _way_is_clear(near: Array, plan_: KvLanePlan, o: One) -> bool:
	for j in 10:
		var x := o.at.x + j * OFF_M / 9.0
		if not _clear(near, plan_, x, _z(o, x), 0.20):
			return false
	return true


static func _end_is_clear(near: Array, plan_: KvLanePlan, o: One) -> bool:
	for j in 10:
		var x := o.goal - j * OFF_M / 9.0
		if not _clear(near, plan_, x, _z(o, x), 0.24):
			return false
	return true


## The line they walk: off the wall, along the lane (nearer to its middle between the two deep steps at x 7 to 12), to the wall again.
static func _z(o: One, x: float) -> float:
	var line := SIDE + 0.08 * o.own - 0.24 * smoothstep(5.0, 7.2, x) * (1.0 - smoothstep(12.0, 14.2, x))
	var off := smoothstep(0.0, OFF_M, x - o.at.x) * (1.0 - smoothstep(-OFF_M, 0.0, x - o.goal))
	return o.side * lerpf(WALL, line, off)


static func _free(x: float, side: float) -> bool:
	for s: Array in KvShelters.PLACES:
		if signf(s[5].y) == -side and absf(x - s[5].x) < 1.25:
			return false
	return true


## Where one of them is `t` seconds into the storm, from nothing but the night's seed and this time.
static func way(o: One, t: float, plan_: KvLanePlan) -> Dictionary:
	var s := maxf(t - o.wakes - RISE_S * 0.6, 0.0)
	var all := o.goal - o.at.x
	var went := o.pace * (s - 0.8 * (1.0 - exp(-s / 0.8)))           # nobody is at full pace at once
	var done := clampf(went, 0.0, all)
	var at := Vector2(o.at.x + done, _z(o, o.at.x + done))
	var up := smoothstep(0.0, 1.0, clampf((t - o.wakes) / RISE_S, 0.0, 1.0))
	var walks := up * (1.0 - smoothstep(all - 0.7, all, done))
	var slope := (_z(o, at.x + 0.3) - _z(o, at.x - 0.3)) / 0.6
	var yaw := lerp_angle(o.yaw, atan2(1.0, slope), up)
	return {"at": Vector3(at.x, KvPasserPlan.height(plan_, at.x, at.y), at.y), "yaw": yaw, "walked": done, "walks": walks,
		"speed": 0.0 if done >= all or s <= 0.0 else o.pace * (1.0 - exp(-s / 0.8))}


## They get up as `way()` says; from then on the brain has them.
func _now(i: int, storm_s: float, dt: float) -> Dictionary:
	var o := people[i]
	if o.berth.is_finite():
		return _aboard(i, o, dt)
	if not where.is_valid() and _heard.is_empty():
		return way(o, storm_s, plan)                 # nobody thinks for them: only to look at
	if storm_s < o.wakes + RISE_S or not where.is_valid() and (i >= _heard.all.size() or not _heard.all[i].awake):
		var w := way(o, minf(storm_s, o.wakes + RISE_S * 0.6), plan)
		w.walks = 0.0
		return w
	if where.is_valid():
		return where.call(i)
	var h: Dictionary = _heard.all[i]
	var to: Vector2 = h.at
	if not h.has("seen"):
		h.seen = o.seen if o.seen.is_finite() and o.seen.distance_to(to) < 3.0 else to
		h.turn = o.turn
		h.far = 0.0
	h.far = minf(h.far + dt * h.speed, 0.6)
	h.seen = (h.seen as Vector2).lerp(to + Vector2(sin(h.yaw), cos(h.yaw)) * h.far, 1.0 - exp(-7.0 * dt))
	h.turn = lerp_angle(h.turn, h.yaw, 1.0 - exp(-7.0 * dt))
	o.seen = h.seen
	o.turn = h.turn
	return {"at": Vector3(h.seen.x, KvPasserPlan.height(plan, h.seen.x, h.seen.y), h.seen.y), "yaw": h.turn,
		"walked": h.walked + h.far, "walks": clampf(h.speed / 0.4, 0.0, 1.0), "speed": h.speed}


## One of the crew: it goes with its ship.
func _aboard(i: int, o: One, dt: float) -> Dictionary:
	var to := crew._now()
	if where.is_valid():
		o.here = where.call(i).at
		return where.call(i)
	var h: Dictionary = _heard.all[i] if i < _heard.get("all", []).size() else {}
	if h.is_empty() or not h.has("on"):
		o.here = to * o.berth
		return {"at": o.here, "yaw": o.yaw, "walked": 0.0, "walks": 0.0, "speed": 0.0}
	var on: Vector3 = o.get_meta("on", h.on)
	on = h.on if on.distance_to(h.on) > 3.0 else on.lerp(h.on, 1.0 - exp(-6.0 * dt))
	o.set_meta("on", on)
	o.turn = lerp_angle(o.turn, h.yaw, 1.0 - exp(-7.0 * dt))
	o.here = to * on
	return {"at": o.here, "yaw": o.turn, "walked": h.walked, "walks": clampf(h.speed / 0.4, 0.0, 1.0), "speed": h.speed}


## From the server, five times a second.
func hear(s: Dictionary) -> void:
	if not s.is_empty() and s.tick > int(_heard.get("tick", -1)):
		_heard = s


## Where the ones are that the server lets walk.
func walking() -> Array:
	var out := []
	for i in _heard.get("all", []).size():
		if _heard.all[i].awake and i < people.size() and people[i].berth.is_finite():
			out.append(people[i].here)
		elif _heard.all[i].awake and i < people.size() and people[i].seen.is_finite():
			var at := people[i].seen
			out.append(Vector3(at.x, KvPasserPlan.height(plan, at.x, at.y), at.y))
	return out


## A blow or a shot met this one: it is pushed, and comes again.
func struck(i: int, push: Vector3) -> void:
	if i < people.size() and people[i].body:
		people[i].body.jolt(push.limit_length(2.0))


func update(dt: float, storm_s: float, eye: Vector3) -> void:
	if not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	var front := -cam.global_basis.z if cam else Vector3.ZERO
	var now := range(people.size()).map(func(i: int) -> Dictionary: return _now(i, storm_s, dt))
	_choose(now, eye)
	figures.begin()
	var mm := drops.multimesh
	var n := 0
	for k in people.size():
		var o := people[k]
		var w: Dictionary = now[k]
		if o.body:
			_move(o, w, dt)
			if o.moved >= SETTLE:
				o.body.visible = true
				o.shown = move_toward(o.shown, 0.0, dt / FADE)
		else:
			o.shown = move_toward(o.shown, 1.0, dt / FADE)
		var at: Vector3 = w.at
		if cam and (at + Vector3.UP - eye).dot(front) < -2.5:
			continue
		figures.one(o.i, Transform3D(Basis(Vector3.UP, w.yaw), at), float(w.walked) / KvStoppedFigures.stride(o.i), w.walks, o.shown)
		var woke := storm_s - o.wakes
		if woke < 1.0 and at.distance_squared_to(eye) < 700.0:
			mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, o.own * TAU), at))
			mm.set_instance_custom_data(n, Color(maxf(woke, -1.0), o.own, 1.0, 0.0))
			n += 1
	mm.visible_instance_count = n
	drops.visible = n > 0
	figures.end()
	_light_in -= dt
	if _light_in <= 0.0 and lane.lights:
		_light_in = 0.1
		figures.light(lane.lights.lamps, _air, _moon)


# ---------------------------------------------------------------- real bodies near you

func _choose(now: Array, eye: Vector3) -> void:
	var by := []
	for k in people.size():
		var far := (now[k].at as Vector3).distance_to(eye + Vector3.DOWN)
		if far < (BACK if people[k].body else NEAR):
			by.append([far - (0.8 if people[k].body else 0.0), k])
	by.sort()
	var want := {}
	for j in mini(by.size(), most):
		want[by[j][1]] = true
	for k in people.size():
		if people[k].body and not want.has(k):
			_unbody(people[k])
	for k: int in want:
		if people[k].body == null:
			_embody(people[k], now[k])
			return                                                   # one each picture


func _embody(o: One, w: Dictionary) -> void:
	var b := KvBody.new()
	var look := KvStoppedLook.look_of(o.i)
	b.who = look.body
	if o.berth.is_finite():
		b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": o.here.y, "n": Vector3.UP}
	elif ground.is_valid():
		b.steps.ground = ground
	else:
		b.steps.ground = func(p: Vector3) -> Dictionary: return {"y": KvPasserPlan.height(plan, p.x, p.z), "n": Vector3.UP}
	add_child(b)
	KvStoppedLook.dress(b, o.i)
	b.place(w.at, w.yaw)
	b.steps.phase = fposmod(float(w.walked) / KvStoppedFigures.stride(o.i), 1.0)
	b.visible = false
	o.body = b
	o.moved = 0
	o.last = Vector3.INF
	for what: String in KvPasserLook.carried(look):
		var t := KvPasserThing.make(what)
		b.add_child(t)
		t.set_meta("what", what)
		o.things.append(t)


func _unbody(o: One) -> void:
	if o.body:
		o.body.queue_free()
		o.body = null
		o.things.clear()


## Whoever stands costs nothing: once the pose is found, the body isn't moved any more.
func _move(o: One, w: Dictionary, dt: float) -> void:
	var stands: bool = w.walks <= 0.0
	if stands and o.moved >= SETTLE and o.last == w.at:
		return
	var way_ := Vector3(sin(w.yaw), 0, cos(w.yaw)) * float(w.speed)
	for j in 2 if o.moved < SETTLE else 1:
		KvStoppedLook.pose(o.body, o.i, 1.0 - float(w.walks))
		o.body.move(1.0 / 30.0 if o.moved < SETTLE else dt, w.at, w.yaw, way_)
		o.moved += 1
	o.last = w.at if o.moved >= SETTLE else Vector3.INF
	var look := KvStoppedLook.look_of(o.i)
	for t in o.things:
		t.transform = KvPasserLook.place(o.body, look, t.get_meta("what"))


static func _ring(many: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	for i in many:
		var a := rng.randf() * TAU
		var r := 0.42 + 0.62 * sqrt(rng.randf())
		var at := Vector3(sin(a) * r, 0.12 + 2.2 * (i + rng.randf()) / many, cos(a) * r)
		var from := v.size()
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(at)
			uv.append(c)
		ix.append_array([from, from + 1, from + 2, from, from + 2, from + 3])
	var a_ := []
	a_.resize(Mesh.ARRAY_MAX)
	a_[Mesh.ARRAY_VERTEX] = v
	a_[Mesh.ARRAY_TEX_UV] = uv
	a_[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a_)
	return m
