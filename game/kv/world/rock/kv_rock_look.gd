class_name KvRockLook
extends Node3D
## Level 25 as one sees and hears it (K-40): the sea runs out, a coast comes, the panes break, the rock comes up, the quay
## breaks. KvRock has the bodies and the time; this only draws what KvRock.since() says, so all phones see the same.
##   look.setup(rock, lane, far); rock.add_child(look)        the great night
##   KvRockLook.still(lane, far) → Node3D                     every night after it: nothing moves, the mountain is there

const STONES := 72                       ## that fall off it
const SHARDS := 420                      ## of the quarter's panes
const PEBBLES := 260                     ## on the ledge
const COAST_S := 6.0                     ## it shows on the horizon
const FLASHES := [6.4, 9.3, 12.1, 14.6, 16.0, 21.0, 29.5, 38.0, 47.0, 55.0, 76.0, 101.0, 121.0]      ## s: lightning behind the coast
const RATE := 22050

const OUT_ROWS := 56

static var _bank := {}
static var _outline := PackedFloat32Array()

var rock: KvRock
var lane: KvLane
var far: KvFar
var skin: ShaderMaterial                 ## of the rock
var tooth: KvToothLook
var quiet := false                       ## a later night
var _coast: MeshInstance3D
var _coast_skin: ShaderMaterial
var _glow: ShaderMaterial                ## lightning behind it
var _falls := MeshInstance3D.new()
var _foam := MeshInstance3D.new()
var _mud := Node3D.new()
var _cracks: MeshInstance3D
var _beside: Array[Node3D] = []
var _stones := MultiMeshInstance3D.new()
var _shards := MultiMeshInstance3D.new()
var _dust: Array[CPUParticles3D] = []
var _steam: CPUParticles3D
var _spray: CPUParticles3D
var _sounds := {}
var _foot := PackedFloat32Array()
var _next_foot := 0
var _behind := 0.0
var _flashed := 0
var _was := -INF
var _on_street := []                     ## where panes break: [x0, x1, z, out, lowest, highest]
var _swing: Array[float] = []
var _rain: KvRain                        ## knows by _shelter() where the rock keeps it off


func setup(rock_: KvRock, lane_: KvLane, far_: KvFar) -> void:
	rock = rock_
	lane = lane_
	far = far_


## The rock and the mountain as they stay: the wreck has fallen, the first ledge is gone. Bodies included.
static func still(lane_: KvLane, far_: KvFar) -> Node3D:
	var all := Node3D.new()
	all.name = "Rock"
	var body_ := StaticBody3D.new()
	body_.position = Vector3(KvRockPlan.AT.x, float(lane_.plan.data.foot) + KvRockPlan.RIDE, KvRockPlan.AT.y)
	var t := KvTooth.put(body_)
	t.stand(KvRockPlan.RESTS + 60.0)
	var look := KvToothLook.dress(t)
	var skin_ := look.stone
	for n: Array in [["snow", 0.8], ["cracks", 1.0], ["frozen", 1.0]]:
		skin_.set_shader_parameter(n[0], n[1])
	all.add_child(body_)
	var l := KvRockLook.new()
	l.quiet = true
	l.lane = lane_
	l.far = far_
	all.add_child(l)
	var slab_ := MeshInstance3D.new()
	slab_.mesh = slab_mesh()
	slab_.material_override = KvThings.material()
	slab_.position = Vector3(KvRockPlan.HINGE, float(lane_.plan.data.foot) + 0.03, KvRockPlan.AT.y)
	slab_.rotation.z = -KvRockPlan.tilt(KvRockPlan.RESTS)
	setts(slab_)
	all.add_child(slab_)
	return all


static func stone() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/rock/kv_rock.gdshader")
	m.set_shader_parameter("form_tex", KvSurfaces._picture("res://game/kv/world/rock/rock_form.webp"))
	m.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	KvFog.join(m)
	return m


func _ready() -> void:
	name = "RockLook"
	var foot: float = lane.plan.data.foot
	_make_coast()
	_make_quay(foot)
	if quiet:
		_shelter.call_deferred(KvRockPlan.RESTS + 60.0)
		_coast_skin.set_shader_parameter("comes", 1.0)
		set_process(false)
		return
	if _bank.is_empty():
		_bank = {"rush": make_rush(), "grind": make_grind(), "glass": make_glass(), "crack": make_crack(), "rumble": make_rumble()}
	for n: String in _bank:
		var v := AudioStreamPlayer3D.new()
		v.bus = KvSound.WORLD
		v.stream = _bank[n]
		v.unit_size = 30.0
		v.max_distance = 600.0
		v.position = Vector3(KvRockPlan.AT.x, foot + 3.0, KvRockPlan.AT.y)
		add_child(v)
		_sounds[n] = v
	_make_water()
	_make_mud(foot)
	_make_stones()
	_make_glass(foot)
	for m: Node3D in [_stones, _shards]:      # they are set anew in every picture
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 3:
		_dust.append(_cloud(30, 3.2, Color(0.50, 0.47, 0.42, 0.42), Vector2(1.2, 4.2)))
		_dust[i].gravity = Vector3(0.6, -0.9, 0)
		_dust[i].initial_velocity_min = 0.3
		_dust[i].initial_velocity_max = 2.4
	_steam = _cloud(36, 4.5, Color(0.62, 0.68, 0.74, 0.20), Vector2(3.0, 9.0))
	_steam.emission_box_extents = Vector3(13, 5, 13)
	_steam.gravity = Vector3(1.2, 0.5, 0.0)
	_spray = _cloud(60, 1.7, Color(0.72, 0.80, 0.86, 0.30), Vector2(1.0, 4.0))
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_spray.emission_ring_axis = Vector3.UP
	_spray.emission_ring_radius = 23.0
	_spray.emission_ring_inner_radius = 18.0
	_spray.emission_ring_height = 0.5
	_spray.gravity = Vector3(0, -8.0, 0)
	_spray.initial_velocity_min = 4.0
	_spray.initial_velocity_max = 10.0
	_stand(rock.since(), 0.0)


# ---------------------------------------------------------------- the coast and its mountain

func _make_coast() -> void:
	_coast = MeshInstance3D.new()
	_coast.name = "coast"
	_coast.mesh = coast()
	_coast_skin = far.dress("res://game/kv/world/far/kv_far_coast.gdshader")
	_coast.material_override = _coast_skin
	_coast.custom_aabb = AABB(Vector3(-7200, -50, -6000), Vector3(5400, 4000, 12000))
	_coast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_coast)
	var q := QuadMesh.new()
	q.size = Vector2(7800, 3400)
	q.flip_faces = true
	var glow := MeshInstance3D.new()
	glow.name = "glow"
	glow.mesh = q
	glow.rotation.y = PI * 0.5
	glow.position = Vector3(-5000, 1700, 200)
	_glow = far.dress("res://game/kv/world/far/kv_far_glow.gdshader")
	_glow.render_priority = 1                              # the sky is painted without depth, among the see-through things: this comes after it
	glow.material_override = _glow
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_coast.add_child(glow)


## Behind the last district the open sea begins: there it stands. A steep foot, ridges that run down to the water, one top
## higher than all others and a little to the side of the rock, so that one sees both.
static func coast() -> ArrayMesh:
	var ridge := FastNoiseLite.new()
	ridge.seed = 2512
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 4
	ridge.frequency = 0.00075
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 26
	const NZ := 110
	var ps := []
	for i in NX + 1:
		var row := PackedVector3Array()
		var k := float(i) / NX
		for j in NZ + 1:
			var z := lerpf(-5200.0, 5200.0, float(j) / NZ)
			var x := -2420.0 - 2500.0 * k - 160.0 * ridge.get_noise_1d(z * 1.7)
			var top := 1750.0 * exp(-pow((z - 620.0) / 900.0, 2.0)) + 1080.0 * exp(-pow((z + 1500.0) / 900.0, 2.0)) + 900.0 * exp(-pow((z - 2700.0) / 1000.0, 2.0)) + 420.0
			top *= smoothstep(5200.0, 3600.0, absf(z))
			var up := smoothstep(0.0, 0.62, k) * 0.86 + 0.14 * minf(k * 9.0, 1.0)
			var cut := 0.62 + 0.42 * ridge.get_noise_2d(x * 0.8, z)
			row.append(Vector3(x, maxf(top * up * cut, 0.0) if i > 0 else 0.0, z))
		ps.append(row)
	for i in NX:
		for j in NZ:
			for t: Array in [[0, 0, 1, 0, 0, 1], [0, 1, 1, 0, 1, 1]]:
				var a: Vector3 = ps[i + t[0]][j + t[1]]
				var b: Vector3 = ps[i + t[2]][j + t[3]]
				var c: Vector3 = ps[i + t[4]][j + t[5]]
				var n := (b - a).cross(c - a).normalized()
				n = n if n.y > 0.0 else -n
				for p: Vector3 in [a, b, c]:
					st.set_color(Color(0, 0, 0))
					st.set_uv(Vector2.ZERO)
					st.set_normal(n)
					st.add_vertex(p)
	return st.commit()


# ---------------------------------------------------------------- the quay that breaks

## The piece one walks on: old setts on top, below it all the layers of a quay, deep enough that there is never air under it.
static func slab_mesh() -> ArrayMesh:
	var s := KvRockPlan.SLAB
	var b := KvBuild.new()
	var r := RandomNumberGenerator.new()
	r.seed = 25
	b.uv2 = Vector2(KvBuild.MATT, 0)
	var layers := [[0.012, 0.30, Color(0.20, 0.195, 0.18, 0.85), 0.10], [0.30, 0.85, Color(0.22, 0.20, 0.17, 0.95), 0.12], [0.85, 1.9, Color(0.13, 0.10, 0.075, 0.95), 0.05], [1.9, 9.6, Color(0.085, 0.07, 0.058, 0.95), 0.0]]
	for l: Array in layers:
		var parts := 11
		for i in parts:
			var x0 := -s.x * i / parts
			var x1 := -s.x * (i + 1) / parts
			var most := 0.4 + 0.66 * -x1                        # as thick as it is high there when it's turned up
			var y0: float = -l[0]
			var y1 := -minf(l[1], most)
			if y1 > y0 - 0.02:
				continue
			var in_: float = 0.10 - l[3] + r.randf_range(0.0, 0.07)
			b.box(KvBuild.at(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0)), Vector3(absf(x1 - x0), y0 - y1, s.z - 2.0 * in_), (l[2] as Color).lightened(r.randf_range(0.0, 0.06)))
	for i in 46:                                               # stones that stick out of the broken sides
		var side := 1.0 if i % 2 else -1.0
		var x := -r.randf_range(1.5, s.x - 0.2)
		var y := -r.randf_range(0.4, 0.3 + 0.6 * -x)
		var size := r.randf_range(0.22, 0.6)
		b.box(Transform3D(Basis.from_euler(Vector3(r.randf(), r.randf(), r.randf()) * 1.2), Vector3(x, y, side * (s.z * 0.5 - 0.10 - size * 0.2))), Vector3(size, size * 0.7, size * 0.5), Color(0.2, 0.19, 0.175, 0.9).lightened(r.randf() * 0.08))
	return b.mesh()


## Its top: the same stones as the quay, in one line with them.
static func setts(plate: Node3D) -> void:
	var s := KvRockPlan.SLAB
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 16
	for i in N:
		for t: Array in [[0, -1], [1, 1], [1, -1], [0, -1], [0, 1], [1, 1]]:
			var p := Vector3(-s.x * (i + t[0]) / N, 0, t[1] * (s.z * 0.5 - 0.02 - 0.10 * absf(sin(float(i + t[0]) * 2.7))))
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x + KvRockPlan.HINGE, p.z + KvRockPlan.AT.y))
			st.set_tangent(Plane(1, 0, 0, 1))
			st.add_vertex(p)
	var m := MeshInstance3D.new()
	m.name = "setts"
	m.mesh = st.commit()
	m.material_override = KvSurfaces.material("granite_sett", false, true)
	(m.material_override as ShaderMaterial).set_shader_parameter("tint", Color(0.86, 0.86, 0.84))
	(m.material_override as ShaderMaterial).set_shader_parameter("wet", 0.75)
	plate.add_child(m)


func _make_quay(foot: float) -> void:
	# beside the way up pieces have sunk and lean: nobody takes them for a way
	var r := RandomNumberGenerator.new()
	r.seed = 54
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.MATT, 0)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var at_ := Vector3(-19.4 - r.randf_range(0.0, 3.4), foot - r.randf_range(0.6, 2.6), KvRockPlan.AT.y + side * (4.6 + i * 0.85))
			var g := r.randf_range(0.13, 0.22)
			var turn := Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf_range(-0.6, 0.6), r.randf_range(-0.7, 0.2)))
			b.box(Transform3D(turn, at_), Vector3(r.randf_range(1.4, 3.0), r.randf_range(0.5, 0.9), r.randf_range(1.0, 2.0)), Color(g, g * 0.98, g * 0.93, 0.85))
	_beside.append(_thing(b.mesh(), "beside"))
	# cracks run over the quay from where it turns
	b = KvBuild.new()
	b.uv2 = Vector2(KvBuild.MATT, 0)
	for i in 13:
		var p := Vector2(KvRockPlan.HINGE + r.randf_range(-0.3, 0.2) - (0.0 if i < 6 else r.randf_range(0.0, 11.0)), KvRockPlan.AT.y + (r.randf_range(-3.5, 3.5) if i < 6 else 3.6 * (1.0 if i % 2 else -1.0)))
		var way := r.randf_range(-0.9, 0.9) if i < 6 else (1.0 if i % 2 else -1.0) * PI * 0.5 + r.randf_range(-0.5, 0.5)
		var wide := r.randf_range(0.05, 0.12)
		var parts := r.randi_range(6, 13)
		for k in parts:
			var to := p + Vector2.from_angle(way + r.randf_range(-0.8, 0.8)) * r.randf_range(0.35, 0.95)
			var w0 := wide * (1.0 - float(k) / parts)
			var w1 := wide * (1.0 - float(k + 1) / parts)
			var across := (to - p).orthogonal().normalized()
			b.quad([_flat(p - across * w0), _flat(p + across * w0), _flat(to + across * w1), _flat(to - across * w1)], Vector3.UP, Color(0.008, 0.008, 0.009, 1.0))
			p = to
	_cracks = _thing(b.mesh(), "cracks")
	_cracks.position.y = foot + 0.014
	_cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _flat(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)


func _thing(m: ArrayMesh, n: String) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = n
	out.mesh = m
	out.material_override = KvThings.material()
	out.set_instance_shader_parameter("wet", 0.9)
	add_child(out)
	return out


# ---------------------------------------------------------------- what KvRock carries

## Called by KvRock when there is somebody to see it.
func dress_body(body: Node3D, slab: Node3D) -> void:
	tooth = KvToothLook.dress(body.get_node("Tooth") as KvTooth)
	skin = tooth.stone
	var plate := slab.get_node("plate") as MeshInstance3D
	plate.mesh = slab_mesh()
	plate.position = Vector3.ZERO
	plate.material_override = KvThings.material()
	plate.set_instance_shader_parameter("wet", 0.9)
	setts(plate)
	_falls.name = "falls"
	_falls.mesh = KvToothLook.sheets()
	body.add_child(_falls)
	# grit and small stones on the three ways, thicker at their sides than where one walks
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var walks := []
	for n: String in KvRockWay.all():
		var way: Array = KvRockWay.all()[n]
		for i in range(1, way.size()):
			if way[i].kind == "walk" and not way[i].wreck and way[i].breaks > 900.0:
				walks.append([way[i - 1].at if way[i - 1].kind == "walk" else way[i].at, way[i].at, way[i].half])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _pebble(Color(0.20, 0.195, 0.18, 0.9))
	mm.instance_count = PEBBLES
	for i in PEBBLES:
		var w: Array = walks[r.randi() % walks.size()]
		var side := (1.0 - pow(r.randf(), 2.2)) * (1.0 if r.randf() < 0.5 else -1.0)
		var along: Vector3 = w[1] - w[0]
		var p: Vector3 = (w[0] as Vector3).lerp(w[1], r.randf()) + along.cross(Vector3.UP).normalized() * side * w[2] * 0.95
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.randf(), r.randf(), r.randf()) * TAU).scaled(Vector3.ONE * (0.03 + 0.09 * pow(r.randf(), 3.0) * clampf(absf(side) + 0.2, 0.2, 1.0))), p))
	var grit := MultiMeshInstance3D.new()
	grit.name = "grit"
	grit.multimesh = mm
	grit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(grit)


static func _pebble(c: Color) -> ArrayMesh:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.MATT, 0)
	b.box(Transform3D(Basis(Vector3(1, 1, 0.4).normalized(), 0.6), Vector3.ZERO), Vector3(1.0, 0.7, 0.8), c)
	return b.mesh(KvThings.material())


static func water_skin(what: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/rock/kv_rock_water.gdshader")
	m.set_shader_parameter("what", what)
	m.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	KvFog.join(m)
	return m


func _make_water() -> void:
	_falls.material_override = water_skin(0)
	_falls.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 48:
		var a := TAU * i / 48.0
		var b := TAU * (i + 1) / 48.0
		for t: Array in [[a, 2.0], [a, 44.0], [b, 44.0], [a, 2.0], [b, 44.0], [b, 2.0]]:
			st.add_vertex(Vector3(cos(t[0]) * t[1], 0, sin(t[0]) * t[1]))
	_foam.name = "foam"
	_foam.mesh = st.commit()
	_foam.material_override = water_skin(1)
	_foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_foam)
	_foot.resize(33)
	_foot.fill(-50.0)


# ---------------------------------------------------------------- the bottom of the harbour

func _make_mud(foot: float) -> void:
	_mud.name = "mud"
	add_child(_mud)
	var hills := FastNoiseLite.new()
	hills.seed = 4
	hills.frequency = 0.03
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const X := 40
	const Z := 60
	for i in X + 1:
		for j in Z + 1:
			var k := float(i) / X
			var x := -17.9 - 380.0 * k * k
			var z := lerpf(-60.0, 300.0, float(j) / Z)
			st.add_vertex(Vector3(x, 0.45 * hills.get_noise_2d(x, z) - 0.5 * smoothstep(0.0, 0.25, k) + 0.25, z))
	for i in X:
		for j in Z:
			var a := i * (Z + 1) + j
			for v: int in [a, a + 1, a + Z + 1, a + Z + 1, a + 1, a + Z + 2]:
				st.add_index(v)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var skin_ := ShaderMaterial.new()
	skin_.shader = preload("res://game/kv/world/rock/kv_rock_mud.gdshader")
	skin_.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_earth.webp"))
	KvFog.join(skin_)
	m.material_override = skin_
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mud.add_child(m)
	# what lay in the water: boats on their sides, crates of the fish hall, ropes
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var b := KvBuild.new()
	for at: Array in [[-24.5, 70.0, 0.5, 0.42, 6.0], [-29.0, 93.0, -0.9, -0.5, 7.5], [-24.0, 101.5, 1.9, 0.36, 5.0], [-36.0, 60.0, 2.4, -0.44, 6.5], [-52.0, 104.0, 0.2, 0.5, 9.0], [-25.0, 44.0, 1.2, -0.38, 5.5]]:
		_boat(b, Transform3D(Basis(Vector3.UP, at[2]) * Basis(Vector3.BACK, at[3]), Vector3(at[0], 0.30, at[1])), at[4], r)
	for i in 26:
		b.uv2 = Vector2(KvBuild.WOOD, 0)
		var wood := Color(0.21, 0.185, 0.155, 0.85)
		if i % 4 == 0:
			wood = Color(0.16, 0.24, 0.27, 0.8)
		b.crate(Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.7, 0.7), r.randf() * TAU, r.randf_range(-0.7, 0.7))), Vector3(-19.5 - pow(r.randf(), 1.6) * 20.0, 0.28, r.randf_range(52.0, 116.0))), wood)
	_mud.add_child(_loose(b.mesh()))
	_mud.position.y = -3.0
	_mud.visible = foot > 0.0


func _loose(m: ArrayMesh) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.mesh = m
	out.material_override = KvThings.material()
	out.set_instance_shader_parameter("wet", 1.0)
	return out


## An open harbour boat: ribs of planks round a keel, thwarts, a mast stump. z is its length.
func _boat(b: KvBuild, where: Transform3D, long: float, r: RandomNumberGenerator) -> void:
	var paint := [Color(0.10, 0.22, 0.30, 0.8), Color(0.30, 0.10, 0.07, 0.8), Color(0.12, 0.20, 0.13, 0.8), Color(0.28, 0.24, 0.12, 0.8)][r.randi() % 4] as Color
	var wood := Color(0.17, 0.125, 0.085, 0.9)
	var half := long * 0.13
	var deep := long * 0.10 + 0.15
	const N := 12
	const M := 6
	var skin_ := func(i: int, j: int, in_: float) -> Vector3:
		var t := float(i) / N * 2.0 - 1.0
		var w := (half - in_) * pow(maxf(1.0 - absf(t) ** 2.4, 0.0), 0.75) + 0.02
		var a := (float(j) / M - 0.5) * PI
		return where * Vector3(sin(a) * w, deep * (1.0 - pow(cos(a), 0.7)) + deep * 0.45 * t * t + in_, t * long * 0.5)
	for in_: float in [0.0, 0.05]:
		for i in N:
			for j in M:
				b.uv2 = Vector2(KvBuild.PAINT if in_ == 0.0 else KvBuild.WOOD, 0)
				var q := [skin_.call(i, j, in_), skin_.call(i + 1, j, in_), skin_.call(i + 1, j + 1, in_), skin_.call(i, j + 1, in_)]
				var mid: Vector3 = (q[0] + q[1] + q[2] + q[3]) * 0.25
				var out := (mid - where * Vector3(0, deep, 0)).normalized() * (1.0 if in_ == 0.0 else -1.0)
				b.quad(q, out, (paint if j in [0, 5] else paint.darkened(0.5) if j in [1, 4] else wood) if in_ == 0.0 else wood)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for side in [0, M]:
		var rim := []
		for i in N + 1:
			rim.append(skin_.call(i, side, 0.02) + where.basis.y * 0.03)
		b.rod(rim, 0.045, wood.lightened(0.10), 5)
	for z: float in [-0.22, 0.05, 0.28]:
		b.box(where * KvBuild.at(Vector3(0, deep * 0.72, z * long)), Vector3(half * 1.75, 0.04, 0.24), wood.lightened(0.06))
	b.rod([where * Vector3(0, 0.1, -0.15 * long), where * Vector3(0.05, deep + long * 0.34, -0.17 * long)], 0.05, wood, 6)


# ---------------------------------------------------------------- stones, glass, dust

func _make_stones() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _pebble(Color(0.075, 0.074, 0.072, 0.8))
	mm.instance_count = STONES
	_stones.name = "stones"
	_stones.multimesh = mm
	_stones.custom_aabb = AABB(Vector3(-90, -50, 40), Vector3(90, 130, 90))
	add_child(_stones)


## The fronts from which panes fall: every house of the quarter, and the two halls by the quay.
func _make_glass(foot: float) -> void:
	for p: Dictionary in KvQuarterPlan.data().plots:
		if p.kind != "house":
			continue
		var south: bool = p.id[0] in "BR"
		_on_street.append([p.x0 + 0.6, p.x1 - 0.6, p.z1 + 0.12 if south else p.z0 - 0.12, 1.0 if south else -1.0, KvQuarterPlan.floor_of(lane.plan, p) + 1.2, float(p.floors)])
	_swing.assign([0.0, 0.0])
	var b := KvBuild.new()
	b.uv2 = Vector2(5, 0)        # glazed
	var c := Color(0.60, 0.70, 0.70, 0.08)
	b.quad([Vector3(-0.5, 0, -0.3), Vector3(0.4, 0, -0.5), Vector3(0.1, 0, 0.6), Vector3(-0.3, 0, 0.35)], Vector3.UP, c)
	b.quad([Vector3(-0.5, 0, -0.3), Vector3(0.4, 0, -0.5), Vector3(0.1, 0, 0.6), Vector3(-0.3, 0, 0.35)], Vector3.DOWN, c)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b.mesh(KvThings.material())
	mm.instance_count = SHARDS
	_shards.name = "glass"
	_shards.multimesh = mm
	_shards.visible = false
	_shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shards.custom_aabb = AABB(Vector3(-20, foot - 1, 15), Vector3(130, 30, 220))
	add_child(_shards)


func _cloud(n: int, life: float, c: Color, size: Vector2) -> CPUParticles3D:
	var p := cloud(n, life, c, size)
	add_child(p)
	return p


static func cloud(n: int, life: float, c: Color, size: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.4, 0.6)
	p.direction = Vector3.UP
	p.spread = 50.0
	p.scale_amount_min = size.x
	p.scale_amount_max = size.y
	var grows := Curve.new()
	grows.add_point(Vector2(0, 0.35))
	grows.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = grows
	var fades := Gradient.new()
	fades.set_color(0, Color(1, 1, 1, 0))
	fades.set_color(1, Color(1, 1, 1, 0))
	fades.add_point(0.12, Color(1, 1, 1, 1))
	p.color_ramp = fades
	var q := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = KvShip._dust_texture()
	mat.albedo_color = c * Color(0.60, 0.62, 0.66, 1.0)
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # none like a ball before the eye
	mat.distance_fade_min_distance = 1.5
	mat.distance_fade_max_distance = 7.0
	q.material = mat
	p.mesh = q
	return p


# ---------------------------------------------------------------- the minute

## On later nights most of it is never put into the world.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n: Node in [_falls, _foam, _mud, _stones, _shards]:
			if is_instance_valid(n) and n.get_parent() == null:
				n.free()


func _process(dt: float) -> void:
	_stand(rock.since(), dt)
	if rock.since() >= KvRockPlan.COMES:
		_shelter(rock.since())


## No rain and no snow falls in the rock's caves nor in the ship.
func _shelter(s: float) -> void:
	if _rain == null:
		_rain = get_tree().get_first_node_in_group("kv_rain") as KvRain
	if _rain:
		var at := Vector3(KvRockPlan.AT.x, float(lane.plan.data.foot) + KvRockPlan.rise(s), KvRockPlan.AT.y)
		_rain.under(KvToothLook.roofs(), at, KvToothLook.hold(s) * Projection(Transform3D(Basis.IDENTITY, -at)))


func _stand(s: float, dt: float) -> void:
	var here := s >= 0.0
	_coast.visible = s >= COAST_S - 0.2
	_mud.visible = here and s < 44.0
	var foot: float = lane.plan.data.foot
	var risen := KvRockPlan.rise(s)
	if not here:
		_foam.visible = false
		_falls.visible = false
		_stones.visible = false
		_cracks.visible = false
		_beside[0].visible = false
		_was = s
		return
	var t := fmod(s, 900.0)
	# the sea and what lay on its bottom
	far.run_out = 2.6 * smoothstep(0.0, KvRockPlan.DRAINS + 0.5, s) * (1.0 - smoothstep(20.0, 40.0, s))
	_mud.position.y = 0.45 - 2.2 * smoothstep(38.0, 43.0, s)
	# the coast
	_coast_skin.set_shader_parameter("comes", smoothstep(COAST_S - 1.0, KvRockPlan.COMES, s))
	_lightning(s, dt)
	# the rock
	var out := smoothstep(20.0, 27.0, s)
	var runs := out * (1.0 - smoothstep(46.0, 84.0, s)) + 0.12 * smoothstep(80.0, 90.0, s) * (1.0 - smoothstep(118.0, 150.0, s))
	if skin:
		skin.set_shader_parameter("runs", runs)
		skin.set_shader_parameter("now", t)
		skin.set_shader_parameter("cracks", smoothstep(56.0, 100.0, s))
		skin.set_shader_parameter("frozen", smoothstep(50.0, 74.0, s))
		tooth.planks.set_shader_parameter("now", t)
		tooth.planks.set_shader_parameter("frozen", smoothstep(50.0, 74.0, s))
		skin.set_shader_parameter("snow", 0.80 * smoothstep(96.0, 170.0, s))
	_falls.visible = runs > 0.02 and s >= KvRockPlan.COMES
	_tell_water(_falls.material_override, runs, t)
	var sea := KvRockPlan.sea(s, 0.0)
	_foam.visible = s > 24.0
	_foam.position = Vector3(KvRockPlan.AT.x, 1.0 + maxf(sea - 1.12, 0.0) + 0.06 - far.run_out, KvRockPlan.AT.y)
	if tooth:
		tooth.stand(s, _foam.position.y - foot - risen, far.flash + _behind * 0.4)
	_find_foot(_foam.position.y - foot - risen, 33 if dt == 0.0 or _was < 24.0 else 4)
	_tell_water(_foam.material_override, smoothstep(24.0, 30.0, s) * lerpf(1.0, 0.55, smoothstep(54.0, 130.0, s)), t)
	(_foam.material_override as ShaderMaterial).set_shader_parameter("foot", _foot)
	var climbs := s > 25.0 and s < KvRockPlan.FOOT
	_spray.emitting = climbs
	_spray.position = Vector3(KvRockPlan.AT.x, _foam.position.y, KvRockPlan.AT.y)
	_steam.emitting = s > 26.0 and s < 92.0
	_steam.position = Vector3(KvRockPlan.AT.x, foot + risen + 16.0, KvRockPlan.AT.y)
	# the quay
	_cracks.visible = s >= KvRockPlan.FOOT - 0.6
	_beside[0].visible = s >= KvRockPlan.FOOT - 0.6
	_beside[0].position.y = -2.4 * (1.0 - smoothstep(KvRockPlan.FOOT - 0.6, KvRockPlan.RIDES, s))
	_break(s)
	_fall(s, foot + risen)
	_blow(s, foot)
	_sway(s)
	_hear(s)
	_was = s


func _tell_water(m: ShaderMaterial, much: float, t: float) -> void:
	m.set_shader_parameter("much", much)
	m.set_shader_parameter("now", t)
	m.set_shader_parameter("flash", far.flash + _behind * 0.4)


## Lightning in the clouds behind the coast. Slow enough for everybody's eyes: seconds apart, no flicker.
func _lightning(s: float, dt: float) -> void:
	while _flashed < FLASHES.size() and s >= FLASHES[_flashed]:
		if s < FLASHES[_flashed] + 0.5:
			_behind = 1.0
		_flashed += 1
	# while it rises and people climb it the sky behind it never goes quite dark: one always sees its shape
	var glow := 0.05 + 0.05 * sin(s * 0.7) * sin(s * 0.23) + 0.26 * smoothstep(20.0, 32.0, s) * (0.8 + 0.2 * sin(s * 0.9))
	_behind = maxf(move_toward(_behind, 0.0, dt * lerpf(0.35, 1.5, _behind)), 0.0)
	_glow.set_shader_parameter("behind", glow + _behind)


## How far out the rock reaches where the sea stands, a few directions in each picture.
func _find_foot(h: float, many: int) -> void:
	for n in many:
		var i := _next_foot % 32
		_next_foot += 1
		var at := reach(TAU * i / 32.0, h)
		_foot[i] = lerpf(_foot[i], at, 0.5) if _foot[i] > 0.0 and at > 0.0 else at
		if i == 0:
			_foot[32] = _foot[0]


## How far the stone reaches in a direction, `h` metres over its foot; -50 = there's none.
static func reach(a: float, h: float) -> float:
	if _outline.is_empty():
		_outline = outline()
	return _outline[clampi(int(h + 10.0), 0, OUT_ROWS - 1) * 32 + int(roundf(fposmod(a, TAU) / TAU * 32.0)) % 32]


## For every metre of its height from -10 on, how far the stone reaches in 32 directions; -50 = nothing there.
static func outline() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(OUT_ROWS * 32)
	out.fill(-50.0)
	for i in KvTooth.LUMPS:
		var m: ArrayMesh = load("res://game/kv/world/rock/tooth/tooth_%d.res" % i)
		for p: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var at := clampi(int(p.y + 10.0), 0, OUT_ROWS - 1) * 32 + int(roundf(fposmod(atan2(p.z, p.x), TAU) / TAU * 32.0)) % 32
			out[at] = maxf(out[at], Vector2(p.x, p.z).length())
	return out


## Every pane at once: they fall, and then they lie there and glitter.
func _break(s: float) -> void:
	var k := s - KvRockPlan.COMES
	_shards.visible = k >= 0.0
	if k < 0.0 or (k > 4.0 and _was - KvRockPlan.COMES > 4.0):
		return
	for i in SHARDS:
		var r := RandomNumberGenerator.new()
		r.seed = 316 + i * 7
		var f: Array = _on_street[i % _on_street.size()]
		var x := r.randf_range(f[0], f[1])
		var ground := lane.plan.level(x, f[2] + f[3] * 1.2)
		var up: float = f[4] + 3.1 * r.randi_range(0, int(f[5]) - 1) + r.randf_range(0.0, 1.0)
		var v := Vector3(r.randf_range(-0.8, 0.8), r.randf_range(-0.5, 1.2), f[3] * r.randf_range(0.4, 2.8))
		var u := maxf(k - r.randf() * 0.25, 0.0)
		var land := (v.y + sqrt(maxf(v.y * v.y + 19.62 * (up - ground), 0.0))) / 9.81
		var w := minf(u, land)
		var p := Vector3(x, up, f[2]) + v * w - Vector3(0, 4.905 * w * w, 0)
		var size := r.randf_range(0.05, 0.24)
		var spin := Basis(Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5).normalized(), (land - w) * r.randf_range(4.0, 14.0)) * Basis(Vector3.UP, r.randf() * TAU)
		p.y = maxf(p.y, ground + 0.012)
		_shards.multimesh.set_instance_transform(i, Transform3D(spin.scaled(Vector3.ONE * size), p))


## Stones come off its faces while it rises, again and again; more at first.
func _fall(s: float, top: float) -> void:
	_stones.visible = s > 24.0 and s < KvRockPlan.RESTS + 4.0
	if not _stones.visible:
		return
	var many := int(STONES * (1.0 if s < KvRockPlan.FOOT else 0.55))
	for i in STONES:
		var r := RandomNumberGenerator.new()
		var lasts := 3.2 + float(i % 7) * 0.5
		var round_ := floorf(s / lasts + i * 0.37)
		var k := (s / lasts + i * 0.37 - round_) * lasts
		r.seed = i * 91 + int(round_) * 17
		var a := r.randf() * TAU
		var high := r.randf_range(4.0, 27.0)
		var out := 21.0 - high * 0.42 + 1.5
		var from := Vector3(KvRockPlan.AT.x + cos(a) * out, top + high, KvRockPlan.AT.y + sin(a) * out)
		var v := Vector3(cos(a), 0, sin(a)) * r.randf_range(1.6, 4.6) + Vector3.UP * r.randf_range(-0.5, 1.5)
		var p := from + v * k - Vector3(0, 4.905 * k * k, 0)
		var size := (0.10 + 0.75 * pow(r.randf(), 3.0)) * (1.0 if i < many and p.y > 0.6 else 0.0001)
		_stones.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3(r.randf() - 0.5, r.randf() - 0.5, 1).normalized(), k * r.randf_range(2.0, 8.0)).scaled(Vector3.ONE * size), p))


## Dust from the roofs next to you, when the coast strikes and when the quay breaks.
func _blow(s: float, foot: float) -> void:
	var k := s - KvRockPlan.COMES
	var roofs := k >= 0.0 and k < 3.0
	var quay := s >= KvRockPlan.FOOT - 0.8 and s < KvRockPlan.RIDES
	if roofs and _was < KvRockPlan.COMES:
		var eye := get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else Vector3(0, 3, 80)
		var near := _on_street.duplicate()
		near.sort_custom(func(a: Array, b: Array) -> bool: return Vector2((a[0] + a[1]) * 0.5 - eye.x, a[2] - eye.z).length() < Vector2((b[0] + b[1]) * 0.5 - eye.x, b[2] - eye.z).length())
		for i in 3:
			var f: Array = near[i]
			_dust[i].position = Vector3((f[0] + f[1]) * 0.5, f[4] + 3.1 * f[5] - 0.4, f[2] + f[3] * 0.4)
			_dust[i].emission_box_extents = Vector3((f[1] - f[0]) * 0.5, 0.3, 0.4)
	if quay and _was < KvRockPlan.FOOT - 0.8:
		for i in 3:
			_dust[i].position = Vector3([KvRockPlan.HINGE, -12.0, -12.0][i], foot + 0.2, KvRockPlan.AT.y + [0.0, -3.8, 3.8][i])
			_dust[i].emission_box_extents = Vector3([0.4, 6.0, 6.0][i], 0.2, [3.6, 0.5, 0.5][i])
	for d in _dust:
		d.emitting = roofs or quay


## The cranes' upper parts swing, slower and slower.
func _sway(s: float) -> void:
	if lane.quarter_look == null or lane.quarter_look.quay == null:
		return
	var k := s - KvRockPlan.COMES
	var cranes := lane.quarter_look.quay.cranes
	for i in cranes.size():
		var hard := (exp(-k * 0.06) * 0.030 + 0.012 * KvRockPlan.quake(s)) if k > 0.0 else 0.0
		cranes[i].rotation.z = hard * sin(k * 1.7 + i * 1.1)
		cranes[i].rotation.x = hard * 0.6 * sin(k * 2.3 + i)


# ---------------------------------------------------------------- sounds

func _hear(s: float) -> void:
	_play("rush", s, 0.0, KvRockPlan.DRAINS + 1.5, lerpf(2.0, -26.0, smoothstep(1.0, 5.0, s)), 1.0)
	if s > 20.0:
		_play("rush", s, 26.0, 96.0, lerpf(6.0, -20.0, smoothstep(48.0, 92.0, s)) - 18.0 * (1.0 - smoothstep(26.0, 30.0, s)), 0.72)
	_play("rumble", s, COAST_S, KvRockPlan.COMES + 3.0, lerpf(-26.0, 12.0, smoothstep(COAST_S, KvRockPlan.COMES, s)), lerpf(0.55, 0.85, smoothstep(COAST_S, KvRockPlan.COMES, s)))
	_play("grind", s, 19.0, KvRockPlan.RESTS, lerpf(-14.0, 9.0, KvRockPlan.quake(s)), 0.62)
	if _was < KvRockPlan.COMES and s >= KvRockPlan.COMES and s < KvRockPlan.COMES + 1.0:
		_once("glass", 6.0, 1.0)
		_once("crack", 14.0, 0.55)
	for when: float in [KvRockPlan.FOOT - 0.6, 57.5, 71.0, 88.0, 109.0]:
		if _was < when and s >= when and s < when + 1.0:
			_once("crack", 10.0 if when < 60.0 else 3.0, 0.8 if when < 60.0 else 1.1)


func _play(n: String, s: float, from: float, to: float, db: float, pitch: float) -> void:
	var v: AudioStreamPlayer3D = _sounds[n]
	if s < from or s > to:
		if v.playing and (n != "rush" or s < 20.0 or s > 96.0):
			v.stop()
		return
	v.volume_db = db
	v.pitch_scale = pitch
	if not v.playing and is_inside_tree():
		v.play()


func _once(n: String, db: float, pitch: float) -> void:
	var v: AudioStreamPlayer3D = _sounds[n]
	v.volume_db = db
	v.pitch_scale = pitch
	v.play()


## A harbour of water that goes away: broad, soft, with a gurgle.
static func make_rush() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 401
	var low := [0.0, 0.0]
	return KvShelters._wav(RATE * 4, func(i: int) -> float:
		var s := i / float(RATE)
		var n := r.randf_range(-1.0, 1.0)
		low[0] += (n - low[0]) * 0.22
		low[1] += (low[0] - low[1]) * 0.05
		return (low[0] - low[1]) * (0.75 + 0.25 * sin(TAU * s * 1.75 + 2.0 * sin(TAU * s * 0.5))) * 0.8 + low[1] * 1.4, true)


## Stone over stone, deep under the ground.
static func make_grind() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 402
	var low := [0.0, 0.0, 0.0]
	return KvShelters._wav(RATE * 5, func(i: int) -> float:
		var s := i / float(RATE)
		var n := r.randf_range(-1.0, 1.0)
		low[0] += (n - low[0]) * 0.035
		low[1] += (low[0] - low[1]) * 0.035
		low[2] = low[2] * 0.96 + n * 0.18
		var jolts := pow(maxf(sin(TAU * s * 2.2 + 1.7 * sin(TAU * s * 0.4)), 0.0), 3.0)
		return low[1] * 5.0 + low[2] * jolts * 0.30 + 0.16 * sin(TAU * 38.0 * s + 4.0 * sin(TAU * 3.0 * s)), true)


## What comes nearer without a wind: a tone one feels more than hears.
static func make_rumble() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 403
	var low := [0.0, 0.0]
	return KvShelters._wav(RATE * 4, func(i: int) -> float:
		var s := i / float(RATE)
		low[0] += (r.randf_range(-1.0, 1.0) - low[0]) * 0.02
		low[1] += (low[0] - low[1]) * 0.03
		return low[1] * 9.0 + 0.22 * sin(TAU * 41.0 * s) * (0.6 + 0.4 * sin(TAU * 0.75 * s)) + 0.12 * sin(TAU * 61.5 * s), true)


## A thousand panes: a crash of high tones, then bits that go on falling.
static func make_glass() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 404
	var bits := []
	for i in 130:
		bits.append([pow(r.randf(), 2.4) * 2.6, r.randf_range(1700.0, 7600.0), r.randf_range(0.03, 0.16), r.randf_range(0.03, 0.15)])
	bits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var on := [0]
	return KvShelters._wav(int(RATE * 3.2), func(i: int) -> float:
		var s := i / float(RATE)
		var out := r.randf_range(-1.0, 1.0) * 0.55 * exp(-s * 6.0)
		while on[0] < bits.size() and bits[on[0]][0] + bits[on[0]][2] * 5.0 < s:
			on[0] += 1
		for k in range(on[0], bits.size()):
			var b: Array = bits[k]
			if b[0] > s:
				break
			var u: float = s - b[0]
			if u < b[2] * 5.0:
				out += sin(TAU * b[1] * u) * exp(-u / b[2]) * b[3]
		return out * 0.8)


## Stone that breaks: a blow, and what rolls after it.
static func make_crack() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 405
	var low := [0.0, 0.0]
	return KvShelters._wav(int(RATE * 2.6), func(i: int) -> float:
		var s := i / float(RATE)
		var n := r.randf_range(-1.0, 1.0)
		low[0] += (n - low[0]) * 0.10
		low[1] += (low[0] - low[1]) * 0.05
		var rolls := pow(maxf(sin(s * 31.0 + 3.0 * sin(s * 9.0)), 0.0), 4.0) * exp(-s * 1.6)
		return n * 0.8 * exp(-s * 60.0) + low[0] * (2.2 * exp(-s * 9.0) + 1.1 * rolls) + low[1] * 6.0 * exp(-s * 2.2))
