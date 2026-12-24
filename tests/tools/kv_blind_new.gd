extends Node3D
## The new game's side of the blind pictures (K-25), as the game draws it on a strong phone, without buttons:
##   xvfb-run -a godot --path . --resolution 1280x720 res://tests/tools/kv_blind_new.tscn -- --out <dir> [--only rain,crowd,cloth,stairs,room,fire,face,city,fog]
## Saves <theme>_new.png. `face` needs `fire` before it. The older game's side is kv_blind_old.tscn, the page itself tools/kv/blind/make.py.
var _out := ""
var _n: KvNight


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	_out = a[a.find("--out") + 1]
	DirAccess.make_dir_recursive_absolute(_out)
	Graphics.force_tier(2)
	_n = KvNight.new()
	add_child(_n)
	Graphics.set_process(false)
	_n.offers.on = false
	_n.chase.done = true
	_n.walker.screen.visible = false
	for t: String in (a[a.find("--only") + 1] if a.has("--only") else "rain,crowd,cloth,stairs,room,fire,face,city,fog").split(","):
		await call("_" + t)
		print("BLIND new ", t)
	for i in 60:
		await get_tree().process_frame
	get_tree().quit()


func _look(at: Vector3, yaw: float, pitch: float, minute: float, first := true) -> void:
	_n.minute = minute
	_n.walker.place(at, yaw)
	_n.walker.eye.pitch = pitch
	_n.walker.eye.first_person = first


## Runs the night without drawing, then takes the picture. `cam`: [from, to, opening], else through the player's own eyes.
func _save(theme: String, ticks := 90, cam := []) -> void:
	RenderingServer.render_loop_enabled = false
	for i in ticks:
		await get_tree().physics_frame
	var c: Camera3D
	if cam:
		c = Camera3D.new()
		c.fov = cam[2]
		c.near = 0.05
		c.far = 900.0
		_n.add_child(c)
		c.look_at_from_position(cam[0], cam[1])
		c.make_current()
		for i in 6:
			await get_tree().physics_frame
	for l in find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	RenderingServer.render_loop_enabled = true
	for q in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(theme + "_new.png"))
	if c:
		c.queue_free()
		_n.walker.eye.make_current()


func _street(x: float) -> float:
	return _n.lane.plan.street(x) + 0.05


func _rain() -> void:
	_look(Vector3(8.0, _street(8.0), 0.3), -PI / 2, 0.02, 4.0)
	await _save("rain")


func _crowd() -> void:
	_look(Vector3(24.5, _street(24.5), 0.75), -1.5, -0.03, 8.2)      # strangers in the lane (K-26), under a tin roof
	await _save("crowd", 240)
	print("BLIND people at ", _n.minute, " ", _n.folk._at)


func _cloth() -> void:
	_look(Vector3(73.0, _street(73.0), 0.8), PI / 2, 0.2, 6.0)
	var y := _street(66.0)
	await _save("cloth", 90, [Vector3(69.5, y + 1.7, 1.0), Vector3(66.3, y + 6.2, -1.9), 42.0])


func _stairs() -> void:
	var x: float = float(_n.lane.plan.data.step0) - 1.5
	_look(Vector3(x, _street(x), 0.0), -PI / 2, -0.12, 4.0, false)
	_n.walker.screen.move = Vector2(0, 0.6)
	await _save("stairs", 90)
	_n.walker.screen.move = Vector2.ZERO


func _room() -> void:
	_look(KvLanePlan.in_lane(_n.lane.plan.plot("N3"), 7.5, KvRoom.FLOOR + 0.02, -0.7), 0.9, -0.2, 6.0)
	_n.lane.bulb = 1.0
	await _save("room", 60)


func _fire() -> void:
	_look(Vector3(23.6, 3.0, -15.6), PI - 0.25, -0.12, 6.0)
	_n.fire.come()
	await _save("fire", 200)


func _face() -> void:
	_n.walker.look.visible = false           # you stand beside the picture
	var b: KvBody = _n.folk.bodies.get("farid")
	var head := b.bone_at("head") + Vector3(0, 0.05, 0)
	var way := (_n.fire.global_position - head) * Vector3(1, 0, 1)
	await _save("face", 5, [head + way.normalized().rotated(Vector3.UP, 0.4) * 1.0, head, 32.0])
	_n.walker.look.visible = true


func _city() -> void:
	var top: float = _n.lane.plan.data.heights.godown
	_look(Vector3(79.2, top + 0.05, 3.2), 0.3, 0.0, 6.0)
	await _save("city", 60)


## The rule's thick fog; KvNight says how thick each tick, so it is told off for the picture.
func _fog() -> void:
	_look(Vector3(8.0, _street(8.0), 0.3), -PI / 2, 0.02, 4.0)
	for i in 60:
		await get_tree().physics_frame
	_n.set_process(false)
	_n.set_physics_process(false)
	_n.fog.weather({"fog": 22.0, "rain": 0.0})
	_n.rain.weather({"fog": 22.0, "rain": 0.0})
	await _save("fog", 90)
