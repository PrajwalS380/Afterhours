class_name PlanningTableScreen
extends Control
## The crew HQ's planning table (DR-015, Stage A cut, D-1048): tonight's plan, the role call, and the plan editor.
##   Leader / officers: pin a plan (target, start time, roles, a note), replace or cancel it until 5 minutes before the
##   start, approve a member's suggestion, and close it after the start (worked / went wrong) for the post-plan card.
##   Members: answer the role call (the same card as the hideout phone) or suggest a plan for an officer to approve.
## Offline, the last plan seen is shown read-only (AC10). Emits `closed`, and `start_job(target)` at the start (AC6).

signal closed
signal start_job(target: String)

const CACHE_KEY := "crew_plan_cache"
const START_IN_MIN := [30, 60, 120, 240]
const ROLE_ORDER := ["scout", "carrier", "cover", "medic", "driver", "shooter"]

var api = SocialApi.new()
var data := {}                                   ## crew_plan_get reply
var offline := false
## The editor's draft.
var target := "clue_hunt"
var start_in := 60
var roles: Array = ["scout", "carrier", "cover"]
var note := ""
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Planning table")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.crew_plan_get()
	if not is_inside_tree():
		return
	offline = not r.ok
	if r.ok:
		data = r.data
		save_cache(data.get("plan") if data.get("plan") is Dictionary else {})
		UiKit.set_message(_message, "")
	else:
		data = {"plan": cached_plan()}
		UiKit.set_message(_message, r.error, UiKit.BAD)
	_render()


func is_officer() -> bool:
	return str(data.get("my_role", "")) in ["leader", "officer"]


func plan() -> Dictionary:
	return data.get("plan") if data.get("plan") is Dictionary else {}


# ---------------------------------------------------------------- actions (tests call these)

func draft() -> Dictionary:
	var slots := []
	for r in roles:
		slots.append({"role": r})
	return {"target": target, "start_at": int(Time.get_unix_time_from_system() * 1000.0) + start_in * 60000,
		"slots": slots, "note": note.strip_edges()}


func pin() -> void:
	var r: Dictionary
	if is_officer():
		r = await api.crew_plan_pin(draft())
	else:
		r = await api.crew_plan_suggest(draft())
	if _done(r, "Plan pinned. The crew will see it on their phones." if is_officer() else "Suggestion sent to the officers."):
		await reload()


func approve() -> void:
	if _done(await api.crew_plan_approve(), "Suggestion approved."):
		await reload()


func answer(what: String, slot_id := "") -> void:
	var r: Dictionary = await api.crew_plan_answer(what, slot_id)
	if _done(r):
		data["plan"] = r.data.get("plan", {})
		save_cache(plan())
		_render()


func cancel() -> void:
	if _done(await api.crew_plan_cancel(), "Plan called off. The crew has been told."):
		await reload()


func finish(outcome: String) -> void:
	if _done(await api.crew_plan_finish(outcome), "Saved to the crew's history."):
		await reload()


func _done(r: Dictionary, ok_text := "") -> bool:
	UiKit.set_message(_message, ok_text if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)
	return r.ok


# ---------------------------------------------------------------- offline copy (AC10)

static func save_cache(p: Dictionary) -> void:
	Settings.set_value("profile", CACHE_KEY, {"plan": p, "at": int(Time.get_unix_time_from_system())})


static func cached_plan() -> Dictionary:
	var c = Settings.get_value("profile", CACHE_KEY)
	return c.get("plan", {}) if c is Dictionary and c.get("plan") is Dictionary else {}


static func cached_at() -> int:
	var c = Settings.get_value("profile", CACHE_KEY)
	return int(c.get("at", 0)) if c is Dictionary else 0


# ---------------------------------------------------------------- screen

func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	var p := plan()
	var card := RoleCallCard.new(p)
	card.read_only = offline
	card.cached_at = cached_at()
	card.render()
	card.answered.connect(func(what: String, sid: String) -> void: await answer(what, sid))
	card.start_job.connect(func(t: String) -> void: start_job.emit(t))
	_body.add_child(card)
	if offline:
		return
	var live := not p.is_empty() and str(p.get("status", "")) == "pinned"
	if live and is_officer():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_body.add_child(row)
		var started := Time.get_unix_time_from_system() * 1000.0 >= float(p.get("start_at", 0))
		if started:
			row.add_child(_named(UiKit.button("It worked", 20, func() -> void: await finish("success")), "FinishSuccess"))
			row.add_child(_named(UiKit.button("It went wrong", 20, func() -> void: await finish("failed")), "FinishFailed"))
		elif not p.get("locked", false):
			row.add_child(_named(UiKit.button("Call it off", 20, func() -> void: await cancel()), "CancelPlan"))
	var sugg = data.get("suggestion")
	if sugg is Dictionary and is_officer():
		_body.add_child(UiKit.section("A member's suggestion"))
		var sc := RoleCallCard.new(sugg)
		sc.read_only = true
		sc.cached_at = 0
		sc.render()
		_body.add_child(sc)
		_body.add_child(_named(UiKit.button(UiKit.t("Approve %s's plan") % str(sugg.get("by", {}).get("username", "")), 20,
			func() -> void: await approve()), "ApproveSuggestion"))
	if str(data.get("my_role", "")) == "trial":
		_body.add_child(UiKit.label("You're on a trial: take a role for the job. Plans are made by members.", 18, UiKit.MUTED))
	elif not live or (is_officer() and not p.get("locked", false)):
		_body.add_child(_editor(live))
	var hist: Array = data.get("history", [])
	if not hist.is_empty():
		_body.add_child(UiKit.section("Recent plans"))
		for h in hist:
			if h is Dictionary:
				var res: Dictionary = h.get("result", {}) if h.get("result") is Dictionary else {}
				_body.add_child(UiKit.label("%s · %s" % [RoleCallCard.headline(h),
					UiKit.t("it worked") if res.get("outcome") == "success" else UiKit.t("it went wrong")], 17, UiKit.MUTED))


func _editor(replacing: bool) -> Control:
	var box := UiKit.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	box.add_child(col)
	var title := "Pin tonight's plan" if is_officer() else "Suggest a plan"
	if replacing:
		title = "Change the plan"
	col.add_child(UiKit.section(title))
	col.add_child(UiKit.label("Target", 18, UiKit.MUTED))
	var targets: Array = data.get("targets", ["clue_hunt", "last_call", "job"])
	col.add_child(UiKit.choice(targets, targets.map(func(t: String) -> String: return RoleCallCard.TARGET_NAMES.get(t, t)),
		target, func(v: String) -> void: target = v))
	col.add_child(UiKit.label("Starts in", 18, UiKit.MUTED))
	var mins: Array = START_IN_MIN.map(func(m: int) -> String: return str(m))
	col.add_child(UiKit.choice(mins, START_IN_MIN.map(func(m: int) -> String: return _span(m)), str(start_in),
		func(v: String) -> void: start_in = int(v)))
	col.add_child(UiKit.label("Roles (tap to add; tap a role in the list to remove it)", 18, UiKit.MUTED))
	var picks := HBoxContainer.new()
	picks.add_theme_constant_override("separation", 8)
	col.add_child(picks)
	for r in ROLE_ORDER:
		var role: String = r
		picks.add_child(_named(UiKit.button(RoleCallCard.ROLE_NAMES[role], 18, func() -> void:
			if roles.size() < 8:
				roles.append(role)
				_render()), "AddRole_" + role))
	var chosen := HBoxContainer.new()
	chosen.add_theme_constant_override("separation", 8)
	col.add_child(chosen)
	for i in roles.size():
		var at := i
		chosen.add_child(_named(UiKit.button("%s ✕" % UiKit.t(RoleCallCard.ROLE_NAMES.get(roles[i], "")), 18, func() -> void:
			roles.remove_at(at)
			_render()), "Role_%d" % i))
	var note_in := LineEdit.new()
	note_in.name = "Note"
	note_in.placeholder_text = UiKit.t("A note for the crew (up to 80 letters)")
	note_in.max_length = 80
	note_in.text = note
	note_in.custom_minimum_size = Vector2(0, 60)
	note_in.text_changed.connect(func(t: String) -> void: note = t)
	col.add_child(note_in)
	var go: Button = _named(UiKit.button("Pin the plan" if is_officer() else "Suggest it", 22, func() -> void: await pin()), "PinPlan")
	go.disabled = roles.is_empty()
	col.add_child(go)
	return box


static func _span(m: int) -> String:
	return UiKit.t("%d min") % m if m < 60 else UiKit.t("%d h") % (m / 60)


func _named(c: Control, id: String) -> Control:
	c.name = id
	return c
