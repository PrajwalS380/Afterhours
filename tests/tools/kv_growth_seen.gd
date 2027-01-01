extends Node
## What tools/kv/island/seen.py needs (K-64): the walls of the lane and the port that never move, how high the ground is, and the
## plants of the island by plots, each with points on it.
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
	var r := KvGrowth.SEEN_IN
	var level := []
	for j in int(r.size.y / KvGrowth.SPOT):
		for i in int(r.size.x / KvGrowth.SPOT):
			level.append(snappedf(plan.level(r.position.x + (i + 0.5) * KvGrowth.SPOT, r.position.y + (j + 0.5) * KvGrowth.SPOT), 0.01))
	var things := []
	for q: Array in KvGrowth.all():
		var box := KvGrowth.placed(q) * KvGrowth.box_of(q).grow(-0.05)
		things.append([floori(q[1] / KvGrowth.CELL), floori(q[3] / KvGrowth.CELL), box.position.x, box.position.y, box.position.z, box.end.x, box.end.y, box.end.z])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("seen.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"still": still, "level": level, "x": r.position.x, "z": r.position.y, "wide": int(r.size.x / KvGrowth.SPOT), "deep": int(r.size.y / KvGrowth.SPOT), "spot": KvGrowth.SPOT, "bands": KvGrowth.BANDS, "things": things}))
	f.close()
	print("SEEN %d walls, %d spots, %d things" % [still.size(), level.size(), things.size()])
	get_tree().quit()
