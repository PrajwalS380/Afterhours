class_name ChallengesScreen
extends Control
## Daily and weekly challenges (PRG-003, Agent B's B-22): 3 daily and 5 weekly goals from your matches, paid in
## soft coins. Never social goals. One swap a day and one a week for a challenge you haven't started.
## Emits `closed`, and `balance_changed(coins)` after a claim.

signal closed
signal balance_changed(coins: int)

var api = SocialApi.new()
var data := {}
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Challenges")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.challenges_get()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	data = r.data
	UiKit.set_message(_message, UiKit.t("Coins from challenges today: %d of %d") % [int(data.get("coins_today", 0)), int(data.get("coins_cap", 200))], UiKit.MUTED)
	_render()


## "Play 3 matches · 1 / 3" — for the lobby card too.
static func line(c: Dictionary) -> String:
	var t := "%s · %d / %d" % [str(c.get("title", "")), int(c.get("progress", 0)), int(c.get("target", 1))]
	if c.get("claimed", false):
		t += " · claimed"
	elif c.get("done", false):
		t += " · done!"
	return t


## Up to `limit` daily challenges for the lobby card, unfinished first.
static func summary_lines(d: Dictionary, limit := 3) -> Array:
	var list: Array = (d.get("daily", []) as Array).duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("claimed", false)) < int(b.get("claimed", false)))
	return list.slice(0, limit).map(func(c: Dictionary) -> String: return line(c))


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	var rerolls: Dictionary = data.get("rerolls", {}) if typeof(data.get("rerolls")) == TYPE_DICTIONARY else {}
	for period in ["daily", "weekly"]:
		_body.add_child(UiKit.section("Today" if period == "daily" else "This week"))
		for c in data.get(period, []):
			_body.add_child(_card(c, int(rerolls.get(period, 0)) > 0))


func _card(c: Dictionary, can_swap: bool) -> Control:
	var card := UiKit.card()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(UiKit.label(line(c), 20, UiKit.OK if c.get("done", false) else UiKit.TEXT))
	info.add_child(UiKit.label(UiKit.t("+%d coins") % int(c.get("coins", 0)), 16, UiKit.WARN))
	row.add_child(info)
	var id := str(c.get("id", ""))
	if c.get("done", false) and not c.get("claimed", false):
		row.add_child(UiKit.button("Claim", 19, func() -> void: await claim(id)))
	elif can_swap and int(c.get("progress", 0)) == 0 and not c.get("claimed", false):
		row.add_child(UiKit.button("Swap", 19, func() -> void: await reroll(id)))
	return card


# ---------------------------------------------------------------- actions (also called by tests)

func claim(id: String) -> void:
	var r: Dictionary = await api.challenge_claim(id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	balance_changed.emit(int(r.data.get("balance", 0)))
	await reload()
	UiKit.set_message(_message, UiKit.t("+%d coins") % int(r.data.get("added", 0)), UiKit.OK)


func reroll(id: String) -> void:
	var r: Dictionary = await api.challenge_reroll(id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	data = r.data
	_render()
