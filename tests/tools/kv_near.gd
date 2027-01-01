extends Node
## Names every solid block of the lane close to a point: res://tests/tools/kv_near.tscn -- --at "38.7,3.7,1.34;…"


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var lane := KvLane.new()
	lane.quarter = true
	lane.bare = true
	lane.lamps = false
	add_child(lane)
	for p: String in str(a.get("at", "")).split(";"):
		var f := p.split_floats(",")
		var at := Vector3(f[0], f[1], f[2])
		for b in lane.plan.blocks:
			if (at - at.clamp(b.lo, b.hi)).length() < 0.06:
				print("NEAR %s: %s %s  %s to %s" % [p, b.group, b.name, b.lo.snapped(Vector3.ONE * 0.01), b.hi.snapped(Vector3.ONE * 0.01)])
	get_tree().quit()
