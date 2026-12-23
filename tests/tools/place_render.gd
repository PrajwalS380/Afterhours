extends Node
## Pictures of any place built in code (a map, a venue, a business, the crew HQ) from any spot, without playing to it.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/place_render.tscn -- --script res://game/modes/prison/prison_venue.gd --out /tmp/place \
##     --shots "yard,0,1.7,25,0,3,0;cells,-11,1.7,-0.8,11,1.5,-3" [--tier low|medium|high] [--kind garage]
## Or an entry of PLACES in draw_call_check.gd, from the check's own views or from --shots: --place heist:9 --out /tmp/place
## A shot is name,eye x,y,z,look-at x,y,z. --kind sets `kind` on places that have one (business_venue.gd).
## --set escape=true,night=true sets other values on the place before it is built.
## Prints DRAWS <name> <draw calls> per picture.
const Cmdline := preload("res://game/core/cmdline.gd")
const Check := preload("res://tests/tools/draw_call_check.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://place"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("graphics", "quality_tier", str(args.get("tier", "medium")))
	Graphics.refresh()
	Graphics.set_process(false)              # no step-down for slow phones while we look (D-1597)
	var place: Node
	var shots := str(args.get("shots", ""))
	if args.has("place"):
		var entry: Array = Check.PLACES.filter(func(p: Array) -> bool: return p[0] == str(args.place))[0]
		place = Check.make_place(self, entry)
		if shots == "":
			var n := 0
			for view: Array in entry[2]:
				n += 1
				if view.is_empty():
					shots += "%s_%d;" % [(entry[0] as String).replace(":", ""), n]
					continue
				var e: Vector3 = view[0]
				var a: Vector3 = view[1]
				shots += "%s_%d,%f,%f,%f,%f,%f,%f;" % [(entry[0] as String).replace(":", ""), n, e.x, e.y, e.z, a.x, a.y, a.z]
	else:
		place = (load(str(args.script)) as GDScript).new()
		add_child(place)
		for pair in str(args.get("set", "")).split(",", false):   # --set escape=true,night=true
			place.set(pair.get_slice("=", 0), str_to_var(pair.get_slice("=", 1)))
		if args.has("kind"):
			place.set("kind", str(args.kind))
		place.call("build")
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 900.0
	add_child(cam)
	cam.make_current()
	Graphics.apply(place)
	if args.has("place"):
		await Check.settle(place)
	for shot: String in shots.split(";", false):
		var p := shot.split(",")
		if p.size() > 6:
			Check.aim(place, cam, [Vector3(float(p[1]), float(p[2]), float(p[3])), Vector3(float(p[4]), float(p[5]), float(p[6]))])
		for r: Node in place.find_children("*", "Node", true, false):
			if r is RoadLights:                  # the place stands still, so hand the wet road this view's lamps ourselves
				(r as RoadLights)._t = 0.0
				(r as RoadLights)._process(0.0)
		for f in 12:
			await get_tree().process_frame
		print("DRAWS %s %d" % [p[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png(out.path_join(p[0] + ".png"))
	OS.kill(OS.get_process_id())             # leave at once: closing a whole map takes longer than drawing it
