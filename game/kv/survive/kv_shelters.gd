class_name KvShelters
extends Node3D
## The shelters of the lane (chapter 58, S-04): real rooms with a lantern. Before one fails it says so three times: water
## drips, the lantern swings and dust falls, the beams crack. Then the light goes, the ceiling comes down and the rain is in.
## Places are (metres uphill, metres from the middle, + = north), as in KvLanePeople.

signal broke(id: String)

## [id, kind, holds, from x, to x, where people stand]
const SMALL_M := 35.0                     ## lantern, drip and dust: nobody sees them further away, the glow stays
const PLACES := [
	["S1", "corner", 2, 0.0, 9.0, Vector2(6.6, -3.4)], ["N1", "corner", 2, 0.0, 7.0, Vector2(2.1, 2.9)],
	["S2", "room", 4, 9.0, 18.0, Vector2(11.0, -2.7)], ["S3", "room", 4, 19.4, 28.0, Vector2(23.4, -2.7)],
	["N4", "room", 4, 27.0, 33.0, Vector2(29.6, 3.1)], ["S5", "room", 4, 37.0, 47.0, Vector2(39.6, -2.9)],
	["N6", "room", 4, 52.0, 60.0, Vector2(57.6, 2.9)], ["S6", "room", 4, 48.6, 59.0, Vector2(53.6, -2.8)],
	["N7", "room", 4, 60.0, 69.0, Vector2(62.0, 2.9)],
	["N3", "strong", 6, 14.2, 27.0, Vector2(17.05, 3.2)], ["S4", "strong", 6, 28.0, 37.0, Vector2(33.0, -3.4)], ["N5", "strong", 6, 33.0, 40.0, Vector2(34.4, 2.9)],
]
const DEEP := 6.0                         ## m behind the front that belongs to it
const HIGH := 2.3                         ## m, where the lantern hangs
const LIT := 26.0                         ## m: farther away only the glow is drawn
const RATE := 22050

## What a broken one still keeps off: [roof, walls]. None is a place to wait for the morning (D-1822).
const LEFT := {"tin": [0.15, 0.35], "beam": [0.25, 0.35], "wall": [0.70, 0.10], "door": [0.85, 0.15], "stove": [0.95, 0.40]}

static var _bank := {}
static var _by_id := {}

var plan: KvLanePlan
var rules: KvSurvive
var ruins := KvRuins.new()                ## how each one breaks (K-29)
var here := {}                           ## id → {node, light, glow, drip, dust, at, lit, shake}
var _voice := {}
var _t := 0.0
var _eye := Vector3.ZERO


static func houses(ground: KvGround = null) -> Array:
	return (ground.places if ground else PLACES).map(func(p: Array) -> Dictionary: return {"id": p[0], "kind": p[1], "holds": p[2]})


static func of(id: String) -> Array:
	if _by_id.is_empty():
		for p: Array in PLACES + KvQuarterPlan.shelters() + KvTowns.shelters():
			_by_id[p[0]] = p
	return _by_id.get(id, [])


## Which shelter is this point in? "" = none.
static func at(p: Vector3) -> String:
	if KvGroundPlan.wanted and KvGroundPlan.beyond(p.x, p.z) and KvQuarterPlan.inside(p.x, p.z).get("kind", "") != "ship":
		return KvTowns.house_at(p)
	if p.z > KvLanePlan.SOUTH_END:
		var h := KvQuarterPlan.inside(p.x, p.z)
		if h.has("shelter") and h.id == "ship" and p.y > KvShipPlan.OVER_IT:
			return ""                            # on its deck the storm still finds you
		return h.id if h.has("shelter") else ""
	var side := 1.0 if p.z < 0.0 else -1.0
	var deep := absf(p.z) - KvLanePlan.HALF
	if deep < 0.1 or deep > DEEP:
		return ""
	for s: Array in PLACES:
		if p.x > s[3] and p.x < s[4] and signf(s[5].y) == side:
			return s[0]
	return ""


static func world(p: Vector2, plan_: KvLanePlan) -> Vector3:
	return Vector3(p.x, plan_.level(p.x, -p.y), -p.y)


func setup(plan_: KvLanePlan, rules_: KvSurvive, lane: KvLane = null) -> void:
	plan = plan_
	add_child(ruins)
	if lane:
		ruins.setup(lane)
	rules = rules_
	rules.sign_of.connect(_sign)
	rules.failed.connect(_fall)


func _ready() -> void:
	if _bank.is_empty():
		_bank = {"drip": make_drip(), "crack": make_crack(), "crash": make_crash()}
	for p: Array in KvGround.of_plan(plan).places:
		_furnish(p)


func _furnish(p: Array) -> void:
	var n := Node3D.new()
	n.name = p[0]
	n.position = world(p[5], plan) + Vector3(0.7, 0, 0)
	add_child(n)
	var lantern := KvThings.make("lantern")
	lantern.position = Vector3(0, HIGH - 0.25, 0)
	lantern.lod_bias = 1.5                   # it hangs over one's head, nobody holds it before the eyes
	n.add_child(lantern)
	for m: GeometryInstance3D in [lantern] + lantern.find_children("*", "GeometryInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # it would stand in its own light
	only_near(lantern, SMALL_M)              # its glow is seen from everywhere
	if KvTowns.owns(p[0]) and p[0].length() > 2:      # high rooms: it hangs from the ceiling on a long cord. "S1" and "S2" are houses of the lane too, a town's is "S2K"
		var cord := _ball(0.006, Color(0.10, 0.09, 0.08))
		cord.scale = Vector3(1, 118, 1)
		cord.position = Vector3(0, HIGH + 0.70, 0)
		n.add_child(cord)
		only_near(cord, SMALL_M)
	var glow := _ball(0.05, Color(1.0, 0.72, 0.34))
	glow.position = Vector3(0, HIGH - 0.13, 0)
	n.add_child(glow)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.70, 0.38)
	light.omni_range = 6.5
	light.light_energy = 1.5
	light.position = glow.position + Vector3(0, -0.12, 0)
	light.visible = false
	n.add_child(light)
	var drip := _rain(26, 0.5, 0.9)
	var dust := _rain(24, 0.9, 1.6)
	(dust.mesh as QuadMesh).size = Vector2(0.03, 0.03)
	(dust.material_override as StandardMaterial3D).albedo_color = Color(0.75, 0.70, 0.60, 0.5)
	dust.gravity = Vector3(0.2, -1.1, 0)
	for q: CPUParticles3D in [drip, dust]:
		q.position = Vector3(0, HIGH, 0)
		n.add_child(q)
		only_near(q, SMALL_M)
	var v := AudioStreamPlayer3D.new()
	v.bus = KvSound.REST
	v.unit_size = 5.0
	v.max_distance = 60.0
	v.position = Vector3(0, HIGH, 0)
	n.add_child(v)
	_voice[p[0]] = v
	here[p[0]] = {"node": n, "lantern": lantern, "light": light, "glow": glow, "drip": drip, "dust": dust, "at": n.position, "space": KvSeen.ASK, "lit": 1.0, "shake": 0.0, "stage": 0}


## Low, Middle and High each have their own distance.
static func by_tier(m: Array) -> float:
	return m[clampi(Graphics.tier, 0, 2)]


## Small things aren't drawn from `m` metres on: fifty rooms and coats at once cost a phone more than a whole street (K-41).
static func only_near(n: Node, m: float) -> void:
	if n is GeometryInstance3D:
		n.visibility_range_end = m
		n.visibility_range_end_margin = m * 0.08
	for c in n.get_children():
		only_near(c, m)


static func _ball(r: float, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = 2.0 * r
	s.radial_segments = 10
	s.rings = 5
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = c * 1.6
	m.material_override = mat
	return m


static func _rain(n: int, wide: float, life: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.amount = n
	c.lifetime = life
	c.emitting = false
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(wide * 1.6, 0.02, wide)
	c.direction = Vector3.DOWN
	c.spread = 3.0
	c.initial_velocity_min = 0.2
	c.initial_velocity_max = 0.8
	c.gravity = Vector3(0, -9.0, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.006, 0.13)
	c.mesh = q
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_color = Color(0.72, 0.82, 0.92, 0.42)
	c.material_override = m
	return c


func look_from(eye: Vector3) -> void:
	_eye = eye
	ruins.look_from(eye)


func stands(id: String) -> bool:
	return rules.shelters.has(id) and rules.shelters[id].stands


## What is around somebody for warmth. A roof that came down is none.
func around(p: Vector3, place: Dictionary) -> Dictionary:
	var id := at(p)
	if id == "" or not rules.shelters.has(id):
		return place
	var out := place.duplicate()
	if stands(id):
		out.roof = 1.0
		out.walls = maxf(float(place.get("walls", 0.0)), 0.8)
		out.fire = maxf(float(place.get("fire", 0.0)), 0.16)      # a lantern, other people, no wind. A real fire does more
	else:
		var left: Array = LEFT[KvRuins.OF[id][0] if KvRuins.OF.has(id) else "beam"]
		out.roof = left[0]
		out.walls = minf(float(place.get("walls", 0.0)), left[1])
	return out


func _sign(id: String, nth: int) -> void:
	var h: Dictionary = here.get(id, {})
	if h.is_empty():
		return
	h.stage = nth
	var kind := ruins.kind(id) if ruins.all.has(id) else ""
	if kind != "":                            # it shows and sounds by itself. The lantern swings in all of them
		ruins.sign_(id, nth)
		h.shake = [0.0, 0.15, 0.5, 1.0][nth]
		h.drip.emitting = kind in ["tin", "beam"]
		return
	match nth:
		1:
			h.drip.emitting = true
			_say(id, "drip")
		2:
			h.dust.emitting = true
			h.shake = 0.5
			_say(id, "crack", -5.0)
		3:
			h.shake = 1.0
			_say(id, "crack", 2.0)


func _fall(id: String) -> void:
	var h: Dictionary = here.get(id, {})
	if h.is_empty():
		return
	h.lit = 0.0
	h.stage = 4
	h.shake = 0.0
	h.dust.emitting = false
	var kind := ruins.kind(id) if ruins.all.has(id) else ""
	if kind in ["wall", "door", "stove"]:     # its roof is still there
		h.drip.emitting = false
		ruins.fall(id)
		broke.emit(id)
		return
	h.drip.amount = 110
	h.drip.emission_box_extents = Vector3(1.9, 0.02, 1.1)
	h.drip.emitting = true
	if kind != "":
		ruins.fall(id)
	else:
		_say(id, "crash", 6.0)
		_debris(h.at)
	broke.emit(id)


## What was the ceiling: planks and tin, with weight. They stay.
func _debris(at_: Vector3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at_)
	for i in 7:
		var b := RigidBody3D.new()
		var tin := i % 3 == 0
		var size := Vector3(rng.randf_range(0.7, 1.1), 0.012, rng.randf_range(0.5, 0.8)) if tin else Vector3(rng.randf_range(0.9, 1.7), 0.035, 0.14)
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		m.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.34, 0.36, 0.36) if tin else Color(0.23, 0.17, 0.12)
		mat.metallic = 0.5 if tin else 0.0
		mat.roughness = 0.35 if tin else 0.7
		m.material_override = mat
		b.add_child(m)
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = size
		c.shape = s
		b.add_child(c)
		b.collision_layer = 0                 # nobody gets stuck on them
		b.collision_mask = 1
		b.mass = 6.0 if tin else 4.0
		b.position = at_ + Vector3(rng.randf_range(-1.2, 0.8), HIGH - 0.1, rng.randf_range(-0.7, 0.7))
		b.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0, TAU), rng.randf_range(-0.4, 0.4))
		b.angular_velocity = Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-3, 3))
		only_near(b, 50.0)
		add_child(b)


func _say(id: String, what: String, db := 0.0) -> void:
	var v: AudioStreamPlayer3D = _voice[id]
	v.stream = _bank[what]
	v.volume_db = db
	v.pitch_scale = 0.9 + 0.2 * fposmod(hash(id) * 0.01, 1.0)
	v.play()


func _process(dt: float) -> void:
	_t += dt
	var near := []
	for id: String in here:
		near.append([here[id].at.distance_squared_to(_eye), id])
	near.sort()
	var spot := KvSeen.from(_eye, KvSeen.level)          # a lantern in a room nobody can look into isn't drawn; its light is
	for i in near.size():
		var h: Dictionary = here[near[i][1]]
		var wave: float = sin(_t * 2.3 + float(i)) * float(h.shake)
		var k: float = h.lit * (1.0 - h.shake * 0.65 * float(fposmod(_t * 7.3 + i, 1.0) < 0.35))
		h.light.visible = i < 3 and near[i][0] < LIT * LIT and k > 0.01
		h.light.light_energy = 1.5 * k
		if h.space == KvSeen.ASK:
			h.space = KvSeen.space_of(h.at + Vector3(0, HIGH - 0.25, 0))
		h.lantern.visible = KvSeen.is_in(spot, h.space)
		h.glow.visible = k > 0.05 and h.lantern.visible
		h.lantern.rotation.z = 0.35 * wave
		if h.stage in [2, 3] and not ruins.all.has(near[i][1]) and not _voice[near[i][1]].playing and fposmod(_t, 3.0) < dt:
			_say(near[i][1], "crack", -8.0 + 5.0 * h.stage)


# ---------------------------------------------------------------- sounds, all made here

static func _wav(n: int, f: Callable, loop := false) -> AudioStreamWAV:
	var d := PackedByteArray()
	d.resize(n * 2)
	for i in n:
		d.encode_s16(i * 2, int(clampf(f.call(i), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = d
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w


static func make_drip() -> AudioStreamWAV:
	return _wav(RATE * 2, func(i: int) -> float:
		var out := 0.0
		for a: Array in [[0.05, 1300.0], [0.42, 1650.0], [0.66, 1180.0], [1.2, 1500.0], [1.55, 1390.0]]:
			var s: float = i / float(RATE) - a[0]
			if s > 0.0 and s < 0.12:
				out += 0.4 * sin(TAU * (a[1] + 2600.0 * s) * s) * exp(-38.0 * s)
		return out)


## Old wood under weight: a slow groan and two sharp breaks.
static func make_crack() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	return _wav(int(RATE * 1.5), func(i: int) -> float:
		var s := i / float(RATE)
		var groan := 0.35 * sin(TAU * (74.0 + 16.0 * sin(s * 5.0)) * s) * (0.5 + 0.5 * sin(TAU * 23.0 * s)) * smoothstep(0.0, 0.2, s) * smoothstep(1.4, 0.7, s)
		for at_: float in [0.35, 0.92]:
			if s > at_:
				groan += rng.randf_range(-0.9, 0.9) * exp(-60.0 * (s - at_))
		return groan)


static func make_crash() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var low := [0.0]
	return _wav(int(RATE * 2.4), func(i: int) -> float:
		var s := i / float(RATE)
		low[0] = lerpf(low[0], rng.randf_range(-1.0, 1.0), 0.05)
		var out: float = 3.2 * low[0] * exp(-2.4 * s)
		for a: Array in [[0.0, 210.0], [0.14, 330.0], [0.31, 520.0], [0.55, 410.0], [0.9, 640.0]]:
			var u: float = s - a[0]
			if u > 0.0:
				out += 0.32 * sin(TAU * a[1] * u) * sin(TAU * a[1] * 1.51 * u) * exp(-7.0 * u) + 0.4 * rng.randf_range(-1, 1) * exp(-32.0 * u)
		return out)
