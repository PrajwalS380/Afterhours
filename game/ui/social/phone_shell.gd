class_name PhoneShell
extends Control
## The in-game phone (PHN-001): one place for the social apps — Chats, Calls, Dates, Memories, Contacts, Evidence
## (Case Files and their evidence boards, AC1), Weather (the forecast, SYS-C4), Drift (the Drift memory,
## SYS-C1) and Settings.
## Opens from the lobby. In a match it opens limited (`in_match`): only Chats, read only — no typing in a fight.
## Each app opens over the phone and comes back to it. Emits `closed`; `case_play_requested(case)` when a case from
## the Evidence app should start (the lobby starts the match, as from the Case Files screen).

signal closed
signal case_play_requested(case: Dictionary)

## id, name, what it is
static func apps() -> Array:
	return [["chats", UiKit.t("Chats"), UiKit.t("Messages with your connections")], ["calls", UiKit.t("Calls"), UiKit.t("Voice calls")],
		["dates", UiKit.t("Dates"), UiKit.t("Invites and your dates")], ["memories", UiKit.t("Memories"), UiKit.t("Memory Books with your connections")],
		["contacts", UiKit.t("Contacts"), UiKit.t("Connections, requests, recently played")],
		["evidence", UiKit.t("Evidence"), UiKit.t("Case Files and evidence boards")],
		["weather", UiKit.t("Weather"), UiKit.t("Tonight and the next night, hour by hour")],
		["drift", UiKit.t("Drift"), UiKit.t("Replay the night the island moved")],
		["settings", UiKit.t("Settings"), UiKit.t("Profile and privacy")]]


const GLYPH_OF := {"chats": "chat", "calls": "call", "dates": "heart", "memories": "book", "contacts": "person",
	"evidence": "board", "weather": "cloud", "drift": "wave",
	"settings": "gear"}

var api = SocialApi.new()
var in_match := false
var drift_scene := "res://game/scenes/drift/drift_memory.tscn"   ## tests set ""
var app := ""                        ## the open app ("" = home screen); tests read it
var _body: VBoxContainer
var _message: Label
var _child: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := PhoneKit.frame(PhoneKit.app_name())   # the realistic handset (AC3, D-1139)
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("", 18, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	if in_match:
		await open_app("chats")
	else:
		_home()


func _home() -> void:
	app = ""
	for c in _body.get_children():
		c.queue_free()
	var grid := GridContainer.new()
	grid.columns = 9   # one row on the sideways handset
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 14)
	_body.add_child(grid)
	for a in apps():
		var id: String = a[0]
		var glyph: String = GLYPH_OF[id]
		var tile := PhoneKit.app_icon("%s\n%s" % [a[1], a[2]], glyph, PhoneKit.TILES[glyph])
		tile.name = "App_" + id
		tile.tooltip_text = a[2]
		tile.pressed.connect(func() -> void: await open_app(id))
		grid.add_child(tile)


## Opens one app. Returns the screen it opened (or null for the ones drawn inside the phone).
func open_app(id: String) -> Control:
	if in_match and id != "chats":
		return null
	app = id
	UiKit.set_message(_message, "")
	match id:
		"chats":
			if in_match:
				await _read_only_chats()
				return null
			var c := ConnectionsScreen.new()
			c.tab = ConnectionsScreen.Tab.CHATS
			return _open(c)
		"contacts":
			return _open(ConnectionsScreen.new())
		"dates":
			return _open(DatesScreen.new())
		"settings":
			return _open(ProfileScreen.new())
		"evidence":
			var cf := CaseFilesScreen.new()
			cf.play_requested.connect(func(c: Dictionary) -> void: case_play_requested.emit(c))
			return _open(cf)
		"memories":
			await _memories()
		"weather":
			for c in _body.get_children():
				c.queue_free()
			var w := WeatherApp.new()
			w.api = api
			var world = Settings.get_value("profile", "world_id")
			w.world_id = str(world) if world != null else ""
			w.back.connect(_home)
			_body.add_child(w)
		"drift":   # SYS-C1 AC4: the Drift memory, offline
			if is_inside_tree() and drift_scene != "":
				get_tree().change_scene_to_file(drift_scene)
		"calls":
			for c in _body.get_children():
				c.queue_free()
			_body.add_child(UiKit.label("Voice calls arrive in a later update. For now, message your connections from Chats.", 19, UiKit.MUTED))
			_body.add_child(UiKit.button("‹ Phone", 20, _home))
	return null


func _open(screen: Control) -> Control:
	screen.set("api", api)
	_child = screen
	add_child(screen)
	screen.connect("closed", func() -> void:
		screen.queue_free()
		_child = null
		_home())
	return screen


## In a match: who wrote last and what, newest first. Nothing to type, nothing to tap into.
func _read_only_chats() -> void:
	for c in _body.get_children():
		c.queue_free()
	_body.add_child(UiKit.label("In a match the phone is read only. Reply after the match.", 18, UiKit.WARN))
	var r: Dictionary = await api.chat_threads()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	var threads: Array = r.data.get("threads", [])
	if threads.is_empty():
		_body.add_child(UiKit.label("No messages yet.", 18, UiKit.MUTED))
	for t in threads:
		_body.add_child(UiKit.label(thread_line(t), 19, UiKit.NEON if int(t.get("unread", 0)) > 0 else UiKit.TEXT))


## "nova (2 new): see you at the pier"
static func thread_line(t: Dictionary) -> String:
	var who := str(t.get("with", {}).get("username", "?"))
	var unread := int(t.get("unread", 0))
	var head := who if unread <= 0 else UiKit.t("%s (%d new)") % [who, unread]
	return "%s: %s" % [head, str(t.get("last_text", "")).substr(0, 80)]


## Memories: my connections, each opening our Memory Book.
func _memories() -> void:
	for c in _body.get_children():
		c.queue_free()
	_body.add_child(UiKit.button("‹ Phone", 20, _home))
	var r: Dictionary = await api.connection_list()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	var people: Array = r.data.get("connections", [])
	if people.is_empty():
		_body.add_child(UiKit.label("Memory Books start when you connect with someone.", 18, UiKit.MUTED))
	for p in people:
		var uid := str(p.get("user_id", ""))
		var name := str(p.get("username", "?"))
		_body.add_child(UiKit.button(UiKit.t("Memory Book · %s") % name, 20, func() -> void:
			var mb := MemoryBookScreen.new()
			mb.other_id = uid
			mb.other_name = name
			_open(mb)))
