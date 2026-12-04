class_name ContractsScreen
extends Control
## The contracts board (DR-051 AC1–AC3, D-1084), on the hideout phone: tonight's 3 contracts exactly as the server
## offers them — what it is, where, up to how many minutes, the risk, the pay and which lives it suits — and one tap
## to start (Phone → Contracts → Start: 2 taps, AC2). After 6 done in a real day the server halves the pay; the board
## says so, and shows what a crew job pays instead. Emits `closed`.

signal closed

var api = SocialApi.new()
var world_id := ""
var data := {}
var lastrun := {}                       ## night_lastrun: the Last Run card shows from 3:00 (D-1086)
## Opens the Last Run scene; tests replace it.
var start_last_run := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/last_run/last_run.tscn")
## Opens the contract scene; tests replace it.
var start_scene := func(_c: Dictionary) -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/contracts/contract.tscn")
## Connects to a booked game server ({host, port, token, cert, ticket, mode}); "" when connected. Tests replace it.
var join_match := func(info: Dictionary) -> String:
	return await DevConnect.join(info)
var play_wait_s := 20.0                ## how long to look for a free game server before playing it as practice
var _body: VBoxContainer
var _message: Label

const DevConnect := preload("res://game/core/dev_connect.gd")
const POLL_S := 2.0


static func life_name(id: String) -> String:
	match id:
		"crew_shooter": return UiKit.t("Crew shooter")
		"police": return UiKit.t("Police")
		"reporter": return UiKit.t("Reporter")
	return id.capitalize()


static func risk_name(r: String) -> String:
	match r:
		"low": return UiKit.t("Low risk")
		"high": return UiKit.t("High risk")
	return UiKit.t("Medium risk")


static func risk_color(r: String) -> Color:
	return UiKit.OK if r == "low" else (UiKit.BAD if r == "high" else UiKit.WARN)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	var p := UiKit.page("Contracts")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	_message.name = "Message"
	_body.add_child(_message)
	if world_id == "":
		_message.text = UiKit.t("Join a World to take contracts.")
		return
	await refresh()


func refresh() -> void:
	var r: Dictionary = await api.night_contracts(world_id)
	if not is_instance_valid(_body):
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	data = r.data
	lastrun = {}
	if api.has_method("night_lastrun"):
		var lr: Dictionary = await api.night_lastrun(world_id)
		if not is_instance_valid(_body):
			return
		lastrun = lr.data if lr.ok and lr.data is Dictionary else {}
	_render()


func _render() -> void:
	for c in _body.get_children():
		if c != _message:
			c.queue_free()
	var done := int(data.get("done_today", 0))
	_message.text = UiKit.t("Tonight's contracts · %d done today") % done
	var my_life := str(Settings.get_value("profile", "life"))
	if bool(lastrun.get("active", false)):
		_body.add_child(_last_run_card())
	for c in data.get("contracts", []):
		_body.add_child(_card(c, my_life))
	if done >= 6:
		var half := UiKit.label(UiKit.t("You've done 6 today: contracts now pay half."), 18, UiKit.WARN)
		half.name = "HalfPay"
		_body.add_child(half)
	if int(data.get("crew_job_pay", 0)) > 0:
		var crew := UiKit.label(UiKit.t("Crew jobs pay up to %d.") % int(data.crew_job_pay), 18, UiKit.MUTED)
		crew.name = "CrewJobPay"
		_body.add_child(crew)


func _card(c: Dictionary, my_life: String) -> Control:
	var card := UiKit.card()
	card.name = "Contract_" + str(c.get("id", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UiKit.label(ContractConfig.kind_name(str(c.get("kind", ""))), 23, UiKit.TEXT))
	var where := UiKit.label(UiKit.t("%s · up to %d min") % [str(c.get("district", "")).replace("_", " ").capitalize(), int(c.get("minutes", 0))], 17, UiKit.MUTED)
	where.name = "Where"
	col.add_child(where)
	var risk := UiKit.label(risk_name(str(c.get("risk", ""))), 17, risk_color(str(c.get("risk", ""))))
	risk.name = "Risk"
	col.add_child(risk)
	var lives: Array = c.get("lives", [])
	var names: Array[String] = []
	for l in lives:
		names.append(life_name(str(l)))
	var fit := UiKit.label(UiKit.t("Good for: %s") % ", ".join(names), 16, UiKit.OK if lives.has(my_life) else UiKit.MUTED)
	fit.name = "Fit"
	col.add_child(fit)
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)
	var pay := UiKit.label(UiKit.t("Pays a cache key") if c.get("key", false) == true else UiKit.t("Pay %d") % int(c.get("pay", 0)), 22, UiKit.OK)
	pay.name = "Pay"
	pay.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(pay)
	var go := UiKit.button("Start", 22, func() -> void: await start(c))
	go.name = "Start"
	go.custom_minimum_size = Vector2(150, 64)
	right.add_child(go)
	return card


## The Last Run card (AC5, AC6): caches still out, your crew's 2-cache limit, your key, time to the siren.
func _last_run_card() -> Control:
	var card := UiKit.card()
	card.name = "LastRun"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UiKit.label(UiKit.t("THE LAST RUN"), 24, UiKit.WARN))
	var ls := last_run_lines(lastrun)
	for i in ls.size():
		var l := UiKit.label(ls[i], 17, UiKit.TEXT)
		l.name = "Line%d" % i
		col.add_child(l)
	var go := UiKit.button("Go", 22, func() -> void: _go_last_run())
	go.name = "GoLastRun"
	go.custom_minimum_size = Vector2(150, 64)
	row.add_child(go)
	return card


## The card's lines (also used by tests).
static func last_run_lines(lr: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var caches: Array = lr.get("caches", [])
	var taken := caches.filter(func(c) -> bool: return c is Dictionary and c.get("taken", false) == true).size()
	out.append(UiKit.t("%d caches out, %d still closed") % [caches.size(), caches.size() - taken])
	var crew: Dictionary = lr.get("crew", {}) if lr.get("crew") is Dictionary else {}
	var opened := int(crew.get("opened", 0))
	var most := int(crew.get("max", 2))
	if opened >= most:
		out.append(UiKit.t("Your crew: %d/%d taken (no more tonight)") % [opened, most])
	else:
		out.append(UiKit.t("Your crew: %d/%d taken") % [opened, most])
	var key: Dictionary = lr.get("key", {}) if lr.get("key") is Dictionary else {}
	out.append(UiKit.t("You have tonight's key") if key.get("have", false) == true else UiKit.t("No key yet: take the key contract below"))
	var left_s := maxi(0, int((float(lr.get("siren_at", 0)) - float(lr.get("now", 0))) / 1000.0))
	out.append(UiKit.t("Siren in %d:%02d") % [left_s / 60, left_s % 60])
	return out


func _go_last_run() -> void:
	var online := false
	if api.has_method("night_lastrun_play"):
		online = await _book(func() -> Dictionary: return await api.night_lastrun_play(world_id))
	if not is_instance_valid(_body):
		return
	var scene: GDScript = load("res://game/modes/last_run/last_run_scene.gd")
	var key: Dictionary = lastrun.get("key", {}) if lastrun.get("key") is Dictionary else {}
	scene.set("key_next", key.get("have", false) == true)
	scene.set("online_next", online)
	LiveOps.track("last_run_open", {"online": online})
	start_last_run.call()


## Asks the server for a run token, then opens the contract.
func start(c: Dictionary) -> void:
	var r: Dictionary = await api.night_contract_start(world_id, str(c.get("id", "")))
	if not is_instance_valid(_body):
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	var contract: Dictionary = (r.data.get("contract", c) as Dictionary).duplicate()
	contract["token"] = str(r.data.get("token", ""))
	var online := await _book_server(contract)
	if not is_instance_valid(_body):
		return
	var scene: GDScript = load("res://game/modes/contracts/contract_scene.gd")
	scene.set("kind_next", str(contract.get("kind", "delivery")))
	scene.set("contract_next", contract)
	scene.set("online_next", online)
	LiveOps.track("contract_start", {"kind": str(contract.get("kind", "")), "online": online})
	start_scene.call(contract)


## D-1085: asks the city for a game server to run this contract (it reports the result, so the run pays). Waits up
## to `play_wait_s` while every server is busy; then the contract is played here as practice (no pay), and says so.
func _book_server(contract: Dictionary) -> bool:
	if not api.has_method("night_contract_play"):
		return false
	return await _book(func() -> Dictionary: return await api.night_contract_play(world_id, str(contract.get("token", ""))))


## Polls a booking RPC ({match} | {queued}) until a server is free (then connects) or `play_wait_s` runs out.
func _book(ask: Callable) -> bool:
	var since := Time.get_ticks_msec()
	while is_instance_valid(_body):
		var r: Dictionary = await ask.call()
		if not is_instance_valid(_body):
			return false
		var info: Dictionary = r.data.get("match", {}) if r.ok and r.data is Dictionary and r.data.get("match") is Dictionary else {}
		if not info.is_empty():
			UiKit.set_message(_message, UiKit.t("Connecting to the city…"), UiKit.MUTED)
			var problem: String = await join_match.call(info)
			if problem == "":
				return true
			break
		if not r.ok or not r.data.get("queued", false) or (Time.get_ticks_msec() - since) / 1000.0 >= play_wait_s:
			break
		UiKit.set_message(_message, UiKit.t("Finding a free city server… %d s") % int((Time.get_ticks_msec() - since) / 1000.0), UiKit.MUTED)
		await get_tree().create_timer(POLL_S).timeout
	if is_instance_valid(_message):
		UiKit.set_message(_message, UiKit.t("No city server is free right now: this one is a practice run (no pay)."), UiKit.WARN)
	return false
