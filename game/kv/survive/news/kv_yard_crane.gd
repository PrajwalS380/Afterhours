class_name KvYardCrane
extends Node3D
## Level 10 and every gale night in the port quarter after it (S-16): the crane over the box yard swings in the wind, and
## a steel box falls every minute. It comes down on a stack: who sits up there with a gun hears the wire first.
## Everything follows from the clock of the night, so server and phones see the same without a word between them.
##   crane.setup(plan, rules); crane.landed → what it does to people is the night's business

signal snapped(at: Vector3)
signal landed(at: Vector3, foot: Rect2, top: float)

const EVERY_S := 60.0
const FOOT := Vector2(98.8, 127.5)
const HIGH := 25.0
const JIB := 74.0
const FROM := Vector2(113.0, 127.5)        ## behind the wall: from there it takes the next one
const HANGS := 11.0                        ## m over the ground: the underside of a box on its way
const G := 9.81
const IRON := Color(0.10, 0.11, 0.115, 0.55)
const YELLOW := Color(0.42, 0.27, 0.045, 0.7)
const PAINT := [Color(0.27, 0.10, 0.06, 0.75), Color(0.07, 0.17, 0.22, 0.7), Color(0.11, 0.20, 0.12, 0.72)]

var plan: KvLanePlan
var rules: KvSurvive
var sites: Array[Dictionary] = []          ## {at: Vector2 the middle, y: what it lands on, t: when, c: colour}
var down := 0                              ## so many lie there
var _swing_s := 0.0
var _jib := Node3D.new()
var _load := MeshInstance3D.new()
var _wires := MeshInstance3D.new()
var _voice := AudioStreamPlayer3D.new()
var _groan := AudioStreamPlayer3D.new()
var _told := -1
var _lamp := OmniLight3D.new()            ## under the hook: its light runs over the stacks before the box comes
var _glows := ShaderMaterial.new()


static func tonight(level: int) -> bool:
	return level >= 10 and KvNightKind.has(level, "gale")


func setup(plan_: KvLanePlan, rules_: KvSurvive, seed_: int) -> void:
	plan = plan_
	rules = rules_
	sites = drops(plan, rules.long, seed_)


## Where and when. Only on stacks with room on top, never two in a row beside each other.
static func drops(plan_: KvLanePlan, long: float, seed_: int) -> Array[Dictionary]:
	var d := KvQuarterPlan.data()
	var two := {}
	for b: Array in d.boxes:
		if b[2] == 1:
			two[Vector2(b[0], b[1])] = true
	var free_ := []
	for b: Array in d.boxes:
		if b[2] == 0 and not two.has(Vector2(b[0], b[1])):
			free_.append(Vector2(b[0] + d.box[0] * 0.5, b[1] + d.box[2] * 0.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 31 + 7
	var out: Array[Dictionary] = []
	var t := long * KvSurvive.FIRST + 30.0
	while t < long * KvSurvive.STILL - 8.0 and not free_.is_empty():
		var i := rng.randi() % free_.size()
		if out and free_.size() > 6:
			while (free_[i] as Vector2).distance_to(out[-1].at) < 14.0:
				i = (i + 1) % free_.size()
		var at: Vector2 = free_.pop_at(i)
		out.append({"at": at, "y": KvQuarterPlan.height(plan_, at.x) + float(d.box[1]), "t": t, "c": rng.randi() % PAINT.size()})
		t += EVERY_S
	return out


static func fall_s(high: float) -> float:
	return sqrt(2.0 * high / G)


## Where the load is at `t`: {on: which site, at: Vector3 its underside, loose: it falls, hook: the wire's end}
func pose(t: float) -> Dictionary:
	var n := sites.size()
	for i in n:
		if t < sites[i].t:
			var s := sites[i]
			var ground: float = s.y
			var over := Vector3(s.at.x, ground - 2.6 + HANGS, s.at.y)
			var falls := fall_s(over.y - ground)
			var left: float = s.t - t
			if left <= falls:
				var u := falls - left
				return {"on": i, "at": over - Vector3(0, 0.5 * G * u * u, 0), "loose": true, "hook": over + Vector3(0, 4.6 + minf(u * 3.0, 2.5), 0)}
			var from := Vector3(FROM.x, 2.0, FROM.y)
			var k := 1.0 - clampf((left - falls - 5.0) / (EVERY_S - 18.0), 0.0, 1.0)      # five seconds it hangs over its place
			var up := smoothstep(0.0, 0.25, k)
			var turn := smoothstep(0.22, 1.0, k)
			var a := _polar(FROM)
			var b := _polar(s.at)
			var yaw := lerp_angle(a.x, b.x, turn)
			var reach := lerpf(a.y, b.y, turn)
			var at := Vector3(FOOT.x + sin(yaw) * reach, lerpf(lerpf(from.y, HIGH - 7.5, up), over.y, smoothstep(0.6, 1.0, k)), FOOT.y + cos(yaw) * reach)
			return {"on": i, "at": at, "loose": false, "hook": at + Vector3(0, 4.6, 0)}
	return {}


static func _polar(p: Vector2) -> Vector2:
	var d := p - FOOT
	return Vector2(atan2(d.x, d.y), d.length())


func _ready() -> void:
	name = "YardCrane"
	_tower()
	_load.mesh = _box(PAINT[0])
	add_child(_load)
	_wires.mesh = _wire()
	add_child(_wires)
	_glows.shader = preload("res://game/kv/world/hall/kv_hall_light.gdshader")
	var red := Color(1.0, 0.10, 0.04)
	_glow([Vector3(0, 1.3, JIB), Vector3(0, 1.3, JIB * 0.5), Vector3(0, 6.4, 0), Vector3(0, 1.3, -11.5)], red, 0.55, _jib)
	_glow([Vector3(0, -0.25, 0)], Color(1.0, 0.86, 0.60), 0.75, _wires)
	_lamp.light_color = Color(1.0, 0.84, 0.60)
	_lamp.light_energy = 7.0                 # an ordinary lamp: a new kind of light would have to be built while people play (D-1831)
	_lamp.omni_range = 15.0
	_lamp.shadow_enabled = false
	_lamp.position.y = -5.2                  # below the box, or it would only light its lid
	_wires.add_child(_lamp)
	for v: AudioStreamPlayer3D in [_voice, _groan]:
		v.bus = KvSound.WORLD
		v.unit_size = 16.0
		v.max_distance = 150.0
		add_child(v)
	_groan.stream = KvCrates.sound("creak")


## 6.1 m of folded steel, with the frames and the doors' bars.
static func _box(c: Color) -> ArrayMesh:
	var d := KvQuarterPlan.data()
	var s := Vector3(d.box[0], d.box[1], d.box[2])
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.RUST, 0)
	b.box(KvBuild.at(Vector3(0, s.y * 0.5, 0)), s - Vector3(0.12, 0.10, 0.12), c)
	for i in 26:                             # the folds
		var x := (i - 12.5) * (s.x - 0.35) / 26.0
		for z: float in [-1.0, 1.0]:
			b.box(KvBuild.at(Vector3(x, s.y * 0.5, z * (s.z * 0.5 - 0.045))), Vector3(0.10, s.y - 0.24, 0.05), c.darkened(0.08))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(KvBuild.at(Vector3(x * (s.x * 0.5 - 0.06), s.y * 0.5, z * (s.z * 0.5 - 0.06))), Vector3(0.12, s.y, 0.12), c.darkened(0.2))
	for y: float in [0.06, s.y - 0.06]:
		for z: float in [-1.0, 1.0]:
			b.box(KvBuild.at(Vector3(0, y, z * (s.z * 0.5 - 0.05))), Vector3(s.x, 0.12, 0.10), c.darkened(0.2))
		for x: float in [-1.0, 1.0]:
			b.box(KvBuild.at(Vector3(x * (s.x * 0.5 - 0.05), y, 0)), Vector3(0.10, 0.12, s.z), c.darkened(0.2))
	for z: float in [-0.75, -0.25, 0.25, 0.75]:
		b.rod([Vector3(s.x * 0.5 - 0.02, 0.1, z), Vector3(s.x * 0.5 - 0.02, s.y - 0.1, z)], 0.018, IRON, 5)
	return b.mesh(KvThings.material())


## Four wires from the hook to the corners. The long one above it is drawn 1 m long and stretched.
static func _wire() -> ArrayMesh:
	var d := KvQuarterPlan.data()
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 0)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.rod([Vector3(0, 0, 0), Vector3(x * d.box[0] * 0.48, -2.0, z * d.box[2] * 0.48)], 0.014, IRON, 3)
	b.box(KvBuild.at(Vector3(0, 0.12, 0)), Vector3(0.35, 0.42, 0.22), YELLOW)
	return b.mesh(KvThings.material())


func _glow(at: Array, c: Color, r: float, on: Node3D) -> void:
	var b := KvBuild.new()
	for p: Vector3 in at:
		KvBoatHall._card(b, p, 100, c, r)
	var m := MeshInstance3D.new()
	m.mesh = b.mesh(_glows)
	m.custom_aabb = AABB(Vector3(-3, -3, -14), Vector3(6, 12, JIB + 18))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(m)


func _tower() -> void:
	var y0 := KvQuarterPlan.height(plan, FOOT.x)
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.RUST, 0)
	_lattice(b, Vector3(FOOT.x, y0, FOOT.y), Vector3(FOOT.x, HIGH, FOOT.y), 0.55, 14)
	b.box(KvBuild.at(Vector3(FOOT.x, y0 + 0.25, FOOT.y)), Vector3(1.9, 0.5, 1.9), Color(0.20, 0.20, 0.19, 0.95))
	var m := MeshInstance3D.new()
	m.mesh = b.mesh(KvThings.material())
	add_child(m)
	b = KvBuild.new()                        # z looks along the jib
	b.uv2 = Vector2(KvBuild.RUST, 0)
	_lattice(b, Vector3(0, 0.4, -12), Vector3(0, 0.4, JIB), 0.45, 40)
	b.box(KvBuild.at(Vector3(0, -0.6, -10.5)), Vector3(1.6, 1.9, 2.2), Color(0.20, 0.20, 0.19, 0.95))
	b.box(KvBuild.at(Vector3(0.95, -0.5, 1.2)), Vector3(1.0, 1.7, 1.5), YELLOW)
	_lattice(b, Vector3(0, 0.8, 0), Vector3(0, 6.0, 0), 0.3, 4)
	b.rod([Vector3(0, 6, 0), Vector3(0, 0.9, JIB * 0.62)], 0.03, IRON, 4)
	b.rod([Vector3(0, 6, 0), Vector3(0, 0.9, -11)], 0.03, IRON, 4)
	m = MeshInstance3D.new()
	m.mesh = b.mesh(KvThings.material())
	_jib.position = Vector3(FOOT.x, HIGH, FOOT.y)
	_jib.add_child(m)
	add_child(_jib)
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	var s := CollisionShape3D.new()
	s.shape = BoxShape3D.new()
	s.shape.size = Vector3(1.9, 6.0, 1.9)
	s.position = Vector3(FOOT.x, y0 + 3.0, FOOT.y)
	body.add_child(s)
	add_child(body)


static func _lattice(b: KvBuild, a: Vector3, z: Vector3, half: float, n: int) -> void:
	var up := (z - a).normalized()
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP).normalized() * half
	var over := up.cross(side.normalized()) * half
	var four := [side + over, -side + over, -side - over, side - over]
	for q: Vector3 in four:
		b.rod([a + q, z + q], 0.055, YELLOW, 4)
	for i in n:
		var p0 := a.lerp(z, i / float(n))
		var p1 := a.lerp(z, (i + 1.0) / n)
		for k in 4:
			b.rod([p0 + four[(k + i) % 4], p1 + four[(k + i + 1) % 4]], 0.022, YELLOW.darkened(0.15), 3)


func _physics_process(_dt: float) -> void:
	while down < sites.size() and rules.t >= sites[down].t:
		_lie(sites[down], rules.t - sites[down].t < 1.0)
		down += 1


func _process(dt: float) -> void:
	if rules.phase == "still":
		return                               # it hangs where it hangs
	_swing_s += dt
	_glows.set_shader_parameter("t", _swing_s)
	var p := pose(rules.t)
	_load.visible = not p.is_empty()
	_wires.visible = _load.visible
	_lamp.visible = _load.visible and not p.loose
	if p.is_empty():
		_jib.rotation.y += 0.004 * sin(_swing_s * 0.4) * dt
		return
	var wind := KvBody.wind.length()
	var sway := 0.0 if p.loose else 0.010 * minf(wind, 14.0)
	var lean := Vector2(sin(_swing_s * 0.93) * sway, sin(_swing_s * 0.81 + 1.0) * sway * 0.6)
	var near := _polar(Vector2(p.at.x, p.at.z))
	_jib.rotation.y = near.x + 0.003 * sin(_swing_s * 1.7)
	var hook: Vector3 = p.hook
	var off := Vector3(lean.x, 0, lean.y) * (HIGH - hook.y)
	_wires.transform = Transform3D(Basis(Vector3.BACK, lean.x) * Basis(Vector3.RIGHT, -lean.y), hook + off)
	_load.position = p.at + off * (0.0 if p.loose else 1.0)
	_load.basis = Basis(Vector3.BACK, lean.x) * Basis(Vector3.RIGHT, -lean.y)
	if p.on != _told and not p.loose:
		_told = p.on
		_load.mesh = _box(PAINT[sites[p.on].c])
	var left: float = sites[p.on].t - rules.t
	_groan.position = _load.position
	if not p.loose and left < 9.0 and not _groan.playing:      # that's all the warning there is
		_groan.pitch_scale = randf_range(0.36, 0.5)
		_groan.volume_db = 6.0
		_groan.play()
	if p.loose and _voice.stream != KvCrates.sound("off"):
		_voice.stream = KvCrates.sound("off")
		_voice.position = hook
		_voice.pitch_scale = 0.62
		_voice.volume_db = 8.0
		_voice.play()
		snapped.emit(hook)


## It lies on the stack now, a little askew, and stays: a wall more for whoever is up there next.
func _lie(s: Dictionary, now: bool) -> void:
	var d := KvQuarterPlan.data()
	var body := StaticBody3D.new()
	body.name = "fallen box %d" % down
	body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	body.transform = Transform3D(Basis(Vector3.UP, 0.05 * sin(down * 2.4 + 1.0)), Vector3(s.at.x, s.y, s.at.y))
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(d.box[0], d.box[1], d.box[2])
	c.position.y = float(d.box[1]) * 0.5
	body.add_child(c)
	var m := MeshInstance3D.new()
	m.mesh = _box(PAINT[s.c])
	body.add_child(m)
	add_child(body)
	if not now:
		return
	_voice.stream = KvBoatHall.sound("shut")
	_voice.position = body.position
	_voice.pitch_scale = 0.8
	_voice.volume_db = 12.0
	_voice.play()
	landed.emit(body.position, Rect2(s.at - Vector2(d.box[0], d.box[2]) * 0.5, Vector2(d.box[0], d.box[2])), s.y + float(d.box[1]))
