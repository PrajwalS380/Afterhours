extends Node
## K-24: 40 minutes of the real night, walked by a bot. Every 5 seconds it notes frames, heat, battery and memory. At the end
## stands one page to send back.
##   godot --path . res://game/kv/lab/long_run.tscn -- --minutes 40 [--game-time] [--out <dir>] [--quit]
## --game-time counts the game's seconds and not the wall's: for a test machine that draws nothing (--headless --fixed-fps 30).

const Report := preload("res://game/kv/lab/kv_long_report.gd")
const EVERY_S := 5.0
const STUCK_S := 6.0
## May take at most / must hold at least (chapters 25 and 35).
const FRAMES := {"weak": 30.0, "middle": 45.0, "strong": 60.0}
const WARMEST := 41.0
const CHARGE := {"weak": 14.0, "middle": 13.0, "strong": 14.0}     ## percent of the battery for the 40 minutes
const GROWS_MB := 40.0                    ## less than this in half an hour is noise of the system
const WARM_UP_MIN := 5.0
const SEEN_ALL_MIN := 10.0                 ## until then each place is drawn for the first time, and the driver keeps what it made for it

static var minutes := 40.0

var out_dir := "user://kv_long"
var night: KvNight
var log_: Array[Dictionary] = []
var result := {}
var _phone := KvSpeedPhone.new()
var _game_time := false
var _t := 0.0
var _next := 0.0
var _last_us := 0
var _frames := PackedFloat32Array()
var _way: Array = []
var _i := 0
var _loop := 0
var _best := INF
var _idle := 0.0
var _rest := 0.0
var _stuck: Array[String] = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.has("--minutes"):
		minutes = float(a[a.find("--minutes") + 1])
	if a.has("--out"):
		out_dir = a[a.find("--out") + 1]
	_game_time = a.has("--game-time")
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.screen_set_keep_on(true)
	EventBus.back_requested.connect(func() -> void: get_tree().quit())
	KvWake.wanted = false
	KvNight.water = 0.0
	night = KvNight.new()
	night.case.book.file = "user://kv_long_case.json"
	night.corner.file = "user://kv_long_corner.json"
	add_child(night)
	night.offers.on = false                  # nobody stops the bot to talk or to rob it
	night.chase.done = true
	var m := KvSpeedPhone.memory()
	var kind := KvSpeedPlan.class_for(m.ram_gb)
	result = {"phone": OS.get_model_name(), "chip": RenderingServer.get_video_adapter_name(), "ram_gb": m.ram_gb, "class": kind, "system": "%s %s" % [OS.get_name(), OS.get_version()],
		"screen": "%d × %d" % [get_window().size.x, get_window().size.y], "minutes": minutes, "tier": Graphics.tier, "cap": Engine.max_fps, "plugged": _phone.plugged(), "log": log_}
	_way = ways(night.lane.plan, 0)
	night.walker.place(_way[0] + Vector3.UP * 0.05, -PI / 2)
	_i = 1


## Where the bot goes, round after round: the whole street, the back court with a rest at the fire, and up over the roofs.
static func ways(p: KvLanePlan, n: int) -> Array:
	var r: Dictionary = p.data.heights
	var s := func(at: float) -> Vector3: return Vector3(at, p.street(at), 0)
	match n % 3:
		0:
			return [s.call(4.0), s.call(30.0), s.call(57.0), s.call(84.0), s.call(112.0), s.call(70.0), s.call(41.1)]
		1:
			return [s.call(41.1), Vector3(41.1, 3.9, -2.2), Vector3(41.1, 3.4, -8.0), Vector3(41.0, 3.1, -12.0), Vector3(23.6, 3.0, -15.0), Vector3(16.0, 3.0, -12.0), Vector3(13.6, 3.0, -9.0), s.call(13.6), s.call(41.1)]
	return [s.call(41.1), Vector3(41.1, 3.9, -2.2), Vector3(41.1, 3.4, -8.0), Vector3(41.0, 3.1, -11.9), Vector3(36.5, 3.0, -11.6), Vector3(36.5, r.N5, -9.9), Vector3(35.0, r.N5, -2.6), Vector3(35.0, r.S4, 2.8),
		Vector3(36.3, r.S4, 5.6), Vector3(37.8, r.S5, 5.6), Vector3(46.0, r.S5, 4.6), Vector3(49.6, r.S6, 4.6), Vector3(58.3, r.S6, 1.83)]


func _process(dt: float) -> void:
	if result.has("table"):
		return
	var us := Time.get_ticks_usec()
	var real := (us - _last_us) / 1000000.0 if _last_us else 0.0
	_last_us = us
	_frames.append(real * 1000.0)
	_t += dt if _game_time else real
	if _t >= _next:
		_note()
	if _t >= minutes * 60.0:
		_finish()


func _physics_process(dt: float) -> void:
	if result.has("table"):
		return
	var w := night.walker
	w.needs.warmth = maxf(w.needs.warmth, 60.0)              # it shall walk for 40 minutes, not freeze
	if night.moment.on and _rest <= 0.0 and not w.body.is_climbing():
		_rest = 0.5
	if _rest > 0.0:                                          # it stands and looks round
		_rest -= dt
		w.screen.move = Vector2.ZERO
		w.eye.yaw += dt * 0.7
		return
	if _i >= _way.size():
		_loop += 1
		_way = ways(night.lane.plan, _loop)
		_i = 0
		if w.body.global_position.y > KvLanePlan.COURT + 8.0:
			w.place(_way[0] + Vector3.UP * 0.05, 0.0)        # down from the roofs again
	var gap := _step(_way[_i])
	if gap < 0.45 and not w.body.is_climbing() and not w.body.is_mantling():
		_i += 1
		_best = INF
		_idle = 0.0
		_rest = 4.0 if _loop % 3 < 2 else 0.0                # not beside a ladder
	elif gap + absf(_way[_i].y - w.body.global_position.y) < _best - 0.1:
		_best = gap + absf(_way[_i].y - w.body.global_position.y)
		_idle = 0.0
	else:
		_idle += dt
		if _idle > STUCK_S:
			_stuck.append("%.1f %.1f %.1f" % [w.body.global_position.x, w.body.global_position.y, w.body.global_position.z])
			w.place(_way[_i] + Vector3.UP * 0.05, w.eye.yaw)
			_idle = 0.0
			_best = INF


## One tick toward a point. Returns how far it still is.
func _step(to: Vector3) -> float:
	var w := night.walker
	var b := w.body
	var gap := (to - b.global_position) * Vector3(1, 0, 1)
	if b.is_climbing():
		w.eye.yaw = atan2(-gap.x, -gap.z)
		w.screen.move = Vector2(0, 1.0 if to.y > b.global_position.y - 0.3 else -1.0)      # over the edge, not only up to it
		return gap.length()
	w.eye.yaw = lerp_angle(w.eye.yaw, atan2(-gap.x, -gap.z), 0.25)
	var over := absf(angle_difference(w.eye.yaw, atan2(-gap.x, -gap.z)))
	var plank := absf(b.global_position.z) < 2.6 and b.global_position.y > 12.0 and absf(b.global_position.x - 35.0) < 1.0
	w.screen.move = Vector2(0, 0.0 if over > 0.6 else 1.0 if gap.length() > 1.0 else 0.5)
	w.screen.sprinting = gap.length() > 1.5 and b.global_position.y > KvLanePlan.COURT + 8.0 and not plank
	if not plank and Engine.get_physics_frames() % 12 == 0 and gap.length() > 0.8 and over < 0.3 and b.horizontal_speed() < 0.5 and b.is_on_floor():
		w.leap()
	return gap.length()


func _note() -> void:
	_next = _t + EVERY_S
	var h := _phone.heat()
	var m := KvSpeedPhone.memory()
	h.merge({"t": _t, "frame": KvSpeedPlan.share(_frames, 0.5), "slow": KvSpeedPlan.share(_frames, 0.95), "worst": KvSpeedPlan.share(_frames, 1.0), "own_mb": m.own_mb, "picture_mb": m.picture_mb,
		"engine_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, "objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), "charge": _phone.charge(), "draws": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		"tier": Graphics.tier, "scale": get_viewport().scaling_3d_scale, "minute": night.minute, "x": night.walker.body.global_position.x})
	_frames.clear()
	log_.append(h)
	result.plugged = result.plugged or _phone.plugged()      # at any time, not only at the start
	if log_.size() % 12 == 1:
		print("LONG %.0f min: %.1f ms, slow %.1f, app %d MB, engine %.1f MB, pictures %d MB, %d objects, %d nodes, %.1f °C, %d draws" % [_t / 60.0, h.frame, h.slow, h.own_mb, h.engine_mb, h.picture_mb, h.objects, h.nodes, h.battery, h.draws])


## What the numbers say: [what, value, limit, "fits" | "tight" | "too heavy" | "not told"].
static func judge(all: Array, kind: String) -> Array:
	var late := all.filter(func(h: Dictionary) -> bool: return h.t >= WARM_UP_MIN * 60.0)
	if late.is_empty():
		late = all
	var ms := PackedFloat32Array()
	for h: Dictionary in late:
		ms.append(h.frame)
	var fps := 1000.0 / maxf(KvSpeedPlan.share(ms, 0.95), 0.001)             # held in 95 of 100 moments
	var goal: float = FRAMES[kind]
	var warmest := -1.0
	for h: Dictionary in all:
		warmest = maxf(warmest, h.battery)
	var grown := grows(all)
	var used: float = -1.0
	if all.size() > 1 and all[0].charge >= 0:
		used = all[0].charge - all[-1].charge
	return [["frames", fps, goal, "fits" if fps >= goal * 0.97 else "tight" if fps >= goal * 0.8 else "too heavy"],
		["heat", warmest, WARMEST, "not told" if warmest < 0.0 else "fits" if warmest < WARMEST else "tight" if warmest < WARMEST + 1.5 else "too heavy"],
		["memory", grown, GROWS_MB, "not told" if grown == INF else "fits" if grown < GROWS_MB else "tight" if grown < GROWS_MB * 2.0 else "too heavy"],
		["charge", used, CHARGE[kind], "not told" if used < 0.0 else "fits" if used <= CHARGE[kind] else "tight" if used <= CHARGE[kind] * 1.25 else "too heavy"]]


## MB from minutes 10 to 15 to the last 5 minutes. INF: the run was too short to tell.
static func grows(all: Array) -> float:
	var from := SEEN_ALL_MIN * 60.0
	var end: float = all[-1].t if not all.is_empty() else 0.0
	if end < from + 600.0:
		return INF
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()
	for h: Dictionary in all:
		if h.t >= from and h.t < from + 300.0:
			a.append(h.own_mb)
		elif h.t > end - 300.0:
			b.append(h.own_mb)
	return KvSpeedPlan.share(b, 0.5) - KvSpeedPlan.share(a, 0.5)


func _finish() -> void:
	_note()
	result.table = judge(log_, result["class"])
	result.stuck = _stuck
	result.rounds = _loop
	for r: Array in result.table:
		print("LONG RUN %s: %.1f, limit %.1f: %s" % r)
	print("LONG RUN DONE: %d rounds, bot stuck %d %s" % [_loop, _stuck.size(), _stuck.slice(0, 5)])
	night.queue_free()
	Engine.max_fps = 10                      # the phone may cool and sleep; the page stays until somebody closes it
	DisplayServer.screen_set_keep_on(false)
	var layer := CanvasLayer.new()
	add_child(layer)
	var page: Control = Report.new()
	page.set("result", result)
	page.set("minutes", minutes)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(page)
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var picture := get_viewport().get_texture().get_image()
		for d: String in [out_dir, OS.get_system_dir(OS.SYSTEM_DIR_PICTURES) if OS.get_name() == "Android" else ""]:
			if d != "" and picture:
				picture.save_png(d.path_join("kv_long.png"))
	var f := FileAccess.open(out_dir.path_join("kv_long.csv"), FileAccess.WRITE)
	if f:
		f.store_string(table(log_))
		f.close()
	if OS.get_cmdline_user_args().has("--quit"):
		get_tree().quit()


static func table(all: Array) -> String:
	var keys := ["t", "minute", "x", "frame", "slow", "worst", "status", "headroom", "battery", "charge", "own_mb", "engine_mb", "picture_mb", "objects", "nodes", "orphans", "draws", "tier", "scale"]
	var out := ",".join(keys) + "\n"
	for h: Dictionary in all:
		out += ",".join(keys.map(func(k: String) -> String: return str(snappedf(float(h.get(k, -1)), 0.01)))) + "\n"
	return out
