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
	get_tree().quit()
