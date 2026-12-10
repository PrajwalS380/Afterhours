class_name SafehouseScreen
extends Control
## The phone's Safehouse page (DR-076 part 2, D-1128). For partners: our hidden place in this World (pick one, move it,
## buy upgrades), how many crews are watching it (never who), its raids, and a practice raid on it. For anyone in a
## crew: the leads the crew has on other people's safehouses (places only, no names, AC3) and a Raid button once
## found. Without a partner it explains what a safehouse is, lists partner requests to answer and the connections you
## could ask (DR-077's rules apply on the server: it gives one answer for every "no"). With a partner: the duo missions
## (DR-076 part 3, D-1134), the last stand and the pair's record and titles. Emits `closed`.

signal closed

const RaidScene := preload("res://game/business/raid_scene.gd")
const C := preload("res://game/business/business_config.gd")
const DuoScene := preload("res://game/business/duo_scene.gd")

var api = SocialApi.new()
var world_id := ""
var house = null                          ## safehouse_get's house (null = none picked)
var partnered := false
var spots: Array = []
var leads: Array = []
var moving := false
var partner_name := ""
var requests: Array = []                  ## partner requests to answer
var connections: Array = []               ## people we could ask
var duo := {}                             ## duo_record
## Opens a practice last stand; tests replace it.
var start_duo := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/business/duo.tscn")
## Opens a practice raid; tests replace it.
var start_raid := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/business/raid.tscn")
var _list: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Safehouse"))
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	p.body.add_child(_wrap(UiKit.label(UiKit.t("A hidden base you share with your partner: armoury, stash, the two-key vault and an escape route. Rivals can find it only by seeing you go in."), 17, UiKit.MUTED)))
	_message = _wrap(UiKit.label("", 17, UiKit.MUTED))
	_message.name = "Message"
	p.body.add_child(_message)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	p.body.add_child(_list)
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	if world_id == "":
		_render()
	else:
		await reload()


func reload() -> void:
	var r: Dictionary = await api.safehouse_get(world_id)
	if not is_inside_tree():
		return
	partnered = r.ok
	house = r.data.get("house") if r.ok and r.data is Dictionary else null
	spots = []
	if partnered and (house == null or moving):
		var s: Dictionary = await api.safehouse_spots(world_id)
		if not is_inside_tree():
			return
		spots = s.data.get("spots", []) if s.ok and s.data is Dictionary else []
	var pg: Dictionary = await api.partner_get()
	if not is_inside_tree():
		return
	var pd = pg.data.get("partner") if pg.ok and pg.data is Dictionary else null
	partner_name = str(pd.get("username", "")) if pd is Dictionary else ""
	requests = []
	connections = []
	duo = {}
	if pd is Dictionary:
		var d: Dictionary = await api.duo_record(world_id)
		if not is_inside_tree():
			return
		duo = d.data if d.ok and d.data is Dictionary else {}
	else:
		var rq: Dictionary = await api.partner_requests()
		if not is_inside_tree():
			return
		requests = rq.data.get("requests", []) if rq.ok and rq.data is Dictionary else []
		var cl: Dictionary = await api.connection_list()
		if not is_inside_tree():
			return
		connections = cl.data.get("connections", []) if cl.ok and cl.data is Dictionary else []
	var l: Dictionary = await api.safehouse_leads(world_id)
	if not is_inside_tree():
		return
	leads = l.data.get("leads", []) if l.ok and l.data is Dictionary else []
	_render()


func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Who's watching, in words (also used by tests).
static func watched_line(n: int) -> String:
	if n <= 0:
		return UiKit.t("Nobody seems to be watching.")
	return UiKit.t("Someone has seen you go in. %d crew(s) may know where it is.") % n


## One lead, without names (also used by tests).
static func lead_line(l: Dictionary) -> String:
	var base := UiKit.t("Someone's safehouse: %s") % str(l.get("name", ""))
	return base + " · " + (UiKit.t("found") if l.get("found", false) else UiKit.t("%d sighting(s), need 2") % int(l.get("clues", 0)))


func _render() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if world_id != "" and not partnered:
		_list.add_child(_wrap(UiKit.label(UiKit.t("A safehouse is for partners. Partners are two connections who have played a duo match together and got to know each other; the crew leads below work without one."), 18, UiKit.TEXT)))
		_partner_asks()
	elif house is Dictionary and not moving:
		_list.add_child(_house_card(house))
	elif partnered:
		_list.add_child(UiKit.section(UiKit.t("Pick a hidden place") if house == null else UiKit.t("Move to")))
		for s in spots:
			var id := str(s.get("id", ""))
			var b := UiKit.button("%s · %s" % [str(s.get("name", "")), UiKit.t(str(C.SAFEHOUSE_NAMES.get(str(s.get("kind", "")), "")))], 18, func() -> void: await pick(id))
			b.name = "Spot_" + id
			b.disabled = bool(s.get("taken", false)) or (house is Dictionary and str(house.get("spot", "")) == id)
			_list.add_child(b)
		if moving:
			var back := UiKit.button(UiKit.t("Stay where we are"), 18, func() -> void:
				moving = false
				_render())
			back.name = "StayPut"
			_list.add_child(back)
	if partner_name != "" or (partnered and world_id != ""):
		_duo_card()
	_list.add_child(UiKit.section(UiKit.t("Your crew's leads")))
	if leads.is_empty():
		_list.add_child(UiKit.label(UiKit.t("No leads. Sightings come from seeing people go into a place."), 16, UiKit.MUTED))
	for l in leads:
		var spot := str(l.get("spot", ""))
		var row := VBoxContainer.new()
		row.name = "Lead_" + spot
		row.add_child(_wrap(UiKit.label(lead_line(l), 17, UiKit.TEXT)))
		if l.get("found", false):
			var raid := UiKit.button(UiKit.t("Raid it"), 18, func() -> void: await call_raid(spot))
			raid.name = "RaidLead_" + spot
			row.add_child(raid)
		_list.add_child(row)
	_list.add_child(UiKit.section(UiKit.t("Practice")))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	_list.add_child(row)
	for k in C.SAFEHOUSE_NAMES:
		var kind: String = k
		var b := UiKit.button(UiKit.t("Defend a %s") % UiKit.t(C.SAFEHOUSE_NAMES[kind]).to_lower(), 18, func() -> void:
			practice_raid(kind, {"shutters": true, "cameras": true, "trap": true}))
		b.name = "Practice_" + kind
		row.add_child(b)


## Partner requests to answer, and connections to ask.
func _partner_asks() -> void:
	if not requests.is_empty():
		_list.add_child(UiKit.section(UiKit.t("Asked to be your partner")))
	for r in requests:
		var from := str(r.get("from", ""))
		var row := HFlowContainer.new()
		row.name = "Request_" + from
		row.add_theme_constant_override("h_separation", 8)
		row.add_child(UiKit.label(str(r.get("username", "")), 18, UiKit.TEXT))
		var yes := UiKit.button(UiKit.t("Accept"), 18, func() -> void: await respond(from, true))
		yes.name = "Accept_" + from
		row.add_child(yes)
		var no := UiKit.button(UiKit.t("Decline"), 18, func() -> void: await respond(from, false))
		no.name = "Decline_" + from
		row.add_child(no)
		_list.add_child(row)
	var people := connections.filter(func(c) -> bool: return c is Dictionary and str(c.get("user_id", "")) != "")
	if people.is_empty():
		return
	_list.add_child(UiKit.section(UiKit.t("Ask a connection")))
	for c in people:
		var id := str(c.get("user_id", ""))
		var b := UiKit.button(UiKit.t("Ask %s") % str(c.get("username", "")), 18, func() -> void: await ask(id))
		b.name = "Ask_" + id
		_list.add_child(b)


## The duo missions: the last stand, the pair's record and titles.
func _duo_card() -> void:
	_list.add_child(UiKit.section(UiKit.t("Duo missions")))
	var rec := duo_line(duo)
	var l := _wrap(UiKit.label(rec, 17, UiKit.MUTED))
	l.name = "DuoRecord"
	_list.add_child(l)
	var b := UiKit.button(UiKit.t("Last stand: back to back (practice)"), 19, func() -> void: practice_stand())
	b.name = "LastStand"
	_list.add_child(b)


## The pair's record in words (also used by tests).
static func duo_line(d: Dictionary) -> String:
	var ls: Dictionary = (d.get("modes", {}) as Dictionary).get("last_stand", {}) if d.get("modes") is Dictionary else {}
	var out := UiKit.t("Last stand: not played yet.") if ls.is_empty() else \
		UiKit.t("Last stand: %d played, %d won, best %d waves.") % [int(ls.get("plays", 0)), int(ls.get("wins", 0)), int(ls.get("best", 0))]
	var titles: Array = d.get("titles", []) if d.get("titles") is Array else []
	if not titles.is_empty():
		out += " " + UiKit.t("Titles: %s") % ", ".join(PackedStringArray(titles.map(func(x) -> String: return str(x))))
	return out


func _house_card(h: Dictionary) -> Control:
	var card := UiKit.card()
	card.name = "House"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	col.add_child(UiKit.label(str(h.get("name", "")), 22, UiKit.TEXT))
	col.add_child(UiKit.label(UiKit.t(str(C.SAFEHOUSE_NAMES.get(str(h.get("kind", "")), ""))), 16, UiKit.MUTED))
	if h.get("burned", false):
		col.add_child(_wrap(UiKit.label(UiKit.t("Burned: they found it. Moving is free."), 18, UiKit.BAD)))
	var w := _wrap(UiKit.label(watched_line(int(h.get("watched", 0))), 17, UiKit.WARN if int(h.get("watched", 0)) > 0 else UiKit.MUTED))
	w.name = "Watched"
	col.add_child(w)
	var fort: Dictionary = h.get("fortify", {}) if h.get("fortify") is Dictionary else {}
	col.add_child(UiKit.section(UiKit.t("Fortify")))
	for u in h.get("upgrades", []):
		var uid := str(u.get("id", ""))
		var built := bool(fort.get(uid, false))
		var name := UiKit.t(str(C.UPGRADE_NAMES.get(uid, uid)))
		var b := UiKit.button((UiKit.t("%s · built") % name) if built else (UiKit.t("%s · %d") % [name, int(u.get("price", 0))]), 18, func() -> void: await fortify(uid))
		b.name = "Fortify_" + uid
		b.disabled = built
		col.add_child(b)
		col.add_child(_wrap(UiKit.label(str(u.get("effect", "")), 15, UiKit.MUTED)))
	for r in (h.get("raids", []) as Array).slice(0, 3):
		col.add_child(UiKit.label("· " + UiKit.t("Raid: %s") % UiKit.t(str(r.get("status", ""))), 16, UiKit.MUTED))
	var drill := UiKit.button(UiKit.t("Practice defending it"), 19, func() -> void: practice_raid(str(h.get("kind", "loft")), fort))
	drill.name = "Drill"
	col.add_child(drill)
	var move := UiKit.button(UiKit.t("Move (free)") if h.get("move_free", false) else UiKit.t("Move · 2000"), 18, func() -> void:
		moving = true
		await reload())
	move.name = "Move"
	col.add_child(move)
	return card


func pick(spot: String) -> void:
	var r: Dictionary = await api.safehouse_pick(world_id, spot)
	if not is_inside_tree():
		return
	if r.ok:
		moving = false
		await reload()
	UiKit.set_message(_message, UiKit.t("Moved in.") if r.ok else str(r.get("error", "")), UiKit.OK if r.ok else UiKit.BAD)


func fortify(upgrade: String) -> void:
	var r: Dictionary = await api.safehouse_fortify(world_id, upgrade)
	if not is_inside_tree():
		return
	if r.ok:
		await reload()
	UiKit.set_message(_message, UiKit.t("Built.") if r.ok else str(r.get("error", "")), UiKit.OK if r.ok else UiKit.BAD)


func call_raid(spot: String) -> void:
	var r: Dictionary = await api.safehouse_raid_call(world_id, spot)
	if not is_inside_tree():
		return
	var text := str(r.get("error", ""))
	if r.ok and r.data is Dictionary:
		text = UiKit.t("Someone's home: the fight is on. Get there.") if r.data.get("fight", false) else UiKit.t("Nobody home. You tossed the place; they'll have to move.")
	UiKit.set_message(_message, text, UiKit.OK if r.ok else UiKit.BAD)
	if r.ok:
		await reload()


func ask(target: String) -> void:
	var r: Dictionary = await api.partner_request(target)
	if not is_inside_tree():
		return
	UiKit.set_message(_message, UiKit.t("Asked. If they say yes, you'll share a safehouse.") if r.ok else str(r.get("error", "")), UiKit.OK if r.ok else UiKit.BAD)


func respond(from: String, accept: bool) -> void:
	var r: Dictionary = await api.partner_respond(from, accept)
	if not is_inside_tree():
		return
	await reload()
	UiKit.set_message(_message, (UiKit.t("You're partners now.") if accept else UiKit.t("Declined. They aren't told.")) if r.ok else str(r.get("error", "")),
		UiKit.OK if r.ok else UiKit.BAD)


func practice_stand() -> void:
	DuoScene.safehouse_next = str(house.get("kind", "basement")) if house is Dictionary else "basement"
	DuoScene.partner_next = partner_name
	start_duo.call()


func practice_raid(kind: String, fort: Dictionary) -> void:
	RaidScene.kind_next = kind
	RaidScene.raid_next = "rival"
	RaidScene.fortify_next = fort.duplicate()
	RaidScene.title_next = ""
	start_raid.call()
