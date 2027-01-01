extends Node
## Whole survival nights without a picture: -- --seed 1 --runs 1 --level 1. You stand still in it, so it shows what the
## others do by themselves. Prints one line for each night.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var num := func(k: String, d: int) -> int: return int(a[a.find(k) + 1]) if a.has(k) else d
	var talk := a.has("--talk")
	KvGroundPlan.wanted = not a.has("--narrow")      # the big island (chapter 70)
	KvSurvivor.far_m = -1.0 if not a.has("--look") else 40.0
	for r in num.call("--runs", 1):
		KvSurviveNight.level = num.call("--level", 1)
		var n := KvSurviveNight.new()
		n.seed_ = num.call("--seed", 2) + r
		seed(n.seed_)
		add_child(n)
		var told := []
		var fights := [0, 0]
		n.rules.wave.connect(func(w: String) -> void: told.append("%s@%d" % [w, n.rules.t]))
		n.rules.went_out.connect(func(w: String) -> void: told.append("out %s(%s)@%d by %s with %s%s, %.0f m%s" % [w, n.others[w].kind if n.others.has(w) else "you", n.rules.t, n.rules.people[w].by, n.rules.people[w].with, " in the head" if n.rules.people[w].head else "", n.where(w).distance_to(n.where(n.rules.people[w].by)) if n.rules.people.has(n.rules.people[w].by) else 0.0, "" if n.rules.dares() else ", enough"]))
		var land := {"on": 0.0, "up": 0.0, "shots": 0, "blows": 0, "houses": {}, "upstairs": 0.0, "watch": 0.0, "shots_up": 0}      # how much of the night happens on the open land
		var up_there := [0, 0]                # shots and blows on the rock itself (D-1864)
		n.rules.went_down.connect(func(_w: String) -> void: fights[1] += 1)
		n.crates.opened.connect(func(_a: Vector3, w: String) -> void: told.append("%s opens a crate@%d, %d come" % [w, n.rules.t, n.others.values().filter(func(o: KvSurvivor) -> bool: return o.want == "look").size()]))
		n.arms.taken.connect(func(w: String, k: String) -> void: told.append("%s holds %s@%d" % [w, k, n.rules.t]))
		n.clothes.taken.connect(func(w: String, k: String) -> void: told.append("%s wears %s@%d" % [w, k, n.rules.t]))
		var bag := {"found": {}, "used": {}, "thrown": {}, "hurt": 0, "felled": 0}      # chapter 68
		var had := {}
		n.holds.connect(func(w: String) -> void:
			var now: Dictionary = n.fists_of(w).pockets
			for k: String in KvSupplies.KINDS:
				var by := int(now.get(k, 0)) - int(had.get(w, {}).get(k, 0))
				var to: String = "found" if by > 0 else "used"
				if by != 0 and n.rules.people[w].state == "up":
					bag[to][k] = int(bag[to].get(k, 0)) + absi(by)
			had[w] = now.duplicate())
		n.tossed.connect(func(_w: String, k: String, _f: Vector3, _v: Vector3) -> void: bag.thrown[k] = int(bag.thrown.get(k, 0)) + 1)
		n.struck.connect(func(w: String, _by: String, x: Dictionary) -> void:
			if x.how == "blast":
				bag.hurt += 1
				bag.felled += 1 if n.rules.people[w].state != "up" else 0)
		for o: KvSurvivor in n.others.values():
			o.shot_at.connect(func(k: String) -> void:
				told.append("%s fires a %s@%d" % [o.id, k, n.rules.t])
				land.shots_up += 1 if KvGroundPlan.wanted and KvTownFloors.up(o.at()) != "" else 0
				land.shots += 1 if KvLandWays.on_land(Vector2(o.at().x, -o.at().z)) else 0
				if n.rock and n.rock.on_board(o.at()):
					up_there[0] += 1)
			o.fists.broke.connect(func(k: String) -> void: told.append("%s broke@%d" % [k, n.rules.t]))
			o.fists.landed.connect(func(_x: String, _h: float, _v: Vector3, _b: bool) -> void:
				fights[0] += 1
				land.blows += 1 if KvLandWays.on_land(Vector2(o.at().x, -o.at().z)) else 0
				if n.rock and n.rock.on_board(o.at()):
					up_there[1] += 1)
		n.rules.t = n.rules.long * num.call("--from", 0) / 100.0      # percent of the night: only its end
		var next := 0.0
		var armed := {}
		var since := {}                      # who → [place, since when, told]
		var stuck := []
		var guns := {"up": 0.0, "gun": 0.0, "sees": 0.0, "aims": 0.0, "shots": 0, "hides": 0.0, "hides_from": {}, "why": {}, "no": {}}      # s, all together (task 52)
		for o: KvSurvivor in n.others.values():
			o.shot_at.connect(func(_k: String) -> void: guns.shots += 1)
		var tick := 0
		while n.rules.phase != "closed" and n.rules.t < n.rules.long * num.call("--until", 200) / 100.0:
			await get_tree().physics_frame
			tick += 1
			if tick % 15 == 0:
				for o: KvSurvivor in n.others.values():
					if n.rules.people[o.id].state != "up":
						continue
					guns.up += 0.5
					land.up += 0.5
					var house := KvTowns.house_at(o.at() + Vector3.UP) if KvGroundPlan.wanted else ""
					if KvGroundPlan.wanted and KvTownFloors.up(o.at()) != "":
						land.upstairs += 0.5
						land.watch += 0.5 if o.want == "watch" and o._arrived() else 0.0
					if house != "":
						land.houses[house] = float(land.houses.get(house, 0.0)) + 0.5
					land.on += 0.5 if KvLandWays.on_land(Vector2(o.at().x, -o.at().z)) else 0.0
					if o.fists.gun == null or o.fists.gun.empty():
						continue
					guns.gun += 0.5
					if o._cover != Vector3.INF:             # behind something, up or down, or on the way there
						guns.hides += 0.5
						guns.hides_from[o.want] = float(guns.hides_from.get(o.want, 0.0)) + 0.5
					if o._in_sight() == "":
						continue
					guns.sees += 0.5
					if o.aims_at != "":
						guns.aims += 0.5
					else:
						var why := "%s/%s" % [o.kind, o.want]
						guns.why[why] = float(guns.why.get(why, 0.0)) + 0.5
						var no := "held" if o._hold > 0.0 or o.hands > 0.0 else "peace" if not o._no_peace() else "loading" if o.fists.gun.loading != "" or o.fists.gun.rounds == 0 else "blind" if o._sees_foe == "" else "pause" if o._stop_s <= 0.0 else "unsafe" if not o._safe_here() else "far" if n.where(o._sees_foe).distance_to(o.at()) > o._reaches() else "other"
						guns.no[no] = float(guns.no.get(no, 0.0)) + 0.5
			if n.rules.people.me.state != "in":
				n.rules.people.me.life = 100.0
				n.walker.needs.warmth = 100.0
			for o: KvSurvivor in n.others.values():      # on the way somewhere, and in 20 s not two steps farther
				var goes: bool = n.rules.people[o.id].state == "up" and o.next < o.trail.size() and o.want not in ["", "person"] and o.held_s <= 0.0      # who lies flat under fire isn't stuck
				var w: Array = since.get(o.id, [Vector3.INF, 0.0, false])
				if not goes or w[0].distance_to(o.at()) > 1.4:
					since[o.id] = [o.at(), n.rules.t, false]
				elif n.rules.t - w[1] > 20.0 and not w[2]:
					w[2] = true
					stuck.append("%s@%d (%.1f, %.1f, %.1f) wants %s, next (%.1f, %.1f, %.1f)" % [o.id, n.rules.t, o.at().x, o.at().y, o.at().z, o.want, o.trail[o.next].p.x, o.trail[o.next].p.y, o.trail[o.next].p.z])
					if talk:
						print("STUCK ", stuck[-1], " held %.1f hold %.1f hands %.1f lost %s stuck %.1f floor %s vel %s wall %s first %s still %s " % [o.held_s, o._hold, o.hands, o.lost, o._stuck, o.body.is_on_floor(), o.body.velocity.snappedf(0.1), o.body.is_on_wall(), o.first, n.still()], " crumbs ", o._crumbs.slice(-8).map(func(v: Vector3) -> Vector3: return v.snappedf(0.05)), " trail ", o.trail.slice(o.next, o.next + 4).map(func(d: Dictionary) -> Vector3: return d.p.snappedf(0.05)))
			if n.rock and n.rock.since() > 0.0 and n.rules.t > next:      # who is where on the rock
				next = n.rules.t + 10.0
				var up_ := []
				for o: KvSurvivor in n.others.values():
					var at := o.at() - n.rock.body.position
					if n.rock.on_board(o.at()) and o.fists.gun != null and not o.fists.gun.empty():
						armed[o.id] = true
					if n.rules.people[o.id].state in ["up", "down"] and (n.rock.on_board(o.at()) or o.at().z > 40.0):
						up_.append("%s%s %s %d/%d (%.0f,%.0f,%.0f)" % [o.id, "" if n.rules.people[o.id].state == "up" else "!", o.want, o.next, o.trail.size(), at.x, at.y, at.z])
				print("CLIMB %3d in %d, alive %d: %s" % [n.rock.since(), n.rules.taken, n.rules.people.values().filter(func(p: KvSurvive.Person) -> bool: return p.state != "out").size(), "  ".join(up_)])
			if talk and n.rules.t > next:
				next += 30.0
				print("%4d %s taken %d" % [n.rules.t, n.rules.phase, n.rules.taken])
				for o: KvSurvivor in n.others.values():
					var p: KvSurvive.Person = n.rules.people[o.id]
					print("     %s %-7s %-4s life %3d warm %3d wears %-8s wants %-8s at (%.0f, %.1f) lost %s" % [o.id, o.kind, p.state, p.life, o.needs.warmth, o.wear, o.want, o.at().x, -o.at().z, o.lost])
		print("NIGHT level %d seed %d: %d in, winner %s, blows %d, downs %d | %s" % [n.rules.level, n.seed_, n.rules.taken, n.rules.winner, fights[0], fights[1], ", ".join(told)])
		if n.rock:
			var on := []
			for o: KvSurvivor in n.others.values():
				on.append("%s %s %s (%.0f, %.0f, %.0f)" % [o.id, n.rules.people[o.id].state, o.want, o.at().x, o.at().y, o.at().z])
			print("FIGHT ON THE ROCK level %d seed %d: %d shots, %d blows, %d came up with a loaded gun" % [n.rules.level, n.seed_, up_there[0], up_there[1], armed.size()])
			print("ROCK ", ", ".join(on.filter(func(l: String) -> bool: return " out " not in l)))
		print("GUNS level %d seed %d: %s" % [n.rules.level, n.seed_, guns])
		print("LAND level %d seed %d: %s" % [n.rules.level, n.seed_, land])
		print("BAG level %d seed %d: %s, two guns %d" % [n.rules.level, n.seed_, bag, n.others.values().filter(func(o: KvSurvivor) -> bool: return not o.fists.of(0).is_empty() and not o.fists.of(1).is_empty()).size()])
		print("STUCK level %d seed %d: %d %s" % [n.rules.level, n.seed_, stuck.size(), "; ".join(stuck)])
		n.queue_free()
		await get_tree().process_frame
	get_tree().quit()
