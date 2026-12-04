class_name HeistTargetsScreen
extends Control
## The heist targets board (DR-055 AC10, D-1090), on the hideout phone: the World's five targets with their security
## level and whether they are ready or cooling down after a robbery (3 real days), the vault type and how many street
## doors are open. Twists are never shown here: the crew finds them during the job (AC4). A ready target can be played
## for real with your crew on a game server (heist_play, D-1091: the city pays the take), and any target can be run
## as practice with bot crew mates on a quiet, smart or loud plan. Emits `closed`.

signal closed

const HeistScene := preload("res://game/modes/heist/heist_scene.gd")
const TEMPLATES := ["bank_vault", "syndicate_warehouse", "jewellery_exchange", "cargo_ship", "museum"]

var api = SocialApi.new()
var world_id := ""
var targets: Array = []
## Opens the heist scene; tests replace it.
var start_scene := func(_target: String, _plan: String) -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/heist/heist.tscn")
var now_ms := func() -> int: return int(Time.get_unix_time_from_system() * 1000.0)
## Connects to a booked game server ({host, port, token, cert, ticket, mode}); "" when connected. Tests replace it.
var join_match := func(info: Dictionary) -> String:
	return await DevConnect.join(info)
var play_wait_s := 30.0                ## how long to look for a free game server
const DevConnect := preload("res://game/core/dev_connect.gd")
const POLL_S := 2.0
var _body: VBoxContainer
var _message: Label


static func vault_name(v: String) -> String:
	match v:
		"combination": return UiKit.t("Combination vault")
		"time_lock": return UiKit.t("Time-lock vault")
		"keycard": return UiKit.t("Keycard vault")
	return UiKit.t("Vault") if v == "" else v.replace("_", " ").capitalize()


## "Ready" or "Cooling down: 2 d 5 h" (also used by tests).
static func ready_text(t: Dictionary, now: int) -> String:
	if bool(t.get("ready", true)):
		return UiKit.t("Ready")
	var left := maxi(0, int(t.get("cooldown_until", 0)) - now) / 1000
	return UiKit.t("Cooling down: %d d %d h") % [left / 86400, (left % 86400) / 3600]


## The practice list when there is no World (or the city can't be reached): every target, security 0, ready.
static func practice_targets() -> Array:
	var out := []
	for id in TEMPLATES:
		var h := HeistScene.practice_layout(id, 0)
		out.append({"target": id, "name": HeistScene.target_name(id), "security": 0, "ready": true, "practice": true,
			"vault": h.vault_type if h else "", "entries": (h.entries.size() - h.sealed.size()) if h else 0})
	return out


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	var p := UiKit.page("Heist targets")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	_message.name = "Message"
	_body.add_child(_message)
	await refresh()


func refresh() -> void:
	var note := ""
	if world_id == "":
		targets = practice_targets()
		note = UiKit.t("No World joined: practice targets only.")
	else:
		var r: Dictionary = await api.heist_targets(world_id)
		if not is_instance_valid(_body):
			return
		if r.ok and r.data is Dictionary:
			targets = r.data.get("targets", [])
			note = UiKit.t("Your World's targets. A robbed target cools down for 3 days and gets tougher.")
		else:
			targets = practice_targets()
			note = UiKit.t("The city can't be reached: practice targets only.")
	_render(note)


func _render(note: String) -> void:
	for c in _body.get_children():
		if c != _message:
			c.queue_free()
	_message.text = note
	for t in targets:
		_body.add_child(_card(t))


func _card(t: Dictionary) -> Control:
	var id := str(t.get("target", ""))
	var card := UiKit.card()
	card.name = "Target_" + id
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var name_s := str(t.get("name", ""))
	col.add_child(UiKit.label(name_s if name_s != "" else HeistScene.target_name(id), 23, UiKit.TEXT))
	var sec := int(t.get("security", 0))
	var info := UiKit.label(UiKit.t("Security %d of 5 · %s · %d street doors") % [sec, vault_name(str(t.get("vault", ""))), int(t.get("entries", 0))], 17, UiKit.MUTED)
	info.name = "Info"
	col.add_child(info)
	var ready := bool(t.get("ready", true))
	var state := UiKit.label(ready_text(t, now_ms.call()), 17, UiKit.OK if ready else UiKit.WARN)
	state.name = "State"
	col.add_child(state)
	if ready and world_id != "" and not bool(t.get("practice", false)):
		var real := UiKit.button(UiKit.t("Play with your crew"), 20, _play.bind(id))
		real.name = "Play"
		real.custom_minimum_size = Vector2(0, 68)
		col.add_child(real)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	for plan in ["quiet", "smart", "loud"]:
		var b := UiKit.button(HeistScene.plan_name(plan), 18, _go.bind(id, plan))
		b.name = "Practice_" + plan
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 64)
		row.add_child(b)
	col.add_child(UiKit.label(UiKit.t("Practice with bot crew mates: nothing is paid."), 15, UiKit.MUTED))
	return card


func _go(id: String, plan: String) -> void:
	HeistScene.target_next = id
	HeistScene.plan_next = plan
	HeistScene.seed_next = 0
	start_scene.call(id, plan)


## Books a game server for the crew's heist on this target and opens the scene once connected. Crew mates press it
## too and land on the same server. Busy servers: waits up to `play_wait_s`, then says so (no practice fallback:
## a real heist is a crew job).
func _play(id: String) -> void:
	var since := Time.get_ticks_msec()
	while is_instance_valid(_body):
		var r: Dictionary = await api.heist_play(world_id, id)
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
			HeistScene.target_next = id
			HeistScene.online_next = true
			LiveOps.track("heist_open", {"online": true, "target": id})
			start_scene.call(id, "crew")
			return
		if not r.data.get("queued", false) or (Time.get_ticks_msec() - since) / 1000.0 >= play_wait_s:
			break
		UiKit.set_message(_message, UiKit.t("Finding a free city server… %d s") % int((Time.get_ticks_msec() - since) / 1000.0), UiKit.MUTED)
		await get_tree().create_timer(POLL_S).timeout
	if is_instance_valid(_message):
		UiKit.set_message(_message, UiKit.t("No city server is free right now. Try again in a minute."), UiKit.WARN)
