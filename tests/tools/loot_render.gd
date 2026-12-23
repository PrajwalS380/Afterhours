extends Node
## Everything you can pick up or throw, lying on the ground and filling the picture (C-11): one PNG per item.
##   xvfb-run -a godot --path . --resolution 960x720 res://tests/tools/loot_render.tscn -- --out /tmp/loot \
##     [--items frag,smoke] [--view q34|top|side] [--back 1.0] [--night 1]   (--back 2 = twice as far away)
## Guns have their own tool: gun_render. Prints each item's triangles and draws.

const Cmdline := preload("res://game/core/cmdline.gd")
const VIEWS := {"q34": Vector3(0.45, 0.75, 0.75), "top": Vector3(0.02, 1, 0.1), "side": Vector3(0.1, 0.22, 1), "back": Vector3(-0.6, 0.6, -0.7)}


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://loot"))
	DirAccess.make_dir_recursive_absolute(out)
	Greybox.force_realism = true
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.19)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.52, 0.56)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	var env := WorldEnvironment.new()
	env.environment = e
	add_child(env)
	for l: Array in [[Vector3(-45, 35, 0), 1.6], [Vector3(-20, 200, 0), 0.7]]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_energy = l[1]
		d.shadow_enabled = l[1] > 1.0
		d.directional_shadow_max_distance = 3.0
		add_child(d)
	if args.has("night"):        # as in a match: the night's sky and moon, and one street lamp
		for d: Node in find_children("*", "DirectionalLight3D", false, false):
			d.free()
		env.free()
		var night := Node3D.new()
		add_child(night)
		Greybox.new(night).night_environment()
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffc58a")
		lamp.light_energy = 4.0
		lamp.omni_range = 9.0
		lamp.position = Vector3(2.0, 4.0, 2.0)
		add_child(lamp)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6, 6)
	ground.mesh = plane
	ground.material_override = NightKit.paint(Color(0.2, 0.2, 0.21), 0.9)
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.01
	add_child(cam)
	cam.make_current()
	var only := str(args.get("items", "")).split(",", false)
	var view := str(args.get("view", "q34"))
	for id: String in ItemTable.ITEMS:
		var kind := str(ItemTable.item(id).get("kind", ""))
		if kind == "weapon" or (only.size() > 0 and not id in only):
			continue
		for ck: String in (["document", "phone", "key", "footage", "witness"] if kind == "clue" else [""]):
			var m := LootLook.build(id, kind, ck)
			add_child(m)
			var box := AABB()
			var tris := 0
			var draws := 0
			for c: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				box = c.get_aabb() if box.size == Vector3.ZERO else box.merge(c.get_aabb())
				for i in c.mesh.get_surface_count():
					tris += (c.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
					draws += 1
			var at := box.get_center()
			cam.position = at + (VIEWS[view] as Vector3).normalized() * (box.size.length() * 0.5 / tan(deg_to_rad(15.0)) * 0.95) * float(args.get("back", 1.0))
			cam.look_at(at, Vector3.UP if view != "top" else Vector3.FORWARD)
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s%s_%s.png" % [out, id, ck, view])
			print("LOOT %s%s: %d triangles, %d draws, %.0f cm" % [id, ck, tris, draws, box.size.length() * 100.0])
			m.free()
	get_tree().quit()
