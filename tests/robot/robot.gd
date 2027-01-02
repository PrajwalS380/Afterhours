extends Node
## The robot player (S-12, AD-1). It plays the real night with real touches on the real screen and looks at every single
## picture: does it get on, does the ground hold, does the camera stay out of the walls? Each fault comes with its place.
##   tests/robot/robot.sh                            # level 1, all parts
##   tests/robot/robot.sh 6 houses stairs            # the big island, two parts
## Its parts are in robot_parts.gd. It is set down where a part begins, and nobody disturbs it there; "night" is the
## whole game with everybody in it. It fights badly, so there it gets up again when it falls; with --honest 1 it doesn't.

const SCREEN := Vector2i(1600, 720)
const PULL := 0.97                       ## × the stick's ring: a jog
const SWIPE := 950.0                     ## points a second the right thumb slides at most
const CLEAR_S := 0.8                     ## s behind a wall before it counts: a post may pass
const JUMPS := 15.0                      ## m/s the camera may go away from you

var DT := 1.0 / 30.0                     ## s of one picture: --fps 30 is a weak phone, 60 a good one
var night: KvSurviveNight
var walker: KvWalker
var hands: RobotHands
var map := RobotMap.new()
var plan: KvLanePlan
var faults := {}                         ## kind/where → {kind, at, n, s, what, part, more}
var level := 1
var part := ""
var most := 12                           ## lines for each kind of fault
var least := 0.0                         ## s: a camera fault shorter than this isn't printed (the file has it)
var doing := ""                          ## where it is going, for the report
var quiet := true                        ## set down without others; false: a real night
var keeps := true                        ## and it stays healthy and warm
var spared := true                       ## a whole night to its end: see above
var until := 0                           ## ms: this part has no more time
var t := 0.0                             ## s of play
var dice := RandomNumberGenerator.new()
var looks := true                        ## the eyes of the robot are open: false while it's being set down
var flies := false                       ## it jumped on purpose
var traces := false                      ## says five times a second where it is
var legs := RobotLegs.new()
var breaks := Callable()                 ## something else is more urgent than this way
var _was_cam := Vector3.INF
var _was_feet := Vector3.INF
var _behind := 0.0
var _q := PhysicsPointQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _shut := []                          ## places of the net that didn't let it through on this way
var _fell_from := INF


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	var given := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	get_window().size = SCREEN
	DT = 1.0 / float(given.call("--fps", "30"))
	KvGroundPlan.wanted = true
	level = int(given.call("--level", "1"))
	KvSurviveNight.level = level
	dice.seed = int(given.call("--seed", "1"))
	seed(dice.seed)
	quiet = given.call("--part", "houses") != "night"
	part = given.call("--part", "houses")
	most = int(given.call("--most", "12"))
	least = float(given.call("--least", "0"))
	spared = given.call("--honest", "0") == "0"
	night = KvSurviveNight.new()
	night.seed_ = dice.seed + 2
	add_child(night)
	walker = night.walker
	plan = night.lane.plan
	hands = RobotHands.new(get_viewport())
	_q.collision_mask = 1 | KvEye.LAYER
	_q.exclude = [walker.body.get_rid()]
	_ray.collision_mask = 1 | KvEye.LAYER
	_ray.exclude = [walker.body.get_rid()]
	while not walker.screen.enabled:
		await get_tree().process_frame
	if quiet:
		_alone()
	until = Time.get_ticks_msec() + int(float(given.call("--seconds", "60")) * 1000.0)
	traces = a.has("--trace")
	legs.r = self
	var parts := RobotParts.new()
	parts.r = self
	parts.only = given.call("--only", "")
	var said: String = await parts.play(part)
	hands.let_go()
	_report(said, given.call("--out", ""))
	get_tree().quit(1 if faults.values().any(func(f: Dictionary) -> bool: return f.kind != "note") else 0)


## A quiet night: the others don't come and nothing gets worse. So a fault is the place's and not a fight's.
func _alone() -> void:
	night._others_go(false)
	for o: KvSurvivor in night.others.values():
		o.body.collision_layer = 0
		o.body.collision_mask = 0
	night.stopped.visible = false


var _life := 100.0


func late() -> bool:
	return Time.get_ticks_msec() > until


# ---------------------------------------------------------------- one picture

func tick() -> void:
	hands.step()
	if quiet:
		night.rules.t = minf(night.rules.t, 25.0)
		if keeps:
			night.rules.people.me.life = 100.0
			walker.needs.warmth = 100.0
	elif spared:
		# Hurt, and then half a second of peace: a night has to get to its end. One volley from close by can still be the end, and
		# nobody is called back from that: the game has ended the night, and whoever stands in it can't move any more.
		var me: KvSurvive.Person = night.rules.people.me
		if me.state == "up":
			if me.life < _life - 0.5:
				night.rules._safe["me"] = night.rules.t + 0.5
			me.life = maxf(me.life, 40.0)
			_life = me.life
		walker.needs.warmth = maxf(walker.needs.warmth, 30.0)
	await get_tree().process_frame
	t += DT
	if looks:
		_look()


func wait(s: float) -> void:
	for i in maxi(roundi(s / DT), 1):
		await tick()


func feet() -> Vector3:
	return walker.body.global_position


func _look() -> void:
	var b := walker.body
	var at := feet()
	var eye := walker.eye.global_position
	var busy := walker.hold_eye or not b.is_inside_tree()
	# the ground holds
	var low := map.lowest(at)
	if low == INF and plan.wide and KvGroundPlan.beyond(at.x, at.z):
		low = KvGroundPlan.the().level(at.x, at.z)
	if low < INF and at.y < low - 0.7 or at.y < -1.5:
		fault("fell through", at, "%.1f m below the lowest floor" % ((low if low < INF else 0.0) - at.y))
	if not b.is_on_floor() and not b.is_mantling() and not b.is_climbing():
		_fell_from = maxf(_fell_from, at.y) if _fell_from < INF else at.y
	else:
		if _fell_from < INF and _fell_from - at.y > 1.3 and not flies:
			fault("fell", at, "%.1f m down without a jump" % (_fell_from - at.y))
		_fell_from = INF
	legs.look()
	if busy:
		_was_cam = Vector3.INF
		return
	var space := b.get_world_3d().direct_space_state
	# no corner of the picture lies in something solid: there one would see into it or through it
	var hit := _cut(space)
	if hit.is_finite():
		fault("camera in a wall", hit, what_is(hit), DT, at)
	elif plan.wide and KvGroundPlan.beyond(eye.x, eye.z) and eye.y < KvGroundPlan.the().level(eye.x, eye.z) + 0.02:
		fault("camera in the ground", eye, "", DT, at)
	# nothing stands between it and you
	if not walker.eye.own() and walker.eye.aim < 0.02:
		var head := walker.look.bone_at("head")
		var side := walker.eye.global_basis.x * 0.22
		var shut := 0
		var first := Vector3.ZERO
		for p: Vector3 in [Vector3.ZERO, side, -side]:
			_ray.from = eye
			_ray.to = head + p
			var h := space.intersect_ray(_ray)
			if not h.is_empty() and (h.position as Vector3).distance_to(head + p) > 0.25:
				shut += 1
				first = h.position
		_behind = _behind + DT if shut == 3 else 0.0
		if _behind > CLEAR_S:
			fault("a wall between camera and player", first, what_is(first), DT, at)
	# and it doesn't jump away. Nearer in one picture it may come: a wall is there. How it turns round you is the thumb's business
	var arm := walker.eye.global_basis.inverse() * (eye - at - Vector3.UP * 1.5)
	if _was_cam.is_finite() and not walker.eye.own() and walker.eye.aim <= 0.0 and b.is_on_floor() and not b.is_mantling() and (at - _was_feet).length() < 0.6:
		var by := (arm - _was_cam).length()
		if by > JUMPS * DT and arm.length() > _was_cam.length():
			fault("camera jumps", at, "%.1f m in one picture" % by)
	_was_cam = arm if walker.eye.aim <= 0.0 else Vector3.INF      # down from the sights it goes back in one go: you asked for it
	_was_feet = at


## The corner of the picture that is inside a wall. INF: none. A post that the camera leaves out on purpose doesn't count.
func _cut(space: PhysicsDirectSpaceState3D) -> Vector3:
	var e := walker.eye
	var z := e.near if e.near < 0.06 else 0.05
	var h := tan(deg_to_rad(e.fov) * 0.5) * z
	var w := h * SCREEN.x / SCREEN.y
	for c: Vector2 in [Vector2.ZERO, Vector2(-w, -h), Vector2(w, -h), Vector2(-w, h), Vector2(w, h)]:
		_q.position = e.global_transform * Vector3(c.x, c.y, -z)
		if not space.intersect_point(_q, 1).is_empty():
			return _q.position
	return Vector3.INF


func fault(kind: String, at: Vector3, what := "", s := 0.0, feet_at := Vector3.INF) -> void:
	var k := "%s/%s" % [kind, Vector3i((at / 1.5).round())]
	if not faults.has(k):
		faults[k] = {"kind": kind, "at": at, "n": 0, "s": 0.0, "what": what, "doing": doing, "cam": walker.eye.global_transform, "near": walker.eye.near, "feet": feet_at if feet_at.is_finite() else at, "yaw": walker.eye.yaw, "pitch": walker.eye.pitch, "t": t}
	faults[k].n += 1
	faults[k].s += s


## The block of the plan at this point: house and name.
func what_is(p: Vector3) -> String:
	var best := ""
	var least := INF
	for b: KvLanePlan.Block in plan.blocks:
		if p.x > b.lo.x - 0.08 and p.x < b.hi.x + 0.08 and p.z > b.lo.z - 0.08 and p.z < b.hi.z + 0.08 and p.y > b.bottom(p.x, p.z) - 0.08 and p.y < b.top(p.x, p.z) + 0.08:
			var big := (b.hi.x - b.lo.x) * (b.hi.z - b.lo.z)
			if big < least:
				least = big
				best = "%s, %s" % [b.group, b.name]
	return best


func where_is(p: Vector3) -> String:
	if plan.wide:
		var town := KvTowns.of(p.x, p.z)
		if not town.is_empty():
			var h := KvTowns.house_at(p + Vector3.UP * 0.5)
			return "street %s%s" % [town.id, "" if h == "" else ", house " + h.right(1)]
		if KvGroundPlan.beyond(p.x, p.z):
			return "open land"
	if plan.quarter and p.z > KvLanePlan.SOUTH_END:
		return "port, " + str(KvQuarterPlan.inside(p.x, p.z).get("id", "outside"))
	for id: String in ["N1", "N3", "N4", "N5", "N6", "N7", "N8", "S1", "S2", "S3", "S4", "S5", "S6", "S7", "S8"]:
		var h := plan.plot(id)
		if not h.is_empty() and h.has("x0") and p.x >= float(h.x0) and p.x <= float(h.x1) and (p.z < 0.0) == id.begins_with("N") and absf(p.z) > KvLanePlan.HALF:
			return "lane, " + id
	return "lane"


# ---------------------------------------------------------------- what its fingers want

## Somewhere free for the right thumb: no sign there.
func _free_spot() -> Vector2:
	var s := walker.screen
	for p: Vector2 in [Vector2(0.60, 0.34), Vector2(0.66, 0.42), Vector2(0.56, 0.5), Vector2(0.70, 0.3)]:
		var q := p * s.size
		if KvButtons.OF.keys().all(func(id: String) -> bool: return id == "stick" or not s.places.there(id) or q.distance_to(s.spot(id)) > s.rad(id) * 1.4):
			return q
	return s.size * Vector2(0.6, 0.4)


## The right thumb slides the picture a bit nearer to this direction. Gives how far it still is, in rad.
func turn_to(yaw: float, pitch := -0.12) -> float:
	var e := walker.eye
	var off := wrapf(yaw - e.yaw, -PI, PI)
	var up := pitch - e.pitch
	if absf(off) < 0.02 and absf(up) < 0.05:
		return absf(off)
	if not hands.is_down(RobotHands.LOOK):
		hands.down(RobotHands.LOOK, _free_spot())
		return absf(off)
	var each := KvWalker.LOOK * 720.0 / maxf(walker.screen.size.y, 1.0)
	var by := (Vector2(-off, -up) / each * 0.45).limit_length(SWIPE * DT * (1.0 + absf(off)))
	var p: Vector2 = hands.at[RobotHands.LOOK] + by
	var room := walker.screen.size
	if p.x < room.x * 0.47 or p.x > room.x * 0.985 or p.y < 8.0 or p.y > room.y - 8.0:
		hands.up(RobotHands.LOOK)            # out of glass: the thumb goes back
		return absf(off)
	hands.slide(RobotHands.LOOK, p)
	return absf(off)


## The left thumb: which way in the world, and how far it is pulled. 1 a jog, more than 1.35 a sprint.
func go(way: Vector3, pull := PULL) -> void:
	var s := walker.screen
	var home := s.size * Vector2(0.20, 0.72)
	if not hands.is_down(RobotHands.STICK):
		hands.down(RobotHands.STICK, home)
	var local := Basis(Vector3.UP, -walker.eye.yaw) * way.normalized()
	hands.slide(RobotHands.STICK, s._stick_from + Vector2(local.x, local.z) * s.stick_r() * pull if s._stick >= 0 else home)


func stop() -> void:
	hands.up(RobotHands.STICK)


func sign_at(id: String) -> Vector2:
	return walker.screen.spot(id)


func press(id: String, pictures := 3) -> void:
	hands.tap(sign_at(id), pictures)
	await wait((pictures + 2) * DT)


# ---------------------------------------------------------------- walking

## Walks there on its own feet. "": it stands there. Else what was wrong. `fast`: it sprints where it can.
func walk_to(to: Vector3, fast := false) -> String:
	var way := map.way(feet(), to)
	if way.is_empty():
		return "no way"
	return await walk(way, fast)


func walk(way: PackedVector3Array, fast := false) -> String:
	_shut = []
	var said := await _walk(way, fast)
	if map:
		map.open(_shut)
	return said


func _walk(way: PackedVector3Array, fast: bool) -> String:
	var k := 0
	var best := INF
	var since := 0.0
	var tries := 0
	var falls := 0
	var trail: PackedVector3Array = [feet()] # free places behind it, one each metre
	var stood := feet()                      # where it was …
	var stands := 0.0                        # … and for how long it hasn't left that place though the stick is pulled
	while k < way.size():                    # where a stair begins it goes close: nobody turns into a rail
		if breaks.is_valid() and breaks.call():
			stop()
			return "breaks off"
		var at := feet()
		var to := way[k]
		var gap := Vector3(to.x - at.x, 0, to.z - at.z)
		var last := k == way.size() - 1
		var steep := not last and to.y != INF and way[k + 1].y != INF and absf(way[k + 1].y - to.y) > 0.25
		if gap.length() < (0.15 if steep else 0.25 if last else 0.32) and (to.y == INF or absf(to.y - at.y) < 1.1):
			k += 1
			best = INF
			since = 0.0
			continue
		if gap.length() < best - 0.12:
			best = gap.length()
			since = 0.0
		since += DT
		stands += DT
		if stood.distance_to(at) > 0.35:
			stood = at
			stands = 0.0
		if trail[-1].distance_to(at) > 1.0:
			trail.append(at)
			if trail.size() > 12:
				trail.remove_at(0)
		if walker.body.is_on_floor() and to.y != INF and at.y < to.y - 1.5 and gap.length() < 1.0:      # it has fallen: what it wanted is overhead now
			var up := map.way(at, way[-1]) if map else PackedVector3Array()
			falls += 1
			if falls > 4 or up.is_empty():
				stop()
				return "no way" if up.is_empty() else "stuck"
			way = up
			k = 0
			best = INF
			since = 0.0
			stands = 0.0
			continue
		if (since > 2.5 or stands > 1.0) and not walker.body.is_mantling():
			if stands > 1.0:
				tries += 1
			if stands > 1.0 and tries == 1:
				fault("stuck", at, _touches(gap))
			if tries > 8:
				var wall := _touches(gap)
				if await _walks_away():
					fault("doesn't get through", at, wall)
				else:
					fault("stuck for good", at, wall)
				stop()
				return "stuck"
			if tries in [3, 6]:              # about 3 s: this way doesn't go. Back to where it was free, and another one
				_shut.append_array(map.shut(at + gap.normalized() * 0.5))
				await _back(trail[-mini(2 if tries == 3 else 5, trail.size())])
			else:
				await _loose(gap, tries)
			since = 0.0
			stands = 0.0
			best = INF
			var again := map.way(feet(), way[-1])
			if again.is_empty() and not _shut.is_empty():      # no other way: then once more through here
				map.open(_shut)
				_shut = []
				again = map.way(feet(), way[-1])
			if not again.is_empty():
				way = again
				k = 0
			continue
		var dir := atan2(-gap.x, -gap.z)
		if gap.length() > 0.5:
			turn_to(dir)
		var far := gap.length() > 5.0 and absf(wrapf(dir - walker.eye.yaw, -PI, PI)) < 0.25
		go(gap, 1.6 if fast and far else 0.62 if gap.length() < 0.6 else PULL)
		if traces and quiet and int(t / DT) % roundi(0.2 / DT) == 0:
			print("  %.1f feet %.2v wants %.2v (%d of %d) v %.2v floor %s n %.2v mantle %s stance %d stick %.2v yaw %.2f touches %s" % [t, at, to, k + 1, way.size(), walker.body.velocity, walker.body.is_on_floor(), walker.body.get_floor_normal(), walker.body.is_mantling(), walker.body.stance, walker.screen.move, walker.eye.yaw, _touches(gap)])
		await tick()
	stop()
	return ""


## Is it a trap, or only a way that doesn't go? Free is who gets 1.5 m away in one of eight directions.
func _walks_away() -> bool:
	var from := feet()
	for k in 8:
		var a := TAU * k / 8.0
		for i in roundi(1.2 / DT):
			go(Vector3(sin(a), 0, cos(a)))
			await tick()
			if feet().distance_to(from) > 1.5:
				return true
	return false


## Back to a place where it stood freely, for 3 s at most.
func _back(to: Vector3) -> void:
	for i in roundi(3.0 / DT):
		var gap := to - feet()
		gap.y = 0.0
		if gap.length() < 0.3:
			return
		go(gap, 0.62 if gap.length() < 0.6 else PULL)
		await tick()


## What a person does who doesn't get on: a step back and aside, then a jump.
func _loose(gap: Vector3, tries: int) -> void:
	var side := gap.cross(Vector3.UP).normalized() * (1.0 if tries % 2 == 0 else -1.0)
	for i in roundi(0.35 / DT):
		go(side - gap.normalized() * 0.5)
		await tick()
	if tries > 2:
		flies = true
		for i in roundi(0.5 / DT):
			go(gap)
			if i == 2:
				hands.tap(sign_at("jump"))
			await tick()
		while not walker.body.is_on_floor() or walker.body.is_mantling():
			await tick()
		flies = false


func _touches(gap: Vector3) -> String:
	var b := walker.body
	for i in b.get_slide_collision_count():
		var c := b.get_slide_collision(i)
		if absf(c.get_normal().y) < 0.7:
			var w := what_is(c.get_position() - c.get_normal() * 0.03)
			return w if w != "" else str((c.get_collider() as Node).name) if c.get_collider() else ""
	return what_is(feet() + gap.normalized() * 0.35 + Vector3.UP * 0.5)


## A part begins here. Not a move of the player: the robot is carried to where it shall test.
func set_down(p: Vector3, yaw := 0.0) -> void:
	hands.let_go()
	looks = false
	walker.place(p + Vector3.UP * 0.06, yaw)
	for i in 12:
		await tick()
	while walker.stumbling > 0.0 or walker.fallen or walker.limbs.busy(walker.body):      # from the last jump
		await tick()
	looks = true
	_was_cam = Vector3.INF
	_fell_from = INF
	_behind = 0.0


# ---------------------------------------------------------------- what it found

const NEAR := 3.0                        ## m: faults of one kind so near each other are one
const ORDER := ["fell through", "fell", "stuck for good", "doesn't get through", "no way", "closed in", "no answer", "the picture shakes", "crooked legs", "camera in a wall", "camera in the ground", "stuck", "a wall between camera and player", "camera jumps"]

func _report(said: String, out: String) -> void:
	var all := faults.values()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var i := ORDER.find(a.kind)
		var j := ORDER.find(b.kind)
		return i < j if i != j else a.s > b.s if a.s != b.s else a.n > b.n)
	# faults of one kind in one corner are one line, and of each kind only the worst: the file has them all
	var heads := []
	for f: Dictionary in all:
		var of := -1
		for i in heads.size():
			if heads[i].kind == f.kind and heads[i].at.distance_to(f.at) < NEAR:
				of = i
				break
		if of < 0:
			heads.append(f.duplicate())
		else:
			heads[of].s += f.s
			heads[of].n += f.n
	heads = heads.filter(func(f: Dictionary) -> bool: return f.s <= 0.0 or f.s >= least or not str(f.kind).contains("camera"))
	var told := {}
	for f: Dictionary in heads:
		told[f.kind] = int(told.get(f.kind, 0)) + 1
		if told[f.kind] > most:
			continue
		print("ROBOT %-32s (%.1f, %.1f, %.1f) %s%s%s%s" % [f.kind.to_upper(), f.at.x, f.at.y, f.at.z, where_is(f.feet), "" if f.what == "" else " | " + str(f.what), "" if f.s <= 0.0 else " | %.2f s" % f.s, "" if f.doing == "" else " | then: " + str(f.doing)])
	for k: String in told:
		if told[k] > most:
			print("ROBOT %-32s and %d more places" % [k.to_upper(), told[k] - most])
	for line: String in legs.said():
		print("ROBOT " + line)
	print("ROBOT level %d, %s: %s. %d places with faults in %.0f s of play" % [level, part, said, heads.size(), t])
	if out != "":
		var j := FileAccess.open(out, FileAccess.WRITE)
		j.store_string(JSON.stringify({"level": level, "part": part, "said": said, "play_s": t, "faults": all.map(func(f: Dictionary) -> Dictionary:
			var d := f.duplicate()
			d.at = [f.at.x, f.at.y, f.at.z]
			d.feet = [f.feet.x, f.feet.y, f.feet.z]
			d.place = where_is(f.feet)
			d.cam = var_to_str(f.cam)
			return d)}, " "))
