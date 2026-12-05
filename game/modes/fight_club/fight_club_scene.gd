extends Node3D
## A fight-club night, played (DR-019 part 2, D-1115): you and the rest of the bracket in the basement under the fish
## market. Between your bouts you spar in the warm-up ropes; when your name is called you're in the cage. Offline this
## is practice against bots: nothing is paid, and no Heat or XP is saved (part 3 puts the night on the city server).
## The HUD: the bout (round of the bracket, round number and clock), both fighters' health and breath, the bracket,
## the announcer's lines, and fist controls on the touch buttons (JAB, HEAVY, BLOCK, SLIP, CLINCH).

const RigScene := preload("res://game/camera/camera_rig.tscn")
const C := preload("res://game/modes/fight_club/fight_club_config.gd")

## Set by the Fight club page before opening the scene.
static var size_next := 8
static var seed_next := 0

var game: FightClubMatch
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var _layer: CanvasLayer
var bout_line: Label
var where_line: Label
var me_bars: Dictionary
var them_bars: Dictionary
var bracket_box: VBoxContainer
var banner: Label
var _banner_t := 0.0
var _hint_t := 9.0
var hint: Label
var _view := {}                          ## FightClubMatch.view(): offline from the match, online from the server
var _names: Array = []
var client: FightClubClientMatch         ## online (part 3): the game server runs the night
var online := false
static var online_next := false          ## set by the Fight club page once a fight night's server is joined


func _bodies() -> Array:
	return game.bodies if game else client.bodies


func _me_seat() -> int:
	return _bodies().find(player)


func _ready() -> void:
	if online_next:
		online_next = false
		online = true
		_start_online()
		return
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	seed_next = 0
	var size := 16 if size_next > 8 else 8
	var rating = Settings.get_value("profile", "fight_rating")
	game = FightClubMatch.new()
	add_child(game)
	game.setup(seed_value, size, size, [UiKit.t("You")], [float(rating) if rating != null else 1000.0])
	player = game.fighters[0]
	for b in game.bodies:
		_names.append(b.display_name)
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	_controls(false)
	game.announced.connect(_on_announced)
	game.bout_started.connect(func(a: PlayerBody, b: PlayerBody) -> void: _on_bout_started(game.bodies.find(a), game.bodies.find(b)))
	game.ended.connect(_on_ended)
	LiveOps.track("fight_club_start", {"practice": true, "size": size})


## The camera, the touch controls and the HUD for my fighter. Online, the client match predicts and sends commands.
func _controls(net: bool) -> void:
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.drive = not net
	controller.rig = rig
	var to := C.CAGE_CENTER - player.global_position
	controller.yaw = atan2(-to.x, -to.z)
	controller.extra_interact = func() -> String: return UiKit.t("CLINCH")
	add_child(controller)
	if net:
		client.input_source = controller.build_command
	_build_ui()
	player.damaged.connect(func(amount: float, _from: Node) -> void:
		if amount >= 6.0:
			Haptics.buzz(int(40 + amount * 4.0), clampf(amount / 18.0, 0.3, 1.0)))


# ---------------------------------------------------------------- online: a fight night on the game server (part 3)

func _start_online() -> void:
	BackendService.presence = "in_match"
	BackendService.send_presence()
	tree_exiting.connect(func() -> void:
		BackendService.presence = "online"
		BackendService.send_presence())
	client = FightClubClientMatch.new()
	add_child(client)
	var layer := CanvasLayer.new()
	add_child(layer)
	var waiting := UiKit.label(UiKit.t("Going down the stairs…"), 30, UiKit.TEXT)
	waiting.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	waiting.grow_horizontal = Control.GROW_DIRECTION_BOTH
	waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(waiting)
	client.rejected.connect(func(text: String) -> void: waiting.text = text)
	client.lobby.connect(func(players: int, needed: int, starts_in: float) -> void:
		waiting.text = UiKit.t("Fighters arriving: %d here, the bracket starts in %d s") % [players, int(starts_in)])
	client.joined.connect(func() -> void:
		layer.queue_free()
		player = client.me
		_names = client.names
		_controls(true)
		LiveOps.track("fight_club_start", {"practice": false, "size": client.size}))
	client.view_changed.connect(func(v: Dictionary) -> void: _view = v)
	client.announced.connect(func(text: String, kind: String) -> void:
		if banner:
			_on_announced(text, kind))
	client.bout_called.connect(_on_bout_started)
	client.results.connect(func(res: Dictionary) -> void:
		if player:
			_on_ended(res))


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.menu_pressed.connect(_leave)
	for b in [["fire", "JAB"], ["fire_left", "JAB"], ["reload", "HEAVY"], ["ads", "BLOCK"], ["crouch", "SLIP"]]:
		touch.set_button_label(b[0], UiKit.t(b[1]))
	for id in ["swap", "prone", "jump"]:
		touch.set_button_visible(id, false)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.custom_minimum_size = Vector2(760, 0)
	box.position.y = 12
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(box)
	bout_line = _line(box, "Bout", 24, UiKit.WARN)
	where_line = _line(box, "Where", 18, UiKit.MUTED)
	var bars := HBoxContainer.new()
	bars.alignment = BoxContainer.ALIGNMENT_CENTER
	bars.add_theme_constant_override("separation", 40)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bars)
	me_bars = _fighter_bars(bars, "Me", UiKit.OK)
	them_bars = _fighter_bars(bars, "Them", UiKit.BAD)
	# The bracket, top right: every bout, fought or to come.
	var panel := PanelContainer.new()
	panel.name = "Bracket"
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.position = Vector2(-16, 150)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.set_content_margin_all(8)
	sb.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", sb)
	_layer.add_child(panel)
	bracket_box = VBoxContainer.new()
	bracket_box.add_theme_constant_override("separation", 2)
	panel.add_child(bracket_box)
	banner = UiKit.label("", 30, UiKit.TEXT)
	banner.name = "Banner"
	banner.autowrap_mode = TextServer.AUTOWRAP_OFF
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.position.y = 210
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_layer.add_child(banner)
	hint = UiKit.label(controls_line(), 18, UiKit.TEXT)
	hint.name = "Controls"
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y -= 210
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(hint)


func _line(box: VBoxContainer, node_name: String, size: int, color: Color) -> Label:
	var l := UiKit.label("", size, color)
	l.name = node_name
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


## A name, a health bar and a thinner breath (stamina) bar.
func _fighter_bars(parent: Control, node_name: String, color: Color) -> Dictionary:
	var col := VBoxContainer.new()
	col.name = node_name
	col.custom_minimum_size = Vector2(300, 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(col)
	var n := UiKit.label("", 18, UiKit.TEXT)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	col.add_child(n)
	var hp := _bar(color, 14)
	col.add_child(hp)
	var st := _bar(Color("e8c26a"), 7)
	col.add_child(st)
	return {"col": col, "name": n, "health": hp, "stamina": st}


func _bar(color: Color, h: int) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(300, h)
	b.max_value = 100.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	b.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	b.add_theme_stylebox_override("background", bg)
	return b


func _process(dt: float) -> void:
	if game == null and client == null:
		return
	if game:
		_view = game.view()
	if _view.is_empty() or player == null:
		return
	bout_line.text = bout_line_for(_view, _names)
	where_line.text = where_line_for(_view, _me_seat())
	var opp := opponent_of(_view, _me_seat())
	_show_bars(me_bars, player)
	them_bars.col.visible = opp >= 0 and opp < _bodies().size()
	if them_bars.col.visible:
		_show_bars(them_bars, _bodies()[opp], int((_view.get("hp", []) as Array)[opp]) if opp < (_view.get("hp", []) as Array).size() else -1)
	_show_bracket()
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""
	_hint_t -= dt
	hint.visible = _hint_t > 0.0


func _show_bars(bars: Dictionary, b: PlayerBody, hp := -1) -> void:
	(bars.name as Label).text = b.display_name
	(bars.health as ProgressBar).value = b.vitals.health if hp < 0 else float(hp)
	(bars.stamina as ProgressBar).value = b.melee.stamina if b.melee else 0.0


## The fighter facing me now (a seat): in the cage my opponent, in the ropes my sparring partner; −1 when nobody.
static func opponent_of(v: Dictionary, me: int) -> int:
	if in_bout(v, me):
		return int(v.b) if me == int(v.a) else int(v.a)
	for p in v.get("pairs", []):
		if int(p[0]) == me:
			return int(p[1])
		if int(p[1]) == me:
			return int(p[0])
	return -1


static func in_bout(v: Dictionary, seat: int) -> bool:
	return seat >= 0 and (seat == int(v.get("a", -1)) or seat == int(v.get("b", -1))) and str(v.get("state", "")) in ["walkout", "round", "break", "result"]


static func _name(names: Array, seat: int) -> String:
	return str(names[seat]) if seat >= 0 and seat < names.size() else "?"


## "Quarter-final · Razor Lal vs Tin Can · Round 1 · 0:42" (also used by tests).
static func bout_line_for(v: Dictionary, names: Array) -> String:
	if int(v.get("a", -1)) < 0 or int(v.get("bout_round", -1)) < 0:
		return UiKit.t("Warming up")
	var head := "%s · %s vs %s" % [FightClubMatch.title_for(int(v.get("rounds", 1)), int(v.bout_round)), _name(names, int(v.a)),
		_name(names, int(v.b))]
	match str(v.get("state", "")):
		"walkout": return head + " · " + UiKit.t("To your corners")
		"round":
			var left := maxf(0.0, float(v.get("t", 0.0)))
			return head + " · " + UiKit.t("Round %d") % int(v.get("round", 1)) + " · %d:%02d" % [int(left) / 60, int(left) % 60]
		"break": return head + " · " + UiKit.t("Between rounds")
	return head


## Where I am and what's next for me (also used by tests).
static func where_line_for(v: Dictionary, me: int) -> String:
	if str((v.get("out", {}) as Dictionary).get(me, "")) == "foul":
		return UiKit.t("You were thrown out for fighting outside the ring.")
	if in_bout(v, me) and str(v.get("state", "")) != "result":
		return UiKit.t("You're in the cage. Knock them out or win the judges' points.")
	if str(v.get("state", "")) == "done":
		return ""
	if (v.get("placing", {}) as Dictionary).has(me):
		return UiKit.t("You're out of the bracket. Keep sparring in the ropes, or leave from the menu.")
	return UiKit.t("Warm-up ropes: spar with your partner. Only fights in the ring count; hitting anyone else gets you thrown out.")


static func controls_line() -> String:
	return UiKit.t("JAB: quick strike · HEAVY: slow, hard strike · hold BLOCK: guard · SLIP: step out · CLINCH: grab and throw. A jab beats a heavy's wind-up; a strike into a guard bounces off and leaves you open.")


func _show_bracket() -> void:
	var lines := bracket_lines(_view, _names, _me_seat())
	while bracket_box.get_child_count() < lines.size():
		var l := UiKit.label("", 14, UiKit.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		bracket_box.add_child(l)
	for i in bracket_box.get_child_count():
		var l := bracket_box.get_child(i) as Label
		l.visible = i < lines.size()
		if i < lines.size():
			l.text = str(lines[i][0])
			l.add_theme_color_override("font_color", lines[i][1])


## [[text, colour]] for every bout with both fighters known (also used by tests).
static func bracket_lines(v: Dictionary, names: Array, me: int) -> Array:
	var out := []
	for row in v.get("bracket", []):
		var r := int(row[0])
		var a := int(row[1])
		var b := int(row[2])
		var w := int(row[3])
		var text := "%d  %s – %s" % [r + 1, _name(names, a), _name(names, b)]
		var col := UiKit.MUTED
		if w >= 0:
			text = "%d  %s ✓ %s" % [r + 1, _name(names, w), _name(names, b if w == a else a)]
		if a == me or b == me:
			col = UiKit.TEXT
		if w < 0 and a == int(v.get("a", -1)) and b == int(v.get("b", -1)):
			col = UiKit.WARN
		out.append([text, col])
	return out


func _on_announced(text: String, kind: String) -> void:
	banner.text = text
	var col := UiKit.TEXT
	match kind:
		"ko": col = UiKit.BAD
		"foul": col = UiKit.WARN
		"bout": col = UiKit.WARN
	banner.add_theme_color_override("font_color", col)
	_banner_t = 3.5


## Your name is called: turn to face your opponent across the cage.
func _on_bout_started(a: int, b: int) -> void:
	var me := _me_seat()
	if controller and (a == me or b == me):
		var opp: PlayerBody = _bodies()[b if a == me else a]
		var to := opp.global_position - player.global_position
		controller.yaw = atan2(-to.x, -to.z)
		Haptics.buzz(120, 0.6)


func _on_ended(res: Dictionary) -> void:
	controller.body = null
	var row := my_row(res, _me_seat())
	LiveOps.track("fight_club_end", {"practice": not online, "size": int(res.get("size", 0)), "placing": int(row.get("placing", 0)),
		"bouts": int(res.get("bouts", 0)), "kos": int(res.get("kos", 0))})
	var p := UiKit.page(UiKit.t("Fight club"))
	p.root.name = "FightResults"
	_layer.add_child(p.root)
	(p.back as Button).pressed.connect(_leave)
	for line in result_lines(res, row, online):
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))


static func my_row(res: Dictionary, seat: int) -> Dictionary:
	for r in res.get("fighters", []):
		if r is Dictionary and int(r.get("seat", -1)) == seat:
			return r
	return {}


## The result card (also used by tests). Online, the city pays the purse share and saves XP and Heat.
static func result_lines(res: Dictionary, me: Dictionary, city := false) -> Array[String]:
	var out: Array[String] = []
	out.append(UiKit.t("%s won the bracket of %d.") % [str(res.get("champion", "")), int(res.get("size", 0))])
	match int(me.get("placing", 0)):
		1: out.append(UiKit.t("You are the champion."))
		2: out.append(UiKit.t("You reached the final."))
		3: out.append(UiKit.t("You reached the semi-finals."))
		5: out.append(UiKit.t("You reached the quarter-finals."))
		0: out.append(UiKit.t("You were thrown out."))
		_: out.append(UiKit.t("You went out in the first round."))
	out.append(UiKit.t("Your bouts: %d won of %d, %d by knockout.") % [int(me.get("won", 0)), int(me.get("fought", 0)), int(me.get("kos", 0))])
	var titles: Array = me.get("titles", [])
	if not titles.is_empty():
		out.append(UiKit.t("Titles: %s") % ", ".join(titles.map(func(t: String) -> String: return UiKit.t(t))))
	out.append(UiKit.t("Purse share: %d (from the organiser's purse of %d)") % [int(me.get("purse", 0)), int(res.get("purse", 0))])
	out.append(UiKit.t("Fighter XP: %d · Heat: +%d") % [int(me.get("xp", 0)), int(me.get("heat", 0))])
	out.append(UiKit.t("%d bouts: %d knockouts, %d on points.") % [int(res.get("bouts", 0)), int(res.get("kos", 0)), int(res.get("decisions", 0))])
	out.append(UiKit.t("No betting: nobody wagers on a fight, and the purse comes from the organiser, never from players."))
	if city:
		out.append(UiKit.t("The city pays your share and records your XP and Heat. Fewer real fighters means a smaller purse."))
	else:
		out.append(UiKit.t("Practice night: nothing is paid or saved. Fight nights on the city server pay out and raise your Heat."))
	return out


func _leave() -> void:
	if online:
		NetService.disconnect_from_server()
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
