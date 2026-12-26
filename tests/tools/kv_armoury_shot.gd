extends Node
## Pictures of the Armoury (K-50).
##   xvfb-run -a godot --path . --resolution 1280x576 res://tests/tools/kv_armoury_shot.tscn -- --out DIR --tier 1 [--only aisle,range] [--bare]

const SHOTS := {"shoot": [Vector3(0.05, 1.85, 2.5), Vector3(-0.9, 1.35, -14.0), 52.0], "reader": [Vector3(0.6, 1.75, 17.9), Vector3(-1.9, 0.75, 15.0), 52.0],
	"aisle": [Vector3(0.3, 1.62, 26.6), Vector3(-0.1, 1.75, 0.0), 62.0], "range": [Vector3(0.75, 1.62, 1.1), Vector3(0.2, 1.45, -40.0), 58.0], "table": [Vector3(0.0, 1.58, 12.3), Vector3(2.7, 0.85, 10.6), 55.0],
	"wall": [Vector3(5.9, 1.65, 17.0), Vector3(9.9, 1.6, 9.0), 62.0], "cage": [Vector3(-2.6, 1.6, 19.6), Vector3(-8.0, 0.9, 25.4), 58.0], "stones": [Vector3(1.2, 1.7, 19.0), Vector3(5.6, 1.0, 25.6), 58.0],
	"high": [Vector3(-8.7, 5.4, 26.5), Vector3(3.5, 1.4, 4.0), 66.0], "straw": [Vector3(-1.2, 1.6, -11.2), Vector3(-3.6, 1.05, -15.0), 45.0], "left": [Vector3(-5.6, 1.62, 4.2), Vector3(-9.4, 1.2, 12.5), 62.0], "back": [Vector3(-1.0, 1.6, -30.0), Vector3(0.0, 1.5, 0.0), 58.0],
	"end": [Vector3(0.0, 1.6, -80.0), Vector3(0.0, 1.3, -102.0), 50.0], "roof": [Vector3(-3.0, 1.6, 16.0), Vector3(5.0, 7.5, 4.0), 72.0]}


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	KvSurfaces.unpack = true
	var tier := int(a.get("tier", 1))
	Graphics.force_tier(tier)
	Graphics.set_process(false)
	var we := WorldEnvironment.new()
	we.environment = KvArmoury.environment()
	add_child(we)
	var hall := KvArmoury.new()
	var t0 := Time.get_ticks_msec()
	add_child(hall)
	print("BUILT in %d ms" % (Time.get_ticks_msec() - t0))
	if not a.has("bare"):
		hall.lay_all()
		for i in 2:
			var nest := KvGunLook.nest("cloudburst", i)
			hall.lay("living/%d" % i, nest)
	if a.has("who"):                                         # somebody at the long table, somebody at the bench
		for q: Array in [["p_zoya", Vector3(-1.35, 0, 15.6), -PI / 2 - 0.2, ["oilskin"], ""], [str(a.who), Vector3(-0.7, 0, 0.12), PI, ["wool"], "kestrel"]]:
			var b := KvBody.new()
			b.who = q[0]
			add_child(b)
			KvWorn.prepare(b)
			b.wear(q[3])
			b.place(q[1], q[2])
			b.hold(q[4])
			for i in 30:
				b.move(1.0 / 30.0, q[1], q[2], Vector3.ZERO)
	var c := Camera3D.new()
	c.near = 0.05
	c.far = 200.0
	add_child(c)
	c.current = true
	hall.go(3.0)
	for n: String in (str(a.only).split(",") if a.has("only") else PackedStringArray(SHOTS.keys())):
		var s: Array = SHOTS[n]
		c.look_at_from_position(s[0], s[1])
		c.fov = s[2]
		hall.look_from(s[0], tier)
		if n == "shoot":
			hall.hit("straw/0", Vector3(-3.6, 1.6, -14.9), Vector3(0, 0, -1), "head", 72.0)
		for i in 14:
			await get_tree().process_frame
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var v := get_viewport()
		print("SHOT %s: %d draws, %d triangles" % [n, v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
		v.get_texture().get_image().save_png("%s/%s_%d.png" % [a.out, n, tier])
	OS.kill(OS.get_process_id())
