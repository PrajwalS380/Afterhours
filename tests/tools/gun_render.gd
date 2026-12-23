extends Node
## Renders each gun side-on and from a three-quarter angle, one PNG per gun and view (realism pass, D-1309).
## Usage (needs a display; in containers use xvfb-run + Mesa's software Vulkan):
##   xvfb-run -a godot --path . --resolution 1280x720 res://tests/tools/gun_render.tscn -- --out /tmp/guns \
##     [--guns kestrel_ar,mamba] [--views side,q34,top] [--close "port,0.07,0.016,1,0.2;..."]
## --close: extra close-ups, name, metres forward and up on the gun, side (1 right, -1 left, 2 from above-behind,
## 0 from the eye), distance.

const Cmdline := preload("res://game/core/cmdline.gd")
const GUNS := ["kestrel_ar", "mamba", "vesper9", "breaker", "longshot", "volt_t2"]
## view: [camera direction from the gun (normalised later), up]
const VIEWS := {"side": Vector3(1, 0.05, 0), "q34": Vector3(0.8, 0.45, -0.6), "rear": Vector3(0.55, 0.35, 0.9),
	"left": Vector3(-1, 0.1, 0.05), "top": Vector3(0.15, 1, 0.05)}


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://guns"))
	DirAccess.make_dir_recursive_absolute(out)
	Greybox.force_realism = true
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.19)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.52, 0.56)
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	env.environment = e
	add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 35, 0)
	key.light_energy = 1.6
	key.shadow_enabled = true
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 200, 0)
	rim.light_energy = 0.7
	add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.make_current()
	var guns: PackedStringArray = PackedStringArray(GUNS) if str(args.get("guns", "")) == "" else str(args.get("guns")).split(",")
	var views: PackedStringArray = PackedStringArray(VIEWS.keys()) if str(args.get("views", "")) == "" else str(args.get("views")).split(",")
	for id: String in guns:
		var g := GunLook.build(id)
		add_child(g)
		var box := AABB()
		var first := true
		for m in g.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var b := mi.get_aabb()
			b.position += mi.position
			box = b if first else box.merge(b)
			first = false
		var c := box.get_center()
		var r := box.size.length() * 0.5
		for v: String in views:
			var d: Vector3 = (VIEWS[v] as Vector3).normalized()
			cam.position = c + d * (r / tan(deg_to_rad(cam.fov * 0.5)) * 1.05)
			cam.look_at(c, Vector3.UP if absf(d.y) < 0.9 else Vector3.FORWARD)
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, id, v])
		for c_s: String in str(args.get("close", "")).split(";", false):
			var q := c_s.split(",")
			var at := GunLook.P(float(q[1]), float(q[2]))
			var side := float(q[3])
			var dir := Vector3(side, 0.18, 0.12)
			if side == 2.0:
				dir = Vector3(0.35, 0.75, 0.7)
			elif side == 0.0:
				dir = Vector3(0, 0.02, 1)
			cam.near = 0.005
			cam.position = at + dir.normalized() * float(q[4])
			cam.look_at(at)
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, id, q[0]])
		g.queue_free()
		await get_tree().process_frame
	print("GUN RENDER done -> ", out)
	get_tree().quit()
