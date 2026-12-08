extends Node3D
## A shift at your business (DR-070 part 2, D-1125). Walk in from the rain, go to the counter and press USE to pick
## today's work (each loop 3 times a real day, AC5), then play it: fix the car, collect stock, run a delivery across
## the street, dress three customers, or walk the guard round. The city pays the owner when it's done (AC2: income only
## from actions). Offline it's a practice shift: every loop works, nothing is paid.
## The fortify upgrades the owner bought stand in the room (shutters, cameras, the hidden room, the exit, the safe).
## Movement only through PlayerBody.apply_command (T-19): customers are bodies given idle InputCommands.

const RigScene := preload("res://game/camera/camera_rig.tscn")
const PlayerScene := preload("res://game/actors/player.tscn")
const C := preload("res://game/business/business_config.gd")

## Set by the Business page before opening the scene.
static var kind_next := ""
static var title_next := ""
static var property_next := ""
static var world_next := ""              ## "" = practice
static var fortify_next := {}
static var loops_next: Array = []        ## business_life's loops (pay, min/max time, left today)
static var seed_next := 0

var kind := "garage"
var title := ""
var property_id := ""
var world_id := ""
var practice := true
var loops: Array = []
var api = SocialApi.new()
var venue: BusinessVenue
var player: PlayerBody
var people: Array[PlayerBody] = []
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var loop: BusinessLoop                   ## the work in hand (null = none)
var loop_id := ""                        ## the city's id for it
var _started_ms := 0
var _min_s := 0
var _settling := false
var paid_total := 0
var shifts_done := 0
var rng := RandomNumberGenerator.new()
var _tick := 0
var _layer: CanvasLayer
var name_label: Label
var task_label: Label
var clock_label: Label
var banner: Label
var _banner_t := 0.0
var hold_bar: ProgressBar
var panel: PanelContainer
var _panel_box: VBoxContainer
var _markers: Array[Node3D] = []


func _ready() -> void:
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	rng.seed = seed_value
	kind = kind_next if C.LOOPS.has(kind_next) else "garage"
	title = title_next if title_next != "" else str(C.PRACTICE.get(kind, UiKit.t(C.KIND_NAMES[kind])))
	property_id = property_next
	world_id = world_next
	practice = world_id == ""
	loops = loops_next.duplicate(true) if not loops_next.is_empty() else practice_loops(kind)
	venue = BusinessVenue.new()
	venue.kind = kind
	venue.title = title
	venue.fortify = fortify_next.duplicate()
	kind_next = ""
	title_next = ""
	property_next = ""
	world_next = ""
	fortify_next = {}
	loops_next = []
	seed_next = 0
	add_child(venue)
	venue.build(true)
	player = _body(UiKit.t("You"), C.ENTRY, str(Settings.get_value("profile", "avatar")))
	player.is_bot = false
	_people()
	_controls()
	LiveOps.track("business_open", {"practice": practice, "kind": kind})


## Every loop of a kind as the practice shift offers it (also used by tests).
static func practice_loops(k: String) -> Array:
	var out: Array = []
	for l in C.LOOPS.get(k, {}):
		out.append({"id": l, "pay": 0, "min_s": 0, "max_s": 0, "left_today": 3})
	return out


func _body(fname: String, at: Vector3, avatar := "") -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = fname
	b.team = 200 + people.size()
	b.shooter_id = people.size() + 1
	if avatar == "" and fname != UiKit.t("You"):
		avatar = AvatarRecipe.random(rng).to_code()
	add_child(b)
	if avatar != "":
		b.set_avatar(avatar)
	b.global_position = at + Vector3(0, 0.05, 0)
	b.reset_physics_interpolation()
	b.is_bot = fname != UiKit.t("You")
	return b


## A customer waiting at the counter (or a regular at a table), and one at the delivery corner.
func _people() -> void:
	var spots := [[UiKit.t("Customer"), C.COUNTER + Vector3(1.4, 0, 1.0)], [UiKit.t("Customer"), C.DROP + Vector3(0.6, 0, 0.4)]]
	if kind in ["cafe", "tea_stall"]:
		spots.append([UiKit.t("Regular"), Vector3(-4.5, 0, 2.5)])
	for s in spots:
		var b := _body(str(s[0]), s[1])
		var to: Vector3 = C.COUNTER - (s[1] as Vector3) if (s[1] as Vector3).z < 6.0 else Vector3(0, 0, -1)
		b.rotation.y = atan2(-to.x, -to.z)
		people.append(b)


func _controls() -> void:
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = 0.0   # facing into the shop, the street behind
	controller.extra_interact = func() -> String: return use_label()
	add_child(controller)
	if venue.weather:
		venue.weather.camera = rig
	_build_ui()


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.menu_pressed.connect(_leave)
	touch.button_pressed.connect(func(id: String) -> void:
		if id == "interact":
			use())
	for id in ["fire", "fire_left", "reload", "ads", "swap", "prone"]:
		touch.set_button_visible(id, false)
	var top := VBoxContainer.new()
	top.name = "Top"
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.custom_minimum_size = Vector2(760, 0)
	top.position.y = 10
	top.add_theme_constant_override("separation", 2)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(top)
	name_label = _centered(title.to_upper() + (" · " + UiKit.t("PRACTICE SHIFT") if practice else ""), 14, UiKit.MUTED)
	name_label.name = "Name"
	top.add_child(name_label)
	clock_label = _centered("", 30, UiKit.TEXT)
	clock_label.name = "Clock"
	top.add_child(clock_label)
	task_label = _centered("", 19, UiKit.WARN)
	task_label.name = "Task"
	task_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(task_label)
	hold_bar = ProgressBar.new()
	hold_bar.name = "Hold"
	hold_bar.show_percentage = false
	hold_bar.custom_minimum_size = Vector2(240, 10)
	hold_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hold_bar.max_value = 1.0
	hold_bar.visible = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiKit.OK
	hold_bar.add_theme_stylebox_override("fill", fill)
	top.add_child(hold_bar)
	banner = _centered("", 24, UiKit.TEXT)
	banner.name = "Banner"
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(banner)


func _centered(text: String, size: int, color: Color) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _glass() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.04, 0.66)
	sb.set_content_margin_all(14)
	sb.set_corner_radius_all(8)
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	return sb


# ---------------------------------------------------------------- every frame

func _physics_process(dt: float) -> void:
	if player == null:
		return
	_tick += 1
	for b in people:
		var cmd := InputCommand.new()
		cmd.tick = _tick
		cmd.yaw = b.rotation.y
		b.apply_command(cmd, dt)
	if loop == null or touch == null:
		return
	var at := player.global_position
	loop.tick(dt, at)
	if touch.is_held("interact") or Input.is_action_pressed("ah_interact"):
		loop.use_held(dt, at)
	else:
		loop.use_released()
	if (loop.done or loop.failed) and not _settling:
		settle()


func _process(dt: float) -> void:
	if task_label == null:
		return
	clock_label.text = clock_line()
	task_label.text = loop.task_line() if loop else (UiKit.t("Go to the counter and press USE to pick today's work.") if not near_counter() else UiKit.t("USE: today's work"))
	hold_bar.visible = loop != null and loop.hold > 0.0
	if hold_bar.visible:
		hold_bar.value = loop.hold / maxf(0.01, loop.hold_need())
	if venue.weather:
		venue.weather.indoors = BusinessVenue.indoors(rig.global_position)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""
	_update_markers()


## The big line: the loop's clock, or the shift so far (also used by tests).
func clock_line() -> String:
	if loop and not loop.done and not loop.failed:
		var name := UiKit.t(str(C.LOOP_NAMES.get(loop.loop, loop.loop)))
		return ("%s · %s" % [name, PrisonDay.clock(loop.time_left())]) if loop.limit > 0.0 else ("%s · %s" % [name, PrisonDay.clock(loop.t)])
	if practice:
		return UiKit.t("Practice shift · %d jobs done") % shifts_done
	return UiKit.t("Today · %d jobs · %d earned for the business") % [shifts_done, paid_total]


func near_counter() -> bool:
	return BusinessLoop.near(player.global_position, C.COUNTER)


func use_label() -> String:
	if loop:
		var l := loop.use_label(player.global_position)
		if l != "":
			return l
	return UiKit.t("WORK") if near_counter() and (loop == null or loop.done or loop.failed) else ""


## Glowing rings where the work is (all collect spots at once; one for the rest).
func _update_markers() -> void:
	var want: Array = loop.targets() if loop and not loop.done and not loop.failed else []
	while _markers.size() < want.size():
		var m := Node3D.new()
		var ring := CylinderMesh.new()
		ring.top_radius = 0.7
		ring.bottom_radius = 0.7
		ring.height = 0.02
		NightKit.mesh(m, ring, NightKit.glow_mat(Color(1.0, 0.75, 0.25), 1.6), Vector3(0, 0.03, 0))
		if DisplayServer.get_name() != "headless":
			m.add_child(NightKit.shaft(Color(1.0, 0.75, 0.3), 2.2, 0.5, 0.12))
		add_child(m)
		_markers.append(m)
	for i in _markers.size():
		_markers[i].visible = i < want.size()
		if i < want.size():
			_markers[i].global_position = want[i] as Vector3


func say(text: String, kind_s := "info") -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.OK if kind_s == "good" else (UiKit.BAD if kind_s == "bad" else UiKit.TEXT))
	_banner_t = 4.0


# ---------------------------------------------------------------- USE and panels

## USE pressed (touch button, key, or tests).
func use() -> void:
	if panel:
		_close_panel()
		return
	var at := player.global_position
	if loop and not loop.done and not loop.failed:
		match loop.use(at):
			"tools": _tools_panel()
			"rack": _rack_panel()
		return
	if near_counter() and not _settling:
		_work_panel()


func _close_panel() -> void:
	if panel:
		_layer.remove_child(panel)
		panel.queue_free()
	panel = null


func _open_panel(title_text: String) -> void:
	if panel:
		_layer.remove_child(panel)
		panel.queue_free()
	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(640, 0)
	panel.add_theme_stylebox_override("panel", _glass())
	_layer.add_child(panel)
	_panel_box = VBoxContainer.new()
	_panel_box.add_theme_constant_override("separation", 8)
	panel.add_child(_panel_box)
	_panel_box.add_child(UiKit.label(title_text, 24, UiKit.TEXT))


func _close_button() -> void:
	var close := UiKit.button(UiKit.t("Close"), 18, _close_panel)
	close.name = "Close"
	_panel_box.add_child(close)


## One loop on the counter's list (also used by tests).
static func loop_line(l: Dictionary, is_practice: bool) -> String:
	var name := UiKit.t(str(C.LOOP_NAMES.get(str(l.get("id", "")), l.get("id", ""))))
	if is_practice:
		return name
	return UiKit.t("%s · pays %d · %d left today") % [name, int(l.get("pay", 0)), int(l.get("left_today", 0))]


func _work_panel() -> void:
	_open_panel(UiKit.t("Today's work"))
	var hint := UiKit.label(UiKit.t("Each job pays the business when it's done. Each can be done 3 times a day.") if not practice
		else UiKit.t("A practice shift: every job works, nothing is paid."), 17, UiKit.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_box.add_child(hint)
	for l in loops:
		var id := str(l.get("id", ""))
		var b := UiKit.button(loop_line(l, practice), 20, func() -> void: await start_loop(id))
		b.name = "Loop_" + id
		b.disabled = not practice and int(l.get("left_today", 0)) <= 0
		_panel_box.add_child(b)
	_close_button()


## Starts a loop (the city first, when it's a real shift).
func start_loop(id: String) -> bool:
	_close_panel()
	var new_id := ""
	if not practice:
		var r: Dictionary = await api.business_loop_start(world_id, property_id, id)
		if not is_inside_tree():
			return false
		if not r.ok:
			say(str(r.get("error", UiKit.t("No signal."))), "bad")
			return false
		new_id = str(r.data.get("loop_id", "")) if r.data is Dictionary else ""
	loop = BusinessLoop.new()
	loop.setup(kind, id, rng.randi() % 100000 + 1)
	loop.said.connect(say)
	loop_id = new_id
	_started_ms = Time.get_ticks_msec()
	_min_s = 0
	for l in loops:
		if str(l.get("id", "")) == id:
			_min_s = int(l.get("min_s", 0))
	say(UiKit.t(str(C.LOOP_NAMES.get(id, id))) + ": " + loop.task_line(), "info")
	return true


func _tools_panel() -> void:
	_open_panel(UiKit.t(str(loop.items[loop.step][1])))
	_panel_box.add_child(UiKit.label(UiKit.t("Pick the tool for the job. The wrong one costs time."), 17, UiKit.MUTED))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	_panel_box.add_child(row)
	for t in loop.tool_choices():
		var tool: String = t
		var b := UiKit.button(UiKit.t(str(C.TOOLS[tool])), 20, func() -> void:
			if loop.pick_tool(tool):
				_close_panel())
		b.name = "Tool_" + tool
		b.custom_minimum_size = Vector2(180, 64)
		row.add_child(b)
	_close_button()


func _rack_panel() -> void:
	var w: Dictionary = loop.items[loop.step]
	_open_panel(UiKit.t("The customer wants: %s, %s, %s") % [UiKit.t(str(w.cut)), UiKit.t(str(w.colour)), UiKit.t(str(w.trim))])
	for part in C.MATCH_PARTS:
		var p: String = part
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_panel_box.add_child(row)
		for v in C.MATCH_PARTS[p]:
			var value: String = v
			var picked := str(loop.picks.get(p, "")) == value
			var b := UiKit.button(("● " if picked else "") + UiKit.t(value), 19, func() -> void:
				var r := loop.pick(p, value)
				if r == "right" or loop.done:
					_close_panel()
				else:
					_rack_panel())
			b.name = "Pick_%s_%s" % [p, value]
			b.custom_minimum_size = Vector2(170, 56)
			row.add_child(b)
	_close_button()


# ---------------------------------------------------------------- getting paid

## The loop ended: tell the city (a real shift). It counts only after the loop's minimum time, so until then the
## phone waits ("the customer is checking the work") and asks again (AC2, the edge case: no instant farming).
func settle() -> void:
	_settling = true
	var ok := loop.done
	if practice:
		if ok:
			shifts_done += 1
		_end_loop()
		return
	if ok:
		while true:
			var wait := _min_s - (Time.get_ticks_msec() - _started_ms) / 1000.0
			if wait > 0.0:
				task_label.text = UiKit.t("The customer is checking the work… %d s") % int(ceil(wait))
				say(UiKit.t("The customer is checking the work… %d s") % int(ceil(wait)), "info")
				await get_tree().create_timer(minf(wait, 3.0)).timeout
				if not is_inside_tree():
					return
				continue
			var r: Dictionary = await api.business_loop_finish(world_id, loop_id, true)
			if not is_inside_tree():
				return
			if not r.ok and str(r.get("error", "")).begins_with("Not finished"):
				await get_tree().create_timer(2.0).timeout
				continue
			if r.ok:
				var paid := int(r.data.get("paid", 0)) if r.data is Dictionary else 0
				paid_total += paid
				shifts_done += 1
				say(paid_line(paid, r.data.get("to_owner", false) if r.data is Dictionary else false), "good")
			else:
				say(str(r.get("error", "")), "bad")
			break
	else:
		await api.business_loop_finish(world_id, loop_id, false)
	_end_loop()


## What the city paid, in words (also used by tests).
static func paid_line(paid: int, to_owner: bool) -> String:
	if paid <= 0:
		return UiKit.t("Done, but it isn't paid: today's limit is reached or the business is closed.")
	return UiKit.t("%d paid to the owner.") % paid if to_owner else UiKit.t("%d paid into your business.") % paid


func _end_loop() -> void:
	loop = null
	loop_id = ""
	_settling = false
	_refresh_left()


func _refresh_left() -> void:
	if practice:
		return
	var r: Dictionary = await api.business_life(world_id, property_id)
	if is_inside_tree() and r.ok and r.data is Dictionary and r.data.get("loops") is Array:
		loops = r.data.loops


func _leave() -> void:
	if loop and not loop.done and not loop.failed and not practice and loop_id != "":
		api.business_loop_finish(world_id, loop_id, false)
	LiveOps.track("business_leave", {"practice": practice, "kind": kind, "jobs": shifts_done})
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
