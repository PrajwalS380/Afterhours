class_name ModToolsScreen
extends Control
## Moderator tools (SAF-009/010/011, Agent B's B-11). Only works for accounts on the server's admin list — anyone
## else just sees the server's "admins only" answer. REPORTS: urgent first (under-18 reports), then oldest; each can
## be closed as "No action", or acted on with a warning or a restriction (which also closes it). APPEALS: uphold or
## overturn. Every action is in the server's audit log. Emits `closed`.

signal closed

enum Tab { REPORTS, APPEALS }

const BANS := [["chat", 7, "Chat 7 days"], ["connections", 30, "Connections 30 days"], ["dating", 30, "Dating 30 days"],
	["all", 0, "Whole account (permanent)"]]

var api = SocialApi.new()
var tab := Tab.REPORTS
var reports: Array = []
var appeals: Array = []
var _body: VBoxContainer
var _message: Label
var _status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Moderator tools")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_status = UiKit.label("", 18, UiKit.CYAN)
	p.body.add_child(_status)
	p.body.add_child(UiKit.choice(["reports", "appeals"], ["Reports", "Appeals"], "reports", func(v: String) -> void:
		tab = Tab.REPORTS if v == "reports" else Tab.APPEALS
		await reload()))
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var st: Dictionary = await api.ops_status()
	if st.ok and is_instance_valid(_status):
		_status.text = status_line(st.data)
	var r: Dictionary
	if tab == Tab.REPORTS:
		r = await api.mod_reports_list()
	else:
		r = await api.mod_appeals_list()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	if tab == Tab.REPORTS:
		reports = r.data.get("reports", [])
	else:
		appeals = r.data.get("appeals", [])
	UiKit.set_message(_message, "")
	_render()


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	var rows := reports if tab == Tab.REPORTS else appeals
	if rows.is_empty():
		_body.add_child(UiKit.label("Nothing waiting.", 19, UiKit.OK))
	for row in rows:
		_body.add_child(_report_card(row) if tab == Tab.REPORTS else _appeal_card(row))


## "Servers: 2 up · 1 in a match · 4 players · 0 waiting"
static func status_line(d: Dictionary) -> String:
	var q: Dictionary = d.get("queue", {})
	return "Servers: %d up · %d in a match · %d player%s · %d waiting" % [int(d.get("up", 0)), int(d.get("in_match", 0)),
		int(d.get("players", 0)), "" if int(d.get("players", 0)) == 1 else "s", int(q.get("players", 0))]


## "URGENT · Under 18 · nova reported moth · 'said they're 15'"
static func report_line(r: Dictionary) -> String:
	var parts := []
	if str(r.get("priority", "")) == "urgent":
		parts.append("URGENT")
	parts.append(str(ReportDialog.LABELS.get(str(r.get("category", "")), str(r.get("category", "")))))
	parts.append("%s reported %s" % [_who(r, "reporter"), _who(r, "target")])
	if str(r.get("note", "")) != "":
		parts.append("“%s”" % str(r.note))
	return " · ".join(parts)


static func _who(r: Dictionary, field: String) -> String:
	var name := str(r.get(field + "_name", ""))
	return name if name != "" else "(deleted) " + str(r.get(field, "")).left(8)


func _report_card(r: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(report_line(r), 19, UiKit.BAD if str(r.get("priority", "")) == "urgent" else UiKit.TEXT))
	var id := str(r.get("id", ""))
	var target := str(r.get("target", ""))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	col.add_child(row)
	row.add_child(UiKit.button("No action", 17, func() -> void: await resolve(id, "no_action")))
	row.add_child(UiKit.button("Warn", 17, func() -> void: await warn(id, target, str(r.get("category", "")))))
	for b in BANS:
		var ban: Array = b
		row.add_child(UiKit.button(ban[2], 17, func() -> void: await restrict(id, target, ban[0], ban[1], str(r.get("category", "")))))
	return card


func _appeal_card(a: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(UiKit.t("Appeal against a %s restriction: “%s”") % [str(a.get("feature", "")), str(a.get("text", ""))], 19, UiKit.TEXT))
	var id := str(a.get("id", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(UiKit.button("Keep restriction", 17, func() -> void: await decide(id, "uphold")))
	row.add_child(UiKit.button("Lift it", 17, func() -> void: await decide(id, "overturn")))
	return card


func _done(r: Dictionary, ok_text: String) -> bool:
	UiKit.set_message(_message, ok_text if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)
	return r.ok


func resolve(report_id: String, outcome: String) -> void:
	if await _done(await api.mod_report_resolve(report_id, outcome), "Closed."):
		await reload()


func warn(report_id: String, user_id: String, reason: String) -> void:
	if await _done(await api.mod_warn(user_id, reason), "Warned."):
		await resolve(report_id, "action_taken")


func restrict(report_id: String, user_id: String, feature: String, days: int, reason: String) -> void:
	if await _done(await api.mod_ban(user_id, feature, days, reason, report_id), "Restricted."):
		await resolve(report_id, "action_taken")


func decide(appeal_id: String, decision: String) -> void:
	if await _done(await api.mod_appeal_decide(appeal_id, decision), "Decided."):
		await reload()
