extends Node
## Hero renders of the Harbour District, one per sector, for the owner's review (LC-002 AC3, D-1055).
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/sector_renders.tscn -- --out /tmp/sectors [--only docks] [--tier low|medium|high]
## Each shot is at eye height on the street, looking into the sector, in the match's rain and night.

const Cmdline := preload("res://game/core/cmdline.gd")
## Where to stand in each sector (offset from its centre) and where to look (offset from its centre).
const VIEWS := {
	"warehouses": [Vector3(-10, 1.7, 0), Vector3(-45, 4, -40)],
	"metro": [Vector3(15, 1.7, 5), Vector3(0, 5, -45)],
	"rooftops": [Vector3(25, 1.7, 30), Vector3(0, 7, -10)],
	"apartments": [Vector3(-20, 1.7, 0), Vector3(-50, 4, -45)],
	"market": [Vector3(15, 1.7, 45), Vector3(0, 2, 0)],
	"nightclub": [Vector3(30, 1.7, 30), Vector3(0, 4, -15)],
	"containers": [Vector3(0, 1.7, 0), Vector3(-30, 3, -30)],
	"fish_market": [Vector3(20, 1.7, 40), Vector3(0, 3, -10)],
	"docks": [Vector3(-10, 1.7, 0), Vector3(-45, 4, -40)],
}


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://sectors"))
	DirAccess.make_dir_recursive_absolute(out)
	var tier := str(args.get("tier", "medium"))
	Settings.set_value("graphics", "quality_tier", tier)
	Graphics.refresh()
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	map.palette.night_environment()
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 900.0
	add_child(cam)
	cam.make_current()
	var env: Environment = null
	for n in map.find_children("*", "WorldEnvironment", true, false):
		env = (n as WorldEnvironment).environment
	var weather := Weather.new()
	weather.camera = cam
	weather.environment = env
	add_child(weather)
	Graphics.apply(self)
	var only := str(args.get("only", ""))
	if only == "ladder":   # CBT-001: a container stack with its ladder, close up
		var c := HarbourMap.sector_center("containers")
		var lad: Ladder = map.ladders[0]
		cam.global_position = lad.global_position + lad.global_transform.basis.z * 7.0 + lad.global_transform.basis.x * 3.0 + Vector3(0, 1.7, 0)
		cam.look_at(lad.global_position + Vector3(0, 2.6, 0))
		for i in 40:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_ladder.png" % tier))
		print("saved ladder")
		get_tree().quit()
		return
	if only == "road":   # tuning shot: on the west road looking north along the lamps
		cam.global_position = Vector3(-97, 1.7, 30)
		cam.look_at(Vector3(-100, 1.0, -60))
		for i in 40:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_road.png" % tier))
		print("saved road")
		get_tree().quit()
		return
	for id in VIEWS:
		if only != "" and id != only:
			continue
		var c := HarbourMap.sector_center(id)
		cam.global_position = c + VIEWS[id][0]
		cam.look_at(c + VIEWS[id][1])
		for i in 40:
			await get_tree().process_frame
		var path := out.path_join("%s_%s.png" % [tier, id])
		get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path)
	get_tree().quit()
