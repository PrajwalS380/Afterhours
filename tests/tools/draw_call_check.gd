extends Node
## Draw-call budget per quality tier (GFX-005 AC3). Builds the Harbour on each tier, stands at every sector's
## street view and counts what the phone would draw; fails if any view goes over `Graphics.PROFILES[tier].draw_calls`.
## Needs a real renderer (not --headless):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 320x180 \
##     res://tests/tools/draw_call_check.tscn [-- --tier low|medium|high] [--no-occlusion]
## Prints DRAW CALLS <tier> <sector> <count> per view and DRAW CALL CHECK PASS/FAIL.

const Cmdline := preload("res://game/core/cmdline.gd")
const SectorRenders := preload("res://tests/tools/sector_renders.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var tiers: Array = [str(args.tier)] if args.has("tier") else ["low", "medium", "high"]
	get_viewport().use_occlusion_culling = not args.has("no-occlusion")
	var failed := 0
	for tier: String in tiers:
		Settings.set_value("graphics", "quality_tier", tier)
		Graphics.refresh()
		var budget := int(Graphics.profile().draw_calls)
		var level := Node3D.new()
		add_child(level)
		var map := HarbourMap.new()
		level.add_child(map)
		map.build(2026)
		map.palette.night_environment()
		var cam := Camera3D.new()
		cam.fov = 70.0
		cam.far = 900.0
		level.add_child(cam)
		cam.make_current()
		Graphics.apply(level)
		var worst := 0
		for id in SectorRenders.VIEWS:
			var c := HarbourMap.sector_center(id)
			cam.global_position = c + SectorRenders.VIEWS[id][0]
			cam.look_at(c + SectorRenders.VIEWS[id][1])
			for i in 6:
				await get_tree().process_frame
			var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			worst = maxi(worst, calls)
			print("DRAW CALLS %s %s %d" % [tier, id, calls])
			if calls > budget:
				printerr("over budget: %s %s %d > %d" % [tier, id, calls, budget])
				failed += 1
		print("DRAW CALLS %s worst %d (budget %d)" % [tier, worst, budget])
		remove_child(level)
		level.free()
		await get_tree().process_frame
	print("DRAW CALL CHECK " + ("PASS" if failed == 0 else "FAIL"))
	get_tree().quit(0 if failed == 0 else 1)
