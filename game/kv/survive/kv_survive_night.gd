class_name KvSurviveNight
extends Node3D
## One level of Kaalvansh, from the first breath to the last door (chapter 58). KvSurvive has the rules, this puts them
## into the lane: weather, clothes, cold, other people, fists, the hall. No texts and no pictures: what matters is seen,
## heard and felt.

const WAKE := Vector3(66.8, 0, 5.4)       ## the burnt house: you fell from the roof beside it
const LYING_S := 3.4
const ANSWER_S := 5.0                    ## s the server has to answer
const TOGETHER_S := 20.0                 ## s, dialling included, when friends wait there: on a weak line that alone took nearly 5 s, and one was sent home
const WAITS_S := 18.0                    ## s: a night that begins so soon is worth waiting for
## phase → rain 0…1, wind m/s, °C, sight m, how harsh, flood m
const SKY := {
	"search": [0.50, 2.0, 12.0, 95.0, 3.2, 0.0], "first": [0.72, 6.0, 8.0, 70.0, 5.5, 2.8], "second": [0.88, 9.0, 6.0, 50.0, 6.5, 3.0],
	"still": [0.88, 0.0, 6.0, 60.0, 0.0, 3.0], "storm": [1.0, 15.0, 3.0, 25.0, 9.0, 3.2], "closed": [1.0, 15.0, 3.0, 25.0, 0.0, 3.2]}
const GRAB_S := 0.8                       ## s a hand needs to come out of a crate
const SAVE := KvStory.FILE

static var level := 0                    ## 0 = where you stopped
static var tries := 0
static var online := false               ## a shared night: ask the server first (S-13)
static var opening_wanted := false       ## the run over the roofs before it: once, when you come from the first screen

signal tossed(who: String, kind: String, from: Vector3, v: Vector3)
signal burst(who: String, kind: String, at: Vector3)
signal over(up: bool)
signal fired(who: String, kind: String, from: Vector3, way: Vector3, hits: Array)
signal struck(who: String, by: String, how: Dictionary)      ## {hurt, way, heavy, how: fist/wood/shot/blast/air, guard, at, part}
signal holds(who: String)                ## something else is in this hand now
signal wears(who: String)
signal afresh                            ## this picture is over, the next one comes

var ground := KvGround.of(false)          ## the lane, or the lane and the port quarter (S-14)
var lane := KvLane.new()
var far := KvFar.new()
var rain := KvRain.new()
var wet := KvWet.new()
var fog := KvFog.new()
var flood := KvFlood.new()
var isle := KvIslandSound.new()          ## palms, waves, old houses, and how large a room sounds (AD-3)
var shore := KvShoreLook.new()            ## the sea round the island (O-3)
var ashore := KvCoverThings.new()         ## boats, nets, carts to hide behind (O-4)
var stopped := KvStopped.new()           ## who was outside when time stopped (K-34)
var solid: KvSkins                       ## what the walls are made of, for bullets that go through (D-1840)
var deeds := KvDeeds.new()
var room: KvMatchNight                    ## this night is a room's match (chapter 66)
var _walked_out := false                    ## left while it went on: no Kauri
var _used := {}                          ## gun → s in your hand tonight
var _written := false                       ## this night is written down in your story
var cover := KvCover.new()               ## what bullets leave in walls, boards, tin and panes (K-33)
var mind := KvStoppedMind.new()          ## and what they do in the storm (D-1833)
var storm := KvStorm.new()               ## the great storm (K-31)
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
var trunks := KvTrunks.new()             ## what the fallen leave behind
var tosses := KvTosses.new()             ## tins in the air, and fog that stands
var _leaves := []                        ## [s until their trunk stands there, who, what they had]
var _stood := {}                         ## who → where they last had ground under their feet
var guns := KvGuns.new()
var glass: KvGlass                       ## only a night with a picture has one
var opening: KvOpening
var others := {}                         ## id → KvSurvivor
var air := {"temperature": 12.0, "wind": 2.0, "rain": 0.5}
var wear := ""
var speed := 1.0                         ## for tests
var seed_ := 1
var _air: Environment
var _moon: DirectionalLight3D
var rock: KvRock                         ## level 25: what rises out of the harbour
var ship: KvShip                         ## level 7: the ship that breaks through the quay
var crane: KvYardCrane                   ## the crane over the box yard, on its nights
var tin: KvTinRoofs                      ## level 16: the gale takes the roofs
var white: KvWhiteOut                    ## level 20: snow so thick that one sees 6 m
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
var voice: KvVoice                       ## what you say and hear
var link: KvSurviveLink                  ## the server decides what happens to anybody
var _dice := RandomNumberGenerator.new()
var _points := {}                        ## who points → [whom, for how many s]
var _wake_at := WAKE
var _shares := false                     ## this night belongs to everybody in it
var _dark: ColorRect
var _asked := 0
var _num := -1
var _rounds_off := 0
var _guarded := false
var _prying := ""
var _settle := 0.0                       ## rad of a kick that still comes back down
var _settle_v := 0.0
var _flashed := {}                       ## who → when they fired last
var _rise := Vector2.ZERO                ## rad of a kick that is still to come: x aside, y up. Within 4 or 5 pictures, never in one
var set_page: KvSettings                 ## open settings
var big_map: KvMap                       ## the large map, while it's open
var _heard_on_map := []                  ## [[metre, how sure in m, s left]]
var _opened := false                     ## the trigger itself opened the sights
var _picking := ""
var _pick_s := 0.0
var _pick_in := 0.0
var _working := false                    ## your hands are at a lid or a bandage
var _sight := 999.0
var _sight_of := ""
var _rime := -1.0                        ## how white the lane is
var _hands_in := 0.0                     ## s until you feel the cold hands again
var _grab_at := Vector3.ZERO
var _grab_s := 0.0
var _hand_s := 0.0                       ## s the hands are busy with a coat


## What was made and never put into the picture (a server has no sky, a phone that still waits has no lane) goes too.
func _notification(what: int) -> void:
	# a call comes in, the phone is put away: a night alone waits until you go on
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready() and not rules.people.is_empty() and (link == null or not link.on) and walker.screen.enabled and _end <= 0.0:
		_wait_for_me(true)
	if what != NOTIFICATION_PREDELETE:
		return
	for n: Variant in [lane, far, rain, wet, fog, flood, shore, isle, ashore, storm, stopped, cover, walker, sound, steps, patter, folk, layer, feel, shelters, clothes, hall, arms, crates, trunks, tosses, guns, _thunder, _wind]:
		if is_instance_valid(n) and n.get_parent() == null:
			_let_go(n)


## A part that never came into the picture, and the lamps and sounds it had made for itself, and what those had made.
func _let_go(n: Node, met := {}) -> void:
	met[n] = true
	for p: Dictionary in n.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var its: Variant = n.get(p.name)
		if is_instance_valid(its) and its is Node and its != self and its != n and its.get_parent() == null and not its.is_inside_tree() and not met.has(its):
			_let_go(its, met)
	n.free()


func _ready() -> void:
	name = "Survive"
	KvShaders.warm()
	if online:
		_ask()
		return
	_ready_alone()


func _ready_alone() -> void:
	if level == 0:
		level = KvStory.kept().level
	seed_ = randi() if seed_ == 1 else seed_
	if not KvMatch.wanted.is_empty():
		room = KvMatchNight.of(self, KvMatch.wanted)
		KvMatch.wanted = {}
		room.before()
		add_child(room)
	ground = KvGround.at_level(level)
	rules.begin(level, seed_, KvShelters.houses(ground))
	_world()
	walker.look.become(KvStory.kept().who)   # the one you chose at home (D-1851)
	KvWorn.prepare(walker.look)
	walker.look.looks = KvPurse.kept().worn()      # and what your guns wear
	KvTakedown.worn = walker.look.looks
	walker.look.wear(KvWardrobe.laden(wear))
	if room:
		room.dress()
		room.add("me", 0, false)
	else:
		rules.add("me")
	var n := room.many() - 1 if room else int(KvSurvive.of_level(level).people) - 1
	if level == 1 and room == null:
		n -= mini(2 * maxi(tries - 2, 0), 6)      # help for those who need it, never said
	for i in n:
		_somebody(i)
	_listen()
	if opening_wanted and level == 1 and room == null:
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


func _listen() -> void:
	KvWarm.soon(lane.plan)
	rules.wave.connect(_wave)
	rules.went_down.connect(func(who: String) -> void: deeds.went_down(rules.t, who))      # before the night ends because of it
	rules.went_out.connect(func(who: String) -> void: deeds.went_out(rules.t, who))
	struck.connect(func(who: String, by: String, how: Dictionary) -> void: deeds.hit(rules.t, who, by, how, _with(by)))
	rules.went_down.connect(_went_down)
	rules.went_out.connect(_went_out)
	rules.came_in.connect(func(who: String, _n: int) -> void:
		if who == "me":
			Haptics.buzz(120, 0.9))
	shelters.ruins.knock.connect(_shake)
	hall.look.slammed.connect(func() -> void: _shake(1.0, hall.fire_at()))
	shelters.broke.connect(lane.doors.burst)
	shelters.broke.connect(func(id: String) -> void:
		if KvShelters.at(walker.body.global_position) == id:
			if link == null:
				rules.hurt("me", 8.0)
			feel.hit(Vector2(0, -1)))


## Something heavy came down or fell shut: the ground tells you, weaker with every metre.
func _shake(hard: float, at: Vector3) -> void:
	var near := hard * (1.0 - clampf(walker.body.global_position.distance_to(at) / 22.0, 0.0, 1.0))
	if near > 0.08:
		Haptics.buzz(int(25 + 90 * near), near)


# ---------------------------------------------------------------- a shared night

## Knocks at the server. No answer in time, or a night that is too far on: you play your own, and ask again after it. Your
## own night is never taken away from you in the middle.
func _ask() -> void:
	link = KvSurviveLink.new()
	link.night = self
	link.walker = walker
	link.began.connect(_shared)
	link.later.connect(_later)
	link.soon.connect(func() -> void:
		if _shares:
			again()
		elif link:                             # you were waiting for this one
			link.here_i_am())
	link.lost.connect(again)
	add_child(link)
	_dark = ColorRect.new()                    # closed eyes, and the rain
	_dark.color = Color.BLACK
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	var top := CanvasLayer.new()
	top.layer = 50
	top.add_child(_dark)
	add_child(top)
	_answer_by(TOGETHER_S if KvMatch.together else ANSWER_S)


func _answer_by(seconds: float) -> void:
	_asked += 1
	var mine := _asked
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if mine == _asked:
			_alone_for_now())


func _later(seconds: float) -> void:
	if _shares:                                # you're out of this one, or it ended while the line was gone
		again()
	elif seconds <= WAITS_S or KvMatch.together and seconds < 120.0:
		_answer_by(seconds + ANSWER_S)
	else:
		_alone_for_now()


func _alone_for_now() -> void:
	if not rules.people.is_empty() or _shares or link == null:
		return
	link.alone()
	link.queue_free()
	link = null
	if KvMatch.together:                     # no night of your own instead of the friends': back into the room
		KvMatch.go_home()
		KvHomeFace.opens = "room"
		get_tree().change_scene_to_file.call_deferred(KvFireside.SCENE)
		return
	_light()
	_ready_alone()


func _light() -> void:
	if _dark:
		_dark.get_parent().queue_free()
		_dark = null


func _shared(e: Dictionary) -> void:
	if _shares:
		if int(e.seed) == seed_ and int(e.n) == _num:
			_catch_up(e)                         # the line was gone and is back: what changed meanwhile
		else:
			again()                              # another night already
		return
	_num = int(e.n)
	_light()
	_shares = true
	level = int(e.level)
	seed_ = int(e.seed)
	if e.get("room") is Dictionary:
		room = KvMatchNight.following(self, e.room)
		room.before()
		level = int(e.level)
		add_child(room)
	rules.follows = true
	ground = KvGround.at_level(level)
	rules.begin(level, seed_, KvShelters.houses(ground))
	clothes.told = true
	arms._set = true
	crates._set = true
	_world()
	for d: Dictionary in e.coats:
		_put_coat(d)
	for d: Dictionary in e.arms:
		_put_arm(d)
	var none := RandomNumberGenerator.new()
	for c: Dictionary in e.crates:
		var mine := crates.put(c.where, none)
		mine.coat = ""                       # what is in it nobody knows before it's open
		mine.arm = ""
		if c.open:
			mine.holds = c.get("holds", [])
			crates.open(mine, "")
			if not c.bandage:
				crates.bandage(mine)
	rules.add("me")
	for p: Dictionary in e.people:
		var id: String = link.id_of(int(p.n))
		if id == "me":
			walker.look.become(KvSurvivor.BODIES[int(p.n) % KvSurvivor.BODIES.size()])
			KvWorn.prepare(walker.look)
			walker.look.wear(KvWardrobe.laden(wear))      # a new body brings a coat of its own
		else:
			_peer(int(p.n), bool(p.real))
	if room:
		room.hear_all(e.room, link.id_of)
		room.dress()
	for p: Dictionary in e.people:
		_is_so(link.id_of(int(p.n)), p)
	rules.t = float(e.t)
	rules.taken = int(e.taken)
	for d: Dictionary in e.trunks:
		_put_trunk(d)
	_listen()
	if room:
		room.hear(e.room.score, link.id_of)
	_wake_at = e.at
	_lie_down()
	walker.eye.yaw = float(e.yaw)
	if room and room.m.fights():
		walker.place(e.at, float(e.yaw))


func _catch_up(e: Dictionary) -> void:
	if room and e.get("room") is Dictionary:
		room.hear(e.room.score, link.id_of)
	for p: Dictionary in e.people:
		_is_so(link.id_of(int(p.n)), p)
	for i in e.coats.size():
		if i >= clothes.hang.size():
			_put_coat(e.coats[i])
		elif not e.coats[i].free:
			clothes.take(clothes.hang[i], "")
	for i in e.arms.size():
		if i >= arms.lies.size():
			_put_arm(e.arms[i])
		elif not e.arms[i].free:
			arms.take(arms.lies[i], "")
	for id_: String in e.get("dark", []):
		lane.lights.put_out(id_, Vector3.ZERO, true)
	for i in e.trunks.size():
		if i >= trunks.all.size():
			_put_trunk(e.trunks[i])
		elif e.trunks[i].open:
			trunks.open(trunks.all[i], "")
	for i in e.crates.size():
		if i >= crates.all.size():           # one the sea brought meanwhile
			var late := crates.put(e.crates[i].where, RandomNumberGenerator.new())
			late.coat = ""
			late.arm = ""
		if e.crates[i].open:
			crates.all[i].holds = e.crates[i].get("holds", [])
			crates.open(crates.all[i], "")
	rules.t = float(e.t)
	if rules.people.me.state == "up":
		walker.place(e.at, walker.eye.yaw)


func _put_coat(d: Dictionary) -> void:
	var mine := clothes.put(d.kind, d.at, d.turn, d.lying)
	if not d.get("free", true):
		clothes.take(mine, "")


func _put_trunk(d: Dictionary) -> void:
	var mine := trunks.put(d.at, float(d.turn), {}, str(d.look))
	_is_gone(link.id_of(int(d.n)))
	if d.open:
		mine.holds = d.holds
		trunks.open(mine, "")
		if not d.bandage:
			trunks.bandage(mine)


func _put_arm(d: Dictionary) -> void:
	var mine := arms.put(d.kind, d.where, int(d.get("x", 0)))
	mine.rounds = int(d.r)
	mine.spare = int(d.s)
	if not d.get("free", true):
		arms.take(mine, "")


func _peer(n: int, is_real: bool) -> void:
	var s := KvPeer.new()
	s.id = "p%d" % n
	s.num = n
	s.real = is_real
	s.who = KvSurvivor.BODIES[n % KvSurvivor.BODIES.size()]
	s.night = self
	s.ways = walker.ways
	add_child(s)
	others[s.id] = s
	rules.add(s.id, "", not is_real)
	s.begin(n, seed_, Vector3(0, -90, 0))
	s.fists = KvFists.new()
	s.fists.owner = s.id
	s.fists.look = s.look
	s.fists.others = func() -> Array: return []      # their blows hit nobody here
	steps.listen(s.id, s.look, s.limbs)


## Everything about one person at once: clothes, hands, state.
func _is_so(id: String, p: Dictionary) -> void:
	_wears_now(id, str(p.wear))
	if _dresses(id, p) or fists_of(id).arm != str(p.arm):
		_take_in_hand(id, str(p.arm), int(p.r), int(p.s), int(p.get("x", 0)))
	_carries(id, p)
	rules.told(id, str(p.state))


## Before they take it: how it looks in their hands. True: another look than the one they hold now.
func _dresses(id: String, p: Dictionary) -> bool:
	if id == "me" or not p.get("l") is Array or p.l.size() < 3:      # your own you know best
		return false
	(others[id].look as KvBody).set_over(KvSet.clean(str(p.l[3])) if p.l.size() > 3 else "")
	return dress_from(others[id].look.looks, p)


static func dress_from(looks: Dictionary, p: Dictionary) -> bool:
	var hand := str(p.get("arm", p.get("what", "")))
	var was := str(looks.get(hand, ""))
	var two: Array = p.get("slung", [{}, {}])
	for q: Array in [[str(two[0].get("kind", "")), p.l[1]], [str(two[1].get("kind", "")), p.l[2]], [hand, p.l[0]]]:
		looks.erase(q[0])
		if str(q[1]) != "":
			looks[q[0]] = str(q[1])
	return was != str(looks.get(hand, ""))


func _carries(id: String, p: Dictionary) -> void:
	var f := fists_of(id)
	f.place = clampi(int(p.get("place", 0)), 0, 1)
	var two: Array = p.get("slung", [{}, {}])
	for i in 2:
		if str(f.slung[i].get("kind", "")) != str(two[i].get("kind", "")) or int(f.slung[i].get("x", 0)) != int(two[i].get("x", 0)):
			f.sling(i, two[i])
		f.slung[i] = two[i]
	f.pockets = p.get("pockets", {})


func _wears_now(id: String, kind: String) -> void:
	if id == "me":
		if kind != wear:
			_wear(kind)
			_hand_s = 0.7
			feel.sound("whoosh", -4.0)
	elif others.has(id):
		others[id].wear = kind
		others[id].look.wear(KvWardrobe.laden(kind))


## Your own numbers, 15 times a second.
func told_now(s: Dictionary) -> void:
	var gap: float = s.t - rules.t
	rules.t += gap if absf(gap) > 0.5 else gap * 0.1
	var me: KvSurvive.Person = rules.people.me
	me.life = s.life
	me.down_s = s.down_s
	if me.state != s.state:
		rules.told("me", s.state)
	walker.needs.heard(s.warmth, s.wet)
	var g := fists.gun
	if g and g.loading == "" and (g.rounds != s.rounds or g.spare != s.spare):
		_rounds_off += 1
		if _rounds_off > 9:                  # more than half a second, so it isn't just on its way
			g.rounds = s.rounds
			g.spare = s.spare
	else:
		_rounds_off = 0


## Something happened.
func told(x: Dictionary) -> void:
	var id: String = link.id_of(int(x.n)) if x.has("n") else ""
	if id != "" and id != "me" and not others.has(id):
		return
	match str(x.get("k", "")):
		"state":
			var p_: KvSurvive.Person = rules.people[id]
			if x.has("with"):
				p_.by = link.id_of(int(x.by)) if int(x.by) >= 0 else ""
				p_.with = str(x.with)
				p_.head = bool(x.head)
			rules.told(id, str(x.s))
		"trunk": _put_trunk(x.d)
		"picked":
			for c: Dictionary in crates.all + trunks.all:
				if c.id == x.id and not KvSupplies.take(c, str(x.what)) and str(x.what) == "wrap":
					(trunks if str(c.id).begins_with("trunk/") else crates).bandage(c)
		"toss": flies(id, str(x.what), x.from, x.v)
		"burst": burst_seen(str(x.what), x.at)
		"opened":
			var t_ := trunks.of(str(x.id))
			if t_:
				t_.holds = x.get("h", [])
				trunks.open(t_, id)
		"roll":
			var t_ := trunks.of(str(x.id))
			if t_:
				trunks.bandage(t_)
		"closed": rules.told_closed(link.id_of(int(str(x.winner).trim_prefix("p"))) if str(x.winner) != "" else "")
		"real":
			if id != "me":
				others[id].real = true
		"gone":
			for d: Dictionary in clothes.hang + arms.lies:
				if d.id == x.id:
					(clothes if str(x.id).begins_with("coat") else arms).take(d, "")
		"coat": _put_coat(x.d)
		"arm": _put_arm(x.d)
		"crate":
			for c: Dictionary in crates.all:
				if c.id == x.id:
					c.holds = x.get("h", [])
					crates.open(c, id)
		"wrap":
			for c: Dictionary in crates.all:
				if c.id == x.id:
					crates.bandage(c)
		"wears": _wears_now(id, str(x.what))
		"holds":
			var f := fists_of(id)
			if f.arm != "" and str(x.what) == "" and f.gun == null and id != "me" and look_near(id):
				_broke(f.arm, id)
			var other := _dresses(id, x)
			if f.arm == str(x.what) and f.gun and not other:
				f.gun.spare = int(x.s)
				_put_on(f, int(x.get("x", 0)))
			else:
				_take_in_hand(id, str(x.what), int(x.r), int(x.s), int(x.get("x", 0)))
				if id == "me":
					Haptics.buzz(40, 0.4)
					feel.sound("wood" if KvArms.wooden(f.arm) else "whoosh", -12.0)
			_carries(id, x)
		"blow":
			if id != "me":
				others[id].fists.blow(bool(x.heavy))
				if link.id_of(int(x.foe)) == "me" and _foe == "":
					_foe = id
					_foe_s = 4.0
		"slip":
			if id != "me":
				others[id].fists.slip(float(x.side))
		"shot": _shot_seen(id, x)
		"lamp":
			lane.lights.put_out(str(x.id), x.way)
		"score":
			if room:
				room.hear(x, link.id_of)
		"stand":
			if room:
				room.stood(id, x.get("at", Vector3.ZERO), float(x.get("yaw", 0.0)))
		"hit": _hit_told(id, link.id_of(int(x.by)), x)


func look_near(id: String) -> bool:
	return id == "me" or others[id].look.visible


func _shot_seen(id: String, x: Dictionary) -> void:
	if id == "me":                           # you saw your own when your finger moved
		return
	_on_map(where(id), KvGuns.HEARD)
	var o: KvSurvivor = others[id]
	var g := o.fists.gun
	if g:
		g.knocked()
		g.up = maxf(g.up, 0.7)
		g._up_s = KvGun.RAISED_S
		g._bolted = false
		g._wait = float(g.numbers().every)
		g._turned += TAU / float(g.holds())
	var mouth := g.muzzle() if g and o.look.visible else Vector3.INF
	var from: Vector3 = mouth if mouth.is_finite() else x.from + x.way * 0.55
	for i in x.hits.size():
		var h: Array = x.hits[i]
		var hit := {"at": h[0], "normal": h[1], "wall": h[2], "who": "", "far": from.distance_to(h[0])}
		if i == 0:
			guns.fire(str(x.kind), from, x.way, hit, walker.eye.global_position, o.look.living(), id, 0.0, _mouth_of.bind(g) if g else Callable())
			if g:
				_after_shot(id, g)
		else:
			guns.pellet(hit)
	if room and room.visit:
		room.visit.seen(str(x.kind), x.from, x.way, x.hits.map(func(h: Array) -> Dictionary: return {"at": h[0], "wall": h[2], "far": x.from.distance_to(h[0])}))


func _hit_told(who: String, by: String, x: Dictionary) -> void:
	struck.emit(who, by, x)
	var way: Vector3 = x.way
	if x.how == "air":
		if by != "me":
			fists_of(by).miss()
		else:
			fists.miss()
		if who == "me" or by == "me":
			feel.sound("whoosh", 0.0)
			Haptics.buzz(20, 0.3)
	elif x.how == "blast":
		blown(who, way, clampf(float(x.hurt) / 130.0, 0.1, 1.0))
		_feel_hit(who, float(x.hurt), way, true, by, false)
	elif x.how == "shot":
		_shot(who, float(x.hurt), way, {"at": where(who) + Vector3.UP * 1.2 if others.has(who) else x.at, "part": x.part}, by)
	else:
		if x.heavy and not x.guard:
			fists_of(who).stop()
		if by == "me":
			_foe = who
			_foe_s = 4.0
		elif who == "me":
			_foe = by if _foe == "" else _foe
			_foe_s = 4.0
		_feel_hit(who, float(x.hurt), way, bool(x.heavy), by, x.how == "wood")


func _world() -> void:
	add_child(_sky())
	lane.dressed = true
	lane.quarter = ground.quarter
	lane.last = ground.last
	rain.level = [KvRain.Level.LOW, KvRain.Level.MIDDLE, KvRain.Level.HIGH][clampi(Graphics.tier, 0, 2)]
	lane.planned.connect(rain.ahead, CONNECT_ONE_SHOT)
	add_child(lane)
	far.quarter = ground.quarter
	add_child(far)
	rain.setup(lane.plan)
	add_child(rain)
	wet.setup(lane.plan, rain.lamps)
	shore.setup(lane, far)
	add_child(shore)
	isle.setup(shore, far, KvGroundPlan.wanted)
	add_child(isle)
	steps.rooms = isle.rooms
	ashore.setup(lane.quarter)
	add_child(ashore)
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
	flood.stand_at(KvNightKind.sky(level, "search", SKY)[5])      # a flood night begins in the water
	_now[5] = flood.level
	storm.setup(lane, rain, wet, far, flood)
	add_child(storm)
	cover.setup(lane, storm)
	add_child(cover)
	cover.rain(0.75)
	ashore.rain(0.75)
	guns.cover = cover
	guns.lamps = lane.lights                 # a bullet puts them out (K-36)
	lane.lights.decides = link == null       # in a shared night the server says which
	lane.lights.shot_out.connect(func(id: String, _at: Vector3) -> void: mind.out[id] = true)
	cover.panes.falls.connect(func(at: Transform3D, _s: Vector2, _w: Vector3) -> void: _clatters(at.origin))
	stopped.setup(lane, rain)
	stopped.sky(_air, _moon)
	add_child(stopped)
	stopped.new_night(seed_, stopped_many(level))
	if link == null:
		mind.begin(stopped.people, lane.plan)
		stopped.where = mind.where
	add_child(folk)
	walker.position = WAKE
	add_child(walker)
	walker.ways = KvWays.of(lane.plan)
	var kept := ConfigFile.new()
	walker.eye.first_person = kept.load(SAVE) == OK and bool(kept.get_value("eye", "own", false))
	walker.view_chosen.connect(_keep_view)
	walker.body.came_down.connect(_came_down)
	KvWorn.prepare(walker.look)               # you have nothing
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
	walker.screen.bag.asks.connect(_bag_wants)
	walker.screen.flicked.connect(_flick)
	walker.screen.fire_pressed.connect(_trigger)
	walker.screen.fire_let_go.connect(_trigger_up)
	walker.screen.aim_pressed.connect(func() -> void:
		if fists.gun:
			fists.gun.aiming = not fists.gun.aiming
			if link:
				link.aim(fists.gun.aiming))
	walker.screen.load_pressed.connect(func() -> void:
		if fists.gun and fists.gun.reload() and link:
			link.load_up())
	walker.screen.toss_wanted.connect(_toss_mine)
	walker.screen.mode_pressed.connect(func() -> void:      # only your finger knows: over the net every shot goes by itself
		if fists.gun and fists.gun.numbers().has("one"):
			fists.gun.single = not fists.gun.single
			feel.sound("click", -14.0))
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
	if lane.port_far:
		lane.port_far.also(shelters)
	clothes.plan = lane.plan
	clothes.seed_ = seed_
	clothes.people = int(KvSurvive.of_level(level).people)
	arms.people = clothes.people
	arms.seed_ = seed_
	arms.level = level
	arms.plan = lane.plan
	crates.plan = lane.plan
	crates.people = clothes.people
	crates.seed_ = seed_
	crates.arms = arms
	crates.clothes = clothes
	crates.opened.connect(_heard)
	add_child(guns)
	KvGuns.warm()
	_warm_looks()
	trunks.arms = arms
	trunks.clothes = clothes
	add_child(trunks)
	tosses.over.connect(_bursts)
	add_child(tosses)
	KvTrunks.halves()
	add_child(crates)                        # before the sticks: those keep away from them
	add_child(arms)
	add_child(clothes)
	storm.pulls_at(clothes.hang)
	hall.plan = lane.plan
	hall.rules = rules
	add_child(hall)
	_new_here()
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
	var before := CanvasLayer.new()          # under the buttons and signs
	before.layer = 0
	add_child(before)
	glass = KvGlass.new()
	before.add_child(glass)
	fists.owner = "me"
	fists.look = walker.look
	fists.others = _targets_of.bind("me")
	fists.landed.connect(_hit.bind("me"))
	fists.broke.connect(_broke.bind("me"))
	fists.swung.connect(func(_h: bool) -> void: feel.sound("whoosh", -8.0))
	_thunder.bus = KvSound.RAIN
	_thunder.stream = KvEdge.make_thunder()
	add_child(_thunder)
	_wind.bus = KvSound.RAIN
	_wind.stream = make_wind()
	_wind.volume_db = -60.0
	add_child(_wind)
	_wind.play()
	EventBus.back_requested.connect(_back)
	walker.screen.process_mode = Node.PROCESS_MODE_ALWAYS
	walker.screen.arranged.connect(_wait_for_me.bind(false))
	walker.screen.wheel_pressed.connect(_settings.bind(true))
	walker.screen.map_pressed.connect(_map.bind(true))
	_voices()
	walker.screen.chart.use(KvChart.land_of(lane.plan.quarter))
	KvPrefs.paint(_air)
	walker.screen.leaves.connect(_leave)


## How many of the Stopped stand in the lane: twelve in the first night, all twenty from the fifth on.
static func stopped_many(n: int) -> int:
	return 14 if n == 25 else mini(10 + 2 * n, 20)      # there six more sit in the wreck


## Android's own back: the night waits (a shared one can't), and every button can be moved. Once more: on it goes.
func _back() -> void:
	var s := walker.screen
	if room and room.tally.shows_table():
		room.leave()
	elif big_map != null:
		_map(false)
	elif set_page != null:
		_settings(false)
	elif not s.arranging and (not s.enabled or _end > 0.0 or opening != null and opening.is_on()):
		_leave()                                 # a film, or it's over: out
	else:
		if s.arranging:
			_wait_for_me(false)
		else:
			_settings(true)


## The settings, in the middle of a night: alone the night waits, a shared one goes on behind them.
func _settings(on: bool) -> void:
	if on and set_page == null:
		walker.screen.let_go()
		walker.screen.enabled = false
		set_page = KvSettings.new()
		set_page.in_night = true
		set_page.own_eyes = walker.eye.first_person
		set_page.places = walker.screen.places
		set_page.closed.connect(_settings.bind(false))
		set_page.leaves.connect(_leave)
		set_page.changed.connect(func() -> void:
			KvPrefs.paint(_air)
			walker.eye.as_liked()
			_ear_as_liked()
			walker.screen.changes.emit(1.0))
		set_page.view_wanted.connect(func() -> void:
			walker.screen.view_pressed.emit()
			set_page.own_eyes = walker.eye.first_person)
		set_page.arrange.connect(func() -> void:
			_settings(false)
			_wait_for_me(true))
		var over := CanvasLayer.new()
		over.layer = 20
		over.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(over)
		over.add_child(set_page)
	elif not on and set_page:
		set_page.get_parent().queue_free()
		set_page = null
		walker.screen.enabled = _end <= 0.0         # a shared night may have ended behind them
		walker.screen.mirrored = bool(Settings.get_value("hud", "kv_left"))
	if link == null or not link.on:
		get_tree().paused = on


## The large map. The night goes on, for you too: who was running by itself runs on.
func _map(on: bool) -> void:
	var s := walker.screen
	if on and big_map == null and s.enabled and _end <= 0.0:
		var runs := s.runs_on
		s.let_go()
		s.enabled = false
		if runs:
			s.runs_on = true
			s.move = Vector2(0, 1)
			s.sprinting = true
		big_map = KvMap.new()
		big_map.chart.land = s.chart.land
		big_map.facts = s.chart.facts
		big_map.island = KvSigns.tr_s(str(KvSurvive.of_level(level).land))
		big_map.closed.connect(_map.bind(false))
		var over := CanvasLayer.new()
		over.layer = 19
		add_child(over)
		over.add_child(big_map)
	elif not on and big_map:
		big_map.get_parent().queue_free()
		big_map = null
		s.enabled = _end <= 0.0 and not walker.hold_eye
		if not s.runs_on or not s.enabled:
			s.let_go()


## What you know: where you are, which lamps burn, who is with you, what you heard, the weather.
func _knows_map(dt: float) -> void:
	if room and (room.visit or room.m.hard()):      # a map of one hall helps nobody
		return
	var f := walker.screen.chart.facts
	if _awake < LYING_S or not rules.people.has("me") or _end > 0.0:
		f.erase("at")
		return
	f.at = walker.body.global_position
	f.yaw = walker.eye.yaw + PI
	f.storm = move_toward(float(f.get("storm", 0.0)), {"search": 0.12, "first": 0.45, "second": 0.65, "still": 0.0, "storm": 1.0}.get(rules.phase, 0.5), dt * 0.2)
	var lamps := []
	for id: String in rules.shelters:
		var p: Vector2 = KvShelters.of(id)[5]
		var s: KvSurvive.Shelter = rules.shelters[id]
		lamps.append([Vector2(p.x, -p.y), 1.0 if s.stands else 0.0, s.signs > 0])
	f.lamps = lamps
	var team: String = rules.people.me.team
	f.mates = others.values().filter(func(o: KvSurvivor) -> bool: return rules.people.has(o.id) and rules.people[o.id].team == team and rules.people[o.id].state in ["up", "down"]).map(func(o: KvSurvivor) -> Array: return [o.at(), o.facing])
	for h: Array in _heard_on_map:
		h[2] -= dt
	_heard_on_map = _heard_on_map.filter(func(h: Array) -> bool: return h[2] > 0.0)
	f.heard = _heard_on_map


## Something loud: a ring on the map, wider when it was far away. `far`: how far one hears it.
func _on_map(at: Vector3, far: float) -> void:
	var d := at.distance_to(walker.body.global_position)
	if d > far or d < 4.0:
		return
	var sure := 2.0 + d * 0.10
	var by := Vector2.from_angle(at.x * 7.1 + at.z * 3.7) * sure * 0.6      # its middle isn't the place
	for h: Array in _heard_on_map:
		if h[0].distance_to(Vector2(at.x, at.z)) < sure * 1.6:
			h[2] = KvChart.HEARD_S
			return
	if _heard_on_map.size() < 8:
		_heard_on_map.append([Vector2(at.x, at.z) + by, sure, KvChart.HEARD_S])


func _wait_for_me(on: bool) -> void:
	walker.screen.arranging = on
	if link == null or not link.on:
		get_tree().paused = on


const EARLY_S := 20.0                    ## s: who leaves before that has not begun


func _leave() -> void:
	if room:
		room.leave()
		return
	if rules.people.has("me") and rules.t > EARLY_S:
		_walked_out = rules.people.me.state == "up"
		write_down(rules.people.me.state == "in")
	walker.screen.arranging = false
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred(KvFireside.SCENE)


func _exit_tree() -> void:
	KvFog.tell({"rime": 0.0})
	KvBody.still = false


func _somebody(i: int) -> void:
	var s := KvSurvivor.new()
	s.id = "p%d" % i
	s.who = KvSurvivor.BODIES[i % KvSurvivor.BODIES.size()]
	s.night = self
	s.ways = walker.ways
	add_child(s)
	others[s.id] = s
	if room:
		room.add(s.id, i if room.serves else i + 1, true)
	else:
		rules.add(s.id, "", true)
	var m: Vector2 = ground.wakes[(i * 5 + absi(seed_)) % ground.wakes.size()] + Vector2(1.3, 0.0) * float(i / ground.wakes.size())
	s.begin(i, seed_, KvShelters.world(m, lane.plan) + Vector3(0, 0.05, 0))
	s.fists = KvFists.new()
	s.fists.owner = s.id
	s.fists.look = s.look
	s.fists.others = _targets_of.bind(s.id)
	s.fists.landed.connect(_hit.bind(s.id))
	s.fists.broke.connect(_broke.bind(s.id))
	steps.listen(s.id, s.look, s.limbs)


# ---------------------------------------------------------------- asked by the others

func still() -> bool:
	return rules.phase == "still" or opening != null and opening.still()


## [[id, position, wears]] of all who stand.
func everybody() -> Array:
	var out := [["me", walker.body.global_position, wear]] if rules.people.has("me") and rules.people.me.state == "up" else []
	for id: String in others:
		if rules.people[id].state == "up":
			out.append([id, others[id].at(), others[id].wear])
	return out


## Somebody with a phone in their hand, not a computer.
func real(id: String) -> bool:
	return id == "me" or others.has(id) and others[id].real


func _targets_of(who: String) -> Array:
	return foes_of(who) + _pale()


## Everybody who stands and isn't in this one's team (all, where friends can hurt each other: a blow goes where it goes).
func foes_of(who: String) -> Array:
	return everybody().filter(func(o: Array) -> bool: return not mates(who, o[0]))


var _hiding: KvHiding


## Low things to get behind in a fight.
func hiding() -> KvHiding:
	if _hiding == null:
		_hiding = KvWarm.got("hiding", KvHiding.new.bind(lane.plan))
		if lane.plan.wide:
			_hiding.also(KvLandCover.hiding())              # the open land's stones, salt, boats (K-66)
		if rock != null:
			_hiding.moving = func() -> Array: return KvTooth.low_things(rock.body.global_position) if rock.ready_() else []
	return _hiding


func mates(a: String, b: String) -> bool:
	return room != null and room.m.mates(a, b)


## The Stopped that walk, as somebody a blow or a shot can meet: "s/<number>".
func _pale() -> Array:
	var out := []
	for i in mind.all.size():
		if mind.all[i].awake:
			out.append(["s/%d" % i, mind.where(i).at])
	return out


## The nearest of the Stopped that walk, or INF. A phone in a shared night knows it from the server.
func _pale_near(at: Vector3, far_: float) -> Vector3:
	var best := Vector3.INF
	if not rules.haunted():
		return best
	for p: Vector3 in (_pale().map(func(o: Array) -> Vector3: return o[1]) if link == null else stopped.walking()):
		if p.distance_to(at) < far_:
			far_ = p.distance_to(at)
			best = p
	return best


## Nobody walks through them.
func _pale_elbows() -> void:
	for p: Array in everybody():
		if link == null and real(p[0]) and p[0] != "me":
			continue                             # a phone far away decides its own steps
		var cold := _pale_near(p[1], 0.6)
		var b: PlayerBody = walker.body if p[0] == "me" else others[p[0]].body
		if cold.is_finite() and not b.is_climbing():
			var d: Vector3 = (p[1] - cold) * Vector3(1, 0, 1)
			b.velocity += (d.normalized() if d.length() > 0.01 else Vector3.RIGHT) * minf((0.6 - d.length()) * 7.0, 1.6)


## The great storm: they hear, they come, and their hands take warmth first and life then. Only where the night is decided.
func _haunt(dt: float) -> void:
	if not rules.haunted():
		return
	var list := []
	for p: Array in everybody():
		var b: PlayerBody = walker.body if p[0] == "me" else others[p[0]].body
		var needs: KvNeeds = walker.needs if p[0] == "me" else others[p[0]].needs
		list.append({"id": p[0], "at": p[1], "speed": b.horizontal_speed(), "low": b.stance > 0, "warmth": needs.warmth,
			"out": absf(p[1].z) < 1.6 and p[1].x < 100.0 and rules.people[p[0]].state == "up" and not hall.inside(p[1]),
			"aboard": rock != null and rock.ready_() and rules.people[p[0]].state == "up" and KvRock.aboard(p[1] - rock.body.position, rock.since())})
	var hands := mind.step(dt, rules.walk_s(), list)
	for id: String in hands:
		var needs: KvNeeds = walker.needs if id == "me" else others[id].needs
		if needs.warmth > 0.0:
			needs.warmth = maxf(needs.warmth - KvStoppedMind.TAKES_WARMTH * hands[id] * dt, 0.0)
		else:
			rules.hurt(id, KvStoppedMind.TAKES_LIFE * hands[id] * dt, "", "pale")


func where(id: String) -> Vector3:
	return walker.body.global_position if id == "me" else others[id].at()


func inside(shelter: String, but: String) -> int:
	return others.values().filter(func(o: KvSurvivor) -> bool: return o.id != but and o.want == "shelter" and o.goal == shelter).size() + (1 if KvShelters.at(walker.body.global_position) == shelter else 0)


## A free spot in there, for somebody.
func place_in(shelter: String, who: String) -> Vector2:
	var all_ := _places_of(shelter)
	return all_[inside(shelter, who) % all_.size()]


var _places := {}                        ## shelter → [where one can sit, the best first]


## The nearest places around a shelter's middle where one can really stand. On a blind grid some lay in a wall or on a stair, and whoever
## was sent there pushed against it for ever.
func _places_of(shelter: String) -> Array:
	if _places.has(shelter):
		return _places[shelter]
	var at: Vector2 = KvShelters.of(shelter)[5]
	var in_ := signf(at.y)
	var out := [at]
	var far := []
	for i in range(-9, 10):
		for j in range(-9, 10):
			if i != 0 or j != 0:
				var q := at + Vector2(0.55 * i, 0.5 * j)
				far.append([at.distance_to(q) + (0.0 if j * in_ >= 0.0 else 0.6), q])      # rather deeper in than back at the door
	far.sort()
	var town := KvTowns.of(at.x, -at.y) if ground.wide else {}
	for f: Array in far:
		var free := town.is_empty() and not KvRooms.open(at)
		for from: Vector2 in out:                # seen from the middle, or from another place round a corner
			if not town.is_empty():
				free = free or KvTowns.clear(KvTowns._own(town, from), KvTowns._own(town, f[1]), town.kind)
			elif not free:
				free = KvRooms.open(f[1]) and KvRooms.straight(from, f[1])
			if free or out.size() >= 16:
				break
		if free and out.size() < 16:
			out.append(f[1])
	_places[shelter] = out
	return out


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
		o.look.wear([])
		o.hands = 0.0
		o.want = ""
	wears.emit(from)
	return got


# ---------------------------------------------------------------- your hands

func _wear(kind: String) -> void:
	wear = kind
	walker.needs.coat = KvClothes.KEEPS[kind]
	walker.look.wear(KvWardrobe.laden(kind))


func _options() -> Array:
	var p: KvSurvive.Person = rules.people.me
	if _awake < LYING_S or p.state != "up" or _hand_s > 0.0:
		return []
	if room and room.visit:
		return room.visit.options()
	var out := clothes.options(wear)
	out.append_array(arms.options(fists.arm if fists.gun == null or not fists.gun.empty() else ""))
	out.append_array(crates.options(p.life, fists.room))
	out.append_array(trunks.options(p.life, fists.room))
	var me := walker.body.global_position
	for id: String in others:
		var o: KvSurvivor = others[id]
		var q: KvSurvive.Person = rules.people[id]
		var gap := o.at().distance_to(me)
		if gap > 2.6 + fists.more() or q.state in ["out", "in"]:
			continue
		var chest := o.at() + Vector3.UP
		if q.state == "down" and mates("me", id):
			out.append({"id": "lift/" + id, "at": o.at() + Vector3.UP * 0.3, "verb": "people", "reach": 1.9, "hold": KvSurvive.LIFT_S, "first": 3})
			continue
		if mates("me", id):
			continue
		if (q.state == "down" or o.hands > 0.0) and KvClothes.better(o.wear, wear):
			out.append({"id": "strip/" + id, "at": chest, "verb": "coat", "reach": 1.9, "hold": 0.8, "first": 2})
		elif q.state == "up" and o.hands <= 0.0 and not still():      # nobody can be hurt while time stands
			out.append({"id": "hit/" + id, "at": chest, "verb": "fight" if fists.arm == "" or fists.gun != null else "stick" if KvArms.wooden(fists.arm) else "knife", "reach": 2.3 + fists.more(), "hold": 0.34, "tap": true, "flick": true, "first": 2 if o.foe == "me" and o.angry_s > 0.0 else 0})
	return out


func _done(o: Dictionary) -> void:
	var id := str(o.id)
	if id.begins_with("hall/"):
		room.visit.take("me", id)
		if link == null:
			_hand_s = 0.4
			feel.sound("whoosh", -12.0)
			Haptics.buzz(40, 0.4)
	if link and not id.begins_with("hit/"):  # a wish: it's yours when the server says so
		link.wish(id)
		_hand_s = 0.35
		Haptics.buzz(40, 0.5)
		return
	if id.begins_with("coat/"):
		_wear(clothes.take(o.piece, "me"))
		deeds.coats += 1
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
	elif id.begins_with("trunk/"):
		trunks.open(o.piece, "me")
		feel.sound("wood", -16.0)
		Haptics.buzz(40, 0.5)
	elif id.begins_with("wrap/") or id.begins_with("roll/"):
		if (crates if id.begins_with("wrap/") else trunks).bandage(o.piece):
			rules.heal("me", KvCrates.HEALS)
			feel.sound("whoosh", -10.0)
			Haptics.buzz(40, 0.4)
	elif id.begins_with("pick/"):
		if keep(o.piece, str(o.kind), "me"):
			_hand_s = 0.3
			feel.sound("whoosh", -14.0)
			Haptics.buzz(30, 0.3)
	elif id.begins_with("lift/"):
		rules.lift(id.get_slice("/", 1), KvSurvive.LIFT_S)
		Haptics.buzz(60, 0.6)
	elif id.begins_with("strip/"):
		_wear(take_coat(id.get_slice("/", 1), "me"))
		_hand_s = 0.7
		feel.sound("whoosh", -4.0)
	elif id.begins_with("hit/"):
		walker.glance(o.at, 0.15)
		_foe = id.get_slice("/", 1)
		_foe_s = 4.0
		if fists.blow(not o.get("quick", false)):
			deeds.blows += 1
			if link:
				link.blow(_foe, fists._heavy)


## Takes a thing up; what was in the hand before stays there.
func pick_up(d: Dictionary, who: String) -> void:
	var f := fists_of(who)
	if f.gun != null and f.arm == d.kind:    # the same gun once more: only its rounds
		f.gun.spare = mini(f.gun.spare + int(d.rounds) + int(d.spare), MOST_SPARE)
		_put_on(f, int(d.x))
		arms.take(d, who)
		holds.emit(who)
		return
	for i in 2:
		var b: Dictionary = f.slung[i]
		if KvGuns.is_gun(d.kind) and str(b.get("kind", "")) == d.kind:      # it hangs on the strap: its rounds go there
			b.spare = mini(int(b.spare) + int(d.rounds) + int(d.spare), MOST_SPARE)
			b.x = int(b.x) | int(d.x)
			f.sling(i, b)
			arms.take(d, who)
			holds.emit(who)
			return
	var gun_ := KvGuns.is_gun(d.kind)
	if f.arm != "" and f.gun == null and not gun_:       # a stick for a stick
		let_fall(who)
	else:
		var to := f.free_place()
		if to < 0:                           # both are taken: a stick goes first, else the one in the hand, else the first
			to = 0 if not KvGuns.is_gun(f.of(0).kind) else 1 if not KvGuns.is_gun(f.of(1).kind) else f.place
			place_falls(who, to)
		if f.arm != "":
			f.sling(f.place, f.packed())
		f.place = to
	_take_in_hand(who, arms.take(d, who), int(d.rounds), int(d.spare), int(d.x))
	holds.emit(who)


## Place 0 or 1 into the hand. Is it there already: put away, and the hands are empty.
func select(who: String, i: int) -> void:
	var f := fists_of(who)
	if f.of(i).is_empty():
		return
	var away := f.arm != "" and f.place == i
	if f.arm != "":
		f.sling(f.place, f.packed())
	if away:
		f.hold("")
	else:
		var d: Dictionary = f.slung[i]
		f.sling(i, {})
		f.place = i
		_take_in_hand(who, d.kind, int(d.rounds), int(d.spare), int(d.x))
		f.left = int(d.left)
		if f.gun:
			f.gun.single = bool(d.get("single", false))
	holds.emit(who)


func place_falls(who: String, i: int) -> void:
	var f := fists_of(who)
	if f.arm != "" and f.place == i:
		let_fall(who)
		return
	var b: Dictionary = f.slung[i]
	if b.is_empty():
		return
	var at := where(who)
	var d := arms.drop(b.kind, at + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)), at.y, int(b.x))
	d.rounds = int(b.rounds)
	d.spare = int(b.spare)
	f.sling(i, {})
	holds.emit(who)


## Out of a crate or a trunk into a pocket of the roll.
func keep(d: Dictionary, kind: String, who: String) -> bool:
	var f := fists_of(who)
	if not f.room(kind):
		return false
	if not KvSupplies.take(d, kind) and not (kind == "wrap" and (trunks if str(d.id).begins_with("trunk/") else crates).bandage(d)):
		return false
	f.put_in(kind)
	holds.emit(who)
	return true


func needs_of(who: String) -> KvNeeds:
	return walker.needs if who == "me" else others[who].needs


## Would it do any good now?
func helps(who: String, kind: String) -> bool:
	var k: Dictionary = KvSupplies.KINDS.get(kind, {})
	return fists_of(who).many(kind) > 0 and rules.people[who].state == "up" and (k.has("heals") and rules.people[who].life < 99.5 or k.has("warms") and needs_of(who).warmth < 92.0)


func mend(who: String, kind := "wrap") -> bool:
	if not helps(who, kind):
		return false
	fists_of(who).put_in(kind, -1)
	rules.heal(who, float(KvSupplies.KINDS[kind].get("heals", 0.0)))
	needs_of(who).warm_up(float(KvSupplies.KINDS[kind].get("warms", 0.0)))
	holds.emit(who)
	return true


## Lays something down: "0", "1" (the strap) or "coat".
func lay(who: String, what: String) -> void:
	if what in ["0", "1"]:
		place_falls(who, int(what))
	elif what == "coat":
		var kind: String = wear if who == "me" else others[who].wear
		if kind == "":
			return
		clothes.put(kind, where(who) + Vector3(0.35, 0.01, 0.0), randf() * TAU, true)
		if who == "me":
			_wear("")
		else:
			others[who].wear = ""
			wears.emit(who)


# ---------------------------------------------------------------- thrown things

## From the hand, over the shoulder: where it starts and how fast, for this look.
static func throw_from(head: Vector3, way: Vector3) -> Array:
	var up := way.rotated(way.cross(Vector3.UP).normalized() if absf(way.y) < 0.95 else Vector3.RIGHT, 0.20)
	return [head + way * 0.35 - Vector3.UP * 0.05, up * KvSupplies.SPEED]


## The finger is on the sign: the way it would take, as a row of small lights.
func _toss_way(s: KvScreen) -> void:
	s.toss_path = PackedVector2Array()
	if not s.tosses_now():
		return
	var t := throw_from(head_of("me"), walker.eye.ahead())
	for p: Vector3 in tosses.path(t[0], t[1]):
		if not walker.eye.is_position_behind(p):
			s.toss_path.append(walker.eye.unproject_position(p))


func _toss_mine(kind: String) -> void:
	if not KvSupplies.throws(kind) or fists.many(kind) <= 0 or rules.people.me.state != "up" or still() or _awake < LYING_S or _hand_s > 0.0 or _working:
		return
	_hand_s = 0.45
	var way := walker.eye.ahead()
	Haptics.buzz(45, 0.6)
	if link:
		link.toss(kind, way)
	else:
		toss("me", kind, way)


func toss(who: String, kind: String, way: Vector3) -> void:
	var f := fists_of(who)
	if f.many(kind) <= 0:
		return
	f.put_in(kind, -1)
	holds.emit(who)
	var t := throw_from(head_of(who), way)
	flies(who, kind, t[0], t[1])


## It's in the air: here, and on every phone.
func flies(who: String, kind: String, from: Vector3, v: Vector3) -> void:
	tosses.fly(who, kind, from, v)
	tossed.emit(who, kind, from, v)
	feel.sound("whoosh", -clampf(from.distance_to(walker.eye.global_position), 0.0, 30.0) - 4.0)


## The fuse is out. Where the server rules only it says so.
func _bursts(who: String, kind: String, at: Vector3) -> void:
	if link:
		return
	burst.emit(who, kind, at)
	burst_seen(kind, at)
	if kind == "fog":
		return
	var k: Dictionary = KvSupplies.KINDS.boom
	mind.noise(at)
	for p: Array in everybody():
		var id: String = p[0]
		var chest: Vector3 = p[1] + Vector3.UP * (1.1 if rules.people[id].state == "up" else 0.3)
		var gap := chest.distance_to(at)
		if gap < float(k.far) and rules.people[id].state in ["up", "down"] and not still():
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.25, chest, 1 | KvDoors.LAYER)
			if rules.may_hurt(who, id) and get_world_3d().direct_space_state.intersect_ray(ray).is_empty():      # a wall between is a wall between
				var hurt: float = float(k.hurt) * pow(1.0 - gap / float(k.far), 1.25)
				var way := (chest - at).normalized()
				rules.hurt(id, hurt, who if who != id else "", "boom")
				struck.emit(id, who, {"hurt": hurt, "way": way, "heavy": true, "how": "blast", "guard": false, "at": chest, "part": "body"})
				blown(id, way, 1.0 - gap / float(k.far))
		if id != "me" and id != who and not others[id].real and gap < KvGuns.HEARD:
			others[id].hears_shot(at)


func burst_seen(kind: String, at: Vector3) -> void:
	tosses.burst(kind, at, guns)
	if kind == "boom":
		var gap := at.distance_to(walker.eye.global_position)
		_on_map(at, KvGuns.HEARD)
		Haptics.buzz(int(lerpf(220.0, 40.0, clampf(gap / 25.0, 0.0, 1.0))), clampf(1.2 - gap / 25.0, 0.1, 1.0))


## The blast shoves them.
func blown(id: String, way: Vector3, k: float) -> void:
	var body: PlayerBody = walker.body if id == "me" else others[id].body
	if not body.is_climbing():
		body.velocity += (way * Vector3(1, 0, 1)).normalized() * 6.0 * k + Vector3.UP * 1.6 * k
	(walker.look if id == "me" else others[id].look).jolt(way * 5.0 * k)
	fists_of(id).stop()


## What the finger did in the open roll, or on the two cards (KvBag).
func _bag_wants(what: String, o: Dictionary) -> void:
	var mends := what.begins_with("mend/")
	if _awake < LYING_S or rules.people.me.state != "up" or _hand_s > 0.0 and not mends:
		return
	if what == "take":
		_done(o)
		return
	if link:
		link.wish(what)
	elif what.begins_with("slot/"):
		select("me", int(what.get_slice("/", 1)))
	elif what.begins_with("mend/do/"):
		mend("me", what.get_slice("/", 2))
	elif what.begins_with("lay/"):
		lay("me", what.get_slice("/", 1))
	if what == "mend/on":
		return
	_hand_s = 0.40
	feel.sound("whoosh", -10.0)
	Haptics.buzz(35, 0.4)


## What the two cards and the open roll show.
func _bag_knows() -> void:
	var s := walker.screen
	var near := []
	if s.bag.open:
		for o: Dictionary in _options():
			if o.has("piece") and str(o.id).get_slice("/", 0) in ["arm", "coat", "pick"] and walker.body.global_position.distance_to(o.at) < float(o.reach) + 0.6:
				near.append(o)
	var helps_ := KvSupplies.KINDS.keys().filter(func(k: String) -> bool: return helps("me", k))
	s.bag.has = {"slots": [fists.of(0), fists.of(1)], "hand": fists.place if fists.arm != "" else -1, "pockets": fists.pockets, "coat": wear, "near": near, "helps": helps_}
	_toss_way(s)
	s.bag.runs = walker.body.horizontal_speed() > KvPace.RUNS
	if rules.people.me.state != "up":
		s.bag.open = false


## What the other one of the same kind had on it goes onto yours.
func _put_on(f: KvFists, x: int) -> void:
	if f.gun.x | x != f.gun.x:
		f.gun.x |= x
		f.look.hold(f.arm, f.gun.x)


func _take_in_hand(who: String, kind: String, rounds: int, spare: int, x := 0) -> void:
	var f := fists_of(who)
	f.hold(kind, -1, x)
	if KvGuns.is_gun(kind):
		f.gun = KvGun.of(kind, f.look, rounds, spare, x)
		f.gun.shot.connect(_shoot.bind(who))
		f.gun.clicked.connect(func() -> void: guns.click(where(who) + Vector3.UP * 1.3, who == "me"))
		f.gun.did.connect(_gun_did.bind(who, f.gun))


## What the hands do with it: one hears it, and where a gun keeps its empty cases they fall out now.
func _gun_did(what: String, who: String, g: KvGun) -> void:
	guns.shots.hands(g.kind, what, where(who) + Vector3.UP * 1.2, who == "me")
	if what != "open" or g.throws_out():
		return
	var n := 1 if g.loading == "" else g.holds() - g.rounds if g.kind in ["revolver", "shotgun"] else 0
	var out := g.lets_out()
	if out.is_empty():
		return
	for i in n:
		var down: bool = g.loading != ""
		guns.shots.case(g.kind, out[0] + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.012, Vector3.DOWN if down else out[1], out[2], _speed_of(who))


## [where the barrel ends now, where it points], [] when it can't be seen.
func _mouth_of(g: KvGun) -> Array:
	if not is_instance_valid(g.look) or g.look.held == null or g.look.held_kind != g.kind or not g.look.visible or (walker.look == g.look and glass and glass.takes()):
		return []
	return [g.muzzle(), g.look.held.global_basis.y.normalized()]


func _speed_of(who: String) -> Vector3:
	var b: PlayerBody = walker.body if who == "me" else others[who].body if others.has(who) else null
	return b.velocity if b else Vector3.ZERO


## A shot that is out: its case flies, the barrel gets hot.
func _after_shot(who: String, g: KvGun) -> void:
	var f := fists_of(who)
	if g.throws_out():
		var out := g.lets_out()
		if not out.is_empty():
			guns.shots.case(g.kind, out[0], out[1], out[2], _speed_of(who))


func let_fall(who: String) -> void:
	var f := fists_of(who)
	if f.arm == "":
		return
	var at := where(who)
	var d := arms.drop(f.arm, at + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), at.y, f.gun.x if f.gun else 0)
	if f.gun:
		d.rounds = f.gun.rounds
		d.spare = f.gun.spare
	f.hold("")
	holds.emit(who)


# ---------------------------------------------------------------- guns

## The finger comes down on the trigger. Bolt guns and shotguns can wait until it goes up (KvPrefs, "Combat").
func _trigger() -> void:
	var g := fists.gun
	if g and KvPrefs.v("fire_ads") and not g.aiming:
		_opened = true
		walker.screen.aim_pressed.emit()
	if not _on_release(g):
		_pull()


func _trigger_up() -> void:
	var g := fists.gun
	if _on_release(g) and not walker.screen.broke:
		_pull()
	if _opened and g and g.aiming:
		walker.screen.aim_pressed.emit()
	_opened = false


static func _on_release(g: KvGun) -> bool:
	return g != null and (g.numbers().has("bolt") and str(KvPrefs.v("bolt_fire")) == "release" or g.numbers().has("pellets") and str(KvPrefs.v("pump_fire")) == "release")


func _pull() -> void:
	if fists.gun and rules.people.me.state == "up" and not still() and _awake >= LYING_S and fists._now.is_empty() and _hand_s <= 0.0:
		fists.gun.pull()


## Is there nothing solid between these two?
func sees(who: String, whom: String) -> bool:
	if where(who).distance_to(where(whom)) > _seen_from(whom):
		return false                             # lost in the fog, or in the dark
	if tosses.hides(head_of(who), head_of(whom)):
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head_of(who), head_of(whom) - Vector3.UP * 0.25, 1 | KvDoors.LAYER)).is_empty()


const MOST_SPARE := 250                  ## it goes over the net in one byte
const AGAINST_SKY := 45.0                ## m on the open rock: lightning behind you
const FLASH_SEEN := 60.0                 ## m: whoever fires in the dark has shown where they are
const FLASH_S := 1.6


## m from which this one can be made out now: in the dark a flash gives you away, and so does the sky behind you (D-1864).
func _seen_from(whom: String) -> float:
	var m := sight_m()
	if rock and rock.on_board(where(whom)):
		m = maxf(m, AGAINST_SKY)
	if rules.t - float(_flashed.get(whom, -99.0)) < FLASH_S:
		m = maxf(m, FLASH_SEEN)
	return minf(m, white.sees(m)) if white else m


## m: how far one makes out a person in this night.
func sight_m() -> float:
	if rules.phase != _sight_of:
		_sight_of = rules.phase
		_sight = KvNightKind.sight(rules.level, rules.phase, SKY)
	return white.sees(_sight) if white else _sight


## Has the sea run out, before the rock comes?
func sea_out() -> bool:
	return rock != null and rock.since() >= 0.0 and rock.since() < KvRockPlan.COMES + 6.0


## Water is cold. The lane is under it as far as its ground is lower.
func _in_water(o: KvSurvivor, water: float) -> void:
	var deep := KvShorePlan.deep(o.at(), water if o.at().x < 34.0 else 0.0, sea_out())
	if deep > 0.05 and rules.people[o.id].state == "up":
		o.needs.into_water(deep / 1.4)


## It gets whiter all night.
func _rimes(frost: bool) -> void:
	var r := clampf(0.38 + 0.62 * rules.t / (rules.long * KvSurvive.STILL), 0.0, 1.0) if frost else 0.0
	if absf(r - _rime) > 0.004:
		_rime = r
		KvFog.tell({"rime": r})


## The first wave takes the power: what burns without a wire burns on.
func _power_goes() -> void:
	if not KvNightKind.dark(rules.level, rules.phase) or mind.dark:
		return
	mind.dark = true
	if lane.lights:
		lane.lights.all_off()


## A shot is worked out in the same moment: from your eyes to what the middle of the picture shows.
func _shoot(who: String) -> void:
	_flashed[who] = rules.t
	rules.brave(who)
	var g := fists_of(who).gun
	var space := get_world_3d().direct_space_state
	var people := _people_for(who)
	var from := head_of(who)
	var way: Vector3
	if who == "me":
		var aims := walker.eye.aims(from)
		var eye: Vector3 = aims[0]
		way = aims[1]
		if g.ads > 0.6:
			from = eye
		else:                                # the picture is taken from behind you: what does it point at?
			var start := eye + way * maxf((from - eye).dot(way), 0.0)
			way = (KvGuns.trace(space, start, way, people, "me").at - from).normalized()
		way = KvGuns.scatter(way, g.spread(walker.body.horizontal_speed(), walker.look.cold, walker.body.stance, KvWire.doing(walker.body) == KvWire.Doing.AIR), _dice)
		var k := g.numbers()
		var up: float = deg_to_rad(float(k.kick)) * [1.0, 0.85, 0.60][walker.body.stance] * (1.0 - 0.35 * g.ads) * g.rests(walker.body.stance) * _dice.randf_range(0.85, 1.15)
		var way_ := g.throws()
		var luck := _dice.randf_range(-1.0, 1.0) * (0.35 if g.goes_on() else 1.0)
		_rise += Vector2(deg_to_rad(float(k.aside)) * (luck - way_.x), up * way_.y)
		KvPrefs.buzz("buzz_fire", int(clampf(22.0 + 14.0 * float(k.kick), 24.0, 95.0)), clampf(0.45 + 0.14 * float(k.kick), 0.5, 1.0))
	elif others[who].real:                   # a player far away: their phone says where to, the hand here isn't steadier than theirs
		var o: KvSurvivor = others[who]
		way = KvGuns.scatter((o.points_at - from).normalized(), g.spread(o.body.horizontal_speed(), o.look.cold, o.body.stance, KvWire.doing(o.body) == KvWire.Doing.AIR), _dice)
	else:
		var o: KvSurvivor = others[who]
		from -= Vector3.UP * 0.12
		if not rules.people.has(o.aims_at):      # let go in this very moment
			return
		way = KvGuns.scatter((where(o.aims_at) + Vector3.UP * 1.18 - from).normalized(), o.off_by(), _dice)
	if solid == null:
		solid = KvSkins.new(lane)
	var weight := KvGuns.weight(g.kind)
	var legs := KvThrough.trace(space, from, way, people, who, 200.0, weight, solid)
	var hit: Dictionary = legs[0]
	var mouth := g.muzzle()
	if who == "me" and glass and glass.takes():        # it lights the picture from below, and doesn't cover it
		mouth = from + way * 1.1 - Vector3.UP * 0.17
	guns.fire(g.kind, mouth if mouth.is_finite() else from + way * 0.55, way, hit, walker.eye.global_position if who != "me" else Vector3.INF, _look_of(who).living(), who, g.ads if who == "me" and walker.eye.first_person else 0.0, _mouth_of.bind(g))
	_after_shot(who, g)
	if link:
		link.fire(hit.at)                      # who is hit is said by the server
	var on := {}                             ## whom it hit: [hurt, way, the best of the hits]
	var all := legs.map(func(h: Dictionary) -> Array: return [way, h])
	for h: Dictionary in legs.slice(1):
		guns.behind(h, way)
	for i in int(g.numbers().get("pellets", 1)) - 1:
		var w := KvGuns.scatter(way, g.numbers().choke, _dice)
		var h := KvGuns.trace(space, from, w, people, who, 60.0)
		h.left = 1.0
		all.append([w, h])
		if i < 5:
			guns.pellet(h)
	for a: Array in all:
		if a[1].who != "":
			var o: Array = on.get(a[1].who, [0.0, a[0], a[1]])
			o[0] += KvGuns.hurts(g.kind, a[1].part, a[1].far) * float(a[1].left)
			on[a[1].who] = o
	if who == "me":
		deeds.shots += 1
	fired.emit(who, g.kind, from, way, all.slice(0, 5).map(func(a: Array) -> Dictionary: return a[1]))
	if link:
		return
	for id: String in on:
		_shot(id, on[id][0], on[id][1], on[id][2], who)
	var last: Dictionary = legs[-1]
	mind.noise(where(who))
	if who != "me":
		_on_map(where(who), KvGuns.HEARD)
	for o: KvSurvivor in others.values():
		if o.id != who and o.id not in [hit.who, last.who] and o.at().distance_to(where(who)) < KvGuns.HEARD:
			o.hears_shot(where(who))


## Something loud that isn't a shot, as a pane that comes down: whoever is near goes to see, or away from it.
func _clatters(at: Vector3) -> void:
	if link:
		return
	mind.noise(at)
	for o: KvSurvivor in others.values():
		if not o.real and o.at().distance_to(at) < 18.0 and o.foe == "":
			o.hears_shot(at)


## Who can be hit by this one, and where they stood when the shot was fired.
func _people_for(_who: String) -> Array:
	return everybody().map(func(o: Array) -> Array: return [o[0], feet_of(o[0]), head_of(o[0])]) + (room.visit.people() if room and room.visit else _pale().map(func(o: Array) -> Array: return [o[0], o[1], o[1] + Vector3.UP * 1.55]))


## Whom does this gun point at, and for how long already?
func _threaten(who: String, eye: Vector3, way: Vector3, dt: float) -> void:
	var g := fists_of(who).gun
	var whom := ""
	if g != null and g.up > 0.7 and not g.empty() and rules.people[who].state == "up" and not still():
		var best := 0.10                     # rad
		for id: String in others:
			var o: KvSurvivor = others[id]
			var to := feet_of(id).lerp(head_of(id), 0.76) - eye
			if id != who and rules.people[id].state == "up" and o.at().distance_to(where(who)) < 11.0 and way.angle_to(to) < best and sees(who, id):
				best = way.angle_to(to)
				whom = id
	var was: Array = _points.get(who, ["", 0.0])
	_points[who] = [whom, float(was[1]) + dt if whom == was[0] and whom != "" else 0.0]
	if whom != "":
		others[whom].at_gunpoint(who, _points[who][1])
		if others[whom].hands > 0.0:
			others[whom].hands = maxf(others[whom].hands, 1.5)      # as long as it points


## How much room two people keep: more beside a raised gun, and hands that are up go back a step.
func _room(a: String, b: String) -> float:
	if not real(a) and not real(b):
		return 0.58
	for id: String in [a, b]:
		if id != "me" and others[id].hands > 0.0:
			return 1.45
	for id: String in [a, b]:
		if real(id) and fists_of(id).gun != null and fists_of(id).gun.up > 0.5:
			return 1.10
	return 0.70


## How much of a shove one takes: who stands and loads isn't pushed along by a teammate who runs into them (D-2024).
static func gives_way(own: Vector3, theirs: Vector3) -> float:
	var a := Vector2(own.x, own.z).length() + 0.3
	var b := Vector2(theirs.x, theirs.z).length() + 0.3
	return minf(2.0 * a / (a + b), 1.0)


## Their own pace. Whoever is only being shoved has none: with it they counted as a runner too, gave way more and more, and one
## who stood and loaded was carried along for 4 m.
func _pace_of(who: String) -> Vector3:
	if who != "me":
		return others[who].own_pace()
	return walker.body.velocity if walker.walks else Vector3.ZERO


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
					var of := 1.0
					if real(k[0]):                   # no computer player moves somebody real, and of two real ones the runner gives way
						of = gives_way(_pace_of(k[0]), _pace_of(all[j][0] if k[0] == all[i][0] else all[i][0])) if real(all[i][0]) and real(all[j][0]) else 0.0
					b.velocity += (k[1] as Vector3) * much * of


func _shot(who: String, hurt: float, way: Vector3, hit: Dictionary, by: String) -> void:
	if who.begins_with("s/"):
		_pale_struck(int(who.substr(2)), way)
		return
	if who.begins_with("straw/"):            # KvVisit hears of it by itself
		return
	if link == null and not rules.may_hurt(by, who):
		return
	if link == null:
		rules.hurt(who, hurt, by, fists_of(by).arm, hit.part == "head")
		struck.emit(who, by, {"hurt": hurt, "way": way, "heavy": false, "how": "shot", "guard": false, "at": hit.at, "part": hit.part})
	guns.cloth(hit.at, way)
	var push := way * Vector3(1, 0, 1) * (1.6 if hit.part != "legs" else 0.5)
	var body: PlayerBody = walker.body if who == "me" else others[who].body
	body.velocity += push
	(walker.look if who == "me" else others[who].look).jolt(push * 1.6)
	fists_of(who).stop()
	feel.sound("thud", -clampf(where(who).distance_to(walker.eye.global_position) * 1.2, 0.0, 26.0))
	if who == "me":
		var side := Basis(Vector3.UP, -walker.eye.yaw) * -way
		feel.hit(Vector2(side.x, side.z), hurt / 30.0)
		Haptics.buzz(90, 1.0)
	else:
		others[who].hit_by(by)
		if by == "me":
			KvPrefs.buzz("buzz_hit", 35 if hit.part != "head" else 70, 1.0)
			walker.screen.hit_mark(hit.part == "head" or rules.people[who].life <= 0.0)


## Where a place is in the picture, from the middle, 1 = half its height.
func _beside(p: Vector3) -> Vector2:
	if not p.is_finite() or walker.eye.is_position_behind(p):
		return Vector2.ZERO
	var s := walker.eye.get_viewport().get_visible_rect().size
	return (walker.eye.unproject_position(p) - s / 2.0) / (s.y / 2.0)


## Just before your body moves: what the gun does and where the hands belong. Then the screen gets to know it.
func _gun_in_hand(at: Vector3, dt: float) -> void:
	var g := fists.gun
	var up: bool = rules.people.me.state == "up" and _awake >= LYING_S
	_bag_knows()
	walker.armed = g != null and up
	if g == null or not up:
		walker.friction = 0.0
		walker.through_glass = false
		walker.eye.sights = false
		walker.eye.pointing = false
		walker.eye.aim = move_toward(walker.eye.aim, 0.0, dt / 0.15)
		walker.eye.peek = walker.look.peek
		_rise = Vector2.ZERO
		_settle = 0.0
		_settle_v = 0.0
		walker.screen.gun = {}
		glass.look(false, 0.0, 1.0, 60.0, Vector2.ZERO, dt)
		walker.behind_glass = false
		return
	if not still():
		g.held = walker.screen.fire_held() and fists._now.is_empty() and _hand_s <= 0.0 and _awake >= LYING_S
		if g.held and _on_release(g):
			g.point()
		g.step(dt, walker.needs.job_time())
		if KvPrefs.v("auto_load") and g.rounds <= 0 and g.spare > 0 and g.loading == "" and not g.held and g._wait <= 0.0 and g.reload() and link:
			link.load_up()
	_used[g.kind] = float(_used.get(g.kind, 0.0)) + dt + (KvWakings.USED_S if g.in_row > 0 else 0.0)
	var its := walker.look.living()
	if its:
		its.beats(66.0 + 60.0 * walker.body.horizontal_speed() / 6.0 + 40.0 * (1.0 - rules.people.me.life / 100.0))
		its.rises(g.ads)
		its.grown(walker.screen.takedown.mine)
		its.left(g.rounds / maxf(float(g.holds()), 1.0))
	walker.through_glass = g.numbers().has("glass")
	_assist(g)
	if walker.screen.sprinting and KvPrefs.v("sprint_drop") and walker.body.horizontal_speed() > KvPace.RUNS:
		g.aiming = false
	walker.eye.sights = g.aiming and g.loading == ""
	walker.eye.aim = g.ads
	walker.eye.pointing = g.up > 0.4 and g.loading == ""
	walker.eye.peek = walker.look.peek
	walker.eye.lens = g.numbers().lens
	var now_ := _rise * (1.0 - exp(-dt / (0.08 if g.goes_on() else 0.045)))
	_rise -= now_
	walker.eye.yaw += now_.x
	walker.eye.pitch += now_.y
	_settle = maxf(_settle + 0.7 * now_.y - maxf(walker.pulled, 0.0), 0.0)      # what the finger has brought back already doesn't come back twice
	walker.pulled = 0.0
	var back := KvGun.glide(_settle, _settle_v, 0.0, 11.0, dt)      # the wrist comes back down, not quite all the way
	walker.eye.pitch -= _settle - maxf(back.x, 0.0)
	_settle = maxf(back.x, 0.0)
	_settle_v = back.y if _settle > 0.0 else 0.0
	if fists._now.is_empty() and not _working and walker.look.lie <= 0.0 and not walker.limbs.busy(walker.body):
		var down := clampf(-walker.eye.pitch, 0.0, 1.25)
		var look := walker.look
		g.own = move_toward(g.own, 1.0 if walker.eye.own() else 0.0, 7.2 * dt)
		g.rushed = move_toward(g.rushed, 1.0 if walker.body.horizontal_speed() > KvPace.RUNS else 0.0, 4.8 * dt)
		var eye := at + walker.eye.eyes(look.bone_at("head")) - look.steps.pos      # the sights stay with the picture, not with the head that bobs
		g.pose(at, walker.facing, eye, -(Basis(Vector3.UP, walker.eye.yaw) * Basis(Vector3.RIGHT, walker.eye.pitch)).z)
	var rear := walker.look.held.global_transform * Vector3(0, float(g.numbers().get("rear", 0.0)), float(g.numbers().sight)) if walker.look.held else Vector3.INF
	glass.look(g.numbers().has("glass") and rear.is_finite(), g.ads, walker.eye.global_position.distance_to(rear) if rear.is_finite() else 1.0, walker.eye.fov, Vector2(0.02, -0.07) * g.kick, dt, _beside(rear))
	walker.behind_glass = glass.takes()
	var wide := tan(deg_to_rad(g.spread(walker.body.horizontal_speed(), walker.look.cold, walker.body.stance, KvWire.doing(walker.body) == KvWire.Doing.AIR))) / tan(deg_to_rad(walker.eye.fov) / 2.0) * walker.screen.size.y / 2.0
	walker.screen.gun = {"kind": g.kind, "rounds": g.rounds, "holds": g.holds(), "modes": g.numbers().has("one"), "single": g.single, "spare": g.spare, "aim": g.aiming, "up": g.up, "ads": g.ads, "spread": wide, "loading": g.loading != ""}


## Aim assist: over somebody you could really see the finger turns slower. It never moves the picture by itself.
func _assist(g: KvGun) -> void:
	walker.friction = 0.0
	if room and not bool(room.m.rule("assist")):
		return
	if not KvPrefs.v("assist") or g.loading != "":
		return
	var eye := walker.eye.global_position
	var way := walker.eye.ahead()
	var best := 0.0
	var whom := ""
	for id: String in others:
		if rules.people[id].state != "up" or mates("me", id):
			continue
		var to := where(id) + Vector3.UP * 1.1 - eye
		var far := to.length()
		if far < 2.0 or far > float(g.numbers().far) or way.dot(to) <= 0.0:
			continue
		var miss := (to - way * way.dot(to)).length()      # m beside the chest
		var k := 1.0 - smoothstep(0.35, 0.95, miss)
		if k > best:
			best = k
			whom = id
	if whom != "" and sees("me", whom):
		walker.friction = best * float(KvPrefs.v("assist_much"))


## Auto pickup: what lies in reach long enough is taken as if the finger had done it, and it takes no less time.
func _picks_up(dt: float) -> void:
	_pick_in -= dt
	if _pick_in > 0.0:
		return
	_pick_in = 0.2
	var hand := walker.screen.hand
	if hand.is_down() or still() or _working or walker.body.horizontal_speed() > KvPace.RUNS:
		_picking = ""
		return
	var how := str(KvPrefs.v("pick_gun"))
	if how == "off" and not KvPrefs.v("pick_coat") and not KvPrefs.v("pick_wrap"):
		return
	for o: Dictionary in _options():
		var id := str(o.id)
		var wants: bool = id.begins_with("arm/") and (how == "empty" and fists.arm == "" and fists.gun == null or how == "better" and (fists.gun == null or fists.gun.empty())) \
			or id.begins_with("coat/") and KvPrefs.v("pick_coat") or (id.begins_with("wrap/") or id.begins_with("pick/")) and KvPrefs.v("pick_wrap")
		if not wants or walker.body.global_position.distance_to(o.at) > float(o.reach):
			continue
		if id != _picking:
			_picking = id
			_pick_s = 0.0
		else:
			_pick_s += 0.2
			if _pick_s >= float(o.get("hold", 0.0)) + 0.15:
				_picking = ""
				_done(o)
		return
	_picking = ""


## A lid comes off, or a shot falls. Everybody within some lanes hears it, and some of them come to look.
## What this level has that none before it had (chapter 63, S-16). The server has it too.
func _new_here() -> void:
	if hall.look is KvRock:
		rock = hall.look
		rock.ways = walker.ways
		var crew := KvCrew.who(seed_)            # the wreck isn't empty
		if stopped.lane != null:
			stopped.people.append_array(crew)
			stopped.crew = KvCrew.new()
			stopped.crew.rock = rock
		if link == null:
			mind.board(rock, crew)
		rock.riders = func() -> Array:
			var all := others.values().filter(func(o: KvSurvivor) -> bool: return o.body != null and rules.people[o.id].state in ["up", "down"]).map(func(o: KvSurvivor) -> Node3D: return o.body)
			if walker.can_process():
				all.append(walker.body)
			return all
		rock.quakes.connect(func(hard: float) -> void:
			if walker.is_inside_tree() and walker.can_process():
				Haptics.buzz(int(30 + 60 * hard), hard * 0.7))
		rock.pushed.connect(_all_fall)
		if lane.quarter_look:                    # a server has nobody who looks
			rock.dress(lane, far)
	if lane.plan.ship == "comes" and ground.quarter:
		ship = KvShip.new()
		ship.setup(lane, rules)
		ship.struck.connect(_ship_struck)
		ship.quakes.connect(func(hard: float, at: Vector3) -> void:
			if walker.is_inside_tree() and walker.can_process():
				_shake(hard, at))
		ship.lies.connect(func() -> void: _off_the_ship(KvShipPlan.BITE))
		add_child(ship)
	if KvYardCrane.tonight(level) and ground.quarter:
		crane = KvYardCrane.new()
		crane.setup(lane.plan, rules, seed_)
		crane.landed.connect(_box_fell)
		add_child(crane)
	if KvTinRoofs.tonight(level) and ground.quarter:
		tin = KvTinRoofs.new()
		tin.setup(lane.plan, rules, seed_)
		tin.tore.connect(_roof_goes)
		tin.landed.connect(_roof_fell)
		add_child(tin)
		if lane.quarter_look:
			tin.show_them(lane.quarter_look.halls.roofs)
	if KvWhiteOut.tonight(level) and ground.quarter:
		white = KvWhiteOut.new()
		white.setup(lane.plan, rules, seed_)
		add_child(white)
		if lane.quarter_look:
			white.dress()
	if KvPierBell.tonight(level):
		var bell := KvPierBell.new()
		bell.setup(lane.plan, rules, seed_)
		bell.rang.connect(func(at: Vector3) -> void: mind.noise(at, KvPierBell.FAR))
		add_child(bell)
	if KvTremors.tonight(level):
		var ground_ := KvTremors.new()
		ground_.setup(rules, seed_)
		ground_.begins.connect(_quake)
		ground_.jolts.connect(func(hard: float) -> void:
			if walker.is_inside_tree() and walker.can_process():
				Haptics.buzz(int(20 + 50 * hard), hard * 0.6))
		add_child(ground_)


## The ground shakes: lamps lose their contact, and when it's hard, runners fall.
func _quake(hard: float) -> void:
	if lane.lights:
		lane.lights.flicker("street", "restless", KvTremors.LONG_S)
	if hard < KvTremors.FALLS:
		return
	for o: KvSurvivor in others.values():
		if not o.real and rules.people[o.id].state == "up" and o.body and o.body.horizontal_speed() > KvPace.RUNS:
			o.flat_s = randf_range(1.4, 2.4)
	if walker.is_inside_tree() and walker.can_process() and walker.body.horizontal_speed() > KvPace.RUNS:
		_shake(0.8, walker.body.global_position)
		feel.hit(Vector2(randf_range(-1, 1), -0.4))


## The coast strikes: nobody stays on their feet, and every pane of the quarter breaks.
func _all_fall() -> void:
	for o: KvSurvivor in others.values():
		if not o.real and rules.people[o.id].state == "up":
			o.flat_s = randf_range(2.2, 4.0)
	if walker.is_inside_tree() and walker.can_process():
		_shake(1.0, walker.body.global_position)
		feel.hit(Vector2(-1, 0))


## You leapt from a roof. High ones hurt, and you need a moment on your knees. In a shared night the server hurts, not the phone.
func _came_down(deep: float) -> void:
	var hurt := KvWays.hurts(deep)
	feel.sound("thud", clampf(deep * 1.5 - 12.0, -10.0, 3.0))
	if hurt <= 0.0:
		return
	walker.stumble(clampf(deep * 0.07, 0.3, 0.9))
	Haptics.buzz(60, 0.8)
	feel.hit(Vector2(0, 0.6))
	if link == null:
		rules.hurt("me", hurt, "", "wreck")


## Beside the rock and the quay there's only the sea now, and it takes whoever falls in.
func _sea_takes(dt: float) -> void:
	walker.ways.ebb = sea_out()
	if rock == null or link != null or rock.since() < KvRockPlan.FOOT:
		return
	for p: Array in everybody():
		var q: Vector3 = p[1]
		if q.x < -18.0 and q.z > KvLanePlan.SOUTH_END and q.y < rock.floor_ - 1.0 and KvQuarterPlan.inside(q.x, q.z).is_empty():
			rules.hurt(p[0], 45.0 * dt, "", "sea")


## Whoever stands where it comes down hears it go. Most computers throw themselves flat, as people do.
func _roof_goes(at: Vector3) -> void:
	mind.noise(at, 30.0)
	for f in tin.flights:
		if f.from != at:
			continue
		for o: KvSurvivor in others.values():
			if not o.real and rules.people[o.id].state == "up" and Vector2(o.at().x - f.to.x, o.at().z - f.to.z).length() < f.wide + 2.5 and randf() < 0.7:
				o.flat_s = f.long + 0.6


## Tin sheets are light, but their edge isn't kind: it throws people down and hurts, who lies flat only half as much.
func _roof_fell(at: Vector3, wide: float) -> void:
	mind.noise(at, 38.0)
	var me := walker.is_inside_tree() and walker.can_process()
	if me and walker.body.global_position.distance_to(at) < 9.0 + wide:
		_shake(0.35, at)
	for p: Array in everybody():
		var q: Vector3 = p[1]
		if Vector2(q.x - at.x, q.z - at.z).length() > wide + 0.35 or absf(q.y - at.y) > 1.7:
			continue
		var body_: PlayerBody = walker.body if p[0] == "me" else others[p[0]].body
		var flat: bool = body_ != null and body_.stance == PlayerBody.Stance.PRONE
		if p[0] == "me":
			feel.hit(Vector2(randf_range(-1, 1), -0.5))
		elif not others[p[0]].real:
			others[p[0]].flat_s = randf_range(1.2, 2.2)
		if link == null:                         # else the server says who was hit
			rules.hurt(p[0], KvTinRoofs.HURTS * (0.5 if flat else 1.0), "", "wreck")


## Who is under it is out of the fight. The Stopped come to the noise.
func _box_fell(at: Vector3, foot: Rect2, top: float) -> void:
	mind.noise(at, 45.0)
	if walker.is_inside_tree() and walker.can_process():
		_shake(1.0, at)
	if link != null:
		return                                   # the server says who was hit
	for p: Array in everybody():
		var q: Vector3 = p[1]
		if foot.grow(0.25).has_point(Vector2(q.x, q.z)) and q.y > at.y - 0.4 and q.y < top + 0.1:
			_put_beside(p[0], foot)
			rules.hurt(p[0], 200.0, "", "wreck")


## The ship runs into the quay. Who stands there is thrown back and hurt, but nobody dies of it in the first minute.
func _ship_struck(at: Vector3) -> void:
	mind.noise(at, 60.0)
	for o: KvSurvivor in others.values():
		if not o.real and rules.people[o.id].state == "up" and o.at().distance_to(at) < 16.0:
			o.flat_s = randf_range(1.6, 3.0)
	if walker.is_inside_tree() and walker.can_process() and walker.body.global_position.distance_to(at) < 16.0:
		feel.hit(Vector2(-1, 0))
	if link != null:
		return                                   # the server says who was hit
	for p: Array in everybody():
		if KvShipPlan.BITE.has_point(Vector2(p[1].x, p[1].z)):
			rules.hurt(p[0], 45.0, "", "wreck")
	_off_the_ship(KvShipPlan.BITE)


## Nobody stands where its side and the broken stones are now.
func _off_the_ship(from: Rect2) -> void:
	if link != null:
		return
	for p: Array in everybody():
		if from.has_point(Vector2(p[1].x, p[1].z)):
			var b: Node3D = walker.body if p[0] == "me" else others[p[0]].body
			b.global_position.x = from.end.x + 0.5


## Nobody lies inside of steel: off the stack, on the side that is nearer.
func _put_beside(who: String, foot: Rect2) -> void:
	var b: Node3D = walker.body if who == "me" else others[who].body
	var south := b.global_position.z > foot.get_center().y
	b.global_position.z = foot.end.y + 0.45 if south else foot.position.y - 0.45


func _heard(at: Vector3, by: String) -> void:
	var far := crates.heard(at)
	if by != "me":
		_on_map(at, far)
	mind.noise(at, far)
	var all := others.values().filter(func(o: KvSurvivor) -> bool: return o.id != by and o.at().distance_to(at) < far)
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
	if (id.begins_with("coat/") or id.begins_with("arm/")) and walker.body.horizontal_speed() < 0.6 and (trunks.holding(o.at) or not crates.holding(o.at).is_empty()):
		_grab_at = o.at                      # out of a crate: down on one knee, a hand goes in and comes back with it
		_grab_s = GRAB_S
	_grab_s = maxf(_grab_s - dt, 0.0)
	var busy := id.get_slice("/", 0) in ["crate", "wrap", "trunk", "roll", "lift"] or _grab_s > 0.0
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
	walker.eye.room = 1.0 if KvShelters.at(walker.body.global_position) != "" else 0.0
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
		if link and _prying.begins_with("lift/"):
			link.pry("")                     # the hands are off them
		_prying = ""
		return
	_working = true
	if id.begins_with("trunk/"):             # both hands at the lid
		_at_lid(look, o.piece)
		look.grip = 1.0
		return
	if id.get_slice("/", 0) not in ["crate", "wrap", "roll", "lift"]:
		var out := smoothstep(GRAB_S * 0.6, 0.0, _grab_s)
		var chest := walker.body.global_position + Vector3.UP * 0.95 + Vector3(sin(walker.facing), 0, cos(walker.facing)) * 0.25
		look.reach = [_grab_at.lerp(chest, out), _grab_at.lerp(chest, out)]
		look.reach_k = [0.0, 1.0 - smoothstep(0.18, 0.0, _grab_s)]
		look.grip = out
		return
	if link and id != _prying and (id.begins_with("crate/") or id.begins_with("lift/")):
		link.pry(id)
	elif link == null and id.begins_with("lift/"):
		rules.helps(id.get_slice("/", 1))
	_prying = id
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
		var p := w * Vector3(0.17 * (1.0 if i == 0 else -1.0), d.size.y + 0.03 + pull * (1.0 if i == 0 else -1.0), d.size.z / 2 + 0.03)
		var q := w * Vector3(0.17 * (-1.0 if i == 0 else 1.0), d.size.y + 0.03, d.size.z / 2 + 0.03)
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
	if look.visible:
		return look.bone_at("head") + Vector3(0, 0.05, 0)
	var facing: float = walker.facing if who == "me" else others[who].facing
	return where(who) + unseen_head(walker.body if who == "me" else others[who].body, facing) + (Vector3(-cos(facing), 0.0, sin(facing)) * look.peek + Vector3.DOWN * 0.18 * absf(look.peek)) * KvLean.FAR + Vector3.UP * KvLean.UP * look.rise


## Whoever aims into a wall beside its edge leans out past it.
var _lean_told := 0


func _leans(dt: float) -> void:
	for who: String in rules.people:
		if who != "me" and not others.has(who):
			continue
		var g := fists_of(who).gun
		var look: KvBody = walker.look if who == "me" else others[who].look
		var b: PlayerBody = walker.body if who == "me" else others[who].body
		var want := 0
		var over := false
		var own: int = walker.screen.lean if who == "me" else others[who].own_lean
		if own != 0 and (rules.people[who].state != "up" or b.stance == PlayerBody.Stance.PRONE or b.is_sliding() or b.horizontal_speed() > KvLean.FAST or not KvLean.room(get_world_3d().direct_space_state, where(who) + unseen_head(b, walker.facing if who == "me" else others[who].facing), (walker.facing if who == "me" else others[who].facing) - PI, own)):
			own = 0
		if own != 0:
			want = own
		elif g and g.aiming and g.loading == "" and rules.people[who].state == "up" and b.stance != PlayerBody.Stance.PRONE and not b.is_sliding() and b.horizontal_speed() < KvLean.FAST:
			var facing: float = walker.facing if who == "me" else others[who].facing
			var eye := where(who) + unseen_head(b, facing)
			var space := get_world_3d().direct_space_state
			if b.stance == PlayerBody.Stance.CROUCH and KvLean.over(space, eye, facing - PI, look.rise):
				over = true                      # over it before round it: both hands stay on the gun
			else:
				want = KvLean.side(space, eye, facing - PI, look.peek)
		look.peek = move_toward(look.peek, float(want), dt / KvLean.TAKES_S)
		look.rise = move_toward(look.rise, 1.0 if over else 0.0, dt / KvLean.TAKES_S)


## Nobody moves the head of one you can't see, and the server sees nobody: how they stand says where it is.
static func unseen_head(b: PlayerBody, facing: float) -> Vector3:
	if b.stance == PlayerBody.Stance.PRONE:
		return Vector3(sin(facing) * 0.72, 0.34, cos(facing) * 0.72)
	return Vector3(0, (0.80 if b.is_sliding() else 1.06) if b.stance == PlayerBody.Stance.CROUCH else 1.56, 0)


## The other end of the body: under them, or behind them when they lie.
func feet_of(who: String) -> Vector3:
	var b: PlayerBody = walker.body if who == "me" else others[who].body
	var f: float = walker.facing if who == "me" else others[who].facing
	return where(who) + (Vector3(-sin(f), 0.0, -cos(f)) * 0.8 if b.stance == PlayerBody.Stance.PRONE else Vector3.ZERO)


## May this one go for that one now? In the first nights nobody is beaten by two at once.
func my_turn(who: String, whom: String) -> bool:
	var t: Array = _turns.get(whom, ["", -9.0])
	if t[0] != who and rules.t - float(t[1]) < 2.5 and (level <= 5 or not real(whom)) and rules.people[t[0]].state == "up" and where(t[0]).distance_to(where(whom)) < 3.0:
		return false
	_turns[whom] = [who, rules.t]
	return true


## Eyes on the other, the feet of a blow, slipping aside.
func _fights(dt: float) -> void:
	var me: KvSurvive.Person = rules.people.get("me")
	_foe_s -= dt
	if me != null and _foe != "" and (_foe_s <= 0.0 or me.state != "up" or rules.people[_foe].state != "up" or where(_foe).distance_to(where("me")) > 4.2 or walker.body.horizontal_speed() > 4.6):
		_foe = ""
	var my := others.duplicate()
	if me != null:
		my["me"] = null
	for id: String in my:
		var who := _foe if id == "me" else str(others[id].foe_near)
		var up: bool = rules.people[id].state == "up" and not still()
		var f := fists_of(id)
		if f.gun != null and f._now.is_empty() and id == "me":      # your aim is yours: nobody turns it
			who = ""
		if not up:
			who = ""
			if f.gun and not still():
				f.gun.stop()
			if not f._now.is_empty():
				f.stop()
		var seen := head_of(who) if who != "" and rules.people[who].state == "up" else Vector3.INF
		var body: PlayerBody = walker.body if id == "me" else others[id].body
		if who == "" and up and (f.gun == null or not f._now.is_empty()):      # nobody else: one of the Stopped, right here
			var bot := id != "me" and not real(id) and link == null
			var cold := _pale_near(body.global_position, 1.7) if bot or not f._now.is_empty() else Vector3.INF
			if cold.is_finite():
				seen = cold + Vector3.UP * 1.5
				if bot and f.ready_() and _dice.randf() < 0.05:
					f.blow(_dice.randf() < 0.3)
		if id == "me":
			walker.rival = seen
		else:
			others[id].rival = seen
			if not others[id].real:
				others[id].foe_near = ""         # said again each tick while it's true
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
		var side := signf(way.x) * (1.0 if absf(turned) < PI / 2 else -1.0)
		if fists.slip(side):
			feel.sound("whoosh", -8.0)
			if link:
				link.slip(side)
	elif way.y > 0.0:
		fists.guard = true


## A blow arrived.
func _pale_struck(i: int, way: Vector3) -> void:
	mind.struck(i, way)
	stopped.struck(i, way)


func _hit(who: String, hurt: float, way: Vector3, heavy: bool, by: String) -> void:
	if still() or link:
		return
	if who.begins_with("s/"):
		_pale_struck(int(who.substr(2)), way)
		fists_of(by).wear_out.call_deferred()
		if by == "me":
			feel.sound("thud", -6.0)
			Haptics.buzz(30, 0.6)
		return
	if not rules.may_hurt(by, who):
		return
	rules.brave(by)
	var f := fists_of(who)
	if f.slip_s > 0.0:                       # the air
		struck.emit(who, by, {"hurt": 0.0, "way": way, "heavy": heavy, "how": "air", "guard": false, "at": where(who), "part": ""})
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
	var with := fists_of(by)
	rules.hurt(who, hurt, by, with.arm if with.arm != "" and with.gun == null else "fist")
	var wood := KvArms.wooden(with.arm) or f.guard and KvArms.wooden(f.arm)
	struck.emit(who, by, {"hurt": hurt, "way": way, "heavy": heavy, "how": "wood" if wood else "fist", "guard": f.guard, "at": where(who), "part": ""})
	if f.guard:
		f.wear_out()
	with.wear_out.call_deferred()
	_feel_hit(who, hurt, way, heavy, by, wood)


## What one sees, hears and feels of a blow that arrived.
func _feel_hit(who: String, hurt: float, way: Vector3, heavy: bool, by: String, wood: bool) -> void:
	if wood:
		feel.sound("wood", -clampf(where(who).distance_to(walker.eye.global_position) * 1.6, 0.0, 30.0))
	for id: String in others:                 # whoever is near looks
		if id != who and id != by and others[id].at().distance_to(where(who)) < 10.0:
			others[id].gaze = head_of(who)
			others[id].gaze_s = 2.5
	feel.sound("thud", -clampf(where(who).distance_to(walker.eye.global_position) * 1.6 - 4.0, 0.0, 30.0))
	if who == "me":
		walker.body.velocity += way
		walker.look.jolt(way)
		var side := Basis(Vector3.UP, -walker.eye.yaw) * -way
		feel.hit(Vector2(side.x, side.z), hurt / 22.0)
	else:
		var o: KvSurvivor = others[who]
		o.body.velocity += way
		o.look.jolt(way)
		o.hit_by(by)
		if by == "me":
			KvPrefs.buzz("buzz_hit", 60 if heavy else 30, 0.9)
			walker.screen.hit_mark(heavy)


# ---------------------------------------------------------------- voices (S-27)

const EARS := ["off", "team", "near"]

## Whom you want to hear (the setting). In the middle of a night the server hears of it too.
func _ear_as_liked() -> void:
	var to := maxi(EARS.find(str(KvPrefs.v("hear"))), 0)
	if voice == null or voice.ear == to:
		return
	voice.ear = to
	if link and voice.is_inside_tree():
		link._do({"do": "ears", "v": to})


func _voices() -> void:
	voice = KvVoice.new()
	_ear_as_liked()
	voice.where = func(n: int) -> Vector3:
		var id := "p%d" % n
		return head_of(id) if others.has(id) and others[id].look.visible else Vector3.INF
	voice.walls = func(at: Vector3) -> bool:
		return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(walker.eye.global_position, at, 1)).is_empty()
	if link:
		voice.send = link.voice
		voice.tell = link._do
		voice.open = link.near_voice
		link.spoken.connect(voice.hear)
		link._do({"do": "ears", "v": voice.ear})
	add_child(voice)
	walker.screen.voice = voice
	walker.screen.name_of_num = func(n: int) -> String: return name_of("p%d" % n) if others.has("p%d" % n) else ""
	walker.screen.face_of_num = func(n: int) -> String: return others["p%d" % n].look.who if others.has("p%d" % n) else ""
	walker.screen.mic_pressed.connect(func() -> void:
		voice.mates = _have_mates()
		voice.next_mic()
		Haptics.buzz(16, 0.4))
	walker.screen.ear_pressed.connect(func() -> void:
		voice.mates = _have_mates()
		voice.next_ear()
		KvPrefs.put("hear", EARS[voice.ear])
		Haptics.buzz(16, 0.4))


func _have_mates() -> bool:
	return rules.people.values().any(func(p: KvSurvive.Person) -> bool: return p != rules.people.me and p.team == rules.people.me.team)


## From their own eyes or from behind: chosen once, kept for every night.
func _keep_view(own: bool) -> void:
	var c := ConfigFile.new()
	c.load(SAVE)
	c.set_value("eye", "own", own)
	c.save(SAVE)


func _went_down(who: String) -> void:
	if who == "me" and room:                 # somebody of yours can still come
		walker.fallen = true
	if others.has(who):
		others[who].fists.stop()
	_say_fall(who, false)


## Everybody learns who felled whom (chapter 67).
func _say_fall(who: String, out: bool) -> void:
	var p: KvSurvive.Person = rules.people[who]
	var by := p.by if p.by == "me" or others.has(p.by) else ""
	if who != "me" and not others.has(who):
		return
	walker.screen.takedown.add({"who": who, "by": by, "with": p.with, "head": p.head, "out": out, "mine": by == "me", "ours": who == "me" or by != "" and by != "me" and rules.people[by].team == rules.people.me.team,
		"face": _look_of(who).who, "face_by": _look_of(by).who if by != "" else "", "name": name_of(who), "name_by": name_of(by) if by != "" else "", "look": str(_look_of(by).looks.get(p.with, "")) if by != "" else ""})
	if out and by != "" and rules.people.values().filter(func(q: KvSurvive.Person) -> bool: return q.state == "up" and q.team != rules.people[by].team).is_empty():
		var l := KvWakings.read(str(_look_of(by).looks.get(p.with, "")))
		if l and "soul" in l.powers:         # the last one of the night belongs to it
			add_child(KvGunLook.soul(l.kind, where(who), 1.0, l.design))


## The look of a gun in somebody's hands.
func look_on(who: String, gun: String) -> String:
	return str(_look_of(who).looks.get(gun, ""))


func _look_of(who: String) -> KvBody:
	return walker.look if who == "me" else others[who].look


## Until the server has checked names, a player is a number; the others have the names of the people they are (D-1900).
func name_of(who: String) -> String:
	if who == "me":
		return KvSigns.tr_s("You")
	if room and str(room.m.names.get(who, "")) != "":
		return room.m.names[who]
	if others[who].real:
		return KvSigns.tr_s("Player %d") % (others[who].num + 1)
	return "%s %s" % [str(others[who].look.who).trim_prefix("p_").capitalize(), who.trim_prefix("p")]


func _went_out(who: String) -> void:
	_say_fall(who, true)
	if room and room.fell(who):
		return
	if link == null:
		_packs(who)
	if who == "me":
		walker.fallen = true
	if who == "me":
		_finish(false)


## All they had goes into their trunk, which stands there a moment later (D-1896).
func _packs(who: String) -> void:
	var f := fists_of(who)
	var has := {"coat": wear if who == "me" else others[who].wear}
	var by: String = rules.people[who].by
	if by == "me" or others.has(by):
		has.look = look_on(by, rules.people[who].with)      # a Living gun makes its own nest (chapter 67)
	var things := [f.of(0), f.of(1)].filter(func(d: Dictionary) -> bool: return not d.is_empty())
	if not things.is_empty():
		var one: Dictionary = things[0]
		has.merge({"arm": one.kind, "rounds": one.rounds, "spare": one.spare, "x": one.x})
	has.back = things[1] if things.size() > 1 else {}
	has.holds = []
	for k: String in f.pockets:
		for i in f.many(k):
			has.holds.append(k)
	if not things.is_empty() or not f.pockets.is_empty():
		f.pockets = {}
		f.sling(0, {})
		f.sling(1, {})
		f.hold("")
		holds.emit(who)
	if who != "me" and others[who].wear != "":
		others[who].wear = ""
		wears.emit(who)
	_leaves.append([KvTrunks.COMES_S, who, has])


func _trunks_come(dt: float) -> void:
	for p: Array in everybody():
		var b: PlayerBody = walker.body if p[0] == "me" else others[p[0]].body
		if b and b.is_on_floor():
			_stood[p[0]] = p[1]
	for l: Array in _leaves.duplicate():
		l[0] -= dt
		if l[0] > 0.0:
			continue
		_leaves.erase(l)
		var from := where(l[1])
		var b: PlayerBody = walker.body if l[1] == "me" else others[l[1]].body
		if b == null or not b.is_on_floor():     # into the water or a gap: up to where somebody can get it
			from = _stood.get(l[1], from)
		var turn := _dice.randf() * TAU
		trunks.put(trunks.spot(from, lane.doors.all.map(func(d: KvDoor) -> Vector3: return d.frame * Vector3(d.wide * 0.5, 0, 0))), turn, l[2], str(l[2].get("look", ""))).n = l[1]
		_is_gone(l[1])


## What your guns wear is unpacked while the night loads, and seen once under the ground: nothing halts when you pick one up.
func _warm_looks() -> void:
	for gun: String in walker.look.looks:
		if not KvGuns.is_gun(gun):
			continue
		var g := KvGunShape.held(gun)
		var word: String = walker.look.looks[gun]
		KvGunLook.dress(g, word)
		var l := KvWakings.read(word)
		if l:
			for at: String in ["near", "middle", "far"]:
				KvLiving.picture("%s_%s" % [l.kind, at])
			if "nest" in l.powers:
				var n := KvGunLook.nest(l.kind, l.design)
				g.add_child(n)
		walker.eye.add_child(g)
		g.position = Vector3(0, -0.6, -1.2)
		get_tree().create_timer(0.3).timeout.connect(g.queue_free)


## The rain has taken them; only the trunk is there.
func _is_gone(who: String) -> void:
	if others.has(who):
		others[who].gone_away = true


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
		KvLiving.stands = s
		for o: KvSurvivor in others.values():
			if not o.real:
				o.process_mode = Node.PROCESS_MODE_DISABLED if s else Node.PROCESS_MODE_INHERIT


func _physics_process(dt: float) -> void:
	var quick := dt * speed
	if link == null:
		dt = quick
	if _awake < 0.0:
		return
	_awake += dt
	var me: KvSurvive.Person = rules.people.me
	me.warmth = walker.needs.warmth
	_picks_up(dt)
	if link and link.on and fists.guard != _guarded:
		_guarded = fists.guard
		link.guard(_guarded)
	if link and link.on:
		link.look(wrapf(walker.eye.yaw + walker.eye.aside_look.x + PI - walker.facing, -PI, PI) if walker.eye.aside_look.length() > 0.05 else 0.0, dt)
	rules.step(quick)
	if link == null:
		_trunks_come(dt)
	if walker.screen.lean != 0 and walker.body.horizontal_speed() > KvPace.RUNS:      # whoever sprints has stood up straight
		walker.screen.lean = 0
	if link and walker.screen.lean != _lean_told:
		_lean_told = walker.screen.lean
		link.lean(_lean_told)
	_leans(dt)
	_fights(dt)
	if link == null:
		var aims := walker.eye.aims(head_of("me"))
		_threaten("me", aims[0], aims[1], dt)
		if not still():
			_elbows()
			_pale_elbows()
		_haunt(quick)
	_hand_s = maxf(_hand_s - dt, 0.0)
	if link == null and rules.phase == "storm" and me.state == "up" and hall.inside(walker.body.global_position):
		if not rules.may_enter("me"):
			_bot_gives_way()
		rules.enter("me")
	if link == null:
		for o: KvSurvivor in others.values():
			_in_water(o, flood.level)
	if link == null and me.state == "up":
		var deep := maxf(flood.deep(walker.body.global_position), KvShorePlan.deep(walker.body.global_position, 0.0, sea_out()))
		if deep > 0.05:
			walker.needs.into_water(deep / 1.4)


## A bot leaves its place to somebody real, except in the last minute.
func _bot_gives_way() -> void:
	if rules.left() < 60.0:
		return
	for o: KvSurvivor in others.values():
		if rules.people[o.id].state == "in":
			rules.give_back(o.id)
			o._go("away", null, hall.spot(false, o._rng))
			return


func _process(dt: float) -> void:
	if rules.people.is_empty():              # the server hasn't answered yet
		return
	var goal := KvNightKind.sky(rules.level, rules.phase, SKY)
	for i in 6:
		_now[i] = lerpf(_now[i], goal[i], 1.0 - exp(-dt * speed / (0.4 if rules.phase in ["still", "storm"] else 5.0)))
	var snow := white.now() if white else 0.0
	var sees: float = white.sees(_now[3]) if white else _now[3]
	air.rain = _now[0]
	air.wind = _now[1] + KvWhiteOut.WIND * snow
	air.temperature = _now[2]
	KvPrefs.paint(_air)
	_eyes_get_used(dt)
	walker.screen.line_bad = link.bad() if link else 0.0
	_power_goes()
	walker.needs.harsh = _now[4] if rules.people.me.state == "up" and _awake > LYING_S else 0.0
	walker.needs.cosy = 2.2
	for o: KvSurvivor in others.values():
		o.needs.harsh = _now[4]
		o.needs.cosy = 2.2
	var place := walker.surroundings()
	sound.roof = place.roof
	sound.walls = place.walls
	var frost := KvNightKind.has(rules.level, "frost")
	var falls: float = _now[0] * (0.0 if frost else 1.0)      # in a frost night it snows: softly, and white stays on the stones
	sound.rain = falls
	if opening != null and opening.is_on():
		KvBody.still = opening.still()
	if still():
		sound.hush = minf(sound.hush + dt / 0.12, 1.0)
	if absf(sound.rain - _wet) > 0.02:
		_wet = move_toward(_wet, sound.rain, dt * 0.2)
		lane.dress.rain(0.75 * _wet)
		cover.rain(0.75 * _wet)
		ashore.rain(0.75 * _wet)
		if lane.wide_look:
			lane.wide_look.weather(0.75 * _wet)
	var w := {"rain": falls, "wind": air.wind, "wind_dir": 75.0, "fog": sees, "quiet_minute": still(), "snow": clampf(_now[0] * 6.0 + snow, 0.0, 1.0) if frost else 0.0,
		"lit": 0.8 * smoothstep(60.0, 28.0, _now[3]) * (0.25 if mind.dark else 1.0) if KvNightKind.has(rules.level, "fog") else 0.4 * smoothstep(50.0, 25.0, sees) + 0.55 * snow if frost else 0.0}
	_rimes(frost)
	wet.weather(w)
	fog.weather(w)
	rain.weather(w)
	storm.weather(w)
	flood.weather({"wind": _now[1], "flood": _now[5]})
	shore.weather(_now[1])
	if lane.growth:
		lane.growth.weather(0.75 * _wet, KvGrowth.sways(_now[1]))
		lane.growth.stands = sound.hush         # when time stands, no leaf moves
		lane.towns.night(snappedf(0.75 * _wet, 0.02), lane.lights.power("line/city") if lane.lights else 1.0)
	shore.hear(walker.eye.global_position)
	isle.weather(_now[1], falls, sound.hush)
	isle.hear(walker.eye.global_position, place.roof, place.walls, dt, [walker.body.get_rid()])
	ashore.look_from(walker.eye.global_position)
	if rock and rock.since() >= 0.0:             # the sea runs out, and comes back in one wave
		flood.stand_at(KvRockPlan.sea(rock.since(), KvNightKind.sky(level, "storm", SKY)[5]))
		_sea_takes(dt)
	KvBody.wind = Vector3(sin(deg_to_rad(75.0)), 0, -cos(deg_to_rad(75.0))) * (0.5 + 0.45 * _now[1])
	KvBody.rain = 0.9 * falls
	_wind.volume_db = lerpf(-44.0, -7.0, clampf(air.wind / 15.0, 0.0, 1.0)) - 60.0 * sound.hush - 9.0 * float(place.walls)
	_wind.pitch_scale = 0.8 + 0.03 * _now[1]
	shelters.look_from(walker.eye.global_position)
	var eye := walker.eye.global_position
	var feet := others.values().filter(func(o: KvSurvivor) -> bool: return o.look.visible).map(func(o: KvSurvivor) -> Vector3: return o.at())
	feet.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(eye) < b.distance_squared_to(eye))
	wet.people([walker.body.global_position] + feet.slice(0, 5))
	stopped.update(dt, rules.walk_s(), eye)
	if not still():
		lane.doors.hand(walker.look, walker.body.global_position, dt)
		for o: KvSurvivor in others.values():
			if o.look.visible:
				lane.doors.hand(o.look, o.at(), dt)
	_knows_map(dt)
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
		_bolt_in = (randf_range(5.0, 11.0) if bad >= 1.0 else randf_range(16.0, 34.0)) / KvNightKind.flashes(rules.level)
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
	_hands_in -= dt
	if p.state == "up" and _pale_near(walker.body.global_position, KvStoppedMind.REACH + 0.1).is_finite() and not hall.inside(walker.body.global_position):
		feel.cold = move_toward(feel.cold, maxf(feel.cold, 0.75), dt * 2.0)      # a hand on you
		if _hands_in <= 0.0:
			_hands_in = 0.8
			feel.sound("whoosh", -9.0)
			Haptics.buzz(60, 0.5)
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
	if room:
		room.begin()
		if room.m.fights():
			feel.lids = 0.0
			_awake = LYING_S + 2.0
			return
	var at := _wake_at
	at.y = lane.plan.level(at.x, at.z) + 0.05
	walker.place(at, 0.15)
	feel.lids = 1.0
	walker.screen.enabled = false
	walker.rest = true
	walker.hold_eye = true
	walker.unseen = true
	walker.eye.top_level = true
	_awake = 0.0


## The server says where this body stands before the first step.
func wakes_at(at: Vector3) -> void:
	_wake_at = at
	walker.place(at, walker.eye.yaw)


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
	_map(false)
	walker.screen.let_go()
	walker.screen.enabled = false
	if room == null:
		tries = 0 if up else tries + 1
	write_down(up)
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
			walker.eye.look_at(hall.gate_at())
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
		if room:                             # how it ended for you, and then the room again
			room.finish()
			return
		level = KvStory.kept().level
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


## Your night goes into your story, once: Embers, the level, the numbers (D-1849).
func write_down(up: bool) -> void:
	if _written or room or not rules.people.has("me"):
		return
	_written = true
	var story := KvStory.kept()
	var d := deeds.night(rules, up)
	d.quit = _walked_out
	story.night(d)
	story.save()
	var purse := KvPurse.kept()
	var paid := purse.night("night:%d:%d" % [seed_, int(Time.get_unix_time_from_system() / 60.0)], d, story, -1.0, _used.keys().filter(func(k: String) -> bool: return _used[k] >= KvWakings.USED_S))
	purse.save()
	story.last.kauri = paid.kauri
	story.last.moti = paid.moti
	KvStory.news = story.last


## What somebody hits with: "" = bare hands.
func _with(who: String) -> String:
	return fists.arm if who == "me" else str(others[who].fists.arm) if others.has(who) else ""


func again() -> void:
	if KvMatch.together and link:            # the line is gone, or the match is: what you see is the table, or the room
		if room == null or not room.tally.shows_table():
			if room:
				room.leave()
			else:
				KvMatch.go_home()
				KvHomeFace.opens = "room"
				get_tree().change_scene_to_file.call_deferred(KvFireside.SCENE)
		return
	if _shares and rules.people.has("me") and rules.t > EARLY_S:
		write_down(rules.people.me.state == "in")      # the line was gone when it ended
	if _shares:
		level = 0                                # your own, from what is saved
	afresh.emit()
	if is_inside_tree() and get_tree().current_scene == self:
		get_tree().change_scene_to_file.call_deferred(KvFireside.SCENE if _written else "res://game/kv/survive/kv_survive_night.tscn")


func _sky() -> Node3D:
	var all := Node3D.new()
	var we := WorldEnvironment.new()
	_air = KvNight.night_air()
	we.environment = _air
	all.add_child(we)
	_moon = KvNight.night_moon()
	all.add_child(_moon)
	return all


## Away from every lamp eyes get used to the dark, as real ones do: you see who is out there (D-2019). Slowly, and beside lamps
## it is as before. Only the place decides it, never the phone: everybody sees the same.
const SEES_DARK := 2.3                        ## × brighter where no lamp is
const SEES_S := [1.6, 0.7]               ## s: into the dark, into the light
var _sees_dark := -1.0

func _eyes_get_used(dt: float) -> void:
	if lane.lights and lane.lights.lit() < 0.0:      # not known yet: whoever wakes on open land sees from the start
		return
	var to := lerpf(SEES_DARK, 1.0, smoothstep(0.01, KvLamps.BRIGHT, lane.lights.lit())) if lane.lights else 1.0
	_sees_dark = to if _sees_dark < 0.0 else lerpf(_sees_dark, to, 1.0 - exp(-dt / (SEES_S[0] if to > _sees_dark else SEES_S[1])))
	_air.tonemap_exposure = KvNight.EXPOSED * _sees_dark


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
