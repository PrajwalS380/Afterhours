class_name RoleCallCard
extends PanelContainer
## Tonight's plan as one card (DR-015, D-1048): the target, the start time, who has which role and what the crew still
## needs. "I'm in" takes the first open role in one tap (the phone opens on this card, so it's ≤ 2 taps, AC4); "Can't
## tonight" and the role buttons (swap) are one tap each. Offline it is read-only and says when it was last updated (AC10).
## Emits `answered(answer, slot_id)` and, once the start time comes, `start_job(target)` (AC6).

signal answered(answer: String, slot_id: String)
signal start_job(target: String)

const TARGET_NAMES := {"clue_hunt": "Clue Hunt", "last_call": "LAST CALL", "job": "The Glass Towers job"}
const ROLE_NAMES := {"scout": "Scout", "carrier": "Carrier", "cover": "Cover", "medic": "Medic", "driver": "Driver",
	"shooter": "Shooter"}

var plan := {}
var read_only := false
var cached_at := 0                       ## unix seconds of the offline copy (read-only card)
var compact := false                     ## the phone's version: no per-role list, just the ask and two buttons
var _col: VBoxContainer


func _init(p := {}, is_compact := false) -> void:
	plan = p
	compact = is_compact
	name = "RoleCallCard"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.07, 0.05, 0.97)    # warm, like paper under a bulb
	style.border_color = Color("ffb03d")
	style.set_border_width_all(0)
	style.border_width_left = 6
	style.set_corner_radius_all(14)
	style.set_content_margin_all(16)
	add_theme_stylebox_override("panel", style)
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 8)
	add_child(_col)
	render()


func set_plan(p: Dictionary) -> void:
	plan = p
	render()


func render() -> void:
	for c in _col.get_children():
		_col.remove_child(c)              # gone at once (a button may still be inside its own press)
		c.queue_free()
	if plan.is_empty():
		_col.add_child(UiKit.label("No plan for tonight yet.", 19, UiKit.MUTED))
		return
	var done := str(plan.get("status", "")) == "done"
	var head := UiKit.label(headline(plan), 23, UiKit.WARN)
	head.name = "Headline"
	_col.add_child(head)
	if str(plan.get("note", "")) != "":
		_col.add_child(UiKit.label("“%s”" % plan.note, 18, UiKit.TEXT))
	if done:
		var res: Dictionary = plan.get("result", {}) if plan.get("result") is Dictionary else {}
		_col.add_child(UiKit.label(UiKit.t("Job done: %s") % UiKit.t("it worked") if res.get("outcome") == "success"
			else UiKit.t("Job done: %s") % UiKit.t("it went wrong"), 20, UiKit.OK if res.get("outcome") == "success" else UiKit.BAD))
		if str(res.get("summary", "")) != "":
			_col.add_child(UiKit.label(str(res.summary), 18, UiKit.TEXT))
	var need := needs(plan)
	if not done and str(plan.get("my_slot", "")) == "" and need != "":
		var ask := UiKit.label(UiKit.t("The crew needs you: %s") % UiKit.t(ROLE_NAMES.get(need, need)), 21, UiKit.TEXT)
		ask.name = "Ask"
		_col.add_child(ask)
	elif str(plan.get("my_slot", "")) != "":
		_col.add_child(UiKit.label(UiKit.t("You're in as %s.") % UiKit.t(ROLE_NAMES.get(my_role(plan), "")), 20, UiKit.OK))
	elif plan.get("i_cant", false):
		_col.add_child(UiKit.label("You said you can't make it tonight.", 19, UiKit.MUTED))
	if not compact or done:
		for s in plan.get("slots", []):
			_col.add_child(_slot_row(s, done))
	if read_only:
		var when := Time.get_datetime_string_from_unix_time(cached_at + _bias_s(), true).substr(11, 5) if cached_at > 0 else "?"
		_col.add_child(UiKit.label(UiKit.t("No signal: last updated %s.") % when, 17, UiKit.MUTED))
		return
	if done:
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_col.add_child(row)
	if str(plan.get("my_slot", "")) == "" and need != "":
		var take_id := first_open(plan)
		row.add_child(_btn("I'm in", "ImIn", func() -> void: answered.emit("in", take_id)))
	if not plan.get("i_cant", false):
		row.add_child(_btn("Can't tonight", "CantTonight", func() -> void: answered.emit("cant", "")))
	if plan.get("locked", false) or Time.get_unix_time_from_system() * 1000.0 >= float(plan.get("start_at", 0)) - 60000.0:
		var go := _btn("Start the job", "StartJob", func() -> void: start_job.emit(str(plan.get("target", ""))))
		go.add_theme_color_override("font_color", UiKit.OK)
		row.add_child(go)


## "Tonight: Clue Hunt at 22:30 · 2 of 3 roles"
static func headline(p: Dictionary) -> String:
	var slots: Array = p.get("slots", [])
	return UiKit.t("Tonight: %s at %s · %d of %d roles") % [UiKit.t(TARGET_NAMES.get(str(p.get("target", "")), "a job")),
		clock(int(p.get("start_at", 0))), int(p.get("filled", 0)), slots.size()]


## The role the crew still needs (the first open slot), or "".
static func needs(p: Dictionary) -> String:
	for s in p.get("slots", []):
		if s.get("user") == null:
			return str(s.get("role", ""))
	return ""


static func first_open(p: Dictionary) -> String:
	for s in p.get("slots", []):
		if s.get("user") == null:
			return str(s.get("id", ""))
	return ""


static func my_role(p: Dictionary) -> String:
	for s in p.get("slots", []):
		if s.get("mine", false):
			return str(s.get("role", ""))
	return ""


## Local wall-clock time of a server time in milliseconds.
static func clock(ms: int) -> String:
	if ms <= 0:
		return "--:--"
	return Time.get_datetime_string_from_unix_time(int(ms / 1000) + _bias_s(), true).substr(11, 5)


static func _bias_s() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60


func _slot_row(s: Dictionary, done: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var role := UiKit.label(UiKit.t(ROLE_NAMES.get(str(s.get("role", "")), "Role")), 19, UiKit.CYAN)
	role.custom_minimum_size = Vector2(130, 0)
	row.add_child(role)
	var who: String = UiKit.t("open")
	var color := UiKit.MUTED
	if s.get("user") is Dictionary:
		who = str(s.user.get("username", ""))
		color = UiKit.OK if s.get("mine", false) else UiKit.TEXT
	var l := UiKit.label(who + (" · " + str(s.note) if str(s.get("note", "")) != "" else ""), 19, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if not read_only and not done and s.get("user") == null:
		var sid := str(s.get("id", ""))
		row.add_child(_btn("Take", "Take_" + sid, func() -> void: answered.emit("in", sid)))
	elif not read_only and not done and s.get("mine", false):
		row.add_child(_btn("Leave", "Leave", func() -> void: answered.emit("out", "")))
	return row


func _btn(text: String, id: String, on_press: Callable) -> Button:
	var b := UiKit.button(text, 20, on_press)
	b.name = id
	b.custom_minimum_size = Vector2(150, 60)
	return b
