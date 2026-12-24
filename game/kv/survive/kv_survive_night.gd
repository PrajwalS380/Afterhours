class_name KvSurviveNight
extends Node3D
## One level of Kaalvansh, from the first breath to the last door (chapter 58). KvSurvive has the rules, this puts them
## into the lane: weather, clothes, cold, other people, fists, the hall. No texts and no pictures: what matters is seen,
## heard and felt.

const WAKE := Vector3(66.8, 0, 5.4)       ## the burnt house: you fell from the roof beside it
static var GATES: Array = KvLanePeople.GATES + [[78, 96, -1, 87.0], [0, 9, -1, 6.6]]
const LYING_S := 3.4
const START_M := [Vector2(4, 0.8), Vector2(14, -0.8), Vector2(22, 0.7), Vector2(27, -0.8), Vector2(34.6, 0.8), Vector2(41, -0.7), Vector2(46, 3.0), Vector2(50, 0.8), Vector2(74, -0.8), Vector2(81, 0.8), Vector2(92, -0.8), Vector2(99, 0.7)]
## phase → rain 0…1, wind m/s, °C, sight m, how harsh, flood m
const SKY := {
	"search": [0.50, 2.0, 12.0, 95.0, 3.2, 0.0], "first": [0.72, 6.0, 8.0, 70.0, 5.5, 2.8], "second": [0.88, 9.0, 6.0, 50.0, 6.5, 3.0],
	"still": [0.88, 0.0, 6.0, 60.0, 0.0, 3.0], "storm": [1.0, 15.0, 3.0, 28.0, 9.0, 3.2], "closed": [1.0, 15.0, 3.0, 28.0, 0.0, 3.2]}
const SAVE := "user://kv_survive.cfg"

static var level := 0                    ## 0 = where you stopped
static var tries := 0
static var opening_wanted := false       ## the run over the roofs before it: once, when you come from the first screen

signal over(up: bool)

var lane := KvLane.new()
var far := KvFar.new()
var rain := KvRain.new()
var wet := KvWet.new()
var fog := KvFog.new()
var flood := KvFlood.new()
var walker := KvWalker.new()
var sound := KvSound.new()
var steps := KvStepSound.new()
var patter := KvRainSound.new()
var folk := KvFolk.new()                 ## nobody lives here tonight; the step sounds want one
var layer := CanvasLayer.new()
var feel := KvFeel.new()
var rules := KvSurvive.new()
var shelters := KvShelters.new()
var clothes := KvClothes.new()
var hall := KvLastHall.new()
var fists := KvFists.new()
var arms := KvArms.new()
var crates := KvCrates.new()
var guns := KvGuns.new()
var opening: KvOpening
var others := {}                         ## id → KvSurvivor
var air := {"temperature": 12.0, "wind": 2.0, "rain": 0.5}
var wear := ""
var speed := 1.0                         ## for tests
var seed_ := 1
var _air: Environment
var _now := [0.5, 2.0, 12.0, 95.0, 1.6, 0.0]
var _wet := 1.0
var _awake := -1.0                       ## s since waking. < LYING_S: still on the ground
var _bolt_in := 20.0
var _thunder := AudioStreamPlayer.new()
var _thunder_in := INF
var _wind := AudioStreamPlayer.new()
var _down_s := 0.0
var _end := 0.0
var _up := false
var _lift := ""
var _foe := ""                          ## whom your eyes stay on
var _foe_s := 0.0
var _turns := {}                         ## whom → [who goes for them, since when]
var _look_in := Vector2.ZERO             ## yaw and pitch to see into a crate
var _look_at := Vector3.ZERO
var _look_in_s := 0.0
var _dice := RandomNumberGenerator.new()
var _point := ""                         ## who looks into your gun
var _point_s := 0.0
var _settle := 0.0                       ## rad of a kick that still comes back down
var _working := false                    ## your hands are at a lid or a bandage
var _hand_s := 0.0                       ## s the hands are busy with a coat


func _ready() -> void:
	name = "Survive"
	if level == 0:
		var c := ConfigFile.new()
		level = int(c.get_value("night", "level", 1)) if c.load(SAVE) == OK else 1
	seed_ = randi() if seed_ == 1 else seed_
	rules.begin(level, seed_, KvShelters.houses())
	_world()
	rules.add("me")
	var n := int(KvSurvive.of_level(level).people) - 1
	if level == 1:
		n -= mini(2 * maxi(tries - 2, 0), 6)      # help for those who need it, never said
	for i in n:
		_somebody(i)
	rules.wave.connect(_wave)
	rules.went_down.connect(_went_down)
	rules.went_out.connect(_went_out)
	rules.came_in.connect(func(who: String, _n: int) -> void:
		if who == "me":
			Haptics.buzz(120, 0.9))
	shelters.broke.connect(func(id: String) -> void:
		if KvShelters.at(walker.body.global_position) == id:
			rules.hurt("me", 8.0)
			feel.hit(Vector2(0, -1)))
	if opening_wanted and level == 1:
		opening_wanted = false
		opening = KvOpening.new()
		opening.night = self
		opening.layer = layer
		opening.back = WAKE
		opening.tile = func(_at: Vector3) -> void: feel.sound("thud", 2.0)
		add_child(opening)
		opening.over.connect(_lie_down)
		_others_go(false)                    # nobody takes a coat while you're still on the roof
		opening.begin()
	else:
		_lie_down()


func _world() -> void:
	add_child(_sky())
	lane.dressed = true
	add_child(lane)
	add_child(far)
	rain.level = [KvRain.Level.LOW, KvRain.Level.MIDDLE, KvRain.Level.HIGH][clampi(Graphics.tier, 0, 2)]
	rain.setup(lane.plan)
	add_child(rain)
	wet.setup(lane.plan, rain.lamps)
	wet.film = 0.85
	wet.running = 0.7
	wet.filled = 0.45
	add_child(wet)
	wet.over(lane)
	fog.setup(rain.lamps, _air, far)
	add_child(fog)
	lane.dress.rain(0.75)
	flood.setup(lane.plan, wet, far, lane)
	add_child(flood)
	add_child(folk)
	walker.position = WAKE
	add_child(walker)
	walker.ways = KvWays.of(lane.plan)
	walker.look.put_on(Color(0, 0, 0, 0))     # you have nothing
	walker.air = air
	walker.needs.coat = KvClothes.KEEPS[""]
	walker.needs.wet = 90.0
	walker.needs.warmth = 78.0
	walker.sheltered = func(p: Dictionary) -> Dictionary:
		if rules.people.me.state == "in":
			return {"roof": 1.0, "walls": 1.0, "fire": 1.0}
		return shelters.around(walker.body.global_position, p)
	walker.options = _options
	walker.screen.hand.done.connect(_done)
	walker.screen.flicked.connect(_flick)
	walker.screen.fire_pressed.connect(_pull)
	walker.screen.aim_pressed.connect(func() -> void:
		if fists.gun:
			fists.gun.aiming = not fists.gun.aiming)
	walker.screen.load_pressed.connect(func() -> void:
		if fists.gun:
			fists.gun.reload())
	walker.posing = _gun_in_hand
	walker.screen.flick_over.connect(func() -> void: fists.guard = false)
	add_child(sound)
	steps.wet = wet
	steps.walker = walker
	steps.folk = folk
	steps.lane = lane
	steps.sound = sound
	add_child(steps)
	patter.lane = lane
	patter.sound = sound
	patter.walker = walker
	add_child(patter)
	shelters.setup(lane.plan, rules, lane)
	add_child(shelters)
	clothes.plan = lane.plan
	clothes.seed_ = seed_
	clothes.people = int(KvSurvive.of_level(level).people)
	arms.people = clothes.people
	arms.seed_ = seed_
	arms.plan = lane.plan
	crates.plan = lane.plan
	crates.people = clothes.people
	crates.seed_ = seed_
	crates.arms = arms
	crates.clothes = clothes
	crates.opened.connect(_heard)
	add_child(guns)
	KvGuns.warm()
	add_child(crates)                        # before the sticks: those keep away from them
	add_child(arms)
	add_child(clothes)
	hall.plan = lane.plan
	hall.rules = rules
	add_child(hall)
	var hole := OmniLight3D.new()            # the roof is gone where you fell in: a little night comes through
	hole.position = Vector3(WAKE.x, lane.plan.level(WAKE.x, WAKE.z) + 4.4, WAKE.z - 0.6)
	hole.light_color = Color(0.56, 0.70, 1.0)
	hole.light_energy = 1.1
	hole.omni_range = 7.5
	hole.shadow_enabled = false
	add_child(hole)
	layer.layer = 2
	add_child(layer)
	layer.add_child(feel)
	fists.owner = "me"
	fists.look = walker.look
	fists.others = _targets
	fists.landed.connect(_hit.bind("me"))
	fists.broke.connect(_broke.bind("me"))
	fists.swung.connect(func(_h: bool) -> void: feel.sound("whoosh", -8.0))
	_thunder.bus = KvSound.WORLD
	_thunder.stream = KvEdge.make_thunder()
	add_child(_thunder)
	_wind.bus = KvSound.WORLD
	_wind.stream = make_wind()
	_wind.volume_db = -60.0
	add_child(_wind)
	_wind.play()
	EventBus.back_requested.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/kv/lab/lab.tscn"))


func _exit_tree() -> void:
	KvBody.still = false


func _somebody(i: int) -> void:
	var s := KvSurvivor.new()
	s.id = "p%d" % i
	s.who = KvSurvivor.BODIES[i % KvSurvivor.BODIES.size()]
	s.night = self
	s.ways = walker.ways
	add_child(s)
	others[s.id] = s
	rules.add(s.id, "", true)
	var m: Vector2 = START_M[(i * 5 + absi(seed_)) % START_M.size()] + Vector2(1.3, 0.0) * float(i / START_M.size())
	s.begin(i, seed_, KvShelters.world(m, lane.plan) + Vector3(0, 0.05, 0))
	s.fists = KvFists.new()
	s.fists.owner = s.id
	s.fists.look = s.look
	s.fists.others = _targets
	s.fists.landed.connect(_hit.bind(s.id))
	s.fists.broke.connect(_broke.bind(s.id))
	steps.listen(s.id, s.look, s.limbs)


# ---------------------------------------------------------------- asked by the others

func still() -> bool:
	return rules.phase == "still" or opening != null and opening.still()


## [[id, position, wears]] of all who stand.
func everybody() -> Array:
	var out := [["me", walker.body.global_position, wear]] if rules.people.me.state == "up" else []
	for id: String in others:
		if rules.people[id].state == "up":
			out.append([id, others[id].at(), others[id].wear])
	return out


func _targets() -> Array:
	return everybody()


func where(id: String) -> Vector3:
	return walker.body.global_position if id == "me" else others[id].at()


func inside(shelter: String, but: String) -> int:
	return others.values().filter(func(o: KvSurvivor) -> bool: return o.id != but and o.want == "shelter" and o.goal == shelter).size() + (1 if KvShelters.at(walker.body.global_position) == shelter else 0)


## A free spot in there, for somebody.
func place_in(shelter: String, who: String) -> Vector2:
	var at: Vector2 = KvShelters.of(shelter)[5]
	var i := inside(shelter, who)
	return at + Vector2(0.55 * (i % 3 - 1), 0.5 * (i / 3) * signf(at.y))


func gave_up(who: String) -> bool:
	return others.has(who) and others[who].hands > 0.0


func take_coat(from: String, _by: String) -> String:
	var got := ""
	if from == "me":
		got = wear
		_wear("")
	else:
		var o: KvSurvivor = others[from]
		got = o.wear
		o.wear = ""
		o.look.put_on(Color(0, 0, 0, 0))
		o.hands = 0.0
		o.want = ""
	return got


# ---------------------------------------------------------------- your hands

func _wear(kind: String) -> void:
	wear = kind
	walker.needs.coat = KvClothes.KEEPS[kind]
	walker.look.put_on(KvClothes.DYE.get(kind, Color(0, 0, 0, 0)))


func _options() -> Array:
	var p: KvSurvive.Person = rules.people.me
	if _awake < LYING_S or p.state != "up" or _hand_s > 0.0:
		return []
	var out := clothes.options(wear)
	out.append_array(arms.options(fists.arm if fists.gun == null or not fists.gun.empty() else ""))
	out.append_array(crates.options(p.life))
	var me := walker.body.global_position
	for id: String in others:
		var o: KvSurvivor = others[id]
		var q: KvSurvive.Person = rules.people[id]
		var gap := o.at().distance_to(me)
		if gap > 2.6 + fists.more() or q.state in ["out", "in"]:
			continue
		var chest := o.at() + Vector3.UP
		if (q.state == "down" or o.hands > 0.0) and KvClothes.better(o.wear, wear):
			out.append({"id": "strip/" + id, "at": chest, "verb": "coat", "reach": 1.9, "hold": 0.8, "first": 2})
		elif q.state == "up" and o.hands <= 0.0 and not still():      # nobody can be hurt while time stands
			out.append({"id": "hit/" + id, "at": chest, "verb": "fight" if fists.arm == "" or fists.gun != null else "stick" if KvArms.wooden(fists.arm) else "knife", "reach": 2.3 + fists.more(), "hold": 0.34, "tap": true, "flick": true, "first": 2 if o.foe == "me" and o.angry_s > 0.0 else 0})
	return out


func _done(o: Dictionary) -> void:
	var id := str(o.id)
	if id.begins_with("coat/"):
		_wear(clothes.take(o.piece, "me"))
		_hand_s = 0.7
		feel.sound("whoosh", -4.0)
		Haptics.buzz(40, 0.5)
	elif id.begins_with("arm/"):
		pick_up(o.piece, "me")
		_hand_s = 0.4
		feel.sound("wood" if KvArms.wooden(fists.arm) else "whoosh", -12.0)
		Haptics.buzz(40, 0.4)
	elif id.begins_with("crate/"):
		crates.open(o.piece, "me")
		Haptics.buzz(90, 0.9)
	elif id.begins_with("wrap/"):
		if crates.bandage(o.piece):
			rules.heal("me", KvCrates.HEALS)
			feel.sound("whoosh", -10.0)
			Haptics.buzz(40, 0.4)
	elif id.begins_with("strip/"):
		_wear(take_coat(id.get_slice("/", 1), "me"))
		_hand_s = 0.7
		feel.sound("whoosh", -4.0)
	elif id.begins_with("hit/"):
		walker.glance(o.at, 0.15)
		_foe = id.get_slice("/", 1)
		_foe_s = 4.0
		fists.blow(not o.get("quick", false))


## Takes a thing up; what was in the hand before stays there.
func pick_up(d: Dictionary, who: String) -> void:
	var f := fists_of(who)
	if f.gun != null and f.arm == d.kind:    # the same gun once more: only its rounds
		f.gun.spare += int(d.rounds) + int(d.spare)
		arms.take(d, who)
		return
	let_fall(who)
	f.hold(arms.take(d, who))
	if KvGuns.is_gun(f.arm):
		f.gun = KvGun.of(f.arm, f.look, int(d.rounds), int(d.spare))
		f.gun.shot.connect(_shoot.bind(who))
		f.gun.clicked.connect(func() -> void: guns.click(where(who) + Vector3.UP * 1.3))
		f.gun.did.connect(func(what: String) -> void: guns.hand_sound(what, where(who) + Vector3.UP * 1.2))


func let_fall(who: String) -> void:
	var f := fists_of(who)
	if f.arm == "":
		return
	var at := where(who)
	var d := arms.drop(f.arm, at + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), at.y)
	if f.gun:
		d.rounds = f.gun.rounds
		d.spare = f.gun.spare
	f.hold("")


# ---------------------------------------------------------------- guns

func _pull() -> void:
	if fists.gun and rules.people.me.state == "up" and not still() and _awake >= LYING_S and fists._now.is_empty() and _hand_s <= 0.0:
		fists.gun.pull()


## Is there nothing solid between these two?
func sees(who: String, whom: String) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head_of(who), head_of(whom) - Vector3.UP * 0.25, 1)).is_empty()


## A shot is worked out in the same moment: from your eyes to what the middle of the picture shows.
func _shoot(who: String) -> void:
	var g := fists_of(who).gun
	var space := get_world_3d().direct_space_state
	var people := everybody().map(func(o: Array) -> Array: return [o[0], o[1], head_of(o[0])])
	var from := head_of(who)
	var way: Vector3
	if who == "me":
		var eye := walker.eye.global_position
		way = -walker.eye.global_basis.z
		if g.ads > 0.6:
			from = eye
		else:                                # the picture is taken from behind you: what does it point at?
			var start := eye + way * maxf((from - eye).dot(way), 0.0)
			way = (KvGuns.trace(space, start, way, people, "me").at - from).normalized()
		way = KvGuns.scatter(way, g.spread(walker.body.horizontal_speed(), walker.look.cold), _dice)
		var k := g.numbers()
		var up := deg_to_rad(float(k.kick)) * (1.0 - 0.35 * g.ads) * _dice.randf_range(0.85, 1.15)
		walker.eye.pitch += up
		walker.eye.yaw += deg_to_rad(float(k.aside)) * _dice.randf_range(-1.0, 1.0)
		_settle += up * 0.7
		Haptics.buzz(55, 1.0)
	else:
		var o: KvSurvivor = others[who]
		from -= Vector3.UP * 0.12
		way = KvGuns.scatter((where(o.aims_at) + Vector3.UP * 1.18 - from).normalized(), o.off_by(), _dice)
	var hit := KvGuns.trace(space, from, way, people, who, 200.0)
	var mouth := g.muzzle()
	guns.fire(g.kind, mouth if mouth.is_finite() else from + way * 0.55, way, hit, walker.eye.global_position if who != "me" else Vector3.INF)
	var on := {}                             ## whom it hit: [hurt, way, the best of the hits]
	var all := [[way, hit]]
	for i in int(g.numbers().get("pellets", 1)) - 1:
		var w := KvGuns.scatter(way, g.numbers().choke, _dice)
		var h := KvGuns.trace(space, from, w, people, who, 60.0)
		all.append([w, h])
		if i < 5:
			guns.pellet(h)
	for a: Array in all:
		if a[1].who != "":
			var o: Array = on.get(a[1].who, [0.0, a[0], a[1]])
			o[0] += KvGuns.hurts(g.kind, a[1].part, a[1].far)
			on[a[1].who] = o
	for id: String in on:
		_shot(id, on[id][0], on[id][1], on[id][2], who)
	for o: KvSurvivor in others.values():
		if o.id != who and o.id != hit.who and o.at().distance_to(where(who)) < KvGuns.HEARD:
			o.hears_shot(where(who))


## Whom does your gun point at, and for how long already?
func _threaten(dt: float) -> void:
	var g := fists.gun
	var whom := ""
	if g != null and g.up > 0.7 and not g.empty() and rules.people.me.state == "up" and not still():
		var eye := walker.eye.global_position
		var way := -walker.eye.global_basis.z
		var best := 0.10                     # rad
		for id: String in others:
			var o: KvSurvivor = others[id]
			var to := o.at() + Vector3.UP * 1.2 - eye
			if rules.people[id].state == "up" and o.at().distance_to(where("me")) < 11.0 and way.angle_to(to) < best and sees("me", id):
				best = way.angle_to(to)
				whom = id
	_point_s = _point_s + dt if whom == _point and whom != "" else 0.0
	_point = whom
	if whom != "":
		others[whom].at_gunpoint("me", _point_s)
		if others[whom].hands > 0.0:
			others[whom].hands = maxf(others[whom].hands, 1.5)      # as long as it points


## How much room two people keep: more beside a raised gun, and hands that are up go back a step.
func _room(a: String, b: String) -> float:
	if a != "me" and b != "me":
		return 0.58
	var o: KvSurvivor = others[b if a == "me" else a]
	if o.hands > 0.0:
		return 1.45
	return 1.10 if fists.gun != null and fists.gun.up > 0.5 else 0.70


## Nobody stands in anybody: who is too near gets shoved a little.
func _elbows() -> void:
	var all := everybody()
	for i in all.size():
		for j in range(i + 1, all.size()):
			var d: Vector3 = (all[i][1] - all[j][1]) * Vector3(1, 0, 1)
			var gap := d.length()
			var room := _room(all[i][0], all[j][0])
			if gap > room or absf(all[i][1].y - all[j][1].y) > 1.0:
				continue
			var way := d / gap if gap > 0.01 else Vector3.RIGHT
			var much := minf((room - gap) * 7.0, 1.6)
			for k: Array in [[all[i][0], way], [all[j][0], -way]]:
				var b: PlayerBody = walker.body if k[0] == "me" else others[k[0]].body
				if not b.is_climbing():
					b.velocity += (k[1] as Vector3) * much * ((0.35 if room < 0.6 else 0.0) if k[0] == "me" else 1.0)


func _shot(who: String, hurt: float, way: Vector3, hit: Dictionary, by: String) -> void:
	rules.hurt(who, hurt)
	guns.cloth(hit.at, way)
	var push := way * Vector3(1, 0, 1) * (1.6 if hit.part != "legs" else 0.5)
	var body: PlayerBody = walker.body if who == "me" else others[who].body
	body.velocity += push
	(walker.look if who == "me" else others[who].look).jolt(push * 1.6)
	fists_of(who).stop()
	feel.sound("thud", -clampf(where(who).distance_to(walker.eye.global_position) * 1.2, 0.0, 26.0))
	if who == "me":
		var side := Basis(Vector3.UP, -walker.eye.yaw) * -way
		walker.eye.knock(Vector2(-side.x, -side.z), 0.8)      # never more than a degree and a half: the aim stays yours
		feel.hit(Vector2(side.x, side.z), hurt / 30.0)
		Haptics.buzz(90, 1.0)
	else:
		others[who].hit_by(by)
		if by == "me":
			Haptics.buzz(35 if hit.part != "head" else 70, 1.0)


## Just before your body moves: what the gun does and where the hands belong. Then the screen gets to know it.
func _gun_in_hand(at: Vector3, dt: float) -> void:
	var g := fists.gun
	var up: bool = rules.people.me.state == "up" and _awake >= LYING_S
	walker.armed = g != null and up
	if g == null or not up:
		walker.eye.sights = false
		walker.screen.gun = {}
		return
	if not still():
		g.step(dt, walker.needs.job_time())
	if walker.screen.sprinting and walker.body.horizontal_speed() > 4.0:
		g.aiming = false
	walker.eye.sights = g.aiming and g.loading == ""
	walker.eye.lens = g.numbers().lens
	var back := _settle * (1.0 - exp(-6.0 * dt))      # the wrist comes back down, not quite all the way
	_settle -= back
	walker.eye.pitch -= back
	if fists._now.is_empty() and not _working and walker.look.lie <= 0.0 and not walker.limbs.busy(walker.body):
		var down := clampf(-walker.eye.pitch, 0.0, 1.25)
		var look := walker.look
		var eye := at + (look.bone_at("head") - look.global_position) + Basis(Vector3.UP, walker.facing) * Vector3(0, 0.09 - 0.02 * down, 0.12 + 0.13 * down)
		g.pose(at, walker.facing, eye, -(Basis(Vector3.UP, walker.eye.yaw) * Basis(Vector3.RIGHT, walker.eye.pitch)).z)
	var wide := tan(deg_to_rad(g.spread(walker.body.horizontal_speed(), walker.look.cold))) / tan(deg_to_rad(walker.eye.fov) / 2.0) * walker.screen.size.y / 2.0
	walker.screen.gun = {"rounds": g.rounds, "holds": g.numbers().holds, "spare": g.spare, "aim": g.aiming, "up": g.up, "ads": g.ads, "spread": wide, "loading": g.loading != ""}


## A lid comes off, or a shot falls. Everybody within some lanes hears it, and some of them come to look.
func _heard(at: Vector3, by: String) -> void:
	var all := others.values().filter(func(o: KvSurvivor) -> bool: return o.id != by and o.at().distance_to(at) < KvCrates.HEARD)
	all.sort_custom(func(a: KvSurvivor, b: KvSurvivor) -> bool: return a.at().distance_squared_to(at) < b.at().distance_squared_to(at))
	var come := 0
	for o: KvSurvivor in all:
		if o.hears(at, come < KvCrates.COME):
			come += 1


## Your hands while they work: one knee on the ground, both hands at the lid or at your own arm.
func _work(dt: float) -> void:
	var hand := walker.screen.hand
	var o: Dictionary = hand.locked() if hand.progress() > 0.02 else {}
	var id := str(o.get("id", ""))
	var busy := id.begins_with("crate/") or id.begins_with("wrap/")
	var look := walker.look
	look.kneel = move_toward(look.kneel, 1.0 if busy else 0.0, dt * 4.0)
	if id.begins_with("crate/"):
		if _look_in_s <= 0.0:                # once, not again and again: the picture must not go round
			var to: Vector3 = o.at - walker.body.global_position
			_look_in = Vector2(atan2(-to.x, -to.z) + 0.30, -0.46)
			_look_at = o.at
		_look_in_s = 1.6                     # and a moment longer: what is in it?
	_look_in_s -= dt
	walker.eye.aside = 1.0 if _look_in_s > 0.0 else 0.0
	if fists.gun != null:
		_look_in_s = 0.0 if not busy else _look_in_s
	if _look_in_s > 0.0 and (walker.body.horizontal_speed() < 0.6 or busy):
		if not look.visible or walker.eye.own() or walker.eye.global_position.distance_to(walker.body.global_position + Vector3.UP * 1.5) < 1.1:      # with your own eyes: straight into it
			var d := _look_at - walker.eye.global_position
			_look_in = Vector2(atan2(-d.x, -d.z), asin(d.normalized().y))
		walker.eye.yaw = lerp_angle(walker.eye.yaw, _look_in.x, 1.0 - exp(-5.0 * dt))
		walker.eye.pitch = lerpf(walker.eye.pitch, _look_in.y, 1.0 - exp(-5.0 * dt))
	else:
		_look_in_s = 0.0
	if not busy:
		if _working:
			look.reach_k = [0.0, 0.0]
			_working = false
		return
	_working = true
	if id.begins_with("crate/"):
		crates.pry(o.piece, hand.progress())
		_at_lid(look, o.piece)
		if randf() < dt * 5.0:
			Haptics.buzz(15, 0.5)
	else:                                    # round and round the left arm
		var a := hand.progress() * TAU * 3.0
		var way := Vector3(sin(walker.facing), 0, cos(walker.facing))
		var c := walker.body.global_position + Vector3.UP * 0.86 + way * 0.36
		look.reach = [c, c + Vector3.UP.cross(way) * 0.02 + Vector3(0, 0.07 * sin(a), 0) + way * 0.07 * cos(a)]
		look.reach_k = [look.kneel, look.kneel]
	look.grip = 1.0


func _at_lid(look: KvBody, d: Dictionary) -> void:
	var w: Transform3D = d.node.global_transform
	var pull := 0.012 * sin(Time.get_ticks_msec() * 0.021)
	for i in 2:                              # the hand on this side of the lid is the hand on this side of the body
		var p := w * Vector3(0.17 * (1.0 if i == 0 else -1.0), KvCrates.SIZE.y + 0.03 + pull * (1.0 if i == 0 else -1.0), KvCrates.SIZE.z / 2 + 0.03)
		var q := w * Vector3(0.17 * (-1.0 if i == 0 else 1.0), KvCrates.SIZE.y + 0.03, KvCrates.SIZE.z / 2 + 0.03)
		var mine: Vector3 = look.to_global(Vector3(1.0 if i == 0 else -1.0, 0.8, 0.3))
		look.reach[i] = p if p.distance_to(mine) < q.distance_to(mine) else q
		look.reach_k[i] = look.kneel


func _broke(kind: String, who: String) -> void:
	var look: KvBody = walker.look if who == "me" else others[who].look
	if look.held:
		arms.snap_(kind, look.held.global_transform, Vector3(sin(look.global_rotation.y), 0, cos(look.global_rotation.y)))
	feel.sound("crack", -clampf(where(who).distance_to(walker.eye.global_position) * 1.6 - 4.0, 0.0, 30.0))
	if who == "me":
		Haptics.buzz(90, 0.9)


## How many stand within `far` metres of this one.
func others_near(who: String, far_: float) -> int:
	return everybody().filter(func(o: Array) -> bool: return o[0] != who and o[1].distance_to(where(who)) < far_).size()


func fists_of(who: String) -> KvFists:
	return fists if who == "me" else others[who].fists


func head_of(who: String) -> Vector3:
	var look: KvBody = walker.look if who == "me" else others[who].look
	return look.bone_at("head") + Vector3(0, 0.05, 0) if look.visible else where(who) + Vector3(0, 1.56, 0)      # nobody moves the head of one you can't see


## May this one go for that one now? In the first nights nobody is beaten by two at once.
func my_turn(who: String, whom: String) -> bool:
	var t: Array = _turns.get(whom, ["", -9.0])
	if t[0] != who and rules.t - float(t[1]) < 2.5 and (level <= 5 or whom != "me") and rules.people[t[0]].state == "up" and where(t[0]).distance_to(where(whom)) < 3.0:
		return false
	_turns[whom] = [who, rules.t]
	return true


## Eyes on the other, the feet of a blow, slipping aside.
func _fights(dt: float) -> void:
	var me: KvSurvive.Person = rules.people.me
	_foe_s -= dt
	if _foe != "" and (_foe_s <= 0.0 or me.state != "up" or rules.people[_foe].state != "up" or where(_foe).distance_to(where("me")) > 4.2 or walker.body.horizontal_speed() > 4.6):
		_foe = ""
	var my := others.duplicate()
	my["me"] = null
	for id: String in my:
		var who := _foe if id == "me" else str(others[id].foe_near)
		var up: bool = rules.people[id].state == "up" and not still()
		var f := fists_of(id)
		if f.gun != null and f._now.is_empty() and id == "me":      # your aim is yours: nobody turns it
			who = ""
		if not up:
			who = ""
			if f.gun:
				f.gun.stop()
			if not f._now.is_empty():
				f.stop()
		var seen := head_of(who) if who != "" and rules.people[who].state == "up" else Vector3.INF
		var body: PlayerBody = walker.body if id == "me" else others[id].body
		if id == "me":
			walker.rival = seen
		else:
			others[id].rival = seen
			others[id].foe_near = ""             # said again each tick while it's true
			if who == "":
				others[id].nudge = Vector2.ZERO
		if not up:
			continue
		var facing: float = walker.facing if id == "me" else others[id].facing
		f.step(dt, body.global_position, facing, seen)
		var go := f.step_in(body.global_position, seen) if seen.is_finite() and not f._done else Vector3.ZERO
		if f.slip_s > 0.10:
			go = Vector3(-cos(facing), 0, sin(facing)) * f._side * 3.6
		if go != Vector3.ZERO:
			body.velocity = Vector3(go.x, body.velocity.y, go.z)


func _flick(way: Vector2) -> void:
	if absf(way.x) > absf(way.y):
		# right in the picture is right of the one who looks that way
		var turned := wrapf(walker.facing - PI - walker.eye.yaw, -PI, PI)
		if fists.slip(signf(way.x) * (1.0 if absf(turned) < PI / 2 else -1.0)):
			feel.sound("whoosh", -8.0)
	elif way.y > 0.0:
		fists.guard = true


## A blow arrived.
func _hit(who: String, hurt: float, way: Vector3, heavy: bool, by: String) -> void:
	if still():
		return
	var f := fists_of(who)
	if f.slip_s > 0.0:                       # the air
		fists_of(by).miss()
		if who == "me" or by == "me":
			feel.sound("whoosh", 0.0)
			Haptics.buzz(20, 0.3)
		return
	if f.guard:
		hurt *= KvFists.GUARDED * (0.45 if KvArms.wooden(f.arm) else 1.6 if fists_of(by).arm != "" else 1.0)      # wood stops wood; bare arms don't much
		way *= 0.45
	elif heavy:
		f.stop()
	if by == "me":
		_foe = who
		_foe_s = 4.0
	elif who == "me" and _foe == "":
		_foe = by
		_foe_s = 4.0
	elif who == "me":
		_foe_s = 4.0
	rules.hurt(who, hurt)
	var with := fists_of(by)
	if KvArms.wooden(with.arm) or f.guard and KvArms.wooden(f.arm):
		feel.sound("wood", -clampf(where(who).distance_to(walker.eye.global_position) * 1.6, 0.0, 30.0))
	if f.guard:
		f.wear_out()
	with.wear_out.call_deferred()
	for id: String in others:                 # whoever is near looks
		if id != who and id != by and others[id].at().distance_to(where(who)) < 10.0:
			others[id].gaze = head_of(who)
			others[id].gaze_s = 2.5
	feel.sound("thud", -clampf(where(who).distance_to(walker.eye.global_position) * 1.6 - 4.0, 0.0, 30.0))
	if who == "me":
		walker.body.velocity += way
		walker.look.jolt(way)
		var side := Basis(Vector3.UP, -walker.eye.yaw) * -way
		walker.eye.knock(Vector2(-side.x, -side.z), 1.0 if heavy else 0.6)
		feel.hit(Vector2(side.x, side.z), hurt / 22.0)
	else:
		var o: KvSurvivor = others[who]
		o.body.velocity += way
		o.look.jolt(way)
		o.hit_by(by)
		if by == "me":
			Haptics.buzz(60 if heavy else 30, 0.9)
			walker.eye.knock(Vector2(0.4 if fists._hand == 0 else -0.4, -0.5), 0.8 if heavy else 0.35)


func _went_down(who: String) -> void:
	if others.has(who):
		others[who].fists.stop()


func _went_out(who: String) -> void:
	let_fall(who)
	var look: KvBody = walker.look if who == "me" else others[who].look
	var v: Vector3 = (walker.body if who == "me" else others[who].body).velocity
	look.fall_way = Vector3(signf(v.x) if absf(v.x) > 0.2 else 1.0, 0, 0)      # along the lane: there is room
	if who == "me":
		walker.fallen = true
	if who == "me":
		_finish(false)
	elif others.has(who) and others[who].wear != "":      # what they wore stays there
		clothes.put(others[who].wear, others[who].at() + Vector3(0.35, 0.01, 0.45 * signf(-others[who].at().z)), randf() * TAU, true)
		others[who].wear = ""


# ---------------------------------------------------------------- the night

func _wave(what: String) -> void:
	match what:
		"first", "second": _bolt_in = 0.4
		"still":
			fists.stop()
			if fists.gun:
				fists.gun.stop()
			sound.tick()
			Haptics.buzz(40, 1.0)
			far.lightning(Vector3(1, 0, -0.35), 0.5, Settings.reduced_motion())
		"storm":
			sound.tick()
			sound.hush = 0.0
			sound.land()
			_bolt_in = 0.2
		"closed":
			if rules.people.me.state == "in":
				_finish(rules.goes_up("me"))
	if what != "bell" and what != "call":
		var s := still()
		KvBody.still = s
		for o: KvSurvivor in others.values():
			o.process_mode = Node.PROCESS_MODE_DISABLED if s else Node.PROCESS_MODE_INHERIT


func _physics_process(dt: float) -> void:
	dt *= speed
	if _awake < 0.0:
		return
	_awake += dt
	var me: KvSurvive.Person = rules.people.me
	me.warmth = walker.needs.warmth
	rules.step(dt)
	_fights(dt)
	_threaten(dt)
	if not still():
		_elbows()
	_hand_s = maxf(_hand_s - dt, 0.0)
	if rules.phase == "storm" and me.state == "up" and hall.inside(walker.body.global_position):
		if not rules.may_enter("me"):
			_bot_gives_way()
		rules.enter("me")
	if flood.level > 0.0 and me.state == "up":
		var deep := flood.deep(walker.body.global_position)
		if deep > 0.05:
			walker.needs.into_water(deep / 1.4)


## A bot leaves its place to somebody real, except in the last minute.
func _bot_gives_way() -> void:
	if rules.left() < 60.0:
		return
	for o: KvSurvivor in others.values():
		if rules.people[o.id].state == "in":
			rules.give_back(o.id)
			o._go("away", null, Vector2(87.0 + randf_range(-4, 4), 0.5))
			return


func _process(dt: float) -> void:
	var goal: Array = SKY[rules.phase]
	for i in 6:
		_now[i] = lerpf(_now[i], goal[i], 1.0 - exp(-dt * speed / (0.4 if rules.phase in ["still", "storm"] else 5.0)))
	air.rain = _now[0]
	air.wind = _now[1]
	air.temperature = _now[2]
	walker.needs.harsh = _now[4] if rules.people.me.state == "up" and _awake > LYING_S else 0.0
	walker.needs.cosy = 2.2
	for o: KvSurvivor in others.values():
		o.needs.harsh = _now[4]
		o.needs.cosy = 2.2
	var place := walker.surroundings()
	sound.roof = place.roof
	sound.walls = place.walls
	sound.rain = _now[0]
	if opening != null and opening.is_on():
		KvBody.still = opening.still()
	if still():
		sound.hush = minf(sound.hush + dt / 0.12, 1.0)
	if absf(sound.rain - _wet) > 0.02:
		_wet = move_toward(_wet, sound.rain, dt * 0.2)
		lane.dress.rain(0.75 * _wet)
	var w := {"rain": _now[0], "wind": _now[1], "wind_dir": 75.0, "fog": _now[3], "quiet_minute": still()}
	wet.weather(w)
	fog.weather(w)
	rain.weather(w)
	flood.weather({"wind": _now[1], "flood": _now[5]})
	KvBody.wind = Vector3(sin(deg_to_rad(75.0)), 0, -cos(deg_to_rad(75.0))) * (0.5 + 0.45 * _now[1])
	KvBody.rain = 0.9 * _now[0]
	_wind.volume_db = lerpf(-44.0, -7.0, clampf(_now[1] / 15.0, 0.0, 1.0)) - 60.0 * sound.hush - 9.0 * float(place.walls)
	_wind.pitch_scale = 0.8 + 0.03 * _now[1]
	shelters.look_from(walker.eye.global_position)
	var eye := walker.eye.global_position
	var feet := others.values().filter(func(o: KvSurvivor) -> bool: return o.look.visible).map(func(o: KvSurvivor) -> Vector3: return o.at())
	feet.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(eye) < b.distance_squared_to(eye))
	wet.people([walker.body.global_position] + feet.slice(0, 5))
	_lightning(dt)
	_work(dt)
	_feel(dt)


func _lightning(dt: float) -> void:
	if still() or rules.phase == "search" and _awake < 20.0:
		return
	_bolt_in -= dt * speed
	_thunder_in -= dt * speed
	if _bolt_in <= 0.0:
		var bad := rules.rage()
		_bolt_in = randf_range(5.0, 11.0) if bad >= 1.0 else randf_range(16.0, 34.0)
		far.lightning(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), randf_range(0.6, 2.2), Settings.reduced_motion())
		_thunder_in = randf_range(0.25, 1.6)
		_thunder.volume_db = lerpf(-14.0, 0.0, bad)
	if _thunder_in <= 0.0:
		_thunder_in = INF
		_thunder.pitch_scale = randf_range(0.8, 1.1)
		_thunder.play()


func _feel(dt: float) -> void:
	var p: KvSurvive.Person = rules.people.me
	feel.cold = move_toward(feel.cold, smoothstep(55.0, 0.0, walker.needs.warmth) if p.state == "up" else 0.0, dt * 0.4)
	feel.life = p.life / 100.0 if p.state != "in" else 1.0
	if _awake >= 0.0 and _awake < LYING_S + 1.2:
		_wake_up(dt)
	if _end > 0.0:
		_ending(dt)


# ---------------------------------------------------------------- waking, and the two ends

func _others_go(yes: bool) -> void:
	for o: KvSurvivor in others.values():
		o.process_mode = Node.PROCESS_MODE_INHERIT if yes else Node.PROCESS_MODE_DISABLED
		o.visible = yes


func _lie_down() -> void:
	_others_go(true)
	var at := WAKE
	at.y = lane.plan.level(at.x, at.z) + 0.05
	walker.place(at, 0.15)
	feel.lids = 1.0
	walker.screen.enabled = false
	walker.rest = true
	walker.hold_eye = true
	walker.unseen = true
	walker.eye.top_level = true
	_awake = 0.0


## The eyes open twice. Then you get up: from the wet stones to your own height, without a cut.
func _wake_up(_dt: float) -> void:
	var t := _awake
	feel.lids = 1.0 - smoothstep(0.5, 1.0, t) * 0.45 + smoothstep(1.1, 1.4, t) * 0.40 - smoothstep(1.5, 2.3, t) * 0.95
	feel.lids = clampf(feel.lids, 0.0, 1.0)
	var k := smoothstep(1.7, LYING_S, t)
	var me := walker.body.global_position
	var low := me + Vector3(0.0, 0.16, -0.25)
	var high := me + Vector3(0.0, 1.62, 0.0)
	walker.eye.global_position = low.lerp(high, k) + Vector3(0.05 * sin(t * 2.1), 0.03 * sin(PI * k) * sin(t * 6.0), 0)
	walker.eye.rotation = Vector3(lerpf(0.55, -0.05, k), walker.eye.yaw, lerpf(1.15, 0.0, k))
	if t >= LYING_S and walker.hold_eye:
		feel.lids = 0.0
		walker.hold_eye = false
		walker.unseen = false
		walker.rest = false
		walker.screen.enabled = true


func _finish(up: bool) -> void:
	if _end > 0.0:
		return
	_up = up
	_end = 0.001
	walker.screen.let_go()
	walker.screen.enabled = false
	if up:
		tries = 0
		var c := ConfigFile.new()
		c.set_value("night", "level", mini(level + 1, 720))
		c.save(SAVE)
	else:
		tries += 1
	over.emit(up)


const GATE_SHUT_S := 4.2                 ## s: then the picture goes to the fire

## In: the doors close, you sit down at the fire with the others, and the storm stays outside. Out: your eyes close.
## Then the next night, without a menu.
func _ending(dt: float) -> void:
	_end += dt
	if _up:
		var fire := hall.fire_at()
		if not walker.hold_eye and _end > 1.0:
			walker.hold_eye = true
			walker.eye.top_level = true
			walker.eye.fov = 62.0
		if _end > GATE_SHUT_S and not walker.rest:
			_sit_down(fire)
		if walker.hold_eye and _end <= GATE_SHUT_S:      # the gate, from inside: the last of the rain
			var k := smoothstep(1.0, GATE_SHUT_S, _end)
			walker.eye.global_position = fire + Vector3(1.5 - 0.5 * k, 1.15, -1.6 - 0.9 * k)
			walker.eye.look_at(Vector3(fire.x, fire.y + 1.35, KvLanePlan.HALF + 2.0))
		elif walker.hold_eye:                            # your face at the fire, then all who are left
			var k := smoothstep(GATE_SHUT_S + 1.6, 11.2, _end)
			var me := walker.body.global_position
			var from := Vector3(-0.62, 0, 0.78).rotated(Vector3.UP, 0.18 * k)
			walker.eye.global_position = me + from * lerpf(1.75, 3.9, k) + Vector3.UP * lerpf(0.86, 2.05, k)
			walker.eye.look_at((me + Vector3.UP * 0.74).lerp(fire + Vector3.UP * 0.6, k * 0.75))
		feel.lids = smoothstep(11.0, 12.4, _end)
	else:
		feel.lids = smoothstep(0.3, 2.6, _end)
	if _end > (12.8 if _up else 3.4) and _end < 900.0:
		_end = 1000.0
		if _up:
			level = mini(level + 1, 720)
		again()


## Everybody who got in, round the fire; you where the light falls on your face.
func _sit_down(fire: Vector3) -> void:
	walker.rest = true
	walker.look.sit = 1.0
	walker.place(Vector3(fire.x + 1.55, fire.y + 0.05, fire.z), PI / 2.0)
	walker.look.sit = 1.0
	var i := 0
	for id: String in others:
		if rules.people[id].state != "in":
			continue
		var far := 1.75 if i < 8 else 3.2                 # more than nine: a second ring behind the first
		var a := PI / 2.0 + (0.72 + 0.62 * (i / 2) if i < 8 else 0.2 + 0.36 * ((i - 8) / 2)) * (1.0 if i % 2 == 0 else -1.0)
		var o: KvSurvivor = others[id]
		o.trail = []
		o.next = 0
		o.place(fire + Vector3(sin(a) * far, 0.05, cos(a) * minf(far, 2.75)), a)
		o.look.sit = 1.0
		i += 1


func again() -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file.call_deferred("res://game/kv/survive/kv_survive_night.tscn")


func _sky() -> Node3D:
	var all := Node3D.new()
	var we := WorldEnvironment.new()
	_air = KvNight.night_air()
	we.environment = _air
	all.add_child(we)
	all.add_child(KvNight.night_moon())
	return all


## Wind between houses: slow, hollow, without a beginning.
static func make_wind() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var a := [0.0, 0.0, 0.0]
	var n := KvShelters.RATE * 6
	return KvShelters._wav(n, func(i: int) -> float:
		var s := i / float(KvShelters.RATE)
		var gust := 0.55 + 0.45 * sin(TAU * s / 6.0) * sin(TAU * s / 3.0 + 1.0)
		a[0] += (rng.randf_range(-1, 1) - a[0]) * 0.12
		var f := 2.0 * sin(PI * (330.0 + 170.0 * gust) / KvShelters.RATE)
		a[1] += f * a[2]
		a[2] += f * (a[0] - a[1] - 0.18 * a[2])
		return 0.9 * a[1] * gust * smoothstep(0.0, 0.1, s) * smoothstep(6.0, 5.9, s), true)
