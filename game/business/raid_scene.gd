extends Node3D
## A raid on your business, played (DR-070 part 3, D-1126). Offline it's a practice raid on one of your kinds with
## every upgrade you choose; online the game server hosts it and the city settles the result (business_raid_report).
## The HUD: the clock to hold, what's happening at the front, the evidence (with a hidden room: hold USE at the box),
## and USE at the escape exit to slip out.

const RigScene := preload("res://game/camera/camera_rig.tscn")
const C := preload("res://game/business/business_config.gd")

static var kind_next := "garage"
static var raid_next := "police"
static var fortify_next := {}
static var title_next := ""
static var seed_next := 0

var game: RaidMatch
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var _layer: CanvasLayer
var clock_label: Label
var state_label: Label
var banner: Label
var _banner_t := 0.0
var result_box: Control


func _ready() -> void:
	game = RaidMatch.new()
	game.kind = kind_next
	game.raid_kind = raid_next
	game.fortify = fortify_next.duplicate()
	game.title = title_next if title_next != "" else str(C.PRACTICE.get(kind_next, ""))
	add_child(game)
	game.setup(seed_next if seed_next > 0 else randi() % 100000 + 1)
	seed_next = 0
	fortify_next = {}
	title_next = ""
	player = game.player
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = 0.0
	controller.extra_interact = func() -> String: return game.use_label()
	add_child(controller)
	if game.venue.weather:
		game.venue.weather.camera = rig
	_build_ui()
	game.announced.connect(say)
	game.ended.connect(_on_ended)
	say(RaidMatch.opening_line(game.raid_kind, bool(game.fortify.get("cameras", false))), "alarm")
	LiveOps.track("raid_open", {"practice": true, "kind": game.raid_kind, "business": game.kind})


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.menu_pressed.connect(_leave)
	touch.button_pressed.connect(func(id: String) -> void:
		if id == "interact":
			game.escape())
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.custom_minimum_size = Vector2(760, 0)
	top.position.y = 10
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(top)
	var head := UiKit.t("SAFEHOUSE RAID") if game.safehouse() else (UiKit.t("POLICE RAID") if game.raid_kind == "police" else UiKit.t("RIVAL ATTACK"))
	top.add_child(_centered(head + " · " + UiKit.t("PRACTICE"), 14, UiKit.BAD))
	clock_label = _centered("", 30, UiKit.TEXT)
	clock_label.name = "Clock"
	top.add_child(clock_label)
	state_label = _centered("", 18, UiKit.WARN)
	state_label.name = "State"
	state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(state_label)
	banner = _centered("", 24, UiKit.TEXT)
	banner.name = "Banner"
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(banner)


func _centered(text: String, size: int, color: Color) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _process(dt: float) -> void:
	if game == null or clock_label == null:
		return
	clock_label.text = UiKit.t("Hold %s") % PrisonDay.clock(game.time_left()) if game.result == "" else ""
	state_label.text = state_line(game)
	if game.venue.weather:
		game.venue.weather.indoors = BusinessVenue.indoors(rig.global_position)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


## What's happening, in one line (also used by tests).
static func state_line(m: RaidMatch) -> String:
	var parts: Array[String] = []
	if not m.breached:
		parts.append(UiKit.t("The front holds: %d%%") % int(100.0 * (1.0 - m.breach / m.breach_need())))
	else:
		parts.append(UiKit.t("They're inside"))
	if m.fortify.get("hidden_room", false) and m.raid_kind == "police":
		parts.append(UiKit.t("ledgers hidden") if m.evidence_moved else UiKit.t("ledgers in the open: HIDE at the box"))
	if m.goal_hold > 0.0:
		parts.append(UiKit.t("they're at the back room") if m.raid_kind == "police" else UiKit.t("they're at the till"))
	return " · ".join(parts)


func say(text: String, kind := "info") -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.OK if kind == "good" else (UiKit.BAD if kind in ["bad", "alarm"] else UiKit.TEXT))
	_banner_t = 4.0


## The raid in a few lines (also used by tests).
static func summary_lines(r: Dictionary) -> Array[String]:
	var out: Array[String] = [UiKit.t("You held the business.") if r.get("result") == "held" else UiKit.t("The raid went against you.")]
	if r.get("safehouse", false):
		out[0] = UiKit.t("You held the safehouse together.") if r.get("result") == "held" else UiKit.t("The safehouse is burned. Move it for free.")
	if r.get("escaped", false):
		out.append(UiKit.t("You slipped out the back."))
	if r.get("kind") == "police" and not r.get("safehouse", false):
		out.append(UiKit.t("The ledgers were in the hidden room: nothing found.") if r.get("evidence_moved", false)
			else (UiKit.t("The police found the ledgers.") if r.get("result") == "lost" else UiKit.t("The police never reached the back.")))
	if not r.get("safehouse", false):
		out.append(UiKit.t("Damage to repair: %d%%") % int(r.get("damage", 0)))
	out.append(UiKit.t("A practice raid: nothing is lost."))
	return out


func _on_ended(r: Dictionary) -> void:
	result_box = PanelContainer.new()
	result_box.name = "Results"
	result_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	result_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	result_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.04, 0.7)
	sb.set_content_margin_all(14)
	sb.set_corner_radius_all(8)
	result_box.add_theme_stylebox_override("panel", sb)
	_layer.add_child(result_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	result_box.add_child(col)
	var lines := summary_lines(r)
	for i in lines.size():
		col.add_child(UiKit.label(lines[i], 26 if i == 0 else 19, UiKit.TEXT if i == 0 else UiKit.MUTED))
	col.add_child(UiKit.button(UiKit.t("Back to the city"), 22, _leave))
	LiveOps.track("raid_end", {"practice": true, "kind": r.get("kind"), "result": r.get("result"), "damage": r.get("damage")})


func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
