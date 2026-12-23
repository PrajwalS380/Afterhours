extends Node
## Many chases with a bot in your place (chapter 47: 200, nobody stuck): -- --seed 1 --runs 10
## The bot flees along a random way: the street, the alleys and courts, or up over the roofs.

var _n: KvNight
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_rng.seed = int(a[a.find("--seed") + 1])
	var runs := int(a[a.find("--runs") + 1])
	_n = KvNight.new()
	_n.corner.file = "user://sim_corner.json"
	add_child(_n)
	for i in 5:
		await get_tree().physics_frame
	_n.offers.on = false
	var how := {}
	var stuck := 0
	var count := 0
	var me_stuck := 0
	var on_way := {"street": [0, 0], "court": [0, 0], "burnt": [0, 0], "roofs": [0, 0]}      # [caught while running, runs]
	var kind := ""
	var end := [""]
	_n.chase.ended.connect(func(h: String) -> void: end[0] = h)
	for k in runs:
		end[0] = ""
		_n.minute = 1.0
		var x := _rng.randf_range(12.0, 100.0)
		_n.walker.needs.warmth = 100.0
		_n.walker.body.pace.breath = 1.0
		_n.walker.place(Vector3(x, _n.lane.plan.street(x) + 0.05, 0), 0.0)
		_n.chase.done = true
		_n.chase.start()
		var way := _way(x)
		kind = "street" if way.size() == 1 else "court" if way.size() == 7 and way[3].x == 16.0 else "burnt" if way.size() == 3 else "roofs"
		on_way[kind][1] += 1
		var first := true
		var i := 0
		var t := 0.0
		var best := INF
		var idle := 0.0
		var hunters := {}
		while end[0] == "" and t < 130.0:
			if _n.chase.state == "caught":
				if first and i < way.size():
					on_way[kind][0] += 1
				first = false
				_n.case.round_.close()
				_n.chase._answer(["run", "talk", ""][_rng.randi() % 3])
			if i < way.size():
				var gap := _step(way[i])
				if gap < 0.4 and not _n.walker.body.is_climbing() and not _n.walker.body.is_mantling():
					i += 1
					best = INF
				elif gap < best - 0.1 or _n.walker.body.is_climbing():
					best = gap
					idle = 0.0
				else:
					idle += 1.0 / 30.0
					if idle > 6.0:
						me_stuck += 1
						print("  bot stuck at ", _n.walker.body.global_position, " to ", way[i])
						i = way.size()
			else:
				_n.walker.screen.move = Vector2.ZERO
			for r in _n.chase.runners:
				hunters[r.who] = [r.lost, r.at(), r.next, r.trail.size(), r.trail[mini(r.next, r.trail.size() - 1)]]
			t += 1.0 / 30.0
			await get_tree().physics_frame
		for h: String in hunters:
			count += 1
			if hunters[h][0]:
				stuck += 1
				print("  hunter stuck: ", hunters[h].slice(1))
		if end[0] == "":
			end[0] = "no end"
			_n.chase.stop("stopped")
		how[end[0]] = how.get(end[0], 0) + 1
		for r: KvRunner in _n.chase.runners.duplicate():
			_n.chase._gone(r)
		await get_tree().create_timer(0.1).timeout
	print("CHASES: %d runs, %s, hunters stuck %d of %d, bot stuck %d, caught while running %s" % [runs, how, stuck, count, me_stuck, on_way])
	get_tree().quit(0)


func _way(x: float) -> Array:
	var p := _n.lane.plan
	var r: Dictionary = p.data.heights
	var s := func(at: float) -> Vector3: return Vector3(at, p.street(at), 0)
	match _rng.randi() % 4:
		0:                                       # only the street
			return [s.call(4.0 if x > 55.0 else 106.0)]
		1:                                       # through the back court and out by the alley
			return [s.call(41.1), Vector3(41.1, 3.9, -2.2), Vector3(41.1, 3.4, -8.0), Vector3(41.0, 3.1, -12.0), Vector3(16.0, 3.0, -12.0), Vector3(13.6, 3.0, -9.0), s.call(13.6), s.call(60.0)]
		2:                                       # the burnt house and its stairs to the godown
			var way := [s.call(66.8)]
			for q: Vector3 in [Vector3(66.8, 0, 4.0), Vector3(71.6, 0, 7.5)]:
				way.append(q)
			return way
	var up := [s.call(41.1), Vector3(41.1, 3.9, -2.2), Vector3(41.1, 3.4, -8.0), Vector3(41.0, 3.1, -11.9), Vector3(36.5, 3.0, -11.6), Vector3(36.5, r.N5, -9.9), Vector3(35.0, r.N5, -2.6), Vector3(35.0, r.S4, 2.8),
		Vector3(36.3, r.S4, 5.6), Vector3(37.8, r.S5, 5.6), Vector3(46.0, r.S5, 4.6), Vector3(49.6, r.S6, 4.6), Vector3(58.3, r.S6, 1.83), Vector3(60.3, r.burnt, 1.83), Vector3(77.0, r.burnt, 1.83), Vector3(79.0, r.godown, 1.83), Vector3(92.0, r.godown, 6.0)]
	return up.slice(0, _rng.randi_range(6, up.size()))


## One tick toward a point. Returns how far it still is.
func _step(to: Vector3) -> float:
	var w := _n.walker
	var b := w.body
	var gap := (to - b.global_position) * Vector3(1, 0, 1)
	if b.is_climbing():
		w.screen.move = Vector2(0, 1.0 if to.y > b.global_position.y else -1.0)
	else:
		w.eye.yaw = atan2(-gap.x, -gap.z)
		w.screen.move = Vector2(0, 1.0 if gap.length() > 1.0 else 0.5)
		var plank := absf(b.global_position.z) < 2.6 and b.global_position.y > 12.0 and absf(b.global_position.x - 35.0) < 1.0
		w.screen.sprinting = gap.length() > 1.5 and not plank
		if not plank and Engine.get_physics_frames() % 12 == 0 and gap.length() > 0.8 and b.horizontal_speed() < 0.5 and b.is_on_floor():
			w.leap()
	return gap.length()
