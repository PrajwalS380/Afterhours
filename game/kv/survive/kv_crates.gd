class_name KvCrates
extends Node3D
## Crates (chapter 58, S-07): nailed shut, in houses. Three more come from the sea and lie in the lane (K-35, KvSeaCrates).
## Three sizes, three kinds of things: a better coat, something for the hand, a clean bandage. To get
## the lid off takes time and makes a noise that goes through the whole lane, and some of the others come for it.
## What is in it you see lying in it: you take what you want, the rest stays for whoever comes next.

const FOR_EACH := 0.26                    ## crates for each person, in the first nights
const FOR_EACH_25 := 0.50                ## … and from level 25 on
const OPEN_S := 2.2                       ## s of work on the lid
const HEARD := 38.0                       ## m
const LARGE_TAKES := 1.4                 ## × OPEN_S: a large one is a decision
const LARGE_HEARD := 1.3                 ## × HEARD
const COME := 4                          ## at most so many of them come to look
const HEALS := 45.0
const BANDAGE_S := 2.0
const SOUND := [1.28, 1.0, 0.80]           ## how high each size sounds

signal opened(at: Vector3, by: String)
signal landed(at: Vector3)               ## the sea put one down: that's heard as far as a lid

static var _bank := {}

var all := []                             ## [{id, at, stand, node, lid, open, for, bandage, wrap, kind, size, sea}]
var plan: KvLanePlan
var arms: KvArms
var clothes: KvClothes
var people := 12
var seed_ := 1
var rules: KvSurvive                     ## whose clock the sea follows
var sea := []                            ## what it brings tonight
var more := 1.0                          ## × how many: a room may say so
var _set := false
var _swims := {}                         ## number in `sea` → the drawing on the water
var _flood: KvFlood
var _spot := -2                          ## where in KvSeen's table the eye was last


## Phone and server both have the night above them.
func _ready() -> void:
	var night := get_parent() as KvSurviveNight
	if night == null:
		return
	rules = night.rules
	_flood = night.flood
	landed.connect(night._heard.bind(""))
	_know()


func _know() -> void:
	if sea.is_empty() and rules and plan:
		sea = KvSeaCrates.plan(rules.level, seed_, rules.long, plan)


## Those that stand in a room nobody can look into from here aren't drawn (K-65). To open, to hit and to hear they are there.
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var spot := KvSeen.from(cam.global_position, KvSeen.level)
	if spot == _spot:
		return
	_spot = spot
	for d: Dictionary in all:
		if d.space == KvSeen.ASK:
			d.space = KvSeen.space_of(d.where.origin)
		d.look.visible = KvSeen.is_in(spot, d.space)
		d.lid.visible = d.look.visible
		d.straw.visible = d.look.visible and d.stirred


func _physics_process(_dt: float) -> void:
	if plan == null:
		return
	if not _set:
		_set = true                          # now the walls are there
		_put_in_houses()
	if rules == null:
		return
	for k in sea.size():
		var c: Dictionary = sea[k]
		if c.has("in"):
			continue
		var left: float = c.at_s - rules.t
		if left <= 0.0:
			_lands(k)
		elif left < KvSeaCrates.FLOATS_S:
			_swim(k, left)


func _put_in_houses() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 11 + 5
	var all_ := KvGround.of_plan(plan).places
	var rooms := all_.filter(func(s: Array) -> bool: return s[1] != "corner")
	if plan.wide:                                # half as many again lie out on the land, behind boulders
		var spots := KvLandFinds.the().crates.duplicate()
		for i in ceili(people * more * for_each(rules.level if rules else 1) * 0.5):
			if not spots.is_empty():
				put(spots.pop_at(rng.randi() % spots.size()) * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), Vector3(0, 0.004, 0.3)), rng)
	var first := []                              # one in a house of each street out there: worth the way
	if plan.wide:
		for t: Dictionary in KvTowns.all():
			var house: String = t.id + KvTowns.side(t.kind, -1.0 if rng.randf() < 0.5 else 99.0)
			first.append_array(rooms.filter(func(s: Array) -> bool: return s[0] == house))
		rooms = rooms.filter(func(s: Array) -> bool: return not first.has(s))
	if plan.wide:                                # and two upstairs in each street: worth the stairs
		for t: Dictionary in KvTowns.all():
			var up := KvTownFloors.spots("crates").filter(func(w: Transform3D) -> bool: return t.rect.has_point(Vector2(w.origin.x, w.origin.z)))
			var left := 2
			while left > 0 and not up.is_empty():
				var at_: Transform3D = up.pop_at(rng.randi() % up.size()) * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.08, 0.08)), Vector3(0, 0.004, 0))
				if not bars(get_world_3d().direct_space_state, at_, KvCrateShapes.SIZES[kind_of(all.size())]):
					put(at_, rng)
					left -= 1
	var most := all.size()
	while all.size() - most < ceili(people * more * for_each(rules.level if rules else 1)) and not rooms.is_empty():
		var s: Array = rooms.pop_at(rng.randi() % rooms.size()) if first.is_empty() else first.pop_back()
		var turn_ := rng.randf() * TAU
		var s_ := KvCrateShapes.SIZES[kind_of(all.size())]
		var turn := rng.randf_range(-0.12, 0.12) * 0.78 / maxf(s_.x, 0.78)
		for k in 8:                              # the next wall, when it would bar the way at this one
			var where := arms.wall_near(KvShelters.world(s[5], plan), turn_ + TAU * k / 8.0, 1.25)
			if where == Transform3D.IDENTITY:
				break
			where *= Transform3D(Basis(Vector3.UP, turn), Vector3(0, 0.004, s_.z / 2 + 0.05 + s_.z * 0.06 + s_.x / 2 * absf(turn)))      # its lid has room to fall back
			if not bars(get_world_3d().direct_space_state, where, s_):
				put(where, rng)
				break


const CELL := 0.3


## Would something of this size cut the room in two, or stand in a doorway? One stood right behind a door of the first lane, and nine people
## of one night were stuck before it. Looked at: where a body has room around it, and whether that still hangs together.
static func bars(space: PhysicsDirectSpaceState3D, where: Transform3D, size: Vector3, not_these: Array[RID] = []) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var body := BoxShape3D.new()
	body.size = Vector3(0.52, 1.1, 0.52)
	q.shape = body
	q.collision_mask = 1
	q.exclude = not_these
	var back := where.affine_inverse()
	var half := Vector2(size.x, size.z) * 0.5 + Vector2.ONE * 0.27
	var n := ceili((maxf(size.x, size.z) * 0.5 + 1.25) / CELL)
	var open := {}                           # cell → is it still free with the crate?
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var p := where.origin + Vector3(i * CELL, 0.86, j * CELL)
			q.transform.origin = p
			if space.intersect_shape(q, 1).is_empty():
				var l := back * p
				open[Vector2i(i, j)] = absf(l.x) > half.x or absf(l.z) > half.y
	var met := {}
	for c: Vector2i in open:
		if met.has(c):
			continue
		var all_ := _together(c, open, met, false)
		var parts := 0
		var seen := {}
		for k: Vector2i in all_:
			if open[k] and not seen.has(k) and _together(k, open, seen, true).size() > 2:
				parts += 1
		if parts > 1:
			return true
	return false


static func _together(from: Vector2i, open: Dictionary, met: Dictionary, without: bool) -> Array:
	var out := [from]
	met[from] = true
	var i := 0
	while i < out.size():
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var k: Vector2i = out[i] + way
			if open.has(k) and not met.has(k) and (open[k] or not without):
				met[k] = true
				out.append(k)
		i += 1
	return out


## More of them, and more often a gun, the higher the level (D-1864): the first five nights are fists and sticks, level 25 is a fight.
static func for_each(level: int) -> float:
	return lerpf(FOR_EACH, FOR_EACH_25, clampf((level - 5) / 20.0, 0.0, 1.0))


## How many of the crates that would hold a knife, a bat or nothing hold a gun instead.
static func armed(level: int) -> float:
	return 0.0 if level < 3 else 0.45 + 0.25 * clampf((level - 3) / 12.0, 0.0, 1.0)


## How big crate number `i` in the houses is. What lies in it fits: a coat or a shotgun never lies in a small one.
func kind_of(i: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7 + i * 101
	if rng.randf() < 0.45:
		return KvCrateShapes.MIDDLE
	return KvCrateShapes.SMALL if i % 3 == 1 and i % 4 != 3 else KvCrateShapes.LARGE


## The water sets it down. From now on it's a crate like any other.
func _lands(k: int) -> void:
	var c: Dictionary = sea[k]
	if _swims.has(k):
		_swims[k].queue_free()
		_swims.erase(k)
	var d := put(c.where, null)
	if rules.follows:                        # what is in it nobody knows before it's open
		d.coat = ""
		d.arm = ""
	if c.at_s <= 0.0:
		return
	d.voice.stream = sound("land")
	d.voice.pitch_scale = SOUND[d.kind]
	d.voice.max_distance = 90.0
	d.voice.volume_db = 5.0
	d.voice.play()
	landed.emit(d.at)


## On the water it's only a picture: nothing that moves stops anybody.
func _swim(k: int, left: float) -> void:
	var c: Dictionary = sea[k]
	if not _swims.has(k):
		var n := MeshInstance3D.new()
		n.mesh = KvCrateShapes.body(c.size, true)
		KvThings.wet(n, 1.0)
		var lid := MeshInstance3D.new()
		lid.mesh = KvCrateShapes.lid(c.size, true)
		lid.position = Vector3(0, KvCrateShapes.SIZES[c.size].y, -KvCrateShapes.SIZES[c.size].z / 2)
		KvThings.wet(lid, 1.0)
		n.add_child(lid)
		add_child(n)
		_swims[k] = n
	var level := _flood.level if _flood and _flood.is_inside_tree() else KvSeaCrates.sea(rules.t, rules.level, rules.long)
	var wave := _flood.wave(_swims[k].position.x, _swims[k].position.z, 0.6) if _flood and _flood.is_inside_tree() else 0.0
	_swims[k].transform = KvSeaCrates.afloat(c, left, level, wave, plan)


func put(where: Transform3D, rng: RandomNumberGenerator) -> Dictionary:
	_know()
	var i := all.size()
	var from := {}                           # one that the sea brought lies exactly where it was going to
	for c: Dictionary in sea:
		if not c.has("in") and where.origin.distance_to(c.where.origin) < 0.02:
			c["in"] = true
			from = c
	var kind: int = from.size if from else kind_of(i)
	var size := KvCrateShapes.SIZES[kind]
	var n := StaticBody3D.new()
	n.transform = where
	n.collision_layer = 1
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	c.position.y = size.y / 2
	n.add_child(c)
	var m := MeshInstance3D.new()
	m.mesh = KvCrateShapes.body(kind, not from.is_empty())
	n.add_child(m)
	var lid := MeshInstance3D.new()
	lid.mesh = KvCrateShapes.lid(kind, not from.is_empty())
	lid.position = Vector3(0, size.y, -size.z / 2)      # it turns at the back
	n.add_child(lid)
	var straw := MeshInstance3D.new()
	straw.mesh = KvCrateShapes.straw(kind, not from.is_empty())
	straw.visible = false                    # until the lid moves
	n.add_child(straw)
	KvShelters.only_near(n, 55.0)
	if from:
		KvThings.wet(m, 1.0)
		KvThings.wet(lid, 1.0)
		KvThings.outside(lid, 1.0 if float(from.at_s) <= 0.0 else 0.3)      # white with frost, less when the sea has only now left it
	var voice := AudioStreamPlayer3D.new()
	voice.bus = KvSound.REST
	voice.unit_size = 9.0
	voice.max_distance = 60.0
	voice.position.y = 0.4
	n.add_child(voice)
	add_child(n)
	var d := {"id": "crate/%d" % i, "at": where * Vector3(0, size.y, 0), "where": where, "stand": where * Vector3(0, 0, size.z / 2 + 0.42), "node": n, "look": m, "straw": straw, "stirred": false, "space": KvSeen.ASK, "lid": lid, "voice": voice, "open": false, "for": "", "bandage": false, "wrap": null,
		"kind": kind, "size": size, "sea": not from.is_empty()}
	if from:
		d.coat = from.coat
		d.arm = from.arm
	else:
		d.coat = ["wool", "oilskin"][rng.randi() % 2] if i % 3 != 1 else ""
		d.arm = "knife" if i % 2 == 0 else ["bat", "revolver", "", "shotgun"][i % 4]
		var luck := RandomNumberGenerator.new()      # its own, so that the coats stay as they were
		luck.seed = seed_ * 13 + i * 57
		var level := rules.level if rules else 1
		if KvGuns.is_gun(d.arm) or luck.randf() < armed(level):
			d.arm = KvArms.gun_for(level, kind, luck)
			d.x = KvArms.extras(d.arm, level, luck)
	var pockets := RandomNumberGenerator.new()      # its own again
	pockets.seed = seed_ * 17 + i * 91
	d.holds = [] if rules and rules.follows else KvSupplies.in_crate(rules.level if rules else 1, pockets)
	arms.busy.append(where.origin)
	all.append(d)
	return d


## s of work on this lid.
static func takes(d: Dictionary) -> float:
	return OPEN_S * (LARGE_TAKES if d.kind == KvCrateShapes.LARGE else 1.0)


## How far the lid is heard that came off here.
func heard(at: Vector3) -> float:
	for d: Dictionary in all:
		if d.kind == KvCrateShapes.LARGE and d.at.is_equal_approx(at):
			return HEARD * LARGE_HEARD
	return HEARD


## The crate this thing still lies in, or {}.
func holding(at: Vector3) -> Dictionary:
	for d: Dictionary in all:
		if d.open:
			var p: Vector3 = d.node.global_transform.affine_inverse() * at
			if absf(p.x) < d.size.x / 2 and absf(p.z) < d.size.z / 2 and p.y > 0.0 and p.y < d.size.y + 0.75:
				return d
	return {}


## Somebody works at the lid: nails that give way, one after another. From here on it can be heard.
func pry(d: Dictionary, k: float) -> void:
	if d.open:
		return
	d.stirred = true
	d.straw.visible = d.look.visible
	d.lid.rotation = Vector3(-0.10 * k * k - 0.012 * absf(sin(k * 31.0)), 0, 0.015 * sin(k * 23.0))
	if not d.voice.playing:
		d.voice.stream = sound("creak")
		d.voice.pitch_scale = randf_range(0.85, 1.15) * SOUND[d.kind]
		d.voice.volume_db = -4.0
		d.voice.play()


func open(d: Dictionary, by: String) -> void:
	if d.open:
		return
	d.open = true
	d.stirred = true
	d.straw.visible = d.look.visible
	d.voice.stream = sound("off")
	d.voice.pitch_scale = SOUND[d.kind]
	d.voice.volume_db = 4.0
	d.voice.play()
	var t := create_tween()
	t.tween_property(d.lid, "rotation", Vector3(-1.82, 0, 0), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(d.lid, "rotation:x", -1.72, 0.10)
	var w: Transform3D = d.node.global_transform
	var s: Vector3 = d.size
	var wide: float = s.x / 0.78             # the same places in each size
	if d.coat != "":                         # folded, in its own colour
		clothes.put(d.coat, w * Vector3(-0.13 * wide, s.y - 0.115, -0.065), w.basis.get_euler().y + 0.06, true)
	if d.arm != "":
		var x: float = {"bat": -0.28, "knife": -0.04 - (0.10 if d.kind == KvCrateShapes.SMALL else 0.0)}.get(d.arm, 0.0) * (1.0 if d.kind == KvCrateShapes.SMALL else wide)
		var turn := Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP)
		var z := s.z / 2 - 0.085
		if KvGuns.is_gun(d.arm):             # on its side, its middle in the middle, and what hangs under it to the front
			turn = Basis(Vector3.UP, Vector3.RIGHT, Vector3.FORWARD)
			x = -(KvArms.LONG[d.arm] - KvArms.BACK[d.arm]) / 2.0
			z = 0.0 if KvGuns.KINDS[d.arm].has("magazine") else 0.06
		arms.put(d.arm, w * Transform3D(turn, Vector3(x, s.y - 0.082, z)), int(d.get("x", 0)))
	d.wrap = KvThings.make("bandage")
	d.wrap.transform = Transform3D(Basis(Vector3.UP, 0.7), Vector3(0.20 * wide, s.y - 0.105, -0.06))
	d.node.add_child(d.wrap)
	d.bandage = true
	KvSupplies.lay(d, d.get("holds", []), func(i: int) -> Vector3: return Vector3((0.05 + 0.13 * i) * wide, s.y - 0.12, 0.075))
	opened.emit(d.at, by)


func bandage(d: Dictionary) -> bool:
	if not d.bandage:
		return false
	d.bandage = false
	d.wrap.queue_free()
	d.wrap = null
	return true


func options(life: float, room := func(_k: String) -> bool: return false) -> Array:
	var out := []
	for d: Dictionary in all:
		if not d.open:
			out.append({"id": d.id, "at": d.at, "verb": "crate", "reach": 1.9, "hold": takes(d), "first": 1, "piece": d})
		elif d.bandage and life < 85.0:
			out.append({"id": "wrap/" + str(d.id), "at": d.node.global_transform * Vector3(0.20 * d.size.x / 0.78, d.size.y, -0.06), "verb": "bandage", "reach": 1.9, "hold": BANDAGE_S, "first": 1, "piece": d})
		elif d.bandage and room.call("wrap"):
			out.append({"id": "pick/%s/wrap" % d.id, "at": d.node.global_transform * Vector3(0.20 * d.size.x / 0.78, d.size.y, -0.06), "verb": "bandage", "reach": 1.9, "hold": 0.22, "first": 1, "piece": d, "kind": "wrap"})
		if d.open:
			out.append_array(KvSupplies.options(d, room))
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

static func sound(what: String) -> AudioStreamWAV:
	if not _bank.has(what):
		_bank[what] = KvWarm.got("crate/" + what, _make.bind(what))
	return _bank[what]


## Worked out note by note, 20 to 120 ms. Touches nothing that others use: KvWarm does it in the background.
static func _make(what: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var v := [0.0, 0.0, 0.0]
	if what == "creak":                  # a nail that comes out of old wood: it sticks and slips, faster and faster
		return KvShelters._wav(int(KvShelters.RATE * 0.75), func(i: int) -> float:
			var s := i / float(KvShelters.RATE)
			v[0] += (55.0 + 150.0 * s + 40.0 * sin(s * 17.0)) / KvShelters.RATE
			var hit := 1.0 if v[0] >= 1.0 else 0.0
			v[0] = fmod(v[0], 1.0)
			v[1] += 0.36 * v[2]
			v[2] += 0.36 * (hit * rng.randf_range(1.6, 3.0) - v[1] - 0.12 * v[2])
			return 0.55 * v[1] * smoothstep(0.0, 0.06, s) * smoothstep(0.75, 0.6, s))
	elif what == "land":                 # heavy wet wood on stone, twice, and then it scrapes
		return KvShelters._wav(int(KvShelters.RATE * 1.5), func(i: int) -> float:
			var s := i / float(KvShelters.RATE)
			v[0] += 0.18 * (rng.randf_range(-1, 1) - v[0])
			var out := 0.0
			for at: Array in [[0.0, 1.0], [0.27, 0.6], [0.95, 0.28]]:
				var u: float = s - at[0]
				if u > 0.0:
					out += at[1] * (0.9 * sin(TAU * 92.0 * u) * exp(-13.0 * u) + 0.5 * sin(TAU * 211.0 * u + 0.6) * exp(-19.0 * u) + 0.8 * v[0] * exp(-24.0 * u))
			var drag := smoothstep(0.34, 0.45, s) * smoothstep(0.95, 0.72, s)
			out += drag * v[0] * (0.7 + 0.6 * sin(TAU * (31.0 * s - 9.0 * s * s))) * 0.9
			return clampf(0.85 * out, -1, 1) * smoothstep(1.5, 1.3, s))
	else:                                # the last nails at once, then the lid against the wall
		return KvShelters._wav(int(KvShelters.RATE * 0.9), func(i: int) -> float:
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
