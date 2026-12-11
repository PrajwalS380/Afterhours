class_name DeviceCheck
extends Node3D
## Device check (Settings → Device check, D-1174). Measures this phone against the budgets the stories ask for, so
## the checks that need a real phone (HUB-001 AC2 lobby load, GFX-003 frame rate, DATE-006 AC4 date spots) can be
## done by the owner or a playtester without a PC. It loads the lobby once and times it, then stands for a few
## seconds in the Night Market, a date spot and the Harbour, recording every frame. The result is a short plain-text
## report ("Copy report") to paste back into chat. Nothing is sent anywhere by itself.

const BOOT := "res://game/scenes/boot/boot.tscn"
const BootScript := preload("res://game/scenes/boot/boot.gd")
const LOBBY_BUDGET_MS := 5000            ## HUB-001 AC2
const WARMUP_S := 2.0
const MEASURE_S := 10.0
const PLACES := ["night_market", "date_rooftop", "harbour_docks"]

var leave_to := BOOT                     ## tests set ""
var measure_s := MEASURE_S               ## tests shorten it
var warmup_s := WARMUP_S
var time_lobby := true                   ## tests set false (no lobby, no network)
var results := {}                        ## place → summary; "lobby_ms" → int
var done := false
var report := ""
var _status: Label
var _out: Label
var _copy: Button
var _cam: Camera3D


## Average and 1%-low frame rate from frame times in milliseconds.
static func summarise(frame_ms: Array) -> Dictionary:
	if frame_ms.is_empty():
		return {"avg_fps": 0.0, "low1_fps": 0.0, "frames": 0, "worst_ms": 0.0}
	var total := 0.0
	for f in frame_ms:
		total += float(f)
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var n := sorted.size()
	var slow := sorted.slice(n - maxi(1, n / 100))   # the slowest 1% of frames
	var slow_total := 0.0
	for f in slow:
		slow_total += float(f)
	return {"avg_fps": 1000.0 * n / total, "low1_fps": 1000.0 * slow.size() / slow_total, "frames": n,
		"worst_ms": float(sorted[n - 1])}


## Pass or not against the tier's frame-rate target (GFX-003 AC1): the average within 5% of the target and the
## slowest 1% of frames no lower than 70% of it (short hitches are allowed, steady drops are not).
static func passes(s: Dictionary, target_fps: int) -> bool:
	return float(s.get("avg_fps", 0.0)) >= target_fps * 0.95 and float(s.get("low1_fps", 0.0)) >= target_fps * 0.7


## The plain-text report.
static func make_report(r: Dictionary, device: Dictionary) -> String:
	var lines := ["AFTERHOURS device check", "%s · %s" % [device.get("model", "?"), device.get("gpu", "?")],
		"RAM %s GB · tier %s · target %d fps · build %s" % [device.get("ram_gb", "?"), device.get("tier", "?"),
		int(device.get("target", 0)), device.get("build", "?")]]
	if r.has("lobby_ms"):
		var ms := int(r.lobby_ms)
		lines.append("Lobby load: %.1f s (budget 5 s) %s" % [ms / 1000.0, "PASS" if ms <= LOBBY_BUDGET_MS else "FAIL"])
	for p in PLACES:
		if r.has(p):
			var s: Dictionary = r[p]
			lines.append("%s: avg %.0f fps, 1%% low %.0f fps, worst frame %.0f ms, %d draw calls %s" % [p, s.avg_fps,
				s.low1_fps, s.worst_ms, int(s.get("draw_calls", 0)), "PASS" if passes(s, int(device.get("target", 30))) else "FAIL"])
	if device.has("memory_mb"):
		lines.append("Memory: %d MB" % int(device.memory_mb))
	return "\n".join(lines)


static func device_info() -> Dictionary:
	var mem := OS.get_memory_info()
	return {"model": OS.get_model_name(), "gpu": RenderingServer.get_video_adapter_name(),
		"ram_gb": "%.1f" % (float(mem.get("physical", 0)) / 1073741824.0), "tier": Graphics.tier_name(Graphics.tier),
		"target": int(Graphics.profile().fps), "build": BootScript.build_summary(),
		"memory_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)}


func _ready() -> void:
	_build_ui()
	run.call_deferred()


func run() -> void:
	if time_lobby:
		_say(UiKit.t("Timing the lobby…"))
		results.lobby_ms = await _time_lobby()
	for p in PLACES:
		if not is_inside_tree():
			return
		_say(UiKit.t("Measuring: %s…") % _place_name(p))
		results[p] = await _measure(p)
	var info := device_info()
	report = make_report(results, info)
	done = true
	_say(UiKit.t("Done. Copy the report and paste it in the chat."))
	_out.text = report
	_copy.visible = true


func _place_name(p: String) -> String:
	match p:
		"night_market":
			return UiKit.t("Night Market")
		"date_rooftop":
			return UiKit.t("Rooftop date")
		"harbour_docks":
			return UiKit.t("Harbour")
	return p


## HUB-001 AC2: from asking for the lobby to its first drawn frame (after first launch: files are on the phone).
func _time_lobby() -> int:
	var t0 := Time.get_ticks_msec()
	var scene: PackedScene = load(BOOT)
	var lobby := scene.instantiate()
	add_child(lobby)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var ms := Time.get_ticks_msec() - t0
	lobby.queue_free()
	await get_tree().process_frame
	return ms


func _measure(place: String) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.far = 900.0
	var from := Vector3.ZERO
	var to := Vector3.FORWARD
	match place:
		"night_market":
			HubDistrict.build(root)
			if DisplayServer.get_name() != "headless":
				HubDistrict.add_crowd(root, func() -> Array: return [])
				HubDistrict.add_street(root)
				HubDistrict.add_train(root)
			from = Vector3(0, 1.7, 20)
			to = Vector3(0, 1.7, -20)
		"date_rooftop":
			DateSpots.build(root, "rooftop")
			from = DateSpots.spawn("rooftop", 0) + Vector3(0, 1.6, 0)
			to = from + Vector3(0, -0.1, -10)
		"harbour_docks":
			var map := HarbourMap.new()
			root.add_child(map)
			map.build(2026)
			map.palette.night_environment()
			var c := HarbourMap.sector_center("docks")
			from = c + Vector3(-10, 1.7, 12)
			to = c + Vector3(15, 1.7, -20)
	root.add_child(_cam)
	_cam.make_current()
	Graphics.apply(root)
	var frames: Array = []
	var t := 0.0
	var calls := 0
	while t < warmup_s + measure_s and is_inside_tree():
		var k := t / (warmup_s + measure_s)
		_cam.global_position = from.lerp(to, k * 0.5)   # a slow walk, turning a little
		_cam.look_at(to + Vector3(sin(t * 0.4) * 6.0, 0, 0))
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if t > warmup_s:
			frames.append(dt * 1000.0)
			calls = maxi(calls, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var s := summarise(frames)
	s.draw_calls = calls
	root.queue_free()
	await get_tree().process_frame
	return s


func _say(t: String) -> void:
	_status.text = t


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 24)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.08, 0.8)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var row := HBoxContainer.new()
	col.add_child(row)
	row.add_child(UiKit.button(UiKit.t("‹ Back"), 18, _leave))
	row.add_child(UiKit.label(UiKit.t("Device check"), 24))
	col.add_child(UiKit.label(UiKit.t("Unplug the charger and keep the screen on. It takes about a minute."), 16, UiKit.MUTED))
	_status = UiKit.label("", 18, UiKit.CYAN)
	col.add_child(_status)
	_out = Label.new()
	_out.add_theme_font_size_override("font_size", 15)
	col.add_child(_out)
	_copy = UiKit.button(UiKit.t("Copy report"), 20, func() -> void: DisplayServer.clipboard_set(report))
	_copy.name = "Copy"
	_copy.visible = false
	col.add_child(_copy)


func _leave() -> void:
	if leave_to != "":
		get_tree().change_scene_to_file(leave_to)
