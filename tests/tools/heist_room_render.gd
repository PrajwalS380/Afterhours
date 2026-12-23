extends Node
## A picture of every kind of heist room (C-15), each from a corner at eye height, without playing to it.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 640x360 \
##     res://tests/tools/heist_room_render.tscn -- --out /tmp/rooms [--only vault,lobby] [--tier low|medium|high]
## Prints ROOMSET (time to build, triangles) per target and ROOM <name> <layout> <draw calls> per picture. The same layout and corner every time, for before and after.
const Cmdline := preload("res://game/core/cmdline.gd")
const Check := preload("res://tests/tools/draw_call_check.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://rooms"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("graphics", "quality_tier", str(args.get("tier", "medium")))
	Graphics.refresh()
	Graphics.set_process(false)
	var only := str(args.get("only", "")).split(",", false)
	var seen := {}
	var cam := Camera3D.new()
	cam.fov = 80.0
	cam.far = 400.0
	add_child(cam)
	cam.make_current()
	var layouts := HeistLayout.practice_layouts()
	for n in layouts.size():
		var h: HeistLayout = layouts[n]
		var want := []
		for r in h.rooms.size():
			if not seen.has(h.rooms[r]) and (only.is_empty() or only.has(h.rooms[r])):
				seen[h.rooms[r]] = true
				want.append(r)
		if want.is_empty():
			continue
		var t := Time.get_ticks_msec()
		var b: HeistBuilding = Check.make_place(self, ["heist:%d" % n, "res://game/modes/heist/heist_building.gd", []])
		var tris := 0
		for m: MeshInstance3D in b.find_children("Room*", "MeshInstance3D", true, false):
			tris += m.mesh.get_faces().size() / 3
		print("ROOMSET %d built in %d ms, %d triangles in %d rooms" % [n, Time.get_ticks_msec() - t, tris, h.rooms.size()])
		Graphics.apply(b)
		await Check.settle(b)
		for r: int in want:
			var c := b.room_center(r)
			var half := Vector2(b.cells[r].size) * HeistBuilding.CELL * 0.5 - Vector2.ONE * 0.75
			cam.look_at_from_position(c + Vector3(-half.x, 1.95, half.y), c + Vector3(half.x * 0.45, 1.1, -half.y * 0.55))
			for f in 10:
				await get_tree().process_frame
			print("ROOM %s %d %d" % [h.rooms[r], n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			get_viewport().get_texture().get_image().save_png(out.path_join(h.rooms[r] + ".png"))
		remove_child(b)
		b.free()
	print("ROOMS %d of %d kinds" % [seen.size(), HeistRooms.STYLES.size()])
	OS.kill(OS.get_process_id())
