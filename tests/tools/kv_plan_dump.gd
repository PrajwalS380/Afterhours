extends Node
## Writes the plan of both maps as numbers, for tools/kv/cover.py (O-4):
##   godot --headless --path . res://tests/tools/kv_plan_dump.tscn -- DIR


func _ready() -> void:
	for q: bool in [false, true]:
		var p := KvLanePlan.make(q, "boat", "none")
		var out := []
		for b in p.blocks:
			out.append([b.name, b.group, b.lo.x, b.lo.y, b.lo.z, b.hi.x, b.hi.y, b.hi.z, b.dx, b.dz, b.flat])
		var g := KvGround.of(q)
		var pts := []
		for w: Vector2 in g.wakes: pts.append([w.x, -w.y, "wake"])
		for c: Array in g.coats: pts.append([c[1], -c[2], "coat"])
		for s: Array in g.places: pts.append([s[5].x, -s[5].y, "place"])
		var lad := []
		for l: Array in KvWays.of(p).ladders: lad.append([l[0].x, l[0].y, l[0].z, l[2].x, l[2].z])
		var f := FileAccess.open("%s/plan_%d.json" % [OS.get_cmdline_user_args()[0], int(q)], FileAccess.WRITE)
		f.store_string(JSON.stringify({"blocks": out, "points": pts, "ladders": lad}))
		f.close()
	get_tree().quit()
