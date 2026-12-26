extends Node
## Pictures of the ferry's deck (K-50).
##   xvfb-run -a godot --path . --resolution 1280x576 res://tests/tools/kv_ferry_shot.tscn -- --out DIR --tier 1 [--only room,you] [--people 7] [--left 5]

const SHOTS := {"room": [], "you": [], "away": [], "side": [Vector3(-15, 1.0, -9.0), Vector3(0, 2.2, 5.0), 55.0], "bow": [Vector3(0, 1.65, -1.0), Vector3(0.6, 1.0, -12.0), 62.0], "high": [Vector3(-7, 9, -16), Vector3(0, 1, 3), 55.0], "quay": [Vector3(9.4, 1.8, -9.0), Vector3(0, 1.8, 6.0), 58.0]}
const WHO := ["p_ishan", "p_zoya", "arjun", "p_tara", "p_dev", "meera"]
const COATS := ["wool", "oilskin", "ferry", "cotton", "padded", "cape", "poncho"]
const GUNS := ["kestrel", "", "shotgun", "", "bagula", "rifle", ""]


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	KvSurfaces.unpack = true
	var tier := int(a.get("tier", 1))
	Graphics.force_tier(tier)
	Graphics.set_process(false)
	var we := WorldEnvironment.new()
	we.environment = KvFerryDeck.environment()
	add_child(we)
	var deck := KvFerryDeck.new()
	var t0 := Time.get_ticks_msec()
	add_child(deck)
	print("BUILT in %d ms" % (Time.get_ticks_msec() - t0))
	for i in int(a.get("people", 0)):
		var b := KvBody.new()
		b.who = WHO[i % WHO.size()]
		add_child(b)
		KvWorn.prepare(b)
		b.wear([COATS[i % COATS.size()]])
		var at := deck.stand(i)
		b.place(at.origin, deck.facing(i))
		b.hold(GUNS[i % GUNS.size()])
		b.look_at_point = KvFerryDeck.EYES.room[0]
		for k in 30:
			b.move(1.0 / 30.0, at.origin, deck.facing(i), Vector3.ZERO)
	if a.has("left"):
		deck.cast_off()
		deck.left = float(a.left)
	for n: String in (str(a.only).split(",") if a.has("only") else PackedStringArray(SHOTS.keys())):
		var s: Array = SHOTS[n]
		if s:
			deck.lens.look_at_from_position(s[0], s[1])
			deck.lens.fov = s[2]
		else:
			deck.see(n)
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var v := get_viewport()
		print("SHOT %s: %d draws, %d triangles" % [n, v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
		v.get_texture().get_image().save_png("%s/%s_%d.png" % [a.out, n, tier])
	OS.kill(OS.get_process_id())
