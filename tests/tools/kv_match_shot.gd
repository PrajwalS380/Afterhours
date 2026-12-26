extends Node
## Pictures of a room's match: --out <dir> --mode kv_deathmatch --at 14


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	var dir: String = arg.call("--out", "/tmp")
	var mode: String = arg.call("--mode", "kv_deathmatch")
	seed(4)
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	RenderingServer.render_loop_enabled = false      # only the pictures that are kept
	KvMatch.wanted = {"mode": mode, "level": 1, "team_size": int(arg.call("--team", "1")), "rules": {}, "seats": [{"id": "x", "name": "", "team": 0}, {"id": "y", "name": "Ravi", "team": 0}]}
	var night := KvSurviveNight.new()
	night.seed_ = 5
	add_child(night)
	Graphics.set_process(false)
	print("saved: ready ", Time.get_ticks_msec())
	for i in int(float(arg.call("--at", "10")) * 30.0):
		await get_tree().physics_frame
	await _save(dir + "/m1.png")
	night.rules.hurt("me", 500.0, "p1", "kestrel")
	for i in 25:
		await get_tree().physics_frame
	await _save(dir + "/m2.png")
	night.room.m._end("team0" if night.room.m.two_sides() else "me")
	for i in 30:
		await get_tree().physics_frame
	await _save(dir + "/m3.png")
	night.room.finish()
	night.room.tally._rows_s = 3.0
	await _save(dir + "/m4.png")
	get_tree().quit()


func _save(f: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(f)
	print("saved ", f)
	RenderingServer.render_loop_enabled = false
