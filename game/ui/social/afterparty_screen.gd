class_name AfterpartyScreen
extends Control
## Afterparty (CON-001/002, Agent B's B-19): a short room after an online match for the real players who join.
## Who's here, quick reactions (fixed emotes, no typing), and Connect / Vouch on each person. Open for 3 minutes
## after the match; blocked players never appear. Refreshes every POLL_S while open. Emits `closed`.

signal closed
signal rematch_requested              ## CON-003: the vote passed and I tapped "Queue the rematch"

## Set when a rematch was agreed and the player queues it: the lobby starts that online mode at once.
static var requeue_mode := ""

const POLL_S := 2.5
## Server emote ids → words on the buttons (the font can't show emoji).
const EMOTE_LABELS := {"gg": "GG", "wave": "Wave", "clap": "Clap", "laugh": "Haha", "fire": "On fire", "thanks": "Thanks",
	"salute": "Salute", "nice_save": "Nice save", "rematch": "Rematch?", "toast": "Toast", "high_five": "High five"}
## CON-002: these need a person and only happen when that person accepts.
const PAIRED := ["toast", "high_five"]

var api = SocialApi.new()
var match_id := ""
var mode := "last_call"               ## the match's mode, for the rematch queue
var room := {}
var vouched := {}                    ## user id → category given here
var poll_s := POLL_S                 ## tests set 0 (no timer)
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Afterparty")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: await leave())
	_message = UiKit.label("Joining…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	await join()
	if poll_s > 0.0:
		var t := Timer.new()
		t.wait_time = poll_s
		t.autostart = true
		t.timeout.connect(func() -> void: await reload())
		add_child(t)


func join() -> void:
	var r: Dictionary = await api.afterparty_join(match_id)
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	room = r.data
	_render()


func reload() -> void:
	if room.is_empty() or not room.get("open", false):
		return
	var r: Dictionary = await api.afterparty_get(match_id)
	if not is_inside_tree():
		return
	if r.ok:
		room = r.data
		_render()


## "Nova: GG" / "Kite to you: Thanks" — the last few reactions, newest first.
static func reaction_lines(rm: Dictionary, me: String, limit := 6) -> Array:
	var names := {}
	for m in rm.get("members", []):
		names[str(m.get("user_id", ""))] = str(m.get("username", "?"))
	var out := []
	var list: Array = rm.get("reactions", [])
	for i in range(list.size() - 1, -1, -1):
		var r: Dictionary = list[i]
		var waiting: bool = r.get("pending", false) == true
		if waiting and str(r.get("to", "")) == me:
			continue                       # shown in "Waiting for you" with an Accept button
		var who := "You" if str(r.get("from", "")) == me else str(names.get(str(r.get("from", "")), "Someone"))
		var to := str(r.get("to", ""))
		var target := "" if to == "" else (" to you" if to == me else " to " + str(names.get(to, "someone")))
		var line := "%s%s: %s" % [who, target, str(EMOTE_LABELS.get(str(r.get("emote", "")), str(r.get("emote", ""))))]
		out.append(line + (UiKit.t(" (waiting for them to accept)") if waiting else ""))
		if out.size() >= limit:
			break
	return out


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	if not room.get("open", false):
		UiKit.set_message(_message, "This afterparty has ended. See you next match!", UiKit.MUTED)
		return
	var left := maxi(0, int((int(room.get("closes_at", 0)) - int(Time.get_unix_time_from_system() * 1000.0)) / 1000))
	UiKit.set_message(_message, UiKit.t("Open for %d:%02d more. Only real players who joined are here.") % [left / 60, left % 60], UiKit.MUTED)
	_body.add_child(UiKit.section("React"))
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 8)
	bar.add_theme_constant_override("v_separation", 8)
	_body.add_child(bar)
	for e in room.get("emotes", EMOTE_LABELS.keys()):
		var emote := str(e)
		if PAIRED.has(emote):
			continue                       # sent to one person from their card
		bar.add_child(_small(str(EMOTE_LABELS.get(emote, emote)), func() -> void: await react(emote, "")))
	var me := BackendService.user_id
	var offers := offers_for(room, me)
	if not offers.is_empty():
		_body.add_child(UiKit.section("Waiting for you"))
		for o in offers:
			var rid := str(o.reaction_id)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			var l := UiKit.label(o.text, 18, UiKit.TEXT)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			row.add_child(_small("Accept", func() -> void: await accept(rid)))
			_body.add_child(row)
	var lines := reaction_lines(room, me)
	for line in lines:
		_body.add_child(UiKit.label(line, 18, UiKit.TEXT))
	_render_rematch()
	_body.add_child(UiKit.section("Who's here"))
	var members: Array = room.get("members", [])
	if members.size() <= 1:
		_body.add_child(UiKit.label("Just you so far. Others from the match can still join.", 18, UiKit.MUTED))
	for m in members:
		var uid := str(m.get("user_id", ""))
		if uid == me:
			continue
		_body.add_child(_person(uid, str(m.get("username", "?"))))


func _person(uid: String, name: String) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	var l := UiKit.label(name, 22, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(l)
	top.add_child(_small("Wave", func() -> void: await react("wave", uid)))
	if room.get("emotes", PAIRED).has("toast"):
		top.add_child(_small("Toast", func() -> void: await react("toast", uid)))
	if room.get("emotes", PAIRED).has("high_five"):
		top.add_child(_small("High five", func() -> void: await react("high_five", uid)))
	top.add_child(_small("Connect", func() -> void: await connect_to(uid)))
	top.add_child(_small("Invite to party", func() -> void: await invite_to_party(uid)))   # MM-004
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 6)
	col.add_child(tags)
	if vouched.has(uid):
		tags.add_child(UiKit.label(UiKit.t("You vouched: %s") % SocialApi.VOUCH_LABELS[vouched[uid]], 17, UiKit.OK))
	else:
		tags.add_child(UiKit.label("Vouch:", 17, UiKit.MUTED))
		for v in SocialApi.VOUCHES:
			var cat := str(v)
			tags.add_child(_small(SocialApi.VOUCH_LABELS[cat], func() -> void: await vouch(uid, cat)))
	return card


## CON-003: more than half of the real players must vote yes before the time runs out (bots don't vote).
func _render_rematch() -> void:
	_body.add_child(UiKit.section("Rematch"))
	var rm: Variant = room.get("rematch")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if typeof(rm) != TYPE_DICTIONARY:
		_body.add_child(UiKit.label("Play the same lobby again? It happens if more than half of you say yes.", 17, UiKit.MUTED))
		row.add_child(_small("Vote rematch", func() -> void: await vote_rematch(true)))
		_body.add_child(row)
		return
	var r: Dictionary = rm
	match str(r.get("result", "")):
		"requeued":
			if r.get("my_vote") == true:
				_body.add_child(UiKit.label("Rematch on! Everyone who voted yes queues together.", 18, UiKit.OK))
				row.add_child(_small("Queue the rematch", queue_rematch))
			else:
				_body.add_child(UiKit.label("The others are playing a rematch.", 18, UiKit.MUTED))
		"failed":
			_body.add_child(UiKit.label("No rematch this time: not enough yes votes in time.", 18, UiKit.MUTED))
		_:
			var left := maxi(0, int((int(r.get("ends_at", 0)) - int(Time.get_unix_time_from_system() * 1000.0)) / 1000))
			_body.add_child(UiKit.label(UiKit.t("Rematch vote: %d of %d yes needed · %d s left") % [int(r.get("yes", 0)),
				int(r.get("needed", 2)), left], 18, UiKit.TEXT))
			var mine: Variant = r.get("my_vote")
			if mine == null or mine == false:
				row.add_child(_small("Vote yes", func() -> void: await vote_rematch(true)))
			if mine == null or mine == true:
				row.add_child(_small("Vote no", func() -> void: await vote_rematch(false)))
	_body.add_child(row)


func vote_rematch(yes: bool) -> void:
	var r: Dictionary = await api.afterparty_rematch(match_id, yes)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	room["rematch"] = r.data.get("rematch")
	_render()


func queue_rematch() -> void:
	requeue_mode = mode
	rematch_requested.emit()


func _small(text: String, action: Callable) -> Button:
	var b := UiKit.button(text, 17, action)
	b.custom_minimum_size = Vector2(110, 54)
	return b


# ---------------------------------------------------------------- actions (also called by tests)

func react(emote: String, to: String) -> void:
	var r: Dictionary = await api.afterparty_react(match_id, emote, to)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	await reload()


## CON-002: paired emotes sent to me that are still waiting: [{reaction_id, text}] ("Nova offers you a High five").
static func offers_for(rm: Dictionary, me: String) -> Array:
	var names := {}
	for m in rm.get("members", []):
		names[str(m.get("user_id", ""))] = str(m.get("username", "?"))
	var out := []
	for r in rm.get("reactions", []):
		if r.get("pending", false) == true and str(r.get("to", "")) == me and str(r.get("reaction_id", "")) != "":
			var emote := str(r.get("emote", ""))
			out.append({"reaction_id": str(r.reaction_id), "text": UiKit.t("%s offers you a %s") % [
				str(names.get(str(r.get("from", "")), "Someone")), str(EMOTE_LABELS.get(emote, emote))]})
	return out


func accept(reaction_id: String) -> void:
	var r: Dictionary = await api.afterparty_accept(match_id, reaction_id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	await reload()


func connect_to(user_id: String) -> void:
	var r: Dictionary = await api.connection_request(user_id, match_id)
	UiKit.set_message(_message, ("Connected!" if r.data.get("connected", false) else "Request sent.") if r.ok else r.error,
		UiKit.OK if r.ok else UiKit.BAD)


## MM-004 AC1: party up with someone from this Afterparty (the server checks the room and blocks).
func invite_to_party(user_id: String) -> void:
	var r: Dictionary = await api.party_invite(user_id, match_id)
	UiKit.set_message(_message, "Party invite sent." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


func vouch(user_id: String, category: String) -> void:
	var r: Dictionary = await api.vouch_give(user_id, match_id, category)
	if r.ok:
		vouched[user_id] = category
		_render()
	else:
		UiKit.set_message(_message, r.error, UiKit.BAD)


## Leaving is always allowed and takes your reactions with you.
func leave() -> void:
	if not room.is_empty():
		await api.afterparty_leave(match_id)
	closed.emit()
