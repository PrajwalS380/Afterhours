extends Node
## What tools/kv/island/seen.py needs (K-64): the walls of the lane and the port that never move, how high the ground is, and the
## things of which some can't be seen from everywhere: the plants of the island by plots, the houses of the port and behind the lane.
##   godot --headless --path . res://tests/tools/kv_growth_seen.tscn -- DIR

const MOVES: Array[String] = ["S1", "N1", "S2", "S5"]      ## houses of KvRuins whose roof or wall goes
const HIDES: Array[String] = ["house wall", "wall", "house", "front", "back", "side", "neighbour", "base", "floor", "roof", "inner wall", "outer wall", "stone floor", "parapet"]      ## never a door, a cart or a cupboard


func _ready() -> void:
	var plan := KvLanePlan.make(true, "boat", "none")
	var still := []
	for b in plan.blocks:
		if b.name not in HIDES or b.group == "cover" or b.group in MOVES or b.group == "quay things" or KvBoxYard.covers(b) or KvPortHalls.covers(b) or KvShipLook.covers(b) or b.leans():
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
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("seen.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"still": still, "level": level, "x": r.position.x, "z": r.position.y, "wide": int(r.size.x / KvSeen.SPOT), "deep": int(r.size.y / KvSeen.SPOT), "spot": KvSeen.SPOT, "bands": KvSeen.BANDS, "things": things}))
	f.close()
	print("SEEN %d walls, %d spots, %d things" % [still.size(), level.size(), things.size()])
	get_tree().quit()
