extends Node3D
## A prison breakout, played (DR-063 part 1, D-1119). Lights out in Kalapur Central: you follow your route's steps
## (hold USE at each spot), the crew's approach happens outside on its clock, and the guards walk their night rounds
## with real sight. Get to the street before the morning count; get caught and it is +10 minutes (part 2 sends it).
## The HUD: time to the morning count (big), the route's checklist with the step you're on, a "being seen" bar,
## the state of the prison (calm, drill, blackout, lockdown) and the next laundry truck when it matters.

const RigScene := preload("res://game/camera/camera_rig.tscn")
const E := preload("res://game/modes/prison/escape_config.gd")

## Set by the Prison page before opening the scene.
static var route_next := "tunnel"
static var approach_next := "blackout"
static var bribe_next := "new_hire"
static var seed_next := 0
static var world_next := ""              ## "" = a practice breakout (nothing is sent)
static var routes_open_next: Array = []
static var escape_id_next := ""         ## the city's id for this breakout (escape_start)

var game: EscapeMatch
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var world_id := ""
var escape_id := ""
var api = SocialApi.new()
var city := {}                           ## the city's answer to the report ({} until it comes)
var practice := true
var kept := false
var _layer: CanvasLayer
var time_label: Label
var state_label: Label
var checklist: Label
var seen_bar: ProgressBar
var hold_bar: ProgressBar
var banner: Label
var _banner_t := 0.0
var hint: Label
var _hint_t := 10.0
var result_box: Control


func _ready() -> void:
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	world_id = world_next
	escape_id = escape_id_next
	practice = world_id == "" or escape_id == ""
	game = EscapeMatch.new()
	add_child(game)
	game.announced.connect(_on_announced)
	game.ended.connect(_on_ended)
	game.setup(seed_value, route_next, approach_next, bribe_next, routes_open_next, str(Settings.get_value("profile", "avatar")))
	seed_next = 0
	world_next = ""
	escape_id_next = ""
	routes_open_next = []
	player = game.player
	_controls()
	LiveOps.track("escape_open", {"practice": practice, "route": game.route, "approach": game.approach})


func _controls() -> void:
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = player.rotation.y + PI
	controller.extra_interact = func() -> String: return game.use_label()
	add_child(controller)
	if game.venue.weather:
		game.venue.weather.camera = rig
	_build_ui()


func _physics_process(dt: float) -> void:
	if game == null or game.result != "" or touch == null:
		return
	if touch.is_held("interact") or Input.is_action_pressed("ah_interact"):
		game.use_held(dt)
	else:
		game.use_released()


## The route as a checklist: done steps ticked, the current one marked (also used by tests).
static func checklist_text(m: EscapeMatch) -> String:
	var lines: Array[String] = [UiKit.t(E.ROUTES[m.route].name).to_upper()]
	var all: Array = m.steps()
	for i in all.size():
		var mark := "✓ " if i < m.step else ("▸ " if i == m.step else "· ")
		lines.append(mark + UiKit.t(str(all[i].text)))
	return "\n".join(lines)


## How the prison is right now (also used by tests).
static func state_line(m: EscapeMatch) -> String:
	var parts: Array[String] = []
	if m.lockdown:
		parts.append(UiKit.t("LOCKDOWN: doors sealed, guards searching"))
	elif m.drill_left > 0.0:
		parts.append(UiKit.t("Lockdown drill: doors sealed for %d s") % int(ceil(m.drill_left)))
	else:
		parts.append(UiKit.t("The block sleeps"))
	if m.blackout:
		parts.append(UiKit.t("blackout: guards see half as far"))
	if m.hidden:
		parts.append(UiKit.t("hidden in a cart · the truck leaves in %d s") % int(ceil(m.next_truck() - m.t)))
	elif m.route == "laundry" and m.step == 0:
		parts.append(UiKit.t("next laundry truck in %d s") % int(ceil(m.next_truck() - m.t)))
	if m.in_infirmary_t >= 0.0 and m.approach == "ambulance":
		if m.t < E.AMBULANCE_AT:
			parts.append(UiKit.t("the ambulance comes at %s") % PrisonDay.clock(E.MATCH_S - E.AMBULANCE_AT))
		elif m.t < E.AMBULANCE_AT + E.AMBULANCE_WAIT:
			parts.append(UiKit.t("the ambulance is here: wait for the medics"))
	return " · ".join(parts)


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.menu_pressed.connect(_leave)
	for id in ["fire", "fire_left", "reload", "ads", "swap", "prone", "jump"]:
		touch.set_button_visible(id, false)
	var top := VBoxContainer.new()
	top.name = "Clock"
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.custom_minimum_size = Vector2(760, 0)
	top.position.y = 10
	top.add_theme_constant_override("separation", 2)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(top)
	top.add_child(_centered(UiKit.t("KALAPUR CENTRAL · LIGHTS OUT") + ("" if not practice else " · " + UiKit.t("PRACTICE")), 14, UiKit.MUTED))
	time_label = _centered("", 30, UiKit.TEXT)
	time_label.name = "Time"
	top.add_child(time_label)
	state_label = _centered("", 17, UiKit.WARN)
	state_label.name = "State"
	top.add_child(state_label)
	var seen_row := HBoxContainer.new()
	seen_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	seen_row.add_theme_constant_override("separation", 8)
	seen_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seen_l := UiKit.label(UiKit.t("SEEN"), 14, UiKit.MUTED)
	seen_l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	seen_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	seen_row.add_child(seen_l)
	seen_bar = _bar(UiKit.BAD)
	seen_bar.name = "Seen"
	seen_row.add_child(seen_bar)
	top.add_child(seen_row)
	var left := PanelContainer.new()
	left.add_theme_stylebox_override("panel", _glass())
	left.position = Vector2(16, 120)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(left)
	var col := VBoxContainer.new()
	left.add_child(col)
	checklist = UiKit.label("", 16, UiKit.TEXT)
	checklist.name = "Checklist"
	checklist.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(checklist)
	hold_bar = _bar(UiKit.OK)
	hold_bar.name = "Hold"
	col.add_child(hold_bar)
	banner = UiKit.label("", 24, UiKit.TEXT)
	banner.name = "Banner"
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.position.y = 150
	banner.custom_minimum_size = Vector2(860, 0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_layer.add_child(banner)
	hint = UiKit.label(UiKit.t("Stay out of the guards' sight. At each step's spot, press and hold USE. Your cell hides you."), 18, UiKit.TEXT)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.custom_minimum_size = Vector2(620, 0)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.position.y -= 150
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(hint)


func _centered(text: String, size: int, color: Color) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _glass() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.04, 0.62)
	sb.set_content_margin_all(12)
	sb.set_corner_radius_all(8)
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	return sb


func _bar(color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(240, 10)
	b.max_value = 100.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	b.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	b.add_theme_stylebox_override("background", bg)
	return b


func _process(dt: float) -> void:
	if game == null or time_label == null:
		return
	time_label.text = UiKit.t("Morning count in %s") % PrisonDay.clock(game.time_left())
	state_label.text = state_line(game)
	checklist.text = checklist_text(game)
	var need := E.SPOT_S * (E.LOCKDOWN_SPOT if game.lockdown else 1.0)
	seen_bar.value = clampf(game.spotted / need, 0.0, 1.0) * 100.0
	var st := game.current()
	hold_bar.visible = not st.is_empty() and float(st.get("hold", 0.0)) > 0.0 and game.use_label() != ""
	if hold_bar.visible:
		hold_bar.value = game.hold / float(st.hold) * 100.0
	if game.venue.weather:
		game.venue.weather.indoors = not PrisonVenue.in_yard(rig.global_position) and not EscapeMatch.is_free(rig.global_position)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""
	_hint_t -= dt
	hint.visible = _hint_t > 0.0


func _on_announced(text: String, kind: String) -> void:
	if banner == null:
		return
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.OK if kind == "good" else (UiKit.BAD if kind in ["bad", "alarm"] else UiKit.TEXT))
	_banner_t = 4.5
	if kind == "alarm":
		Haptics.buzz(200, 0.8)


## The end of the night in words (also used by tests).
static func summary_lines(m: EscapeMatch, result: String, how: String, is_practice: bool) -> Array[String]:
	var out: Array[String] = []
	if result == "free":
		out.append(UiKit.t("FREE"))
		var ways := {"tunnel": UiKit.t("Out through the drain."), "laundry": UiKit.t("Out under the laundry."),
			"infirmary": UiKit.t("Out of the infirmary."), "roof": UiKit.t("Down off the roof."),
			"breach": UiKit.t("Out through the smashed fence.")}
		out.append(str(ways.get(how, UiKit.t("Out."))))
		out.append(UiKit.t("Practice: nothing was sent. A real breakout starts a 30-minute manhunt.") if is_practice
			else UiKit.t("The manhunt starts: 4 stars of Heat for 30 minutes and a bounty on you."))
	else:
		out.append(UiKit.t("CAUGHT"))
		out.append(UiKit.t("Practice: no time added.") if is_practice else UiKit.t("+%d minutes on your sentence.") % E.CAUGHT_MINUTES)
	out.append(UiKit.t("Seen %d times · alarms %d · steps done %d of %d") % [int(m.stats.seen), int(m.stats.alarms), m.step, m.steps().size()])
	return out


func _on_ended(result: String, how: String) -> void:
	controller.body = null
	result_box = PanelContainer.new()
	result_box.name = "Results"
	result_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	result_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	result_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	result_box.add_theme_stylebox_override("panel", _glass())
	result_box.custom_minimum_size = Vector2(520, 0)
	_layer.add_child(result_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	result_box.add_child(col)
	var lines := summary_lines(game, result, how, practice)
	for i in lines.size():
		col.add_child(UiKit.label(lines[i], 30 if i == 0 else 19, (UiKit.OK if result == "free" else UiKit.BAD) if i == 0 else UiKit.MUTED))
	if result == "free" and not practice:
		var keep := UiKit.button(UiKit.t("Keep this in my Memory Book"), 20, func() -> void: keep_moment(how))
		keep.name = "Keep"
		col.add_child(keep)
	col.add_child(UiKit.button(UiKit.t("Back to the city"), 22, _leave))
	if not practice:
		var sent := UiKit.label(UiKit.t("Telling the city…"), 17, UiKit.MUTED)
		sent.name = "CityLine"
		col.add_child(sent)
		await report(result, how)
		if is_instance_valid(sent):
			sent.text = city_line(city)
	LiveOps.track("escape_end", {"practice": practice, "result": result, "how": how, "seen": game.stats.seen})


## Sends the night's result to the city: caught adds 10 minutes; free starts the manhunt.
func report(result: String, how: String) -> void:
	var r: Dictionary = await api.escape_finish(world_id, escape_id, result, how)
	city = r.data if r.ok and r.data is Dictionary else {"error": str(r.get("error", UiKit.t("no connection")))}


## The city's answer in one line (also used by tests).
static func city_line(c: Dictionary) -> String:
	if c.has("error"):
		return UiKit.t("The city didn't hear that: %s") % str(c.error)
	if str(c.get("result", "")) == "free":
		return UiKit.t("Manhunt: %d★ Heat for %d minutes, and the city put a bounty on you.") % [int(c.get("stars", 4)), int(c.get("manhunt_s", 1800)) / 60]
	return UiKit.t("Your sentence is now %d minutes.") % int(c.get("minutes", 0))


func keep_moment(how: String) -> void:
	if kept:
		return
	kept = true
	MemoryMoments.add("escape", UiKit.t("Over the wall"), UiKit.t("Broke out of Kalapur Central (%s).") % (UiKit.t(str(E.ROUTES[how].name)) if E.ROUTES.has(how) else UiKit.t("the yard fence")))


func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
