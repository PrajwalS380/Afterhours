class_name HackPracticeScreen
extends Control
## The phone's Hacking page (DR-057 part 2, D-1101): practise any panel at any security level, offline, with or
## without gear. Runs a local `HackSession` and shows it on the `HackScreen` deck exactly as a heist panel will.
## "Under fire" drill: random hits pause the deck, like a crew that isn't covering you. Best times are kept per panel
## and level on this phone. Emits `closed`.

signal closed

const PANELS := ["camera", "alarm", "keycard", "vault", "terminal"]
const PANEL_NAMES := ["Camera box", "Alarm panel", "Keycard reader", "Vault timer", "Terminal"]
const DRILL_EVERY_S := 7.0

var api                                   ## unused offline (the phone passes it to every screen)
var panel := "camera"
var security := 0
var gear := {"deck": false, "decoder": false}
var drill := false
var session: HackSession
var deck: HackScreen
var last_result := {}
var _body: VBoxContainer
var _drill_t := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.randomize()
	var p := UiKit.page(UiKit.t("Hacking"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_render()


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	_body.add_child(UiKit.label(UiKit.t("Beat cameras, alarms, keycards and vault timers with short puzzles. Taking a hit pauses your deck; going down loses the layer you were on."), 18, UiKit.MUTED))
	if not last_result.is_empty():
		var card := UiKit.card()
		var l := UiKit.label(_result_text(), 22, UiKit.OK if last_result.get("done", false) else UiKit.BAD)
		l.name = "Result"
		card.add_child(l)
		_body.add_child(card)
	_body.add_child(UiKit.section(UiKit.t("Panel")))
	var labels := PANEL_NAMES.map(func(n: String) -> String: return UiKit.t(n))
	_body.add_child(UiKit.choice(PANELS, labels, panel, func(v: String) -> void:
		panel = v
		_render()))
	_body.add_child(UiKit.section(UiKit.t("Security")))
	_body.add_child(UiKit.choice(["0", "1", "2", "3"], ["0", "1", "2", "3"], str(security), func(v: String) -> void:
		security = int(v)
		_render()))
	var layers := HackSession.kinds_for(panel, security, 1).size()
	_body.add_child(UiKit.label(UiKit.t("Layers: %d · best: %s") % [layers, _best_text()], 18, UiKit.MUTED))
	_body.add_child(UiKit.section(UiKit.t("Gear and drill")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for g in [["deck", "Deck (+25% time)"], ["decoder", "Decoder (1 hint a layer)"]]:
		var b := UiKit.button(("✓ " if gear[g[0]] else "") + UiKit.t(g[1]), 19)
		b.name = "Gear_" + g[0]
		b.pressed.connect(func() -> void:
			gear[g[0]] = not gear[g[0]]
			_render())
		row.add_child(b)
	var d := UiKit.button(("✓ " if drill else "") + UiKit.t("Under fire drill"), 19)
	d.name = "Drill"
	d.pressed.connect(func() -> void:
		drill = not drill
		_render())
	row.add_child(d)
	_body.add_child(row)
	var start := UiKit.button(UiKit.t("Start hack"), 26, start_hack)
	start.name = "Start"
	_body.add_child(start)


## Opens the deck on a fresh session.
func start_hack() -> void:
	session = HackSession.new()
	session.setup(panel, security, _rng.randi() % 100000, gear)
	session.done.connect(_finish)
	session.alarm_raised.connect(_finish)
	deck = HackScreen.new()
	deck.name = "Deck"
	add_child(deck)
	deck.move_requested.connect(func(m: Dictionary) -> void:
		session.move(m)
		deck.show_view(session.public_view()))
	deck.hint_requested.connect(func() -> void: deck.show_hint(session.use_hint()))
	deck.closed.connect(func() -> void:
		last_result = {"done": false, "quit": true}
		_close_deck())
	_drill_t = DRILL_EVERY_S
	deck.show_view(session.public_view())


func _process(dt: float) -> void:
	if session == null or deck == null or session.is_over():
		return
	session.tick(dt)
	if drill:
		_drill_t -= dt
		if _drill_t <= 0.0:
			_drill_t = DRILL_EVERY_S * _rng.randf_range(0.6, 1.4)
			session.on_damaged()
			Haptics.buzz(120, 0.6)
	if deck != null:
		deck.show_view(session.public_view())


func _finish() -> void:
	deck.show_view(session.public_view())
	last_result = {"done": session.is_done(), "seconds": session.elapsed, "panel": panel, "security": security}
	if session.is_done():
		_save_best(session.elapsed)
	await get_tree().create_timer(1.6).timeout
	_close_deck()


func _close_deck() -> void:
	if deck != null:
		deck.queue_free()
	deck = null
	session = null
	_render()


func _key() -> String:
	return "best_%s_%d" % [panel, security]


func _best_text() -> String:
	var b = Settings.get_value("hacking", _key())
	return "—" if b == null else "%.1f s" % float(b)


func _save_best(seconds: float) -> void:
	var b = Settings.get_value("hacking", _key())
	if b == null or seconds < float(b):
		Settings.set_value("hacking", _key(), snappedf(seconds, 0.1))


func _result_text() -> String:
	if last_result.get("quit", false):
		return UiKit.t("Hack abandoned.")
	if last_result.get("done", false):
		return UiKit.t("Access granted in %.1f s.") % float(last_result.seconds)
	return UiKit.t("Alarm tripped. Out of tries.")
