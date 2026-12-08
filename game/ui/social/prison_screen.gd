class_name PrisonScreen
extends Control
## The phone's Prison page (DR-061 part 1, D-1117): Kalapur Central. With a sentence from the city (DR-062) it shows
## the time left (it runs while you're offline, AC2), what paying the fine instead costs, and the way in; the stay's
## clock is the city's. Without one it offers a practice stay (12 minutes, nothing saved) so every place can be tried.
## Emits `closed`.

signal closed

const PrisonScene := preload("res://game/modes/prison/prison_scene.gd")
const EscapeScene := preload("res://game/modes/prison/escape_scene.gd")
const E := preload("res://game/modes/prison/escape_config.gd")

var api = SocialApi.new()
var world_id := ""
var sentence := {}                       ## sentence_get's answer ({} until loaded or offline)
## Opens the prison scene; tests replace it.
var start_scene := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/prison/prison.tscn")
var _body: VBoxContainer
var _status: Label
var _message: Label
var _actions: VBoxContainer
## The breakout plan (DR-063, AC1/AC7): a route from inside, the crew's approach from outside, and for a bribe the
## guard's type with its rule shown before choosing.
var plan := {"route": "tunnel", "approach": "blackout", "bribe": "new_hire"}
var _plan_box: VBoxContainer
var escape_info := {}                    ## escape_plan's answer (part 2): open/sealed routes, cooldown, security
## Opens the breakout; tests replace it.
var start_escape := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/prison/escape.tscn")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Prison"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	var card := UiKit.card()
	card.name = "Venue"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.label(UiKit.t("Kalapur Central"), 22, UiKit.TEXT))
	col.add_child(UiKit.label(UiKit.t("Concrete, bars and buzzing tubes; a yard in the rain behind the wire. Short sentences, never a waiting room."), 17, UiKit.MUTED))
	_body.add_child(card)
	_body.add_child(UiKit.section(UiKit.t("Inside")))
	for line in places_lines():
		_body.add_child(UiKit.label("· " + line, 17, UiKit.TEXT))
	_body.add_child(UiKit.section(UiKit.t("Your sentence")))
	_status = UiKit.label(UiKit.t("No sentence.") if world_id == "" else UiKit.t("Checking with the court…"), 19, UiKit.TEXT)
	_status.name = "Status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(_status)
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 8)
	_body.add_child(_actions)
	_message = UiKit.label("", 17, UiKit.MUTED)
	_message.name = "Message"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(_message)
	_body.add_child(UiKit.section(UiKit.t("Escape plan")))
	_body.add_child(UiKit.label(UiKit.t("Lights out, 12 minutes to the morning count. Caught: +10 minutes. Free: a 30-minute manhunt."), 17, UiKit.MUTED))
	_plan_box = VBoxContainer.new()
	_plan_box.name = "Plan"
	_plan_box.add_theme_constant_override("separation", 6)
	_body.add_child(_plan_box)
	_show_plan()
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	if world_id == "":
		_status.text = UiKit.t("No sentence.")
		_show_actions()
	else:
		_load()


static func places_lines() -> Array[String]:
	return [
		UiKit.t("The workshop: build radios, fans and padlocks. Each job cuts your time, up to 30 % of the sentence."),
		UiKit.t("The library: short lessons that teach skills you keep."),
		UiKit.t("The mess hall: Bhola trades in prison tokens. Contraband is searched for."),
		UiKit.t("The yard: fists only, in the painted ring. Respect opens contacts with work for you outside."),
		UiKit.t("Feeling targeted? Ask for a safe cell from your bunk."),
	]


## The sentence in one line (also used by tests).
static func sentence_line(s: Dictionary) -> String:
	if not s.get("in_jail", false):
		return UiKit.t("No sentence. You're free.")
	var left := int(s.get("remaining_s", 0))
	return UiKit.t("%d-minute sentence: %d:%02d left. It counts down even while you're away.") % [int(s.get("minutes", 0)), left / 60, left % 60]


func _load() -> void:
	var r: Dictionary = await api.sentence_get(world_id)
	if not is_instance_valid(_status):
		return
	if r.ok and r.data is Dictionary:
		sentence = r.data
		_status.text = sentence_line(sentence)
	else:
		sentence = {}
		_status.text = UiKit.t("The court can't be reached. You can still try a practice stay.")
	_show_actions()
	if sentence.get("in_jail", false):
		var e: Dictionary = await api.escape_plan(world_id)
		if e.ok and e.data is Dictionary and is_instance_valid(_plan_box):
			escape_info = e.data
			_show_plan()


func _show_actions() -> void:
	for c in _actions.get_children():
		c.queue_free()
	if sentence.get("in_jail", false):
		var go := UiKit.button(UiKit.t("Serve your time"), 24, serve)
		go.name = "Serve"
		go.custom_minimum_size = Vector2(0, 72)
		_actions.add_child(go)
		var fine := UiKit.button(UiKit.t("Pay %d instead of the time") % int(sentence.get("fine_to_skip", 0)), 19, pay_fine)
		fine.name = "Fine"
		_actions.add_child(fine)
		return
	var practice := UiKit.button(UiKit.t("Practice stay (12 minutes)"), 22, practice_stay)
	practice.name = "Practice"
	practice.custom_minimum_size = Vector2(0, 64)
	_actions.add_child(practice)


func _show_plan() -> void:
	for c in _plan_box.get_children():
		_plan_box.remove_child(c)
		c.queue_free()
	_plan_box.add_child(UiKit.label(UiKit.t("Your way out"), 18, UiKit.TEXT))
	_choices("route", E.ROUTES)
	_plan_box.add_child(UiKit.label(UiKit.t("The crew outside"), 18, UiKit.TEXT))
	_choices("approach", E.APPROACHES)
	var a := UiKit.label(UiKit.t(str(E.APPROACHES[plan.approach].text)), 16, UiKit.MUTED)
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plan_box.add_child(a)
	if plan.approach == "bribe":
		_plan_box.add_child(UiKit.label(UiKit.t("Which guard"), 18, UiKit.TEXT))
		_choices("bribe", E.BRIBE_TYPES)
		var b := UiKit.label(bribe_line(str(plan.bribe)), 16, UiKit.WARN)
		b.name = "BribeRule"
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_plan_box.add_child(b)
	if not escape_info.is_empty():
		var why := route_block(escape_info, str(plan.route))
		var info := UiKit.label(why if why != "" else UiKit.t("Prison security: %d. A breakout seals the way you used.") % int(escape_info.get("security", 0)), 16, UiKit.BAD if why != "" else UiKit.MUTED)
		info.name = "RouteInfo"
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_plan_box.add_child(info)
		if why == "" and sentence.get("in_jail", false):
			var real := UiKit.button(UiKit.t("Break out tonight"), 24, break_out)
			real.name = "BreakoutReal"
			real.custom_minimum_size = Vector2(0, 72)
			_plan_box.add_child(real)
	var go := UiKit.button(UiKit.t("Practice this breakout"), 20, practice_escape)
	go.name = "Breakout"
	go.custom_minimum_size = Vector2(0, 56)
	_plan_box.add_child(go)


func _choices(key: String, options: Dictionary) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	for id in options:
		var chosen: bool = plan[key] == id
		var b := UiKit.button(("● " if chosen else "") + UiKit.t(str(options[id].name)), 17, func() -> void: choose(key, str(id)))
		b.name = key.capitalize() + "_" + str(id)
		row.add_child(b)
	_plan_box.add_child(row)


func choose(key: String, id: String) -> void:
	plan[key] = id
	_show_plan()


## AC7: the bribe's price and rule, in words, before you pay (also used by tests).
static func bribe_line(kind: String) -> String:
	var b: Dictionary = E.BRIBE_TYPES[kind]
	return UiKit.t("%s · %d: %s") % [UiKit.t(str(b.name)), int(b.price), UiKit.t(str(b.rule))]


## Why this route can't be used tonight ("" = it can), from the city's plan (also used by tests).
static func route_block(info: Dictionary, route: String) -> String:
	if int(info.get("cooldown_s", 0)) > 0:
		return UiKit.t("The prison is on high alert after a breakout: %d min until anyone can try.") % int(ceil(int(info.cooldown_s) / 60.0))
	for r in info.get("routes", []):
		if str(r.get("id", "")) != route:
			continue
		if not r.get("open", true):
			return UiKit.t("This prison has no such way out.")
		if int(r.get("sealed_s", 0)) > 0:
			return UiKit.t("Sealed after the last breakout: %d h until it can be used again.") % int(ceil(int(r.sealed_s) / 3600.0))
	return ""


## The real breakout: the city checks the plan (and takes a bribe's price), then the night starts.
func break_out() -> void:
	var r: Dictionary = await api.escape_start(world_id, str(plan.route), str(plan.approach), str(plan.bribe) if plan.approach == "bribe" else "")
	if not is_instance_valid(_message):
		return
	if not r.ok or not r.data is Dictionary:
		UiKit.set_message(_message, str(r.get("error", UiKit.t("The court can't be reached."))), UiKit.BAD)
		return
	EscapeScene.route_next = str(plan.route)
	EscapeScene.approach_next = str(plan.approach)
	EscapeScene.bribe_next = str(plan.bribe)
	EscapeScene.world_next = world_id
	EscapeScene.escape_id_next = str(r.data.get("escape_id", ""))
	EscapeScene.seed_next = int(r.data.get("seed", 0))
	EscapeScene.routes_open_next = r.data.get("routes_open", []) if r.data.get("routes_open") is Array else []
	LiveOps.track("escape_start", plan)
	start_escape.call()


## A practice breakout: everything works, nothing is sent.
func practice_escape() -> void:
	EscapeScene.route_next = str(plan.route)
	EscapeScene.approach_next = str(plan.approach)
	EscapeScene.bribe_next = str(plan.bribe)
	EscapeScene.world_next = ""
	EscapeScene.escape_id_next = ""
	LiveOps.track("escape_plan", plan)
	start_escape.call()


func serve() -> void:
	PrisonScene.minutes_next = int(sentence.get("minutes", 0))
	PrisonScene.left_next = float(sentence.get("remaining_s", 0))
	PrisonScene.world_next = world_id
	LiveOps.track("prison_serve", {"minutes": PrisonScene.minutes_next})
	start_scene.call()


func practice_stay() -> void:
	PrisonScene.minutes_next = 0
	PrisonScene.left_next = -1.0
	PrisonScene.world_next = ""
	start_scene.call()


func pay_fine() -> void:
	var r: Dictionary = await api.fine_pay(world_id)
	if not is_instance_valid(_message):
		return
	if r.ok:
		LiveOps.track("prison_fine", {"paid": int(r.data.get("paid", 0)) if r.data is Dictionary else 0})
		UiKit.set_message(_message, UiKit.t("Fine paid. You're free."), UiKit.OK)
		sentence = {"in_jail": false}
		_status.text = sentence_line(sentence)
		_show_actions()
	else:
		UiKit.set_message(_message, str(r.get("error", UiKit.t("The court can't be reached."))), UiKit.BAD)
