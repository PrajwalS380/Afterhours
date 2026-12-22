extends Node
## Pictures of any place built in code (a map, a venue, a business, the crew HQ) from any spot, without playing to it.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/place_render.tscn -- --script res://game/modes/prison/prison_venue.gd --out /tmp/place \
##     --shots "yard,0,1.7,25,0,3,0;cells,-11,1.7,-0.8,11,1.5,-3" [--tier low|medium|high] [--kind garage]
## A shot is name,eye x,y,z,look-at x,y,z. --kind sets `kind` on places that have one (business_venue.gd).
## Prints DRAWS <name> <draw calls> per picture.
const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://place"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("graphics", "quality_tier", str(args.get("tier", "medium")))
	Graphics.refresh()
	Graphics.set_process(false)              # no step-down for slow phones while we look (D-1597)
	var place: Node3D = (load(str(args.script)) as GDScript).new()
	add_child(place)
	if args.has("kind"):
		place.set("kind", str(args.kind))
	place.call("build")
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.make_current()
	Graphics.apply(place)
	for shot: String in str(args.shots).split(";", false):
		var p := shot.split(",")
		cam.look_at_from_position(Vector3(float(p[1]), float(p[2]), float(p[3])), Vector3(float(p[4]), float(p[5]), float(p[6])))
		for f in 12:
			await get_tree().process_frame
		print("DRAWS %s %d" % [p[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png(out.path_join(p[0] + ".png"))
	OS.kill(OS.get_process_id())             # leave at once: closing a whole map takes longer than drawing it
