class_name DatesScreen
extends Control
## Dates (DATE-001/003/004, Agent B's B-14): date invites you got (Accept / No thanks — declining is silent),
## your upcoming dates, and the date itself. Until the Date Night rooftop scene arrives (Stage 3), a date opens as
## a "date room" with conversation cards. **End date** is always on screen: either person ends it instantly, no
## reason needed, no penalty — with optional "and block" / "and report" (DATE-003). Emits `closed`.

signal closed

const SPOT_NAMES := {"rooftop": "Rooftop", "night_market": "Night market", "bonfire": "Bonfire",
	"ferris_wheel": "Ferris wheel", "drive": "Night drive", "cinema": "Cinema"}
const CARD_TYPES := {"this_or_that": "This or that", "question": "Question", "two_truths": "Two truths and a lie",
	"would_you_rather": "Would you rather"}

var api = SocialApi.new()
var invites: Array = []
var dates: Array = []
var current := {}                    ## the date being shown in the date room ({} = list)
var cards: Array = []
var card_index := 0
var _body: VBoxContainer
var _message: Label
var _end_bar: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Dates")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void:
		if current.is_empty():
			closed.emit()
		else:
			current = {}
			_render())
	# Always-visible End date controls while in a date (top of the page, never scrolled away).
	_end_bar = HBoxContainer.new()
	_end_bar.add_theme_constant_override("separation", 8)
	(p.column as VBoxContainer).add_child(_end_bar)
	(p.column as VBoxContainer).move_child(_end_bar, 1)
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.date_list()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	invites = r.data.get("invites", [])
	dates = r.data.get("dates", [])
	UiKit.set_message(_message, "")
	_render()


## "now", "today 21:00" or "3/12 21:00" in the phone's own time zone.
static func when_text(at_ms: int, now_ms: int, bias_min := 0) -> String:
	if at_ms <= now_ms + 60000:
		return "now"
	var d := Time.get_datetime_dict_from_unix_time(at_ms / 1000 + bias_min * 60)
	var today := Time.get_datetime_dict_from_unix_time(now_ms / 1000 + bias_min * 60)
	var day := "today" if d.day == today.day and d.month == today.month else "%d/%d" % [d.day, d.month]
	return "%s %02d:%02d" % [day, d.hour, d.minute]


## The next 9 PM on the phone's clock, in ms (for "Tonight 9 PM" invites).
static func next_evening_ms(now_ms: int, bias_min := 0) -> int:
	var local_s := now_ms / 1000 + bias_min * 60
	var day_start := local_s - posmod(local_s, 86400)
	var nine := day_start + 21 * 3600
	if nine <= local_s + 600:
		nine += 86400
	return (nine - bias_min * 60) * 1000


static func _bias() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0))


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	for c in _end_bar.get_children():
		c.queue_free()
	if not current.is_empty():
		_render_room()
		return
	var now := int(Time.get_unix_time_from_system() * 1000)
	_body.add_child(UiKit.section("Invites"))
	if invites.is_empty():
		_body.add_child(UiKit.label("No date invites right now.", 18, UiKit.MUTED))
	for inv in invites:
		var id := str(inv.get("invite_id", ""))
		var row := _row("%s invited you: %s, %s" % [str(inv.get("from", {}).get("username", "?")),
			SPOT_NAMES.get(str(inv.get("spot", "")), "a date"), when_text(int(inv.get("at", 0)), now, _bias())])
		row.add_child(UiKit.button("Accept", 18, func() -> void: await respond(id, true)))
		row.add_child(UiKit.button("No thanks", 18, func() -> void: await respond(id, false)))
	_body.add_child(UiKit.section("Your dates"))
	var upcoming := dates.filter(func(d: Dictionary) -> bool: return str(d.get("status", "")) == "scheduled")
	if upcoming.is_empty():
		_body.add_child(UiKit.label("Invite a connection from their player card (you both need Trust Level 2 and some chemistry).", 18, UiKit.MUTED))
	for d in upcoming:
		var date: Dictionary = d
		var row := _row("%s · %s · %s" % [str(d.get("with", {}).get("username", "?")),
			SPOT_NAMES.get(str(d.get("spot", "")), "Date"), when_text(int(d.get("at", 0)), now, _bias())])
		row.add_child(UiKit.button("Open", 18, func() -> void: await open_date(date)))


func _row(text: String) -> HBoxContainer:
	var card := UiKit.card()
	_body.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var l := UiKit.label(text, 20, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


func respond(invite_id: String, accept: bool) -> void:
	var r: Dictionary = await api.date_respond(invite_id, accept)
	UiKit.set_message(_message, ("It's a date!" if accept else "") if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)
	await reload()


func open_date(d: Dictionary) -> void:
	current = d
	card_index = 0
	var r: Dictionary = await api.date_prompts(str(d.get("date_id", "")))
	cards = r.data.get("cards", []) if r.ok else []
	_render()


# ---------------------------------------------------------------- the date room

func _render_room() -> void:
	var who := str(current.get("with", {}).get("username", "?"))
	var end := UiKit.button("End date", 20, func() -> void: await end_date())
	end.add_theme_color_override("font_color", UiKit.BAD)
	_end_bar.add_child(end)
	_end_bar.add_child(UiKit.button("End & block", 18, func() -> void: await end_date({}, true)))
	_end_bar.add_child(UiKit.button("End & report", 18, func() -> void: _show_report_choices()))
	var unsafe := UnsafeButton.new(api, str(current.get("with", {}).get("user_id", "")), "date")   # B-36
	unsafe.done.connect(func(_r: Dictionary) -> void:
		current = {})
	_end_bar.add_child(unsafe)
	_body.add_child(UiKit.label(UiKit.t("On a date with %s") % who, 28, UiKit.NEON))
	_body.add_child(UiKit.label("The rooftop scene comes in a later update. For now, take turns with these cards in your chat. You can end the date any time — no reason needed.", 17, UiKit.MUTED))
	if cards.is_empty():
		_body.add_child(UiKit.label("No cards right now.", 18, UiKit.MUTED))
		return
	var c: Dictionary = cards[card_index % cards.size()]
	var card := UiKit.card()
	_body.add_child(card)
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(str(CARD_TYPES.get(str(c.get("type", "")), "Card")), 17, UiKit.CYAN))
	col.add_child(UiKit.label(str(c.get("text", "")), 26, UiKit.TEXT))
	_body.add_child(UiKit.button(UiKit.t("Next card (%d/%d)") % [card_index % cards.size() + 1, cards.size()], 20, func() -> void:
		card_index += 1
		_render()))


func _show_report_choices() -> void:
	for c in _body.get_children():
		c.queue_free()
	_body.add_child(UiKit.label("What happened? The date ends right away, and they won't be told who reported.", 20, UiKit.TEXT))
	for key in ReportDialog.LABELS:
		var k: String = key
		_body.add_child(UiKit.button(ReportDialog.LABELS[k], 19, func() -> void: await end_date({"category": k}, false)))


## Ends the date now (DATE-003). Report/block are optional extras, done in the same call.
func end_date(report := {}, block := false) -> void:
	var r: Dictionary = await api.date_end(str(current.get("date_id", "")), report, block)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	current = {}
	await reload()
	var extra := " and blocked" if block else (" and reported" if not report.is_empty() else "")
	UiKit.set_message(_message, UiKit.t("Date ended%s. Take care.") % extra, UiKit.OK)
