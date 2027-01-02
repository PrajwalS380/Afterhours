extends Node
## The whole island as numbers for tools/kv/island/open.py: what is solid, and how high the ground lies at every metre:
##   godot --headless --path . res://tests/tools/kv_open_dump.tscn -- DIR


func _ready() -> void:
	KvGroundPlan.wanted = true
	var plan := KvLanePlan.make(true, "boat", "none")
	var blocks := []
	for b in plan.blocks:
		blocks.append([b.name, b.group, b.lo.x, b.lo.y, b.lo.z, b.hi.x, b.hi.y, b.hi.z, b.dx, b.dz])
	for q: Array in KvGrowth.all():
		if q[0] not in [KvGrowth.STONES, KvGrowth.BUSH, KvGrowth.PALM]:
			var box := KvGrowth.placed(q) * KvGrowth.box_of(q)
			blocks.append(["rock", "growth", box.position.x, box.position.y, box.position.z, box.end.x, box.end.y, box.end.z, 0, 0])
	var land := KvGroundPlan.the()
	var high := PackedFloat32Array()
	var free := PackedByteArray()
	for j in 640:
		for i in 640:
			var x := i - 35.5
			var z := j - 319.5
			high.append(snappedf(land.level(x, z), 0.01) if KvGroundPlan.beyond(x, z) else -9.0)
			free.append(1 if land.is_free(x, z) else 0)
	var towns := KvTowns.all().map(func(t: Dictionary) -> Array: return [t.id, t.rect.position.x, t.rect.position.y, t.rect.end.x, t.rect.end.y])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("open.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"blocks": blocks, "high": Array(high), "free": Array(free), "towns": towns}))
	f.close()
	print("OPEN %d blocks" % blocks.size())
	get_tree().quit()
