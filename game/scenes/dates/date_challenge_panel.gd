class_name DateChallengePanel
extends PanelContainer
## Duo date challenges (DATE-005, D-1064) inside a date: pick one, play it together, one shared score. **Quit** is
## on screen the whole time a challenge runs (AC3). Nothing is bet and nothing is won by chance (AC4): a finished
## challenge only goes into your Memory Book. The server holds the state; this panel shows my view of it.
##   Escape room for two — three locks; each of you sees half the clues, so you have to talk.
##   Tin cans — each of you knocks down as many cans as you can in 30 s; the cans add up.
##   Lights out — a 4×4 grid; you can press only your half, and every press reaches into theirs.

signal changed(room: Dictionary)          ## the server's room after any action (the date scene applies it)

const KINDS := {"escape": "Escape room for two", "cans": "Tin cans", "lights": "Lights out together"}
const ABOUT := {
	"escape": "Three locks. You each see half the clues — talk it through.",
	"cans": "Knock down cans for 30 seconds each. Your cans add up.",
	"lights": "Turn all the lights off. You can only press your half.",
}
## Answer pieces per escape stage (must match ESCAPE_SYMBOLS / ESCAPE_WIRES on the server).
const PIECES := [
	["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"],
	["moon", "star", "fish", "key", "cup", "bell", "kite", "leaf"],
	["red", "blue", "green", "yellow", "white", "black"],
]

var api
var date_id := ""
var who := "?"
var challenge := {}                       ## my view from the server ({} = none)
var entry: Array[String] = []             ## escape: the pieces I've put in so far
var cans: CansGame
var _box: VBoxContainer
var _busy := false


func _ready() -> void:
	name = "ChallengePanel"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.035, 0.05, 0.9)
	sb.set_content_margin_all(16)
	sb.set_corner_radius_all(12)
	add_theme_stylebox_override("panel", sb)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	add_child(_box)
	render()


func show_room(room: Dictionary) -> void:
	var ch: Variant = room.get("challenge")
	var next: Dictionary = ch if ch is Dictionary else {}
	var same := str(next.get("id", "")) == str(challenge.get("id", "")) and int(next.get("stage", 0)) == int(challenge.get("stage", 0))
	if not same:
		entry.clear()
	var dirty := next.hash() != challenge.hash()
	challenge = next
	if dirty and is_inside_tree():
		render()


func running() -> bool:
	return str(challenge.get("state", "")) == "on"


func render() -> void:
	if _box == null:
		return
	for c in _box.get_children():
		c.queue_free()
	if not running():
		_render_menu()
		return
	var kind := str(challenge.get("kind", ""))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var title := UiKit.label(str(KINDS.get(kind, "")), 20, UiKit.NEON)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var quit := UiKit.button("Quit", 18, func() -> void: await act_quit())
	quit.name = "QuitChallenge"
	top.add_child(quit)
	_box.add_child(top)
	match kind:
		"escape":
			_render_escape()
		"cans":
			_render_cans()
		"lights":
			_render_lights()


func _render_menu() -> void:
	var st := str(challenge.get("state", ""))
	if st == "done":
		_box.add_child(UiKit.label(UiKit.t("%s: %d points together. It's in your Memory Book.") % [UiKit.t(KINDS.get(str(challenge.kind), "")),
			int(challenge.get("score", 0))], 19, UiKit.OK))
	elif st == "quit":
		_box.add_child(UiKit.label("Challenge stopped. No problem — pick another any time.", 18, UiKit.MUTED))
	_box.add_child(UiKit.label("Play something together", 20, UiKit.NEON))
	for k in KINDS:
		var kind: String = k
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var b := UiKit.button(KINDS[kind], 18, func() -> void: await start(kind))
		b.custom_minimum_size = Vector2(250, 48)
		row.add_child(b)
		var about := UiKit.label(ABOUT[kind], 15, UiKit.MUTED)
		about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(about)
		_box.add_child(row)


func _render_escape() -> void:
	var stage := int(challenge.get("stage", 0))
	_box.add_child(UiKit.label(UiKit.t("Lock %d of %d: %s") % [stage + 1, int(challenge.get("stages", 3)), UiKit.t(str(challenge.get("title", "")))], 18, UiKit.TEXT))
	_box.add_child(UiKit.label(UiKit.t("Your clues (%s has the others):") % who, 16, UiKit.CYAN))
	for c in challenge.get("clues", []):
		_box.add_child(UiKit.label("• " + str(c), 18, UiKit.TEXT))
	var shown := ", ".join(entry) if stage > 0 else "".join(entry)
	_box.add_child(UiKit.label(UiKit.t("Answer: %s") % (shown if shown != "" else "—"), 20, UiKit.NEON))
	var grid := GridContainer.new()
	grid.columns = 5 if stage == 0 else 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for p in PIECES[clampi(stage, 0, 2)]:
		var piece: String = p
		var b := UiKit.button(piece, 18, func() -> void: add_piece(piece))
		b.custom_minimum_size = Vector2(64, 54) if stage == 0 else Vector2(110, 50)
		b.disabled = entry.size() >= 4
		grid.add_child(b)
	_box.add_child(grid)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiKit.button("Clear", 18, func() -> void:
		entry.clear()
		render()))
	var go := UiKit.button("Try it", 19, func() -> void: await try_answer())
	go.name = "TryAnswer"
	go.disabled = entry.size() < 4
	row.add_child(go)
	_box.add_child(row)
	if int(challenge.get("wrong", 0)) > 0:
		_box.add_child(UiKit.label(UiKit.t("Wrong tries: %d") % int(challenge.wrong), 15, UiKit.MUTED))


func add_piece(p: String) -> void:
	if entry.size() < 4:
		entry.append(p)
	render()


func try_answer() -> void:
	var stage := int(challenge.get("stage", 0))
	var answer := ",".join(entry) if stage > 0 else "".join(entry)
	entry.clear()
	await _act(func() -> Dictionary: return await api.date_challenge_act(date_id, {"answer": answer}))


func _render_cans() -> void:
	var mine: Variant = challenge.get("my_hits")
	var theirs: Variant = challenge.get("their_hits")
	_box.add_child(UiKit.label(UiKit.t("You: %s · %s: %s") % ["—" if mine == null else str(mine), who,
		UiKit.t("still to play") if theirs == null else str(theirs)], 18, UiKit.TEXT))
	if mine == null:
		var go := UiKit.button("Start my 30 seconds", 20, func() -> void: play_cans())
		go.name = "StartCans"
		_box.add_child(go)
	else:
		_box.add_child(UiKit.label("Waiting for your partner's run…", 16, UiKit.MUTED))


## Opens the can range over the screen; the hits go to the server when it ends.
func play_cans() -> CansGame:
	if cans and is_instance_valid(cans):
		return cans
	cans = CansGame.new()
	cans.can_seed = int(challenge.get("seed", 1))
	cans.finished.connect(func(hits: int) -> void:
		cans.queue_free()
		await _act(func() -> Dictionary: return await api.date_challenge_act(date_id, {"hits": hits})))
	get_parent().add_child(cans)
	var end_bar := get_parent().get_node_or_null("EndBar")   # End date stays on top of the game too
	if end_bar:
		get_parent().move_child(end_bar, -1)
	return cans


func _render_lights() -> void:
	var cols: Array = challenge.get("cols", [])
	_box.add_child(UiKit.label(UiKit.t("Moves: %d · you press the bright columns, %s presses the others") % [int(challenge.get("moves", 0)), who], 16, UiKit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var cells: Array = challenge.get("grid", [])
	for i in cells.size():
		var cell := i
		var b := Button.new()
		b.name = "Light%d" % i
		b.custom_minimum_size = Vector2(70, 70)
		var on := int(cells[i]) == 1
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.78, 0.3) if on else Color(0.1, 0.11, 0.14)
		if not cols.has(i % 4):
			sb.bg_color = sb.bg_color.darkened(0.45)
		sb.set_corner_radius_all(8)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, sb)
		b.disabled = not cols.has(i % 4)
		b.pressed.connect(func() -> void: await press(cell))
		grid.add_child(b)
	_box.add_child(grid)


func press(cell: int) -> void:
	await _act(func() -> Dictionary: return await api.date_challenge_act(date_id, {"cell": cell}))


func start(kind: String) -> void:
	await _act(func() -> Dictionary: return await api.date_challenge_start(date_id, kind))


func act_quit() -> void:
	if cans and is_instance_valid(cans):
		cans.queue_free()
	await _act(func() -> Dictionary: return await api.date_challenge_quit(date_id))


func _act(call: Callable) -> void:
	if _busy:
		return
	_busy = true
	var r: Dictionary = await call.call()
	_busy = false
	if not is_inside_tree():
		return
	if r.ok:
		show_room(r.data)
		changed.emit(r.data)
	else:
		_box.add_child(UiKit.label(str(r.error), 16, UiKit.BAD))
