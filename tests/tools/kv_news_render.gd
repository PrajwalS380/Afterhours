extends Node
## Pictures of what is new on a level (S-16), staged: the clock is moved, you can't die.
##   … res://tests/tools/kv_news_render.tscn -- --level 16 --id yard_shed --s "-1.5,-0.3,0.4,0.9,1.5,2.2" --out DIR     a flying roof
##   … -- --level 20 --cam "22,120,22,90" --s "-2,4,9" --out DIR         a white-out, from (x, z) toward (x, z)

var _n := KvSurviveNight.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 16))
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
	_n.walker.screen.visible = false
	_n.walker.hold_eye = true
	var out := str(a.get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var t0 := 0.0
	var flight := {}
	if _n.tin:
		for f in _n.tin.flights:
			if f.id == str(a.get("id", "yard_shed")):
				flight = f
		var way: Vector3 = (flight.to - flight.from).normalized()
		from = flight.to + way.cross(Vector3.UP) * float(a.get("side", 9.0)) + way * 3.0
		t0 = flight.t
		print("FLIGHT ", flight)
	if a.has("cam"):
		var c := str(a.cam).split_floats(",")
		from = Vector3(c[0], 0, c[1])
		to = Vector3(c[2], 0, c[3])
	if _n.white:
		t0 = _n.white.all[int(a.get("nth", 2))].t
	var foot: float = _n.lane.plan.level(from.x, from.z)
	from.y = foot + 1.62
	to.y = _n.lane.plan.level(to.x, to.z) + 1.4
	_n.walker.place(Vector3(from.x, foot + 0.05, from.z), 0.0)
	var shots := str(a.get("s", "0,1,2")).split_floats(",")
	_n.rules.t = t0 + shots[0] - 3.0
	for i in shots.size():
		while _n.rules.t < t0 + shots[i]:
			_n.rules.people.me.life = 100.0
			_n.walker.needs.warmth = 80.0
			var look: Vector3 = KvTinRoofs.pose(flight, _n.rules.t).origin if not flight.is_empty() and not a.has("still") else to
			_n.walker.eye.global_position = from
			_n.walker.eye.look_at(look)
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%02d.png" % i))
		print("SHOT %d at %.2f" % [i, _n.rules.t - t0])
	get_tree().quit()
