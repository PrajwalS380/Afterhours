class_name CrewBankScreen
extends Control
## The crew bank (DR-018 client, D-1051), opened from the crew HQ's armoury lockers. In-game money only: nothing goes
## in or out for real money, ever (AC1). Clean and dirty money are shown apart (AC4).
##   Everyone: balances, the split rule, their daily limit, a withdrawal (above the two-key amount it waits for a
##   second officer, AC3) and their own ledger entries.
##   Officers / leader: the whole ledger, requests waiting for a second key (Approve), freezing a member's withdrawals
##   (AC7) and HQ upgrades. The leader sets the split rule.
## The bank belongs to a World (server: world/crew_bank.ts). Without one (Stage A) the screen says what the bank will do.
## Emits `closed`.

signal closed

const RULES := [["equal", "Equal shares"], ["role", "By rank"], ["contribution", "By what you did"]]
const BANK_PCTS := [0, 10, 20, 30, 50]
## Same ids and prices as the server (BANK_UPGRADES); each one bought raises the HQ a level (DR-013).
const UPGRADES := [["hq_garage", "Bigger garage", 6000], ["hq_workshop", "Workshop", 8000], ["hq_armory", "Armoury lockers", 10000],
	["hq_safehouse", "Safehouse", 15000]]
const KIND_NAMES := {"in": "Loot in", "out": "Withdrawal", "split": "Share paid", "upgrade": "HQ upgrade", "rule": "Split rule",
	"request": "Waiting for a second key", "held": "Held (ban)", "forfeit": "Forfeited", "release": "Released"}

var api = SocialApi.new()
var world_id := ""                   ## "" = no World yet: the bank isn't open
var bank := {}
var crew := {}
var names := {}                      ## user id → username
var dirty := false                   ## the withdrawal is from dirty money
var _body: VBoxContainer
var _message: Label
var _amount: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if world_id == "":
		world_id = str(Settings.get_value("profile", "world_id") if Settings.get_value("profile", "world_id") != null else "")
	var p := UiKit.page("Crew bank")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	p.body.add_child(_body)
	await reload()


## HQ level from the upgrades the crew bought (DR-013: 1 garage … 4 fort annex).
static func hq_level(upgrades: Array) -> int:
	return clampi(1 + upgrades.filter(func(u) -> bool: return str(u).begins_with("hq_")).size(), 1, 4)


func is_officer() -> bool:
	return str(crew.get("my_role", "")) in ["leader", "officer"]


func reload() -> void:
	if world_id == "":
		_render_closed()
		return
	var c: Dictionary = await api.crew_get()
	crew = c.data.get("crew") if c.ok and c.data.get("crew") is Dictionary else {}
	names = {}
	for m in crew.get("members", []):
		names[str(m.get("user_id", ""))] = str(m.get("username", "?"))
	var r: Dictionary = await api.crew_bank_get(world_id)
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		bank = {}
	else:
		bank = r.data
	_render()


# ---------------------------------------------------------------- actions (tests call these)

func withdraw(amount_text: String) -> void:
	var amount := amount_text.strip_edges()
	if not amount.is_valid_int() or int(amount) <= 0:
		UiKit.set_message(_message, "Type a whole amount.", UiKit.BAD)          # whole numbers only (AC8)
		return
	var r: Dictionary = await api.crew_bank_withdraw(world_id, int(amount), dirty)
	var text := "Waiting for a second officer to approve (24 hours)." if r.ok and r.data.get("pending") else "Done."
	if _done(r, text):
		await reload()


func approve(request_id: String) -> void:
	if _done(await api.crew_bank_approve(world_id, request_id), "Approved."):
		await reload()


func set_rule(rule: String, pct: int) -> void:
	if _done(await api.crew_split_set(world_id, rule, pct), "The split rule is saved and logged."):
		await reload()


func freeze(user_id: String, on: bool) -> void:
	if _done(await api.crew_bank_freeze(world_id, user_id, on), "Withdrawals frozen." if on else "Withdrawals allowed again."):
		await reload()


func buy(upgrade: String) -> void:
	var r: Dictionary = await api.crew_upgrade_buy(world_id, upgrade)
	if _done(r, "Waiting for a second officer to approve." if r.ok and r.data.get("pending") else "Upgrade bought."):
		await reload()


func _done(r: Dictionary, ok_text := "") -> bool:
	UiKit.set_message(_message, ok_text if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)
	return r.ok


# ---------------------------------------------------------------- screen

func _clear() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()


func _render_closed() -> void:
	_clear()
	var card := UiKit.card()
	card.name = "BankClosed"
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label("The crew bank opens when your crew plays in a World.", 22, UiKit.WARN))
	for line in ["Loot from jobs goes in, split by the rule your leader picks: equal, by rank, or by what each of you did.",
			"Clean and dirty money are kept apart. Dirty money has to be laundered before it's spent.",
			"Big withdrawals need a second officer. Every coin in or out is in the ledger, with who and when.",
			"In-game money only. Nothing is bought or cashed out for real money, ever."]:
		col.add_child(UiKit.label(line, 18, UiKit.TEXT))
	_body.add_child(card)


func _render() -> void:
	_clear()
	if bank.is_empty():
		return
	var top := UiKit.card()
	top.name = "Balances"
	var col := VBoxContainer.new()
	top.add_child(col)
	col.add_child(UiKit.label(UiKit.t("Clean: %d") % int(bank.get("clean", 0)), 28, UiKit.OK))
	col.add_child(UiKit.label(UiKit.t("Dirty: %d (launder before spending)") % int(bank.get("dirty", 0)), 22, UiKit.WARN))
	var split: Dictionary = bank.get("split", {})
	col.add_child(UiKit.label(UiKit.t("Split: %s · %d%% stays in the bank") % [UiKit.t(_rule_name(str(split.get("rule", "equal")))),
		int(split.get("bank_pct", 0))], 19, UiKit.TEXT))
	var lim: Dictionary = bank.get("limits", {})
	col.add_child(UiKit.label(UiKit.t("Your daily limit: %d · above %d needs a second officer") % [int(lim.get("per_day", 0)),
		int(lim.get("two_key_over", 0))], 18, UiKit.MUTED))
	_body.add_child(top)
	_render_withdraw()
	if is_officer():
		_render_pending()
		_render_upgrades()
		_render_freeze()
	if str(crew.get("my_role", "")) == "leader":
		_render_rule(split)
	_render_ledger()


func _render_withdraw() -> void:
	_body.add_child(UiKit.section("Take money out"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	_amount = LineEdit.new()
	_amount.name = "Amount"
	_amount.placeholder_text = UiKit.t("Amount")
	_amount.custom_minimum_size = Vector2(220, 60)
	_amount.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	row.add_child(_amount)
	row.add_child(UiKit.choice(["clean", "dirty"], ["Clean", "Dirty"], "dirty" if dirty else "clean",
		func(v: String) -> void: dirty = v == "dirty"))
	var go := UiKit.button("Withdraw", 20, func() -> void: await withdraw(_amount.text))
	go.name = "Withdraw"
	row.add_child(go)


func _render_pending() -> void:
	var pending: Array = bank.get("pending", [])
	if pending.is_empty():
		return
	_body.add_child(UiKit.section("Waiting for a second key"))
	for p in pending:
		var id := str(p.get("id", ""))
		var what := UiKit.t("%s wants to take %d%s") % [_name(str(p.get("by", ""))), int(p.get("amount", 0)),
			UiKit.t(" dirty") if p.get("dirty", false) else ""] if str(p.get("kind", "")) == "withdraw" \
			else UiKit.t("%s wants to buy %s") % [_name(str(p.get("by", ""))), _upgrade_name(str(p.get("upgrade", "")))]
		var row := _row(what)
		row.name = "Pending_" + id
		if str(p.get("by", "")) != BackendService.user_id:
			row.add_child(UiKit.button("Approve", 18, func() -> void: await approve(id)))
		else:
			row.add_child(UiKit.label("yours", 16, UiKit.MUTED))


func _render_upgrades() -> void:
	var owned: Array = bank.get("upgrades", [])
	_body.add_child(UiKit.section(UiKit.t("HQ upgrades · the HQ is level %d") % hq_level(owned)))
	for u in UPGRADES:
		var id: String = u[0]
		var row := _row(UiKit.t("%s · %d clean") % [UiKit.t(u[1]), int(u[2])])
		row.name = "Upgrade_" + id
		if id in owned:
			row.add_child(UiKit.label("Bought", 18, UiKit.OK))
		else:
			var b := UiKit.button("Buy", 18, func() -> void: await buy(id))
			b.disabled = int(bank.get("clean", 0)) < int(u[2])
			row.add_child(b)


func _render_freeze() -> void:
	var frozen: Array = bank.get("frozen", [])
	_body.add_child(UiKit.section("Freeze a member's withdrawals"))
	for m in crew.get("members", []):
		var uid := str(m.get("user_id", ""))
		if uid == BackendService.user_id or str(m.get("role", "")) == "leader":
			continue
		var on := uid in frozen
		var row := _row(str(m.get("username", "?")) + (UiKit.t(" · frozen") if on else ""))
		row.name = "Freeze_" + uid
		row.add_child(UiKit.button("Unfreeze" if on else "Freeze", 18, func() -> void: await freeze(uid, not on)))


func _render_rule(split: Dictionary) -> void:
	_body.add_child(UiKit.section("Split rule (leader)"))
	var rule := str(split.get("rule", "equal"))
	var pct := int(split.get("bank_pct", 20))
	var rules := UiKit.choice(RULES.map(func(r: Array) -> String: return r[0]), RULES.map(func(r: Array) -> String: return r[1]),
		rule, func(v: String) -> void: await set_rule(v, pct))
	rules.name = "SplitRule"
	_body.add_child(rules)
	_body.add_child(UiKit.label("Share kept in the crew bank before the split", 17, UiKit.MUTED))
	_body.add_child(UiKit.choice(BANK_PCTS.map(func(n: int) -> String: return str(n)), BANK_PCTS.map(func(n: int) -> String: return "%d%%" % n),
		str(pct), func(v: String) -> void: await set_rule(rule, int(v))))


func _render_ledger() -> void:
	var ledger: Array = bank.get("ledger", [])
	_body.add_child(UiKit.section("Ledger" if is_officer() else "Your ledger entries"))
	if ledger.is_empty():
		_body.add_child(UiKit.label("Nothing yet.", 18, UiKit.MUTED))
	var shown := ledger.slice(maxi(ledger.size() - 30, 0))
	shown.reverse()
	for e in shown:
		_body.add_child(UiKit.label(ledger_line(e, names), 17, UiKit.TEXT))


## One ledger line: when, what, who, amounts (clean / dirty kept apart), why.
static func ledger_line(e: Dictionary, who: Dictionary) -> String:
	var parts: Array[String] = [RoleCallCard.clock(int(e.get("at", 0))), UiKit.t(KIND_NAMES.get(str(e.get("kind", "")), str(e.get("kind", ""))))]
	var by := str(e.get("by", ""))
	if by != "" and by != "server":
		parts.append(str(who.get(by, UiKit.t("a member") if by != "staff" else UiKit.t("staff"))))
	if int(e.get("clean", 0)) != 0:
		parts.append(UiKit.t("%+d clean") % int(e.clean))
	if int(e.get("dirty", 0)) != 0:
		parts.append(UiKit.t("%+d dirty") % int(e.dirty))
	if str(e.get("note", "")) != "":
		parts.append(str(e.note))
	return " · ".join(parts)


func _row(text: String) -> HBoxContainer:
	var card := UiKit.card()
	_body.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var l := UiKit.label(text, 19, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


func _name(id: String) -> String:
	return str(names.get(id, UiKit.t("A member")))


static func _rule_name(id: String) -> String:
	for r in RULES:
		if r[0] == id:
			return r[1]
	return id


static func _upgrade_name(id: String) -> String:
	for u in UPGRADES:
		if u[0] == id:
			return u[1]
	return id
