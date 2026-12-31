extends Node3D
## Pictures of the proof street (K-55):
##   … res://tests/tools/kv_street_shot.tscn -- --out DIR --name a --hour day --eye 1,2,3 --to 4,5,6 [--lens 60] [--people "aim,x,y,z,turn;…"]
const WHO := {"stand": "arjun", "aim": "p_dev", "aim_low": "meera", "low": "p_tara", "run": "p_ishan", "back": "p_zoya"}
var street := KvStreet.new()
var air := preload("res://tests/tools/kv_street_air.gd").new()


func _ready() -> void:
	KvSurfaces.unpack = true
	get_viewport().use_debanding = true
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	add_child(street)
	add_child(air)
	if a.has("people"):
		for q in String(a.people).split(";"):
			await _stands(q.split(","))
	var cam := Camera3D.new()
	add_child(cam)
	cam.near = 0.05
	cam.far = 300.0
	cam.make_current()
	air.sun.shadow_enabled = not a.has("plain")
	get_viewport().mesh_lod_threshold = float(a.get("lod", 1.5))
	if a.has("bare"):
		for m: MeshInstance3D in street.parts.values():
			m.material_override = StandardMaterial3D.new()
	if a.has("lean"):
		(street.look.shader as Shader).code = (street.look.shader as Shader).code.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap")
	get_viewport().msaa_3d = int(a.get("msaa", get_viewport().msaa_3d)) as Viewport.MSAA
	print("MSAA ", get_viewport().msaa_3d)
	var names := String(a.name).split(",")
	var views := String(a.view).split(";")
	for i in views.size():
		var v := views[i].split_floats(",")
		var hour: String = String(a.hour).split(",")[mini(i, String(a.hour).split(",").size() - 1)]
		street.hour(hour)
		air.hour(hour)
		air.falls(self, hour)
		if KvStreet.eyes(Vector3(v[0], v[1], v[2])) > 1.0:
			air.env.ambient_light_energy = 0.12 if hour == "day" else 0.4
		air.env.tonemap_exposure *= KvStreet.eyes(Vector3(v[0], v[1], v[2])) if hour != "night" else 1.0
		cam.position = Vector3(v[0], v[1], v[2])
		cam.look_at(Vector3(v[3], v[4], v[5]))
		cam.fov = v[6] if v.size() > 6 else 60.0
		var t0 := Time.get_ticks_msec()
		for k in int(a.get("wait", 3)):
			await get_tree().process_frame
		var pic := get_viewport().get_texture().get_image()
		pic.save_png(String(a.out).path_join(names[i] + ".png"))
		print("SHOT %s %d ms a frame, draws %d triangles %d" % [names[i], (Time.get_ticks_msec() - t0) / int(a.get("wait", 3)), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


## Somebody of the game in one of six poses: name,x,y,z,turn
func _stands(q: PackedStringArray) -> void:
	var b := KvBody.new()
	b.who = WHO[q[0]]
	var at := Vector3(float(q[1]), float(q[2]), float(q[3]))
	b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": at.y, "n": Vector3.UP}
	add_child(b)
	var turn := deg_to_rad(float(q[4]))
	b.place(at, turn)
	b.aim_way = Vector3(sin(turn), 0, cos(turn))
	b.wear(q[5].split("+") if q.size() > 5 else PackedStringArray())
	b.hold("rifle")
	var v := b.aim_way * (4.5 if q[0] == "run" else 0.0)
	at -= v * 1.5
	for k in 45:
		if q[0].begins_with("aim"):
			b.aim = 1.0
		if q[0] in ["low", "aim_low"]:
			b.crouch = 1.0
		at += v / 30.0
		b.move(1.0 / 30, at, turn, v)
	await get_tree().process_frame
