extends Node
## The living map (S-22, chapter 65): the real world from straight above, taken from the game's own models. Soft light, no
## rain, nobody there. One picture for the lane (levels 1 to 5), one for lane and port quarter.
##   xvfb-run -a godot --path . --resolution 512x512 res://tests/tools/kv_map_render.tscn -- --level 1 --out FILE.png [--px 8] [--from X,Z,X,Z]
## Prints MAP {x0, z0, x1, z1, px}: where the picture lies in the world. +x is up the hill, z to the south. Clear = sea.

const TILE := 32.0                       ## m
const PICTURE := 512
const SEA := 1.0                          ## m: what lies lower is under water
const OVER := 60.0                       ## m above the ground

var _n := KvSurviveNight.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(2)
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 1))
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	for i in 20:
		await get_tree().process_frame
	_n.set_process(false)
	_n.set_physics_process(false)
	_n._others_go(false)
	for x: Variant in [_n.rain, _n.fog, _n.storm, _n.flood, _n.stopped, _n.folk, _n.walker, _n.layer, _n.crates, _n.arms, _n.clothes]:
		if x is Node:
			(x as Node).process_mode = Node.PROCESS_MODE_DISABLED
			if x is Node3D or x is CanvasLayer:
				x.visible = false
	for n: String in ["Far", "Flood", "ShipComes", "Stopped", "Lane/Passers", "Lane/Quarter/Ship"]:
		var gone := _n.get_node_or_null(n) as Node3D
		if gone:
			gone.visible = false
	for n: String in ["drips", "runs", "cones"]:
		for g: Node in _n.find_children(n, "", true, false):
			if g is Node3D:
				g.visible = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.86, 1.0)
	env.ambient_light_energy = 1.25
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	for w: WorldEnvironment in get_tree().root.find_children("*", "WorldEnvironment", true, false):
		w.environment = env
	for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D:
			l.visible = false
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_energy = 2.3
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if g.visibility_range_begin > 0.0:
			g.visible = false                # the plain one for afar
		g.visibility_range_end = 0.0
		var bb := g.global_transform * g.get_aabb()
		if a.has("tell") and bb.size.x * bb.size.z > 3000.0:
			print("WIDE ", g.get_path(), " ", bb, " ", g.visible)
	var b := box(_n.lane.plan)
	if a.has("from"):
		var q := str(a.from).split_floats(",")
		b = Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1])
	var px := float(a.get("px", 8))
	var v := SubViewport.new()
	v.size = Vector2i(PICTURE, PICTURE)
	v.transparent_bg = true              # where nothing stands is the sea: the phone draws it, and it moves
	v.msaa_3d = Viewport.MSAA_4X
	v.world_3d = get_viewport().world_3d
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = TILE
	c.near = 0.5
	c.far = OVER + 30.0
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	v.add_child(c)
	c.current = true
	get_viewport().disable_3d = true
	var each := int(TILE * px)
	var all := Image.create(int(b.size.x * px), int(b.size.y * px), false, Image.FORMAT_RGBA8)
	for i in ceili(b.size.x / TILE):
		for j in ceili(b.size.y / TILE):
			var mid := b.position + Vector2(i + 0.5, j + 0.5) * TILE
			c.look_at_from_position(Vector3(mid.x, _n.lane.plan.level(mid.x, 0.0) + OVER, mid.y), Vector3(mid.x, 0, mid.y), Vector3(0, 0, -1))
			c.far = c.position.y - SEA
			for f in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var t := v.get_texture().get_image()
			t.convert(Image.FORMAT_RGBA8)
			t.resize(each, each, Image.INTERPOLATE_LANCZOS)
			all.blit_rect(t, Rect2i(0, 0, each, each), Vector2i(i * each, j * each))
	all.save_png(str(a.get("out", "user://map.png")))
	print("MAP ", JSON.stringify({"x0": b.position.x, "z0": b.position.y, "x1": b.end.x, "z1": b.end.y, "px": px}))
	OS.kill(OS.get_process_id())


## All of the ground that belongs to tonight, with a rim of sea.
static func box(plan: KvLanePlan) -> Rect2:
	if not plan.quarter:
		return Rect2(-26, -24, 152, 48)
	var far: Array = KvQuarterPlan.data().far
	return Rect2(-60, -24, float(far[0]) + 66.0, float(far[1]) + 30.0)
