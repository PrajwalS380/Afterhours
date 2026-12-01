extends Node3D
## G1 look test (GFX-007). The owner runs this on real phones to judge the night look and speed
## before we decide on the engine (gate G1).
## For each quality tier (Low, Medium, High) it:
##   1. flies the camera down the Harbour District streets in the rain and measures frame times;
##   2. stops at 3 viewpoints for 3 s each (time for a phone screenshot) and saves a PNG in the app's folder.
## At the end it shows a results table with a "Copy results" button (paste it into chat).
## The player's own quality setting is not changed.
## Headless check: godot --headless --path . res://game/scenes/look_test/look_test.tscn -- --quick

const Cmdline := preload("res://game/core/cmdline.gd")
const BuildInfo := preload("res://game/core/build_info.gd")
const PlayerScene := preload("res://game/actors/player.tscn")

## Camera route along the roads (eye height), metres. North = -Z. Passes the apartments, container yard,
## fish market and turns north to the nightclub.
const ROUTE := [Vector3(-280, 1.7, 100), Vector3(95, 1.7, 100), Vector3(100, 1.7, 92), Vector3(100, 1.7, 0)]
const SPEED := 12.0                   ## m/s along the route
## Viewpoints: [position, look-at point, name].
const VIEWS := [
	[Vector3(-215, 1.65, -12), Vector3(-200, 5.0, -42), "Apartment block street"],
	[Vector3(8, 1.65, 44), Vector3(0, 1.4, 25), "Market square, people for scale"],
	[Vector3(186, 1.65, 32), Vector3(200, 5.0, -5), "Nightclub front, neon"],
	[Vector3(-140, 1.65, 108), Vector3(-200, 1.5, 160), "Container yard from the road"],
]
const WARMUP := 2.0                   ## s ignored after each tier switch (shaders compile, caches fill)
const HOLD := 3.0                     ## s per viewpoint

var quick := false                    ## CI: short run, no PNGs
var results: Array[Dictionary] = []   ## one per tier: {tier, avg_fps, low_fps, median_ms, p99_ms, draws}

var _cam: Camera3D
var _label: Label
var _results_box: PanelContainer
var _map: HarbourMap
var _out_dir := "user://look_test"
var _shots := true                    ## save a PNG at each viewpoint (off in --quick unless --shots)


func _ready() -> void:
	EventBus.back_requested.connect(func() -> void:   # Android back: leave the test
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn"))
	var args := Cmdline.current()
	quick = args.has("quick")
	_shots = not quick or args.has("shots")
	if args.has("out"):
		_out_dir = str(args["out"])
	_map = HarbourMap.new()
	add_child(_map)
	_map.build(2026)
	_map.palette.night_environment()
	_figures()
	_cam = Camera3D.new()
	_cam.fov = 75.0
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # moved every frame, not per physics tick
	_cam.far = 400.0
	add_child(_cam)
	_cam.current = true
	_cam.global_position = ROUTE[0]
	var follow := Node3D.new()   # rain follows this point
	_cam.add_child(follow)
	SceneFx.install(self, follow, null, [])
	_build_ui()
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_run.call_deferred()


func _exit_tree() -> void:
	Graphics.force_tier(-1)


func _run() -> void:
	var saved_cap := Engine.max_fps
	for t in [Graphics.Tier.LOW, Graphics.Tier.MEDIUM, Graphics.Tier.HIGH]:
		Graphics.force_tier(t)
		Engine.max_fps = 0   # measure how fast it can go (the display's refresh rate still caps it)
		results.append(await _measure_tier(t))
	Engine.max_fps = saved_cap
	Graphics.force_tier(-1)
	_show_results()


func _measure_tier(t: int) -> Dictionary:
	var name := Graphics.tier_name(t)
	var frames := PackedFloat32Array()
	var draws := 0
	var elapsed := 0.0
	var route_len := _route_length() * (0.15 if quick else 1.0)
	var dist := 0.0
	var tree := get_tree()
	while dist < route_len:
		await tree.process_frame
		var dt := minf(get_process_delta_time(), 0.1)
		elapsed += dt
		dist += SPEED * dt
		_place_on_route(dist)
		if elapsed > WARMUP * (0.25 if quick else 1.0):
			frames.append(get_process_delta_time() * 1000.0)
			draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		_label.text = UiKit.t("LOOK TEST · %s · driving %d / %d m · %d FPS") % [name, int(dist), int(route_len), Engine.get_frames_per_second()]
	for i in VIEWS.size():
		var v: Array = VIEWS[i]
		_cam.global_position = v[0]
		_cam.look_at(v[1])
		_label.text = UiKit.t("LOOK TEST · %s · viewpoint %d/%d: %s — take a screenshot now") % [name, i + 1, VIEWS.size(), v[2]]
		var hold := 0.0
		while hold < HOLD * (0.1 if quick else 1.0):
			await tree.process_frame
			hold += get_process_delta_time()
			frames.append(get_process_delta_time() * 1000.0)
		if _shots:
			_label.visible = false
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out_dir.path_join("%s_%d.png" % [name.to_lower(), i + 1]))
			_label.visible = true
	return summarize(t, frames, draws)


## Frame-time statistics. "1 % low" = the FPS of the slowest 1 % of frames (what stutter feels like).
static func summarize(t: int, frames_ms: PackedFloat32Array, draws: int) -> Dictionary:
	var sorted := frames_ms.duplicate()
	sorted.sort()
	var n := sorted.size()
	if n == 0:
		return {"tier": t, "avg_fps": 0.0, "low_fps": 0.0, "median_ms": 0.0, "p99_ms": 0.0, "draws": draws, "frames": 0}
	var total := 0.0
	for f in sorted:
		total += f
	var p99: float = sorted[mini(n - 1, int(n * 0.99))]
	return {"tier": t, "avg_fps": 1000.0 * n / maxf(total, 0.001), "low_fps": 1000.0 / maxf(p99, 0.001),
		"median_ms": sorted[n / 2], "p99_ms": p99, "draws": draws, "frames": n}


## Plain-text report for the owner to paste into chat.
func report() -> String:
	var lines := PackedStringArray()
	lines.append("AFTERHOURS look test · build %s · %s" % [BuildInfo.BUILD_NUMBER, Time.get_date_string_from_system()])
	lines.append("Phone: %s · %s · %s" % [OS.get_model_name(), Graphics.detected_reason, RenderingServer.get_current_rendering_method()])
	lines.append("Auto tier would pick: %s" % Graphics.tier_name(Graphics.detected))
	for r in results:
		lines.append("%-6s  avg %5.1f FPS · 1%% low %5.1f · median %4.1f ms · worst 1%% %5.1f ms · %d draw calls" % [
			Graphics.tier_name(r.tier), r.avg_fps, r.low_fps, r.median_ms, r.p99_ms, r.draws])
	return "\n".join(lines)


func _route_length() -> float:
	var total := 0.0
	for i in range(1, ROUTE.size()):
		total += (ROUTE[i] as Vector3).distance_to(ROUTE[i - 1])
	return total


func _place_on_route(dist: float) -> void:
	var left := dist
	for i in range(1, ROUTE.size()):
		var a: Vector3 = ROUTE[i - 1]
		var b: Vector3 = ROUTE[i]
		var seg := a.distance_to(b)
		if left <= seg or i == ROUTE.size() - 1:
			var p := a.lerp(b, clampf(left / seg, 0.0, 1.0))
			_cam.global_position = p + Vector3(0, sin(dist * 0.9) * 0.03, 0)   # slight walking bob
			var ahead: Vector3 = b if left < seg - 4.0 or i == ROUTE.size() - 1 else ROUTE[mini(i + 1, ROUTE.size() - 1)]
			if ahead.distance_to(p) > 0.5:
				_cam.look_at(Vector3(ahead.x, p.y - 0.1, ahead.z))
			return
		left -= seg


## A few standing people for scale (placeholder bodies until character art).
func _figures() -> void:
	var spots := [Vector3(-200, 0, -8), Vector3(-204, 0, -5), Vector3(4, 0, 30), Vector3(-5, 0, 33),
		Vector3(185, 0, 15), Vector3(190, 0, 18)]
	for i in spots.size():
		var b: PlayerBody = PlayerScene.instantiate()
		b.puppet = true
		add_child(b)
		b.global_position = spots[i]
		b.rotation.y = float(i) * 1.3
		b.set_visor_color(Color("ff3d7f") if i % 2 == 0 else Color("3dd6ff"))


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(24, 16)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)
	var perf := PerfOverlay.new()
	layer.add_child(perf)
	_results_box = PanelContainer.new()
	_results_box.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.09, 0.94)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(24)
	_results_box.add_theme_stylebox_override("panel", style)
	layer.add_child(_results_box)


func _show_results() -> void:
	var text := report()
	print(text)
	print("LOOK TEST DONE")
	_label.text = UiKit.t("LOOK TEST · done")
	if quick:
		get_tree().quit(0 if results.size() == 3 else 1)
		return
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_results_box.add_child(box)
	var title := Label.new()
	title.text = UiKit.t("Look test results")
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	var body := Label.new()
	body.text = text + "\n\nScreenshots saved in the app's folder: %s" % ProjectSettings.globalize_path(_out_dir)
	body.add_theme_font_size_override("font_size", 17)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(1000, 0)
	box.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var copy := Button.new()
	copy.text = UiKit.t("Copy results")
	copy.custom_minimum_size = Vector2(260, 72)
	copy.add_theme_font_size_override("font_size", 24)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(text)
		copy.text = UiKit.t("Copied ✓"))
	row.add_child(copy)
	var art := Button.new()
	art.text = UiKit.t("Art corner →")
	art.custom_minimum_size = Vector2(260, 72)
	art.add_theme_font_size_override("font_size", 24)
	art.pressed.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/scenes/art_corner/art_corner.tscn"))
	row.add_child(art)
	var back := Button.new()
	back.text = UiKit.t("Back to menu")
	back.custom_minimum_size = Vector2(260, 72)
	back.add_theme_font_size_override("font_size", 24)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn"))
	row.add_child(back)
	_results_box.visible = true
	_results_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
