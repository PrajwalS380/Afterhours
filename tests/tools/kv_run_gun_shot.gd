extends Node
## The player with a gun in the real night, a strip of eight moments a row: runs, runs in zigzag, goes aside over the sights, walks
## backwards firing, crouches along (chapter 73).
##   R=300x340 … res://tests/tools/kv_run_gun_shot.tscn --fixed-fps 60 -- --out a.png [--kind khatmal]

const ROWS := [["walk", Vector2(0, 0.5), false, false], ["run", Vector2(0, 1), true, false], ["zigzag", Vector2(1, 0.5), false, false], ["aside", Vector2(1, 0), false, true],
	["back", Vector2(0, -1), false, true], ["low", Vector2(0, 1), false, false]]
var _n := KvSurviveNight.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n._wear("oilskin")
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	var w := _n.walker
	w.screen.enabled = true
	w.hold_eye = false
	w.unseen = false
	w.rest = false
	_n._take_in_hand("me", str(a.get("kind", "khatmal")), 20, 40)
	var c := Camera3D.new()
	add_child(c)
	c.fov = 24.0
	c.near = 3.9                            # the walls between are cut away
	var lamp := OmniLight3D.new()
	lamp.light_energy = 2.2
	lamp.omni_range = 12.0
	add_child(lamp)
	var size := Vector2(240, 300)
	var out := Image.create(int(size.x) * 8, int(size.y) * ROWS.size(), false, Image.FORMAT_RGB8)
	var g := _n.fists.gun
	for r in ROWS.size():
		var row: Array = ROWS[r]
		w.place(Vector3(21.0 if row[0] in ["zigzag", "aside"] else 20.0, _n.lane.plan.level(20.0, 0.0) + 0.05, -0.9 if row[0] in ["zigzag", "aside"] else 0.0), -PI / 2.0)
		w.eye.yaw = -PI / 2.0
		w.screen.move = Vector2.ZERO
		g.aiming = row[3]
		if row[0] == "low":
			w._crouch = true
		get_viewport().disable_3d = true
		for i in 110:
			_n.rules.people.me.life = 100.0
			if row[0] == "low":
				g.up = 0.0
			if i > 40:
				w.screen.move = (row[1] as Vector2) * (Vector2(-1, 1) if row[0] == "zigzag" and (i / 22) % 2 else Vector2.ONE)
				w.screen.sprinting = row[2]
			if i > 62 and row[0] == "back" and g._wait <= 0.0:
				g.held = true
				_n._pull()
			var k := (i - 62) / 6
			var keep := i >= 62 and (i - 62) % 6 == 0 and k < 8
			if keep:
				get_viewport().disable_3d = false
			await get_tree().process_frame
			if keep:
				w.screen.visible = false
				var mid := w.look.global_position + Vector3.UP * 0.9
				c.look_at_from_position(mid + Basis(Vector3.UP, w.facing) * Vector3(-4.0, 0.9, 2.9), mid)
				lamp.position = c.position.lerp(mid, 0.4) + Vector3.UP
				c.make_current()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var p := get_viewport().get_texture().get_image()
				p.convert(Image.FORMAT_RGB8)
				p.resize(p.get_width() * 300 / p.get_height(), 300)
				out.blit_rect(p, Rect2i(p.get_width() / 2 - 120, 0, 240, 300), Vector2i(k * int(size.x), r * int(size.y)))
				get_viewport().disable_3d = true
		g.held = false
		w.screen.sprinting = false
		if row[0] == "low":
			w._crouch = true
	out.save_png(str(a.get("out", "run.png")))
	OS.kill(OS.get_process_id())
