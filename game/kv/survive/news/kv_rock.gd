class_name KvRock
extends Node3D
## The rock of level 25 as bodies; KvRockLook shows it (K-40). It has the words of the other last shelters
## (KvPortHall): open, light_up, call_out, door, tip, fire_at. Its top is inside.
##   rock.setup(plan, rules, places); rock.quakes → (how hard, 0 to 1), four times a second while the ground moves

signal slammed                           ## it has no doors: it never does. Kept so that all last shelters speak alike
signal quakes(hard: float)
signal pushed                            ## the first blow: everybody falls

var plan: KvLanePlan
var rules: KvSurvive
var places := 4
var floor_ := 0.0
var fire := OmniLight3D.new()
var body := AnimatableBody3D.new()
var slab := AnimatableBody3D.new()
var tooth: KvTooth
var ways: KvWays: set = _climbs           ## where its climbs are added
var riders := Callable()                 ## () → [PlayerBody]: who has to go up with it
var _lit: Array[float] = []
var _goal: Array[float] = []
var _glows := ShaderMaterial.new()
var _flames := ShaderMaterial.new()
var _roar := AudioStreamPlayer3D.new()
var _beam := 0.0
var _beam_goal := 0.0
var _t := 0.0
var _shake_in := 0.0
var _was_pushed := false
var _burns := 0.0
var _was_s := -1.0
var _hands := []                         ## [{l: the ladder in KvWays, foot, head, wreck, breaks, name}]


func setup(plan_: KvLanePlan, rules_: KvSurvive, places_: int) -> void:
	plan = plan_
	rules = rules_
	places = clampi(places_, 1, KvBoatHall.MOST)
	floor_ = float(plan.data.foot)


## s since the great storm began, below 0 before it.
func since() -> float:
	return rules.t - rules.long * KvSurvive.STILL - KvSurvive.STILL_S if rules.phase in ["storm", "closed"] else -1.0


func ready_() -> bool:
	return KvRockPlan.ready(since())


func top() -> float:
	return floor_ + KvRockPlan.rise(since()) + KvRockPlan.TOP


func _ready() -> void:
	name = "Rock"
	_lit.resize(KvBoatHall.MOST)
	_lit.fill(0.0)
	_goal.resize(KvBoatHall.MOST)
	_goal.fill(0.0)
	_glows.shader = preload("res://game/kv/world/hall/kv_hall_light.gdshader")
	_glows.set_shader_parameter("lit", _lit)
	for b: AnimatableBody3D in [body, slab]:
		b.sync_to_physics = false
		b.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
		add_child(b)
	var look := MeshInstance3D.new()
	look.name = "look"
	body.add_child(look)                     # only the skin of the tooth hangs on it
	tooth = KvTooth.put(body)
	var c: CollisionShape3D
	var s := KvRockPlan.SLAB
	var plate := MeshInstance3D.new()
	plate.name = "plate"
	plate.mesh = BoxMesh.new()
	plate.mesh.size = s
	plate.material_override = KvSurfaces.material("slab", true, true)
	plate.position = Vector3(-s.x * 0.5, -s.y * 0.5, 0)
	slab.add_child(plate)
	c = CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = s
	c.position = plate.position
	slab.add_child(c)
	c = CollisionShape3D.new()                # and what is under it is stone too: nobody walks in there
	var wedge := ConvexPolygonShape3D.new()
	var half := s.z * 0.5 - 0.12
	wedge.points = PackedVector3Array([Vector3(-0.2, -0.2, half), Vector3(-0.2, -0.2, -half), Vector3(-s.x, -0.2, half), Vector3(-s.x, -0.2, -half), Vector3(-s.x, -9.0, half), Vector3(-s.x, -9.0, -half)])
	c.shape = wedge
	slab.add_child(c)
	_summit()
	_roar.bus = KvSound.WORLD
	_roar.stream = KvEdge.make_thunder()
	_roar.unit_size = 60.0
	_roar.max_distance = 500.0
	_roar.position = Vector3(KvRockPlan.AT.x, 4, KvRockPlan.AT.y)
	add_child(_roar)
	_stand()


## Who sees it gets the looks of K-40; a server only has the bodies.
func dress(lane: KvLane, far: KvFar) -> KvRockLook:
	var l := KvRockLook.new()
	l.setup(self, lane, far)
	l.dress_body(body, slab)
	var skin: Material = (body.get_node("look") as MeshInstance3D).material_override
	for m: MeshInstance3D in tooth.find_children("*", "MeshInstance3D", true, false):
		m.material_override = skin
	add_child(l)
	return l


## On the top: a fire basket, and the mast of a ship that the rock took with it, with one lamp for each place.
func _summit() -> void:
	var b := KvBuild.new()
	var up := KvRockPlan.TOP
	b.thing("oil_drum", KvBuild.at(Vector3(0, up - 0.05, 0)), 700)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	b.rod([Vector3(-3.9, up - 1.0, -1.8), Vector3(-3.2, up + 9.0, -2.6)], 0.13, Color(0.20, 0.13, 0.08, 0.85), 7)
	b.rod([Vector3(-4.9, up + 6.2, -0.4), Vector3(-1.9, up + 6.9, -4.4)], 0.07, Color(0.20, 0.13, 0.08, 0.85), 6)
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	for i in 5:
		b.rod([Vector3(-4.6 + i * 0.6, up + 6.3 + i * 0.13, -0.8 - i * 0.8), Vector3(-4.4 + i * 0.6, up + 4.4 + 0.4 * sin(i * 2.1), -0.7 - i * 0.8)], 0.02, Color(0.42, 0.34, 0.20, 0.95), 3)
	var m := MeshInstance3D.new()
	m.mesh = b.mesh(KvThings.material())
	body.add_child(m)
	b = KvBuild.new()
	for i in places:
		KvBoatHall._card(b, Vector3(-3.4, up + 2.0 + 6.0 * (i + 0.5) / places, -2.2), i, KvBoatHall.WARM, 0.95)
	KvBoatHall._card(b, Vector3(-3.2, up + 9.2, -2.6), 200, Color(0.58, 0.56, 0.50), 1.0, 80.0)
	m = MeshInstance3D.new()
	m.mesh = b.mesh(_glows)
	m.custom_aabb = AABB(Vector3(-15, up, -15), Vector3(30, 100, 30))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(m)
	var flames := MeshInstance3D.new()
	flames.name = "flames"
	flames.mesh = KvBoatHall._fire_mesh()
	_flames.shader = preload("res://game/kv/world/court/kv_court_fire.gdshader")
	KvFog.join(_flames)
	flames.material_override = _flames
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames.position = Vector3(0, up + 0.75, 0)
	body.add_child(flames)
	fire.light_color = Color(1.0, 0.56, 0.24)
	fire.omni_range = 14.0
	fire.position = Vector3(0, up + 1.5, 0)
	body.add_child(fire)


# ---------------------------------------------------------------- what the night asks for

## A place before it on the quay, `out` metres from the hinge, or on its top (below 0).
func door(_i: int, out: float) -> Vector3:
	if out < 0.0:
		return Vector3(KvRockPlan.AT.x, top(), KvRockPlan.AT.y)
	return Vector3(KvRockPlan.HINGE + 1.5 + out * 0.4, floor_, KvRockPlan.AT.y)


func fire_at() -> Vector3:
	return Vector3(KvRockPlan.AT.x, top(), KvRockPlan.AT.y)


func tip() -> Vector3:
	return Vector3(KvRockPlan.AT.x, floor_ + 20.0, KvRockPlan.AT.y)


func open(_yes: bool) -> void:
	pass


func light_up(n: int) -> void:
	for i in KvBoatHall.MOST:
		var on := i < mini(n, places)
		if on and _goal[i] == 0.0:
			_lit[i] = 3.2
		_goal[i] = 1.0 if on else 0.0


func call_out(yes: bool) -> void:
	_beam_goal = 1.0 if yes else 0.0


func _stand() -> void:
	var s := since()
	plan.rock = KvRockPlan.rise(s) if ready_() else -INF
	body.position = Vector3(KvRockPlan.AT.x, floor_ + KvRockPlan.rise(s), KvRockPlan.AT.y)
	body.visible = s >= KvRockPlan.COMES
	tooth.stand(s)
	slab.position = Vector3(KvRockPlan.HINGE, floor_ + 0.03, KvRockPlan.AT.y)
	slab.rotation.z = -KvRockPlan.tilt(s)
	slab.visible = s >= KvRockPlan.FOOT


## The climbs of its three ways, for everybody's hands. They move with it, and with the wreck.
func _climbs(w: KvWays) -> void:
	ways = w
	for c: Dictionary in KvTooth.plan().climbs:
		var l := [Vector3.ZERO, Vector3.ZERO, Vector3(c.out[0], 0, c.out[1]), "ladder" if str(c.name).ends_with("ladder") or c.name == "main_mast" else "pins"]
		_hands.append({"l": l, "foot": Vector3(c.foot[0], c.foot[1], c.foot[2]), "head": Vector3(c.head[0], c.head[1], c.head[2]), "wreck": c.way == "masts", "breaks": float(c.breaks_at), "name": c.name})
		if c.name == "fallen_mast":            # through the hole in the stern, not past it
			l.append(Vector3.ZERO)
			_hands[-1].end = KvRockWay.all().masts.filter(func(p: Dictionary) -> bool: return p.kind == "mast")[0].at
	_hold()


func _hold() -> void:
	var s := since()
	var to := KvTooth.wreck_at(s) * KvTooth.wreck_at(0.0).affine_inverse()
	for h: Dictionary in _hands:
		h.l[0] = body.position + (to * h.foot if h.wreck else h.foot)
		h.l[1] = body.position + (to * h.head if h.wreck else h.head)
		if h.has("end"):
			h.l[4] = body.position + to * (h.end as Vector3) + Vector3(0, 0.02, 0)
		var there: bool = ready_() and s < h.breaks
		if there and not ways.moves(h.l):
			ways.ladders.append(h.l)
			ways.moving.append(h.l)
		elif not there and ways.moves(h.l):
			for list: Array in [ways.ladders, ways.moving]:
				for i in range(list.size() - 1, -1, -1):
					if is_same(list[i], h.l):
						list.remove_at(i)
			if riders.is_valid():
				for b: PlayerBody in riders.call():
					if b.is_climbing() and (b._ladder[0] as Vector3).distance_to(h.l[0]) < 0.5:
						b.stop_climbing()


## Is somebody on it, or on something that belongs to it?
func on_board(p: Vector3) -> bool:
	return ready_() and p.y > body.position.y - 2.0 and (KvRockPlan.on_it(p.x, p.z) or aboard(p - body.position, since()))


## Is a place (in the rock's metres) on board, or on the masts?
static func aboard(p: Vector3, s: float) -> bool:
	if KvTooth.state("piece_wreck", s) not in ["rest", "warns"]:
		return false
	var q := KvTooth.wreck_at(s).affine_inverse() * p
	var h: Dictionary = KvTooth.plan().wreck
	return absf(q.x) < float(h.beam) * 0.5 + 0.7 and absf(q.z) < float(h.long) * 0.5 + 0.7 and q.y > float(h.hold) - 0.5 and q.y < 19.0


## Who is on ground that moves goes with it: up with the rock, along with the wreck.
func _carry(was_s: float, was_at: Vector3) -> void:
	if not ready_() or not riders.is_valid() or was_s < KvRockPlan.FOOT:
		return
	var s := since()
	var turn := KvTooth.wreck_at(s) * KvTooth.wreck_at(was_s).affine_inverse()
	for b: PlayerBody in riders.call():
		b.platform_floor_layers = 0            # we carry them, all of them the same way; the engine does it only for who stands
		var p := b.global_position
		if KvRockPlan.on_slab(p.x, p.z):
			var y := KvQuarterPlan.level(plan, p.x, p.z)
			if p.y < y and p.y > y - 1.0:
				b.global_position.y = y + 0.005
		else:
			var on := p - was_at
			var ship := aboard(on, was_s)
			if ship or KvRockPlan.on_it(p.x, p.z) and on.y > -2.0:
				b.carried(body.position - was_at + (turn * on - on if ship else Vector3.ZERO))


func _physics_process(dt: float) -> void:
	var was_at := body.position
	_stand()
	if ways:
		_hold()
	var s := since()
	_carry(_was_s, was_at)
	_was_s = s
	if s >= KvRockPlan.COMES and not _was_pushed:
		_was_pushed = true
		if s < KvRockPlan.COMES + 2.0:
			pushed.emit()
	_shake_in -= dt
	if _shake_in <= 0.0 and KvRockPlan.quake(s) > 0.0:
		_shake_in = 0.22
		quakes.emit(KvRockPlan.quake(s))


func _process(dt: float) -> void:
	_t += dt
	var s := since()
	for i in KvBoatHall.MOST:
		_lit[i] = lerpf(_lit[i], _goal[i], 1.0 - exp(-dt * 2.6))
	_beam = move_toward(_beam, _beam_goal if s > KvRockPlan.FOOT else 0.0, dt * 0.7)      # who's down in the streets sees where to
	_glows.set_shader_parameter("lit", _lit)
	_glows.set_shader_parameter("beam", _beam)
	_glows.set_shader_parameter("t", _t)
	_flames.set_shader_parameter("t", _t)
	_burns = move_toward(_burns, 1.0 if _goal[0] > 0.0 else 0.0, dt * 0.5)      # the first one up lights it
	fire.light_energy = 6.0 * _burns * (0.86 + 0.09 * sin(_t * 9.1) + 0.06 * sin(_t * 15.7) + 0.05 * sin(_t * 2.3))
	(body.get_node("flames") as Node3D).visible = _burns > 0.05
	var hard := KvRockPlan.quake(s)
	if hard > 0.0 and not _roar.playing:
		_roar.pitch_scale = randf_range(0.30, 0.42)
		_roar.volume_db = lerpf(-6.0, 14.0, sqrt(hard))
		_roar.play()
