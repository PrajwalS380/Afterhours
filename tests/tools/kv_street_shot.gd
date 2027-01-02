extends Node3D
## Pictures of the proof street (K-55):
##   … res://tests/tools/kv_street_shot.tscn -- --out DIR --name a --hour day --eye 1,2,3 --to 4,5,6 [--lens 60] [--people "aim,x,y,z,turn;…"]
const WHO := {"stand": "arjun", "aim": "p_dev", "aim_low": "meera", "low": "p_tara", "run": "p_ishan", "back": "p_zoya"}
var street: KvStreet
var of := 0                                              ## --street 1: chawl and godown (K-56)
var ground: KvGroundLook
var growth: Node3D
var air := preload("res://tests/tools/kv_street_air.gd").new()


func _ready() -> void:
	KvSurfaces.unpack = true
	get_viewport().use_debanding = true
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))           # a slow test machine would switch shadows and sky off on the way
	of = int(a.get("street", 0))
	street = KvStreet.new(not a.has("land") and not a.has("town"), of)      # as on the island: without gardens
	add_child(street)
	add_child(air)
	if a.has("turn"):                                    # it stands elsewhere and looks another way; the views go with it
		street.transform = Transform3D(Basis(Vector3.UP, float(a.turn) * PI / 2.0), Vector3(120, 0, -45))
	if a.has("town"):                                    # on the big island, where the plan puts it
		KvGroundPlan.wanted = true
		ground = KvGroundLook.new()
		add_child(ground)
		if ResourceLoader.exists("res://game/kv/world/island/kv_growth.gd"):
			growth = load("res://game/kv/world/island/kv_growth.gd").new()
			add_child(growth)
		street.transform = KvTowns.all()[int(a.town)].at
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
		for m in street.looks + [street.fading]:
			m.shader = null
	get_viewport().msaa_3d = int(a.get("msaa", get_viewport().msaa_3d)) as Viewport.MSAA
	print("MSAA ", get_viewport().msaa_3d)
	var names := String(a.name).split(",")
	var views := String(a.view).split(";")
	for i in views.size():
		var v := views[i].split_floats(",")
		var hour: String = String(a.hour).split(",")[mini(i, String(a.hour).split(",").size() - 1)]
		street.hour(hour)
		air.hour(hour)
		air.falls(self, hour, of)
		if KvStreet.eyes(Vector3(v[0], v[1], v[2]), of) > 1.0:
			air.env.ambient_light_energy = 0.12 if hour == "day" else 0.4
		air.env.tonemap_exposure *= KvStreet.eyes(Vector3(v[0], v[1], v[2]), of) if hour != "night" else 1.0
		cam.position = street.transform * Vector3(v[0], v[1], v[2])
		cam.look_at(street.transform * Vector3(v[3], v[4], v[5]))
		if ground:
			ground.see(cam.position)
			if growth:
				growth.see(cam.position, Vector2(-cam.basis.z.x, -cam.basis.z.z))
		street.look_from(cam.position, int(a.get("tier", 1)))
		cam.fov = v[6] if v.size() > 6 else 60.0
		await get_tree().create_timer(KvStreet.COMES + 0.1).timeout
		if a.has("half"):                                # every part half way between fine and coarse: no hole may show
			street.set_process(false)
			for n: String in street.parts:
				var q: Dictionary = street.parts[n]
				if q.level >= 0 and not q.fine.is_empty():
					q.was = 1 - q.level
					q.since = KvStreet.COMES * 0.5
					street._fade(q, 0.0)
		var t0 := Time.get_ticks_msec()
		for k in int(a.get("wait", 3)):
			await get_tree().process_frame
		var pic := get_viewport().get_texture().get_image()
		pic.save_png(String(a.out).path_join(names[i] + ".png"))
		var own := 0
		for m: MeshInstance3D in street.find_children("*", "MeshInstance3D", true, false):
			if m.visible and m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				own += m.mesh.surface_get_array_index_len(0) / 3
		print("STREET %d triangles there" % own)
		print("SHOT %s %d ms a frame, draws %d triangles %d" % [names[i], (Time.get_ticks_msec() - t0) / int(a.get("wait", 3)), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()


## Somebody of the game in one of six poses: name,x,y,z,turn
func _stands(q: PackedStringArray) -> void:
	var b := KvBody.new()
	b.who = WHO[q[0]]
	var at := street.transform * Vector3(float(q[1]), float(q[2]), float(q[3]))      # in the street's own metres, as the views
	b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": at.y, "n": Vector3.UP}
	add_child(b)
	var turn := deg_to_rad(float(q[4])) + street.transform.basis.get_euler().y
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
