extends Node
## Settings that are only drawn, compared as pictures: crosshair, hit marker, signs, labels, numbers (AD-2). Headless there is
## no picture, so this needs a screen:
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . res://tests/tools/kv_settings_pictures.tscn [-- --out dir]
## One line for each row; exit code 1 when a row does nothing or the wrong thing.

## row → [one way, other way, what has to be true of the second picture against the first]
const ROWS := {
	"cross": ["dot", "ring", "more"], "cross_ink": ["green", "red", "redder"], "cross_size": [0.4, 2.5, "more"], "cross_thick": [0.5, 3.0, "more"],
	"cross_gap": [0.3, 2.0, "wider"], "cross_shine": [0.2, 1.0, "brighter"], "cross_edge": [false, true, "more"], "cross_dot": [false, true, "more"], "cross_moves": [false, true, "wider"],
	"mark": [false, true, "more"], "mark_ink": ["green", "red", "redder"], "mark_size": [0.6, 2.0, "more"],
	"hud_shine": [0.2, 1.0, "brighter"], "hud_calm": [true, false, "brighter"], "fps": [false, true, "other"], "ammo": ["dots", "count", "other"], "words": [false, true, "more"],
}
const BACK := Color(0.25, 0.25, 0.25)


class Mark extends Control:
	var hit := false

	func _draw() -> void:
		if hit:
			KvCross.mark(self, size * 0.5, 720.0, 1.0, true)
		else:
			KvCross.draw(self, size * 0.5, 720.0, 30.0)


var _view := SubViewport.new()
var _dir := ""


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[a.find("--out") + 1] if a.has("--out") else ""
	_view.size = Vector2i(1280, 720)
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var back := ColorRect.new()
	back.color = BACK
	back.size = _view.size
	_view.add_child(back)
	var bad := 0
	var was := {}
	for id: String in ROWS:
		was[id] = KvPrefs.v(id)
		KvPrefs.put(id, KvPrefs.standard(id))
	for id: String in ROWS:
		var q: Array = ROWS[id]
		var m: Array = [await _look(id, q[0]), await _look(id, q[1])]
		KvPrefs.put(id, KvPrefs.standard(id))
		var ok := false
		match q[2]:
			"more": ok = m[1].inked > m[0].inked * 1.02 + 3
			"other": ok = _differs(m[0].picture, m[1].picture) > 150      # a few letters on a full screen
			"wider": ok = m[1].wide > m[0].wide + 3
			"brighter": ok = m[1].light > m[0].light * 1.1
			"redder": ok = m[1].red > m[0].red + 0.1
		for p: Dictionary in m:
			p.erase("picture")
		print("%s %-12s %s → %s: %s (%s → %s)" % ["ok   " if ok else "WRONG", id, q[0], q[1], q[2], m[0], m[1]])
		bad += int(not ok)
	for id: String in was:
		KvPrefs.put(id, was[id])
	print("PICTURES: %d rows, %d wrong" % [ROWS.size(), bad])
	get_tree().quit(1 if bad else 0)


## The picture with this row put so: how many points are drawn on, how far from the middle, how light, how red.
func _look(id: String, x: Variant) -> Dictionary:
	KvPrefs.put(id, x)
	var c: Control
	if id.begins_with("cross") or id.begins_with("mark"):
		c = Mark.new()
		c.hit = id.begins_with("mark")
		c.size = _view.size
	else:
		var s := KvScreen.new()
		s.gun = {"kind": "rifle", "rounds": 3, "holds": 5, "spare": 5, "aim": false, "up": 1.0, "ads": 0.0, "spread": 9.0, "loading": false}
		c = s
	_view.add_child(c)
	if c is KvScreen:
		c.enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var p := _view.get_texture().get_image()
	if _dir != "":
		p.save_png("%s/%s_%s.png" % [_dir, id, x])
	c.queue_free()
	await get_tree().process_frame
	var out := {"picture": p, "inked": 0, "wide": 0, "light": 0.0, "red": 0.0}
	var bright := 0
	for py in p.get_height():
		for px in p.get_width():
			var q := p.get_pixel(px, py)
			var off := absf(q.r - BACK.r) + absf(q.g - BACK.g) + absf(q.b - BACK.b)
			if off > 0.06:
				out.inked += 1
				out.wide = maxi(out.wide, absi(px - p.get_width() / 2))
				out.light += maxf(q.get_luminance() - BACK.get_luminance(), 0.0)
				if off > 0.5:
					out.red += q.r - q.g
					bright += 1
	out.red = snappedf(out.red / maxi(bright, 1), 0.01)
	out.light = snappedf(out.light, 0.1)
	return out


func _differs(a: Image, b: Image) -> int:
	var many := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			many += int(absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.15)
	return many
