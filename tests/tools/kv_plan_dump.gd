extends Node
## Writes the plan of both maps as numbers, for tools/kv/cover.py (O-4):
##   godot --headless --path . res://tests/tools/kv_plan_dump.tscn -- DIR


func _ready() -> void:
	for q: bool in [false, true]:
		var p := KvLanePlan.make(q, "boat", "none")
		var out := []
		for b in p.blocks:
			if b.group != "cover":                                 # what stood there last time is placed anew
				out.append([b.name, b.group, b.lo.x, b.lo.y, b.lo.z, b.hi.x, b.hi.y, b.hi.z, b.dx, b.dz, b.flat])
		var walks := []                                            # where strangers come, wait and go (KvPasserPlan)
		for d: Dictionary in [KvPasserPlan.COMES, KvPasserPlan.GOES]:
			for end: String in d:
				for i in d[end].size() - 1:
					walks.append([d[end][i].x, d[end][i].y, d[end][i + 1].x, d[end][i + 1].y])
				for k in 6:
					var at := KvPasserPlan._outside(end, k, d == KvPasserPlan.GOES)
					walks.append([at.x, at.y, d[end][1].x, d[end][1].y])
		for o: Array in KvPasserPlan.SPOTS + KvPasserPlan.STEP_SEATS + KvPasserPlan.TRAM_STOP:
			walks.append([o[0], o[1], o[0], o[1]])
		var g := KvGround.of(q)
		var pts := []
		for w: Vector2 in g.wakes: pts.append([w.x, -w.y, "wake"])
		for c: Array in g.coats: pts.append([c[1], -c[2], "coat"])
		for s: Array in g.places: pts.append([s[5].x, -s[5].y, "place"])
		var lad := []
		for l: Array in KvWays.of(p).ladders: lad.append([l[0].x, l[0].y, l[0].z, l[2].x, l[2].z])
		var f := FileAccess.open("%s/plan_%d.json" % [OS.get_cmdline_user_args()[0], int(q)], FileAccess.WRITE)
		f.store_string(JSON.stringify({"blocks": out, "points": pts, "ladders": lad, "walks": walks}))
		f.close()
	get_tree().quit()
