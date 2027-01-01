extends Node3D
## Computer players walk over the big island (chapter 70), with real bodies on the real ground:
##   godot --headless --fixed-fps 30 --path . res://tests/tools/kv_island_walk.tscn
## Everybody from five starts to ten places. --towns: in and out of the houses to fight in. Says who doesn't arrive and where they stand. Ends with 1 then.

const STARTS := [Vector2(30, 0.5), Vector2(60, -190), Vector2(292, -34), Vector2(462, 205), Vector2(440, -170)]
const ENDS := [Vector2(126, 0), Vector2(150, 142), Vector2(462, 205), Vector2(292, -34), Vector2(478, -62), Vector2(235, -262), Vector2(440, -170), Vector2(330, 270), Vector2(560, 60), Vector2(-9, -120)]
const LONG := 420.0                      ## s


func _ready() -> void:
	KvGroundPlan.wanted = true
	var lane := KvLane.new()
	lane.quarter = true
	lane.bare = true
	lane.lamps = false
	add_child(lane)
	var g := KvGround.of(true, "boat", "lies")
	var ways := KvWays.of(lane.plan)
	var all := []
	var pairs := []
	if OS.get_cmdline_user_args().has("--towns"):          # into the houses of each street, from one to the other, and out again
		for t: Dictionary in KvTowns.all():
			var rooms: Array = KvTowns.KINDS[t.kind].rooms
			var m := KvTowns._out(t, rooms[0][3])
			var w := KvTowns._out(t, rooms[-1][3])             # the tram shed is one house alone
			for k in KvTowns.gates(t.kind).size():
				var p := KvTowns._out(t, KvTowns.gates(t.kind)[k])
				pairs.append([p, m if k % 2 == 0 else w])
				pairs.append([w if k % 2 == 0 else m, p])
			if m != w:
				pairs.append([m, w])
				pairs.append([w, m])
	else:
		for a: Vector2 in STARTS:
			for b: Vector2 in ENDS:
				if a.distance_to(b) >= 20.0:
					pairs.append([a, b])
	for pair: Array in pairs:
		var a: Vector2 = pair[0]
		var b: Vector2 = pair[1]
		var body: PlayerBody = KvWalker.PlayerScene.instantiate()
		body.pace = KvPace.new()
		body.ways = ways
		add_child(body)
		body.collision_mask &= ~body.collision_layer | 1          # they don't jostle each other
		body.global_position = KvShelters.world(a, lane.plan) + Vector3(0, 0.1, 0)
		all.append({"b": body, "from": a, "to": b, "way": g.way(a, b), "next": 1, "best": INF, "since": 0.0, "done": -1.0, "low": INF})
	var t := 0.0
	while t < LONG and all.any(func(q: Dictionary) -> bool: return q.done < 0.0):
		await get_tree().physics_frame
		t += 1.0 / 30.0
		for q: Dictionary in all:
			if q.done >= 0.0:
				continue
			var b: PlayerBody = q.b
			var at := Vector2(b.global_position.x, -b.global_position.z)
			while q.next < q.way.size() - 1 and at.distance_to(q.way[q.next]) < 1.0:
				q.next += 1
				q.best = INF
			var to: Vector2 = q.way[q.next] - at
			if to.length() < 0.8 and q.next == q.way.size() - 1:
				q.done = t
				b.process_mode = Node.PROCESS_MODE_DISABLED
				b.collision_layer = 0
				continue
			if to.length() < q.best - 0.3:
				q.best = to.length()
				q.since = t
			elif t - q.since > 12.0:
				print("STUCK %s to %s after %.0f s at %s, wants %s, off shore %.1f" % [q.from, q.to, t, b.global_position, q.way[q.next], KvGroundPlan.the().off_shore(at.x, -at.y)])
				q.done = INF
				b.process_mode = Node.PROCESS_MODE_DISABLED
				continue
			var c := InputCommand.new()
			c.move = Vector2(0, 1)
			if t - q.since > 2.0:                 # steps aside, as they do in a night
				c.move = Vector2(1.0 if int(t / 1.6) % 2 == 0 else -1.0, 0.35)
			c.yaw = atan2(-to.x, to.y)
			b.apply_command(c, 1.0 / 30.0)
	var there := all.filter(func(q: Dictionary) -> bool: return q.done >= 0.0 and q.done < INF)
	print("WALK %d of %d arrived, the last after %.0f s" % [there.size(), all.size(), there.reduce(func(m: float, q: Dictionary) -> float: return maxf(m, q.done), 0.0)])
	get_tree().quit(0 if there.size() == all.size() else 1)
