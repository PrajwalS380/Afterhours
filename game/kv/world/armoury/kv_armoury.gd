class_name KvArmoury
extends Node3D
## The Armoury (K-50, chapter 66): the old customs hall of Kalapur, where every trunk was once opened on a long table. Now every
## gun lies there, and behind the arch one shoots along the old loading shed, 100 m far. No fight, nobody else's night.
##   var hall := KvArmoury.new(); add_child(hall)            # begin() before it lets a helper make the shapes while you load
##   hall.look_from(eye, Graphics.tier)                      # each picture
##   hall.go(t)                                              # the people of straw and the plates: seconds of the server
##   hall.people() → [[id, feet, head], …]                   # as KvGuns.trace wants them
##   hall.hit("straw/3", at, way, "head", 27.0)              # straw flies, and the number stands on the tin board
##   hall.lay("gun/kestrel", node)                           # something on its place; KvArmouryPlan.spot() says where that is
## All numbers are in KvArmouryPlan, the light in armoury.light (tools/kv/baked/bake.sh armoury).

const P := preload("res://game/kv/world/armoury/kv_armoury_plan.gd")
const DIR := "res://game/kv/world/armoury/"
const LAYER := 1 << 10                   ## the hall itself: its light is stored, real lamps are for people and things
const WARM := Color(1.0, 0.70, 0.42)
const CREAM := Color(0.80, 0.73, 0.58, 0.06)
const GREEN := Color(0.20, 0.36, 0.33, 0.09)
const IRON := Color(0.34, 0.40, 0.40)
const CLOTH := Color(0.075, 0.145, 0.115, 0.0)
const TEAK := Color(0.95, 0.88, 0.80)
const NIGHT := Color(0.13, 0.19, 0.30)
const WINDOW := [0.85, 2.7, 4.75]        ## half as wide, from, to where it is round
## x, m high, z, candela. All hang on a rod
const LAMPS := [[-2.35, 2.9, 5.4, 60.0], [2.35, 2.9, 5.4, 60.0], [-2.35, 2.9, 11.2, 60.0], [2.35, 2.9, 11.2, 60.0], [-2.35, 2.9, 17.0, 60.0], [2.35, 2.9, 17.0, 60.0],
	[-8.3, 2.7, 8.75, 34.0], [-8.3, 2.7, 15.75, 34.0], [8.2, 3.3, 8.4, 46.0], [8.2, 3.3, 12.2, 46.0], [8.2, 3.3, 16.0, 46.0], [5.2, 3.1, 23.8, 50.0], [-1.9, 3.1, 23.8, 26.0], [-7.4, 2.9, 24.8, 44.0],
	[-4.2, 2.5, -0.35, 26.0], [-1.4, 2.5, -0.35, 26.0], [1.4, 2.5, -0.35, 26.0], [4.2, 2.5, -0.35, 26.0],
	[-3.6, 3.5, -10.6, 46.0], [3.6, 3.5, -10.6, 46.0], [0.0, 3.6, -19.4, 60.0], [-4.0, 3.5, -25.6, 60.0], [4.0, 3.5, -25.6, 60.0], [0.0, 3.6, -35.0, 70.0], [-3.0, 3.6, -50.6, 80.0], [3.0, 3.6, -50.6, 80.0],
	[0.0, 3.6, -65.0, 80.0], [-3.4, 3.6, -75.8, 80.0], [3.4, 3.6, -75.8, 80.0], [0.0, 3.6, -88.0, 70.0], [-3.0, 3.6, -98.2, 110.0], [3.0, 3.6, -98.2, 110.0]]
## The real ones, for people and what they hold: nearest first
const REAL := [4, 6, 8]
const SKY := 40.0                        ## how bright the night behind the windows is, for the stored light
const WALL := ["kestrel", "shotgun", "shikra", "rifle", "breaker", "bagula", "longshot"]      ## which guns the looks hang on
const PIECES := ["hall", "fine", "range"]

var shapes: Array[MeshInstance3D] = []
var things := MeshInstance3D.new()
var air: MeshInstance3D
var straw: Array[KvStraw] = []
var board: KvTinBoard
var plates: KvPlates
var t := 0.0
var laid := {}                           ## place → what lies there
var _real: Array[OmniLight3D] = []
var _shade: Array[OmniLight3D] = []      ## the lamp above you twice: once with shadows, once taken away again. Only the shadows are left
var _raw := {}
var _job := -1
var _tier := 1


## The shapes come from a helper thread: only numbers.
func begin() -> void:
	if _job < 0:
		_job = WorkerThreadPool.add_task(func() -> void: _raw = make(), true, "the armoury")


func _ready() -> void:
	name = "Armoury"
	begin()
	WorkerThreadPool.wait_for_task_completion(_job)
	for n: String in PIECES:
		shapes.append(KvBakedBuild.stand(_raw[n].lists, self, n, LAYER))
	var b := KvBuild.new()                                   # these are made from meshes: only where the picture is drawn
	_things(b)
	things.mesh = b.mesh(KvThings.material())
	things.name = "things"
	add_child(things)
	_raw = {}
	_solid()
	for i in P.STRAW.size():
		var s := KvStraw.new()
		s.number = i
		add_child(s)
		straw.append(s)
	plates = KvPlates.new()
	add_child(plates)
	board = KvTinBoard.new()
	add_child(board)
	board.position = Vector3(0.0, 3.02, -5.6)
	_marks()
	air = KvArmouryAir.make(self)
	for i: int in REAL[-1]:
		var o := OmniLight3D.new()
		o.light_color = WARM
		o.omni_range = 8.0
		o.omni_attenuation = 1.4
		o.light_cull_mask = 0xFFFFF & ~LAYER
		o.visible = false
		add_child(o)
		_real.append(o)
	for k in 2:
		_shade.append_array(KvBakedBuild.shade(self, LAYER))
	go(0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _job >= 0 and not is_node_ready():
		WorkerThreadPool.wait_for_task_completion(_job)
	if what == NOTIFICATION_PREDELETE and things.get_parent() == null:
		things.free()


# ---------------------------------------------------------------- what the mode asks for

func go(seconds: float) -> void:
	t = seconds
	for s in straw:
		s.go(t)


func people() -> Array:
	return straw.map(func(s: KvStraw) -> Array: return ["straw/%d" % s.number, s.position, s.position + Vector3(0, P.TALL, 0)])


func hit(who: String, at: Vector3, way: Vector3, part: String, much: float) -> void:
	var i := int(who.get_slice("/", 1))
	if who.begins_with("straw/"):
		straw[i].hit(at, way, part)
		board.show_number(roundi(much), part == "head")
	else:
		plates.hit(i, at, way)


## Which plate stands in the way between two points: -1 none.
func plate(from: Vector3, to: Vector3) -> int:
	return plates.between(from, to)


func lay(place: String, what: Node3D, gun := "") -> void:
	if laid.has(place):
		laid[place].queue_free()
		laid.erase(place)
	if what:
		what.transform = P.spot(place, gun)
		add_child(what)
		laid[place] = what
		for m: Node in what.find_children("*", "GeometryInstance3D", true, false):       # its shadow would fall through the table
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## What is far from the eye isn't drawn, and the lamps nearest to it are real ones.
func look_from(eye: Vector3, tier: int) -> void:
	_tier = tier
	shapes[1].visible = tier > 0 or eye.z > -2.0
	air.visible = tier > 0
	for k: String in laid:
		var n: Node3D = laid[k]
		n.visible = n.position.distance_to(eye) < [13.0, 17.0, 30.0][tier] + (1.0 if n.visible else 0.0)
	for s in straw:
		s.look_from(eye, tier)
	var near := range(LAMPS.size())
	var at := func(i: int) -> Vector3: return Vector3(LAMPS[i][0], LAMPS[i][1], LAMPS[i][2])
	near.sort_custom(func(a: int, b: int) -> bool: return eye.distance_squared_to(at.call(a)) < eye.distance_squared_to(at.call(b)))
	var glow := PackedVector4Array()
	for i in _real.size():
		var o := _real[i]
		o.visible = i < REAL[tier]
		if o.visible:
			o.position = at.call(near[i]) - Vector3(0, 0.05, 0)
			glow.append(Vector4(o.global_position.x, o.global_position.y, o.global_position.z, float(LAMPS[near[i]][3]) * 0.10 * clampf((REAL[tier] - i) * 0.5, 0.3, 1.0)))
			o.light_energy = float(LAMPS[near[i]][3]) * 0.055 * clampf((REAL[tier] - i) * 0.5, 0.3, 1.0)
	var c := get_viewport().get_camera_3d()                  # shadows matter where one looks, not where one is
	var mid := eye - c.global_basis.z * 2.2 if c else eye
	near.sort_custom(func(p: int, q: int) -> bool: return mid.distance_squared_to(at.call(p)) < mid.distance_squared_to(at.call(q)))
	var most: int = [0, 1, 2][tier]
	for k in _shade.size():
		var o := _shade[k]
		var i := k / 2
		var clear := smoothstep(0.0, 1.0, mid.distance_to(at.call(near[most])) - mid.distance_to(at.call(near[i])))
		o.visible = i < most and clear > 0.02
		if o.visible:
			o.position = at.call(near[i]) - Vector3(0, 0.02, 0)
			o.light_energy = float(LAMPS[near[i]][3]) * 0.085 * clear
	var m := KvHouseSheet.material(false, "_baked")
	glow.resize(6)
	m.set_shader_parameter("glints", 0 if tier == 0 else 6)
	m.set_shader_parameter("glint_at", glow)


## All guns on the tables, each with its trade behind it, every look on the wall, the parts on the side tables.
func lay_all() -> void:
	for k: String in P.GUNS:
		lay("gun/" + k, KvGunShape.held(k))
		for id: String in KvGunLook.TRADES:
			if KvGunLook.TRADES[id].gun == k:
				lay("trade/" + k, _dressed(k, id))
	var i := 0
	for list: Dictionary in [KvGunLook.PAINTED, KvGunLook.CARVED, KvGunLook.TURNING]:
		for id: String in list:
			var k: String = WALL[i % WALL.size()]
			lay("look/%d" % i, _dressed(k, id), k)
			i += 1
	i = 0
	for k: String in ["vesper", "bagula", "kestrel", "longshot"]:
		for x: int in [KvGun.LONG_MAG, KvGun.QUICK_MAG]:
			lay("part/%d" % i, KvGunShape.held(k, x), k)
			i += 1


static func _dressed(kind: String, look: String) -> KvGunShape:
	var g := KvGunShape.held(kind)
	KvGunLook.dress(g, look)
	return g


static func environment() -> Environment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.004, 0.006, 0.010)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.66, 0.58)
	e.ambient_light_energy = 0.2
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	return e


## What a bullet or a sole meets there.
static func surface(p: Vector3) -> String:
	for b: Array in P.blocks():
		if AABB(b[1], b[2] - b[1]).grow(0.03).has_point(p):
			return b[3]
	return "slab"


func _solid() -> void:
	var body := StaticBody3D.new()
	body.name = "solid"
	body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	for b: Array in P.blocks():
		var s := CollisionShape3D.new()
		s.shape = BoxShape3D.new()
		s.shape.size = b[2] - b[1]
		s.position = (b[1] + b[2]) * 0.5
		body.add_child(s)
	add_child(body)


## How far it is, painted on the beams of the shed: a number and nothing else.
func _marks() -> void:
	for m: int in P.MARKS:
		var l := Label3D.new()
		l.text = str(m)
		l.font_size = 96
		l.pixel_size = 0.0052 + 0.00006 * m
		l.outline_size = 0
		l.modulate = Color(0.78, 0.72, 0.56) * 0.8
		l.position = Vector3(-P.RANGE + 1.0, 3.05, -m + 0.48)
		l.visibility_range_end = 130.0
		add_child(l)


# ---------------------------------------------------------------- the shapes

## For the tool: at, colour × candela, how big it is, 1: it shines only down, 2: the moon (`at` is the way to it).
static func lamps_to_trace() -> Array:
	var c := KvStoredLight.colour_of(2750.0)
	var l := LAMPS.map(func(q: Array) -> Array: return [Vector3(q[0], q[1] - 0.07, q[2]), Vector3(c.r, c.g, c.b) * float(q[3]), 0.05, 1.0])
	l.append([-KvArmouryAir.MOON.normalized(), Vector3(0.42, 0.62, 1.05) * 9.0, 0.01, 2.0])
	return l


## → {"hall": {"lists", "build"}, "fine": …, "range": …}. With `tell`: for the tool that works out the light.
static func make(tell := false) -> Dictionary:
	var out := {}
	for n: String in PIECES:
		var b := KvBakedBuild.new(PackedByteArray() if tell else KvBakedBuild.read(DIR + n + ".light"), tell)
		match n:
			"hall": _hall(b)
			"fine": _fine(b)
			"range": _range(b)
		out[n] = {"build": b}
		if not tell:
			out[n].lists = b.lists()
	return out


## A wall seen from inside: `a` its lower left corner, `u` along it to the right.
static func _wall(b: KvBakedBuild, a: Vector3, u: Vector3, high: float, out: Vector3, holes: Array) -> void:
	const LOW := 1.85
	b.on("lime_wash")
	b.face(a, u, LOW, out, holes, GREEN, 0.8)
	b.face(a + Vector3(0, LOW, 0), u, high - LOW, out, holes.map(func(h: Array) -> Array: return [h[0], h[1], h[2] - LOW, h[3] - LOW]), CREAM, 0.9)
	b.on("painted_steel", 1.0, 0.2)                          # the dark line that a painter draws where two colours meet
	var way := u.normalized()
	var at_ := [0.0]
	for h: Array in holes:
		if h[2] < LOW and h[3] > LOW:
			at_.append_array([h[0], h[1]])
	at_.append(u.length())
	for i in at_.size() / 2:
		if at_[i * 2 + 1] - at_[i * 2] > 0.05:
			b.sheet(a + way * at_[i * 2] + Vector3(0, LOW - 0.03, 0) + out * 0.004, way * (at_[i * 2 + 1] - at_[i * 2]), Vector3(0, 0.06, 0), out, Color(0.30, 0.13, 0.08), 1.2)
	b.on("teak_door", 1.0, 0.1)                              # a board where the wall meets the floor
	at_ = [0.0]
	for h: Array in holes:
		if h[2] <= 0.01:
			at_.append_array([h[0], h[1]])
	at_.append(u.length())
	for i in at_.size() / 2:
		if at_[i * 2 + 1] - at_[i * 2] > 0.05:
			var p: Vector3 = a + way * at_[i * 2]
			var w: Vector3 = way * (at_[i * 2 + 1] - at_[i * 2])
			b.sheet(p + out * 0.03, w, Vector3(0, 0.22, 0), out, TEAK.darkened(0.35), 1.2)
			b.sheet(p + out * 0.03 + Vector3(0, 0.22, 0), w, -out * 0.03, Vector3.UP, TEAK.darkened(0.3), 1.2)


static func _hall(b: KvBakedBuild) -> void:
	# the floor: slabs, worn smooth where people walked
	b.on("slab", 1.0, 0.7)
	b.sheet(Vector3(-P.HALF, 0, P.LONG), Vector3(2.0 * P.HALF, 0, 0), Vector3(0, 0, -P.LONG - 0.2), Vector3.UP, Color(0.86, 0.80, 0.72), 0.42)
	# both long walls with their windows
	for s: float in [-1.0, 1.0]:
		var out := Vector3(-s, 0, 0)
		var way := Vector3(0, 0, s)
		var a := Vector3(s * P.HALF, 0, 0.0 if s > 0 else P.LONG)
		var holes := []
		for i in 8:
			var m := P.BAY * (i + 0.5)
			holes.append([m - WINDOW[0], m + WINDOW[0], WINDOW[1], WINDOW[2] + WINDOW[0]])
		_wall(b, a, way * P.LONG, P.EAVES, out, holes)
		for h: Array in holes:
			_window(b, a, way, out, h)
	# the back wall with the door people came in by, a round window over it
	var a := Vector3(P.HALF, 0, P.LONG)
	_wall(b, a, Vector3(-2.0 * P.HALF, 0, 0), P.EAVES, Vector3(0, 0, -1), [[P.HALF - P.DOOR.x, P.HALF + P.DOOR.x, 0.0, P.DOOR.y + P.DOOR.x * 0.7]])
	b.on("lime_wash")
	b.arched(Vector3(0, P.DOOR.y, P.LONG), Vector3(-1, 0, 0), P.DOOR.x, Vector3(0, 0, -1), 0.35, CREAM, 0.7, 14)
	for s: float in [-1.0, 1.0]:
		b.sheet(Vector3(s * P.DOOR.x, 0, P.LONG + (0.35 if s > 0 else 0.0)), Vector3(0, 0, -0.35 * s), Vector3(0, P.DOOR.y, 0), Vector3(-s, 0, 0), CREAM, 0.8)
	_gable(b, P.LONG, -1.0, true)
	_gable(b, 0.0, 1.0, false)
	# the front: an iron beam over the whole width, the shed behind it
	for s: float in [-1.0, 1.0]:
		var x0 := -P.HALF if s < 0 else P.RANGE
		_wall(b, Vector3(x0, 0, 0), Vector3(P.HALF - P.RANGE, 0, 0), P.EAVES, Vector3(0, 0, 1), [])
	b.on("lime_wash")
	b.sheet(Vector3(-P.RANGE, 3.5, 0), Vector3(2 * P.RANGE, 0, 0), Vector3(0, P.EAVES - 3.5, 0), Vector3(0, 0, 1), CREAM, 0.9)
	b.on("painted_steel")
	for y: float in [3.5, 3.86]:
		b.span(Vector3(-P.RANGE - 0.2, y - 0.02, -0.5), Vector3(P.RANGE + 0.2, y + 0.02, 0.06), IRON)
	b.sheet(Vector3(-P.RANGE - 0.2, 3.5, 0.012), Vector3(2 * P.RANGE + 0.4, 0, 0), Vector3(0, 0.36, 0), Vector3(0, 0, 1), IRON, 0.9)
	for i in 40:                                             # its rivets
		for y: float in [3.555, 3.80]:
			b.turned(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-7.4 + i * 0.38, y, 0.012)), [[0.0, 0.012], [0.012, 0.008], [0.018, 0.0]], IRON.lightened(0.05), 5)
	# the roof
	var rise := P.RIDGE - P.EAVES
	b.on("boards")
	for s: float in [-1.0, 1.0]:
		var out := Vector3(-s * rise, -P.HALF, 0).normalized()
		var foot := Vector3(s * P.HALF, P.EAVES, P.LONG if s < 0 else 0.0)
		b.sheet(foot, Vector3(0, 0, P.LONG * s), Vector3(-s * P.HALF, rise, 0), out, Color(0.62, 0.55, 0.47), 1.1)
		b.on("beam_adze")
		for k in 5:
			var q := Vector3(s * P.HALF, P.EAVES, 0).lerp(Vector3(0, P.RIDGE, 0), (k + 0.4) / 5.0) + out * 0.06
			for z in 8:
				b.bar(q + Vector3(0, 0, z * P.BAY), q + Vector3(0, 0, (z + 1) * P.BAY), Vector2(0.10, 0.12), TEAK.darkened(0.2))
		b.on("boards")
	for i in range(1, 8):
		_truss(b, i * P.BAY)
	for t: Array in P.TABLES:
		_table(b, Vector3(t[0], 0, t[1]), P.TABLE_SIZE, true)
	for t: Array in P.SIDES:
		_table(b, Vector3(t[0], 0, t[1]), P.SIDE_SIZE, false)
	for q: Array in P.PLINTHS:
		b.on("grindstone", 1.0, 0.1)
		var c := Vector3(q[0], 0, q[1])
		b.span(c + Vector3(-0.475, 0.0, -0.475), c + Vector3(0.475, 0.12, 0.475), Color(0.80, 0.76, 0.70))
		b.span(c + Vector3(-0.40, 0.12, -0.40), c + Vector3(0.40, 0.62, 0.40), Color(0.92, 0.88, 0.80))
		b.span(c + Vector3(-0.475, 0.62, -0.475), c + Vector3(0.475, P.PLINTH.y, 0.475), Color(0.80, 0.76, 0.70))
	_door(b)


static func _gable(b: KvBakedBuild, z: float, s: float, round_: bool) -> void:
	b.on("lime_wash")
	var mid := Vector3(0, 8.05, z)
	var out := Vector3(0, 0, s)
	var way := Vector3.UP.cross(out)
	const R := 1.05
	var hole := []
	var rim := []
	var edge := [Vector2(-P.HALF, P.EAVES - 8.05), Vector2(P.HALF, P.EAVES - 8.05), Vector2(0, P.RIDGE - 8.05)]
	var turns := []
	for i in 28:
		turns.append(TAU * i / 28.0)
	for e: Vector2 in edge:
		turns.append(fposmod(e.angle(), TAU))
	turns.sort()
	for a: float in turns:
		var d := Vector2.from_angle(a)
		var far := 99.0
		for i in 3:
			var q: Variant = Geometry2D.line_intersects_line(Vector2.ZERO, d, edge[i], edge[(i + 1) % 3] - edge[i])
			if q != null and (q as Vector2).dot(d) > 0.0:
				far = minf(far, q.length())
		hole.append(mid + way * d.x * R + Vector3(0, d.y * R, 0))
		rim.append(mid + way * d.x * far + Vector3(0, d.y * far, 0))
	if not round_:
		for i in hole.size():
			hole[i] = mid
	b.between(hole, rim, out, CREAM, true)
	if not round_:
		return
	for i in hole.size():
		var j := (i + 1) % hole.size()
		b.quad([hole[i], hole[j], hole[j] - out * 0.4, hole[i] - out * 0.4], (mid - (hole[i] + hole[j]) * 0.5).normalized(), CREAM)
	b.on(KvSheetBuild.WINDOW)
	for i in hole.size():
		b.tri(mid - out * 0.3, hole[i] - out * 0.3, hole[(i + 1) % hole.size()] - out * 0.3, out, NIGHT.lightened(0.25))
	b.on("painted_steel")
	for i in 8:
		var d := way * cos(TAU * i / 8.0) + Vector3(0, sin(TAU * i / 8.0), 0)
		b.bar(mid - out * 0.27 + d * 0.3, mid - out * 0.27 + d * R, Vector2(0.035, 0.05), IRON)
	for r: float in [0.3, R - 0.03]:
		for i in 24:
			var d0 := way * cos(TAU * i / 24.0) + Vector3(0, sin(TAU * i / 24.0), 0)
			var d1 := way * cos(TAU * (i + 1) / 24.0) + Vector3(0, sin(TAU * (i + 1) / 24.0), 0)
			b.bar(mid - out * 0.27 + d0 * r, mid - out * 0.27 + d1 * r, Vector2(0.04, 0.05), IRON)


## A window that is round at its top: the night behind it, iron bars before it, a sill of stone.
static func _window(b: KvBakedBuild, a: Vector3, way: Vector3, out: Vector3, h: Array) -> void:
	const DEEP := 0.42
	var r: float = WINDOW[0]
	var mid: Vector3 = a + way * (h[0] + r) + Vector3(0, WINDOW[2], 0)
	b.on("lime_wash")
	b.arched(mid, way, r, out, DEEP, CREAM)
	for s: float in [-1.0, 1.0]:
		var q: Vector3 = mid + way * r * s
		b.quad([q, q - out * DEEP, q - out * DEEP + Vector3(0, WINDOW[1] - WINDOW[2], 0), q + Vector3(0, WINDOW[1] - WINDOW[2], 0)], -way * s, CREAM)
	b.on("grindstone")
	b.box(Transform3D(Basis(way, Vector3.UP, -out), mid + Vector3(0, WINDOW[1] - WINDOW[2] - 0.03, 0) - out * (DEEP * 0.5 - 0.05)), Vector3(r * 2 + 0.16, 0.07, DEEP + 0.10), Color(0.85, 0.80, 0.72))
	var back := -out * (DEEP - 0.08)
	b.on(KvSheetBuild.WINDOW)
	for i in 4:
		for k in 5:
			var n := absi(hash(Vector3i(i, k, int(mid.z * 10 + mid.x))))
			var p := mid + way * r * (i * 0.5 - 1.0) + Vector3(0, (WINDOW[1] - WINDOW[2]) * (1.0 - k / 5.0), 0) + back
			var c := NIGHT.lerp(NIGHT.lightened(0.30), k / 5.0).darkened([0.0, 0.12, 0.3, 0.05, 0.18, 0.5, 0.0, 0.08][n % 8])
			b.quad([p, p + way * r * 0.5, p + way * r * 0.5 + Vector3(0, (WINDOW[2] - WINDOW[1]) / 5.0, 0), p + Vector3(0, (WINDOW[2] - WINDOW[1]) / 5.0, 0)], out, c)
	var l := KvBakedBuild.arch(mid + back, way, r)
	for i in l.size() - 1:
		b.tri(mid + back, l[i], l[i + 1], out, NIGHT.lightened(0.30))
	b.on("painted_steel")
	var white := Color(0.62, 0.66, 0.60)
	for i in 5:
		var w := 0.028 if i % 2 else 0.05
		b.bar(mid + back + out * 0.02 + way * r * (i * 0.5 - 1.0) + Vector3(0, WINDOW[1] - WINDOW[2], 0), mid + back + out * 0.02 + way * r * (i * 0.5 - 1.0), Vector2(w, 0.04), white)
	for k in 6:
		var y: float = (WINDOW[1] - WINDOW[2]) * (1.0 - k / 5.0)
		b.bar(mid + back + out * 0.02 - way * r + Vector3(0, y, 0), mid + back + out * 0.02 + way * r + Vector3(0, y, 0), Vector2(0.03 if k < 5 else 0.06, 0.04), white)
	for i in range(1, 4):
		var d := way * cos(PI * i / 4.0) + Vector3(0, sin(PI * i / 4.0), 0)
		b.bar(mid + back + out * 0.02, mid + back + out * 0.02 + d * r, Vector2(0.028, 0.04), white)


## Tie beam, king post, rafters and struts of teak, iron straps where they meet, an iron column under each third.
static func _truss(b: KvBakedBuild, z: float) -> void:
	const Y := 6.42
	b.on("beam_adze")
	for i in 10:
		b.span(Vector3(-P.HALF + i * 2.0, Y - 0.16, z - 0.12), Vector3(-P.HALF + (i + 1) * 2.0, Y + 0.16, z + 0.12), TEAK)
	b.bar(Vector3(0, Y, z), Vector3(0, P.RIDGE - 0.1, z), Vector2(0.20, 0.20), TEAK)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			b.bar(Vector3(s * (P.HALF - 0.1), Y + 0.12, z).lerp(Vector3(0, P.RIDGE - 0.32, z), k / 4.0), Vector3(s * (P.HALF - 0.1), Y + 0.12, z).lerp(Vector3(0, P.RIDGE - 0.32, z), (k + 1) / 4.0), Vector2(0.18, 0.22), TEAK)
		b.bar(Vector3(s * 0.08, Y + 0.5, z), Vector3(s * 4.6, Y + 2.05, z), Vector2(0.14, 0.16), TEAK)
		b.bar(Vector3(s * P.POST_X, Y + 0.1, z), Vector3(s * P.POST_X, Y + 1.72, z), Vector2(0.14, 0.14), TEAK)
		_column(b, Vector3(s * P.POST_X, 0, z), Y - 0.16)
	b.on("cast_iron")
	for x: float in [-P.POST_X, 0.0, P.POST_X]:
		b.span(Vector3(x - 0.16, Y - 0.175, z - 0.135), Vector3(x + 0.16, Y + 0.175, z + 0.135), IRON)


## Cast iron: a foot, a ring, a thin shaft that gets thinner, a head with four arms.
static func _column(b: KvBakedBuild, at: Vector3, top: float) -> void:
	b.on("painted_steel", 1.0, 0.15)
	b.span(at + Vector3(-0.19, 0, -0.19), at + Vector3(0.19, 0.10, 0.19), IRON)
	var line := [[0.17, top], [0.17, top - 0.05], [0.10, top - 0.18], [0.115, top - 0.22], [0.085, top - 0.27]]
	for k in 8:
		line.append([lerpf(0.085, 0.105, (k + 1) / 8.0), lerpf(top - 0.27, 0.62, (k + 1) / 8.0)])
	line.append_array([[0.135, 0.59], [0.135, 0.54], [0.115, 0.50], [0.125, 0.22], [0.165, 0.14], [0.165, 0.10]])
	b.turned(KvBuild.at(at), line, IRON, 12)
	for w: Vector3 in [Vector3.RIGHT, Vector3.LEFT]:
		for i in 6:                                          # the arms are bows
			var a0 := PI * 0.5 * i / 6.0
			var a1 := PI * 0.5 * (i + 1) / 6.0
			b.bar(at + Vector3(0, top - 0.95, 0) + w * (0.09 + 0.75 * (1.0 - cos(a0))) + Vector3(0, 0.95 * sin(a0), 0), at + Vector3(0, top - 0.95, 0) + w * (0.09 + 0.75 * (1.0 - cos(a1))) + Vector3(0, 0.95 * sin(a1), 0), Vector2(0.05, 0.07), IRON)


## The long tables on which the trunks were opened: a top of three boards with a brass edge, turned legs, a green cloth.
static func _table(b: KvBakedBuild, at: Vector3, size: Vector2, middle: bool) -> void:
	var w := size.x * 0.5
	var l := size.y * 0.5
	b.on("teak_door", 1.0, 0.35)
	for i in 3:
		var x0 := -w + size.x * i / 3.0
		b.sheet(at + Vector3(x0 + 0.003, P.TABLE, l), Vector3(size.x / 3.0 - 0.006, 0, 0), Vector3(0, 0, -size.y), Vector3.UP, TEAK, 0.4)
	b.on("teak_door", 1.0, 0.15)
	for s: float in [-1.0, 1.0]:
		b.sheet(at + Vector3(s * w, P.TABLE - 0.05, -l * s * -1.0), Vector3(0, 0, -size.y * s), Vector3(0, 0.05, 0), Vector3(s, 0, 0), TEAK, 0.6)
		b.sheet(at + Vector3(-s * w, P.TABLE - 0.05, l * s), Vector3(size.x * s, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0, s), TEAK, 0.6)
		b.sheet(at + Vector3(s * (w - 0.06), P.TABLE - 0.22, -l * s * -1.0 - 0.06 * s), Vector3(0, 0, (-size.y + 0.12) * s), Vector3(0, 0.17, 0), Vector3(s, 0, 0), TEAK.darkened(0.2), 0.6)
		b.sheet(at + Vector3(-s * (w - 0.06), P.TABLE - 0.22, (l - 0.06) * s), Vector3((size.x - 0.12) * s, 0, 0), Vector3(0, 0.17, 0), Vector3(0, 0, s), TEAK.darkened(0.2), 0.6)
		for k in 3:
			var z := (l - 0.12) * (k - 1.0)
			b.turned(KvBuild.at(at + Vector3(s * (w - 0.11), 0, z)), [[0.045, P.TABLE - 0.2], [0.045, 0.62], [0.030, 0.58], [0.048, 0.52], [0.034, 0.30], [0.046, 0.18], [0.028, 0.14], [0.040, 0.06], [0.030, 0.0]], TEAK.darkened(0.15), 8)
		b.bar(at + Vector3(s * (w - 0.11), 0.17, -l + 0.12), at + Vector3(s * (w - 0.11), 0.17, l - 0.12), Vector2(0.05, 0.05), TEAK.darkened(0.25))
	if not middle:
		return
	# two places with a stand each: a leaning board in green cloth for the gun, one behind it for the same gun in its trade
	var s := signf(at.x)
	for k: float in [-1.08, 1.08]:
		for q: Array in [[-0.27, 0.40, 0.98], [0.26, 0.40, 0.98]]:
			_stand(b, at + Vector3(s * q[0], P.TABLE, k), s, 0.42, q[1], q[2])


static func _stand(b: KvBakedBuild, at: Vector3, s: float, tilt: float, wide: float, long: float) -> void:
	var up := Vector3(-s * sin(tilt), cos(tilt), 0)
	var back := Vector3(s * cos(tilt), sin(tilt), 0)
	var mid := at + Vector3(0, 0.055, 0)
	b.on("teak_door", 1.0, 0.25)
	b.box(Transform3D(Basis(back, up, back.cross(up)), mid + up * 0.0), Vector3(wide, 0.02, long), TEAK.darkened(0.25))
	b.on("lime_wash", 1.0)                                   # cloth: no picture of ours is nearer to it
	b.box(Transform3D(Basis(back, up, back.cross(up)), mid + up * 0.012), Vector3(wide - 0.04, 0.008, long - 0.04), CLOTH)


## Both leaves of the great door, closed for the night: boards, iron bands, a small door in the left one.
static func _door(b: KvBakedBuild) -> void:
	var z := P.LONG + 0.28
	b.on("teak_door", 1.0, 0.1)
	b.turn = true
	b.sheet(Vector3(P.DOOR.x, 0, z), Vector3(-2 * P.DOOR.x, 0, 0), Vector3(0, P.DOOR.y + P.DOOR.x * 0.7, 0), Vector3(0, 0, -1), TEAK.darkened(0.1), 0.5)
	b.turn = false
	for i in 13:
		b.span(Vector3(-1.8 + i * 0.3 - 0.012, 0, z - 0.012), Vector3(-1.8 + i * 0.3 + 0.012, P.DOOR.y + 1.2, z), TEAK.darkened(0.45))
	b.on("cast_iron")
	for y: float in [0.45, 1.55, 2.65]:
		for s: float in [-1.0, 1.0]:
			b.span(Vector3(minf(s * 1.78, s * 0.22), y - 0.05, z - 0.03), Vector3(maxf(s * 1.78, s * 0.22), y + 0.05, z - 0.01), IRON.darkened(0.2))
			for i in 6:
				b.turned(Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(s * (0.35 + i * 0.26), y, z - 0.03)), [[0.0, 0.016], [0.016, 0.010], [0.024, 0.0]], IRON, 6)
	b.span(Vector3(-0.035, 0, z - 0.05), Vector3(0.035, P.DOOR.y + 1.2, z - 0.01), IRON.darkened(0.3))
	b.on("beam_adze")
	b.box(KvBuild.at(Vector3(0, 1.12, z - 0.12)), Vector3(3.2, 0.16, 0.10), TEAK)      # the bar that keeps it shut
	b.on("cast_iron")
	for x: float in [-1.3, 1.3]:
		b.span(Vector3(x - 0.04, 0.98, z - 0.20), Vector3(x + 0.04, 1.24, z - 0.02), IRON)


## What one only sees from near.
static func _fine(b: KvBakedBuild) -> void:
	for i in LAMPS.size():
		if LAMPS[i][2] > -3.0:
			_lamp(b, i)
	# the wall of guns: a board, pegs of brass
	var z0 := P.WALL_Z.x
	var z1 := P.WALL_Z.y
	b.on("boards", 1.0, 0.0)
	b.sheet(Vector3(P.HALF - 0.03, 0.52, z0), Vector3(0, 0, z1 - z0), Vector3(0, 2.10, 0), Vector3(-1, 0, 0), Color(0.42, 0.36, 0.30), 0.6)
	b.on("teak_door", 1.0, 0.25)
	for y: float in [0.48, 2.62]:
		b.span(Vector3(P.HALF - 0.09, y - 0.06, z0 - 0.08), Vector3(P.HALF, y + 0.06, z1 + 0.08), TEAK)
	for k in 7:
		var z := lerpf(z0, z1, k / 6.0)
		b.span(Vector3(P.HALF - 0.075, 0.5, z - 0.045), Vector3(P.HALF, 2.6, z + 0.045), TEAK.darkened(0.1))
	b.on("cast_iron", 1.0, 0.3)
	for i in 24:
		var y: float = 0.86 + 0.46 * (3 - i / 6)
		for d: float in [-0.17, 0.22]:
			var z := lerpf(z0, z1, (i % 6 + 0.5) / 6.0) + d
			b.rod([Vector3(P.HALF - 0.03, y - 0.055, z), Vector3(P.HALF - 0.20, y - 0.055, z), Vector3(P.HALF - 0.22, y - 0.030, z)], 0.007, IRON, 5)
	# the cage
	b.on("painted_steel")
	var c := P.CAGE
	var green := Color(0.30, 0.38, 0.34)
	for q: Array in [[Vector3(-P.HALF, 0, c.position.y), Vector3(c.end.x, 0, c.position.y)], [Vector3(c.end.x, 0, c.position.y), Vector3(c.end.x, 0, P.LONG)]]:
		var a: Vector3 = q[0]
		var e: Vector3 = q[1]
		for y: float in [0.05, 1.1, 2.55]:
			b.bar(a + Vector3(0, y, 0), e + Vector3(0, y, 0), Vector2(0.05, 0.05), green)
		var n := int(a.distance_to(e) / 0.13)
		for i in n + 1:
			var p := a.lerp(e, float(i) / n)
			b.rod([p + Vector3(0, 2.72 if i % 8 else 2.8, 0), p], 0.008 if i % 8 else 0.022, green, 4)
	_scale(b)


static func _lamp(b: KvBakedBuild, i: int) -> void:
	var l: Array = LAMPS[i]
	var at := Vector3(l[0], l[1], l[2])
	var top := P.EAVES - 0.2 if at.z > 0.0 else 3.9 + (P.RANGE - absf(at.x)) / P.RANGE * 1.2
	if at.z > 0.0:
		top += (P.HALF - absf(at.x)) / P.HALF * (P.RIDGE - P.EAVES)
	b.on("bakelite")
	b.rod([Vector3(at.x, top, at.z), at + Vector3(0, 0.22, 0)], 0.008, Color(0.5, 0.5, 0.5), 4)
	b.on("enamel", 1.0, 0.3)
	b.turned(KvBuild.at(at), [[0.02, 0.27], [0.06, 0.22], [0.10, 0.13], [0.27, 0.03], [0.28, 0.0]], Color(0.20, 0.34, 0.30), 16)
	b.turned(KvBuild.at(at), [[0.27, 0.0], [0.10, 0.12], [0.02, 0.2]], Color(1, 1, 1), 16)
	b.on(KvSheetBuild.GLASS)
	b.turned(KvBuild.at(at), [[0.02, 0.10], [0.045, 0.05], [0.055, 0.0], [0.04, -0.045], [0.0, -0.06]], Color.WHITE, 10)


## The great scale: a plate one drives a trolley onto, a column, a round face with a hand.
static func _scale(b: KvBakedBuild) -> void:
	var at := Vector3(P.DIAL.x, 0, P.DIAL.y)
	b.on("cast_iron", 1.0, 0.2)
	b.span(at + Vector3(-0.65, 0, -0.5), at + Vector3(0.65, 0.09, 0.4), IRON.darkened(0.2))
	b.turned(KvBuild.at(at + Vector3(0, 0, 0.45)), [[0.10, 1.55], [0.09, 1.4], [0.075, 0.5], [0.13, 0.3], [0.16, 0.09]], IRON, 12)
	var face := Transform3D(Basis(Vector3.RIGHT, -PI / 2), at + Vector3(0, 1.98, 0.36))
	b.on("painted_steel", 1.0, 0.3)
	b.turned(face, [[0.40, 0.03], [0.46, 0.05], [0.48, 0.02], [0.48, -0.12], [0.0, -0.14]], Color(0.42, 0.12, 0.09), 28)
	b.on("enamel", 1.0, 0.2)
	b.turned(face, [[0.0, 0.03], [0.40, 0.03]], Color(0.95, 0.92, 0.82), 28)
	b.on("bakelite")
	for i in 40:
		var a := TAU * i / 40.0
		var r := 0.33 if i % 5 == 0 else 0.355
		var d := Vector3(sin(a), cos(a), 0)
		b.bar(at + Vector3(0, 1.98, 0.327) + d * r, at + Vector3(0, 1.98, 0.327) + d * 0.385, Vector2(0.008, 0.003), Color(0.4, 0.4, 0.4))
	b.bar(at + Vector3(0, 1.98, 0.32) - Vector3(sin(0.4), cos(0.4), 0) * 0.08, at + Vector3(0, 1.98, 0.32) + Vector3(sin(0.4), cos(0.4), 0) * 0.34, Vector2(0.014, 0.004), Color(0.5, 0.2, 0.15))


# ---------------------------------------------------------------- the range

static func _range(b: KvBakedBuild) -> void:
	const LOW := 3.9
	const TOP := 5.1
	b.on("patched_concrete", 1.0, 0.25)
	b.sheet(Vector3(-P.RANGE, 0, -0.2), Vector3(2 * P.RANGE, 0, 0), Vector3(0, 0, -24.0), Vector3.UP, Color(0.66, 0.63, 0.58), 0.75)
	b.sheet(Vector3(-P.RANGE, 0, -24.2), Vector3(2 * P.RANGE, 0, 0), Vector3(0, 0, -P.FAR + 24.2), Vector3.UP, Color(0.66, 0.63, 0.58), 1.25)
	for s: float in [-1.0, 1.0]:
		var out := Vector3(-s, 0, 0)
		var a := Vector3(s * P.RANGE, 0, -P.FAR if s > 0 else -0.5)
		b.on("lime_wash")                                     # whitewash that lets go of the bricks
		b.shift = Vector2(s * 3.0, 0)
		b.sheet(a, Vector3(0, 0, (P.FAR - 0.5) * s), Vector3(0, LOW, 0), out, Color(0.74, 0.70, 0.60, 0.42), 1.0)
		b.on("brick")
		for i in 17:                                         # a pillar under each frame of the roof
			var z := -3.0 - i * 6.0
			var x0 := s * P.RANGE
			b.span(Vector3(minf(x0, x0 - s * 0.22), 0, z - 0.26), Vector3(maxf(x0, x0 - s * 0.22), LOW, z + 0.26), Color(0.95, 0.88, 0.80))
		b.on("rusted_tin")
		var foot := Vector3(s * P.RANGE, LOW, 0)
		var ridge := Vector3(0, TOP, 0)
		var down := Vector3(-s * (TOP - LOW), -P.RANGE, 0).normalized()
		for i in 17:                                         # every third field has a row of glass
			var z := -0.5 - i * 6.0
			var long := minf(6.0, P.FAR + z)
			if i % 2 == 1:
				var g0 := foot.lerp(ridge, 0.42)
				var g1 := foot.lerp(ridge, 0.74)
				_tin(b, foot, g0, z, long, down)
				_tin(b, g1, ridge, z, long, down)
				b.on(KvSheetBuild.WINDOW)
				for k in 5:
					var q := long / 5.0
					b.quad([g0 + Vector3(0, 0, z - q * k), g0 + Vector3(0, 0, z - q * (k + 1)), g1 + Vector3(0, 0, z - q * (k + 1)), g1 + Vector3(0, 0, z - q * k)], down, NIGHT.lightened(0.18).darkened(0.25 * ((i * 3 + k * 7) % 3) * 0.6))
				b.on("painted_steel")
				for k in 6:
					b.bar(g0 + Vector3(0, -0.02, z - long / 5.0 * k), g1 + Vector3(0, -0.02, z - long / 5.0 * k), Vector2(0.04, 0.05), IRON)
				b.on("rusted_tin")
			else:
				_tin(b, foot, ridge, z, long, down)
	b.on("painted_steel")
	for i in 17:
		_frame(b, -3.0 - i * 6.0, LOW, TOP)
	# where the balls end: old sleepers behind a bank of sand
	b.on("beam_adze")
	b.shift = Vector2(1.3, 0.4)
	b.sheet(Vector3(-P.RANGE, 0, -P.FAR), Vector3(2 * P.RANGE, 0, 0), Vector3(0, TOP, 0), Vector3(0, 0, 1), TEAK.darkened(0.1), 0.8)
	b.on("grindstone")
	for i in 20:
		var x := -P.RANGE + i * 0.75
		var h := func(u: float) -> float: return 1.35 + 0.25 * sin(u * 1.3) + 0.12 * sin(u * 3.7 + 1.0)
		b.quad([Vector3(x, 0, -P.FAR + 1.5), Vector3(x + 0.75, 0, -P.FAR + 1.5), Vector3(x + 0.75, h.call(x + 0.75), -P.FAR), Vector3(x, h.call(x), -P.FAR)], Vector3(0, 0.75, 0.66), Color(0.95, 0.78, 0.55))
	# the bench and its booths
	b.on("teak_door", 1.0, 0.3)
	var w := P.BOOTH * P.BOOTHS * 0.5
	b.sheet(Vector3(-w, P.BENCH, -0.35), Vector3(2 * w, 0, 0), Vector3(0, 0, -0.6), Vector3.UP, TEAK, 0.35)
	b.sheet(Vector3(-w, 0.0, -0.40), Vector3(2 * w, 0, 0), Vector3(0, P.BENCH - 0.05, 0), Vector3(0, 0, 1), TEAK.darkened(0.25), 0.7)
	b.sheet(Vector3(-w, P.BENCH - 0.05, -0.35), Vector3(2 * w, 0, 0), Vector3(0, 0.05, 0), Vector3(0, 0, 1), TEAK, 0.7)
	b.sheet(Vector3(w, 0.0, -0.95), Vector3(-2 * w, 0, 0), Vector3(0, P.BENCH, 0), Vector3(0, 0, -1), TEAK.darkened(0.25), 0.9)
	b.on("boards")
	for i in P.BOOTHS + 1:
		var x := (i - P.BOOTHS * 0.5) * P.BOOTH
		b.span(Vector3(x - 0.02, 0, -1.25), Vector3(x + 0.02, 1.62, -0.2), Color(0.80, 0.74, 0.62))
		b.span(Vector3(x - 0.035, 1.62, -1.28), Vector3(x + 0.035, 1.66, -0.17), TEAK)
	b.on("lime_wash")                                        # a cloth on each place
	for i in P.BOOTHS:
		var x := (i - P.BOOTHS * 0.5 + 0.5) * P.BOOTH
		b.span(Vector3(x - 0.42, P.BENCH, -0.88), Vector3(x + 0.42, P.BENCH + 0.006, -0.42), CLOTH)
	# rails for those of straw who walk, frames for the plates
	b.on("painted_steel")
	for s: Array in P.STRAW:
		if s[2] > 0.0:
			for d: float in [-0.14, 0.14]:
				b.span(Vector3(-6.4, 0.0, -s[1] + d - 0.02), Vector3(6.4, 0.045, -s[1] + d + 0.02), Color(0.55, 0.40, 0.32))
	for q: Array in P.PLATES:
		var at := Vector3(q[0], 0, -q[1])
		for d: float in [-q[3] - 0.14, q[3] + 0.14]:
			b.bar(at + Vector3(d, 0, 0.35), at + Vector3(d, q[2] + 0.55, 0), Vector2(0.05, 0.05), IRON)
			b.bar(at + Vector3(d, 0, -0.35), at + Vector3(d, q[2] + 0.55, 0), Vector2(0.05, 0.05), IRON)
		b.bar(at + Vector3(-q[3] - 0.22, q[2] + 0.55, 0), at + Vector3(q[3] + 0.22, q[2] + 0.55, 0), Vector2(0.06, 0.06), IRON)
	for m: int in P.MARKS:                                   # a tin plate for each number, on two rods
		var h := 0.30 + 0.0035 * m
		var at := Vector3(-P.RANGE + 1.0, 3.05, -m + 0.46)
		b.span(at - Vector3(h * 1.25, h, 0.012), at + Vector3(h * 1.25, h, 0.0), Color(0.16, 0.22, 0.21))
		for x: float in [-h, h]:
			b.rod([at + Vector3(x, h, -0.006), Vector3(at.x + x, 4.0 + (1.0 + x) / P.RANGE * 1.2, at.z)], 0.012, IRON, 4)
	for i in LAMPS.size():
		if LAMPS[i][2] < -3.0:
			_lamp(b, i)


static func _tin(b: KvBakedBuild, lo: Vector3, hi: Vector3, z: float, long: float, down: Vector3) -> void:
	if lo.x > 0.0 or hi.x > 0.0:
		b.sheet(lo + Vector3(0, 0, z - long), Vector3(0, 0, long), hi - lo, down, Color(0.80, 0.74, 0.70), 1.6)
	else:
		b.sheet(lo + Vector3(0, 0, z), Vector3(0, 0, -long), hi - lo, down, Color(0.80, 0.74, 0.70), 1.6)


static func _frame(b: KvBakedBuild, z: float, low: float, top: float) -> void:
	var c := Color(0.42, 0.34, 0.28)
	b.bar(Vector3(-P.RANGE, low, z), Vector3(P.RANGE, low, z), Vector2(0.07, 0.09), c)
	for s: float in [-1.0, 1.0]:
		b.bar(Vector3(s * P.RANGE, low + 0.02, z), Vector3(0, top - 0.06, z), Vector2(0.07, 0.09), c)
		for k in 3:
			var x := s * P.RANGE * (0.25 + 0.25 * k)
			var y := lerpf(top - 0.06, low, absf(x) / P.RANGE)
			b.bar(Vector3(x, low, z), Vector3(x, y, z), Vector2(0.045, 0.045), c)
			b.bar(Vector3(x, low, z), Vector3(x - s * P.RANGE * 0.25, lerpf(top - 0.06, low, absf(x - s * P.RANGE * 0.25) / P.RANGE), z), Vector2(0.04, 0.04), c)


# ---------------------------------------------------------------- small things

static func _things(b: KvBuild) -> void:
	var put := func(n: String, at: Vector3, turn := 0.0, big := 1.0, most := 700) -> void:
		b.thing(n, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * big * (1.7 if n == "sack" else 1.0)), at), most)
	var c := P.CAGE
	for q: Array in [["trunk", 0.6, 4.9, 0.1], ["trunk", 1.7, 5.0, -0.2], ["crate", 3.4, 5.1, 0.3], ["sack", 0.7, 3.4, 0.4], ["sack", 1.3, 3.0, 1.9], ["oil_drum", 3.6, 3.6, 0.0], ["rope_coil", 2.3, 3.4, 0.7], ["violin_case", 2.5, 4.9, 1.2], ["sewing_machine", 3.5, 1.4, -1.2],
		["typewriter", 0.6, 1.6, 1.4], ["radio", 1.1, 5.0, 0.2]]:
		var up := 0.45 if q[0] == "radio" else 0.0
		put.call(q[0], Vector3(c.position.x + q[1], up, c.position.y + q[2]), q[3])
	for t: Array in P.SIDES:
		var z: float = t[1]
		put.call("tool_roll", Vector3(-8.75, P.TABLE, z - 0.7), PI / 2)
		put.call("oil_can", Vector3(-8.82, P.TABLE, z + 0.75), 0.4)
		put.call("screw_box", Vector3(-8.8, P.TABLE, z + 2.05), PI / 2)
		put.call("lamp_on_arm", Vector3(-8.85, P.TABLE, z - 2.5), PI / 2)
		put.call("grindstone", Vector3(-8.8, P.TABLE, z + 1.45), PI / 2)
		put.call("brass_wheels", Vector3(-8.4, P.TABLE, z + 0.1), 0.3)
		put.call("jar", Vector3(-8.85, P.TABLE, z + 0.35), 0.0)
		put.call("stool", Vector3(-7.75, 0, z + 0.6), 0.5)
	put.call("ledger", Vector3(-8.8, P.TABLE, 11.1), 1.4)
	put.call("scale", Vector3(-8.75, P.TABLE, 18.2), PI / 2)
	put.call("small_stove", Vector3(-9.3, 0, 12.25), PI / 2)
	put.call("kettle", Vector3(-9.3, 0.42, 12.25), 0.6)
	for q: Array in [[-9.45, 3.0, 0.0], [9.3, 21.4, 0.4], [9.35, 2.2, 0.2]]:
		put.call("sack", Vector3(q[0], 0, q[1]), q[2])
	for q: Array in [[-9.3, 1.6], [9.2, 1.0], [9.2, 27.1], [-4.4, 27.0]]:
		put.call("crate", Vector3(q[0], 0, q[1]), q[1])
	put.call("crate", Vector3(9.25, 0.42, 1.05), 0.5)
	put.call("bench", Vector3(-3.0, 0, 27.2), 0.0)
	for x: float in [-6.55, 6.55]:
		put.call("mat", Vector3(x, 0.005, -1.2), PI / 2, 1.0)
	put.call("broom", Vector3(-9.75, 0, 19.9), 0.3)
	for x: float in [-7.0, 7.0]:
		for i in 6:
			put.call("sack", Vector3(x + 0.12 * (i % 2), 0.30 * (i / 3), -8.6 - 1.0 * (i % 3)), i * 0.8, 1.0, 300)
	b.thing("wall_clock", Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 2.2), Vector3(0, 5.0, P.LONG - 0.06)), 900)
