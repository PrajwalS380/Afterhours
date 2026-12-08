class_name HeistPlanScreen
extends Control
## The heist plan board for one target (DR-055 AC1, AC2; D-1092), opened from the targets board. It shows what the
## crew found on its scouting nights (guard rounds, cameras, keycards, blueprints, the uniform locker, a bribed
## worker, the alarm test), which plans that opens and what each locked plan still needs. From here the crew scouts
## tonight, bribes a worker (a fixed price shown on the button before paying, D-200), picks the plan and books the
## job on a game server. Emits `closed`.

signal closed

const HeistScene := preload("res://game/modes/heist/heist_scene.gd")
const ScoutScene := preload("res://game/modes/heist/heist_scout_scene.gd")
const DevConnect := preload("res://game/core/dev_connect.gd")
const POLL_S := 2.0

var api = SocialApi.new()
var world_id := ""
var target := ""
var board := {}
## Opens a scene; tests replace them.
var start_scout := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/heist/heist_scout.tscn")
var start_heist := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/heist/heist.tscn")
## Connects to a booked game server ({host, port, token, cert, ticket, mode}); "" when connected. Tests replace it.
var join_match := func(info: Dictionary) -> String:
	return await DevConnect.join(info)
var play_wait_s := 30.0
var _body: VBoxContainer
var _message: Label
var _bribe_armed := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(HeistScene.target_name(target))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	_message.name = "Message"
	_body.add_child(_message)
	await refresh()


func refresh() -> void:
	var r: Dictionary = await api.heist_scout_board(world_id, target)
	if not is_instance_valid(_body):
		return
	if not r.ok or not r.data is Dictionary:
		UiKit.set_message(_message, str(r.get("error", UiKit.t("The city can't be reached."))), UiKit.BAD)
		return
	_show(r.data, "")


func _show(b: Dictionary, note: String) -> void:
	board = b
	_bribe_armed = false
	for c in _body.get_children():
		if c != _message:
			c.queue_free()
	_message.text = note
	var nights := UiKit.label(nights_line(b), 19, UiKit.TEXT)
	nights.name = "Nights"
	_body.add_child(nights)
	var found := UiKit.card()
	found.name = "Findings"
	var col := VBoxContainer.new()
	found.add_child(col)
	col.add_child(UiKit.label(UiKit.t("WHAT YOUR CREW FOUND"), 18, UiKit.WARN))
	for line in findings_lines(b):
		col.add_child(UiKit.label(line, 17, UiKit.TEXT))
	_body.add_child(found)
	_body.add_child(UiKit.label(UiKit.t("THE PLAN"), 18, UiKit.WARN))
	var plans: Dictionary = b.get("plans", {}) if b.get("plans") is Dictionary else {}
	for id in ["quiet", "smart", "loud"]:
		var st: Dictionary = plans.get(id, {}) if plans.get(id) is Dictionary else {}
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := UiKit.label(plan_line(id, st), 17, UiKit.TEXT if st.get("ok", false) else UiKit.MUTED)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(l)
		var chosen: bool = str(b.get("plan", "loud")) == id
		var pick := UiKit.button(UiKit.t("Chosen") if chosen else UiKit.t("Choose"), 18, _pick.bind(id))
		pick.name = "Plan_" + id
		pick.disabled = chosen or not st.get("ok", false)
		pick.custom_minimum_size = Vector2(150, 60)
		row.add_child(pick)
		_body.add_child(row)
	var scout := UiKit.button(UiKit.t("Scout tonight"), 20, _scout)
	scout.name = "Scout"
	scout.disabled = not b.get("can_scout", false) or not b.get("ready", true)
	scout.custom_minimum_size = Vector2(0, 64)
	_body.add_child(scout)
	var f: Dictionary = b.get("found", {}) if b.get("found") is Dictionary else {}
	if not f.get("insider", false):
		var bribe := UiKit.button(bribe_text(int(b.get("bribe_cost", 0)), false), 18, _bribe)
		bribe.name = "Bribe"
		bribe.custom_minimum_size = Vector2(0, 60)
		_body.add_child(bribe)
	var play := UiKit.button(UiKit.t("Play with your crew"), 22, _play)
	play.name = "Play"
	play.disabled = not b.get("ready", true)
	play.custom_minimum_size = Vector2(0, 72)
	_body.add_child(play)


## "Scouting nights: 1 of 3 · tonight is a scouting night" (also used by tests).
static func nights_line(b: Dictionary) -> String:
	var s := UiKit.t("Scouting nights: %d of %d") % [int(b.get("nights_used", 0)), int(b.get("nights_max", 3))]
	if b.get("scouted_tonight", false):
		s += " · " + UiKit.t("tonight is a scouting night")
	elif not b.get("can_scout", true):
		s += " · " + UiKit.t("no scouting nights left")
	return s


## The findings card (also used by tests).
static func findings_lines(b: Dictionary) -> Array[String]:
	var f: Dictionary = b.get("found", {}) if b.get("found") is Dictionary else {}
	var out: Array[String] = []
	out.append(UiKit.t("Guard rounds logged: %d of %d") % [int(f.get("guards", 0)), int(f.get("guards_total", 0))])
	if int(f.get("cameras_total", 0)) > 0:
		out.append(UiKit.t("Cameras logged: %d of %d") % [int(f.get("cameras", 0)), int(f.get("cameras_total", 0))])
	var cards: Array = f.get("keycards", []) if f.get("keycards") is Array else []
	var names: Array[String] = []
	if cards.has("vault"):
		names.append(UiKit.t("vault card"))
	if cards.has("staff"):
		names.append(UiKit.t("staff card"))
	out.append(UiKit.t("Keycards photographed: %s") % ", ".join(names) if not names.is_empty() else UiKit.t("Keycards photographed: none yet"))
	out.append(UiKit.t("Blueprints: photographed") if f.get("blueprints", false) else UiKit.t("Blueprints: not yet (in the security office)"))
	out.append(UiKit.t("Staff uniform locker: found") if f.get("disguise", false) else UiKit.t("Staff uniform locker: not found yet"))
	if f.get("insider", false):
		out.append(UiKit.t("A bribed worker leaves you a staff uniform."))
	if f.get("alarm", false):
		var s := int(f.get("police_s", 0))
		out.append(UiKit.t("Alarm tested: police answer in %d:%02d") % [s / 60, s % 60])
	if int(b.get("alert", 0)) > 0:
		out.append(UiKit.t("The target is on alert: police will come sooner on the job."))
	return out


## One plan's line: ready, or what it still needs (also used by tests).
static func plan_line(id: String, st: Dictionary) -> String:
	var name := HeistScene.plan_name(id)
	if st.get("ok", false):
		return UiKit.t("%s · ready") % name
	var need: Array[String] = []
	for m in (st.get("missing", []) if st.get("missing") is Array else []):
		var ms := str(m)
		if ms == "blueprints":
			need.append(UiKit.t("the blueprints"))
		elif ms == "uniform_or_insider":
			need.append(UiKit.t("the uniform locker or a bribed worker"))
		elif ms.begins_with("guard_rounds:"):
			var n := int(ms.get_slice(":", 1))
			need.append(UiKit.t("1 more guard round") if n == 1 else UiKit.t("%d more guard rounds") % n)
	return UiKit.t("%s · needs %s") % [name, ", ".join(need)]


## The bribe button says what it buys and costs before anything is paid (D-200); the second tap pays.
static func bribe_text(cost: int, armed: bool) -> String:
	if armed:
		return UiKit.t("Tap again to pay %d money") % cost
	return UiKit.t("Bribe a worker (%d money): a staff uniform is left for your crew") % cost


func _pick(id: String) -> void:
	var r: Dictionary = await api.heist_plan_set(world_id, target, id)
	if not is_instance_valid(_body):
		return
	if r.ok and r.data is Dictionary:
		_show(r.data, "")
	else:
		UiKit.set_message(_message, str(r.get("error", "")), UiKit.BAD)


func _bribe() -> void:
	var b := _body.find_child("Bribe", true, false) as Button
	if not _bribe_armed:
		_bribe_armed = true
		if b:
			b.text = bribe_text(int(board.get("bribe_cost", 0)), true)
		return
	var r: Dictionary = await api.heist_scout_bribe(world_id, target)
	if not is_instance_valid(_body):
		return
	if r.ok and r.data is Dictionary:
		_show(r.data, UiKit.t("A worker will leave a staff uniform for your crew."))
		LiveOps.track("heist_bribe", {"target": target})
	else:
		_bribe_armed = false
		UiKit.set_message(_message, str(r.get("error", "")), UiKit.BAD)


func _scout() -> void:
	var r: Dictionary = await api.heist_scout_start(world_id, target)
	if not is_instance_valid(_body):
		return
	if not r.ok or not r.data is Dictionary or not r.data.get("layout") is Dictionary:
		UiKit.set_message(_message, str(r.get("error", UiKit.t("The city can't be reached."))), UiKit.BAD)
		return
	ScoutScene.target_next = target
	ScoutScene.world_next = world_id
	ScoutScene.layout_next = r.data.layout
	ScoutScene.token_next = str(r.data.get("token", ""))
	start_scout.call()


## Books a game server for the crew's heist and opens the scene once connected; crew mates who press it land on the
## same server. Busy servers: waits up to `play_wait_s`, then says so.
func _play() -> void:
	var since := Time.get_ticks_msec()
	while is_instance_valid(_body):
		var r: Dictionary = await api.heist_play(world_id, target)
		if not is_instance_valid(_body):
			return
		if not r.ok:
			UiKit.set_message(_message, str(r.get("error", UiKit.t("The city can't be reached."))), UiKit.BAD)
			return
		var info: Dictionary = r.data.get("match", {}) if r.data is Dictionary and r.data.get("match") is Dictionary else {}
		if not info.is_empty():
			UiKit.set_message(_message, UiKit.t("Connecting to the city…"), UiKit.MUTED)
			var problem: String = await join_match.call(info)
			if not is_instance_valid(_body):
				return
			if problem != "":
				UiKit.set_message(_message, problem, UiKit.BAD)
				return
			HeistScene.target_next = target
			HeistScene.online_next = true
			LiveOps.track("heist_open", {"online": true, "target": target, "plan": str(board.get("plan", ""))})
			start_heist.call()
			return
		if not r.data.get("queued", false) or (Time.get_ticks_msec() - since) / 1000.0 >= play_wait_s:
			break
		UiKit.set_message(_message, UiKit.t("Finding a free city server… %d s") % int((Time.get_ticks_msec() - since) / 1000.0), UiKit.MUTED)
		await get_tree().create_timer(POLL_S).timeout
	if is_instance_valid(_message):
		UiKit.set_message(_message, UiKit.t("No city server is free right now. Try again in a minute."), UiKit.WARN)
