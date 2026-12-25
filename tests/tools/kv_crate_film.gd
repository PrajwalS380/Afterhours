extends Node
## Crates from the sea, on film (K-35), in one take: the sea brings one up the lane, you open it and take out what is in it,
## then you go up to the large one.
## Staged: the film begins 6 s before it lands, one of the others stands near enough to hear it, and you can't die.
## The button, the time a lid takes, the noise and who comes for it are the game's.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_crate_film.tscn -- [--tier 1]

const LANDS_S := 6.0

var _long := 37.0
var _n := KvSurviveNight.new()
var _s := 0.0
var _todo := []                          ## what is still to take: ["crate/4", "coat", "arm", "wrap"]
var _c := {}
var _wait := 0.0
var _next := 0
var _stuck := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_long = float(a.get("long", _long))
	_n.seed_ = int(a.get("seed", 5))
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n.walker.screen.enabled = true
	_n.walker.look.show()
	_n.rules.t = _n.crates.sea[1].at_s - LANDS_S
	_n.rules.step(0.001)
	_n.rules.people.me.life = 40.0           # it was a hard night so far: a bandage is worth something
	for i in 60:
		_n._process(0.5)
	_n.flood.stand_at(KvSeaCrates.sea(_n.rules.t, 1, _n.rules.long))
	var x: float = _n.crates.sea[1].where.origin.x + 3.1
	_n.walker.place(Vector3(x, _n.lane.plan.level(x, 0.55) + 0.05, 0.55), 1.45)
	_n.walker.eye.pitch = -0.08
	var o: KvSurvivor = _n.others.p3
	o.place(Vector3(38.0, _n.lane.plan.level(38.0, 0.4) + 0.05, 0.4), 1.57)


func _physics_process(dt: float) -> void:
	var p: KvSurvive.Person = _n.rules.people.me
	p.life = maxf(p.life, 55.0)
	_n.walker.needs.warmth = 70.0
	var w := _n.walker
	w.screen.move = Vector2.ZERO
	w.eye.first_person = _s < LANDS_S + 1.6      # the player's own button
	if _s < LANDS_S + 0.7:
		if _n.crates._swims.has(1):
			_look(_n.crates._swims[1].position + Vector3.UP * 0.35, 0.06)
		return
	if _c.is_empty():
		var those := _n.crates.all.filter(func(d: Dictionary) -> bool: return d.sea)
		if _next >= 2:
			return
		_c = those[1 if _next == 0 else 0]
		_next += 1
		_todo = ["crate/", "coat/", "arm/", "wrap/"]
	_wait -= dt
	var hand := w.screen.hand
	if hand.is_down():
		return
	if _wait > 0.0:
		return
	var here := w.body.global_position
	var to: Vector3 = _c.stand - here
	to.y = 0
	if to.length() > 0.30 and _todo.size() == 4:
		_look(_c.at if to.length() < 3.0 else here + to.normalized() * 4.0 + Vector3.UP * 1.2, 0.05)
		var way := Vector3(to.x, 0, to.z).normalized()
		var turn := w.eye.yaw
		w.screen.move = Vector2(way.dot(Vector3(cos(turn), 0, -sin(turn))), way.dot(Vector3(-sin(turn), 0, -cos(turn)))) * clampf(to.length(), 0.35, 0.8)
		return
	var in_it: Array = w.options.call().filter(func(o: Dictionary) -> bool: return o.id == _c.id or o.id == "wrap/" + _c.id or (str(o.id).begins_with("coat/") or str(o.id).begins_with("arm/")) and _n.crates.holding(o.at) == _c)
	if in_it.is_empty():
		_stuck += dt
		if _stuck > 0.7:                     # nothing left that is worth taking
			_stuck = 0.0
			_c = {}
			if _next >= 2:
				_long = _s + 1.6
		return
	_stuck = 0.0
	_todo = ["things"]
	for o: Dictionary in in_it:              # whatever the button offers
		if str(hand.chosen.get("id", "")) == str(o.id):
			print("%.1f s takes %s" % [_s, o.id])
			hand.press()
			_let_go(hand, float(o.hold) + 0.15)
			_wait = float(o.hold) + (1.3 if str(o.id).begins_with("crate/") else 1.1)
			return
	_look(in_it[0].at, 0.12)


func _let_go(hand: KvHand, s: float) -> void:
	await get_tree().create_timer(s, true, true).timeout
	hand.release()


func _look(to: Vector3, k: float) -> void:
	var e := _n.walker.eye
	var d := to - e.global_position
	e.yaw = lerp_angle(e.yaw, atan2(-d.x, -d.z), k)
	e.pitch = lerpf(e.pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)


func _process(dt: float) -> void:
	_s += dt
	if int(_s) != int(_s - dt):
		print("at %.0f: me %s wears %s holds %s life %.0f, p3 wants %s at %s" % [_s, _n.walker.body.global_position, _n.wear, _n.fists.arm, _n.rules.people.me.life, _n.others.p3.want, _n.others.p3.at()])
	if _s > _long:
		print("FILM DONE")
		get_tree().quit()
		set_process(false)
