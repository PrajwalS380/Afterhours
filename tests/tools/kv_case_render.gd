extends Node
## Pictures of the case wall and of accusing.
##   xvfb-run -a godot --path . --resolution 1600x720 res://tests/tools/kv_case_render.tscn -- --out <dir>

const CASE := {"level": 1, "state": "open", "tries_left": 3, "board": {"version": 1, "threads": [{"a": "c3", "b": "dsouza"}, {"a": "c1", "b": "farid"}, {"a": "c1", "b": "c2"}, {"a": "c5", "b": "javed"}],
	"cards": [{"clue": "c1", "x": .06, "y": .15}, {"clue": "c2", "x": .02, "y": .9}, {"clue": "c3", "x": .50, "y": .30}, {"clue": "c5", "x": .80, "y": .75}]},
	"suspects": [{"id": "farid", "name": "Farid"}, {"id": "dsouza", "name": "Mrs D'Souza"}, {"id": "gopi", "name": "Gopi"}, {"id": "javed", "name": "Javed"}],
	"clues": [{"id": "c0", "sense": "felt", "text": "Under board 1: a key in a tin of buttons. Someone climbed three floors to put it there at 3:16, with bare fingers, humming"},
	{"id": "c1", "sense": "felt", "text": "A plaster cast cut in two, heel to hip. Somebody wrote on it: \"Farid, that Tuesday, no stairs\""},
	{"id": "c2", "sense": "heard", "text": "The stairs woman: \"Farid slept on the ground floor that week. We carried up nothing but the soup.\""},
	{"id": "c3", "sense": "seen", "text": "The operator's slip from that Tuesday: Mrs D'Souza, line 2, from 3:10 to 3:21"},
	{"id": "c5", "sense": "heard", "text": "A net maker remembers that Tuesday: Gopi had both hands in bandages, a hook had torn them"},
	{"id": "c7", "sense": "seen", "text": "A rent tag with no number, between two boards"}]}


func _ready() -> void:
	TranslationServer.set_locale("hi" if "--hindi" in OS.get_cmdline_user_args() else "en")
	var out := str(preload("res://game/core/cmdline.gd").current().get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var b := KvCaseBook.new()
	b.file = "user://render_kv_case.json"
	DirAccess.remove_absolute(b.file)
	b.ask = func(n: String, _p: Dictionary) -> Dictionary:
		if n == "kv_case_accuse":
			return {"ok": true, "data": {"result": "right", "state": "solved", "tries_left": 3, "truth": {"why": "I kept a promise to your father."}}}
		return {"ok": true, "data": CASE.duplicate(true)}
	await b.open()
	var w := KvWall.new(b)
	add_child(w)
	await _shot(out, "1_wall")
	w.reading = "c3"
	w.queue_redraw()
	await _shot(out, "2_close")
	w.queue_free()
	var a := KvAccuse.new(b, "javed")
	add_child(a)
	a.choose("c1")
	a.choose("c3")
	await _shot(out, "3_accuse")
	await a.say()
	await _shot(out, "4_answer")
	a.queue_free()
	var back := ColorRect.new()
	back.color = Color(.10, .12, .13)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var s := KvSay.new()
	add_child(s)
	s.set_process(false)
	s.set_papers(2)
	s.clue({"id": "c0", "sense": "felt", "text": CASE.clues[0].text})
	s._age = 1.0
	await _shot(out, "5_found")
	s.line("Farid", "x", true, ["paper", "dots"])
	s._age = 1.0
	await _shot(out, "6_says")
	var all := Control.new()                          # every sign, to look at
	all.set_anchors_preset(Control.PRESET_FULL_RECT)
	all.draw.connect(func() -> void:
		all.draw_rect(Rect2(Vector2.ZERO, all.size), KvPicture.PAPER)
		var k := 0
		for n: String in KvSigns.LINES:
			var h := all.size.y
			KvSigns.draw(all, n, Vector2(h * (.10 + .17 * (k % 12)), h * (.09 + .155 * (k / 12))), h * .055, KvPicture.INK)
			k += 1)
	add_child(all)
	await _shot(out, "7_signs")
	get_tree().quit()


func _shot(out: String, name_: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_ + ".png"))
