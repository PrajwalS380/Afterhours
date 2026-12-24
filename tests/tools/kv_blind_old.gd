extends Node3D
## The older game's side of the blind pictures (K-25), without buttons or words on the screen:
##   xvfb-run -a godot --path . --resolution 1280x720 res://tests/tools/kv_blind_old.tscn -- --out <dir> [--only crowd,cloth,face,room,stairs,fog,rain,fire,city]
## Saves <theme>_old.png. rain and fog build the whole map: call them one at a time. The new game's side is kv_blind_new.tscn, the page itself tools/kv/blind/make.py.
const Cmdline := preload("res://game/core/cmdline.gd")
var _out := ""


func _ready() -> void:
	var a := Cmdline.current()
	_out = str(a.get("out", "user://blind"))
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.set_value("graphics", "quality_tier", "high")
	Graphics.refresh()
	Graphics.set_process(false)
	for t: String in str(a.get("only", "crowd,cloth,face,room,stairs,fog,rain,fire,city")).split(","):
		var stage := Node3D.new()
		add_child(stage)
		await call("_" + t, stage)
		stage.queue_free()
		await get_tree().process_frame
		print("BLIND old ", t)
	OS.kill(OS.get_process_id())             # leave at once: closing a whole map takes longer than drawing it


func _save(theme: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false
	for l in find_children("*", "Label3D", true, false):       # names over heads
		if (l as Label3D).billboard != BaseMaterial3D.BILLBOARD_DISABLED or "AFTERHOURS" in (l as Label3D).text:
			(l as Label3D).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(theme + "_old.png"))


func _camera(on: Node, at: Vector3, to: Vector3, fov := 62.0) -> void:
	var c := Camera3D.new()
	c.fov = fov
	c.far = 900.0
	on.add_child(c)
	c.look_at_from_position(at, to)
	c.make_current()


func _crowd(s: Node3D) -> void:
	var hub := HubScene.new()
	hub.auto_connect = false
	hub.leave_to = ""
	hub.send_event = func(_ev: Dictionary) -> void: pass
	hub.send_packet = func(_p: int, _d: PackedByteArray) -> void: pass
	s.add_child(hub)
	await get_tree().process_frame
	hub.on_event(1, {"type": "hub_join", "you": 100, "pos": Vector3(0.6, 0, 9.0)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var roster := [{"id": 100, "name": "me"}]
	var people := []
	for i in 12:
		roster.append({"id": i + 1, "name": "p", "user_id": "u%d" % i, "hidden": false, "avatar": AvatarRecipe.random(rng).to_code()})
		var at := Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-5, 5.5))
		people.append({"id": i + 1, "pos": HubDistrict.clamp_walkable(at), "yaw": float(i) * 1.3, "flags": 0, "emote": ["wave", "laugh", "", "clap", "", ""][i % 6], "line": 0})
	hub.apply_roster(roster)
	hub.apply_snapshot({"tick": 1, "people": people})
	hub.controller.yaw = 0.0
	await _save("crowd", 60)


func _spot(s: Node3D, id: String) -> Array:
	DateSpots.build(s, id)
	var seats := s.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.is_in_group(PlayerBody.SEAT_GROUP))
	var people := []
	for i in 2:
		var p: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
		p.puppet = true
		s.add_child(p)
		p.global_position = seats[i].global_position
		p.rotation.y = seats[i].global_rotation.y
		p.seated = true
		people.append(p)
	Graphics.apply(self)
	return people


func _cloth(s: Node3D) -> void:
	_spot(s, "rooftop")
	_camera(s, Vector3(-3.6, 1.55, 2.6), Vector3(-0.6, 1.45, 6.2), 60)
	await _save("cloth")


func _city(s: Node3D) -> void:
	var p := _spot(s, "rooftop")
	var f: Vector3 = -(p[0] as Node3D).global_basis.z
	_camera(s, p[0].global_position + f * 2.4 + Vector3(0, 1.6, 0), p[0].global_position + f * 30.0 + Vector3(0, 4.0, 0))
	for q: Node3D in p:
		q.visible = false
	await _save("city")


func _fire(s: Node3D) -> void:
	var p := _spot(s, "bonfire")
	var f: Vector3 = -(p[0] as Node3D).global_basis.z
	var side := f.cross(Vector3.UP).normalized()
	var mid: Vector3 = (p[0].global_position + p[1].global_position) * 0.5
	_camera(s, mid + f * 3.3 - side * 2.2 + Vector3(0, 1.3, 0), mid + f * 0.4 + Vector3(0, 0.6, 0))
	await _save("fire", 60)


func _face(s: Node3D) -> void:
	var p := _spot(s, "bonfire")
	var head: Vector3 = p[1].global_position + Vector3(0, 1.25, 0)
	var f: Vector3 = -(p[1] as Node3D).global_basis.z
	_camera(s, head + f * 0.95 + f.cross(Vector3.UP).normalized() * 0.35, head, 32)
	await _save("face", 60)


func _room(s: Node3D) -> void:
	var r := HideoutRoom.new()
	var l := CanvasLayer.new()
	l.name = "RoomItself"
	add_child(l)
	l.add_child(r)
	for i in 40:
		await get_tree().process_frame
	if r._overlay:
		r._overlay.visible = false
	for c in r.get_children():
		if c is Control:
			(c as Control).visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join("room_old.png"))
	l.queue_free()


func _stairs(s: Node3D) -> void:
	var intro: Node = load("res://game/scenes/intro/intro.gd").new()
	intro.with_backend = false
	s.add_child(intro)
	await get_tree().process_frame
	intro.goto(intro.Beat.RUN)
	intro.set_process(false)
	var body: PlayerBody = intro.player
	intro.controller.body = null
	intro._rig.set_view(CameraRig.View.TPP)
	body.global_position = Vector3(0, intro.ROOM_Y + 0.05, 2.2)
	for i in 60:
		var c := InputCommand.new()
		c.move = Vector2(0, 0.6)
		c.yaw = PI
		await get_tree().physics_frame
		body.apply_command(c, 1.0 / 30.0)
	var at := body.global_position
	_camera(s, at + Vector3(-0.45, 1.35, -2.3), at + Vector3(0, 1.0, 0.6), 62)
	await _save("stairs", 2)


func _rain(s: Node3D) -> void:
	await _street(s, "rain", "heavy_rain")


func _fog(s: Node3D) -> void:
	await _street(s, "fog", "fog")


## The street of the older game's match, where its players set out.
func _street(s: Node3D, theme: String, weather: String) -> void:
	Weather.apply_shared({"type": weather})
	var lc: Node = load("res://game/modes/last_call/last_call.tscn").instantiate()
	lc.match_seed = 11
	s.add_child(lc)
	lc.controller.yaw = lc.player.rotation.y
	for i in 12:
		await get_tree().physics_frame
	var p: Node3D = lc.player
	var ahead := -p.global_basis.z
	_camera(s, p.global_position + Vector3(0, 1.65, 0) + ahead * 2.0, p.global_position + Vector3(0, 1.75, 0) + ahead * 12.0, 70)
	await _save(theme, 40)
