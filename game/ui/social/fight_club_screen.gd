class_name FightClubScreen
extends Control
## The phone's Fight club page (DR-019 part 2, D-1115): the venue (the basement under the fish market), the bracket
## size (8 or 16: everyone there fights, seeded by rating), the house rules in plain words, and the stairs down.
## Offline this is a practice night against bots. With a World character (DR-019 part 3, D-1116) there is also the
## city's fight night: a game server shared with everyone in the World who goes down in the next few minutes, a real
## purse, rating and titles. Emits `closed`.

signal closed

const FightClubScene := preload("res://game/modes/fight_club/fight_club_scene.gd")
const DevConnect := preload("res://game/core/dev_connect.gd")
const POLL_S := 2.0

var bracket_size := 8
var api = SocialApi.new()
var world_id := ""
## Connects to a booked game server ({host, port, token, cert, ticket, mode}); "" when connected. Tests replace it.
var join_match := func(info: Dictionary) -> String:
	return await DevConnect.join(info)
var play_wait_s := 40.0
var _body: VBoxContainer
var _message: Label
var _record: Label
## Opens the fight club scene; tests replace it.
var start_scene := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/fight_club/fight_club.tscn")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Fight club"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	var card := UiKit.card()
	card.name = "Venue"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.label(UiKit.t("The basement under the fish market"), 22, UiKit.TEXT))
	col.add_child(UiKit.label(UiKit.t("A cage under work lamps, warm-up ropes, wet concrete. Down the stairs behind the ice sellers."), 17, UiKit.MUTED))
	_body.add_child(card)
	_body.add_child(UiKit.section(UiKit.t("Bracket")))
	var pick := UiKit.choice(["8", "16"], [UiKit.t("8 fighters"), UiKit.t("16 fighters")], str(bracket_size), func(v: String) -> void: bracket_size = int(v))
	pick.name = "Size"
	_body.add_child(pick)
	_body.add_child(UiKit.section(UiKit.t("House rules")))
	for line in rules_lines():
		_body.add_child(UiKit.label("· " + line, 17, UiKit.TEXT))
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	if world_id != "":
		_body.add_child(UiKit.section(UiKit.t("Tonight in the city")))
		_record = UiKit.label(UiKit.t("Loading your record…"), 17, UiKit.MUTED)
		_record.name = "Record"
		_body.add_child(_record)
		var city := UiKit.button(UiKit.t("Fight night (real purse)"), 24, play_city)
		city.name = "City"
		city.custom_minimum_size = Vector2(0, 72)
		_body.add_child(city)
		_load_record()
	var go := UiKit.button(UiKit.t("Practice night (bots)") if world_id != "" else UiKit.t("Go down the stairs"), 22 if world_id != "" else 24, start)
	go.name = "Start"
	go.custom_minimum_size = Vector2(0, 64 if world_id != "" else 72)
	_body.add_child(go)
	_message = UiKit.label("", 18, UiKit.MUTED)
	_message.name = "Message"
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(_message)


## One line for my fight record: rating, nights, wins and titles.
static func record_line(f: Dictionary) -> String:
	var line := UiKit.t("Rating %d · %d nights · %d bouts won of %d") % [int(f.get("rating", 1000)), int(f.get("nights", 0)),
		int(f.get("wins", 0)), int(f.get("bouts", 0))]
	var titles: Array = f.get("titles", []) if f.get("titles") is Array else []
	if not titles.is_empty():
		line += "\n" + UiKit.t("Titles: %s") % ", ".join(PackedStringArray(titles.map(func(t) -> String: return str(t))))
	return line


func _load_record() -> void:
	var r: Dictionary = await api.fight_profile(world_id)
	if not is_instance_valid(_record):
		return
	if r.ok and r.data is Dictionary:
		_record.text = record_line(r.data)
	else:
		_record.text = UiKit.t("No fights on record yet.")


static func rules_lines() -> Array[String]:
	return [
		UiKit.t("Everyone in the venue is in the bracket, seeded by rating. There are no seats: between bouts you spar in the warm-up ropes."),
		UiKit.t("A bout is up to 2 rounds of 60 seconds. A knockout ends it; otherwise the judges count clean hits and throws."),
		UiKit.t("Only fights in the cage and with your sparring partner count. Hit anyone else and you're thrown out."),
		UiKit.t("No betting of any kind. The purse comes from the organiser."),
		UiKit.t("Fight clubs are illegal: every bout raises your Heat."),
		UiKit.t("Knockouts, never injuries: nobody dies in a fight club."),
	]


func start() -> void:
	FightClubScene.size_next = bracket_size
	FightClubScene.online_next = false
	start_scene.call()


## Goes down to the World's fight night: books (or joins) the night's game server and opens the scene once connected.
## The bracket size is the server's (everyone who came, 8 or 16). Busy servers: waits up to `play_wait_s`.
func play_city() -> void:
	var since := Time.get_ticks_msec()
	while is_instance_valid(_body):
		var r: Dictionary = await api.fight_night_play(world_id)
		if not is_instance_valid(_body):
			return
		if not r.ok:
			UiKit.set_message(_message, str(r.get("error", UiKit.t("The city can't be reached."))), UiKit.BAD)
			return
		var info: Dictionary = r.data.get("match", {}) if r.data is Dictionary and r.data.get("match") is Dictionary else {}
		if not info.is_empty():
			UiKit.set_message(_message, UiKit.t("Going down the stairs…"), UiKit.MUTED)
			var problem: String = await join_match.call(info)
			if not is_instance_valid(_body):
				return
			if problem != "":
				UiKit.set_message(_message, problem, UiKit.BAD)
				return
			FightClubScene.online_next = true
			LiveOps.track("fight_night_open", {"online": true})
			start_scene.call()
			return
		if not r.data is Dictionary or not r.data.get("queued", false) or (Time.get_ticks_msec() - since) / 1000.0 >= play_wait_s:
			break
		var msg := str(r.data.get("message", "")) if r.data.get("message") != null else ""
		UiKit.set_message(_message, (msg if msg != "" else UiKit.t("Finding the venue…")) + " " + UiKit.t("%d s") % int((Time.get_ticks_msec() - since) / 1000.0), UiKit.MUTED)
		await get_tree().create_timer(POLL_S).timeout
	if is_instance_valid(_message):
		UiKit.set_message(_message, UiKit.t("Every venue is busy right now. Try again in a minute."), UiKit.WARN)
