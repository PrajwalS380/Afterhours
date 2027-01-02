extends Node
## Which pieces of the lane's houses are drawn from a place in the lane, and how many triangles each (K-65):
##   godot --headless --path . res://tests/tools/kv_lane_count.tscn -- --at "4,0;45,0"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	Graphics.force_tier(1)
	var lane := KvLane.new()
	lane.quarter = true
	lane.dressed = true
	lane.solid = false
	lane.lamps = false
	lane.ship = "none"
	lane.last = "boat"
	add_child(lane)
	for p: String in args[args.find("--at") + 1].split(";"):
		var f := p.split_floats(",")
		lane.look_from(Vector3(f[0], lane.plan.level(f[0], f[1]) + 2.0, f[1]))
		var eye_ := Vector3(f[0], lane.plan.level(f[0], f[1]) + 2.0, f[1])
		var row_ := KvSeen.from(eye_, lane.plan.level)
		print("COUNT spot ", KvSeen.spot(eye_, lane.plan.level), " hidden rooms ", KvSeen.table().names.keys().filter(func(n: String) -> bool: return n.begins_with("in ") and not KvSeen.has(row_, n)))
		var sum := 0
		for id: String in lane.houses:
			var h: KvHouse = lane.houses[id]
			var by := {}
			for n: String in h.parts:
				if h.parts[n].visible:
					var k := KvHouse.kind_of(n) + ("_back" if n.ends_with("_back") else "")
					by[k] = by.get(k, 0) + h._triangles_of(n)
					sum += h._triangles_of(n)
			print("COUNT %s %s %s" % [p, id, by])
		print("COUNT %s all %d" % [p, sum])
	get_tree().quit()
