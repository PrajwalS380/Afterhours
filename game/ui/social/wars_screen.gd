class_name WarsScreen
extends Control
## The phone's Wars page (DR-052 part 2, D-1113): my crew's open wars (DR-053) with the other crew, my side, the score
## to 100 and the siege of the defending crew's HQ (booked, preparation day, on now, done). "Siege" opens the Siege
## page for that war: booking (the attacking crew's officers), the shopping list, bots and joining in the slot.

signal closed

var api = SocialApi.new()
var world_id := ""
var wars: Array = []
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Wars"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	_message = UiKit.label(UiKit.t("Loading…"), 18, UiKit.MUTED)
	_body.add_child(_message)
	await refresh()


func refresh() -> void:
	if world_id == "":
		_message.text = UiKit.t("Join a World to see your crew's wars.")
		return
	var r: Dictionary = await api.war_siege_list(world_id)
	if not is_instance_valid(_body):
		return
	wars = (r.data.get("wars", []) if r.ok and r.data is Dictionary and r.data.get("wars") is Array else [])
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_message = UiKit.label("" if r.ok else str(r.get("error", UiKit.t("The city can't be reached."))), 18, UiKit.MUTED)
	_body.add_child(_message)
	if r.ok and wars.is_empty():
		_message.text = UiKit.t("Your crew isn't in a war.")
	for w in wars:
		_body.add_child(_war_card(w))


## "You attack Harbour Kings · 30 – 10 of 100" (also used by tests).
static func war_line(w: Dictionary) -> String:
	var sc: Dictionary = w.get("score", {}) if w.get("score") is Dictionary else {}
	var mine := "attacker" if str(w.get("side", "")) == "attacker" else "defender"
	var theirs := "defender" if mine == "attacker" else "attacker"
	return (UiKit.t("You attack %s") if mine == "attacker" else UiKit.t("%s attack you")) % str(w.get("other", "")) + \
		" · %d – %d / %d" % [int(sc.get(mine, 0)), int(sc.get(theirs, 0)), int(w.get("target", 100))]


static func siege_line(w: Dictionary) -> String:
	var s: Dictionary = w.get("siege", {}) if w.get("siege") is Dictionary else {}
	match str(s.get("state", "none")):
		"booked", "prep": return UiKit.t("HQ siege booked")
		"live", "report": return UiKit.t("HQ siege on now")
		"done": return UiKit.t("HQ siege played")
	return UiKit.t("No HQ siege booked")


func _war_card(w: Dictionary) -> PanelContainer:
	var card := UiKit.card()
	card.name = "War_" + str(w.get("war_id", "")).left(8)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.label(war_line(w), 21, UiKit.TEXT))
	col.add_child(UiKit.label(siege_line(w), 17, UiKit.WARN if str((w.get("siege", {}) as Dictionary).get("state", "")) == "live" else UiKit.MUTED))
	var b := UiKit.button(UiKit.t("Siege"), 20, func() -> void: open_siege(w))
	b.name = "Siege"
	b.custom_minimum_size = Vector2(0, 60)
	col.add_child(b)
	return card


## The Siege page for this war, on top of this one.
func open_siege(w: Dictionary) -> SiegePlanningScreen:
	var s := SiegePlanningScreen.new()
	s.api = api
	s.world_id = world_id
	s.war_id = str(w.get("war_id", ""))
	s.war_other = str(w.get("other", ""))
	if str(w.get("side", "")) == "defender":
		s.side = "defend"
	add_child(s)
	s.closed.connect(func() -> void:
		remove_child(s)
		s.queue_free()
		refresh())
	return s
