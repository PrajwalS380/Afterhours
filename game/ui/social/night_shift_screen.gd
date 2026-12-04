class_name NightShiftScreen
extends Control
## Night Shift (FUT-001, D-1078): a few 4-minute rounds, a new duo partner each round. Between rounds you can
## privately pick "play again with them". Nobody ever sees your pick; only when you BOTH pick each other do you
## both get a suggestion to connect. Emits `closed`, and `join(match)` when a round is ready to play.

signal closed
signal join(match: Dictionary)

static var open_on_menu := false     ## set when a Night Shift round ends, so the menu reopens this screen

var api = SocialApi.new()
var session := {}
var poll_every := 2.5                ## tests set 0 and call poll() themselves
var _body: VBoxContainer
var _status: Label
var _list: VBoxContainer
var _timer: Timer
var _joined_token := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Night Shift")
	add_child(p.root)
	(p.back as Button).pressed.connect(leave)
	_body = p.body
	_body.add_child(UiKit.label("Short rounds at the end of the night, with a new partner every round. After each round, "
		+ "pick privately if you'd play with them again. Only mutual picks are ever shown.", 19, UiKit.MUTED))
	_status = UiKit.label("Looking for the night shift…", 24, UiKit.NEON)
	_status.name = "Status"
	_body.add_child(_status)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	_body.add_child(_list)
	if poll_every > 0.0:
		_timer = Timer.new()
		_timer.wait_time = poll_every
		add_child(_timer)
		_timer.timeout.connect(poll)
		_timer.start()
	await poll()


func poll() -> void:
	var in_session := not session.is_empty() and str(session.get("state", "")) != "done"
	var r: Dictionary
	if in_session:
		r = await api.ns_get()
	else:
		r = await api.ns_find()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_status, r.error, UiKit.BAD)
		return
	var s = r.data.get("session")
	if typeof(s) != TYPE_DICTIONARY:
		session = {}
		_status.text = UiKit.t("Waiting for the night shift… %d here") % int(r.data.get("players", 1)) if r.data.get("queued", false) \
			else UiKit.t("Your Night Shift is over.")
		return
	session = s
	_render()
	var m = s.get("match")
	if str(s.get("state", "")) == "playing" and typeof(m) == TYPE_DICTIONARY and str(m.get("token", "")) != _joined_token:
		_joined_token = str(m.token)
		open_on_menu = true
		join.emit(m)


func _render() -> void:
	for c in _list.get_children():
		c.queue_free()
	var state := str(session.get("state", ""))
	var partner: Dictionary = session.get("partner", {})
	var who := UiKit.t("a bot partner") if partner.get("bot", false) else str(partner.get("username", ""))
	match state:
		"playing":
			_status.text = UiKit.t("Round %d of %d · your partner: %s") % [int(session.round), int(session.rounds), who]
		"between":
			_status.text = UiKit.t("Round %d of %d is about to start…") % [int(session.round), int(session.rounds)]
		_:
			_status.text = UiKit.t("That's the end of the shift. Thanks for playing!")
	var mutual: Array = session.get("mutual", [])
	if not mutual.is_empty():
		_list.add_child(UiKit.section("You both picked each other"))
		for m in mutual:
			_list.add_child(UiKit.label("%s · %s" % [str(m.username), UiKit.t("you'll find a suggestion in Alerts")], 20, UiKit.OK))
	var picks: Array = session.get("picks", [])
	if not picks.is_empty():
		_list.add_child(UiKit.section("Play again with them?"))
		_list.add_child(UiKit.label("Only you see this. They only find out if they pick you too.", 17, UiKit.MUTED))
	for p in picks:
		_list.add_child(_pick_row(p))
	if state == "done":
		_list.add_child(UiKit.button("Back to the menu", 22, leave))


func _pick_row(p: Dictionary) -> Control:
	var card := UiKit.card()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var l := UiKit.label(UiKit.t("Round %d · %s") % [int(p.round), str(p.partner.username)], 20, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var picked = p.get("picked")
	for choice in [[true, "Yes"], [false, "Not this time"]]:
		var yes: bool = choice[0]
		var b := UiKit.button(choice[1], 18, func() -> void: await pick(int(p.round), yes))
		b.name = "Pick_%d_%s" % [int(p.round), "yes" if yes else "no"]
		b.toggle_mode = true
		b.button_pressed = typeof(picked) == TYPE_BOOL and picked == yes
		b.custom_minimum_size = Vector2(150 if yes else 190, 52)
		row.add_child(b)
	return card


func pick(round: int, yes: bool) -> void:
	var r: Dictionary = await api.ns_pick(round, yes)
	if not r.ok:
		UiKit.set_message(_status, r.error, UiKit.BAD)
		return
	for p in session.get("picks", []):
		if int(p.round) == round:
			p.picked = yes
	if r.data.get("mutual", false) and yes:
		await poll()
	else:
		_render()


func leave() -> void:
	open_on_menu = false
	if not session.is_empty() and str(session.get("state", "")) != "done" or session.is_empty():
		api.ns_leave()
	closed.emit()
