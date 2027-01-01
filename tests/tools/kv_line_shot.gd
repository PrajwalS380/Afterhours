extends Node
## The purse while the line is broken (LB-1, LB-2): a wish waits for the server.
##   xvfb-run -a godot --path . --resolution 1280x576 res://tests/tools/kv_line_shot.tscn -- --out <dir>
## Nothing of yours is touched: the purse lies in files of its own.

const BASE := "user://line_shot_base.cfg"
const LINE := "user://line_shot_line.cfg"


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	KvHomeFace._shown_once = true
	for f: String in [BASE, LINE]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	var p := KvPurse.kept(BASE)
	var l := KvPurseLine.on(p, LINE)
	l.sign_in = func() -> bool: return true
	var gone := [false]
	var hatches := ["", "", "kestrel/lorry", "", "", "", "", "shikra/tailor", "", ""]
	l.ask = func(_what: String, _q: Dictionary) -> Dictionary:
		if gone[0]:
			return {"ok": false, "code": 0}
		return {"ok": true, "data": {"joined": true, "kauri": 2350, "moti": 64, "mohar": 1192, "owned": ["kestrel/lorry", "shikra/tailor"], "on": {}, "fresh": [], "gifts": [], "stones": [], "nr": 0,
			"now": Time.get_unix_time_from_system(), "wreck": {"mode": "drawn", "id": "tin_circus", "price": 149, "days_left": 9, "holds": hatches}}}
	await l.sync()
	gone[0] = true
	KvPurse._one = p
	KvStory.news = {}
	var h := KvFireside.new()
	add_child(h)
	for q: Array in [["bazaar", {"do": "chest", "kind": "bronze"}, "chest"], ["wreck", {"do": "wreck", "ship": "tin_circus", "hatch": 4}, "wreck"]]:
		l.waits = []
		l.want(q[1])
		await l.sync()
		h.face.page = ""
		h.face.bazaar = null
		h.face.wreck = null
		h.face.show_page(q[0])
		h.face._in = 0.99
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(a.out).path_join(q[2] + "_waits.png"))
	print("DONE")
	OS.kill(OS.get_process_id())
