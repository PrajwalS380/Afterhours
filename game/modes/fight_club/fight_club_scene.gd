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


func _ready() -> void:
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	seed_next = 0
	var size := 16 if size_next > 8 else 8
	var rating = Settings.get_value("profile", "fight_rating")
	game = FightClubMatch.new()
	add_child(game)
	game.setup(seed_value, size, size, [UiKit.t("You")], [float(rating) if rating != null else 1000.0])
	player = game.fighters[0]
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	var to := C.CAGE_CENTER - player.global_position
	controller.yaw = atan2(-to.x, -to.z)
	controller.extra_interact = func() -> String: return UiKit.t("CLINCH")
	add_child(controller)
	_build_ui()
	game.announced.connect(_on_announced)
	game.bout_started.connect(_on_bout_started)
	game.ended.connect(_on_ended)
	player.damaged.connect(func(amount: float, _from: Node) -> void:
		if amount >= 6.0:
			Haptics.buzz(int(40 + amount * 4.0), clampf(amount / 18.0, 0.3, 1.0)))
	LiveOps.track("fight_club_start", {"practice": true, "size": size})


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
	if game == null:
		return
	bout_line.text = bout_line_for(game)
	where_line.text = where_line_for(game, player)
	var opp := opponent_of(game, player)
	_show_bars(me_bars, player)
	them_bars.col.visible = opp != null
	if opp:
		_show_bars(them_bars, opp)
	_show_bracket()
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""
	_hint_t -= dt
	hint.visible = _hint_t > 0.0


func _show_bars(bars: Dictionary, b: PlayerBody) -> void:
	(bars.name as Label).text = b.display_name
	(bars.health as ProgressBar).value = b.vitals.health
	(bars.stamina as ProgressBar).value = b.melee.stamina if b.melee else 0.0


## The fighter facing me now: in the cage my opponent, in the ropes my sparring partner; null when nobody.
static func opponent_of(m: FightClubMatch, me: PlayerBody) -> PlayerBody:
	if m.in_bout(me):
		return m.bout_b if me == m.bout_a else m.bout_a
	for p in m.pairs:
		if p[0] == me:
			return p[1]
		if p[1] == me:
			return p[0]
	return null


## "Quarter-final · Razor Lal vs Tin Can · Round 1 · 0:42" (also used by tests).
static func bout_line_for(m: FightClubMatch) -> String:
	if m.bout.is_empty() or m.bout_a == null:
		return UiKit.t("Warming up")
	var head := "%s · %s vs %s" % [m.bout_title(), m.bout_a.display_name, m.bout_b.display_name]
	match m.state:
		"walkout": return head + " · " + UiKit.t("To your corners")
		"round":
			var left := maxf(0.0, m.state_t)
			return head + " · " + UiKit.t("Round %d") % m.round_no + " · %d:%02d" % [int(left) / 60, int(left) % 60]
		"break": return head + " · " + UiKit.t("Between rounds")
	return head


## Where I am and what's next for me (also used by tests).
static func where_line_for(m: FightClubMatch, me: PlayerBody) -> String:
	var id: String = m.id_of.get(me, "")
	if m.removed.get(id, "") == "foul":
		return UiKit.t("You were thrown out for fighting outside the ring.")
	if m.in_bout(me):
		return UiKit.t("You're in the cage. Knock them out or win the judges' points.")
	if m.state == "done":
		return ""
	var placing := m.bracket.placing(id)
	if placing > 0:
		return UiKit.t("You're out of the bracket. Keep sparring in the ropes, or leave from the menu.")
	return UiKit.t("Warm-up ropes: spar with your partner. Only fights in the ring count; hitting anyone else gets you thrown out.")


static func controls_line() -> String:
	return UiKit.t("JAB: quick strike · HEAVY: slow, hard strike · hold BLOCK: guard · SLIP: step out · CLINCH: grab and throw. A jab beats a heavy's wind-up; a strike into a guard bounces off and leaves you open.")


func _show_bracket() -> void:
	var lines := bracket_lines(game, player)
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
static func bracket_lines(m: FightClubMatch, me: PlayerBody) -> Array:
	var out := []
	var my_id: String = m.id_of.get(me, "")
	for r in m.bracket.rounds.size():
		for bm in m.bracket.rounds[r]:
			if bm.how == "bye" or bm.a == "" or bm.b == "":
				continue
			var a: String = (m.body_of[bm.a] as PlayerBody).display_name
			var b: String = (m.body_of[bm.b] as PlayerBody).display_name
			var text := "%s  %s – %s" % [str(r + 1), a, b]
			var col := UiKit.MUTED
			if bm.winner != "":
				var w: String = (m.body_of[bm.winner] as PlayerBody).display_name
				text = "%s  %s ✓ %s" % [str(r + 1), w, b if w == a else a]
			if bm.a == my_id or bm.b == my_id:
				col = UiKit.TEXT
			if m.bout.get("round", -1) == r and bm.a == m.bout.get("a", "") and m.state != "result":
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


## Your name is called: the camera cuts to the cage and the controls stay with you.
func _on_bout_started(a: PlayerBody, b: PlayerBody) -> void:
	if a == player or b == player:
		var opp := b if a == player else a
		var to := opp.global_position - player.global_position
		controller.yaw = atan2(-to.x, -to.z)
		Haptics.buzz(120, 0.6)


func _on_ended(res: Dictionary) -> void:
	controller.body = null
	var row := game.row_for(str(game.id_of[player]))
	LiveOps.track("fight_club_end", {"practice": true, "size": int(res.size), "placing": int(row.get("placing", 0)),
		"bouts": int(res.bouts), "kos": int(res.kos)})
	var p := UiKit.page(UiKit.t("Fight club"))
	p.root.name = "FightResults"
	_layer.add_child(p.root)
	(p.back as Button).pressed.connect(_leave)
	for line in result_lines(res, row):
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))


## The result card (also used by tests).
static func result_lines(res: Dictionary, me: Dictionary) -> Array[String]:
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
	out.append(UiKit.t("Practice night: nothing is paid or saved. Fight nights on the city server pay out and raise your Heat."))
	return out


func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
