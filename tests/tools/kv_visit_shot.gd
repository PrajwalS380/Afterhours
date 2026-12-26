extends Node
## Pictures of the Armoury as a player sees it: --out <dir>


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var dir: String = a[a.find("--out") + 1]
	seed(4)
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	RenderingServer.render_loop_enabled = false
	KvMatch.wanted = {"mode": "kv_armoury", "level": 1, "rules": {}, "seats": [{"id": "x", "name": "", "team": 0}]}
	var n := KvSurviveNight.new()
	n.seed_ = 5
	add_child(n)
	Graphics.set_process(false)
	var t := Time.get_ticks_usec()
	await _go(60)
	print("saved: a tick %.1f ms" % ((Time.get_ticks_usec() - t) / 60000.0))
	await _save(dir + "/m1.png")
	var v := n.room.visit
	n.walker.place(v.to_global(Vector3(1.6, 0.05, 20.4)), 0.0)
	n.walker.eye.yaw = PI + 0.75
	await _go(20)
	print("saved: near the stone ", v.options().map(func(o: Dictionary) -> String: return o.id))
	await _save(dir + "/m2.png")
	n._done({"id": "hall/living/0", "at": v.spot("living/0")})
	await _go(40)
	n.walker.place(v.to_global(Vector3(0.7, 0.05, 0.15)), 0.0)
	n.walker.eye.yaw = 0.0
	n.walker.eye.pitch = 0.0
	await _go(30)
	n.walker.screen.aim_pressed.emit()
	await _go(25)
	for i in 5:
		n.fists.gun.pull()
		await _go(4)
	print("saved: shots ", n.deeds.shots, " rounds ", n.fists.gun.rounds)
	await _save(dir + "/m3.png")
	n.walker.screen.aim_pressed.emit()
	n._done({"id": "hall/look/5", "at": v.spot("look/5")})
	await _go(40)
	await _save(dir + "/m4.png")
	get_tree().quit()


func _go(many: int) -> void:
	for i in many:
		await get_tree().physics_frame


func _save(f: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(f)
	print("saved ", f)
	RenderingServer.render_loop_enabled = false
