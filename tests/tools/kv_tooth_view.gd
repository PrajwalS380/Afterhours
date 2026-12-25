extends Node3D
## The bare rock of level 25 from many sides, without a night round it (K-42):
##   … res://tests/tools/kv_tooth_view.tscn -- --out <dir> [--s 20] [--shots "x,y,z,lookx,looky,lookz,name;…"]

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
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = false
	stone.albedo_color = Color(0.40, 0.41, 0.43)
	var rust := StandardMaterial3D.new()
	rust.albedo_color = Color(0.42, 0.24, 0.16)
	for i: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		if i.get_surface_override_material_count() and i.mesh.surface_get_material(0) == null:
			i.material_override = rust if i.get_parent().name in ["piece_wreck", "piece_mast"] else stone
	var cam := Camera3D.new()
	cam.fov = 62
	add_child(cam)
	for q: String in str(a.get("shots", SHOTS)).split(";"):
		var v := q.split(",")
		cam.look_at_from_position(Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5])))
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(a.out).path_join(v[6] + ".png"))
	get_tree().quit()
