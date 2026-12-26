extends Node
## Every block of the port quarter and the lane as json, for tools/kv/quarter/cover.py: name, group, x, x, z, z, and how high its
## bottom and top are above the ground in its middle.
##   godot --headless --path . res://tests/tools/kv_plan_blocks.tscn -- out.json


func _ready() -> void:
	var p := KvLanePlan.make(true)
	var out := []
	for b: KvLanePlan.Block in p.blocks:
		var x := (b.lo.x + b.hi.x) * 0.5
		var z := (b.lo.z + b.hi.z) * 0.5
		var y: float = KvQuarterPlan.height(p, x)
		out.append([b.name, b.group, b.lo.x, b.hi.x, b.lo.z, b.hi.z, b.bottom(x, z) - y, b.top(x, z) - y])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	f = FileAccess.open(OS.get_cmdline_user_args()[0] + ".holds", FileAccess.WRITE)      # pipes and ladders of the lane
	f.store_string(JSON.stringify(p.holds.map(func(h: Dictionary) -> Array: return [h.a.x, h.a.z])))
	f.close()
	f = FileAccess.open(OS.get_cmdline_user_args()[0] + ".keep", FileAccess.WRITE)      # [x, x, side]: here nothing may stand in the lane
	var keep := [[6.4, 12.6, 0]]                         # boats pass between the two deep steps
	for list: Array in [KvSeaCrates.FIRST, KvSeaCrates.LOWER, KvSeaCrates.UPPER, KvSeaCrates.HIGH[0], KvSeaCrates.HIGH[1], KvSeaCrates.HIGH[2]]:
		for q: Array in list:
			keep.append([q[0] - 0.75, q[0] + 0.75, -1])      # crates land here
	for q: Array in KvFlood.FLOATS:
		if q[7] != 1 and absf(q[2]) < 1.6 and absf(q[2]) + q[6] > 0.85:
			keep.append([q[1] - 0.9, q[1] + 0.9, signf(q[2])])
	f.store_string(JSON.stringify(keep))
	f.close()
	get_tree().quit()
