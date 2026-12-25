class_name KvCrates
extends Node3D
## Crates (chapter 58, S-07): nailed shut, in houses, never on the road. A better coat, a knife, a clean bandage. To get
## the lid off takes time and makes a noise that goes through the whole lane, and some of the others come for it.
## What is in it you see lying in it: you take what you want, the rest stays for whoever comes next.

const FOR_EACH := 0.26                    ## crates for each person
const OPEN_S := 2.2                       ## s of work on the lid
const HEARD := 38.0                       ## m
const COME := 4                          ## at most so many of them come to look
const HEALS := 45.0
const BANDAGE_S := 2.0
const SIZE := Vector3(0.78, 0.44, 0.48)
const WOOD := Color(0.23, 0.155, 0.085, 0.85)

signal opened(at: Vector3, by: String)

static var _body: ArrayMesh
static var _lid: ArrayMesh
static var _bank := {}

var all := []                             ## [{id, at, stand, node, lid, open, for, bandage, wrap}]
var plan: KvLanePlan
var arms: KvArms
var clothes: KvClothes
var people := 12
var seed_ := 1
var _set := false


func _physics_process(_dt: float) -> void:
	if _set or plan == null:
		return
	_set = true                              # now the walls are there
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 11 + 5
	var all_ := KvGround.of_plan(plan).places
	var rooms := all_.filter(func(s: Array) -> bool: return s[1] != "corner")
	while all.size() < ceili(people * FOR_EACH) and not rooms.is_empty():
		var s: Array = rooms.pop_at(rng.randi() % rooms.size())
		var where := arms.wall_near(KvShelters.world(s[5], plan), rng.randf() * TAU, 1.25)
		if where != Transform3D.IDENTITY:
			put(where * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), Vector3(0, 0.004, SIZE.z / 2 + 0.07)), rng)


func put(where: Transform3D, rng: RandomNumberGenerator) -> Dictionary:
	if _body == null:
		_make()
	var n := StaticBody3D.new()
	n.transform = where
	n.collision_layer = 1
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = SIZE
	c.position.y = SIZE.y / 2
	n.add_child(c)
	var m := MeshInstance3D.new()
	m.mesh = _body
	n.add_child(m)
	var lid := MeshInstance3D.new()
	lid.mesh = _lid
	lid.position = Vector3(0, SIZE.y, -SIZE.z / 2)      # it turns at the back
	n.add_child(lid)
	var voice := AudioStreamPlayer3D.new()
	voice.bus = KvSound.WORLD
	voice.unit_size = 9.0
	voice.max_distance = 60.0
	voice.position.y = 0.4
	n.add_child(voice)
	add_child(n)
	var i := all.size()
	var d := {"id": "crate/%d" % i, "at": where * Vector3(0, SIZE.y, 0), "where": where, "stand": where * Vector3(0, 0, SIZE.z / 2 + 0.42), "node": n, "lid": lid, "voice": voice, "open": false, "for": "", "bandage": false, "wrap": null,
		"coat": ["wool", "oilskin"][rng.randi() % 2] if i % 3 != 1 else "", "arm": "knife" if i % 2 == 0 else ["bat", "revolver", "", "shotgun"][i % 4]}
	arms.busy.append(where.origin)
	all.append(d)
	return d


## Somebody works at the lid: nails that give way, one after another. From here on it can be heard.
func pry(d: Dictionary, k: float) -> void:
	if d.open:
		return
	d.lid.rotation = Vector3(-0.10 * k * k - 0.012 * absf(sin(k * 31.0)), 0, 0.015 * sin(k * 23.0))
	if not d.voice.playing:
		d.voice.stream = sound("creak")
		d.voice.pitch_scale = randf_range(0.85, 1.15)
		d.voice.volume_db = -4.0
		d.voice.play()


func open(d: Dictionary, by: String) -> void:
	if d.open:
		return
	d.open = true
	d.voice.stream = sound("off")
	d.voice.pitch_scale = 1.0
	d.voice.volume_db = 4.0
	d.voice.play()
	var t := create_tween()
	t.tween_property(d.lid, "rotation", Vector3(-1.82, 0, 0), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(d.lid, "rotation:x", -1.72, 0.10)
	var w: Transform3D = d.node.global_transform
	if d.coat != "":                         # folded, in its own colour
		clothes.put(d.coat, w * Vector3(-0.13, SIZE.y - 0.115, -0.065), w.basis.get_euler().y + 0.06, true)
	if d.arm != "":
		arms.put(d.arm, w * Transform3D(Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD) if KvGuns.is_gun(d.arm) else Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), Vector3({"bat": -0.28, "knife": -0.04, "shotgun": -0.10}.get(d.arm, 0.0), SIZE.y - 0.082, 0.155 if not KvGuns.is_gun(d.arm) else 0.06)))
	d.wrap = KvThings.make("bandage")
	d.wrap.transform = Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.20, SIZE.y - 0.105, -0.06))
	d.node.add_child(d.wrap)
	d.bandage = true
	opened.emit(d.at, by)


func bandage(d: Dictionary) -> bool:
	if not d.bandage:
		return false
	d.bandage = false
	d.wrap.queue_free()
	d.wrap = null
	return true


func options(life: float) -> Array:
	var out := []
	for d: Dictionary in all:
		if not d.open:
			out.append({"id": d.id, "at": d.at, "verb": "crate", "reach": 1.9, "hold": OPEN_S, "first": 1, "piece": d})
		elif d.bandage and life < 85.0:
			out.append({"id": "wrap/" + str(d.id), "at": d.node.global_transform * Vector3(0.20, SIZE.y, -0.06), "verb": "bandage", "reach": 1.9, "hold": BANDAGE_S, "first": 1, "piece": d})
	return out


## The nearest one that's still shut and that nobody is on the way to.
func nearest(to: Vector3, far: float) -> Dictionary:
	var best := {}
	for d: Dictionary in all:
		if not d.open and d.for == "" and d.at.distance_to(to) < far:
			far = d.at.distance_to(to)
			best = d
	return best


# ---------------------------------------------------------------- how it's made

static func _make() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	var s := SIZE
	var up := s.y / 4.0
	for side: float in [-1.0, 1.0]:
		for k in 4:                          # four boards on each side, none quite like the next
			var c := WOOD * rng.randf_range(0.82, 1.18)
			c.a = 0.85
			var y := up * (k + 0.5)
			b.box(KvBuild.at(Vector3(0, y, side * (s.z / 2 - 0.009))) * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.006, 0.006)), Vector3.ZERO), Vector3(s.x - 0.004, up - 0.007, 0.018), c)
			b.box(KvBuild.at(Vector3(side * (s.x / 2 - 0.009), y, 0)), Vector3(0.018, up - 0.007, s.z - 0.038), c.darkened(0.1))
		for e: float in [-1.0, 1.0]:         # corner posts, with nails
			b.box(KvBuild.at(Vector3(e * (s.x / 2 - 0.045), s.y / 2 - 0.002, side * (s.z / 2 + 0.008))), Vector3(0.075, s.y - 0.006, 0.017), WOOD.lightened(0.05))
			b.uv2 = Vector2(KvBuild.METAL, 0)
			for k in 4:
				b.box(KvBuild.at(Vector3(e * (s.x / 2 - 0.045) + 0.016 * (k % 2 * 2 - 1), up * (k + 0.5), side * (s.z / 2 + 0.017))), Vector3(0.007, 0.007, 0.003), Color(0.10, 0.075, 0.06, 0.5))
			b.uv2 = Vector2(KvBuild.WOOD, 0)
	b.box(KvBuild.at(Vector3(0, 0.012, 0)), Vector3(s.x - 0.04, 0.018, s.z - 0.04), WOOD.darkened(0.45))
	for i in 46:                             # straw, as high as the things lie
		var a := rng.randf() * TAU
		b.box(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25)), Vector3(rng.randf_range(-0.26, 0.26), s.y - 0.10 + rng.randf_range(-0.02, 0.012), rng.randf_range(-0.13, 0.13))), Vector3(0.006, 0.004, rng.randf_range(0.10, 0.22)), Color(0.42, 0.32, 0.13, 0.95) * rng.randf_range(0.7, 1.1))
	b.box(KvBuild.at(Vector3(0, s.y - 0.125, 0)), Vector3(s.x - 0.04, 0.01, s.z - 0.04), Color(0.24, 0.175, 0.07, 1.0))
	_body = b.mesh(KvThings.material())
	b = KvBuild.new()
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for k in 4:
		var c := WOOD * rng.randf_range(0.85, 1.2)
		c.a = 0.85
		b.box(KvBuild.at(Vector3(0, 0.010, s.z / 4 * (k + 0.5))), Vector3(s.x + 0.012, 0.018, s.z / 4 - 0.006), c)
	for e: float in [-1.0, 1.0]:
		b.box(KvBuild.at(Vector3(e * 0.27, 0.027, s.z / 2)), Vector3(0.07, 0.017, s.z - 0.03), WOOD.lightened(0.06))
	_lid = b.mesh(KvThings.material())


static func sound(what: String) -> AudioStreamWAV:
	if not _bank.has(what):
		var rng := RandomNumberGenerator.new()
		rng.seed = 31
		var v := [0.0, 0.0, 0.0]
		if what == "creak":                  # a nail that comes out of old wood: it sticks and slips, faster and faster
			_bank[what] = KvShelters._wav(int(KvShelters.RATE * 0.75), func(i: int) -> float:
				var s := i / float(KvShelters.RATE)
				v[0] += (55.0 + 150.0 * s + 40.0 * sin(s * 17.0)) / KvShelters.RATE
				var hit := 1.0 if v[0] >= 1.0 else 0.0
				v[0] = fmod(v[0], 1.0)
				v[1] += 0.36 * v[2]
				v[2] += 0.36 * (hit * rng.randf_range(1.6, 3.0) - v[1] - 0.12 * v[2])
				return 0.55 * v[1] * smoothstep(0.0, 0.06, s) * smoothstep(0.75, 0.6, s))
		else:                                # the last nails at once, then the lid against the wall
			_bank[what] = KvShelters._wav(int(KvShelters.RATE * 0.9), func(i: int) -> float:
				var s := i / float(KvShelters.RATE)
				if rng.randf() < (0.010 if s < 0.09 else 0.0):
					v[0] = rng.randf_range(0.5, 1.0)
				v[0] *= 0.985
				var out: float = v[0] * rng.randf_range(-1, 1)
				for at: Array in [[0.0, 0.7], [0.40, 1.0], [0.52, 0.35]]:
					var u: float = s - at[0]
					if u > 0.0:
						out += at[1] * (0.75 * sin(TAU * 148.0 * u) * exp(-17.0 * u) + 0.4 * sin(TAU * 317.0 * u) * exp(-26.0 * u) + 0.6 * rng.randf_range(-1, 1) * exp(-90.0 * u))
				return clampf(0.8 * out, -1, 1))
	return _bank[what]
