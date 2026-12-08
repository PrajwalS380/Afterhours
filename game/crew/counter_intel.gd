class_name CounterIntelScreen
extends Control
## Counter-intelligence at the planning table (DR-064, D-1123), for leaders and officers: the leaks the crew suffered
## and what each reveals (a trace names the Insider; a marked plan or a canary names the one member who saw that
## version; otherwise only the detail), who opened the plan board and when, each member's trust, marked plans and
## canaries (limited a week, AC5), and the accusation vote (DR-066: at least two pieces of evidence).
## Emits `closed`.

signal closed

var api = SocialApi.new()
var world_id := ""
var board := {}                          ## insider_board's answer
var accusation := {}                     ## accuse_get's open accusation ({} = none)
var members: Array = []                  ## [{user_id, username}] for canaries and accusations
var suspect := ""                        ## picked for an accusation
var evidence: Array[String] = []
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Counter-intel"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label(UiKit.t("Loading…"), 18, UiKit.MUTED)
	_message.name = "Message"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	await reload()


func reload() -> void:
	var r: Dictionary = await api.insider_board(world_id)
	if not is_inside_tree():
		return
	if not r.ok or not r.data is Dictionary:
		UiKit.set_message(_message, str(r.get("error", UiKit.t("No signal."))), UiKit.BAD)
		return
	board = r.data
	members = []
	for t in board.get("trust", []):
		if t.get("user") is Dictionary:
			members.append(t.user)
	var a: Dictionary = await api.accuse_get(world_id)
	if not is_inside_tree():
		return
	accusation = a.data.get("accusation", {}) if a.ok and a.data is Dictionary and a.data.get("accusation") is Dictionary else {}
	UiKit.set_message(_message, "")
	_render()


## One leak in words (also used by tests).
static func leak_line(l: Dictionary) -> String:
	var what := UiKit.t("the plan") if str(l.get("kind", "")) == "plan" else (UiKit.t("the war target") if str(l.get("kind", "")) == "war_target" else UiKit.t("a job"))
	var line := UiKit.t("Leaked: %s.") % what
	var meet = l.get("meet")
	if meet is Dictionary:
		line += " " + UiKit.t("They knew the meeting point: %s, %d min before.") % [str(meet.get("place", "")), int(meet.get("minutes_before", 0))]
	var src = l.get("source")
	var name := str(src.get("username", "")) if src is Dictionary else ""
	match str(l.get("how", "")):
		"trace": line += " " + UiKit.t("A trace leads to %s.") % name
		"marked_plan": line += " " + UiKit.t("That version of the plan was shown only to %s.") % name
		"canary": line += " " + UiKit.t("The fake plan was shown only to %s.") % name
		_: line += " " + UiKit.t("No trace. Compare meeting points with your crew.")
	return line


func _person_id(p) -> String:
	return str(p.get("user_id", p.get("id", ""))) if p is Dictionary else ""


func _render() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	if not accusation.is_empty():
		_body.add_child(AccusationCard.build(self, accusation))
	_body.add_child(UiKit.section(UiKit.t("Leaks")))
	var leaks: Array = board.get("leaks", [])
	if leaks.is_empty():
		_body.add_child(UiKit.label(UiKit.t("No leaks so far."), 17, UiKit.MUTED))
	for i in leaks.size():
		var l := UiKit.label(leak_line(leaks[i]), 17, UiKit.TEXT)
		l.name = "Leak_%d" % i
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(l)
	_body.add_child(UiKit.section(UiKit.t("Traps")))
	var mark := UiKit.button(UiKit.t("Mark tonight's plan (%d left this week)") % int(board.get("marks_left_week", 0)), 18, func() -> void: await mark_plan())
	mark.name = "MarkPlan"
	mark.disabled = int(board.get("marks_left_week", 0)) <= 0
	_body.add_child(mark)
	_body.add_child(UiKit.label(UiKit.t("Each member then sees a different meeting point. Nobody can tell."), 16, UiKit.MUTED))
	_body.add_child(UiKit.label(UiKit.t("Show one suspect a fake plan (%d left this week):") % int(board.get("canaries_left_week", 0)), 17, UiKit.TEXT))
	var row := HFlowContainer.new()
	for m in members:
		var id := _person_id(m)
		var b := UiKit.button(str(m.get("username", "")), 17, func() -> void: await canary(id))
		b.name = "Canary_" + str(m.get("username", ""))
		b.disabled = int(board.get("canaries_left_week", 0)) <= 0
		row.add_child(b)
	_body.add_child(row)
	_body.add_child(UiKit.section(UiKit.t("Who opened the plan board")))
	for v in (board.get("views", []) as Array).slice(-8):
		var who = v.get("user")
		_body.add_child(UiKit.label("%s · %s" % [str(who.get("username", "?")) if who is Dictionary else "?", _ago(int(v.get("at", 0)))], 16, UiKit.MUTED))
	_body.add_child(UiKit.section(UiKit.t("Trust")))
	for t in board.get("trust", []):
		var who = t.get("user")
		_body.add_child(UiKit.label("%s · %d" % [str(who.get("username", "?")) if who is Dictionary else "?", int(t.get("trust", 0))], 16, UiKit.TEXT))
	if accusation.is_empty():
		_body.add_child(_accuse_form())


func _accuse_form() -> Control:
	var box := VBoxContainer.new()
	box.name = "AccuseForm"
	box.add_child(UiKit.section(UiKit.t("Accuse a member")))
	box.add_child(_wrap(UiKit.label(UiKit.t("You need at least two pieces of evidence. If the crew votes not guilty, they get an apology and the crew loses trust."), 16, UiKit.MUTED)))
	var row := HFlowContainer.new()
	for m in members:
		var id := _person_id(m)
		var b := UiKit.button(("● " if id == suspect else "") + str(m.get("username", "")), 17, func() -> void:
			suspect = id
			evidence.clear()
			_render())
		b.name = "Suspect_" + str(m.get("username", ""))
		row.add_child(b)
	box.add_child(row)
	if suspect == "":
		return box
	for item in evidence_options(board, suspect):
		var key: String = item[0]
		var cb := CheckBox.new()
		cb.text = item[1]
		cb.name = "Evidence_" + key.replace(":", "_")
		cb.button_pressed = evidence.has(key)
		cb.toggled.connect(func(on: bool) -> void:
			if on and not evidence.has(key):
				evidence.append(key)
			elif not on:
				evidence.erase(key))
		box.add_child(cb)
	var go := UiKit.button(UiKit.t("Put it to a vote"), 20, func() -> void: await accuse())
	go.name = "Accuse"
	box.add_child(go)
	return box


## Evidence that can be used against `who`: every leak, and their own plan-board visits (also used by tests).
static func evidence_options(b: Dictionary, who: String) -> Array:
	var out: Array = []
	for l in b.get("leaks", []):
		out.append([str(l.get("id", "")), leak_line(l)])
	for v in b.get("views", []):
		var u = v.get("user")
		if u is Dictionary and str(u.get("user_id", u.get("id", ""))) == who:
			out.append(["view:%d" % int(v.get("at", 0)), UiKit.t("Opened the plan board %s") % _ago(int(v.get("at", 0)))])
	return out


static func _ago(at_ms: int) -> String:
	var mins := int((Time.get_unix_time_from_system() * 1000.0 - at_ms) / 60000.0)
	if mins < 60:
		return UiKit.t("%d min ago") % maxi(0, mins)
	return UiKit.t("%d h ago") % (mins / 60)


func mark_plan() -> void:
	var r: Dictionary = await api.insider_mark_plan(world_id)
	_result(r, UiKit.t("Tonight's plan is marked."))


func canary(id: String) -> void:
	var r: Dictionary = await api.insider_canary(world_id, id)
	_result(r, UiKit.t("They'll see a fake plan. Watch what happens."))


func accuse() -> void:
	var r: Dictionary = await api.accuse_open(world_id, suspect, evidence)
	_result(r, UiKit.t("The vote is open for 24 hours."))


func vote(v: String) -> void:
	_result(await api.accuse_vote(world_id, v), UiKit.t("Vote counted."))


func statement(text: String) -> void:
	_result(await api.accuse_statement(world_id, text), UiKit.t("Your statement is with the crew."))


func close_vote() -> void:
	_result(await api.accuse_result(world_id), "")


func _result(r: Dictionary, ok_text: String) -> void:
	if not is_inside_tree():
		return
	UiKit.set_message(_message, ok_text if r.ok else str(r.get("error", "")), UiKit.OK if r.ok else UiKit.BAD)
	if r.ok:
		suspect = ""
		evidence.clear()
		await reload()


func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
