extends Node
## World streaming check (SYS-W3 AC1/AC2): builds the realistic Harbour, then sprints a camera along a path
## through at least 4 cells (and a car-speed stretch) and measures the streamer's work in every frame.
## Fails if any frame's streaming work goes over HITCH_MS, if fewer than 4 cells were crossed, or if the props in
## memory at the end aren't fewer than the map has. Runs headless (no screen needed):
##   godot --headless --fixed-fps 30 --path . res://tests/tools/streaming_check.tscn
## Prints STREAMING <cells crossed> cells, worst <ms>, builds <n>, shown <n>/<total> props and PASS/FAIL.

const HITCH_MS := 50.0
const SPRINT := 7.0                      ## m/s, on foot
const CAR := 22.0                        ## m/s
## Waypoints and the speed to the next one: west to east across the north half, then a drive south.
const PATH := [[Vector3(-170, 1.7, -70), SPRINT], [Vector3(170, 1.7, -70), CAR], [Vector3(170, 1.7, 170), 0.0]]


func _ready() -> void:
	Greybox.force_realism = true
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	Greybox.force_realism = false
	var loader := map.streamer
	if loader == null:
		print("STREAMING FAIL: no streamed props (are the Poly Haven models imported?)")
		get_tree().quit(1)
		return
	loader.set_process(false)
	var total := 0
	for k in loader.cells:
		total += (loader.cells[k] as CellLoader.Cell).props.size()
	var cam := Node3D.new()
	add_child(cam)
	loader.focus = cam
	cam.position = PATH[0][0]
	var dt := 1.0 / 30.0
	var worst := 0.0
	var crossed := {}
	for i in PATH.size() - 1:
		var from: Vector3 = PATH[i][0]
		var to: Vector3 = PATH[i + 1][0]
		var speed: float = PATH[i][1]
		var steps := int(from.distance_to(to) / (speed * dt))
		for s in steps + 1:
			cam.position = from.lerp(to, float(s) / steps)
			crossed[CellGrid.cell_key(CellGrid.cell_of(cam.position))] = true
			loader.step(dt)
			if s > 0 or i > 0:            # the first frame is the match start (behind the loading screen)
				worst = maxf(worst, loader.last_frame_ms)
			await get_tree().process_frame
	for s in 400:                        # stand still past the grace period: the cells behind are let go
		loader.step(dt)
		await get_tree().process_frame
	var shown := loader.shown_props()
	var ok := worst <= HITCH_MS and crossed.size() >= 4 and shown < total
	print("STREAMING %d cells, worst %.1f ms, builds %d, shown %d/%d props, memory fallback %d" % [
			crossed.size(), worst, loader.builds, shown, total, loader.shrunk])
	print("STREAMING CHECK " + ("PASS" if ok else "FAIL"))
	get_tree().quit(0 if ok else 1)
