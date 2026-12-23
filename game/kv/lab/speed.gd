extends Node
## K-01: the speed test. Starts by itself, takes 10 minutes and ends with one picture to send back.
## Buttons: Weak, Middle and Strong show that load for as long as you like; Full test starts the 10 minutes again.
##   godot --path . res://game/kv/lab/speed.tscn -- --quick 20 --out <dir>     20 times shorter, writes kv_speed.png, .csv and .json
##   … -- --show strong --out <dir>     one picture of a load while it runs, view.png

const Report := preload("res://game/kv/lab/kv_speed_report.gd")

var out_dir := "user://kv_speed"
var quick := 1.0
var result := {}
var _town: KvSpeedTown
var _squares: KvSpeedSquares
var _phone := KvSpeedPhone.new()
var _t := 0.0
var _stage := -1
var _free := ""                        ## a class button was pressed: no test, only this load
var _frame: PackedFloat32Array = []
var _gpu: PackedFloat32Array = []
var _cpu: PackedFloat32Array = []
var _all: PackedFloat32Array = []      ## frame times of the heat stage since the last entry of the heat log
var _draws := 0
var _tris := 0.0
var _sum := Vector3.ZERO              ## draws, thousands of triangles, frames: the stage gives the average
var _last_us := 0
var _heat_t := 99.0
var _big: Label
var _small: Label
var _bar: ProgressBar
var _buttons: HBoxContainer
var _report: Control
var _ready_to_run := false
var _vp: RID


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--quick"):
		quick = float(args[args.find("--quick") + 1])
	if args.has("--out"):
		out_dir = args[args.find("--out") + 1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Graphics.set_process(false)          # today's game lowers its quality by itself; here nothing may change while we measure
	Graphics.thermal.set_process(false)
	DisplayServer.screen_set_keep_on(true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_vp = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_vp, true)
	_screen()
	EventBus.back_requested.connect(func() -> void: get_tree().quit())
	await get_tree().process_frame
	await get_tree().process_frame       # the words are on the screen before the slow part starts
	_town = KvSpeedTown.new()
	add_child(_town)
	_squares = KvSpeedSquares.new()
	add_child(_squares)
	result.square_mb = _squares.prepare(_town) / 2.0
	restart()
	if args.has("--show"):
		show_class(args[args.find("--show") + 1])
		while not _town.settled():
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out_dir.path_join("view.png"))
		get_tree().quit()


func _exit_tree() -> void:
	KvSpeedSquares.delete_files()
	RenderingServer.viewport_set_measure_render_time(_vp, false)


func restart() -> void:
	_free = ""
	_t = 0.0
	_stage = -1
	if _report:
		_report.queue_free()
		_report = null
	_squares.clear()
	_squares.loads.clear()
	var mb: float = result.get("square_mb", 0.0)
	var m := KvSpeedPhone.memory()
	result = {"square_mb": mb, "stages": [], "heat": [], "probe": {}, "loads": [], "ram_gb": m.ram_gb, "class": KvSpeedPlan.class_for(m.ram_gb),
		"phone": OS.get_model_name(), "system": "%s %s" % [OS.get_name(), OS.get_version()], "chip": RenderingServer.get_video_adapter_name(),
		"screen": "%d × %d, %d Hz" % [get_window().size.x, get_window().size.y, maxi(roundi(maxf(DisplayServer.screen_get_refresh_rate(), 0.0)), 0)],
		"renderer": str(RenderingServer.get_current_rendering_method()), "quick": quick, "done": false}
	_ready_to_run = true


func show_class(name_: String) -> void:
	if not _ready_to_run:
		return
	restart()
	_free = name_
	_load(name_, "all", 0)


func _process(_dt: float) -> void:
	var us := Time.get_ticks_usec()       # the engine's own step never says more than 267 ms
	var dt := (us - _last_us) / 1000000.0 if _last_us else 0.0
	_last_us = us
	if not _ready_to_run or _report:
		return
	_town.walk(minf(dt, 0.1))
	_note(dt)
	if _free != "":
		_tune(_free, false)
		_say("%s phone load" % _free.capitalize(), KvSpeedPlan.CLASSES[_free].may_ms)
		if _frame.size() > 240:
			_forget()
		return
	_t += dt * quick
	var now := KvSpeedPlan.at(_t)
	if now.i != _stage:
		_close(_stage)
		_stage = now.i
		if _stage < 0:
			_finish()
			return
		_open(KvSpeedPlan.STAGES[_stage])
	var s: Array = KvSpeedPlan.STAGES[_stage]
	var settle := KvSpeedPlan.SETTLE_S
	var kind: String = s[2] if s[2] != "" else result.class
	if s[3] == "all" and (now.into < settle or s[0] == "warm" or not _town.settled()):
		_tune(kind, s[0] == "heat")
		_forget()
	elif now.into < settle * 0.5:
		_forget()
	if s[0] == "load" and now.into > settle:
		_squares.ask()
	_warmth(dt, s[0], now.into)
	_say(s[4], KvSpeedPlan.CLASSES[kind].may_ms)
	_bar.value = _t / KvSpeedPlan.TOTAL_S * 100.0


func _open(s: Array) -> void:
	if s[0] == "probe":
		_ask_probe()
	var heat: bool = s[0] == "heat"
	if heat:
		_squares.clear()
	_load(s[2] if s[2] != "" else result.class, s[3], KvSpeedPlan.CLASSES[result.class].fps if heat else 0, heat)
	_forget()


func _load(kind: String, on: String, fps: int, whole_game := false) -> void:
	_town.load_class(kind, on, whole_game)
	Engine.max_fps = fps
	get_viewport().scaling_3d_scale = KvSpeedPlan.CLASSES[kind].scale
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	get_viewport().mesh_lod_threshold = 1.0
	RenderingServer.directional_shadow_atlas_set_size(2048, true)


func _tune(kind: String, whole_game: bool) -> void:
	var c: Dictionary = KvSpeedPlan.CLASSES[kind]
	_town.tune(c.all_tris_k if whole_game else c.tris_k, c.all_draws if whole_game else c.draws)


func _ask_probe() -> void:
	var into := result
	var p := KvSpeedProbe.new()
	add_child(p)
	into.probe = await p.run()
	p.queue_free()


func _note(dt: float) -> void:
	_frame.append(dt * 1000.0)
	_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(_vp))
	_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(_vp) + RenderingServer.get_frame_setup_time_cpu())
	_all.append(dt * 1000.0)
	_draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_sum += Vector3(_draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, 1)
	_tris = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0


func _forget() -> void:
	_frame.clear()
	_gpu.clear()
	_cpu.clear()
	_sum = Vector3.ZERO


func _close(i: int) -> void:
	if i < 0:
		return
	var s: Array = KvSpeedPlan.STAGES[i]
	var d := KvSpeedPlan.sums(_frame, _gpu, _cpu)
	d.merge({"id": s[0], "words": s[4], "class": s[2] if s[2] != "" else result.class, "draws": roundi(_sum.x / maxf(_sum.z, 1)), "tris_k": roundi(_sum.y / maxf(_sum.z, 1))})
	d.merge(KvSpeedPhone.memory())
	if s[0] == "load":
		result.loads = _squares.loads.duplicate()
	result.stages.append(d)
	print("SPEED %s: frame %.1f ms, slow %.1f, chip %.1f, processor %.1f, %d draws, %dk triangles, app %d MB" % [s[0], d.frame, d.slow, d.gpu, d.cpu, d.draws, d.tris_k, d.own_mb])


## Every 5 seconds: heat, battery and frame time.
func _warmth(dt: float, id: String, _into: float) -> void:
	_heat_t += dt * quick
	if _heat_t < 5.0:
		return
	_heat_t = 0.0
	var h := _phone.heat()
	h.merge({"t": _t, "stage": id, "frame": KvSpeedPlan.share(_all, 0.5), "own_mb": KvSpeedPhone.memory().own_mb})
	_all.clear()
	result.heat.append(h)


func _finish() -> void:
	result.done = true
	_squares.clear()
	Engine.max_fps = 30                  # let the phone cool while the picture is on the screen
	_town.load_class("weak", "")
	_report = Report.new()
	_report.set("result", result)
	_big.get_parent().visible = false
	_report.set_anchors_preset(Control.PRESET_FULL_RECT)
	$Screen.add_child(_report)
	$Screen.move_child(_buttons, -1)
	_buttons.visible = false             # not in the picture
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	_buttons.visible = true
	var csv := table(result)
	for d: String in [out_dir, OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) if OS.get_name() == "Android" else ""]:
		if d == "":
			continue
		if picture:
			picture.save_png(d.path_join("kv_speed.png"))
		var f := FileAccess.open(d.path_join("kv_speed.csv"), FileAccess.WRITE) if d == out_dir else null
		if f:
			f.store_string(csv)
			f.close()
	var j := FileAccess.open(out_dir.path_join("kv_speed.json"), FileAccess.WRITE)
	if j:
		j.store_string(JSON.stringify(result, " "))
		j.close()
	print(csv)
	print("SPEED TEST DONE")
	if OS.get_cmdline_user_args().has("--quit"):
		get_tree().quit()


static func table(r: Dictionary) -> String:
	var out := "stage,class,frame_ms,slow_frame_ms,worst_ms,chip_ms,processor_ms,draws,triangles_k,app_mb,pictures_mb,free_mb\n"
	for s: Dictionary in r.stages:
		out += "%s,%s,%.2f,%.2f,%.2f,%.2f,%.2f,%d,%d,%d,%d,%d\n" % [s.id, s["class"], s.frame, s.slow, s.worst, s.gpu, s.cpu, s.draws, s.tris_k, s.own_mb, s.picture_mb, s.free_mb]
	out += "\nseconds,stage,heat_step,headroom,battery_c,frame_ms,app_mb\n"
	for h: Dictionary in r.heat:
		out += "%d,%s,%d,%.2f,%.1f,%.2f,%d\n" % [h.t, h.stage, h.status, h.headroom, h.battery, h.frame, h.own_mb]
	out += "\nload,all_ms,reading_ms,longest_step_ms\n"
	for i in r.loads.size():
		out += "%d,%.0f,%.0f,%.1f\n" % [i + 1, r.loads[i].ms, r.loads[i].read, r.loads[i].hang_worst]
	return out


func _say(words: String, may: float) -> void:
	if Engine.get_process_frames() % 15 or _frame.is_empty():
		return
	var ms: float = KvSpeedPlan.deciding_ms(KvSpeedPlan.sums(_frame.slice(-60), _gpu.slice(-60), _cpu.slice(-60)))[0]
	_big.text = "%.1f ms" % ms
	_big.modulate = Report.COLOURS[KvSpeedPlan.verdict(ms, may)]
	var left := "" if _free != "" else "  ·  %d min %02d s left" % [int(KvSpeedPlan.TOTAL_S - _t) / 60, int(KvSpeedPlan.TOTAL_S - _t) % 60]
	_small.text = "%s%s\nMay take %.1f ms  ·  %d draws  ·  %dk triangles" % [words, left, may, _draws, _tris]


func _screen() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Screen"
	add_child(layer)
	var box := VBoxContainer.new()
	box.position = Vector2(48, 28)
	box.custom_minimum_size.x = 620
	layer.add_child(box)
	_big = Label.new()
	_big.add_theme_font_size_override("font_size", 110)
	_big.add_theme_constant_override("outline_size", 16)
	_big.add_theme_color_override("font_outline_color", Color.BLACK)
	box.add_child(_big)
	_small = Label.new()
	_small.add_theme_font_size_override("font_size", 26)
	_small.add_theme_constant_override("outline_size", 10)
	_small.add_theme_color_override("font_outline_color", Color.BLACK)
	_small.set_text("Getting ready…")
	box.add_child(_small)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 10
	box.add_child(_bar)
	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 16)
	_buttons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	_buttons.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_buttons.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(_buttons)
	for b: Array in [["Weak", show_class.bind("weak")], ["Middle", show_class.bind("middle")], ["Strong", show_class.bind("strong")], ["Full test", _again]]:
		var x := Button.new()
		x.text = b[0]
		x.custom_minimum_size = Vector2(150, 72)
		x.focus_mode = Control.FOCUS_NONE
		x.pressed.connect(func() -> void:
			_big.get_parent().visible = true
			b[1].call())
		_buttons.add_child(x)


func _again() -> void:
	if _ready_to_run:
		restart()
