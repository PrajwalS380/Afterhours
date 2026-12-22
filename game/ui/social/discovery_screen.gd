class_name DiscoveryScreen
extends Control
## Discovery (PRO-003, Agent B's B-20): choose "Just play" (default: nobody finds you here), "Open to meet new
## friends" or "Open to dating" (needs selfie checks, coming later — the server explains). In a mode, see others who
## chose the same and ask to connect. Only usernames, avatars, vibe and level are shown: no photos, names, ages or
## places. Emits `closed`.

signal closed

const MODES := ["just_play", "friends", "dating"]
const MODE_LABELS := ["Just play", "Open to meet", "Open to dating"]

var api = SocialApi.new()
var mode := "just_play"
var people: Array = []
var cursor: Variant = null
var rules_confirmed := false        ## SAF-014: read the rules this visit before Open to dating
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Discover")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.discovery_get()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	mode = str(r.data.get("mode", "just_play"))
	people = []
	cursor = null
	UiKit.set_message(_message, "")
	if mode != "just_play":
		await browse(false)
	_render()


static func mode_hint(m: String) -> String:
	match m:
		"friends": return "You're listed for others who are open to meet. You can go back to Just play any time."
		"dating": return "You're listed for people whose dating choices match yours, both ways."
	return "Nobody can find you here. You meet people by playing."


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	_body.add_child(UiKit.choice(MODES, MODE_LABELS, mode, func(m: String) -> void: await set_mode(m)))
	_body.add_child(UiKit.label(mode_hint(mode), 17, UiKit.MUTED))
	if mode == "just_play":
		return
	_body.add_child(UiKit.section("People open to meet" if mode == "friends" else "People open to dating"))
	if people.is_empty():
		_body.add_child(UiKit.label("Nobody new to show right now. Check back later.", 18, UiKit.MUTED))
	for p in people:
		var uid := str(p.get("user_id", ""))
		var card := UiKit.card()
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(UiKit.label(str(p.get("username", "?")), 22, UiKit.TEXT))
		info.add_child(UiKit.label(person_line(p), 16, UiKit.MUTED))
		if str(p.get("bio", "")) != "":   # PRO-002 AC3
			var bio := UiKit.label(str(p.bio), 16, UiKit.TEXT)
			bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(bio)
		row.add_child(info)
		var b := UiKit.button("Connect", 18, func() -> void: await connect_to(uid))
		b.custom_minimum_size = Vector2(130, 54)
		row.add_child(b)
		_body.add_child(card)
	if cursor != null:
		_body.add_child(UiKit.button("Show more", 19, func() -> void: await browse(true)))


## "Lv 7 · chill, strategic · likes LAST CALL"
static func person_line(p: Dictionary) -> String:
	var parts := ["Lv %d" % int(p.get("level", 1))]
	var vibe: Array = p.get("vibe", []) if typeof(p.get("vibe")) == TYPE_ARRAY else []
	if not vibe.is_empty():
		parts.append(", ".join(vibe.map(func(v: Variant) -> String: return str(v))))
	if str(p.get("favorite_mode", "")) != "":
		parts.append("likes " + str(p.favorite_mode).replace("_", " ").to_upper())
	return " · ".join(parts)


# ---------------------------------------------------------------- actions (also called by tests)

func set_mode(m: String) -> void:
	if m == "dating" and mode != "dating" and not rules_confirmed:
		open_rules()   # SAF-014 AC2: the rules come first; agreeing switches the mode
		_render()      # the toggle stays where it was until then
		return
	var r: Dictionary = await api.discovery_set(m)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		_render()                        # put the toggle back where it was
		if m == "dating":                # SAF-008 (D-1197): the way in, when the selfie check is what's missing
			_body.add_child(UiKit.button("Verify to use Dates", 19, func() -> void: open_verify()))
		return
	await reload()


func open_verify() -> VerifyScreen:
	var v := VerifyScreen.new()
	v.api = api
	add_child(v)
	v.closed.connect(v.queue_free)
	return v


## SAF-014: Community rules before Open to dating.
func open_rules() -> GuidelinesView:
	var g := GuidelinesView.new()
	g.ask_confirm = true
	add_child(g)
	g.closed.connect(g.queue_free)
	g.agreed.connect(func() -> void:
		g.queue_free()
		rules_confirmed = true
		await set_mode("dating"))
	return g


func browse(more: bool) -> void:
	var r: Dictionary = await api.discovery_browse(mode, cursor if more else null)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	people = (people if more else []) + r.data.get("people", [])
	cursor = r.data.get("cursor")
	if more:
		_render()


func connect_to(user_id: String) -> void:
	var r: Dictionary = await api.connection_request(user_id)
	UiKit.set_message(_message, ("Connected!" if r.data.get("connected", false) else "Request sent.") if r.ok else r.error,
		UiKit.OK if r.ok else UiKit.BAD)
