class_name MatchHistoryScreen
extends Control
## Match history (PRG-008, Agent B's B-8): my recent matches, or someone else's if their privacy allows.
## Placement, extraction, eliminations, revives, Cash, XP and teammates (tap a name → player card). Emits `closed`.

signal closed

var api = SocialApi.new()
var user_id := ""                    ## "" = mine
var matches: Array = []
var more := false
var _list: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Match history")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	p.body.add_child(_list)
	await load_page()


func load_page(before := "") -> void:
	var r: Dictionary = await api.match_history(user_id, before)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	matches = (matches if before != "" else []) + (r.data.get("matches", []) as Array)
	more = bool(r.data.get("more", false))
	_render()


func _render() -> void:
	for c in _list.get_children():
		c.queue_free()
	UiKit.set_message(_message, "No online matches yet." if matches.is_empty() else "")
	for m in matches:
		_list.add_child(_row(m))
	if more:
		_list.add_child(UiKit.button("Older matches", 19, func() -> void: await load_page(str(matches.back().match_id))))


## The headline of one match, e.g. "#2 of 6 · Extracted · 3 elims · 1 revive · $4,200 · +700 XP".
static func summary(m: Dictionary) -> String:
	var parts := ["#%d of %d" % [int(m.get("placement", 0)), int(m.get("teams", 0))],
		"Extracted" if m.get("extracted", false) else "Didn't make it out"]
	parts.append("%d elim%s" % [int(m.get("eliminations", 0)), "" if int(m.get("eliminations", 0)) == 1 else "s"])
	if int(m.get("revives", 0)) > 0:
		parts.append("%d revive%s" % [int(m.revives), "" if int(m.revives) == 1 else "s"])
	if int(m.get("cash", 0)) > 0:
		parts.append("$%d" % int(m.cash))
	parts.append("+%d XP" % int(m.get("xp", 0)))
	return " · ".join(parts)


func _row(m: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(summary(m), 21, UiKit.OK if m.get("extracted", false) else UiKit.TEXT))
	var mates: Array = m.get("teammates", [])
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.add_child(UiKit.label(UiKit.t("%s · with:") % ConnectionsScreen._ago(int(m.get("at", 0))), 16, UiKit.MUTED))
	if mates.is_empty():
		line.add_child(UiKit.label("a bot partner", 16, UiKit.MUTED))
	for t in mates:
		var uid := str(t.get("user_id", ""))
		line.add_child(UiKit.name_button(str(t.get("username", "?")), 17, func() -> void: open_card(uid)))
	col.add_child(line)
	return card


func open_card(uid: String) -> PlayerCard:
	var card := PlayerCard.new()
	card.api = api
	card.user_id = uid
	add_child(card)
	card.closed.connect(card.queue_free)
	card.chat_requested.connect(func(_u: String, _n: String) -> void: card.queue_free())
	return card
