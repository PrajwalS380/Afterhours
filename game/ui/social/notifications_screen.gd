class_name NotificationsScreen
extends Control
## Notifications center (HUB-005, Agent B's B-7): requests, new connections, messages, vouches and report
## outcomes in one list, newest first. Opening the screen marks everything read. Tapping an item goes where it
## belongs (a request → People › Requests, a message → that chat). Emits `closed` or `open_requested(kind, data)`.

signal closed
signal open_requested(kind: String, data: Dictionary)

var api = SocialApi.new()
var items: Array = []
var _list: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Alerts")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	p.body.add_child(_list)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.notifications_list()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	items = r.data.get("items", [])
	UiKit.set_message(_message, "Nothing new." if items.is_empty() else "")
	for c in _list.get_children():
		c.queue_free()
	for it in items:
		_list.add_child(_row(it))
	if int(r.data.get("unread", 0)) > 0:
		api.notifications_read_all()


## One line of text for an item (also used by tests).
static func describe(it: Dictionary) -> String:
	var who := str(it.get("from", {}).get("username", "Someone"))
	var data: Dictionary = it.get("data", {})
	match str(it.get("type", "")):
		"connection_request": return "%s wants to connect" % who
		"connection_accepted": return "You and %s are now connected" % who
		"message":
			var n := int(data.get("count", 1))
			return "%s sent you %s" % [who, "a message" if n <= 1 else "%d messages" % n]
		"vouch_received": return "Someone vouched for you: %s" % SocialApi.VOUCH_LABELS.get(str(data.get("category", "")), "a good player")
		"report_outcome": return "Update on your report: %s" % str(data.get("outcome", "our team reviewed it")).replace("_", " ")
		"party_invite": return "%s invited you to play" % who
		"reveal_request": return "%s would like to share more (Level %d)" % [who, int(data.get("level", 2))]
		"numbers_request": return "%s asked to swap phone numbers" % who
		"date_invite": return "%s invited you on a date" % who
		"date_accepted": return "%s said yes to your date" % who
		"date_ended": return "Your date has ended"   # never who or why
		"crew_invite": return "%s invited you to the crew %s" % [who, str(data.get("name", ""))]
		"crew_plan": return "Your crew called off tonight's plan" if str(data.get("kind", "")) == "cancelled" \
				else "Your crew pinned tonight's plan: open the phone to answer the role call"
		"night_shift_mutual": return UiKit.t("You and %s both picked each other in Night Shift. Want to connect?") % who
		"pass_settled": return UiKit.t("The season ended: your unclaimed Night Pass rewards were added (%d)") % int(data.get("rewards", 0))
	return "%s · %s" % [str(it.get("type", "")).replace("_", " ").capitalize(), who]


func _row(it: Dictionary) -> Control:
	var card := UiKit.card()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	card.add_child(line)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiKit.label(describe(it), 21, UiKit.TEXT if it.get("read", false) else UiKit.NEON))
	col.add_child(UiKit.label(ConnectionsScreen._ago(int(it.get("at", 0))), 16, UiKit.MUTED))
	line.add_child(col)
	var kind := str(it.get("type", ""))
	if kind in ["connection_request", "message", "connection_accepted", "night_shift_mutual"]:
		var b := UiKit.button("Open", 18, func() -> void: open_requested.emit(kind, it))
		b.custom_minimum_size = Vector2(120, 54)
		line.add_child(b)
	return card
