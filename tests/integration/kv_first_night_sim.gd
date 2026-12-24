extends Node
## One player goes through the first night from the telephone to the bed (chapter 44). It writes down what happens when, and
## says where the night is empty for long or two scenes come at once.
##   godot --headless --fixed-fps 30 --path . res://tests/integration/kv_first_night_sim.tscn -- [--seed 3] [--wrong] [--idle]
## --wrong names the wrong one three times. --idle: hands off, does the night carry somebody who does nothing?
## The player doesn't climb here (kv_chase_sim does that): longer ways take as long as walking takes.

const WALK := 2.7                        ## m/s on average, corners and all
const EMPTY_S := 20.0                    ## longer without anything new is told
const IDLE_HOLE_S := 50.0                ## and with hands off this is a fault

var n: KvNight
var t := 0.0
var all: Array = []                      ## [s, what]
var bad: Array[String] = []
var _was := {}
var _said := ""
var _wrong := false
var _busy_since := -1.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_wrong = a.has("--wrong")
	if a.has("--seed"):
		seed(int(a[a.find("--seed") + 1]))
	KvWake.wanted = true
	KvNight.water = 0.0
	for f in ["case", "corner", "home"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sim_%s.json" % f))
	n = KvNight.new()
	n.case.book.file = "user://sim_case.json"
	n.corner.file = "user://sim_corner.json"
	n.home.file = "user://sim_home.json"
	add_child(n)
	n.walker.screen.hand.done.connect(func(o: Dictionary) -> void: note("does " + str(o.id)))
	await get_tree().process_frame
	if a.has("--idle"):
		await secs(300.0)
		var last := 0.0
		for e: Array in all + [[t, "the end"]]:
			if e[0] - last > IDLE_HOLE_S:
				bad.append("nothing happens for %d s before %d s" % [int(e[0] - last), int(e[0])])
			last = e[0]
	else:
		await play()
	report()


func note(what: String) -> void:
	all.append([t, what])
	print("NIGHT %5.1f s  min %4.1f  %s" % [t, n.minute, what])


func _process(dt: float) -> void:
	if n == null:
		return
	t += dt
	var now := {"wake": n.wake.step, "past": n.past.on, "reveal": n.reveal.on, "doorway": n.doorway.on, "escape": n.escape.state, "chase": n.chase.state, "edge": n.edge.on, "3:17": n.moment.on, "home": n.home.state, "shut": n.shut.on,
		"dev": n.dev.state, "phone": n.ring.state, "fire": n.fire.met, "tea": n.fire.drunk, "sleeper": n.sleeper.state, "mouse": n.calls.runs >= 0.0, "drops": n.calls.drops > 0, "clues": n.case.book.clues.size(), "case": n.case.book.state,
		"holdup": n.case.round_.is_open(), "sits": n.corner.sitting != "", "director": n.offers.director.log_.size()}
	for k: String in now:
		if _was.has(k) and _was[k] != now[k] or not _was.has(k) and now[k]:
			note("%s: %s" % [k, now[k]])
	_was = now
	var said := n.case.say.who + "|" + n.case.say.text
	if said != _said:
		_said = said
		if said != "|":
			note("says %s: %s %s" % [n.case.say.who, n.case.say.text, n.case.say.signs])
	var films := int(now.past) + int(now.reveal) + int(now["3:17"]) + int(now.shut) + int(now.home != "") + int(now.wake != "")
	if films > 1 or films == 1 and (now.doorway or now.chase in ["run", "whistle"] or now.dev in ["comes", "offers"]):
		var b := "two scenes at once: " + str(now.keys().filter(func(k: String) -> bool: return now[k] is bool and now[k] or now[k] is String and now[k] != ""))
		if b not in bad:
			bad.append(b)


func secs(s: float) -> void:
	var to := t + s
	while t < to:
		await get_tree().process_frame


## Until `f` is true. False: it took longer than `s`.
func until(f: Callable, s: float, what: String) -> bool:
	var to := t + s
	while t < to:
		if f.call():
			return true
		await get_tree().process_frame
	bad.append("waited %d s in vain: %s" % [int(s), what])
	return false


func go(p: Vector3, yaw := INF) -> void:
	var from := n.walker.body.global_position
	var s := maxf(from.distance_to(p) / WALK, 0.4)
	await secs(s)
	n.walker.place(p + Vector3.UP * 0.05, n.walker.eye.yaw if yaw == INF else yaw)
	for i in 6:
		await get_tree().physics_frame


func look(p: Vector3) -> void:
	var d := p - n.walker.eye.global_position
	n.walker.eye.yaw = atan2(-d.x, -d.z)
	n.walker.eye.pitch = clampf(asin(clampf(d.normalized().y, -1.0, 1.0)), -1.2, 1.2)


## Presses the big button for the first option whose id begins so.
func press(id: String, wait := 6.0) -> bool:
	var got := {}
	var to := t + wait
	while t < to and got.is_empty():
		for o: Dictionary in n.walker.options.call():
			if str(o.id).begins_with(id):
				got = o
		await get_tree().process_frame
	if got.is_empty():
		bad.append("no button: " + id)
		return false
	await secs(float(got.get("hold", 0.15)))
	n.walker.screen.hand.done.emit(got)
	return true


func play() -> void:
	await until(func() -> bool: return n.wake.step == "ring", 5.0, "the telephone")
	await secs(4.0)
	n.wake.touch()
	await secs(2.5)
	n.wake.touch()
	await secs(2.5)
	n.wake.touch()
	await until(func() -> bool: return not n.wake.is_on(), 20.0, "awake")
	var board := KvPlaces.at(KvPlaces.ROOM, "c0", n.lane)
	await secs(6.0)
	await go(board + Vector3(0.0, 0, -1.1))
	look(board)
	await press("clue/c0")
	await secs(4.0)
	await press("watch")
	await until(func() -> bool: return n.past.on, 5.0, "the past")
	while n.past.on:
		look(n.past.figure.bone_at("head") if n.past.figure else board)
		await get_tree().process_frame
	await until(func() -> bool: return n.doorway.on or n.doorway.done, 12.0, "the stranger")
	while n.doorway.on:
		look(Vector3(17.6, 13.6, -3.25))
		await get_tree().process_frame
	await until(func() -> bool: return n.escape.state == "steps", 5.0, "steps on the stairs")
	await until(func() -> bool: return n.escape._t > KvEscape.BANG_S + 1.0, 10.0, "the window")
	await go(Vector3(18.95, 12.4, -4.95))
	n.walker.eye.yaw = 0.0
	await secs(0.5)
	n.walker.leap()
	await until(func() -> bool: return n.escape.on_ledge(), 6.0, "the ledge")
	for x: float in [20.0, 21.2, 22.2]:
		await go(Vector3(x, 12.37, -5.66))
	await go(Vector3(24.5, 12.37, -7.5))
	await secs(1.0)
	look(KvEscape.STANDS + Vector3.UP * 13.8)
	await until(func() -> bool: return n.escape.state in ["dark", ""], 8.0, "somebody on the ledge")
	await go(Vector3(23.4, KvLanePlan.COURT, -11.5))
	await until(func() -> bool: return n.fire.here, 6.0, "Farid at the fire")
	await press("fire/sit")
	await press("fire/tea", 20.0)
	if await until(func() -> bool: return n.sleeper.state == "sleeps", 60.0, "the sleeper"):
		await secs(2.0)
		await until(func() -> bool: return n.sleeper.deep(), 5.0, "deep breath")
		n.fire.stand()
		await press("sleeper")
	await until(func() -> bool: return n.chase.state != "", 14.0, "the hunters")
	await until(func() -> bool: return n.chase.state == "run", 10.0, "they run")
	await go(Vector3(41.1, KvLanePlan.COURT, -8.0))
	await go(Vector3(41.1, n.lane.plan.street(41.1), 0.0))
	n.chase.stop("lost")
	note("(the bot is let off the roofs)")
	await secs(35.0)
	var home_corner: Array = n.corner.places.filter(func(c: Dictionary) -> bool: return c.id.begins_with("godown"))
	var dry: Vector3 = home_corner[0].at if not home_corner.is_empty() else n.corner.places[0].at
	await go(dry)
	await press("corner/")
	await secs(8.0)
	await press("board", 4.0)
	await secs(3.0)
	pin()
	await secs(2.0)
	n.case.close_page()
	n.corner.stand()
	await go(Vector3(60.0, n.lane.plan.street(60.0), 0.3))
	await secs(6.0)
	await clues()
	if n.ring.state != "rings":
		await go(Vector3(20.0, n.lane.plan.street(20.0), 0.3))              # Mrs D'Souza has stopped talking on it by now
	if await until(func() -> bool: return n.ring.state == "rings", KvCall.AGAIN_S + 8.0, "the telephone in the stair hall"):
		await go(n.ring.at() + Vector3(0.9, -KvCall.BOX.y, 0.0))
		look(n.ring.at())
		await press("telephone")
		await secs(KvCall.LONG_S + 4.0)
	var truth := name_it()
	n.case._show(n.case._table(truth[0]))
	n.case.page.proofs = truth[1]
	await secs(6.0)
	if not _wrong:
		await n.case.page.say()
		await until(func() -> bool: return n.reveal.on, 6.0, "the face")
		await until(func() -> bool: return not n.reveal.on, 14.0, "its end")
	else:
		for k in 3:
			n.case.page.result = "wrong_person"
			n.case.book.tries_left = 2 - k
			await secs(2.0)
			if k == 2:
				n.case.book.state = "unsolved"
			n.case.page.closed.emit()
			await secs(1.0)
			if k < 2:
				n.case._show(n.case._table(truth[0]))
		await until(func() -> bool: return not n.shut.on, 10.0, "the stall shut")
	await until(func() -> bool: return n.moment.on, 5.0, "3:17")
	await until(func() -> bool: return not n.moment.on, 70.0, "3:18")
	await until(func() -> bool: return n.home.state == "home", 8.0, "home")
	if _wrong:
		await until(func() -> bool: return n.home.key.visible, 14.0, "half a key")
		await go(n.home.to_global(KvHome.LIES) + Vector3(0.5, 0, 0))
		await press("home/key")
	await secs(8.0)
	await press("home/tea")
	await go(n.home.to_global(KvHome.BED) + Vector3(0.0, -0.6, -0.7))
	await press("home/bed", 10.0)
	await until(func() -> bool: return n.home.state == "" and n.minute < 1.0, 8.0, "another night")


## The first two papers go on the boards.
func pin() -> void:
	var w := n.case.page as KvWall
	if w == null:
		bad.append("no wall")
		return
	for c: Dictionary in n.case.book.clues.slice(0, 2):
		n.case.book.pin(c.id, Vector2(0.3, 0.3))


## Every clue that's left, on foot. What others know they are asked for.
func clues() -> void:
	for k in 12:
		var c := n.case
		if not c.where.is_empty():
			var id: String = c.where.keys()[0]
			var p: Vector3 = c.where[id]
			await go(near(p))
			look(p)
			if not await press("clue/" + id, 3.0):
				c.find(id)
			await secs(2.0)
		elif not c.told_by.is_empty():
			var who: String = c.told_by.values()[0]
			await go(n.folk.at(who) + Vector3(0.6, 0, 0.6))
			var before: int = c.book.clues.size()
			await c.talk(who)
			await secs(3.0)
			if c.book.clues.size() == before and c.told_by.values().has(who):
				bad.append("%s doesn't tell" % who)
				break
		else:
			return


func near(p: Vector3) -> Vector3:
	var space := n.get_world_3d().direct_space_state
	for r: float in [0.8, 1.2, 1.7]:
		for k in 8:
			var q := p + Vector3(cos(TAU * k / 8.0) * r, 0.6, sin(TAU * k / 8.0) * r)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q, q + Vector3.DOWN * 2.6, 1))
			if not hit.is_empty() and hit.normal.y > 0.8 and KvCaseNight.open_way(space, hit.position + Vector3.UP, p):
				return hit.position
	return p


## [who, two proofs]
func name_it() -> Array:
	var c := n.case
	var truth: Dictionary = c.judge.cases[0].truth
	var proofs := []
	var seen := {}
	for q: Dictionary in c.judge.cases[0].clues:
		if q.clears.size() > 0 and not seen.has(q.clears[0]) and proofs.size() < 2 and c.book.has_clue(q.id):
			seen[q.clears[0]] = true
			proofs.append(q.id)
	if proofs.size() < 2:
		bad.append("not enough proofs found")
	return [truth.who, proofs]


func report() -> void:
	var last := 0.0
	for e: Array in all:
		if e[0] - last > EMPTY_S:
			print("NIGHT EMPTY for %.0f s before %.0f s (%s)" % [e[0] - last, e[0], e[1]])
		last = e[0]
	for b in bad:
		print("NIGHT BAD ", b)
	print("NIGHT %s: %d things in %.1f minutes, %d faults" % ["PASS" if bad.is_empty() else "FAIL", all.size(), t / 60.0, bad.size()])
	n.queue_free()
	get_tree().quit(0 if bad.is_empty() else 1)
