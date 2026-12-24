class_name KvChase
extends Node3D
## Two people want the paper you have (piece 21, chapter 44, 9:40 to 13:00): a whistle, another one answers, then they run.
## They follow the way you went. Out of their sight for a while, and they've lost you. Being caught costs time and warmth,
## never a clue. One of the two can be talked to.
## Took you the note at the fire, it begins there (D-1771): one whistles in Crab Alley, one in the pump court, Farid looks up
## at the roof. The way out is the ladder. At the edge of the godown they give up when they aren't close.

const FROM := 9.5                        ## minutes of the night
const UNTIL := 22.0
const WARN_S := 3.2
const LOST_S := 9.0                      ## out of sight for so long …
const LOST_M := 12.0                     ## … and so far away
const LONG_S := 110.0                    ## nobody runs for longer
const CATCH_M := 1.15
const ALLEY := [Vector3(13.6, 0, -5.4), Vector3(13.6, 0, -12.2)]        ## out of Crab Alley: where he starts, where he can see the court
const PUMPS := [Vector3(41.1, 0, -5.0), Vector3(41.1, 0, -11.6)]        ## out of the pump court, when you're up the ladder: it's beside it
const CLIMBED := 3.0                     ## m above the court
const SHAKEN_M := 7.0
const COULD := ["javed", "sohan", "gopi", "hari", "sen", "bharucha"]

signal ended(how: String)                ## lost, talked, gave, dodged_on, pushed, stopped

var night: KvNight
var state := ""                          ## "", whistle, run, caught
var runners: Array[KvRunner] = []
var trail: Array = []
var done := false                        ## once a night
var soon := -1.0                         ## s until it starts, after the paper was taken
var talker := ""                         ## the one who listens
var by: KvRunner                         ## who caught you
var from_fire := false                   ## it began in the back court
var _late := ""                          ## the one who still waits in the pump court
var _t := 0.0
var _unseen := 0.0
var _touch := 0.0
var _way_was := false
var _climb_was := false
var _floor_was := Vector3.ZERO
var _dodges := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	night.case.round_.chosen.connect(func(what: String) -> void:
		if state == "caught":
			_answer(what))
	night.case.round_.ran_out.connect(func() -> void:
		if state == "caught":
			_answer(""))


func new_night() -> void:
	stop("stopped")
	done = false
	soon = -1.0


## Who could be sent after you tonight: nobody who matters in your case.
func who() -> Array:
	var c := night.case
	return COULD.filter(func(id: String) -> bool:
		return id != c.carrier and id != night.sleeper.who and id not in c.told_by.values() and c.book.suspect_name(id) == "" and night.folk.people.has(id))


func _on_street() -> bool:
	var p := night.walker.body.global_position
	return absf(p.z) < 1.5 and p.x > 4.0 and p.x < 108.0 and absf(p.y - night.lane.plan.street(p.x)) < 0.4


func _in_court() -> bool:
	var p := night.walker.body.global_position
	return night.link == null and p.z < -10.6 and p.x > 14.0 and p.x < 42.0 and absf(p.y - KvLanePlan.COURT) < 0.4


func _free() -> bool:
	var c := night.case
	return c.page == null and not c.away and not c.round_.is_open() and c.holdup.deal_of("you") == 0 and not night.moment.on and not night.in_past() and night.corner.sitting == ""


func _physics_process(dt: float) -> void:
	match state:
		"":
			if soon > 0.0:
				soon = maxf(soon - dt, 0.001)
			var time := night.minute >= FROM and night.minute < UNTIL and night.case.book.clues.size() >= 2 or soon == 0.001
			if time and not done and (_on_street() or soon == 0.001 and _in_court()) and _free() and night.case.book.state == "open" and not who().is_empty():
				start()
		"whistle":
			_t += dt
			_mark()
			if _t > WARN_S:
				_run()
		"run":
			_t += dt
			_mark()
			_hunt(dt)
	if state == "caught":
		night.walker.screen.move = Vector2.ZERO


func start() -> void:
	from_fire = _in_court()
	_late = ""
	state = "whistle"
	done = true
	_t = 0.0
	_dodges = 0
	trail.clear()
	trail.append({"p": night.walker.body.global_position, "yaw": 0.0, "do": ""})
	var x := night.walker.body.global_position.x
	for side: float in [1.0, -1.0]:
		var at := Vector3(clampf(x + side * 30.0, 2.0, 116.0), 0, 0)
		at.y = night.lane.plan.street(at.x) + 2.0
		if from_fire:
			at = _floor((ALLEY if side > 0.0 else PUMPS)[0]) + Vector3.UP * 1.6
		get_tree().create_timer(0.1 if side > 0.0 else 1.3, false).timeout.connect(func() -> void: night.offers._sound("whistle", at))
	if from_fire:
		night.fire.warn()
	else:
		night.case.say.line("", tr("A whistle. Another one answers."), true, ["whistle", "run"])


## The ground below this place.
func _floor(p: Vector3) -> Vector3:
	var top := Vector3(p.x, night.lane.plan.street(p.x) + 1.8, p.z)
	var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 6.0, 1))
	return Vector3(p.x, KvLanePlan.COURT if r.is_empty() else r.position.y, p.z)


func _run() -> void:
	state = "run"
	_t = 0.0
	_unseen = 0.0
	_touch = 0.0
	night.case.say.line("Meera", tr("They want the paper. Up, quick!"), true, ["run", "up"])
	var ids := who()
	var me := night.walker.body.global_position
	if from_fire:
		_send(ids[0], _floor(ALLEY[0]) + Vector3.UP * 0.05, 0.0, [ALLEY[1]])
		_late = ids[1] if ids.size() > 1 else ""
		talker = ids[_rng.randi() % mini(ids.size(), 2)]
		return
	for i in mini(ids.size(), 2):
		var side := 1.0 if i == 0 else -1.0
		var x := me.x + side * (24.0 if i == 0 else 28.0)
		if x < 3.0 or x > 109.0:
			x = me.x - side * 31.0
		_send(ids[i], Vector3(x, night.lane.plan.street(x) + 0.05, 0.4 * side), PI / 2 if x > me.x else -PI / 2)
	talker = ids[_rng.randi() % mini(ids.size(), 2)]


func _send(id: String, at: Vector3, yaw: float, first := []) -> void:
	var r := KvRunner.new()
	r.who = id
	r.ways = night.walker.ways
	r.trail = trail
	r.first = first.duplicate()
	add_child(r)
	night.steps.listen(r.who, r.look, r.limbs)
	r.place(at, yaw)
	runners.append(r)
	night.folk.elsewhere[id] = r


## You're up: now the other one comes round the corner and takes the ladder after you.
func _second() -> void:
	if _late == "" or night.walker.body.global_position.y < KvLanePlan.COURT + CLIMBED:
		return
	_send(_late, _floor(PUMPS[0]) + Vector3.UP * 0.05, 0.0, [PUMPS[1]])
	_late = ""


## At the edge of the godown's roof. True: nobody is close, they give up.
func shaken() -> bool:
	if state != "run" or runners.is_empty():
		return false
	var me := night.walker.body.global_position
	if runners.any(func(r: KvRunner) -> bool: return not r.lost and r.at().distance_to(me) < SHAKEN_M):
		return false
	stop("lost")
	return true


## Your way, as they'll follow it.
func _mark() -> void:
	var b := night.walker.body
	var way := b.is_mantling() and b.way_now != "up"
	var climb := b.is_climbing()
	var last: Dictionary = trail[-1]
	if way and not _way_was:
		trail.append({"p": _floor_was, "yaw": night.walker.eye.yaw if b.way_now not in ["jump", "drop"] else _yaw_of(b), "do": "jump"})
	elif climb and not _climb_was and not _way_was:
		trail.append({"p": _floor_was, "yaw": atan2(b._ladder[2].x, b._ladder[2].z), "do": "climb"})
	elif not way and not climb and b.is_on_floor():
		if (b.global_position - last.p).length() > 0.45:
			trail.append({"p": b.global_position, "yaw": 0.0, "do": ""})
		_floor_was = b.global_position
	_way_was = b.is_mantling()
	_climb_was = climb


func _yaw_of(b: PlayerBody) -> float:
	var d := b._mantle_path[b._mantle_path.size() - 1] - b._mantle_path[0]
	return atan2(-d.x, -d.z)


func _hunt(dt: float) -> void:
	_second()
	var me := night.walker.body.global_position
	var seen := false
	var near := INF
	var running := 0
	for r in runners:
		if (r.body.is_mantling() or r.body.is_climbing()) and not r.get_meta("busy", false):
			r.did_it()
		r.set_meta("busy", r.body.is_mantling() or r.body.is_climbing())
		if r.lost:
			continue
		running += 1
		var far := r.at().distance_to(me)
		near = minf(near, far)
		if far < 40.0:
			seen = seen or get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(r.at() + Vector3.UP * 1.6, me + Vector3.UP * 1.3, 1)).is_empty()
		if far < CATCH_M and r.held_s <= 0.0 and not night.walker.limbs.busy(night.walker.body) and not r.limbs.busy(r.body):
			_touch += dt
			if _touch > 0.25:
				_caught(r)
				return
	if near > CATCH_M:
		_touch = 0.0
	_unseen = 0.0 if seen else _unseen + dt
	if running == 0 or (_unseen > LOST_S and near > LOST_M) or _t > LONG_S or night.corner.sitting != "":
		night.case.say.line("", tr("They've lost you."), true, ["yes"])
		stop("lost")


func _caught(r: KvRunner) -> void:
	state = "caught"
	by = r
	_touch = 0.0
	for o in runners:
		o.hurry = false
	var way := r.at() - night.walker.body.global_position
	night.walker.facing = atan2(way.x, way.z)
	night.case.say.line(night.folk.people[r.who].data.name, tr("The paper."), true, ["paper", "give"])
	night.case.round_.open(["talk", "give", "run"], 6.0)


func _answer(what: String) -> void:
	var called: String = night.folk.people[by.who].data.name
	match what:
		"talk":
			if by.who == talker:
				night.case.say.line(called, tr("Go. I never saw you."), true, ["run", "yes"])
				stop("talked")
				return
			night.case.say.line(called, tr("Tell that to somebody else."), true, ["no"])
		"give":
			night.case.say.line("", tr("You give it. You remember every word."), true, ["give", "paper"])
			stop("gave")
			return
		"run":
			if night.walker.body.pace.breath > 0.3 and _dodges < 2:
				_dodges += 1
				state = "run"
				for o in runners:
					o.hurry = true
					o.held_s = 2.2
				night.case.say.line("", tr("You're past them!"), true, ["yes"])
				return
	_pushed()


## Down on the wet stones for a moment. What you know, you still know.
func _pushed() -> void:
	var n := night.walker.needs
	n.warmth = maxf(n.warmth - 20.0, 5.0)
	n.wet = minf(n.wet + 30.0, 100.0)
	night.minute = minf(night.minute + 2.0, maxf(KvNight.THREE_17 - 0.5, night.minute))
	night.dark(0.5, func() -> void: night.case.say.line("", tr("Cold stone. Two minutes are gone."), true, ["cold", "clocks"]))
	stop("pushed")


## Over. They stay where they are until nobody looks, then their own night goes on.
func stop(how: String) -> void:
	if state == "":
		return
	state = ""
	by = null
	_late = ""
	for r in runners:
		r.hurry = false
	if how == "stopped" or how == "pushed":
		for r: KvRunner in runners.duplicate():
			_gone(r)
	ended.emit(how)


func _gone(r: KvRunner) -> void:
	night.folk.elsewhere.erase(r.who)
	runners.erase(r)
	r.queue_free()


func _process(_dt: float) -> void:
	if state != "" or runners.is_empty():
		return
	for r: KvRunner in runners.duplicate():
		var p := r.at() + Vector3.UP
		if r.at().distance_to(night.walker.body.global_position) > 30.0 or not night.offers._in_sight(p):
			_gone(r)
