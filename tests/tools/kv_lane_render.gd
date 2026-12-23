extends Node3D
## Pictures of the grey lane (K-04).
##   xvfb-run -a godot --path . --resolution 1280x720 res://tests/tools/kv_lane_render.tscn -- --out <dir> [--marks 1] [--only name]

const SHOTS := {
	"above": [Vector3(62, 62, 66), Vector3(60, 0, 2), 62.0],
	"foot": [Vector3(1.5, 4.1, 0.2), Vector3(40, 6.0, 0), 65.0],
	"middle": [Vector3(36, 5.0, -0.9), Vector3(60, 6.5, 0.4), 65.0],
	"court": [Vector3(51, 5.3, 0.6), Vector3(41, 5.0, -10), 70.0],
	"steps": [Vector3(88, 6.2, 0.4), Vector3(120, 9.0, 0), 60.0],
	"room": [Vector3(21.8, 14.0, -2.1), Vector3(18.3, 13.2, -5.4), 80.0],
	"ledge": [Vector3(17.6, 15.6, -10.8), Vector3(23.5, 12.2, -5.2), 65.0],
	"roofs": [Vector3(26, 21, -14), Vector3(62, 11, 3), 60.0],
	"burnt": [Vector3(61.5, 13.6, 4.2), Vector3(77, 9, 8.5), 75.0],
	"godown": [Vector3(80.5, 17.3, 13.5), Vector3(20, 7, 0), 65.0],
}


func _ready() -> void:
	KvSurfaces.unpack = true
	var args := OS.get_cmdline_user_args()
	var arg := func(n: String, d: String) -> String:
		var i := args.find(n)
		return args[i + 1] if i >= 0 and i + 1 < args.size() else d
	var dir: String = arg.call("--out", "user://lane")
	DirAccess.make_dir_recursive_absolute(dir)
	Graphics.set_process(false)
	var lane := KvLane.new()
	lane.solid = false
	lane.lamps = false
	add_child(lane)
	lane.people()
	if arg.call("--marks", "") != "":
		add_child(KvMarksShow.make(lane.marks, [], false))
	KvLane.daylight(self)
	var cam := Camera3D.new()
	add_child(cam)
	for s: String in SHOTS:
		if arg.call("--only", s) != s:
			continue
		cam.fov = SHOTS[s][2]
		cam.look_at_from_position(SHOTS[s][0], SHOTS[s][1])
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("lane_%s.png" % s))
	print("LANE %d blocks, %d marks, %d draws" % [lane.plan.blocks.size(), lane.marks.all.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
