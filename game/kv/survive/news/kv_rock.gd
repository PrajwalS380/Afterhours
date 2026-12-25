class_name KvRock
extends Node3D
## The rock of level 25 as bodies and plain looks; Agent C covers it (K-40). It has the words of the other last shelters
## (KvPortHall): open, light_up, call_out, door, tip, fire_at. Its top is inside.
##   rock.setup(plan, rules, places); rock.quakes → (how hard, 0 to 1), four times a second while the ground moves

signal slammed                           ## it has no doors: it never does. Kept so that all last shelters speak alike
signal quakes(hard: float)
signal pushed                            ## the first blow: everybody falls

const AROUND := 128

var plan: KvLanePlan
var rules: KvSurvive
var places := 4
var floor_ := 0.0
var fire := OmniLight3D.new()
var body := AnimatableBody3D.new()
var slab := AnimatableBody3D.new()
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
	var m := make()
	for b: AnimatableBody3D in [body, slab]:
		b.sync_to_physics = false
		b.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
		add_child(b)
	var look := MeshInstance3D.new()
	look.name = "look"
	look.mesh = m
	look.material_override = KvSurfaces.material("broken_edge", true, true)
	body.add_child(look)
	var c := CollisionShape3D.new()
	c.shape = m.create_trimesh_shape()
	(c.shape as ConcavePolygonShape3D).backface_collision = true
	body.add_child(c)
	var s := KvRockPlan.SLAB
	var plate := MeshInstance3D.new()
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
	_summit()
	_roar.bus = KvSound.WORLD
	_roar.stream = KvEdge.make_thunder()
	_roar.unit_size = 60.0
	_roar.max_distance = 500.0
	_roar.position = Vector3(KvRockPlan.AT.x, 4, KvRockPlan.AT.y)
	add_child(_roar)
	_stand()


## Rings from the middle outwards, closer where it bends. Built once; it only moves.
static func make() -> ArrayMesh:
	var rs := PackedFloat32Array([0.0, 2.6])
	var r := KvRockPlan.FLAT
	while r < KvRockPlan.FAR0 + KvRockPlan.SHELF + 9.0:
		rs.append(r)
		r += 0.55 if r < KvRockPlan.FAR0 + KvRockPlan.SHELF + 1.0 else 1.6
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var known := []
	for i in rs.size():
		var ring := []
		for j in AROUND:
			var a := TAU * j / AROUND
			var h := KvRockPlan.shape(rs[i], a)
			if h == -INF:
				h = KvRockPlan.DEEP
			var near := absf(h - KvRockPlan.shape(maxf(rs[i] - 0.5, 0.0), a)) + absf(h - KvRockPlan.shape(rs[i] + 0.5, a))
			var rough := clampf(near * 0.8, 0.0, 1.0) if is_finite(near) else 1.0      # the ledge is walked on, the face isn't
			var p := Vector3(cos(a) * rs[i], h, sin(a) * rs[i])
			var n := noise.get_noise_3dv(p)
			p += Vector3(cos(a), 0, sin(a)) * n * 1.5 * rough + Vector3.UP * noise.get_noise_2d(p.x * 3.0 + 40.0, p.z * 3.0) * lerpf(0.04, 0.9, rough)
			ring.append(p)
		known.append(ring)
	for i in rs.size() - 1:
		for j in AROUND:
			var k := (j + 1) % AROUND
			var q := [known[i][j], known[i][k], known[i + 1][k], known[i + 1][j]]
			for t: Array in [[0, 2, 1], [0, 3, 2]]:
				if (q[t[0]] as Vector3).is_equal_approx(q[t[1]]):
					continue
				for v: int in t:
					st.set_uv(Vector2((q[v] as Vector3).x + q[v].z * 0.3, q[v].y + q[v].z) * 0.25)
					st.add_vertex(q[v])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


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
	slab.position = Vector3(KvRockPlan.HINGE, floor_ + 0.03, KvRockPlan.AT.y)
	slab.rotation.z = -KvRockPlan.tilt(s)
	slab.visible = s >= KvRockPlan.FOOT


## A body on ground that comes up goes up with it: the engine would let it sink in.
func _carry() -> void:
	if not ready_() or not riders.is_valid():
		return
	for b: Node3D in riders.call():
		var p := b.global_position
		if KvRockPlan.on_it(p.x, p.z) or KvRockPlan.on_slab(p.x, p.z):
			var y := KvQuarterPlan.level(plan, p.x, p.z)
			if p.y < y and p.y > y - 1.0:
				b.global_position.y = y + 0.005


func _physics_process(dt: float) -> void:
	_stand()
	_carry()
	var s := since()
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
