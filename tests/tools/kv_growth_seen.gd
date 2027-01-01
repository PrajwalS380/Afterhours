extends Node
## What tools/kv/island/seen.py needs (K-64): the walls of the lane and the port that never move, how high the ground is, and the
## things of which some can't be seen from everywhere: the plants of the island by plots, the houses of the port and behind the lane.
##   godot --headless --path . res://tests/tools/kv_growth_seen.tscn -- DIR

const NO_ROOF: Array[String] = ["S1", "N1"]                ## houses of KvRuins whose roof goes …
const NO_SIDE: Array[String] = ["S2", "S5"]                ## … or a side wall: only their front and back hide
const HIDES: Array[String] = ["house wall", "wall", "house", "front", "back", "side", "neighbour", "base", "floor", "roof", "inner wall", "outer wall", "stone floor", "parapet"]      ## never a door, a cart or a cupboard


func _ready() -> void:
	var plan := KvLanePlan.make(true, "boat", "none")
	var still := []
	for b in plan.blocks:
		if b.name not in HIDES or b.group == "cover" or b.group in NO_ROOF and b.name == "roof" or b.group in NO_SIDE and b.name not in ["front", "back", "floor", "base"] or b.group == "quay things" or KvBoxYard.covers(b) or KvPortHalls.covers(b) and b.name == "roof" or KvShipLook.covers(b) or b.leans():
			continue
		var big := b.hi - b.lo
		if big.y > 0.9 and maxf(big.x, big.z) > 0.9 or minf(big.x, big.z) > 1.5:
			still.append([b.lo.x, b.lo.y, b.lo.z, b.hi.x, b.hi.y, b.hi.z, b.name])
	var r := KvSeen.IN
	var level := []
	for j in int(r.size.y / KvSeen.SPOT):
		for i in int(r.size.x / KvSeen.SPOT):
			level.append(snappedf(plan.level(r.position.x + (i + 0.5) * KvSeen.SPOT, r.position.y + (j + 0.5) * KvSeen.SPOT), 0.01))
	var things := []
	for q: Array in KvGrowth.all():
		var box := KvGrowth.placed(q) * KvGrowth.box_of(q).grow(-0.05)
		things.append(["plot %d %d" % [floori(q[1] / KvGrowth.CELL), floori(q[3] / KvGrowth.CELL)], 0, box.position.x, box.position.y, box.position.z, box.end.x, box.end.y, box.end.z])
	var lane := KvLane.new()
	lane.quarter = true
	lane.dressed = true
	lane.lamps = false
	lane.ship = "none"
	lane.last = "boat"
	add_child(lane)
	var houses := {}
	for id: String in lane.quarter_look.houses:
		houses["house " + id] = lane.quarter_look.houses[id]
	for i in lane.back_rows.rows.size():
		houses["back %d" % i] = lane.back_rows.rows[i].house
	for n: String in houses:                                  # with all that hangs on them
		var box := AABB()
		for m: MeshInstance3D in houses[n].parts.values():
			var b: AABB = houses[n].transform * m.transform * m.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		box = box.grow(0.1)
		things.append([n, 1, box.position.x, box.position.y, box.position.z, box.end.x, box.end.y, box.end.z])
	for id: String in lane.houses:                            # what stands in each storey of the lane's houses: points of the things themselves
		var h: KvHouse = lane.houses[id]
		var at := {}
		for n: String in h.parts:
			if KvHouse.kind_of(n) not in ["furniture", "small"]:
				continue
			var v := PackedVector3Array()
			for i in h.parts[n].mesh.get_surface_count():
				v.append_array(h.parts[n].mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
			var k := KvHouse.things_of(id, n)
			for i in 150:
				var p: Vector3 = h.transform * v[i * v.size() / 150]
				things.append([k, 0, p.x, p.y, p.z, p.x, p.y, p.z])
	var clocks: PackedVector3Array = lane.clocks.cases.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in 400:
		var p: Vector3 = lane.clocks.transform * clocks[i * clocks.size() / 400]
		things.append(["clocks", 0, p.x, p.y, p.z, p.x, p.y, p.z])
	for q: Array in KvSeen.spaces:
		var b: AABB = q[1].grow(-0.03)
		things.append([q[0], 0, b.position.x, b.position.y, b.position.z, b.end.x, b.end.y, b.end.z])
	for t: Dictionary in KvTowns.all():
		var at_: Rect2 = t.rect.grow(1.0)
		var low := KvGroundPlan.the().level(at_.get_center().x, at_.get_center().y)
		things.append(["town " + t.id, 1, at_.position.x, low - 2.0, at_.position.y, at_.end.x, low + 20.0, at_.end.y])
	for f: Array in lane.wide_look._far:                       # points of the ground itself, where it isn't paved or under water
		for q: Array in f[2]:
			var piece: Rect2 = q[0]
			for i in 400:
				var p := piece.position + Vector2(fmod(i * 0.618034, 1.0), (i + 0.5) / 400.0) * piece.size
				var high := KvGroundPlan.the().level(p.x, p.y)
				if high > KvFar.SEA - 0.6 and not KvGrowth.PAVED.any(func(b: Rect2) -> bool: return b.grow(-2.0).has_point(p)):
					things.append([KvGroundLook.name_of(piece), 0, p.x, high + 0.1, p.y, p.x, high + 0.1, p.y])
	var far := KvFar.new()
	far.quarter = true
	add_child(far)
	for i in far.city.size():                                  # its shader draws far things up to 1.6 times as high
		var v: PackedVector3Array = far.city[i].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for k in 400:
			var p := v[k * v.size() / 400]
			things.append(["city %d" % i, 0, p.x, p.y * (1.0 + 0.6 * float(k % 2)), p.z, p.x, p.y * (1.0 + 0.6 * float(k % 2)), p.z])
	var more := {}
	for i in lane.quarter_look.halls.pieces.size():
		more["hall %d" % i] = lane.quarter_look.halls.pieces[i].box
	for i in lane.quarter_look.yard.pieces.size():
		more["yard %d" % i] = lane.quarter_look.yard.pieces[i].box
	for i in lane.back_rows.pieces.size():
		more["shed %d" % i] = lane.back_rows.pieces[i].box
	for i in lane.port_far.parts.size():
		var box := AABB()
		for m: MeshInstance3D in lane.port_far.parts[i].nodes:
			box = m.get_aabb() if box.size == Vector3.ZERO else box.merge(m.get_aabb())
		more["far %d" % i] = box
	for n: String in more:
		var box: AABB = more[n].grow(0.3)
		things.append([n, 1, box.position.x, box.position.y, box.position.z, box.end.x, box.end.y + (2.5 if n.begins_with("hall") else 0.5), box.end.z])
		print("SEEN ", n, " ", box)
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("seen.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"still": still, "level": level, "x": r.position.x, "z": r.position.y, "wide": int(r.size.x / KvSeen.SPOT), "deep": int(r.size.y / KvSeen.SPOT), "spot": KvSeen.SPOT, "bands": KvSeen.BANDS, "things": things, "made": KvSeen.fingerprint(plan), "rooms": KvSeen.rooms.map(func(r: Rect2) -> Array: return [r.position.x, r.position.y, r.end.x, r.end.y])}))
	f.close()
	print("SEEN %d walls, %d spots, %d things" % [still.size(), level.size(), things.size()])
	get_tree().quit()
