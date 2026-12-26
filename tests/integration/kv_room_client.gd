extends "res://tests/integration/kv_survive_client.gd"
## A phone in a room's match on the server (S-31), played by a script: walks to whoever isn't of its team and shoots, falls,
## comes back, and sees the table at the end. Arguments as for kv_survive_client. Prints "KV ROOM <name> PASS/FAIL …".

var _stood := 0
var _fell := 0
var _was_up := true
var _fights := false
var _said := false


func _ready() -> void:
	KvMatch.together = true
	super()


func _thumbs(c: InputCommand) -> void:
	if night.room == null:
		return
	if not _fights:
		_fights = true
		night.rules.went_out.connect(func(who: String) -> void: _fell += 1 if who == "me" else 0)
	var up: bool = night.rules.people.me.state == "up"
	if up and not _was_up:
		_stood += 1
		_path = []
		_what = ""
	_was_up = up
	super(c)


func _process(dt: float) -> void:
	super(dt)
	if night and night.room and night.room.tally.shows_table() and not _said:
		_end()


## The Armoury: to a table, takes what lies there, back to the bench, and shoots at the straw.
const TAKES := ["gun/khatmal", "trade/shikra", "gun/longshot"]
var _took := 0
var _hit := 0


func _visits(c: InputCommand) -> bool:
	var v := night.room.visit
	var gun: String = v.guns[TAKES[night.link.num % 3]][0]
	var here := v.to_local(night.walker.body.global_position)
	if _took == 0:
		_took = 1
		night.fired.connect(func(_w: String, _k: String, _f: Vector3, _y: Vector3, hits: Array) -> void: _hit += int(str(hits[0].who).begins_with("straw/")))
	var goal := v.to_local(v.spot(TAKES[night.link.num % 3])) if night.fists.arm != gun else Vector3((night.link.num % 3 - 1) * 1.4 + 0.7, 0, 0.3)
	goal.x -= signf(goal.x) * 1.0 if night.fists.arm != gun else 0.0
	var to := (goal - here) * Vector3(1, 0, 1)
	if absf(to.x) > 0.25 and absf(to.z) > 0.6 and here.z > 3.0:      # the aisle first, then along it, then aside
		to = Vector3(-here.x, 0, 0) if absf(here.x) > 0.8 and night.fists.arm == gun else Vector3(0, 0, to.z)
	if to.length() > 0.3:
		c.yaw = atan2(-to.x, -to.z)
		c.move = Vector2(0, 1)
	elif night.fists.arm != gun:
		night._done({"id": "hall/" + TAKES[night.link.num % 3]})
	else:
		var s: Array = v.people()[1]
		var eye := night.head_of("me")
		var at: Vector3 = s[1] + Vector3.UP * 1.2 - eye
		c.yaw = atan2(-at.x, -at.z)
		c.pitch = asin(at.normalized().y)
		night.walker.eye.pitch = c.pitch
		if night.fists.gun.rounds == 0:
			if night.fists.gun.reload():
				night.link.load_up()
		elif _blow_in <= 0.0:
			_blow_in = 0.5
			night._pull()
			_did.shots += 1
	night.walker.eye.yaw = c.yaw
	return true


func _decide() -> void:
	if not night.room.m.fights():
		super()
		return
	var best := Vector3.INF
	for o: KvSurvivor in night.link.here():
		if night.rules.people[o.id].state == "up" and not night.mates("me", o.id) and (not best.is_finite() or o.at().distance_to(night.walker.body.global_position) < best.distance_to(night.walker.body.global_position)):
			best = o.at()
	_go("walk", {}, Vector2(best.x, -best.z) if best.is_finite() else Vector2(clampf(50.0 + _rng.randf_range(-30, 30), 6, 96), 0.0))


func _fight(c: InputCommand) -> bool:
	if night.room.m.visits():
		return _visits(c)
	if not night.room.m.fights():
		return super(c)
	var n := night
	var eye := n.head_of("me")
	var best := ""
	var near := 24.0 if n.fists.gun else 1.9
	for o: KvSurvivor in n.link.here():
		var d := o.at().distance_to(n.walker.body.global_position)
		if n.rules.people[o.id].state != "up" or n.mates("me", o.id) or d > near:
			continue
		if d > 2.0 and not get_viewport().find_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, o.at() + Vector3.UP * 1.2, 1)).is_empty():
			continue
		near = d
		best = o.id
	if best == "":
		return false
	var to: Vector3 = n.others[best].at() + Vector3.UP * 1.2 - eye
	c.yaw = atan2(-to.x, -to.z)
	c.pitch = asin(to.normalized().y)
	n.walker.eye.yaw = c.yaw
	n.walker.eye.pitch = c.pitch
	if n.fists.gun:
		if n.fists.gun.empty():
			n.fists.gun.reload()
			n.link.load_up()
		elif _blow_in <= 0.0:
			_blow_in = 0.35
			var was := n.fists.gun.fired
			n._pull()
			_did.shots += n.fists.gun.fired - was
	elif _blow_in <= 0.0 and n.fists.ready_():
		_blow_in = 0.7
		n._done({"id": "hit/" + best, "at": n.others[best].at() + Vector3.UP, "quick": true})
	return true


func _end() -> void:
	if _said:
		return
	_said = true
	_sum()
	var r := night.room
	var ok := r != null
	var words := "no match"
	if r:
		var downs := 0
		for w: String in r.m.all:
			downs += int(r.m.all[w].downs)
		var table := r.tally.shows_table()
		ok = r.follows and r.m.teams.has("me") and _drop != 1 and _worst < 2.0 and _snaps > _on_s * 8.0 and (not r.m.fights() or downs > 0 and table and r.m.winner != "" and (_fell == 0 or _stood > 0))
		if r.m.visits():                     # nothing ends there: the right gun, and straw that was hit
			ok = r.follows and _drop != 1 and _worst < 2.0 and _snaps > _on_s * 8.0 and night.fists.arm == r.visit.guns[TAKES[night.link.num % 3]][0] and _hit > 0
		words = "%s, %d people, team %s with %d friends, name of the next %s; %d takedowns seen, fell %d, stood %d, %s; points %s, winner %s, table %s with %d rows; %d straw hit, holds %s; %d corrections, worst %.2f m, %.1f kB/s in" % [r.m.mode, r.m.all.size(), r.m.teams.get("me"), r.m.all.keys().filter(func(w: String) -> bool: return r.m.mates("me", w)).size(),
			night.name_of("p1" if night.link.num != 1 else "p0"), downs, _fell, _stood, _did, r.m.points if r.m.mode != "kv_ladder" else r.m.rungs, r.m.winner, table, r.tally.rows.size(), _hit, night.fists.arm, _fixes, _worst, _bytes / 1000.0 / maxf(_t, 1.0)]
	print("KV ROOM %s %s: %s, line %d" % [_name, "PASS" if ok else "FAIL", words, _drop])
	get_tree().quit(0 if ok else 1)
