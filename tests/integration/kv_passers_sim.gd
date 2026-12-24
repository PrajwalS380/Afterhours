extends Node
## A whole night of strangers in the lane (K-26), without a picture, against you walking and standing about:
##   godot --headless --fixed-fps 30 --path . res://tests/integration/kv_passers_sim.tscn -- --seed 1 --minutes 40 [--tell]
## Says what went wrong and ends with 1, or prints PASSERS OK.

const DT := 1.0 / 30.0


## Neighbours with their timetable, without bodies.
class Neighbours:
	extends KvFolk

	func at(id: String) -> Vector3:
		var p := world(people[id].where(minute).at)
		p.y = level.call(p)
		return p


static func run(seed_: int, minutes: float, from := 0.0, tell := false, you_do := Callable()) -> Dictionary:
	var lane := KvLane.new()
	lane.plan = KvLanePlan.make()
	var folk := Neighbours.new()
	folk.people = KvLanePeople.all()
	folk.level = func(p: Vector3) -> float: return KvPasserPlan.height(lane.plan, p.x, p.z)
	for id: String in folk.people:
		folk.bodies[id] = null
	var crowd := KvPassers.new()
	crowd.seed_ = seed_
	crowd.setup(lane)
	crowd.folk = folk
	crowd.on = true
	var out := {"wrong": {}, "said": [], "least": 99, "sum": 0, "ticks": 0, "track": 0, "thought_us": 0, "late": 0.0, "come": 0, "near": INF, "hid": 0.0}
	var wrong := func(what: String, text: String) -> void:
		out.wrong[what] = int(out.wrong.get(what, 0)) + 1
		if out.said.size() < 40 and out.wrong[what] <= 6:
			out.said.append("%s: %s" % [what, text])
	var pairs := {}
	var walls := []
	for b in lane.plan.blocks:
		if b.hi.y - b.lo.y > 0.4 and not b.name.contains("step") and not b.name.contains("strip") and b.group != "" and b.hi.z > -20.0 and b.lo.z < 20.0:
			walls.append(b)
	var was := {}
	var hidden := {}
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_ * 77
	var you := {"at": Vector2(20.0, 0.0), "to": Vector2(20.0, 0.0), "wait": 5.0, "eye": 0.0}
	var n := int(minutes * 60.0 / DT)
	for i in n:
		var now := from + i * DT / 60.0
		folk.minute = now
		if you_do.is_valid():
			you_do.call(you, now)
		else:
			_wander(you, dice, crowd)
		var p := Vector3(you.at.x, KvPasserPlan.height(lane.plan, you.at.x, you.at.y), you.at.y)
		var eye := p + Vector3.UP * 1.62
		var t := Time.get_ticks_usec()
		crowd.update(DT, now, eye, p)
		out.thought_us += Time.get_ticks_usec() - t
		var here: Array = crowd.here()
		out.least = mini(out.least, here.size())
		out.sum += here.size()
		out.ticks += 1
		for o: KvPassers.One in crowd.people:
			var id: String = o.look.id
			out.track = hash([out.track, o.at.snappedf(0.001), o.out])
			out.late = maxf(out.late, o.late)
			var at := KvPassers.spot_of(o)
			if not was.has(id):
				was[id] = [at, o.out, 0]
			if was[id][1] != o.out and i > 0:
				out.come += 1
				var far := Vector2(p.x, p.z).distance_to(o.at)
				if far < 25.0 or not crowd.unseen(o.at, eye):
					wrong.call("comes or goes in sight", "%s at %s, %.1f m from you, minute %.2f" % [id, o.at, far, now])
				if tell:
					print("%.2f %s %s at %s" % [now, id, "goes" if o.out else "comes", o.at])
			elif not o.out and i > 0 and (was[id][0] as Vector2).distance_to(at) > 3.2 * DT + 0.021:
				wrong.call("jumps", "%s from %s to %s, minute %.2f" % [id, was[id][0], o.at, now])
			was[id][0] = at
			was[id][1] = o.out
			if o.out:
				continue
			if o.at.x > 123.6:
				wrong.call("on the rails", "%s %s" % [id, o.at])
			if i % 3 == 0:
				for b: KvLanePlan.Block in walls:
					if at.x > b.lo.x - 0.13 and at.x < b.hi.x + 0.13 and at.y > b.lo.z - 0.13 and at.y < b.hi.z + 0.13 and b.top(o.at.x, o.at.y) > o.y + 0.7 and b.bottom(o.at.x, o.at.y) < o.y + 1.5:
						wrong.call("in a wall", "%s %s in %s, minute %.2f" % [id, o.at, b.name, now])
						break
			var d := at.distance_to(you.at)
			out.near = minf(out.near, d)
			if d < 0.22:                                              # shoulders touch when somebody has the wall behind them
				wrong.call("in you", "%s %.2f m, minute %.2f at %s" % [id, d, now, o.at])
			for q: KvPassers.One in here:
				if q.k > o.k and o.look.get("under", "") != q.look.id and q.look.get("under", "") != o.look.id and KvPassers.spot_of(q).distance_to(at) < 0.32:
					wrong.call("in each other", "%s and %s %.2f m, minute %.2f at %s" % [id, q.look.id, KvPassers.spot_of(q).distance_to(at), now, o.at])
			if o.look.load == "cart":
				for r: String in folk.people:
					var a := folk.at(r)
					if Vector2(a.x, a.z).distance_to(o.at + Vector2(sin(o.yaw), cos(o.yaw)) * 1.44) < 0.7:
						wrong.call("cart in a neighbour", "%s, minute %.2f at %s" % [r, now, o.at])
			for r: String in folk.people:
				var a := folk.at(r)
				if Vector2(a.x, a.z).distance_to(at) < 0.34:
					pairs[id + " " + r] = float(pairs.get(id + " " + r, 0.0)) + DT
					wrong.call("in a neighbour", "%s and %s, minute %.2f at %s" % [id, r, now, o.at])
		for r: String in folk.people:
			var head := folk.at(r) + Vector3.UP * 1.45
			var covered := ""
			if head.distance_to(eye) < 30.0 and head.distance_to(eye) > 2.0:
				for o: KvPassers.One in here:
					if o.at.distance_to(you.at) > 1.0 and crowd._covers(o.at, o, eye, head):      # nearer you stand at somebody's back yourself
						covered = o.look.id
			if tell and covered != "" and hidden.get(r, 0.0) > 0.6 and i % 10 == 0:
				for o: KvPassers.One in here:
					if o.look.id == covered:
						print("HID %.2f %s at %s behind %s at %s wants %.2f (%.1f s, %s), eye %s" % [now, r, folk.at(r), covered, o.at, o.want, o.hides, "" if o.look.has("under") else crowd.plan.stages[o.k][o.stage].kind, eye])
			hidden[r] = float(hidden.get(r, 0.0)) + DT if covered != "" else 0.0
			if hidden[r] > 0.0 and KvPasserPlan.open_between(lane.plan, eye, head):
				out.hid = maxf(out.hid, hidden[r])
			if hidden[r] > 2.0 and hidden[r] <= 2.0 + DT and KvPasserPlan.open_between(lane.plan, eye, head):
				wrong.call("hides a neighbour", "%s behind %s, minute %.2f, you at %s" % [r, covered, now, you.at])
	for o: KvPassers.One in crowd.people:
		if tell and o.late > 1.0:
			print("LATE %s %.1f min: %s, point %d, at %s, held %.1f s" % [o.look.id, o.late, crowd.plan.stages[o.k][o.stage], o.next, o.at, o.hold])
	if tell:
		print("WITH NEIGHBOURS ", pairs)
	out.mean = float(out.sum) / out.ticks
	crowd.free()
	lane.free()
	folk.free()
	return out


## You: walk somewhere, stand a while, walk on, sometimes right through where somebody goes.
static func _wander(you: Dictionary, dice: RandomNumberGenerator, crowd: KvPassers) -> void:
	var gap: Vector2 = you.to - you.at
	if gap.length() < 0.1:
		you.wait -= DT
		if you.wait <= 0.0:
			you.wait = dice.randf_range(1.0, 25.0)
			you.to = Vector2(clampf(you.at.x + dice.randf_range(-45.0, 45.0), 3.0, 118.0), dice.randf_range(-0.55, 0.9))
		return
	you.at += gap.normalized() * minf(gap.length(), dice.randf_range(1.5, 1.7) * DT)
	for i in [3, 16, 17]:                                            # the cart and its man don't make way: you walk round them, as at a wall
		if crowd._pos.size() > i:
			var d: Vector2 = you.at - crowd._pos[i]
			if d.length() < crowd._rad[i] + 0.3:
				you.at = crowd._pos[i] + d.normalized() * (crowd._rad[i] + 0.3)
				you.to.y = you.at.y
				you.stuck = float(you.get("stuck", 0.0)) + DT
				if you.stuck > 1.5:                                  # no way through: turn round
					you.stuck = 0.0
					you.to = Vector2(clampf(you.at.x + 12.0 * signf(d.x), 3.0, 118.0), 0.0)


func _ready() -> void:
	var args: Dictionary = preload("res://game/core/cmdline.gd").current()
	var r := run(int(args.get("seed", 1)), float(args.get("minutes", 40)), 0.0, args.has("tell"))
	for s: String in r.said:
		print("WRONG ", s)
	print("PASSERS here: least %d, mean %.1f; came and went %d times; at most %.1f min behind; nearest to you %.2f m; a neighbour hidden for %.1f s at most; %.0f us each time; track %d" % [r.least, r.mean, r.come, r.late, r.near, r.hid, float(r.thought_us) / r.ticks, r.track])
	print("PASSERS OK" if r.wrong.is_empty() else "PASSERS WRONG %s" % [r.wrong])
	get_tree().quit(0 if r.wrong.is_empty() else 1)
