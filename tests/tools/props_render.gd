extends Node
## The Harbour's small props side by side (C-12): the downloaded model on the left (while it is still on disk), our
## three variants to its right; one PNG per prop and distance. Prints each one's size, triangles and draws.
##   xvfb-run -a godot --path . --resolution 1600x600 res://tests/tools/props_render.tscn -- --out /tmp/props \
##     [--items barrel_03,old_tyre] [--at 1.5,10] [--night 1] [--yaw 25]
## The distance is from the camera to the nearest prop's front.

const Cmdline := preload("res://game/core/cmdline.gd")
const OLD := "res://game/art/third_party/polyhaven/models/%s/%s_1k.gltf"


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://props"))
	DirAccess.make_dir_recursive_absolute(out)
	Greybox.force_realism = true
	var night := args.has("night")
	if night:
		var n := Node3D.new()
		add_child(n)
		Greybox.new(n).night_environment()
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffc58a")
		lamp.light_energy = 5.0
		lamp.omni_range = 14.0
		lamp.position = Vector3(-3.0, 5.0, 4.0)
		add_child(lamp)
	else:
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.3, 0.33, 0.37)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.6, 0.65, 0.72)
		e.ambient_light_energy = 0.7
		e.tonemap_mode = Environment.TONE_MAPPER_AGX
		var env := WorldEnvironment.new()
		env.environment = e
		add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-42, 38, 0)
		sun.light_energy = 1.7
		sun.shadow_enabled = true
		sun.directional_shadow_max_distance = 25.0
		add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	ground.material_override = NightKit.paint(Color(0.16, 0.16, 0.165), 0.9)
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 38.0
	cam.near = 0.05
	add_child(cam)
	cam.make_current()
	var only := str(args.get("items", "")).split(",", false)
	for id: String in DockProps.IDS:
		if only.size() > 0 and not id in only:
			continue
		var row := Node3D.new()
		add_child(row)
		var list: Array[Node3D] = []
		if ResourceLoader.exists(OLD % [id, id]):
			list.append((load(OLD % [id, id]) as PackedScene).instantiate())
		for v in DockProps.VARIANTS:
			list.append(DockProps.build(id, v))
		var x := 0.0
		var tall := 0.0
		for i in list.size():
			var h := Node3D.new()
			row.add_child(h)
			h.add_child(list[i])
			list[i].rotation.y = deg_to_rad(float(args.get("yaw", 25.0)))
			var box := bounds(h)
			var raw := bounds(list[i])
			tall = maxf(tall, box.end.y)
			h.position.x = x - box.position.x
			x += box.size.x + maxf(0.12, box.size.x * 0.12)
			var tris := 0
			var draws := 0
			for m: MeshInstance3D in list[i].find_children("*", "MeshInstance3D", true, false):
				for s in m.mesh.get_surface_count():
					draws += 1
					tris += (m.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			print("PROP %s %d: from %.2f %.2f %.2f size %.2f %.2f %.2f, %d triangles, %d draws" % [id, i, raw.position.x, raw.position.y,
				raw.position.z, raw.size.x, raw.size.y, raw.size.z, tris, draws])
		row.position.x = -x * 0.5
		for d: String in str(args.get("at", "1.5,10")).split(","):
			var far := float(d)
			var need := maxf(far, x * 0.5 / (tan(deg_to_rad(19.0)) * 2.55)) if far < 5.0 else far
			cam.fov = 38.0
			if tall > 2.0:                     # a lamp post: stand back until it fits
				need = maxf(need, tall * 1.6)
			cam.position = Vector3(0, minf(1.5, tall * 0.9 + 0.5) if tall < 2.0 else 1.6, need + 0.4)
			cam.look_at(Vector3(0, tall * 0.45, 0))
			for i in 8:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, id, d.replace(".", "_")])
		row.free()
	get_tree().quit()


static func bounds(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := m.transform
		var p := m.get_parent()
		while p != n and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var b := t * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
