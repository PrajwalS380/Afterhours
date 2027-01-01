extends Node
## The wreck of the month, played by a finger (chapter 69), as pictures for docs/testroom/film.py:
##   xvfb-run -a godot --path . --fixed-fps 30 --resolution 1066x480 res://tests/tools/kv_wreck_film.tscn -- --dir <dir>
## Real pages and real touches; only the coins and which hatch hides what are set beforehand.

## [s after the last one, what is touched, words]
const PLAY := [
	[2.0, "", "Home. The stranded ship is this month's event"], [1.6, "page:wreck", "Touch it"],
	[2.2, "wreck:see:shikra:washing_line", "See and hold every prize before you pay"], [1.8, "wreck:see:kestrel:cloudburst", "Cloudburst, the ultra-premium one"],
	[2.4, "wreck:hatch:2", "Choose any hatch"], [1.0, "wreck:open", "149 Mohar. The chance stands on the page: 1 in 10"],
	[2.6, "wreck:hatch:8", "Nothing comes twice, so now it's 1 in 9"], [1.0, "wreck:open", ""],
	[2.6, "wreck:hatch:5", "1 in 8"], [1.0, "wreck:open", "Found it"],
	[9.0, "wreck:carry", "Carry it"], [3.0, "", ""]]

var _home: KvFireside
var _dir := ""
var _lines: PackedStringArray = []


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	_dir = str(a.dir)
	DirAccess.make_dir_recursive_absolute(_dir)
	Graphics.force_tier(1)
	Graphics.set_process(false)
	KvSurfaces.unpack = true
	KvHomeFace._shown_once = true
	KvStory.news = {}
	var p := KvPurse.new()
	p.mohar = 3000
	p.kauri = 2350
	p.moti = 24
	KvPurse._one = p
	_home = KvFireside.new()
	add_child(_home)
	var id: String = KvWreck.tonight(Time.get_unix_time_from_system()).id
	var all: Array = KvWreck.holds(id, p)
	all.erase(KvWreck.of(id).top)
	all.insert(5, KvWreck.of(id).top)
	p.wrecks[id] = ",".join(all)
	for i in 20:
		await get_tree().process_frame
	var words := ""
	for step: Array in PLAY:
		for i in int(step[0] * 10.0):
			await _picture(Vector2.INF, words)
		if step[2] != "":
			words = step[2]
		if step[1] == "":
			continue
		var at := Vector2.INF
		for h: Array in _home.face._hits:
			if h[1] == step[1]:
				at = (h[0] as Rect2).get_center()
		if at == Vector2.INF:
			print("NOT THERE: ", step[1], " ", _home.face._hits.map(func(h: Array) -> String: return h[1]))
		for i in 3:
			if i == 2:
				_home.face.choose(step[1])
			await _picture(at, words)
	var f := FileAccess.open(_dir.path_join("film.txt"), FileAccess.WRITE)
	f.store_string("\n".join(_lines) + "\n")
	f.close()
	print("DONE %d pictures" % _lines.size())
	OS.kill(OS.get_process_id())


## Ten a second: three steps of 1/30 s, then one picture.
func _picture(finger: Vector2, words: String) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().process_frame
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_lines.append("%.2f|%s|%s" % [_lines.size() * 0.1, "" if finger == Vector2.INF else "%d,%d" % [int(finger.x), int(finger.y)], words])
	get_viewport().get_texture().get_image().save_jpg(_dir.path_join("%05d.jpg" % _lines.size()), 0.92)
