class_name PoliceScreen
extends Control
## The phone's Police page (DR-058, D-1095, D-1096). Offline: the rules, the academy night and practice calls.
## In a World: the officer's card (police life, rank, academy, duty), the duty switch (needs the police life and the
## academy, AC2) and, on duty, the dispatch radio: calls from real crimes and from the city, most urgent first, never
## naming anyone (AC3). An academy passed offline is reported to the city here. Emits `closed`.

signal closed

const PoliceScene := preload("res://game/police/police_scene.gd")
const DevConnect := preload("res://game/core/dev_connect.gd")
const POLL_S := 2.0

var api = SocialApi.new()
var world_id := ""
var status := {}                          ## the server's police_status ({} offline)
var calls: Array = []
## Opens the police scene in a mode; tests replace it.
var start := func(mode: String) -> void:
	PoliceScene.mode_next = mode
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/police/police.tscn")
## Connects to a booked game server ({host, port, token, cert, ticket, mode}); "" when connected. Tests replace it.
var join_match := func(info: Dictionary) -> String:
	return await DevConnect.join(info)
var answer_wait_s := 30.0
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	var p := UiKit.page(UiKit.t("Police"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_message = UiKit.label("", 19, UiKit.MUTED)
	_message.name = "Message"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(_message)
	_render()
	await refresh()


## Reads the officer's status (and the radio when on duty) from the city; offline keeps the practice page.
func refresh() -> void:
	if world_id == "":
		return
	var r: Dictionary = await api.police_status(world_id)
	if not is_instance_valid(_body):
		return
	if not r.ok or not r.data is Dictionary:
		status = {}
		_render(UiKit.t("The city can't be reached: academy and practice calls only."))
		return
	status = r.data
	if not status.get("academy", false) and Settings.get_value("profile", "police_academy") == true:
		var a: Dictionary = await api.police_academy_pass(world_id)   # passed on this phone before: tell the city
		if not is_instance_valid(_body):
			return
		if a.ok:
			status.academy = true
			status.can_go_on_duty = status.get("life_active", false)
			status.why = "" if status.can_go_on_duty else "life"
	calls = []
	if status.get("on_duty", false):
		var c: Dictionary = await api.police_calls(world_id)
		if not is_instance_valid(_body):
			return
		if c.ok and c.data is Dictionary and c.data.get("calls") is Array:
			calls = c.data.calls
	_render()


func _render(note := "") -> void:
	for c in _body.get_children():
		if c != _message:
			c.queue_free()
	_message.text = note
	var passed: bool = Settings.get_value("profile", "police_academy") == true or status.get("academy", false) == true
	if not status.is_empty():
		var card := UiKit.card()
		card.name = "Officer"
		var col := VBoxContainer.new()
		card.add_child(col)
		for line in officer_lines(status):
			var l := UiKit.label(line, 18, UiKit.TEXT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(l)
		_body.add_child(card)
		var on: bool = status.get("on_duty", false)
		var duty := UiKit.button(UiKit.t("Go off duty") if on else UiKit.t("Go on duty"), 22, _toggle_duty)
		duty.name = "Duty"
		duty.disabled = not on and not status.get("can_go_on_duty", false)
		duty.custom_minimum_size = Vector2(0, 72)
		_body.add_child(duty)
		if on:
			_body.add_child(_radio())
	else:
		var st := UiKit.label(status_line(passed), 19, UiKit.OK if passed else UiKit.MUTED)
		st.name = "Status"
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(st)
	var rules := UiKit.card()
	var rc := VBoxContainer.new()
	rules.add_child(rc)
	rc.add_child(UiKit.label(UiKit.t("THE RULES"), 18, UiKit.WARN))
	for line in rule_lines():
		var l := UiKit.label(line, 17, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rc.add_child(l)
	_body.add_child(rules)
	var academy := UiKit.button(UiKit.t("Academy night (again)") if passed else UiKit.t("Academy night"), 22, func() -> void: start.call("academy"))
	academy.name = "Academy"
	academy.custom_minimum_size = Vector2(0, 72)
	_body.add_child(academy)
	var call_btn := UiKit.button(UiKit.t("Practice call: a robbery") if passed else UiKit.t("Practice call (pass the academy first)"), 22, func() -> void: start.call("call"))
	call_btn.name = "Call"
	call_btn.disabled = not passed
	call_btn.custom_minimum_size = Vector2(0, 72)
	_body.add_child(call_btn)
	var scene_btn := UiKit.button(UiKit.t("Practice crime scene"), 22, func() -> void: start.call("scene"))
	scene_btn.name = "PracticeScene"
	scene_btn.custom_minimum_size = Vector2(0, 72)
	_body.add_child(scene_btn)


func _radio() -> Control:
	var card := UiKit.card()
	card.name = "Radio"
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(UiKit.t("DISPATCH RADIO"), 18, UiKit.WARN))
	if calls.is_empty():
		col.add_child(UiKit.label(UiKit.t("Quiet night so far."), 17, UiKit.MUTED))
	var now := Time.get_unix_time_from_system() * 1000.0
	for c in calls:
		if not c is Dictionary:
			continue
		var pr := int(c.get("priority", 1))
		var l := UiKit.label(call_line(c, now), 17, UiKit.BAD if pr >= 3 else (UiKit.WARN if pr == 2 else UiKit.TEXT))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
		if c.get("scene", false) == true:
			var work := UiKit.button(UiKit.t("Work the scene"), 18, _work_scene.bind(str(c.get("id", ""))))
			work.name = "Scene_" + str(c.get("id", ""))
			col.add_child(work)
		else:
			var ans := UiKit.button(UiKit.t("Answer"), 18, _answer.bind(str(c.get("id", ""))))
			ans.name = "Answer_" + str(c.get("id", ""))
			col.add_child(ans)
	col.add_child(UiKit.button(UiKit.t("Listen again"), 18, refresh))
	return card


## Takes the scene from the city (only ids and types arrive) and opens it.
func _work_scene(id: String) -> void:
	var r: Dictionary = await api.crime_scene_open(world_id, id)
	if not is_instance_valid(_body):
		return
	if not r.ok or not r.data is Dictionary or not r.data.get("items") is Array:
		UiKit.set_message(_message, str(r.get("error", UiKit.t("The city can't be reached."))), UiKit.BAD)
		return
	PoliceScene.scene_items_next = r.data.items
	PoliceScene.scene_token_next = str(r.data.get("token", ""))
	PoliceScene.scene_world_next = world_id
	start.call("scene")


## Books (or joins) the call's game server and opens the police scene online once connected. Busy servers: waits up
## to `answer_wait_s`, then says so.
func _answer(id: String) -> void:
	var since := Time.get_ticks_msec()
	while is_instance_valid(_body):
		var r: Dictionary = await api.police_answer(world_id, id)
		if not is_instance_valid(_body):
			return
		if not r.ok:
			UiKit.set_message(_message, str(r.get("error", UiKit.t("The city can't be reached."))), UiKit.BAD)
			return
		var info: Dictionary = r.data.get("match", {}) if r.data is Dictionary and r.data.get("match") is Dictionary else {}
		if not info.is_empty():
			UiKit.set_message(_message, UiKit.t("Connecting to the city…"), UiKit.MUTED)
			var problem: String = await join_match.call(info)
			if not is_instance_valid(_body):
				return
			if problem != "":
				UiKit.set_message(_message, problem, UiKit.BAD)
				return
			PoliceScene.online_next = true
			LiveOps.track("police_answer", {"call": id})
			start.call("call")
			return
		if not r.data.get("queued", false) or (Time.get_ticks_msec() - since) / 1000.0 >= answer_wait_s:
			break
		UiKit.set_message(_message, UiKit.t("Finding a free city server… %d s") % int((Time.get_ticks_msec() - since) / 1000.0), UiKit.MUTED)
		await get_tree().create_timer(POLL_S).timeout
	if is_instance_valid(_message):
		UiKit.set_message(_message, UiKit.t("No city server is free right now. Try again in a minute."), UiKit.WARN)


func _toggle_duty() -> void:
	var r: Dictionary = await api.police_duty_set(world_id, not status.get("on_duty", false))
	if not is_instance_valid(_body):
		return
	if not r.ok:
		UiKit.set_message(_message, str(r.get("error", "")), UiKit.BAD)
		return
	await refresh()


## (also used by tests)
static func status_line(passed: bool) -> String:
	if passed:
		return UiKit.t("Academy: passed. Practice calls are open.")
	return UiKit.t("Academy: not yet. Every officer passes it once before going on a call.")


## The officer's card from police_status (also used by tests).
static func officer_lines(s: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.append(UiKit.t("Rank %d: %s") % [int(s.get("rank", 1)), str(s.get("title", ""))])
	out.append(UiKit.t("Academy: passed") if s.get("academy", false) else UiKit.t("Academy: not yet"))
	if s.get("on_duty", false):
		out.append(UiKit.t("On duty: the radio is on."))
	elif str(s.get("why", "")) == "badge":
		out.append(UiKit.t("Your badge was taken after three violations."))
	elif str(s.get("why", "")) == "life":
		out.append(UiKit.t("Make police your active life to go on duty."))
	elif str(s.get("why", "")) == "academy":
		out.append(UiKit.t("Pass the academy night to go on duty."))
	else:
		out.append(UiKit.t("Off duty."))
	return out


## One radio call: "URGENT · Robbery · Market · 4 min ago" (also used by tests).
static func call_line(c: Dictionary, now_ms: float) -> String:
	var parts: Array[String] = []
	if int(c.get("priority", 1)) >= 3:
		parts.append(UiKit.t("URGENT"))
	parts.append(kind_name(str(c.get("kind", ""))))
	parts.append(district_name(str(c.get("district", ""))))
	var mins := maxi(0, int((now_ms - float(c.get("at", now_ms))) / 60000.0))
	parts.append(UiKit.t("just now") if mins == 0 else UiKit.t("%d min ago") % mins)
	return " · ".join(parts)


static func kind_name(kind: String) -> String:
	match kind:
		"robbery": return UiKit.t("Robbery")
		"heist": return UiKit.t("Heist alarm")
		"escape": return UiKit.t("Escape")
		"assault_police": return UiKit.t("Officer attacked")
		"outlaw_race", "street_race": return UiKit.t("Street race")
		"break_in": return UiKit.t("Break-in")
		"fight": return UiKit.t("Fight")
	return UiKit.t("Disturbance")


static func district_name(id: String) -> String:
	match id:
		"docks": return UiKit.t("Docks")
		"harbour": return UiKit.t("Harbour")
		"market": return UiKit.t("Market")
		"old_port": return UiKit.t("Old Port")
		"glass_towers": return UiKit.t("Glass Towers")
	return UiKit.t("somewhere in the city")


static func rule_lines() -> Array[String]:
	return [UiKit.t("Cuff only someone who is down, stunned or has their hands up."),
		UiKit.t("Never fire at someone with their hands up or in cuffs: it is a violation."),
		UiKit.t("Three violations and your badge is taken."),
		UiKit.t("Bring cuffed suspects to the van to book them.")]
