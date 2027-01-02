extends Node
## What one search for a way costs on the big island, and where: -- [--n 400]
func _ready() -> void:
	KvGroundPlan.wanted = true
	KvSurviveNight.level = 6
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var was := Time.get_ticks_usec()
	for k: Dictionary in KvTowns.KINDS:
		for house: String in k.houses:
			KvStreet.ways(k.houses[house])
	print("WAYS   of it reading: %.1f ms" % ((Time.get_ticks_usec() - was) / 1000.0))
	for k: Dictionary in KvTowns.KINDS:
		for house: String in k.houses:
			KvTownFloors.net(house)
	print("WAYS nets upstairs: %.1f ms" % ((Time.get_ticks_usec() - was) / 1000.0))
	was = Time.get_ticks_usec()
	KvLandWays.the()
	print("WAYS land: %.1f ms" % ((Time.get_ticks_usec() - was) / 1000.0))
	var places := []
	for t: Dictionary in KvTowns.all():
		for q: Vector2 in KvTowns.gates(t.kind):
			places.append(KvTowns._out(t, q))
	while places.size() < 120:
		var p := Vector2(rng.randf_range(125, 600), rng.randf_range(-300, 300))
		if KvLandWays.on_land(p) and KvLandWays.the().open_at(p):
			places.append(p)
	for kind in KvTowns.KINDS.size():                # what is made when somebody first goes there
		var t := Time.get_ticks_usec()
		KvTowns.net(kind)
		print("WAYS net of town %d: %.1f ms" % [kind, (Time.get_ticks_usec() - t) / 1000.0])
	var out := []
	var sum := 0.0
	var crc := 0
	var g := KvGround.at_level(6)
	var lands := places.size()
	for q: Array in g.places:
		places.append(q[5])
	places.append_array(g.wakes)
	for i in 400:
		var a: Vector2 = places[rng.randi() % places.size()]
		var b: Vector2 = places[rng.randi() % places.size()]
		var t := Time.get_ticks_usec()
		var w := g.way(a, b)
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		sum += ms
		crc = hash([crc, w])
		var long := 0.0
		for k in w.size() - 1:
			long += w[k].distance_to(w[k + 1])
		out.append([ms, a, b, w.size(), long])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var worst := {"town": 0.0, "land": 0.0, "rooms": 0.0}
	for i in 1500:                                  # the legs, one by one
		var book := {}
		var a: Vector2 = places[rng.randi() % places.size()]
		var b: Vector2 = places[rng.randi() % places.size()]
		var more := 0
		while true:
			await get_tree().physics_frame
			var t := Time.get_ticks_usec()
			var ok := g.in_parts(book, func() -> void: g.way(a, b))
			worst["%d" % more] = maxf(worst.get("%d" % more, 0.0), (Time.get_ticks_usec() - t) / 1000.0)
			more += 1
			if ok:
				break
	print("WAYS worst by part ", worst)
	print("WAYS mean %.2f ms, half %.2f, 90%% %.2f, 99%% %.2f, worst %.2f, hash %d" % [sum / 400, out[200][0], out[40][0], out[4][0], out[0][0], crc])
	for q: Array in out.slice(0, 5):
		print("  ", q, " town ", not KvTowns.of(q[1].x, -q[1].y).is_empty(), not KvTowns.of(q[2].x, -q[2].y).is_empty())
	var T := KvTowns
	var parts := {"cells": [], "star": [], "pull": [], "gates": [], "land_star": [], "land_pull": [], "land_near": []}
	var L := KvLandWays.the()
	for i in 300:
		var t: Dictionary = T.all()[rng.randi() % T.all().size()]
		var g0: Array = T.gates(t.kind)
		var a: Vector2 = g0[rng.randi() % g0.size()]
		var hs: Array = g.places.filter(func(q: Array) -> bool: return not T.of(q[5].x, -q[5].y).is_empty() and T.of(q[5].x, -q[5].y).kind == t.kind)
		var b: Vector2 = T._own(T.of(hs[i % hs.size()][5].x, -hs[i % hs.size()][5].y), hs[i % hs.size()][5]) if hs else g0[0]
		var u := Time.get_ticks_usec()
		var ca := T._cell(a, t.kind)
		var cb := T._cell(b, t.kind)
		parts.cells.append(Time.get_ticks_usec() - u)
		u = Time.get_ticks_usec()
		var raw := T.net(t.kind).get_point_path(ca, cb)
		parts.star.append(Time.get_ticks_usec() - u)
		u = Time.get_ticks_usec()
		T.way(t, T._out(t, a), T._out(t, b))
		parts.pull.append(Time.get_ticks_usec() - u - parts.star[-1] - parts.cells[-1])
		u = Time.get_ticks_usec()
		T.gate(t, T._out(t, a), Vector2(300, 0))
		parts.gates.append(Time.get_ticks_usec() - u)
		var la: Vector2 = places[rng.randi() % lands]
		var lb: Vector2 = places[rng.randi() % lands]
		u = Time.get_ticks_usec()
		ca = L._near(la)
		cb = L._near(lb)
		parts.land_near.append(Time.get_ticks_usec() - u)
		u = Time.get_ticks_usec()
		L._net.get_point_path(ca, cb)
		parts.land_star.append(Time.get_ticks_usec() - u)
		u = Time.get_ticks_usec()
		L.way(la, lb)
		parts.land_pull.append(Time.get_ticks_usec() - u - parts.land_star[-1] - parts.land_near[-1])
	for k: String in parts:
		var q: Array = parts[k]
		q.sort()
		print("WAYS %s: half %.2f, 90%% %.2f, worst %.2f ms" % [k, q[q.size() / 2] / 1000.0, q[q.size() * 9 / 10] / 1000.0, q[-1] / 1000.0])
	get_tree().quit()
