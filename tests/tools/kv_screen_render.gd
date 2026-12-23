extends Node
## Pictures of the empty screen in five moments, over a dark street-like background.
##   xvfb-run -a godot --path . --resolution 1600x720 res://tests/tools/kv_screen_render.tscn -- --out <dir>


func _ready() -> void:
	var out := str(preload("res://game/core/cmdline.gd").current().get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(.03, .07, .10), Color(.22, .17, .12), Color(.05, .06, .08)])
	g.gradient.offsets = PackedFloat32Array([0, .6, 1])
	g.fill_to = Vector2(.3, 1)
	var back := TextureRect.new()
	back.texture = g
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var s := KvScreen.new()
	add_child(s)
	await _shot(out, "1_nothing_near")
	s.finger_down(0, Vector2(260, 500))
	s.finger_move(0, Vector2(300, 440), Vector2(40, -60))
	await _near(s, {"id": "f", "verb": "talk", "at": Vector3(0, 0, -1)})
	await _shot(out, "2_someone_near")
	s.tell("cold")
	await _near(s, {"id": "b", "verb": "search", "at": Vector3(0, 0, -1), "hold": 1.0})
	s.finger_down(1, s.big_at())
	for i in 18:
		s.hand.update([{"id": "b", "verb": "search", "at": Vector3(0, 0, -1), "hold": 1.0}], Vector3.ZERO, Vector3(0, 0, -1), 1.0 / 30)
	await _shot(out, "3_searching")
	s.let_go()
	var all := Control.new()
	add_child(all)
	all.draw.connect(func() -> void:
		var i := 0
		for v: String in KvSigns.LINES:
			KvSigns.draw(all, v, Vector2(140 + i * 145, 220), 46, KvScreen.INK)
			i += 1)
	await _shot(out, "4_signs")
	get_tree().quit()


func _near(s: KvScreen, o: Dictionary) -> void:
	s.hand.update([], Vector3.ZERO, Vector3(0, 0, -1), .1)
	s.hand.update([o], Vector3.ZERO, Vector3(0, 0, -1), .1)
	await get_tree().create_timer(.3).timeout


func _shot(out: String, name_: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_ + ".png"))
