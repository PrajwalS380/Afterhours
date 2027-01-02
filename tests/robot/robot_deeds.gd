class_name RobotDeeds
extends RefCounted
## What the robot does with its hands and beyond the houses: roofs, guns, bag, sea, the open land, a whole night.
## See robot.gd. It knows where things are (a person sees them); everything it does is a finger on the screen.

const EIGHT := 8

var r: Node                              ## robot.gd
var p: RobotParts


# ---------------------------------------------------------------- down from the roofs

## From many places on many roofs: it turns to the edge, presses the jump sign, and must come down alive and get on from there.
func roofs() -> String:
	var tried := 0
	var gone := 0
	var tops := []
	for q: Array in p.regions():
		tops.append_array(_tops(q[2]))
	var near_ := OS.get_environment("NEAR").split_floats(",", false)      # NEAR=449.6,70.8: only the roofs within 8 m of it, every way
	if near_.size() == 2:
		tops = tops.filter(func(v: Vector3) -> bool: return Vector2(v.x - near_[0], v.z - near_[1]).length() < 8.0)
	_mix(tops)
	for top: Vector3 in tops:
		if r.late():
			break
		await r.set_down(top)
		if not r.walker.body.is_on_floor():
			continue
		var from: Vector3 = r.feet()
		var ways := []
		for k in EIGHT:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / EIGHT)
			if not r.walker.ways.find(r.walker.body, way).is_empty():
				ways.append(way)
		_mix(ways)
		for way: Vector3 in ways.slice(0, 8 if near_.size() == 2 else 2):
			tried += 1
			r.doing = "a jump from (%.1f, %.1f, %.1f) to %s" % [from.x, from.y, from.z, _wind(way)]
			if await _jump(from, way):
				gone += 1
			await r.set_down(from)
	r.doing = ""
	return "%d jumps, %d led on, from %d of %d places" % [tried, gone, mini(tried, tops.size()), tops.size()]


func _jump(from: Vector3, way: Vector3) -> bool:
	await turn(atan2(-way.x, -way.z))
	r.flies = true
	var b: PlayerBody = r.walker.body
	r.hands.tap(r.sign_at("jump"))
	await r.wait(0.25)
	if b.is_on_floor() and not b.is_mantling() and not b.is_climbing():
		r.fault("no answer", from, "the jump sign, %s" % _wind(way))
		r.flies = false
		return false
	var s := 0.0
	while s < 9.0 and (b.is_mantling() or b.is_climbing() or not b.is_on_floor()):
		if b.is_climbing():                  # down the pipe
			r.go(-way)
		await r.tick()
		s += r.DT
	r.stop()
	r.flies = false
	if s >= 9.0:
		r.fault("stuck for good", r.feet(), "hangs there after a jump")
		return false
	await r.wait(0.3)
	return gets_on(r.feet(), from)


## Can one go on from here: far on foot, or over or down something?
func gets_on(at: Vector3, from: Vector3) -> bool:
	var m := RobotMap.new()
	m.measure(r.walker.body, [at, at + Vector3(0.3, 0, 0), at - Vector3(0.3, 0, 0), at + Vector3(0, 0, 0.3), at - Vector3(0, 0, 0.3)], AABB(at - Vector3(9, 14, 9), Vector3(18, 24, 18)), 1600)
	if m.net.get_point_count() >= 900:
		return true
	var far := 0.0
	var spots := []
	for i: int in m.all():
		var q := m.net.get_point_position(i)
		far = maxf(far, Vector2(q.x - at.x, q.z - at.z).length())
		if i % 5 == 0:
			spots.append(q)
	if far > 8.0:
		return true
	var b: PlayerBody = r.walker.body
	var was := b.global_position
	var out := false
	for q: Vector3 in spots:                 # only asked, not walked
		b.global_position = q + Vector3.UP * 0.03
		for k in EIGHT:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / EIGHT)
			b.rotation.y = atan2(-way.x, -way.z)
			if not r.walker.ways.find(b, way).is_empty() or b.could_climb_over() != Vector3.INF:
				out = true
				break
		if out:
			break
	b.global_position = was
	if not out:
		r.fault("closed in", at, "%d m² and no way out; came from (%.1f, %.1f, %.1f)" % [roundi(m.net.get_point_count() * RobotMap.STEP * RobotMap.STEP), from.x, from.y, from.z])
	return out


## Places under the open sky that lie high over the ground.
func _tops(box: AABB) -> Array:
	var out := []
	var space: PhysicsDirectSpaceState3D = r.walker.body.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	var x := box.position.x + 0.7
	while x < box.end.x:
		var z := box.position.z + 0.7
		while z < box.end.z:
			q.from = Vector3(x, 60, z)
			q.to = Vector3(x, -3, z)
			var h := space.intersect_ray(q)
			if not h.is_empty() and (h.normal as Vector3).y > 0.8 and (h.position as Vector3).y > maxf(r.plan.level(x, z), 0.0) + 2.2:
				out.append(h.position)
			z += 1.7
		x += 1.7
	return out


# ---------------------------------------------------------------- every gun

func guns() -> String:
	var good := 0
	var all := KvGuns.KINDS.keys()
	for kind: String in all:
		if r.late():
			break
		r.doing = kind
		var n: int = r.faults.size()
		await _gun(kind, all.find(kind))
		if r.faults.size() == n:
			good += 1
	r.doing = ""
	return "%d of %d guns without a fault" % [good, all.size()]


func _gun(kind: String, nth: int) -> void:
	var at := await _street(nth)
	var fists: KvFists = r.night.fists
	var lies: Dictionary = r.night.arms.put(kind, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.9, 0.05, 0)))
	await r.wait(0.3)
	if not await take(lies.id):
		return
	await r.wait(1.0)
	if fists.arm != kind or fists.gun == null:
		r.fault("no answer", at, "%s: taken, but %s is in the hand" % [kind, fists.arm if fists.arm != "" else "nothing"])
		return
	var g := fists.gun
	var n := g.numbers()
	var every: float = n.every
	# one short touch
	await _shoots(g, "one touch, standing", 3 * r.DT, 1, 1 if not n.get("auto", false) else 3)
	await r.wait(every + 0.3)
	# the finger stays
	await load_up(g)
	var most := ceili(0.9 / every) + 2
	await _shoots(g, "the finger stays", 0.9, mini(floori(0.9 / every), g.rounds) if n.get("auto", false) else 1, most)
	# touch after touch: as fast as the gun can
	await load_up(g)
	var had := g.fired
	var s := 0.0
	while s < 2.0:
		r.hands.tap(r.sign_at("big"), 2)
		await r.wait(0.10)
		s += 0.10
	var want := mini(floori(1.9 / maxf(every, 0.14)), g.holds())
	if g.fired - had < want * 0.7:
		r.fault("no answer", at, "%s: touch after touch for 2 s gave %d shots, it can do %d" % [kind, g.fired - had, want])
	# over the sights
	await load_up(g)
	await r.press("aim")
	await r.wait(0.7)
	if not g.aiming or g.ads < 0.9:
		r.fault("no answer", at, "%s: the sights don't come up (%.2f after 0.7 s)" % [kind, g.ads])
	await _shoots(g, "over the sights", 0.5, 1, 99)
	await r.press("aim")
	await r.wait(0.6)
	if g.aiming or g.ads > 0.1:
		r.fault("no answer", at, "%s: the sights don't go down" % kind)
	# sitting and lying
	for way: Array in [["low", PlayerBody.Stance.CROUCH, "sitting"], ["lie", PlayerBody.Stance.PRONE, "lying"]]:
		await load_up(g)
		await r.press(way[0])
		await r.wait(0.9)
		if r.walker.body.stance != way[1]:
			r.fault("no answer", at, "%s: the sign %s does nothing" % [kind, way[0]])
			continue
		await _shoots(g, way[2], 0.4, 1, 99)
		await r.press(way[0])
		await r.wait(0.9)
		if r.walker.body.stance != PlayerBody.Stance.STAND:
			r.fault("no answer", at, "%s: doesn't get up again from %s" % [kind, way[2]])
	# on the run
	await load_up(g)
	for i in roundi(0.8 / r.DT):
		r.go(Vector3(1, 0, 0))
		await r.tick()
	var before := g.fired
	r.hands.down(RobotHands.SIGN, r.sign_at("big"))
	for i in roundi(0.5 / r.DT):
		r.go(Vector3(1, 0, 0))
		await r.tick()
	r.hands.up(RobotHands.SIGN)
	r.stop()
	if g.fired == before:
		r.fault("no answer", at, "%s: doesn't fire while walking" % kind)


## Holds the finger on fire for so long, and looks at the picture all the while: it never rolls, never trembles.
func _shoots(g: KvGun, how: String, s: float, least: int, most: int) -> void:
	var had := g.fired
	var eye: KvEye = r.walker.eye
	r.hands.down(RobotHands.SIGN, r.sign_at("big"))
	var roll := 0.0
	var turns := 0
	var was := eye.pitch
	var side := 0.0
	var feet: Vector3 = r.feet()
	var place := eye.global_position
	var step := Vector3.ZERO
	var shakes := 0
	var t := 0.0
	while t < s + 0.4:
		await r.tick()
		t += r.DT
		if t >= s and r.hands.is_down(RobotHands.SIGN):
			r.hands.up(RobotHands.SIGN)
		roll = maxf(roll, absf(eye.global_basis.x.y))
		var by := eye.pitch - was
		was = eye.pitch
		if absf(by) > 0.004:
			if side != 0.0 and signf(by) != side:
				turns += 1
			side = signf(by)
		var went := eye.global_position - place
		if went.length() > 0.008:
			shakes += 1 if step.dot(went) < 0.0 else 0
			step = went
		place = eye.global_position
	var n := g.fired - had
	if n < least or n > most:
		r.fault("no answer", feet, "%s, %s for %.1f s: %d shots, %s expected" % [g.kind, how, s, n, str(least) if least == most else "%d to %d" % [least, most]])
	if roll > 0.01:
		r.fault("the picture shakes", feet, "%s, %s: it rolls %.1f°" % [g.kind, how, rad_to_deg(roll)])
	if turns > n * 2 + 1:
		r.fault("the picture shakes", feet, "%s, %s: up and down %d times in %d shots" % [g.kind, how, turns, n])
	if shakes > 2:
		r.fault("the picture shakes", feet, "%s, %s: the camera goes to and fro %d times" % [g.kind, how, shakes])


## A full gun: the load sign, and then the time it takes. Rounds for the test are put into the pocket.
func load_up(g: KvGun) -> void:
	g.spare = maxi(g.spare, g.holds() * 2)
	if g.rounds >= g.holds() and g.loading == "":
		return
	await r.wait(0.3)
	if g.loading == "" and g.rounds < g.holds():
		await r.press("load")
		if g.loading == "":
			await r.wait(float(g.numbers().every))
			if g.loading == "":
				r.fault("no answer", r.feet(), "%s: the load sign does nothing (%d of %d in it)" % [g.kind, g.rounds, g.holds()])
				return
	var n := g.numbers()
	var s: float = n.open + n.shut + n.each * (1 if n.get("magazine", false) else g.holds()) + 2.5
	while (g.loading != "" or g.rounds < g.holds()) and s > 0.0:
		await r.tick()
		s -= r.DT
	if g.rounds < g.holds():
		r.fault("no answer", r.feet(), "%s: %d of %d after loading" % [g.kind, g.rounds, g.holds()])
	await r.wait(0.2)


# ---------------------------------------------------------------- straight on with a long gun

## Up and down the lane with every long gun: slowly, at a run, sprinting, low, and with the gun up. RobotLegs looks.
func legs() -> String:
	var n := 0
	for kind: String in KvGuns.KINDS:
		if str(KvGuns.KINDS[kind].get("class", "")) == "pistol":
			continue
		if r.late():
			break
		var at := await _street(n)
		var lies: Dictionary = r.night.arms.put(kind, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.9, 0.05, 0)))
		await r.wait(0.3)
		if not await take(lies.id):
			continue
		n += 1
		var way := 1.0
		for how: Array in [["slowly", 0.55, ""], ["at a run", 1.0, ""], ["sprinting", 1.7, ""], ["low", 1.0, "low"], ["over the sights", 1.0, "aim"]]:
			r.doing = "%s, %s" % [kind, how[0]]
			if how[2] != "":
				await r.press(how[2])
			while r.turn_to(-PI / 2.0 * way) > 0.04:
				await r.tick()
			r.hands.up(RobotHands.LOOK)
			for i in roundi((4.6 if how[1] < 1.5 else 3.2) / r.DT):
				r.go(Vector3(way, 0, 0), how[1])
				await r.tick()
			r.stop()
			if how[2] != "":
				await r.press(how[2])
			await r.wait(0.4)
			way = -way
	r.doing = ""
	return "%d long guns carried" % n


# ---------------------------------------------------------------- the near thing and the roll

## The sign for what is near: it stays on it until it's done. False: it never offered this.
func take(what: String, most := 6.0) -> bool:
	var hand: KvHand = r.walker.screen.hand
	var s := 0.0
	while not str(hand.chosen.get("id", "")).begins_with(what):
		if s > 1.0:
			r.fault("no answer", r.feet(), "no sign for what lies there (%s), but %s" % [what, str(hand.chosen.get("id", "nothing"))])
			return false
		await r.tick()
		s += r.DT
	var o := hand.chosen
	var done := [false]
	var hear := func(d: Dictionary) -> void: done[0] = done[0] or d.id == o.id
	hand.done.connect(hear)
	r.hands.down(RobotHands.SIGN, r.walker.screen.big_at())
	s = 0.0
	while not done[0] and s < most:
		await r.tick()
		s += r.DT
	var gone: bool = not done[0] and not r.night._options().any(func(q: Dictionary) -> bool: return q.id == o.id)
	r.hands.up(RobotHands.SIGN)
	hand.done.disconnect(hear)
	if gone:                                 # somebody else had it first
		if r.traces:
			print("  %s is gone" % o.id)
	elif not done[0]:
		r.fault("no answer", r.feet(), "%s: the finger stayed for %.0f s and nothing happened" % [o.id, most])
	await r.wait(0.5)
	return done[0]


func bag() -> String:
	var n := 0
	while not r.late() and n < 12:
		n += 1
		await _bag(n)
	r.doing = ""
	return "%d crates" % n


func _bag(n: int) -> void:
	var s: KvScreen = r.walker.screen
	var fists: KvFists = r.night.fists
	var at := await _street(n)
	r.doing = "crate %d" % n
	var crate: Dictionary = r.night.crates.put(Transform3D(Basis(Vector3.UP, -PI / 2.0), at + Vector3(1.05, 0.0, 0)), r.dice)
	await r.wait(0.4)
	if not await take(crate.id, 14.0):
		return
	await r.wait(1.2)
	await r.press("bag")
	await r.wait(0.5)
	if not s.bag.open:
		r.fault("no answer", at, "the roll doesn't open")
		return
	# everything that lies there, card after card
	for k in 8:
		var near: Array = s.bag.has.get("near", [])
		if near.is_empty():
			break
		var id := str(near[0].id)
		var box: Rect2 = s.bag.near_at(0)
		if not Rect2(Vector2.ZERO, s.size).encloses(box):
			r.fault("no answer", at, "the card of %s lies outside the glass" % id)
		r.hands.tap(box.get_center())
		await r.wait(1.1)
		if s.bag.has.get("near", []).any(func(o: Dictionary) -> bool: return str(o.id) == id):
			r.fault("no answer", at, "a touch on the card of %s: it still lies there" % id)
			break
		if not s.bag.open:
			r.fault("no answer", at, "the roll shut by itself after %s" % id)
			await r.press("bag")
			await r.wait(0.4)
	# the two places: a touch takes a gun into the hand or puts it away, a pull lays it down
	for i in 2:
		if s.bag.slot(i).is_empty():
			continue
		var was := fists.arm != "" and fists.place == i
		r.hands.tap(s.bag._r(KvBag.GUNS[i]).get_center())
		await r.wait(0.8)
		if (fists.arm != "" and fists.place == i) == was:
			r.fault("no answer", at, "a touch on place %d of the roll does nothing" % (i + 1))
	for i in 2:
		if s.bag.slot(i).is_empty() or n % 2 == 0:
			continue
		var from: Vector2 = s.bag._r(KvBag.GUNS[i]).get_center()
		var to := Vector2(s.size.x * 0.5, s.bag.cloth.position.y * 0.35)
		r.hands.down(RobotHands.SIGN, from)
		for k in range(1, 9):
			await r.tick()
			r.hands.slide(RobotHands.SIGN, from.lerp(to, k / 8.0))
		await r.tick()
		r.hands.up(RobotHands.SIGN)
		await r.wait(0.9)
		if not s.bag.slot(i).is_empty():
			r.fault("no answer", at, "pulled out of the roll, place %d still has it" % (i + 1))
	# what heals: in the roll, and with its own sign outside
	r.keeps = false
	for outside: bool in [false, true]:
		r.night.rules.people.me.life = 40.0
		r.walker.needs.warmth = 50.0
		await r.wait(0.2)
		var kind: String = s.bag.best_help()
		if kind == "":
			continue
		if outside == s.bag.open:
			await r.press("bag")
			await r.wait(0.5)
		var had: int = s.bag.many(kind)
		r.hands.down(RobotHands.SIGN, s.spot("care") if outside else s.bag._r(s.bag._pocket_at(KvBag.POCKETS.find(kind))).get_center())
		await r.wait(float(KvSupplies.KINDS[kind].takes) + 0.5)
		r.hands.up(RobotHands.SIGN)
		await r.wait(0.5)
		if s.bag.many(kind) != had - 1:
			r.fault("no answer", at, "%s, held %s: nothing is used up" % [kind, "on its sign" if outside else "in the roll"])
	r.keeps = true
	# what one throws
	if s.bag.thrown() != "":
		if s.bag.open:
			await r.press("bag")
			await r.wait(0.5)
		var kind: String = s.bag.thrown()
		var had: int = s.bag.many(kind)
		r.hands.down(RobotHands.SIGN, r.sign_at("toss"))
		await r.wait(0.6)
		r.hands.up(RobotHands.SIGN)
		await r.wait(0.6)
		if s.bag.many(kind) != had - 1:
			r.fault("no answer", at, "%s: held and let go, but it doesn't fly" % kind)
		await r.wait(3.5)
	if s.bag.open:
		await r.press("bag")
		await r.wait(0.5)
		if s.bag.open:
			r.fault("no answer", at, "the roll doesn't shut")
	# and the two cards outside
	for i in 2:
		if s.bag.slot(i).is_empty():
			continue
		var was := fists.arm != "" and fists.place == i
		r.hands.tap(s.guns_card(i).get_center())
		await r.wait(0.8)
		if (fists.arm != "" and fists.place == i) == was:
			r.fault("no answer", at, "a touch on the card of place %d does nothing" % (i + 1))


## A free piece of street, looking east.
func _street(n := 0) -> Vector3:
	var x := 8.0 + float(n % 14) * 3.6     # what fell in one place isn't in the way at the next
	var at := Vector3(x, r.plan.level(x, 0.0), 0.0)
	await r.set_down(at, -PI / 2.0)
	r.walker.eye.pitch = -0.3
	return r.feet()


# ---------------------------------------------------------------- the sea

## Nobody can swim here: one wades until the swell carries one back. So: straight out for long, and then home again.
func sea() -> String:
	var lands: Array = KvShorePlan.land(r.plan)
	var mid := Vector3(68, 0, 0)
	if r.plan.wide:
		mid = Vector3(KvGroundPlan.X0 + KvGroundPlan.SIZE * 0.5, 0, KvGroundPlan.Z0 + KvGroundPlan.SIZE * 0.5)
	var done := 0
	var wet := 0
	var dirs := range(24)
	_mix(dirs)
	for k: int in dirs:
		if r.late():
			break
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * (k + 0.5) / 24.0)
		var d := 500.0
		while d > 20.0 and float(KvShorePlan.out(lands, mid.x + way.x * d, mid.z + way.z * d)[0]) > 0.5:      # from outside in: ponds aren't the sea
			d -= 1.0
		d -= 7.0
		var at := mid + way * d
		var y := _ground(at)
		while d > 5.0 and y < KvShorePlan.SEA + 0.3:
			d -= 2.0
			at = mid + way * d
			y = _ground(at)
		at.y = y
		await r.set_down(at)
		at = r.feet()
		done += 1
		r.doing = "out to sea from (%.1f, %.1f, %.1f) to %s" % [at.x, at.y, at.z, _wind(way)]
		var deepest := INF
		var s := 0.0
		var far := 0.0
		r.flies = true                       # off the quay one may fall
		while s < 22.0:
			r.turn_to(atan2(-way.x, -way.z))
			var over: bool = s > 1.0 and r.walker.body.horizontal_speed() < 0.3 and int(s / r.DT) % roundi(0.8 / r.DT) == 0
			r.go(way)
			if over:                         # the low wall at the edge
				r.hands.tap(r.sign_at("jump"))
			await r.tick()
			s += r.DT
			deepest = minf(deepest, r.feet().y)
			far = maxf(far, float(KvShorePlan.out(lands, r.feet().x, r.feet().z)[0]))
		r.flies = false
		if far > KvShorePlan.FULL + 6.0:
			r.fault("fell through", r.feet(), "%.0f m out in the sea and nothing holds it" % far)
		if deepest > KvShorePlan.SEA - 0.3:
			r.fault("note", at, "didn't get into the water: something stands in the way")
			continue
		wet += 1
		r.doing = "out of the sea to (%.1f, %.1f, %.1f)" % [at.x, at.y, at.z]
		s = 0.0
		var high: float = r.feet().y
		var since := 0.0
		while s < 60.0 and r.feet().y < KvShorePlan.SEA + 0.25:
			var home: Vector3 = (at - r.feet()) * Vector3(1, 0, 1)
			if int(s / 5.0) % 3 == 2:        # not straight: along the wall then, one way and the other
				home = home.rotated(Vector3.UP, 1.2 if int(s / 15.0) % 2 == 0 else -1.2)
			if r.feet().x < 1.0 and not r.plan.wide and s > 8.0:      # the harbour wall: round the quay, and up the lane's own steps
				var z: float = r.feet().z
				if absf(z) > 1.0:
					home = Vector3(-6.0 - r.feet().x, 0, -z if r.feet().x < -5.0 else 0.0)
				else:
					home = Vector3(1, 0, -z * 0.5)
			r.turn_to(atan2(-home.x, -home.z))
			r.go(home)
			since += r.DT
			if r.feet().y > high + 0.15:
				high = r.feet().y
				since = 0.0
			if since > 2.5 and int(s / r.DT) % roundi(0.9 / r.DT) == 0:      # no higher for long: it jumps, like anybody
				r.hands.tap(r.sign_at("jump"))
			await r.tick()
			s += r.DT
		r.stop()
		if s >= 60.0:
			r.fault("stuck for good", r.feet(), "doesn't get out of the water in 60 s")
	r.doing = ""
	return "%d shores, %d times in the water" % [done, wet]


func _ground(at: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, 40, at.z), Vector3(at.x, -4, at.z), 1)
	var h: Dictionary = r.walker.body.get_world_3d().direct_space_state.intersect_ray(q)
	return -INF if h.is_empty() else (h.position as Vector3).y


# ---------------------------------------------------------------- across the island

## From street to street over the open land, on the ways that the other people of the night take too.
func land() -> String:
	var ends := []
	for s: Array in r.night.ground.places:
		ends.append([s[0], s[5]])
	_mix(ends)
	var done := 0
	var metres := 0.0
	var k := 0
	while not r.late() and k + 1 < ends.size():
		var from: Vector2 = ends[k][1]
		var to: Vector2 = ends[k + 1][1]
		k += 1
		var way: PackedVector2Array = r.night.ground.way(from, to)
		if way.size() < 2:
			r.fault("no way", KvShelters.world(from, r.plan), "from %s to %s" % [ends[k - 1][0], ends[k][0]])
			continue
		r.doing = "from %s to %s" % [ends[k - 1][0], ends[k][0]]
		await r.set_down(KvShelters.world(from, r.plan))
		var line := PackedVector3Array()
		for q: Vector2 in way:
			line.append(Vector3(q.x, INF, -q.y))
		for i in range(1, way.size()):
			metres += way[i].distance_to(way[i - 1])
		if await r.walk(line, true) == "":
			done += 1
	r.doing = ""
	return "%d of %d ways, %.0f m" % [done, k, metres]


# ---------------------------------------------------------------- a whole night

## It wakes, finds a coat and a weapon, keeps warm, and goes to the last shelter when the bell rings.
func night() -> String:
	var n: KvSurviveNight = r.night
	var me: KvSurvive.Person = n.rules.people.me
	n.struck.connect(func(who: String, by: String, how: Dictionary) -> void:
		if who == "me" and r.traces:
			print("  %.0f s: struck by %s with %s, %.0f" % [n.rules.t, by, how.how, how.hurt]))
	r.map.measure(r.walker.body, [Vector3(20.5, r.plan.level(20.5, 0), 0)], AABB(Vector3(-22, -2, -17), Vector3(144, 40, 34)))
	var idle := 0
	var looked := false
	var misses := 0
	while not r.late() and me.state == "up":
		if n.rules.phase in ["still", "storm"] or n.rules.bell:
			r.doing = "to the last shelter"
			if n.rules.phase == "storm" and not looked:      # the gate is open now
				looked = true
				r.map = RobotMap.new()
				r.map.measure(r.walker.body, [r.feet()], AABB(Vector3(-22, -2, -30), Vector3(150, 40, 60)))
			var q: Vector2 = n.hall.spot(n.rules.may_enter("me"), r.dice)
			if not await _toward(KvShelters.world(q, r.plan)) and looked and _foe() == "" and me.state == "up":
				misses += 1
				if r.traces:
					print("  %.0f s at %.2v: no way to %.2v, %d of %d in, may enter %s, map %d" % [n.rules.t, r.feet(), KvShelters.world(q, r.plan), n.rules.taken, n.rules.places, n.rules.may_enter("me"), r.map.net.get_point_count()])
				if misses % 3 == 0:          # the gate was still opening when it looked round
					looked = false
				if misses == 9 and n.rules.may_enter("me"):
					r.fault("no way", KvShelters.world(q, r.plan), "into the last shelter, from (%.1f, %.1f, %.1f)" % [r.feet().x, r.feet().y, r.feet().z])
			if me.state == "in":
				break
			await r.wait(0.5)
			continue
		if me.life < 45.0 and n.fists.gun == null and _foe() != "":      # away from here
			r.doing = "away from a fight"
			var far: Array = n.ground.places.filter(func(s: Array) -> bool: return KvShelters.world(s[5], r.plan).distance_to(r.feet()) > 18.0)
			await r.walk_to(KvShelters.world(far[r.dice.randi() % far.size()][5], r.plan), true)
			continue
		if await _fights():
			continue
		if me.life < 70.0 and r.walker.screen.bag.best_help() != "":
			r.hands.down(RobotHands.SIGN, r.sign_at("care"))
			await r.wait(5.5)
			r.hands.up(RobotHands.SIGN)
		var c := n.crates.nearest(r.feet(), 60.0)
		if r.traces:
			print("  %.0f s at %v: %s, crates %d, near %s, people %d" % [n.rules.t, r.feet(), n.rules.phase, n.crates.all.size(), c.get("id", "-"), n.others.size()])
		if not c.is_empty() and n.rules.phase == "search" and idle < 6:
			r.doing = str(c.id)
			if await _toward(c["stand"]) and not c.open:
				await turn(atan2(-(c.at.x - r.feet().x), -(c.at.z - r.feet().z)), -0.5)
				if str(r.walker.screen.hand.chosen.get("id", "")) == str(c.id):
					await take(c.id, 14.0)
					for k in 3:
						var id := str(r.walker.screen.hand.chosen.get("id", ""))
						if id.get_slice("/", 0) in ["coat", "arm", "pick", "wrap"]:
							await take(id)
				elif not c.open and r.walker.screen.hand.chosen.is_empty():
					r.fault("no answer", r.feet(), "stands before %s and gets no sign" % c.id)
			c["for"] = "robot" if c["for"] == "" else c["for"]
			idle += 1
			continue
		r.doing = "to a shelter"
		var best := Vector3.INF
		for s: Array in n.ground.places:
			var at := KvShelters.world(s[5], r.plan)
			if n.shelters.stands(s[0]) and at.distance_to(r.feet()) < best.distance_to(r.feet()):
				best = at
		if best == Vector3.INF:
			break
		await _toward(best)
		await r.wait(2.0)
	r.doing = ""
	return "%s, phase %s, %.0f of %.0f s, life %.0f, warmth %.0f, in the hand: %s" % [me.state, n.rules.phase, n.rules.t, n.rules.long, me.life, r.walker.needs.warmth, n.fists.arm]


func _toward(at: Vector3) -> bool:
	if Vector2(at.x - r.feet().x, at.z - r.feet().z).length() < 0.5:
		return true
	r.breaks = func() -> bool: return _foe() != "" or r.night.rules.people.me.state != "up"
	var said: String = await r.walk_to(at, true)
	r.breaks = Callable()
	return said == ""


## Who stands so near that one has to do something about them.
func _foe() -> String:
	var n: KvSurviveNight = r.night
	if n.still():
		return ""
	var best := ""
	var least := 35.0 if n.fists.gun != null and not n.fists.gun.empty() else 3.0
	for id: String in n.others:
		var d: float = n.where(id).distance_to(r.feet())
		if n.rules.people[id].state == "up" and not n.mates("me", id) and d < least and n.others[id].foe == "me" and n.sees("me", id):
			least = d
			best = id
	return best


## Looks at them and fires or hits until nobody is there any more. False: there was nobody.
func _fights() -> bool:
	var n: KvSurviveNight = r.night
	var foe := _foe()
	if foe == "":
		return false
	r.doing = "a fight"
	if r.traces:
		print("  %.0f s: fights %s (life %.0f) at %.1f m, me %.0f, blows %d, sign %s" % [n.rules.t, foe, n.rules.people[foe].life, n.where(foe).distance_to(r.feet()), n.rules.people.me.life, n.deeds.blows, r.walker.screen.hand.chosen.get("id", "")])
	var s := 0.0
	while foe != "" and s < 12.0 and n.rules.people.me.state == "up":
		var head: Vector3 = r.walker.eye.global_position
		var to: Vector3 = n.where(foe) + Vector3.UP * 1.1 - head
		var off: float = r.turn_to(atan2(-to.x, -to.z), asin(to.normalized().y))
		if off < 0.12 and not r.hands.is_down(RobotHands.SIGN):
			r.hands.tap(r.sign_at("big"), 4)
		if n.fists.gun == null and to.length() > 1.5:
			r.go(to * Vector3(1, 0, 1))
		else:
			r.stop()
		await r.tick()
		s += r.DT
		foe = _foe()
	r.stop()
	r.hands.up(RobotHands.LOOK)
	return true


# ---------------------------------------------------------------- small things

func turn(yaw: float, pitch := -0.12) -> void:
	for i in roundi(2.5 / r.DT):
		if r.turn_to(yaw, pitch) < 0.05:
			break
		await r.tick()
	r.hands.up(RobotHands.LOOK)
	await r.tick()


func _mix(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j: int = r.dice.randi_range(0, i)
		var t: Variant = a[i]
		a[i] = a[j]
		a[j] = t


func _wind(way: Vector3) -> String:
	return ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"][posmod(roundi(atan2(way.x, -way.z) / (TAU / 8.0)), 8)]
