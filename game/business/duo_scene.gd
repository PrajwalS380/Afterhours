extends "res://game/business/raid_scene.gd"
## The last stand, played (DR-076 part 3, D-1134): you and your partner back to back in your safehouse. Offline it's
## practice with a bot partner; online the game server hosts it and reports to the city (duo_report). Same HUD as a
## raid, with the wave count instead of the front.

static var safehouse_next := "basement"
static var partner_next := ""             ## the partner's name, shown on the HUD (practice: "Partner")


func _ready() -> void:
	var g := LastStandMatch.new()
	g.kind = safehouse_next
	g.title = title_next
	game = g
	add_child(game)
	game.setup(seed_next if seed_next > 0 else randi() % 100000 + 1)
	seed_next = 0
	title_next = ""
	if partner_next != "":
		g.partner.display_name = partner_next
	player = game.player
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = PI   # facing the street door
	add_child(controller)
	if game.venue.weather:
		game.venue.weather.camera = rig
	_build_ui()
	game.announced.connect(say)
	game.ended.connect(_on_ended)
	say(UiKit.t("Back to back. They're coming."), "alarm")
	LiveOps.track("duo_open", {"practice": true, "mode": "last_stand"})


func _build_ui() -> void:
	super._build_ui()
	var head := (clock_label.get_parent() as Control).get_child(0) as Label
	head.text = UiKit.t("LAST STAND") + " · " + UiKit.t("PRACTICE")


func _process(dt: float) -> void:
	if game == null or clock_label == null:
		return
	var g := game as LastStandMatch
	clock_label.text = wave_line(g) if game.result == "" else ""
	state_label.text = state_line_duo(g)
	if game.venue.weather:
		game.venue.weather.indoors = BusinessVenue.indoors(rig.global_position)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


## The wave count (also used by tests).
static func wave_line(m: LastStandMatch) -> String:
	if m.wave == 0 or (m.breather > 0.0 and m.cleared == m.wave):
		return UiKit.t("Next wave in %d s") % int(ceil(m.breather))
	return UiKit.t("Wave %d of %d") % [m.wave, m.waves_total()]


## Who's left, in one line (also used by tests).
static func state_line_duo(m: LastStandMatch) -> String:
	var left := m.attackers.filter(func(a: PlayerBody) -> bool: return m._up(a)).size()
	var p := UiKit.t("partner up") if m._up(m.partner) else UiKit.t("partner down: get to them")
	return (UiKit.t("%d left") % left) + " · " + p


## The stand in a few lines (also used by tests).
static func duo_lines(r: Dictionary) -> Array[String]:
	var out: Array[String] = [UiKit.t("You held, together.") if r.get("result") == "won" else UiKit.t("They got through.")]
	out.append(UiKit.t("Waves held: %d of %d") % [int(r.get("waves", 0)), int(r.get("of", 4))])
	out.append(UiKit.t("Online, each of you is paid %d a wave held.") % 400)
	out.append(UiKit.t("A practice stand: nothing is paid."))
	return out


func _on_ended(r: Dictionary) -> void:
	super._on_ended(r)
	var col := result_box.get_child(0) as VBoxContainer
	for c in col.get_children():
		if c is Label:
			col.remove_child(c)
			c.queue_free()
	var lines := duo_lines(r)
	for i in lines.size():
		var l := UiKit.label(lines[i], 26 if i == 0 else 19, UiKit.TEXT if i == 0 else UiKit.MUTED)
		col.add_child(l)
		col.move_child(l, i)
