extends Node3D
## A scouting night on a heist target (DR-055 AC1, D-1092). You alone, at night, at the target: the guards walk their
## rounds and the cameras blink, exactly as on the job but without tonight's twists. Hold USE to photograph:
##   aim at a guard (2 s) → his round is logged · aim at a camera (1.5 s) → its cycle is logged ·
##   the keycard desks, the blueprints in the security office, the staff uniform locker (stand next to them) ·
##   a street door's alarm panel → test the alarm (police time noted, but the target goes on alert).
## Seen too long and you are caught: the run ends, the target goes on alert, what you photographed stays. Online the
## findings go to the crew's plan board (heist_scout_finish); offline it is practice and nothing is kept.

const RigScene := preload("res://game/camera/camera_rig.tscn")
const HeistScene := preload("res://game/modes/heist/heist_scene.gd")
const SCOUT_S := 240.0
const NEED := {"guard": 2.0, "camera": 1.5, "keycard": 1.0, "blueprints": 3.0, "locker": 1.5, "alarm": 2.0}

## Set by the plan board (or the targets board for practice) before opening the scene.
static var target_next := ""
static var world_next := ""            ## "" = practice
static var layout_next := {}           ## the city's scout layout; empty = a practice layout of the target
static var token_next := ""

var api = SocialApi.new()
var game: HeistMatch
var rules: HeistRules
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var objective: Label
var detail: Label
var hint: Label
var seen_bar: ProgressBar
var banner: Label
var practice := true
var world_id := ""
var target := ""
var token := ""
var found := {"guards": [], "cameras": [], "keycards": [], "blueprints": false, "disguise": false, "alarm": false}
var caught := false
var ended := false
var time_left := SCOUT_S
var _photo := {"id": "", "s": 0.0}
var _banner_t := 0.0
var _layer: CanvasLayer


func _ready() -> void:
	world_id = world_next
	target = target_next
	token = token_next
	var raw: Dictionary = layout_next
	world_next = ""
	layout_next = {}
	token_next = ""
	var h: HeistLayout = HeistLayout.from_dict(raw) if not raw.is_empty() else null
	practice = h == null or world_id == "" or token == ""
	if h == null:
		h = HeistLayout.practice_for(target, randi() % 1000)
		h = HeistLayout.from_dict(scout_view(h))
	game = HeistMatch.new()
	game.scouting = true
	game.plan = "quiet"
	add_child(game)
	if h == null or not game.setup(h, randi() % 1000000 + 1):
		push_error("SCOUT: no layout")
		return
	rules = game.rules
	player = game.crew[0]
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	_blueprints_desk()
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	var e := game.building.getaway_entry
	if e >= 0:
		var to := game.building.room_center(e) - player.global_position
		controller.yaw = atan2(-to.x, -to.z)   # facing the street door
	add_child(controller)
	_build_ui()
	rules.alarm_raised.connect(func(_why: String) -> void:
		if not found.alarm:
			caught = true
			_finish("caught"))
	SceneFx.install(self, rig, player, game.bodies)
	_announce(UiKit.t("Scouting: %s. Don't get seen.") % HeistScene.target_name(h.template))
	LiveOps.track("heist_scout_start", {"practice": practice, "target": h.template})


## A layout as a scout sees it on an ordinary night (practice; the city sends its own): no twists, no extra guard.
static func scout_view(h: HeistLayout) -> Dictionary:
	var d := h.public_dict()
	var guards := []
	var real := h.guards.size() - (1 if h.twists.has("extra_patrol") else 0)
	for g in real:
		guards.append({"steps": (h.guards[g].steps as Array).duplicate()})
	d.guards = guards
	var cams := []
	for c in h.cameras:
		cams.append({"room": c.room, "on": c.on, "off": maxi(0, c.off - (1 if h.twists.has("power_flicker") else 0)), "always": false})
	d.cameras = cams
	return d


## The blueprints: rolled plans on a desk in the security office.
func _blueprints_desk() -> void:
	if game.layout.security_room < 0:
		return
	var desk := Node3D.new()
	desk.name = "Blueprints"
	game.add_child(desk)
	desk.position = blueprints_pos(game)
	var top := BoxMesh.new()
	top.size = Vector3(1.6, 0.9, 0.8)
	NightKit.mesh(desk, top, NightKit.paint(Color("4a4238"), 0.6), Vector3(0, 0.45, 0))
	var sheet := BoxMesh.new()
	sheet.size = Vector3(0.9, 0.01, 0.6)
	NightKit.mesh(desk, sheet, NightKit.glow_mat(Color("6fa8ff"), 1.2), Vector3(0, 0.91, 0))
	game.props["blueprints"] = desk


static func blueprints_pos(g: HeistMatch) -> Vector3:
	return g.building.room_center(g.layout.security_room) + Vector3(-2.0, 0, -2.0)


# ---------------------------------------------------------------- the photo tool

## What holding USE photographs from here, aiming `aim` (also used by tests): {id, need, text} or {}.
static func photo_target(g: HeistMatch, me: PlayerBody, aim: Vector3, f: Dictionary) -> Dictionary:
	var eye := me.eye_position()
	var at := me.global_position
	var room := g.building.room_at(at)
	var near_rooms := [room] + (Array(g.layout.neighbours(room)) if room >= 0 else Array(g.layout.entries))
	aim = aim.normalized()
	for i in g.guards.size():
		var gb := g.guards[i]
		if (f.guards as Array).has(i) or not gb.is_alive():
			continue
		var to := gb.global_position + Vector3(0, 1.3, 0) - eye
		if to.length() <= 20.0 and aim.dot(to.normalized()) >= 0.95 and near_rooms.has(g.building.room_at(gb.global_position)):
			return {"id": "guard:%d" % i, "need": NEED.guard, "text": UiKit.t("Log this guard's round")}
	for c in g.layout.cameras.size():
		if (f.cameras as Array).has(c) or g.layout.cameras[c].room != room or not g.props.has("cam_%d" % c):
			continue
		var to := (g.props["cam_%d" % c] as Node3D).global_position - eye
		if to.length() <= 14.0 and aim.dot(to.normalized()) >= 0.93:
			return {"id": "camera:%d" % c, "need": NEED.camera, "text": UiKit.t("Photograph this camera's cycle")}
	for id in ["vault", "staff"]:
		var r := g.layout.keycard_vault if id == "vault" else g.layout.keycard_staff
		if r >= 0 and r == room and not (f.keycards as Array).has(id) and g.props.has("keycard_" + id) \
				and _flat(at, (g.props["keycard_" + id] as Node3D).global_position) <= 3.0:
			return {"id": "keycard:" + id, "need": NEED.keycard,
				"text": UiKit.t("Photograph the vault keycard") if id == "vault" else UiKit.t("Photograph the staff keycard")}
	if room >= 0 and room == g.layout.security_room and not f.blueprints and _flat(at, blueprints_pos(g)) <= 3.0:
		return {"id": "blueprints", "need": NEED.blueprints, "text": UiKit.t("Photograph the blueprints")}
	if room >= 0 and room == g.layout.disguise and not f.disguise and _flat(at, g.building.locker_pos()) <= 3.0:
		return {"id": "locker", "need": NEED.locker, "text": UiKit.t("Photograph the staff uniform locker")}
	if not f.alarm:
		for e in g.layout.entries:
			if _flat(at, g.building.entry_door(e)) <= 2.5:
				return {"id": "alarm", "need": NEED.alarm, "text": UiKit.t("Test the alarm (risky: police come sooner on the job)")}
	return {}


## Holding USE on a target for its time records it (also used by tests).
static func record(f: Dictionary, id: String) -> String:
	var parts := id.split(":")
	match parts[0]:
		"guard":
			(f.guards as Array).append(int(parts[1]))
			return UiKit.t("Guard round logged.")
		"camera":
			(f.cameras as Array).append(int(parts[1]))
			return UiKit.t("Camera cycle logged.")
		"keycard":
			(f.keycards as Array).append(parts[1])
			return UiKit.t("Keycard photographed.")
		"blueprints":
			f.blueprints = true
			return UiKit.t("Blueprints photographed.")
		"locker":
			f.disguise = true
			return UiKit.t("Uniform locker found: the smart plan is open.")
		"alarm":
			f.alarm = true
			return UiKit.t("Alarm tested. Get out before the police come.")
	return ""


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ---------------------------------------------------------------- tick and HUD

func _physics_process(dt: float) -> void:
	if rules == null or ended:
		return
	time_left -= dt
	if time_left <= 0.0:
		_finish("time")
		return
	var t := photo_target(game, player, player.aim_direction(), found) if player.is_alive() else {}
	if t.is_empty() or not player.interact_held:
		_photo = {"id": "", "s": 0.0}
		return
	if _photo.id != t.id:
		_photo = {"id": t.id, "s": 0.0}
	_photo.s += dt
	if _photo.s < float(t.need):
		return
	_photo = {"id": "", "s": 0.0}
	_announce(record(found, str(t.id)))
	if t.id == "alarm":
		rules.raise_alarm(UiKit.t("Alarm test"))
		get_tree().create_timer(3.0).timeout.connect(func() -> void: _finish("alarm"))


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	hud = CombatHud.new()
	_layer.add_child(hud)
	hud.attach(player, rig)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.menu_pressed.connect(func() -> void: _finish("left"))
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.custom_minimum_size = Vector2(760, 0)
	box.position.y = 14
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(box)
	objective = UiKit.label("", 24, UiKit.WARN)
	objective.name = "Objective"
	objective.autowrap_mode = TextServer.AUTOWRAP_OFF
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(objective)
	detail = UiKit.label("", 19, UiKit.TEXT)
	detail.name = "Detail"
	detail.autowrap_mode = TextServer.AUTOWRAP_OFF
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(detail)
	seen_bar = ProgressBar.new()
	seen_bar.name = "SeenBar"
	seen_bar.max_value = HeistConfig.SPOT_S
	seen_bar.show_percentage = false
	seen_bar.custom_minimum_size = Vector2(260, 10)
	seen_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiKit.BAD
	seen_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(seen_bar)
	hint = UiKit.label("", 21, UiKit.OK)
	hint.name = "Hint"
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y -= 190
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(hint)
	banner = UiKit.label("", 28, UiKit.TEXT)
	banner.autowrap_mode = TextServer.AUTOWRAP_OFF
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.position.y = 130
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_layer.add_child(banner)


func _process(dt: float) -> void:
	if rules == null or ended:
		return
	var left := int(ceil(time_left))
	objective.text = UiKit.t("Scouting · %d:%02d left") % [left / 60, left % 60]
	detail.text = findings_line(found, game)
	seen_bar.value = rules.spotted
	var t := photo_target(game, player, player.aim_direction(), found)
	if t.is_empty():
		hint.text = ""
	elif _photo.id == t.id:
		hint.text = UiKit.t("Photographing… %d%%") % int(100.0 * _photo.s / float(t.need))
	else:
		hint.text = UiKit.t("Hold USE: %s") % str(t.text)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


## The HUD's tally (also used by tests).
static func findings_line(f: Dictionary, g: HeistMatch) -> String:
	var parts: Array[String] = []
	parts.append(UiKit.t("Guards %d/%d") % [(f.guards as Array).size(), g.guards.size()])
	if not g.layout.cameras.is_empty():
		parts.append(UiKit.t("Cameras %d/%d") % [(f.cameras as Array).size(), g.layout.cameras.size()])
	parts.append(UiKit.t("Keycards %d") % (f.keycards as Array).size())
	parts.append(UiKit.t("Blueprints: yes") if f.blueprints else UiKit.t("Blueprints: no"))
	parts.append(UiKit.t("Locker: found") if f.disguise else UiKit.t("Locker: no"))
	return " · ".join(parts)


func _announce(text: String) -> void:
	if banner == null or text == "":
		return
	banner.text = text
	_banner_t = 4.0
	hud.feed(text)


# ---------------------------------------------------------------- the end

func _finish(reason: String) -> void:
	if ended:
		return
	ended = true
	controller.body = null
	rules.running = false
	LiveOps.track("heist_scout_end", {"reason": reason, "practice": practice, "guards": (found.guards as Array).size(),
		"blueprints": found.blueprints, "caught": caught})
	var p := UiKit.page(UiKit.t("Scouting"))
	p.root.name = "ScoutResults"
	_layer.add_child(p.root)
	(p.back as Button).pressed.connect(_leave)
	var saved := ""
	if not practice:
		var r: Dictionary = await api.heist_scout_finish(world_id, target, token, found, caught)
		if not is_instance_valid(p.body):
			return
		saved = UiKit.t("Saved to your crew's plan board.") if r.ok else str(r.get("error", UiKit.t("The city can't be reached.")))
	for line in result_lines(found, reason, practice):
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))
	if saved != "":
		p.body.add_child(UiKit.label(saved, 19, UiKit.MUTED))


## The result card (also used by tests).
static func result_lines(f: Dictionary, reason: String, was_practice: bool) -> Array[String]:
	var out: Array[String] = []
	match reason:
		"caught": out.append(UiKit.t("You were seen. The target is on alert: police will come sooner on the job."))
		"alarm": out.append(UiKit.t("Alarm tested. The target is on alert, but your crew knows how fast the police come."))
		"time": out.append(UiKit.t("Dawn is coming. Scouting is over for tonight."))
		_: out.append(UiKit.t("You left the target."))
	out.append(UiKit.t("Guard rounds logged: %d") % (f.guards as Array).size())
	out.append(UiKit.t("Cameras logged: %d") % (f.cameras as Array).size())
	out.append(UiKit.t("Keycards photographed: %d") % (f.keycards as Array).size())
	if f.blueprints:
		out.append(UiKit.t("Blueprints photographed."))
	if f.disguise:
		out.append(UiKit.t("Staff uniform locker found."))
	if was_practice:
		out.append(UiKit.t("Practice scouting: nothing is kept."))
	return out


func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
