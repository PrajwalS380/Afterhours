class_name KvSurvivor
extends KvRunner
## Somebody else who wants to live (chapter 58, S-06). Same body, same cold, same rules as you. They know only what they
## can see or hear: a coat in a lit room, a roof that cracks, the bell. Five kinds: careful, greedy, helper, hunter, chaos.

const KINDS := ["careful", "greedy", "helper", "hunter", "chaos", "careful", "greedy", "helper", "careful", "chaos", "hunter"]
const BODIES := ["p_tara", "p_ishan", "sohan", "p_dev", "meera", "gopi", "p_zoya", "farid", "rukmini", "javed", "sen"]
const SEES := 24.0
const SKILL := {"careful": [0.10, 0.45, 0.8], "greedy": [0.15, 0.30, 1.0], "helper": [0.15, 0.40, 0.9], "hunter": [0.35, 0.60, 1.3], "chaos": [0.20, 0.25, 1.4]}      ## slips, guards (together), how busy the fists are
const SLOW := ["foot", "climb", "mast", "crawl"]
const PEACE_S := 50.0                    ## s at the beginning in which nobody has the strength to rob
const YOURS_S := 45.0                    ## s the coat nearest to you is left alone
const NOSE_M := 5.5
const GUNS_FROM := 3                      ## in the first two nights only you use one
const WATCHES := 0.6                     ## how often somebody with a gun and nothing to do goes up to a window
var _toss_in := 6.0
var _flees := false                      ## from a tin with a burning fuse
var gone_away := false                    ## their trunk stands where they fell
var _warns := false                      ## shoots to keep others away, not to take them out
static var as_level := 0                  ## a room says how good they are (KvMatch): as on this level. 0 = as the night
static var far_m := 40.0                  ## m from the eye: no picture of them, only their way

signal shot_at(kind: String)

var id := ""
var kind := "careful"
var night: Node                          ## KvSurviveNight
var needs := KvNeeds.new()
var wear := ""
var want := ""                           ## what they're after: coat, shelter, person, hall, away, ""
var goal: Variant = null                 ## coat dictionary, shelter id or person id
var hands := 0.0                         ## s they keep their hands up
var foe := ""
var angry_s := 0.0
var fists: KvFists
var _think_in := 0.0
var _needs_in := 0.0
var _hands_on := false
var _hold := 0.0                         ## s they're busy with their hands
var _rng := RandomNumberGenerator.new()
var _place := Vector2.INF
var _came := 0.0
var _lost_at := Vector3.INF
var _crumbs: Array[Vector3] = []         ## the way they came into this house, from the lane on
var _no_arm := false                     ## couldn't get at one: leaves it
var num := 0                             ## the same number on every phone of a shared night
var own_lean := 0                        ## −1, 1: they lean that way because they want to
var pitch := 0.0                         ## rad, how high they look
var real := false                        ## a player with a phone
var points_at := Vector3.ZERO            ## where a real one aims
var aims_at := ""                        ## whom the gun is for
var _aim_s := 0.0
var _crates := 0
var _had_crate := false                  ## one for each of them, the others stay shut for you and the rest
var _pry_s := 0.0                        ## s of work on a lid
var foe_near := ""                       ## the one before the fists
var _around := 0.0
var _step_in := 0.0
var _blow_in := 0.4
var _guard_s := 0.0
var _saw := 0
var low_s := 0.0                         ## s they stay down on their knees behind something, or to aim
var flat_s := 0.0                        ## s they lie on the ground: shots from far away
var slide_now := false                   ## out of the next run
var _stance_in := 0.0
var _burst_s := 0.0
var _stop_s := 0.0                       ## s they still stand and shoot on the way up
var _stop_in := 0.0
var _look_in := 0.0
var _sees_foe := ""
var _walk_s := 0.0                       ## a room's fight: nearer now, no more standing far away
var _cover := Vector3.INF                ## behind this they fight (KvHiding, D-1937)
var _cover_from := ""                     ## from whom
var _peek := Vector3.INF                 ## and from here they shoot: the same place, standing, or a step out of the wall's edge
var _via := Vector3.INF                  ## and round this corner they get there. INF: they're past it
var _cover_s := 0.0                      ## s since they chose it
var _cover_in := 0.0                     ## s until they look for one again
var _cover_tick := -1
var _down_s := 0.0                       ## s they stay down behind it
var _up_s := 0.0                         ## s they have been up to shoot
var _way_s := 0.0
var _rest_s := 0.0                       ## s they have been sitting safe


func begin(i: int, seed_: int, at_: Vector3) -> void:
	_rng.seed = hash([seed_, i])
	kind = KINDS[i % KINDS.size()]
	_think_in = _rng.randf_range(4.0, 20.0)      # they lie on the stones as you do, some longer
	place(at_, _rng.randf_range(-PI, PI))
	KvWorn.prepare(look)                     # so that putting on a coat later costs nothing
	needs.wet = 80.0
	needs.warmth = _rng.randf_range(65, 85)
	body.came_down.connect(_came_down)


## A leap from a roof: whoever decides over this body lets it hurt. A phone in a shared night only sees it.
func _came_down(deep: float) -> void:
	if night.link == null and KvWays.hurts(deep) > 0.0:
		night.rules.hurt(id, KvWays.hurts(deep), "", "wreck")


## In a room's fight nobody waits.
func _no_peace() -> bool:
	return night.rules.t > (PEACE_S if night.level < 10 else PEACE_S * 0.5) or night.rules.endless


## Back on their feet, somewhere else, with nothing in their head.
func stand_again(at_: Vector3, yaw: float) -> void:
	_let_go()
	want = ""
	foe = ""
	aims_at = ""
	foe_near = ""
	angry_s = 0.0
	hands = 0.0
	_hold = 0.0
	low_s = 0.0
	flat_s = 0.0
	_stop_s = 0.0
	trail = []
	next = 0
	nudge = Vector2.ZERO
	lost = false
	look.lie = 0.0
	needs.wet = 0.0
	needs.warmth = 100.0
	_think_in = _rng.randf_range(0.1, 0.6)
	place(at_, yaw)


func person() -> KvSurvive.Person:
	return night.rules.people.get(id)


func at2() -> Vector2:
	return Vector2(at().x, -at().z)


func _physics_process(dt: float) -> void:
	var p := person()
	if p == null:
		return
	_on_the_rock()
	_lost_the_stairs(dt)
	hurry = p.state in ["up", "in"] and _hold <= 0.0 and hands <= 0.0 and not night.still()
	super(dt)
	if night.still():
		return
	_hold = maxf(_hold - dt, 0.0)
	hands = maxf(hands - dt, 0.0) if p.state == "up" else 0.0
	angry_s = maxf(angry_s - dt, 0.0)
	_body_feels(dt, p)
	if fists.gun:
		if aims_at == "" or p.state != "up":
			fists.gun.held = false
			fists.gun.forget()
		fists.gun.step(dt)
	_crumb()
	_searches()
	_think_in -= dt
	if _think_in <= 0.0 and p.state == "up":
		_think_in = 0.35
		_decide(p)
	if want == "lift" and p.state == "up":
		_lifts(dt)
	if want == "person" and p.state == "up":
		_fight()
	elif p.state == "up" and (want == "hall" or fists.gun != null and night.level >= GUNS_FROM and want not in ["coat", "crate"] and _hold <= 0.0):
		_under_way(dt)
	if want == "watch" and aims_at == "" and _arrived():
		facing = rotate_toward(facing, _watch_yaw, dt * 4.0)
	_cover_in -= dt
	if _cover != Vector3.INF and _tick - _cover_tick > 12:      # something else matters more now; a step over a kerb is nothing else
		_leave_cover(1.0)
	if p.state == "up":
		_throws(dt)
		if not night.tosses.air.is_empty() or _flees:
			_from_the_tin()


## Twice a second: how warm and how wet.
func _body_feels(dt: float, p: KvSurvive.Person) -> void:
	_needs_in -= dt
	if _needs_in <= 0.0:
		_needs_in = 0.5
		needs.coat = KvClothes.KEEPS[wear]
		var inside: String = KvShelters.at(at())
		var around: Dictionary = {"roof": 1.0, "walls": 1.0, "fire": 1.0} if p.state == "in" else night.shelters.around(at(), {"roof": 0.0 if inside == "" else 1.0, "walls": 0.3, "fire": 0.0})
		needs.step(0.5, night.air, around, clampf(body.horizontal_speed() / KvPace.SPRINT, 0.0, 1.0))
		if p.state != "in":
			p.warmth = needs.warmth


## Up, on the knees, or flat (D-1835), with the same buttons as you.
func _stoop(c: InputCommand, dt: float) -> void:
	low_s = maxf(low_s - dt, 0.0)
	flat_s = maxf(flat_s - dt, 0.0)
	_stance_in -= dt
	if body.is_sliding() or body.is_climbing() or body.is_mantling():
		_stance_in = 0.25
		return
	if hands > 0.0 or foe != "" and angry_s > 0.0 and fists.gun == null or person().state != "up":
		low_s = 0.0                          # fists, and hands that are up, are for standing people
		flat_s = 0.0
		slide_now = false
	if slide_now and body.stance == PlayerBody.Stance.STAND and body.is_sprinting and body.horizontal_speed() >= PlayerBody.Tuning.SLIDE_MIN_SPEED and c.move.y > 0.5:
		slide_now = false
		c.buttons |= InputCommand.Flag.CROUCH
		_stance_in = 0.3
		return
	var to := PlayerBody.Stance.PRONE if flat_s > 0.0 else PlayerBody.Stance.CROUCH if low_s > 0.0 else PlayerBody.Stance.STAND
	if body.stance == to or _stance_in > 0.0:
		return
	_stance_in = 0.6
	if to == PlayerBody.Stance.PRONE or body.stance == PlayerBody.Stance.PRONE:
		c.action = InputCommand.Action.PRONE
	else:
		c.buttons |= InputCommand.Flag.CROUCH


## One thought: what is worst for me now?
func _decide(p: KvSurvive.Person) -> void:
	var rules: KvSurvive = night.rules
	if rules.endless:
		_hunt(p)
		return
	if night.room and _for_a_mate():
		return
	if lost:                                 # stuck: something else first
		_no_arm = _no_arm or want in ["arm", "crate"]
		lost = false
		if _lost_at.distance_to(at()) < 2.5:      # a second time at the same spot: not the way I came, but by the door
			_crumbs = [at()]
		_lost_at = at()
		_let_go()
		want = ""
		_stuck = 0.0
	if want == "coat" and (goal == null or not goal.free or kept_from(goal, id, rules.t)):
		want = ""
	if want == "coat" and at().distance_to(goal.at) < 1.9:
		wear = night.clothes.take(goal, id)
		look.wear(KvWardrobe.laden(wear))
		night.wears.emit(id)
		_hold = KvClothes.PUT_ON_S
		want = ""
		return
	if rules.bell and _wants_the_hall(rules):
		if want != "hall":
			_let_go()
			_go("hall", null, night.hall.spot(rules.phase == "storm" and night.hall.ready_() and rules.may_enter(id), _rng))
		elif rules.phase == "storm" and night.hall.ready_():
			if night.hall.inside(at()) and rules.may_enter(id):
				rules.enter(id)
				_go("hall", null, night.hall.seat(rules.taken - 1))
			elif night.hall.inside(at()) and not rules.may_enter(id):      # full for now: out again, and wait
				_came = 0.0
				if _arrived():
					_go("hall", null, night.hall.spot(false, _rng))
			elif rules.may_enter(id) and _came != 1.0:
				_came = 1.0
				_go("hall", null, night.hall.spot(true, _rng))
		return
	if foe != "" and angry_s > 0.0 and _alive(foe):
		if p.life < (72.0 if kind in ["careful", "helper"] else 40.0):
			_run_from(foe)
		elif want != "person" and not _parts(foe):
			_go_for(foe)
		return
	if want == "away" and not _arrived():
		return
	if want == "watch":
		_watch_s -= 0.35 if _arrived() else 0.0
		if _watch_s > 0.0:
			return
		want = ""
	if wear == "" or KvClothes.worth(wear) < 1.0 and kind == "greedy":
		if want == "coat":
			return
		var c := _nearest_coat()
		if not c.is_empty():
			_let_go()
			c.for = id
			_go("coat", c, Vector2(c.at.x, -c.at.z))
			return
		if kind in ["hunter", "chaos", "greedy"] and wear == "" and want != "person" and _no_peace() and rules.dares():
			var who := _somebody_with_a_coat()
			if who != "":
				_go_for(who)
				return
	if want == "shelter":
		var s: KvSurvive.Shelter = rules.shelters[goal]
		if s.stands and s.signs < (2 if kind == "careful" else 3):
			_rest_s += 0.35 if _arrived() else 0.0
			if _rest_s > _patience(p):       # some can't sit still, and that's what makes the night dangerous
				_rest_s = 0.0
				var who := _prey()
				if who != "":
					_go_for(who)
			return
		want = ""
	if want == "crate":
		if goal.open:
			want = ""
		elif _arrived() or at().distance_to(goal.stand) < 0.55 or _stuck > 0.8 and at().distance_to(goal.at) < 1.15 or _pry_s > 0.0 and at().distance_to(goal.at) < 1.3:      # some stand with their front to a cupboard: from the side then
			trail = []
			next = 0
			_hold = 0.5
			_pry_s += 0.35
			night.crates.pry(goal, minf(_pry_s / KvCrates.takes(goal), 1.0))
			if _pry_s >= KvCrates.takes(goal) * 1.25:
				_hold = 0.0
				night.crates.open(goal, id)
				_crates += 1
				_had_crate = night.level < 10 or _crates >= 3      # higher up they look on, until they have a gun
				want = ""
			return
		else:
			return
	if want == "look":                       # came for the noise: who opened it, and what is left?
		if not _arrived() and at().distance_to(goal) > 1.8:
			return
		want = ""
		var who := _prey()
		if who != "" and _no_peace() and rules.dares() and night.where(who).distance_to(at()) < 14.0:
			_go_for(who)
			return
	if p.life < 60.0 and night.others_near(id, 8.0) == 0:
		for d: Dictionary in night.crates.all:
			if d.bandage and d.at.distance_to(at()) < 2.4 and night.crates.bandage(d):
				rules.heal(id, KvCrates.HEALS)
				_hold = KvCrates.BANDAGE_S
				return
		if night.mend(id) or night.mend(id, "kit"):
			_hold = KvCrates.BANDAGE_S
			return
	else:                                    # something for later
		for d: Dictionary in night.crates.all + night.trunks.all:
			if d.open and d.at.distance_to(at()) < 2.0:
				for k: String in KvSupplies.KINDS:
					if fists.many(k) == 0:
						night.keep(d, k, id)
	if needs.warmth < 35.0 and night.mend(id, "tea"):
		_hold = 1.5
		return
	if want == "trunk":                      # what somebody else won't need any more
		if goal.open:
			want = ""
		elif at().distance_to(goal.at) < 1.5 or _arrived():
			_hold = KvTrunks.HOLD_S
			if at().distance_to(goal.at) < 2.2:
				night.trunks.open(goal, id)
			want = ""
		return
	if (wear == "" or fists.gun == null or fists.gun.empty()) and want not in ["person", "arm", "coat"] and (foe == "" or angry_s <= 0.0):
		var left_: Dictionary = night.trunks.nearest(at(), 14.0)
		if not left_.is_empty() and absf(left_.at.y - at().y) < 2.5 and left_.get("for", "") in ["", id] and not (night.level < 6 and left_.at.distance_to(night.where("me")) < 5.0):
			_let_go()
			left_["for"] = id
			_go("trunk", left_, Vector2(left_.at.x, -left_.at.z))
			return
	if not _had_crate and (wear == "" or (fists.arm == "" or fists.gun == null and night.level >= GUNS_FROM) and kind in ["greedy", "hunter", "chaos"]) and want != "person" and not _no_arm:
		var shut: Dictionary = night.crates.nearest(at(), lerpf(16.0, 28.0, clampf((night.level - 5) / 20.0, 0.0, 1.0)))
		if not shut.is_empty() and not (rules.t < YOURS_S and shut.at.distance_to(night.where("me")) < 12.0):
			_let_go()
			shut.for = id
			_pry_s = 0.0
			_go("crate", shut, Vector2(shut.stand.x, -shut.stand.z))
			return
	if want == "arm":
		if goal.free and at().distance_to(goal.at) < 1.9:
			night.pick_up(goal, id)
			want = ""
		elif not goal.free or _arrived():
			want = ""
		else:
			return
	if (fists.arm == "" or fists.gun == null and night.level >= GUNS_FROM) and kind != "helper" and want != "person" and not _no_arm:      # a stick nearby is worth a few steps
		var yours: Dictionary = night.arms.nearest(night.where("me")) if night.rules.t < YOURS_S and night.fists.arm == "" else {}
		for d: Dictionary in night.arms.lies:
			if KvGuns.is_gun(d.kind) and (night.level < GUNS_FROM or int(d.rounds) + int(d.spare) <= 0):
				continue
			if fists.arm != "" and not KvGuns.is_gun(d.kind):
				continue                     # a stick is put down for a gun only
			if d.free and d.for == "" and d.get("id") != yours.get("id") and d.at.distance_to(at()) < 14.0:
				_let_go()
				d.for = id
				_go("arm", d, Vector2(d.at.x, -d.at.z))
				return
	if want == "" or want == "away" and _arrived() or want == "person" and not _alive(str(goal)):
		if _to_a_window():
			return
		var to := _best_shelter(rules)
		if to != "":
			_go("shelter", to, night.place_in(to, id))
		else:
			_go("away", null, night.ground.stray(at2(), _rng))


## A fight of a room: nothing to find, nothing to fear, only the others.
func _hunt(p: KvSurvive.Person) -> void:
	if lost:
		lost = false
		_stuck = 0.0
		want = ""
	if p.life < 45.0 and _rng.randf() < 0.3 and night.mend(id):
		_hold = KvCrates.BANDAGE_S * 0.6
		return
	var who := foe if foe != "" and angry_s > 0.0 and _alive(foe) else _in_sight()
	var near := fists.gun == null or fists.gun.empty()
	if who != "":
		var gap := at().distance_to(night.where(who))
		if _walk_s > 0.0 and gap > 12.0:
			_walk_s -= 0.35
		elif _can_shoot(who, gap) or gap < (14.0 if near else 6.0):
			if want != "person" or str(goal) != who:
				_go_for(who)
			return
	if want == "person" and _walk_s <= 0.0 or want == "hunt" and not _arrived() and _came < 5.0:
		_came += 0.35
		return
	var far := INF
	who = ""
	for o: Array in night.foes_of(id):
		var d: float = o[1].distance_to(at()) * _rng.randf_range(0.75, 1.3)      # not all at the same one
		if o[0] != id and d < far:
			far = d
			who = o[0]
	if who == "":
		return
	var to: Vector3 = night.where(who)
	_came = 0.0
	_go("hunt", who, Vector2(clampf(to.x + _rng.randf_range(-7.0, 7.0), 3.0, 99.0), _rng.randf_range(-0.8, 0.8) if absf(to.z) < 2.0 else -to.z))


## A room with teams (chapter 66): whoever of mine lies there is helped up, and nobody of mine walks alone.
func _for_a_mate() -> bool:
	if foe != "" and angry_s > 0.0 or person().life < 30.0:
		return false
	var near := ""
	var far := 26.0
	var lead := Vector3.INF
	for who: String in night.room.m.all:
		if not night.mates(id, who):
			continue
		var gap: float = night.where(who).distance_to(at())
		if night.rules.people[who].state == "down" and gap < far and not _others_help(who):
			far = gap
			near = who
		if night.real(who) and night.rules.people[who].state == "up":
			lead = night.where(who)
	if near != "":
		if want != "lift" or str(goal) != near:
			_let_go()
			var p: Vector3 = night.where(near)
			_go("lift", near, Vector2(p.x, -p.z))
		return true
	if want == "lift":
		want = ""
	if lead.is_finite() and lead.distance_to(at()) > 16.0 and want in ["", "away", "shelter", "beside"] and not night.rules.bell:
		if want != "beside" or _arrived() or _place.distance_to(Vector2(lead.x, -lead.z)) > 12.0:
			_let_go()
			_go("beside", null, Vector2(clampf(lead.x + _rng.randf_range(-3.0, 3.0), 3.0, 99.0) if not night.ground.quarter else lead.x, -lead.z))
		return true
	if want == "beside" and _arrived():
		want = ""
	return false


func _others_help(who: String) -> bool:
	return night.others.values().any(func(o: KvSurvivor) -> bool: return o != self and o.want == "lift" and str(o.goal) == who and o.at().distance_to(night.where(who)) < 4.0)


## On the knees beside them, until they stand.
func _lifts(dt: float) -> void:
	if at().distance_to(night.where(str(goal))) < 1.9 and night.rules.people[str(goal)].state == "down":
		trail = []
		next = 0
		low_s = 0.5
		night.rules.lift(str(goal), dt, id)


## Careful ones go at the bell. The greedy wait for the storm, the hunters for you.
func _wants_the_hall(rules: KvSurvive) -> bool:
	if rules.phase == "storm":
		return kind not in ["hunter", "chaos"] or rules.t > rules.long * KvSurvive.STILL + KvSurvive.STILL_S + 25.0 or rules.taken >= rules.places / 2
	return kind in ["careful", "helper"]


## s until somebody who is warm and safe goes out again to take from others.
func _patience(p: KvSurvive.Person) -> float:
	if p.life < 40.0 or needs.warmth < 45.0 or not _no_peace() or not night.rules.dares():
		return INF
	return {"hunter": 12.0, "chaos": 20.0, "greedy": 34.0}.get(kind, 18.0 if wear == "" else INF)


## The nearest one worth robbing, also along the street: a better coat than mine. Hunters don't need a reason.
func _prey() -> String:
	var best := ""
	var far := 45.0
	for o: Array in night.foes_of(id):
		if o[0] == id or absf(o[1].y - at().y) > 2.5 or not (KvClothes.better(o[2], wear) or kind in ["hunter", "chaos"]):
			continue
		var d: float = o[1].distance_to(at()) - (12.0 if night.real(o[0]) else 0.0)      # you're the one who matters
		if d < far:
			far = d
			best = o[0]
	return best


## Is this coat left alone for a player who just woke up near it?
static func kept_from(c: Dictionary, who: String, t: float) -> bool:
	return c.get("kept", who) != who and t < float(c.get("kept_till", 0.0))


func _nearest_coat() -> Dictionary:
	var best := {}
	var far := 60.0
	for c: Dictionary in night.clothes.hang:
		if c.id == "coat/0" and night.rules.t < YOURS_S:
			continue
		if kept_from(c, id, night.rules.t):
			continue
		if not c.free or c.for not in ["", id] or not KvClothes.better(c.kind, wear) or c.at.y - at().y > 3.0:
			continue
		var d: float = c.at.distance_to(at())
		if d < far:
			far = d
			best = c
	return best


func _somebody_with_a_coat() -> String:
	var best := ""
	var far := SEES
	for o: Array in night.foes_of(id):
		if o[0] == id or o[2] == "" or not _alive(o[0]) or absf(o[1].y - at().y) > 2.0:
			continue
		var d: float = o[1].distance_to(at())
		if d < far:
			far = d
			best = o[0]
	return best


func _best_shelter(rules: KvSurvive) -> String:
	var best := ""
	var least := INF
	for s: KvSurvive.Shelter in rules.shelters.values():
		if not s.stands or s.signs > 0 or night.inside(s.id, id) >= s.holds:
			continue
		var d := at2().distance_to(KvShelters.of(s.id)[5]) + (0.0 if s.kind != "corner" else 14.0)
		if d < least:
			least = d
			best = s.id
	return best


func _alive(who: String) -> bool:
	var o: KvSurvive.Person = night.rules.people.get(who)
	return o != null and o.state == "up"


func _let_go() -> void:
	if want in ["coat", "arm", "crate", "trunk"] and goal != null and goal.for == id:
		goal.for = ""
	goal = null


func _go(what: String, thing: Variant, to: Vector2) -> void:
	want = what
	goal = thing
	_place = to
	_place_y = _high(what, thing)
	_route(to, _place_y)


var _watch_s := 0.0
var _watch_yaw := 0.0
var _place_y := INF                      ## how high the place lies, INF = on the ground


func _high(what: String, thing: Variant) -> float:
	if thing is Vector3:
		return thing.y
	if thing is Dictionary and thing.get("at") is Vector3:
		return thing.at.y - (0.55 if what == "coat" and not thing.get("lying", false) else 0.0)
	if what in ["hunt", "lift"] and thing is String and thing != "":
		return night.where(thing).y
	return INF


## On the upper floors of the big island's streets, or on the way there. False: nothing of this is about stairs.
func _over_stairs(to: Vector2, y: float) -> bool:
	if night.ground.wide == null:
		return false
	var end := KvShelters.world(to, night.lane.plan)
	end.y = y if is_finite(y) else end.y
	if KvTownFloors.up(_start) == "" and KvTownFloors.up(end) == "":
		return false
	var b := KvTownFloors.between(_start, end)
	next = 0
	_sure = 0
	_best = INF
	_stuck = 0.0
	if b.is_empty():
		want = ""
		return true
	var add := func(q: Vector3) -> void: trail.append({"p": q, "yaw": 0.0, "do": ""})
	for q: Vector3 in b.down:
		add.call(q)
	if KvTownFloors.up(_start) == "" or not b.down.is_empty():
		var a: Vector3 = b.down[-1] if b.down else _start
		var z: Vector3 = b.up[0] if b.up else end
		for q: Vector2 in night.ground.way(Vector2(a.x, -a.z), Vector2(z.x, -z.z)).slice(1):
			add.call(KvShelters.world(q, night.lane.plan))
	for q: Vector3 in b.up:
		add.call(q)
	return true


## With a gun, in a street with houses: a window upstairs, and a while there (O-4).
func _to_a_window() -> bool:
	if night.ground.wide == null or fists.gun == null or fists.gun.empty() or _rng.randf() > WATCHES:
		return false
	var p := Vector3.INF
	var most := 2                            # a window that shows nothing but the next wall is none
	for i in 10:
		var w := KvTownFloors.window(at(), _rng)
		if w.is_empty():
			return false
		var sees := 0
		for far: float in [7.0, 12.0, 18.0]:
			for side: float in [-0.5, 0.0, 0.5]:
				var to: Vector3 = w[0] + (w[1] as Vector3).rotated(Vector3.UP, side) * far
				to.y = night.lane.plan.level(to.x, to.z) + 1.3
				sees += 1 if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(w[0] + Vector3.UP * 1.55, to, 1)).is_empty() else 0
		if sees > most:
			most = sees
			p = w[0]
			_watch_yaw = atan2(w[1].x, w[1].z)
	if p == Vector3.INF:
		return false
	_watch_s = _rng.randf_range(18.0, 45.0)
	_go("watch", p, Vector2(p.x, -p.z))
	return want == "watch"


var _search := {}                        ## a way that is still being looked for: {to, y, book, trail}
var _start := Vector3.ZERO               ## where that way begins


## Plans the way there. On the big island a long one may take some ticks (KvGround.in_parts); until it is there they walk on:
## along the old way, or straight towards the place.
func _route(to: Vector2, y := INF) -> void:
	if not _search.is_empty() and is_same(_search.trail, trail) and (_search.y == y or absf(_search.y - y) < 0.5) and _search.to.distance_to(to) < 1.5:
		return                               # asked already
	_start = at()
	_search = {"to": to, "y": y, "book": {}, "trail": trail}
	if _searches():
		return
	if _arrived():
		var far := (KvShelters.world(to, night.lane.plan) - at()) * Vector3(1, 0, 1)
		trail = [{"p": at() + far.limit_length(30.0), "yaw": 0.0, "do": ""}]
		next = 0
		_search.trail = trail
	_sure = 0
	_best = INF
	_stuck = 0.0


## True: nothing to look for any more.
func _searches() -> bool:
	if _search.is_empty():
		return true
	if not is_same(_search.trail, trail):    # something else came up meanwhile, and they stopped
		_search = {}
		return true
	var was := [next, _sure, _best, _stuck, want]
	if _search.book.is_empty():
		_start = at()                        # not begun yet
	if night.ground.in_parts(_search.book, _plan.bind(_search.to, _search.y)):
		_search = {}
		return true
	trail = _search.trail
	next = was[0]
	_sure = was[1]
	_best = was[2]
	_stuck = was[3]
	want = was[4]
	return false


func _plan(to: Vector2, y: float) -> void:
	trail = []
	var from := Vector2(_start.x, -_start.z)
	if _over_stairs(to, y):
		return
	if want == "hall" and person().state == "in":      # already inside: straight to the fire
		trail = [{"p": KvShelters.world(to, night.lane.plan), "yaw": 0.0, "do": ""}]
		trail[0].p.y = _start.y
		next = 0
		_best = INF
		_stuck = 0.0
		return
	if night.rock != null and night.rock.ready_() and (night.rock.on_board(_start) or to.distance_to(Vector2(KvRockPlan.AT.x, -KvRockPlan.AT.y)) < KvRockPlan.FLAT):
		_up_the_rock(from, to)
		return
	var up := _start.y - KvShelters.world(from, night.lane.plan).y > 1.2      # KvRooms knows the ground floor only
	if (up or KvRooms.beside(from).x < 0) and absf(from.y) > 3.4 and from.y > -13.0 and _crumbs.size() > 1 and not (absf(to.x - from.x) < 5.0 and signf(to.y) == signf(from.y) and absf(to.y) > 1.6 and absf(from.y) < 5.0):
		for i in range(_crumbs.size() - 1, -1, -1):      # out of a house the way they came in
			trail.append({"p": _crumbs[i], "yaw": 0.0, "do": ""})
		from = Vector2(_crumbs[0].x, -_crumbs[0].z)
	for q: Vector2 in night.ground.way(from, to).slice(1):
		trail.append({"p": KvShelters.world(q, night.lane.plan), "yaw": 0.0, "do": ""})
	next = 0
	_sure = 0
	_best = INF
	_stuck = 0.0


var _planned_t := -100.0


## A fight or a shove has put them into a house, and their way still leads along the street outside.
func _plans_again() -> bool:
	if want == "" or night.rules.t - _planned_t < 12.0 or absf(at2().y) < KvGround.FRONT or trail.is_empty() or _may(at(), trail[clampi(_sure, 0, trail.size() - 1)].p):
		return false
	_planned_t = night.rules.t
	_route(_place, _place_y)
	return true


var _floor_s := 0.0


## They fell off a stair, or were pushed: what comes next lies a storey over or under them, far steeper than any stair. The old way
## counts for nothing then, and they plan from where they really are.
func _lost_the_stairs(dt: float) -> void:
	if night.ground.wide == null or want == "" or next >= trail.size() or not first.is_empty() or not body.is_on_floor() or trail[next].do != "":
		_floor_s = move_toward(_floor_s, 0.0, dt)
		return
	var gap: Vector3 = trail[next].p - at()
	if absf(gap.y) < 0.7 + 1.05 * Vector2(gap.x, gap.z).length() or KvTowns.of(at().x, at().z).is_empty():
		_floor_s = move_toward(_floor_s, 0.0, dt)
		return
	_floor_s += dt
	if _floor_s > 0.4:
		_floor_s = -3.0                          # not again at once
		_route(_place, _place_y)


## In a room of the lane the eyes see over a chair and past a stair: KvRooms knows where feet can go.
func _may(from: Vector3, to: Vector3) -> bool:
	var a := Vector2(from.x, -from.z)
	if absf(a.y) < KvGround.FRONT or a.y < -13.0 or a.y > 13.0 or from.y - KvShelters.world(a, night.lane.plan).y > 1.2:
		return true
	return KvRooms.open(a) and KvRooms.straight(a, Vector2(to.x, -to.z), KvRooms.BESIDE)


## Level 25: to the quay's edge, and then up one of the three ways, whichever still holds.
func _up_the_rock(from: Vector2, to: Vector2) -> void:
	var rock: KvRock = night.rock
	var me := _start - rock.body.position
	var taste := absi(hash(id)) % 3
	var steps := KvRockWay.from_here(me, taste, rock.since()) if rock.on_board(_start) else []
	var end := Vector3(to.x - rock.body.position.x, KvRockPlan.TOP, -to.y - rock.body.position.z)
	if want != "hall" and Vector2(end.x - me.x, end.z - me.z).length() < 3.0:      # somebody right beside them
		steps = [{"at": Vector3(end.x, me.y, end.z), "kind": "walk", "wreck": false, "breaks": 999.0}]
		end = steps[0].at
	elif Vector2(end.x, end.z).length() > KvRockPlan.FLAT:      # nobody goes down again: they wait just below the top
		if not steps.is_empty():
			steps = steps.slice(0, maxi(steps.size() - 2, 1))
			end = steps[-1].at
	if steps.is_empty() and not rock.on_board(_start):
		var quay := KvRockPlan.way()
		var walk: PackedVector2Array = night.ground.way(from, quay[0]).slice(1) if from.x > KvRockPlan.HINGE else PackedVector2Array()
		walk.append_array(quay.slice(1))
		for q in walk:
			trail.append({"p": KvShelters.world(q, night.lane.plan), "yaw": 0.0, "do": ""})
		steps = KvRockWay.from_foot(taste, rock.since() + from.distance_to(quay[2]) / KvRockWay.RUN)
		if steps.is_empty():                   # too late for them
			trail.clear()
	for step: Dictionary in steps:
		trail.append({"p": rock.body.position + KvRockWay.now_at(step, rock.since()), "yaw": 0.0, "do": "", "rock": step, "slow": step.kind in SLOW})
	if not steps.is_empty():
		trail.append({"p": rock.body.position + end, "yaw": 0.0, "do": "", "rock": {"at": end, "kind": "walk", "wreck": false, "breaks": 999.0}})
	next = 0
	_sure = 0
	_best = INF
	_stuck = 0.0


## The rock moves under their feet, and what they were going to step on may be gone.
func _on_the_rock() -> void:
	if night.rock == null or next >= trail.size() or not trail[next].has("rock"):
		return
	var s: float = night.rock.since()
	_see_in = 1.0                            # no short ways here
	for i in range(maxi(next - 1, 0), mini(next + 3, trail.size())):
		if trail[i].has("rock"):
			trail[i].p = night.rock.body.position + KvRockWay.now_at(trail[i].rock, s)
	var step: Dictionary = trail[next].rock
	if step.kind == "crawl":
		flat_s = 0.3
	if step.breaks < s + 1.0 and not body.is_climbing() and not body.is_mantling():
		_route(_place, _place_y)


func _crumb() -> void:
	var p := at()
	if absf(p.z) < 1.5 or p.z > 13.0 or _crumbs.is_empty():
		_crumbs = [p]
		return
	if p.distance_to(_crumbs[-1]) < 0.55:
		return
	for i in _crumbs.size():
		if p.distance_to(_crumbs[i]) < 0.55:      # been here: what came after was a detour
			_crumbs.resize(i + 1)
			return
	_crumbs.append(p)


func _arrived() -> bool:
	return next >= trail.size()


func _go_for(who: String) -> void:
	_let_go()
	want = "person"
	goal = who
	_came = 0.0


## Runs after them, hits when close, lets go when it takes too long.
func _fight() -> void:
	var who := str(goal)
	if not _alive(who):
		if night.rules.people.has(who) and night.where(who).distance_to(at()) < 2.0:
			var got: String = night.take_coat(who, id)
			if KvClothes.better(got, wear):
				wear = got
				look.wear(KvWardrobe.laden(wear))
				night.wears.emit(id)
				_hold = KvClothes.PUT_ON_S
		want = ""
		return
	if _parts(who):
		return
	var p: Vector3 = night.where(who)
	var gap := p.distance_to(at())
	_came += get_physics_process_delta_time()
	if gap > maxf(_reaches(), 50.0 - 2.0 * _came) or _came > 25.0 or absf(p.y - at().y) > 2.0 and not _can_shoot(who, gap):
		want = ""
		return
	if night.rules.endless and gap > 12.0 and _came > 5.0 and _cover == Vector3.INF:
		_walk_s = 3.5
		_came = 9.0
		want = "hunt"
		trail = []
		aims_at = ""
		return
	if fists.gun != null and _with_gun(who, gap):
		return
	if gap < 2.6 + fists.more():
		foe_near = who
		if night.gave_up(who):               # hands up: only the coat
			var got: String = night.take_coat(who, id)
			if KvClothes.better(got, wear):
				wear = got
				look.wear(KvWardrobe.laden(wear))
				night.wears.emit(id)
			want = ""
			foe = ""
		else:
			_box(who, gap)
	elif _arrived() or trail[-1].p.distance_to(p) > 1.5:
		_route(Vector2(p.x, -p.z), p.y)


## m at which this gun is worth a round. Every gun as far as in the first nights, a rifle across a valley.
func _reaches() -> float:
	return {"sr": 60.0, "dmr": 60.0, "ar": 45.0, "lmg": 45.0, "shotgun": 14.0}.get(str(fists.gun.numbers()["class"]), SEES) + (15.0 if fists.gun.numbers().has("glass") else 0.0) if (night.level >= 10 or night.rules.endless) and fists.gun != null else SEES


func _can_shoot(who: String, gap: float) -> bool:
	return fists.gun != null and not fists.gun.empty() and gap < _reaches() and night.sees(id, who)


## On the way to the last shelter, through streets and up the mountain, the fight goes on (D-1864): who has a gun stops where
## the feet are safe, shoots for a few seconds, runs on, loads while running. Who has none hits back at arm's length, no more.
func _under_way(dt: float) -> void:
	_stop_in -= dt
	_look_in -= dt
	var rules: KvSurvive = night.rules
	if hands > 0.0 or body.is_climbing() or body.is_mantling() or body.is_sliding() or not body.is_on_floor() or not _safe_here():
		_stop_s = 0.0
		aims_at = ""
		return
	if _look_in <= 0.0:
		_look_in = 0.4
		_sees_foe = foe if foe != "" and angry_s > 0.0 and _alive(foe) else ""
		if _sees_foe == "" and _cover != Vector3.INF and _alive(_cover_from):      # who ducks doesn't see them, and knows all the same that they are there (D-2030)
			_sees_foe = _cover_from
		if _sees_foe == "" and fists.gun != null and _no_peace():      # quiet ones only answer guns, and who comes too near
			_sees_foe = _in_sight(kind in ["careful", "helper"] and want != "watch")
		_warns = _sees_foe != foe and not rules.dares()
		if _sees_foe != "" and _cover == Vector3.INF and not night.sees(id, _sees_foe):
			_sees_foe = ""
	if _sees_foe == "" or not _alive(_sees_foe):
		_stop_s = 0.0
		aims_at = ""
		return
	if want != "hall" and _parts(_sees_foe):
		return
	var p: Vector3 = night.where(_sees_foe)
	var gap := p.distance_to(at())
	if fists.gun != null and not fists.gun.empty():
		if _cover == Vector3.INF and (fists.gun.rounds == 0 or fists.gun.loading != ""):      # loads while running, that's safer than standing
			_stop_s = 0.0
			aims_at = ""
			fists.gun.reload()
			return
		if _stop_s <= 0.0 and _stop_in <= 0.0:
			var stays := want == "shelter" and _arrived()      # who isn't going anywhere has nothing to lose by standing
			_stop_s = _rng.randf_range(2.2, 4.0) * (2.0 if stays else 1.0 if want == "hall" else 1.5)
			_stop_in = _stop_s + (_rng.randf_range(0.3, 1.2) if stays or want != "hall" else _rng.randf_range(1.0, 2.8))
		_stop_s = maxf(_stop_s - dt, 0.1 if _cover != Vector3.INF else 0.0)
		if _stop_s > 0.0 and gap < _reaches() and _with_gun(_sees_foe, gap):
			return
		aims_at = ""
	if gap < 2.0 and absf(p.y - at().y) < 1.0 and _sees_foe == foe:
		foe_near = foe
		_box(foe, gap)
		held_s = maxf(held_s, 0.1)
		nudge = Vector2.ZERO                 # nobody dances on a ledge


## Is this a place to stop for some seconds? Not on what breaks soon, nor in the middle of a gap or a crawl.
func _safe_here() -> bool:
	if night.rules.long - night.rules.t < 25.0:
		return false
	if night.rock == null or not night.rock.on_board(at()):
		return true
	if next >= trail.size() or not trail[next].has("rock"):
		return true
	var step: Dictionary = trail[next].rock
	return step.kind not in ["climb", "mast", "crawl", "jump"] and step.breaks > night.rock.since() + 9.0


## Not everybody at the same one: two at first, more of them higher up.
func _my_shot(who: String) -> bool:
	var many := 0
	for o: KvSurvivor in night.others.values():
		if o != self and o.aims_at == who:
			many += 1
	return many < 1 + night.level / 6 + (0 if night.real(who) and not night.rules.endless else 1)


## The nearest one to shoot at, higher or lower doesn't matter.
func _in_sight(only_armed := false) -> String:
	var best := ""
	var far := _reaches()
	for o: Array in night.foes_of(id):
		if o[0] == id or not _alive(o[0]) :
			continue
		var d: float = o[1].distance_to(at())
		if only_armed and d > (18.0 if night.level >= 10 else 11.0) and (night.fists_of(o[0]).gun == null or night.fists_of(o[0]).gun.empty()):
			continue                             # who comes this near is a danger, with or without
		if d < far and d > 1.5 and _my_shot(o[0]) and night.sees(id, o[0]):
			far = d
			best = o[0]
	return best


## A tin into somebody's corner, or fog between them and me (chapter 68). With or without a gun.
func _throws(dt: float) -> void:
	_toss_in -= dt
	if _toss_in > 0.0 or _hold > 0.0 or hands > 0.0 or body.is_climbing() or fists.many("boom") + fists.many("fog") == 0:
		return
	_toss_in = 0.8
	var who := ""
	var far := 19.0
	for o: Array in night.foes_of(id):
		var d: float = o[1].distance_to(at())
		if o[0] != id and d < far and d > 5.0 and _alive(o[0]) and (d > 8.5 or fists.many("fog") > 0) and absf(o[1].y - at().y) < 2.5 and night.sees(id, o[0]):
			far = d
			who = o[0]
	if who == "" or night.gave_up(who):
		return
	if fists.many("fog") > 0 and person().life < 50.0 and (who == foe or night.fists_of(who).gun != null):
		night.toss(id, "fog", _lob((night.where(who) - at()) * 0.35))
		_toss_in = 20.0
	elif far > 8.5 and fists.many("boom") > 0 and (who == foe or kind in ["hunter", "chaos", "greedy"] and night.rules.dares()):
		if _rng.randf() < 0.6:
			night.toss(id, "boom", _lob(night.where(who) - at()))
			_hold = 0.5
		_toss_in = _rng.randf_range(6.0, 13.0)


## One with a burning fuse rolls up: away from it, or flat on the ground where there's no way.
func _from_the_tin() -> void:
	var from := Vector3.INF
	for d: Dictionary in night.tosses.air:
		if d.kind == "boom" and d.left < 2.5 and d.at.distance_to(at()) < 7.0:
			from = d.at
	if from == Vector3.INF:
		if _flees:
			_flees = false
			nudge = Vector2.ZERO
		return
	if body.is_climbing() or body.is_mantling():
		return
	_flees = true
	var way := ((at() - from) * Vector3(1, 0, 1)).normalized()
	var ahead := at() + way * 1.3
	var ray := PhysicsRayQueryParameters3D.create(ahead + Vector3.UP * 0.9, ahead - Vector3.UP * 0.5, 1)
	var chest := PhysicsRayQueryParameters3D.create(at() + Vector3.UP * 0.9, ahead + Vector3.UP * 0.9, 1)
	var space := body.get_world_3d().direct_space_state
	if way == Vector3.ZERO or space.intersect_ray(ray).is_empty() or not space.intersect_ray(chest).is_empty():
		nudge = Vector2.ZERO
		flat_s = 1.0
		return
	low_s = 0.0
	flat_s = 0.0
	held_s = 0.0
	var turned := way.rotated(Vector3.UP, -(facing - PI))
	nudge = Vector2(turned.x, -turned.z)


## Which way to throw so that it comes down there. A little beside it: nobody is perfect.
func _lob(to: Vector3) -> Vector3:
	to += Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.6, 1.6))
	var flat := Vector2(to.x, to.z).length()
	var up := 0.5 * asin(clampf(flat * KvSupplies.DOWN / (KvSupplies.SPEED * KvSupplies.SPEED), 0.0, 1.0)) - 0.20 - 0.10
	return (Vector3(to.x, 0, to.z).normalized() * cos(up) + Vector3.UP * sin(up)).normalized()


## Stands, raises it, takes a breath you can see, fires. Who is behind a wall is safe.
func _with_gun(who: String, gap: float) -> bool:
	var g := fists.gun
	var dt := get_physics_process_delta_time()
	if g.empty():
		var two: Dictionary = fists.slung[1 - fists.place]
		if int(two.get("rounds", 0)) + int(two.get("spare", 0)) > 0:
			night.select(id, 1 - fists.place)      # the other one
		else:
			night.let_fall(id)
		aims_at = ""
		return false
	if _behind(who, gap, dt):
		return true
	if gap < 1.5 or gap > _reaches() or not night.sees(id, who):
		_aim_s = 0.0
		return false
	foe_near = who
	if want != "person":                     # on the way: stands still, the way isn't forgotten
		held_s = maxf(held_s, 0.1)
		nudge = Vector2.ZERO
	else:
		trail = []
		next = 0
		nudge = Vector2(0.35 * _around, 0.0) if _cover == Vector3.INF else Vector2.ZERO
	if night.gave_up(who):
		return false
	if aims_at != who:
		aims_at = who
		_aim_s = 0.0
	if g.rounds == 0 or g.loading != "":
		g.reload()
		_aim_s = 0.0
		return true
	g.point()
	_burst_s -= dt
	g.held = _burst_s > 0.0
	if gap > 7.0 and kind != "chaos" and _cover == Vector3.INF:          # far enough: a knee on the ground makes the hand calm
		low_s = 0.8
	_aim_s += dt
	var keen := sharp(night.level) if night.real(who) else 1.0
	if _aim_s > lerpf(1.7, 0.75, clampf(keen, 0.0, 1.0)):
		if g.pull():
			shot_at.emit(g.kind)
			_burst_s = 0.0 if gap > 32.0 and g.numbers().has("one") else _rng.randf_range(0.25, 0.60)      # with an automatic one: a few, not the whole magazine
			if _cover != Vector3.INF and _rng.randf() < 0.6:
				_up_s = maxf(_up_s, UP_S - _burst_s - 0.15)      # and down again
		_aim_s = lerpf(1.7, 0.75, clampf(keen, 0.0, 1.0)) - _rng.randf_range(0.5, 1.4)
	return true


const UP_S := 3.2                        ## s they stay up at most

## Behind something low: there, down, up for a few rounds, down again; loads where nobody sees it. True: nothing else to do now.
func _behind(who: String, gap: float, dt: float) -> bool:
	var g := fists.gun
	var space := body.get_world_3d().direct_space_state
	var eye: Vector3 = night.where(who) + Vector3.UP * 1.5
	if _cover == Vector3.INF:
		if _cover_in > 0.0 or gap < 6.0 or gap > _reaches() or body.is_climbing() or night.gave_up(who):
			return false
		_cover_in = 1.4
		if _rng.randf() > 0.45 + 0.5 * sharp(night.level) or not night.sees(id, who):
			return false
		var found: Array = night.hiding().near(space, at(), eye, 12.0 if _has_time() else 5.0)
		if found.is_empty():
			return false
		_cover = found[0]
		_cover_from = who
		_peek = found[1]
		_via = found[2]
		_cover_s = 0.0
		_way_s = 0.0
		_up_s = 0.0
		_down_s = _rng.randf_range(0.3, 0.9)
		_look_cover = 0.6
	_cover_tick = _tick
	_cover_s += dt
	_look_cover -= dt
	if gap < 4.5 or _cover_s > (16.0 if _has_time() else 7.0):
		_leave_cover(5.0)
		return false
	if _look_cover <= 0.0:
		_look_cover = 0.6
		if not KvHiding.hides(space, _cover, eye, _peek != _cover):      # they have come round it
			_leave_cover(0.2)
			return false
	foe_near = who
	var edge := _peek != _cover
	if _via != Vector3.INF and ((_via - at()) * Vector3(1, 0, 1)).length() < 0.3:
		_via = Vector3.INF
	var to := ((_via if _via != Vector3.INF else _peek if edge and _down_s <= 0.0 else _cover) - at()) * Vector3(1, 0, 1)
	if to.length() > (0.15 if edge else 0.28):
		_way_s += dt
		if _way_s > 5.0:
			_leave_cover(6.0)
			return false
		low_s = 0.0
		flat_s = 0.0
		held_s = 0.0
		aims_at = ""
		var turned := to.normalized().rotated(Vector3.UP, -(facing - PI))
		nudge = Vector2(turned.x, -turned.z) * clampf(to.length() / 0.6, 0.35, 1.0)
		return true
	_way_s = 0.0
	nudge = Vector2.ZERO
	held_s = maxf(held_s, 0.1)
	if want == "person":
		trail = []
		next = 0
	if g.rounds == 0 or g.loading != "":
		g.reload()
		_down_s = maxf(_down_s, 0.3)
	if _down_s > 0.0:
		_down_s -= dt
		_up_s = 0.0
		_aim_s = 0.0
		aims_at = ""
		low_s = 0.0 if edge else 0.25
		return true
	_up_s += dt
	low_s = 0.0
	if _up_s > UP_S:
		if not night.sees(id, who):          # gone from there: after them
			_leave_cover(4.0)
			return false
		_down_s = _rng.randf_range(0.7, 1.9)
	if body.stance != PlayerBody.Stance.STAND or not night.sees(id, who):
		_aim_s = 0.0
		return true
	return false                             # up, and there they are


var _look_cover := 0.0


## Nobody waits for them at the end of their way.
func _has_time() -> bool:
	return want in ["person", "look", "away", "hunt", ""]


func _leave_cover(for_s: float) -> void:
	_cover = Vector3.INF
	_cover_in = for_s
	_down_s = 0.0
	nudge = Vector2.ZERO


## Degrees beside the target.
func off_by() -> float:
	var keen := sharp(night.level) if night.real(aims_at) else 0.8
	var fast: float = (night.walker.body if aims_at == "me" else night.others[aims_at].body).horizontal_speed()
	var gap := at().distance_to(night.where(aims_at))
	var spares: bool = not night.real(aims_at) and gap > 4.0 and (_warns or not night.rules.dares())
	var wide := clampf(rad_to_deg(atan(2.4 / maxf(gap, 1.0))), 11.0, 24.0) if spares else 0.0      # enough have fallen for now: rounds that keep heads down, also in anger (D-1893, D-1929)
	return wide + lerpf(6.0, 1.8, clampf(keen, 0.0, 1.3)) * [1.0, 0.8, 0.7][body.stance] * (0.55 if fists.gun != null and fists.gun.numbers()["class"] in ["sr", "dmr"] and at().distance_to(night.where(aims_at)) > SEES else 1.0) + 0.55 * fast + 2.0 * look.cold


## How good they are against you: 0.3 in your first night, as good as against each other at level 12, better only far up.
static func sharp(level: int) -> float:
	level = as_level if as_level > 0 else level
	return lerpf(0.3, 1.0, clampf((level - 1) / 11.0, 0.0, 1.0)) + 0.35 * clampf((level - 25) / 300.0, 0.0, 1.0)


## Around the other, near, away again, and a blow when it's worth one. Only one at a time goes for you in the first nights.
func _box(who: String, gap: float) -> void:
	var dt := get_physics_process_delta_time()
	_step_in -= dt
	_blow_in -= dt
	if _step_in <= 0.0:
		_step_in = _rng.randf_range(0.5, 1.2)
		_around = _rng.randf_range(-0.75, 0.75)
	var mine: bool = night.my_turn(id, who)
	var want_m := 1.35 + fists.more() if mine else 2.2
	nudge = Vector2(_around, clampf((gap - want_m) * 1.6, -0.8, 1.0)).limit_length(1.0)
	var f: KvFists = night.fists_of(who)
	var keen := sharp(night.level) if night.real(who) else 1.0
	if f.blows != _saw and f.winding() and gap < KvFists.STEP_IN + f.more():      # that's a heavy one coming
		_saw = f.blows
		var luck := _rng.randf() / maxf(keen, 0.01)
		if luck < SKILL[kind][0]:
			fists.slip(1.0 if _rng.randf() < 0.5 else -1.0)
		elif luck < SKILL[kind][1]:
			fists.guard = true
			_guard_s = 0.7
	elif f.blows != _saw and f.coming() and gap < KvFists.STEP_IN + f.more():      # quick ones, one after another: the good ones see the beat
		_saw = f.blows
		if _rng.randf() < 0.5 * (keen - 0.3):
			fists.guard = true
			_guard_s = 0.45
			_blow_in = minf(_blow_in, 0.5)
	_guard_s -= dt
	if _guard_s <= 0.0:
		fists.guard = false
	if mine and _blow_in <= 0.0 and gap < 1.75 + fists.more() and fists.ready_() and not fists.guard:
		var open: bool = f.open_s > 0.0
		fists.blow((open and _rng.randf() < keen) or _rng.randf() < 0.24 * keen)
		_blow_in = _rng.randf_range(0.55, 1.5) / (float(SKILL[kind][2]) * lerpf(0.35, 1.0, keen))


## Enough have fallen for now, and these two stand nose to nose: both get away, and go on from a distance (D-1929). Nobody does
## that with a player.
func _parts(who: String) -> bool:
	if night.real(who) or night.rules.dares():
		return false
	if want == "away" and not _arrived():
		return true if night.where(who).distance_to(at()) < NOSE_M else false
	if night.where(who).distance_to(at()) > NOSE_M:
		return false
	_let_go()
	aims_at = ""
	var p: Vector3 = night.where(who)
	var from := at2()
	var best := from
	var most := -INF
	for i in 5:                              # of some places the one farthest from them, but not a journey
		var q: Vector2 = night.ground.stray(from, _rng)
		var good := minf(q.distance_to(Vector2(p.x, -p.z)), 22.0) - from.distance_to(q) * 0.3
		if good > most:
			most = good
			best = q
	_go("away", null, best)
	return true


func _run_from(who: String) -> void:
	if want == "away" and not _arrived():
		return
	var p: Vector3 = night.where(who)
	if p.distance_to(at()) < 2.2 and kind != "hunter" and hands <= 0.0 and wear != "":
		hands = 5.0                          # not worth dying for
		return
	var way := 1.0 if at().x > p.x else -1.0
	if at().x > 96.0:
		way = -1.0
	elif at().x < 8.0:
		way = 1.0
	_let_go()
	_go("away", null, Vector2(clampf(at().x + way * 24.0, 3.0, 99.0), 0.4))


## A lid came off somewhere. Whoever takes from others, or still has nothing, goes there.
func hears(where_: Vector3, may := true) -> bool:
	if person().state != "up" or night.rules.bell or want in ["person", "coat", "crate"] or foe != "" and angry_s > 0.0:
		return false
	if not may or kind in ["careful", "helper"] and wear != "":
		gaze = where_
		gaze_s = 2.5
		return false
	if at().distance_to(where_) > night.crates.heard(where_) * (1.0 if kind == "hunter" else 0.75):
		return false
	_let_go()
	_go("look", where_, Vector2(where_.x, -where_.z))
	return true


## A shot. Most run from it, away from where it came. One with a gun of their own comes nearer, to where they can see.
func hears_shot(where_: Vector3) -> void:
	if person().state != "up" or night.rules.bell or night.rules.endless or foe != "" and angry_s > 0.0:
		return
	var gap := at().distance_to(where_)
	if fists.gun != null and not fists.gun.empty() and kind in ["hunter", "chaos", "greedy"]:
		_let_go()
		_go("look", where_, Vector2(where_.x + (9.0 if at().x > where_.x else -9.0), 0.6))
		return
	gaze = where_ + Vector3.UP * 1.4
	gaze_s = 1.2
	if KvShelters.at(at()) != "":            # who sits in a house stays low
		low_s = _rng.randf_range(3.0, 6.0)
		return
	if gap > 14.0 and kind in ["careful", "helper"] and want != "away":      # far away, and nobody knows from where: down
		flat_s = _rng.randf_range(1.6, 3.0)
		held_s = flat_s
	if gap < 26.0:
		slide_now = gap < 14.0 and _rng.randf() < 0.5
		_let_go()
		_go("away", null, Vector2(clampf(at().x + (24.0 if at().x > where_.x else -24.0), 3.0, 99.0), _rng.randf_range(-0.8, 0.8)))


## A gun points at me from here. With nothing to answer it, a coat isn't worth it.
func at_gunpoint(who: String, seconds: float) -> void:
	if fists.gun != null or hands > 0.0 or night.rules.endless:
		return
	if kind == "chaos" or kind == "hunter" and person().life > 60.0:      # not these: they run, zigzag
		if seconds > 0.6 and want != "away":
			_let_go()
			var from: Vector3 = night.where(who)
			_go("away", null, Vector2(clampf(at().x + (20.0 if at().x > from.x else -20.0), 3.0, 99.0), _rng.randf_range(-0.9, 0.9)))
		return
	if seconds > {"careful": 0.35, "helper": 0.35}.get(kind, 0.8):
		_let_go()
		want = ""
		trail = []
		next = 0
		nudge = Vector2.ZERO
		fists.stop()
		hands = 4.0
		gaze = night.where(who) + Vector3.UP * 1.5
		gaze_s = 4.0


## rad, how far the head is turned from the chest: for the other phones.
func head_turn() -> float:
	if gaze_s <= 0.0 or not gaze.is_finite():
		return 0.0
	return wrapf(atan2(gaze.x - at().x, gaze.z - at().z) - facing, -PI, PI)


func _pries() -> bool:
	return want == "crate" and _pry_s > 0.0


## Somebody hit me.
func hit_by(who: String) -> void:
	foe = who
	angry_s = 14.0
	held_s = 0.22
	if _cover != Vector3.INF:
		_down_s = maxf(_down_s, _rng.randf_range(0.8, 1.6))      # head down
	_think_in = minf(_think_in, 0.3)


## They move by their own head here (KvPeer: what the server said).
func link_less() -> bool:
	return not body.puppet


var low_ := false                         ## slides, as the server told


func _process(dt: float) -> void:
	var far: float = night.walker.eye.global_position.distance_to(at())
	var p := person()
	look.visible = not gone_away and far * night.walker.eye.nearer() < far_m and p != null      # a glass brings them near
	if night.still() and not real:
		return
	if not look.visible:                     # nobody sees the picture, but a blow goes where the chest points
		_turn(dt, at())
		return
	look.lie = move_toward(look.lie, 1.0 if p.state in ["down", "out"] else 0.0, dt / 0.9)
	KvWalker.low_as(look, body, dt, low_)
	if link_less():
		look.crouch = move_toward(look.crouch, 1.0 - 0.84 * look.rise if body.stance == PlayerBody.Stance.CROUCH else 0.0, dt * 3.5)
	look.hands_up = move_toward(look.hands_up, 1.0 if hands > 0.0 else 0.0, dt * 3.0)
	look.cold = move_toward(look.cold, needs.looks_cold(), dt * 0.5)
	look.sit = move_toward(look.sit, 1.0 if p.state == "in" and (_arrived() or lost) else 0.0, dt * 2.5)
	look.kneel = move_toward(look.kneel, 1.0 if _pries() else 0.0, dt * 3.0)
	if hands > 0.0 and gaze_s > 0.0:         # turned to whoever holds the gun
		facing = rotate_toward(facing, atan2(gaze.x - at().x, gaze.z - at().z), dt * 6.0)
	if _pries() and goal is Dictionary:
		facing = rotate_toward(facing, atan2(goal.at.x - at().x, goal.at.z - at().z), dt * 8.0)
		night._at_lid(look, goal)
		look.grip = 1.0
		_hands_on = true
	elif _hands_on:
		look.reach_k = [0.0, 0.0]
		_hands_on = false
	var g := fists.gun
	if g and p.state == "up" and fists._now.is_empty() and want != "crate":
		var eye := look.bone_at("head") + Vector3(0, 0.05, 0)
		var to: Vector3 = night.feet_of(aims_at).lerp(night.head_of(aims_at), 0.76) if g.up > 0.0 and aims_at != "" else eye + Vector3(sin(facing), 0, cos(facing))
		g.pose(at(), facing, eye, (to - eye).normalized())
	look.set_wet(needs.wet / 100.0)
	super(dt)


## How fast they go by themselves. A player who is only being shoved has no pace (KvGuest).
func own_pace() -> Vector3:
	return body.velocity
