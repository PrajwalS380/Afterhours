extends Node3D
## The bare rock of level 25 from many sides, without a night round it (K-42):
##   … res://tests/tools/kv_tooth_view.tscn -- --out <dir> [--s 20] [--night 1] [--bare 1] [--shots "x,y,z,lookx,looky,lookz,name;…"]

const SHOTS := "48,3,14,0,18,0,quay;34,2.2,-2,4,17,0,near;13,14,56,2,14,0,south;-56,12,12,0,14,0,back;-14,16,-56,0,14,0,north;42,46,-34,4,14,0,above"


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.set_process(false)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-36, 118, 0)
	l.light_energy = 1.2
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 170
	add_child(l)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.45, 0.53, 0.62)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.5, 0.6, 0.75)
	e.environment.ambient_light_energy = 0.7
	add_child(e)
	if a.has("night"):                       # as on level 25: a pale sky after the storm, and each one's own lamp
		l.light_energy = 0.16
		l.light_color = Color(0.62, 0.74, 1.0)
		e.environment.background_color = Color(0.030, 0.042, 0.060)
		e.environment.ambient_light_energy = 0.16
		e.environment.fog_enabled = true
		e.environment.fog_light_color = Color(0.05, 0.07, 0.10)
		e.environment.fog_density = 0.010
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	sea.mesh.size = Vector2(400, 400)
	sea.position.y = -7.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.10, 0.17, 0.20)
	sea.material_override = m
	add_child(sea)
	var body := AnimatableBody3D.new()
	add_child(body)
	var t := KvTooth.put(body)
	t.stand(float(a.get("s", 20.0)))
	if not a.has("bare"):
		KvToothLook.dress(t)
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	if a.has("night"):
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.72, 0.42)
		lamp.light_energy = 1.1
		lamp.omni_range = 9.0
		lamp.position = Vector3(0.4, -0.5, -0.8)
		cam.add_child(lamp)
	for q: String in str(a.get("shots", SHOTS)).split(";"):
		var v := q.split(",")
		cam.look_at_from_position(Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])))
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(a.out).path_join(v[6] + ".png"))
	get_tree().quit()
