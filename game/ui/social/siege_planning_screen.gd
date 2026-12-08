class_name SiegePlanningScreen
extends Control
## The phone's Siege page (DR-021 part 4, D-1108): the planning view for a practice Siege of the Fort. Pick a side
## (defend the Fort or attack with your crew), how many attacking crews (1–10, AC1) and players (up to 60, AC2), then
## spend the side's budget on items with caps (AC4: money can't win alone). The order is checked with
## SiegeConfig.check_order and every problem is shown in plain words. Bot crews buy a standard kit. Start opens the
## siege scene. With a World joined, a "This week" card on top shows the weekly siege (D-1109): who holds the Fort
## (its flag colour), the schedule, the attacking crews, and the buttons your rank allows: sign up or leave, accept an
## alliance, defender bots, and placing the shopping list as your crew's real order on the preparation day.
## Emits `closed`.

signal closed

const SiegeScene := preload("res://game/modes/siege/siege_scene.gd")
const DevConnect := preload("res://game/core/dev_connect.gd")
## The practice budget per side (in-game money; the weekly siege spends the crew bank instead).
const BUDGET := {"defend": 40000, "attack": 15000}
const ITEM_NAMES := {"barricade": "Sandbag barricade", "gate_plate": "Gate plate", "mounted_light": "Mounted light",
	"field_post": "Field post", "ladder": "Ladder", "breach_charge": "Breach charge", "smoke": "Smoke"}
## What the bot sides buy (inside caps and budget).
const BOT_DEFEND := {"barricade": 6, "gate_plate": 1, "mounted_light": 4, "field_post": 1}
const BOT_ATTACK := {"breach_charge": 3, "ladder": 1, "smoke": 2}

var api = SocialApi.new()
var world_id := ""
var week := {}                              ## the last siege_board reply ({} offline)
var war_id := ""                            ## set: a war siege on an enemy HQ (DR-052, D-1113) instead of the Fort's week
var war_other := ""                         ## the other crew's name (the page title)
var _week_msg := ""
var now_ms := func() -> int: return int(Time.get_unix_time_from_system() * 1000.0)
var side := "attack"
var crews := 4
var players := 24
var order := {}                             ## kind → count, for your side
var _body: VBoxContainer
## Opens the siege scene; tests replace it.
var start_scene := func() -> void:
	(Engine.get_main_loop() as SceneTree).change_scene_to_file.call_deferred("res://game/modes/siege/siege.tscn")
## Connects to the booked siege server ({host, port, token, cert, ticket, mode}); "" when connected. Tests replace it.
var join_match := func(info: Dictionary) -> String:
	return await DevConnect.join(info)
var play_wait_s := 30.0
const POLL_S := 2.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	order = BOT_ATTACK.duplicate()
	var p := UiKit.page(UiKit.t("Siege of the Fort") if war_id == "" else UiKit.t("War siege: %s") % war_other)
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	_render()
	await refresh_week()


## Loads this week's siege from the city (nothing offline).
func refresh_week() -> void:
	if world_id == "":
		return
	var r: Dictionary
	if war_id == "":
		r = await api.siege_board(world_id)
	else:
		r = await api.war_siege_board(world_id, war_id)
	if not is_instance_valid(_body):
		return
	week = r.data if r.ok and r.data is Dictionary else {}
	if week.is_empty():
		_week_msg = UiKit.t("The city can't be reached: practice only.")
	var my_side := str((week.get("my", {}) as Dictionary).get("side", ""))
	if my_side != "":   # your crew is in this week's siege: plan its side, starting from what it already ordered
		var saved: Dictionary = (week.my as Dictionary).get("order", {})
		if my_side != side:
			side = my_side
			order = (BOT_ATTACK if side == "attack" else BOT_DEFEND).duplicate()
		if not saved.is_empty():
			order = saved.duplicate()
	_render()


func _render() -> void:
	for c in _body.get_children():
		_body.remove_child(c)   # out now, so the new rows keep their names
		c.queue_free()
	if war_id != "":
		_body.add_child(UiKit.label(UiKit.t("A siege of the defending crew's HQ, played like the Fort: walls, courtyard, tower. Breaking in and taking the tower score war points; holding scores for the defenders."), 18, UiKit.MUTED))
	else:
		_body.add_child(UiKit.label(UiKit.t("One crew holds the old Fort; up to 10 crews attack it through the outer walls, the courtyard and the clock tower. Attacking crews fight each other too: the crew holding the tower at the end wins."), 18, UiKit.MUTED))
	if not week.is_empty() or _week_msg != "":
		_body.add_child(_week_card())
	_body.add_child(UiKit.section(UiKit.t("Practice siege")))
	_body.add_child(UiKit.section(UiKit.t("Your side")))
	_body.add_child(UiKit.choice(["attack", "defend"], [UiKit.t("Attack with your crew"), UiKit.t("Defend the Fort")], side,
		func(v: String) -> void:
			side = v
			order = (BOT_ATTACK if side == "attack" else BOT_DEFEND).duplicate()
			_render()))
	_body.add_child(UiKit.section(UiKit.t("Attacking crews")))
	_body.add_child(UiKit.choice(["1", "2", "4", "6", "10"], ["1", "2", "4", "6", "10"], str(crews), func(v: String) -> void:
		crews = int(v)
		players = maxi(players, crews + 2)
		_render()))
	_body.add_child(UiKit.section(UiKit.t("Players")))
	_body.add_child(UiKit.choice(["12", "24", "40", "60"], ["12", "24", "40", "60"], str(players), func(v: String) -> void:
		players = maxi(int(v), crews + 2)
		_render()))
	var shape := SiegeScene.match_shape(players, crews)
	_body.add_child(UiKit.label(UiKit.t("%d defenders · crews of %s · everyone else is a bot") % [shape.defenders,
		", ".join(shape.crews.map(func(n) -> String: return str(n)))], 17, UiKit.MUTED))
	_body.add_child(UiKit.section(UiKit.t("Shopping list")))
	for kind in SiegeConfig.ITEMS:
		var it: Dictionary = SiegeConfig.ITEMS[kind]
		if it.side != "both" and it.side != side:
			continue
		_body.add_child(_item_row(kind, it))
	var check := SiegeConfig.check_order(side, order, int(BUDGET[side]))
	var sum := UiKit.label(UiKit.t("Cost: %d of %d") % [int(check.cost), int(BUDGET[side])], 20, UiKit.OK if check.ok else UiKit.BAD)
	sum.name = "Cost"
	_body.add_child(sum)
	for prob in check.problems:
		_body.add_child(UiKit.label(str(prob), 17, UiKit.BAD))
	_body.add_child(UiKit.label(UiKit.t("Items have caps, so money alone can't win a siege. Kills near a spawn and kills of bots score nothing."), 16, UiKit.MUTED))
	var start := UiKit.button(UiKit.t("Start practice siege"), 26, start_siege)
	start.name = "Start"
	start.disabled = not check.ok
	_body.add_child(start)


## "Sign-up open · siege in 1 d 3 h" and the like (also used by tests).
static func week_state_text(w: Dictionary, now: int) -> String:
	var left := maxi(0, int(w.get("starts_at", 0)) - now) / 1000
	var when := UiKit.t("%d d %d h") % [left / 86400, (left % 86400) / 3600] if left >= 3600 else UiKit.t("%d min") % (left / 60)
	match str(w.get("state", "")):
		"signup": return UiKit.t("Sign-up open · siege in %s") % when
		"prep": return UiKit.t("Preparation day · siege in %s") % when
		"live", "report": return UiKit.t("The siege is on now")
		"done": return UiKit.t("This week's siege is over")
		"booked": return UiKit.t("Booked · siege in %s") % when
		"none": return UiKit.t("No siege booked")
	return ""


## War sieges: the next slots the attackers can book (21:00 India time on the coming days, at least a day ahead).
static func booking_times(now: int) -> Array[int]:
	var out: Array[int] = []
	var day := 86400000
	var first := (now / day) * day + (15 * 3600 + 30 * 60) * 1000   # 15:30 UTC = 21:00 IST
	while out.size() < 3:
		if first >= now + day + 15 * 60000:
			out.append(first)
		first += day
	return out


func _week_card() -> PanelContainer:
	var card := UiKit.card()
	card.name = "Week"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	col.add_child(UiKit.label(UiKit.t("This week") if war_id == "" else UiKit.t("The siege in this war"), 23, UiKit.TEXT))
	if week.is_empty():
		col.add_child(UiKit.label(_week_msg, 17, UiKit.MUTED))
		return card
	var holder = week.get("holder")
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 10)
	if holder is Dictionary:
		var flag := ColorRect.new()   # the holder's flag, as it flies over the Fort on the skyline (AC7)
		flag.name = "Flag"
		flag.color = Color(str(holder.get("colour", "#ffffff")))
		flag.custom_minimum_size = Vector2(28, 20)
		flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hrow.add_child(flag)
		hrow.add_child(UiKit.label((UiKit.t("Held by %s") if war_id == "" else UiKit.t("Defending their HQ: %s")) % str(holder.get("name", "")) + (UiKit.t(" (your crew)") if holder.get("mine", false) else ""), 19))
	else:
		hrow.add_child(UiKit.label(UiKit.t("Nobody holds the Fort yet: the defenders are bots."), 19))
	col.add_child(hrow)
	var st := UiKit.label(week_state_text(week, now_ms.call()), 18, UiKit.WARN)
	st.name = "State"
	col.add_child(st)
	var att: Array = week.get("attackers", [])
	var names := att.map(func(a: Dictionary) -> String: return "%s (%d)" % [str(a.get("name", "")), int(a.get("size", 0))])
	var al := UiKit.label(UiKit.t("Attacking (%d of %d): %s") % [att.size(), int(week.get("max_crews", 10)), ", ".join(names) if not names.is_empty() else UiKit.t("nobody yet")], 17, UiKit.MUTED)
	al.name = "Attackers"
	col.add_child(al)
	var allies: Array = week.get("allies", [])
	if not allies.is_empty():
		col.add_child(UiKit.label(UiKit.t("The holder's allies: %s") % ", ".join(allies), 17, UiKit.MUTED))
	var my: Dictionary = week.get("my", {})
	var state := str(week.get("state", ""))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	col.add_child(row)
	var add := func(id: String, text: String, on: Callable) -> void:
		var b := UiKit.button(text, 19, on)
		b.name = id
		b.custom_minimum_size = Vector2(0, 60)
		row.add_child(b)
	if my.get("officer", false) and state == "signup":
		if str(my.get("side", "")) == "":
			add.call("SignUp", UiKit.t("Sign up to attack"), func() -> void: week_action("siege_signup"))
		elif str(my.get("side", "")) == "attack":
			add.call("Leave", UiKit.t("Leave the siege"), func() -> void: week_action("siege_withdraw"))
	if my.get("invited", false) and my.get("leader", false):
		add.call("AcceptAlly", UiKit.t("Join the defenders"), func() -> void: week_action("siege_ally_accept"))
	if war_id != "" and state == "none" and my.get("officer", false) and str(my.get("side", "")) == "attack":
		for at in booking_times(now_ms.call()):
			var when := Time.get_datetime_string_from_unix_time(at / 1000 + 19800, true).left(16)   # India time
			add.call("Book%d" % (row.get_child_count()), UiKit.t("Book: %s") % when, func() -> void: book_war_siege(at))
	if holder is Dictionary and holder.get("mine", false) and my.get("leader", false) and state in ["signup", "prep", "booked"]:
		var bots_on := bool(week.get("bots", false))
		add.call("Bots", ("✓ " if bots_on else "") + UiKit.t("Fill empty seats with bots"), func() -> void: set_bots(not bots_on))
	if state == "live" and str(my.get("side", "")) != "":
		add.call("JoinSiege", UiKit.t("Join the siege now"), join_siege)
	if my.get("officer", false) and state == "prep" and str(my.get("side", "")) != "":
		add.call("PlaceOrder", UiKit.t("Pay for this shopping list (crew bank)"), place_order)
		col.add_child(UiKit.label(UiKit.t("Ordered: %d · crew bank: %d") % [int(my.get("cost", 0)), int(my.get("bank", 0))], 17, UiKit.MUTED))
	var msg := UiKit.label(_week_msg, 17, UiKit.MUTED)
	msg.name = "WeekMessage"
	col.add_child(msg)
	return card


## This week's siege is on: get the siege server (the first of the line-up books it) and go in. Busy servers: waits
## up to `play_wait_s`, then says so.
func join_siege() -> void:
	var since := Time.get_ticks_msec()
	while is_inside_tree():
		var r: Dictionary
		if war_id == "":
			r = await api.siege_play(world_id)
		else:
			r = await api.war_siege_play(world_id, war_id)
		if not r.ok:
			_week_msg = str(r.get("error", UiKit.t("The city can't be reached.")))
			break
		var info: Dictionary = r.data.get("match", {}) if r.data is Dictionary and r.data.get("match") is Dictionary else {}
		if not info.is_empty():
			_set_week_msg(UiKit.t("Connecting to the Fort…"))
			var problem: String = await join_match.call(info)
			if problem != "":
				_week_msg = problem
				break
			SiegeScene.online_next = true
			LiveOps.track("siege_open", {"online": true, "side": str((week.get("my", {}) as Dictionary).get("side", ""))})
			start_scene.call()
			return
		if not r.data.get("queued", false) or (Time.get_ticks_msec() - since) / 1000.0 >= play_wait_s:
			_week_msg = UiKit.t("No city server is free right now. Try again in a minute.")
			break
		_set_week_msg(UiKit.t("Finding the siege server… %d s") % int((Time.get_ticks_msec() - since) / 1000.0))
		await get_tree().create_timer(POLL_S).timeout
	if is_inside_tree():
		await refresh_week()


func _set_week_msg(text: String) -> void:
	_week_msg = text
	var l := find_child("WeekMessage", true, false) as Label
	if l:
		l.text = text


func book_war_siege(at: int) -> void:
	var r: Dictionary = await api.war_siege_book(world_id, war_id, at)
	_week_msg = UiKit.t("Booked.") if r.ok else str(r.get("error", UiKit.t("That didn't work.")))
	await refresh_week()


func week_action(action: String) -> void:
	var r: Dictionary = await api.siege_action(action, world_id)
	_week_msg = UiKit.t("Done.") if r.ok else str(r.get("error", UiKit.t("That didn't work.")))
	await refresh_week()


func set_bots(on: bool) -> void:
	var r: Dictionary
	if war_id == "":
		r = await api.siege_bots(world_id, on)
	else:
		r = await api.war_siege_bots(world_id, war_id, on)
	_week_msg = "" if r.ok else str(r.get("error", UiKit.t("That didn't work.")))
	await refresh_week()


## Pays for the shopping list as the crew's real order (the server charges or refunds the difference).
func place_order() -> void:
	var r: Dictionary
	if war_id == "":
		r = await api.siege_order(world_id, order)
	else:
		r = await api.war_siege_order(world_id, war_id, order)
	_week_msg = UiKit.t("Order placed: %d paid from the crew bank.") % int((r.data as Dictionary).get("charged", 0)) if r.ok and r.data is Dictionary \
		else str(r.get("error", UiKit.t("That didn't work.")))
	await refresh_week()


func _item_row(kind: String, it: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Item_" + kind
	row.add_theme_constant_override("separation", 10)
	var n := int(order.get(kind, 0))
	var l := UiKit.label(UiKit.t("%s · %d each · %d/%d") % [UiKit.t(ITEM_NAMES.get(kind, kind)), int(it.price), n, int(it.cap)], 19)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var minus := UiKit.button("−", 24, func() -> void: change(kind, -1))
	minus.name = "Minus"
	minus.custom_minimum_size = Vector2(64, 56)
	minus.disabled = n <= 0
	row.add_child(minus)
	var plus := UiKit.button("+", 24, func() -> void: change(kind, 1))
	plus.name = "Plus"
	plus.custom_minimum_size = Vector2(64, 56)
	plus.disabled = n >= int(it.cap)
	row.add_child(plus)
	return row


## One more or one fewer of an item (inside 0..cap).
func change(kind: String, by: int) -> void:
	order[kind] = clampi(int(order.get(kind, 0)) + by, 0, int(SiegeConfig.ITEMS[kind].cap))
	_render()


## Everything the scene needs: your side's order, the bots' standard kits for the rest.
func items() -> Dictionary:
	var attack := []
	for c in crews:
		attack.append(order.duplicate() if side == "attack" and c == 0 else BOT_ATTACK.duplicate())
	return {"defend": order.duplicate() if side == "defend" else BOT_DEFEND.duplicate(), "attack": attack}


func start_siege() -> void:
	if not SiegeConfig.check_order(side, order, int(BUDGET[side])).ok:
		return
	SiegeScene.side_next = side
	SiegeScene.crews_next = crews
	SiegeScene.players_next = players
	SiegeScene.items_next = items()
	start_scene.call()
