class_name AccountScreen
extends Control
## "Your trust, account notices and your data":
##   • Your trust (TRU-002, Agent B's B-12): your Trust Level 0–5, what it unlocks and what gets you to the next one.
##     Only you can see it.
##   • Account notices (SAF-011, B-11): active restrictions and warnings, with an appeal for each restriction.
##   • Playing online (MM-009, B-18): a short wait after leaving matches early, or a warning after the first time.
##   • My reports and grievances (SAF-012, B-23): complaints to our grievance officer, with a reference number,
##     the deadline we work to, and our reply.
##   • Where you're signed in (ACC-008, B-side D-166): each app install with when it was last used, and
##     "Sign out everywhere" (ends every session; use it from another phone if one is lost).
##   • Your purchases (ECO-011, D-1183): every item bought, Night Pass, coin pack (with the real-money amount) and
##     refund, newest first; refunded items are marked. "Show older" pages back through the ledger.
##   • Your data (ACC-010, B-17): download everything that's yours (once a day). Phones can't save files for apps
##     without extra permissions, so the copy goes to the clipboard (paste it into notes or an e-mail) and into the
##     app's own folder (T-39).
## Emits `closed`.

signal closed

const GATE_NAMES := {"message_strangers": "Message people you aren't connected to", "dates": "Invite connections on dates",
	"real_video": "Real-face video calls", "share_numbers": "Share phone numbers (both must agree)"}
const FEATURE_NAMES := {"chat": "Chat", "matchmaking": "Playing online", "connections": "Connection requests",
	"dates": "Dates", "voice": "Voice", "profile": "Profile changes", "all": "Your account"}
const EXPORT_PATH := "user://exports/afterhours-my-data.json"
const GRIEVANCE_CATEGORIES := ["account_action", "unlawful_content", "impersonation", "intimate_imagery", "child_safety",
	"privacy_data", "payments", "other"]
const GRIEVANCE_LABELS := {"account_action": "A decision about my account", "unlawful_content": "Illegal or harmful content",
	"impersonation": "Someone pretending to be me", "intimate_imagery": "Private images shared without consent",
	"child_safety": "A child's safety", "privacy_data": "My data and privacy", "payments": "Coins or purchases", "other": "Something else"}
const STATUS_LABELS := {"acknowledged": "Received", "in_review": "Being reviewed", "resolved": "Resolved", "rejected": "Closed"}

var api = SocialApi.new()
var trust := {}
var restrictions := {}
var grievances: Array = []
var sessions: Array = []
var purchases: Array = []
var purchases_cursor := ""
var _confirm_signout := false
var grievance_category := "account_action"
var exported_text := ""              ## the last export, as text (tests read it)
var _body: VBoxContainer
var _message: Label
var _appeal_input: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Trust & account")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var t: Dictionary = await api.trust_get()
	var r: Dictionary = await api.my_restrictions()
	if api.has_method("grievance_list"):
		var g: Dictionary = await api.grievance_list()
		grievances = g.data.get("grievances", []) if g.ok and typeof(g.data) == TYPE_DICTIONARY else []
	if api.has_method("sessions_list"):
		var sl: Dictionary = await api.sessions_list()
		sessions = sl.data.get("sessions", []) if sl.ok and typeof(sl.data) == TYPE_DICTIONARY else []
	if api.has_method("purchases_list"):
		var pl: Dictionary = await api.purchases_list()
		purchases = pl.data.get("purchases", []) if pl.ok and typeof(pl.data) == TYPE_DICTIONARY else []
		purchases_cursor = str(pl.data.get("cursor", "")) if pl.ok and typeof(pl.data) == TYPE_DICTIONARY else ""
	trust = t.data if t.ok and typeof(t.data) == TYPE_DICTIONARY else {}
	restrictions = r.data if r.ok and typeof(r.data) == TYPE_DICTIONARY else {}
	UiKit.set_message(_message, "" if t.ok and r.ok else str(t.get("error", r.get("error", ""))), UiKit.BAD)
	_render()


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	# Your trust
	_body.add_child(UiKit.section("Your trust"))
	if not trust.is_empty():
		_body.add_child(UiKit.label(UiKit.t("Trust Level %d of 5") % int(trust.get("level", 0)), 30, UiKit.NEON))
		_body.add_child(UiKit.label("Only you can see this. It grows as you play fairly and people vouch for you.", 17, UiKit.MUTED))
		for line in gate_lines(trust.get("gates", {})):
			_body.add_child(UiKit.label(line, 18, UiKit.OK if line.begins_with("✓") else UiKit.MUTED))
		var next: Variant = trust.get("next")
		if typeof(next) == TYPE_DICTIONARY:
			_body.add_child(UiKit.label(UiKit.t("To reach Level %d:") % int(next.get("level", 0)), 19, UiKit.TEXT))
			for need in next.get("needs", []):
				_body.add_child(UiKit.label("• " + str(need), 18, UiKit.TEXT))
	# Account notices
	_body.add_child(UiKit.section("Account notices"))
	var bans: Array = restrictions.get("bans", [])
	var warnings: Array = restrictions.get("warnings", [])
	if bans.is_empty() and warnings.is_empty():
		_body.add_child(UiKit.label("Nothing here — your account is in good standing.", 18, UiKit.OK))
	for b in bans:
		_body.add_child(_ban_card(b))
	for w in warnings:
		_body.add_child(UiKit.label(UiKit.t("Warning: %s") % str(w.get("reason", "")), 18, UiKit.WARN))
	for line in leaver_lines(restrictions):
		_body.add_child(UiKit.label(line, 18, UiKit.WARN))
	# My reports and grievances (B-23)
	_body.add_child(UiKit.section("My reports and grievances"))
	_body.add_child(UiKit.label("Something wrong that a report doesn't cover? Tell our grievance officer. You get a reference number and a reply by the date shown.", 17, UiKit.MUTED))
	for g in grievances:
		_body.add_child(UiKit.label(grievance_text(g), 18, UiKit.TEXT))
		if str(g.get("reply", "")) != "":
			_body.add_child(UiKit.label("Our reply: " + str(g.reply), 17, UiKit.OK))
	var pick := OptionButton.new()
	pick.custom_minimum_size = Vector2(0, 56)
	for i in GRIEVANCE_CATEGORIES.size():
		pick.add_item(GRIEVANCE_LABELS[GRIEVANCE_CATEGORIES[i]], i)
	pick.select(GRIEVANCE_CATEGORIES.find(grievance_category))
	pick.item_selected.connect(func(i: int) -> void: grievance_category = GRIEVANCE_CATEGORIES[i])
	_body.add_child(pick)
	var text := TextEdit.new()
	text.placeholder_text = UiKit.t("What happened? (10 to 2,000 characters)")
	text.custom_minimum_size = Vector2(0, 110)
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_body.add_child(text)
	_body.add_child(UiKit.button("Send to the grievance officer", 19, func() -> void: await submit_grievance(grievance_category, text.text)))
	# Where you're signed in (ACC-008)
	_body.add_child(UiKit.section("Where you're signed in"))
	for sess in sessions:
		_body.add_child(UiKit.label(session_text(sess), 18, UiKit.OK if sess.get("current", false) else UiKit.TEXT))
	_body.add_child(UiKit.label("Lost a phone, or see one you don't know? Sign out everywhere, then sign in again here.", 17, UiKit.MUTED))
	if _confirm_signout:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(UiKit.button("Yes, sign out everywhere", 19, func() -> void: await sign_out_everywhere()))
		row.add_child(UiKit.button("Cancel", 19, func() -> void:
			_confirm_signout = false
			_render()))
		_body.add_child(row)
	else:
		_body.add_child(UiKit.button("Sign out everywhere", 19, func() -> void:
			_confirm_signout = true
			_render()))
	# ACC-002: keep this account on a new phone (shown only when Google sign-in is switched on).
	if GoogleSignIn.available():
		var g := UiKit.button("Link my Google account", 19, func() -> void: await link_google())
		g.name = "LinkGoogle"
		_body.add_child(g)
	# Your purchases (ECO-011)
	_body.add_child(UiKit.section("Your purchases"))
	if purchases.is_empty():
		_body.add_child(UiKit.label("No purchases yet. Coins you earn by playing aren't listed here.", 17, UiKit.MUTED))
	for pr in purchases:
		var refunded: bool = pr.get("refunded", false) or str(pr.get("kind", "")) in ["refund", "reversal"]
		var l := UiKit.label(purchase_text(pr), 18, UiKit.WARN if refunded else UiKit.TEXT)
		l.name = "Purchase"
		_body.add_child(l)
	if purchases_cursor != "":
		_body.add_child(UiKit.button("Show older purchases", 18, func() -> void: await load_older_purchases()))
	# Your data
	_body.add_child(UiKit.section("Your data"))
	_body.add_child(UiKit.label("Everything that's yours: profile, settings, connections, your messages, matches and coins. Once a day.", 17, UiKit.MUTED))
	_body.add_child(UiKit.button("Download my data", 20, func() -> void: await download()))


## ECO-011: the next page of purchases (older ones).
func load_older_purchases() -> void:
	var pl: Dictionary = await api.purchases_list(purchases_cursor)
	if not pl.ok or typeof(pl.data) != TYPE_DICTIONARY:
		return
	purchases.append_array(pl.data.get("purchases", []))
	purchases_cursor = str(pl.data.get("cursor", ""))
	if is_inside_tree():
		_render()


## Every purchase on the account (all pages, at most 40 pages as a safety stop).
func all_purchases() -> Array:
	var out: Array = []
	var cursor := ""
	for i in 40:
		var pl: Dictionary = await api.purchases_list(cursor)
		if not pl.ok or typeof(pl.data) != TYPE_DICTIONARY:
			break
		out.append_array(pl.data.get("purchases", []))
		cursor = str(pl.data.get("cursor", ""))
		if cursor == "":
			break
	return out


## One line per purchase: "12 Dec 2026 · Night Market Tee · 120 coins", "… · 500 coins · ₹89.00", "(refunded)".
static func purchase_text(p: Dictionary) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(float(p.get("at", 0)) / 1000.0))
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	var when := "%d %s %d" % [int(d.day), MONTHS[clampi(int(d.month) - 1, 0, 11)], int(d.year)]
	var coins := absi(int(p.get("coins", 0)))
	var kind := str(p.get("kind", ""))
	var what := str(p.get("item", ""))
	match kind:
		"coins":
			what = UiKit.t("Coin pack")
		"pass":
			what = UiKit.t("Night Pass")
		"refund":
			what = UiKit.t("Refund: %s") % what
		"reversal":
			what = UiKit.t("Coins taken back after a Google Play refund")
	var line := "%s · %s · %s" % [when, what, UiKit.t("%d coins") % coins]
	if kind == "coins" and int(p.get("amount", 0)) > 0:
		var cur := str(p.get("currency", "INR"))
		line += " · %s%.2f" % ["₹" if cur == "INR" else cur + " ", int(p.amount) / 100.0]
	if p.get("refunded", false):
		line += " " + UiKit.t("(refunded)")
	return line


## ACC-002: links Google to this account (progress, name and coins follow it to a new phone).
func link_google() -> void:
	var r: Dictionary = await GoogleSignIn.link()
	if is_inside_tree():
		UiKit.set_message(_message, UiKit.t("Google account linked. Sign in with it on any phone.") if r.ok else str(r.error),
			UiKit.OK if r.ok else UiKit.BAD)


## "✓ Dates" for unlocked features, "Level 2: Dates" style hints for the rest.
static func gate_lines(gates: Dictionary) -> Array:
	var out := []
	for g in GATE_NAMES:
		if gates.has(g):
			out.append(("✓ " if gates[g] else "Locked: ") + GATE_NAMES[g])
	return out


## B-18: leaving matches early. A cool-down shows the server's message (it says when it ends); otherwise one
## strike is a friendly warning. Moderator bans are shown with the other restrictions, so they're skipped here.
static func leaver_lines(r: Dictionary) -> Array:
	var mm: Dictionary = r.get("matchmaking", {}) if typeof(r.get("matchmaking")) == TYPE_DICTIONARY else {}
	if mm.get("blocked", false) and str(mm.get("reason", "")) == "leaver":
		return ["Playing online: " + str(mm.get("message", "a short wait"))]
	var lv: Dictionary = r.get("leaver", {}) if typeof(r.get("leaver")) == TYPE_DICTIONARY else {}
	var n := int(lv.get("strikes", 0))
	if n > 0:
		return ["Heads up: you left %d recent match%s early. Leaving again means a short wait before you can play online." % [n, "" if n == 1 else "es"]]
	return []


## "Chat restricted until 3 Dec 2026 · Reason: spam" — plain words.
static func ban_text(b: Dictionary) -> String:
	var what := str(FEATURE_NAMES.get(str(b.get("feature", "")), str(b.get("feature", "")).capitalize()))
	var until := int(b.get("until", 0))
	var when := "until further notice" if until == 0 else "until " + Time.get_date_string_from_unix_time(until / 1000)
	var text := "%s restricted %s" % [what, when]
	if str(b.get("reason", "")) != "":
		text += " · Reason: %s" % str(b.reason)
	if b.get("pending_review", false):
		text += " · Under review"
	return text


func _ban_card(b: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(ban_text(b), 19, UiKit.WARN))
	var appeal := str(b.get("appeal", ""))
	var id := str(b.get("ban_id", ""))
	if appeal != "":
		col.add_child(UiKit.label(UiKit.t("Your appeal: %s") % appeal.replace("_", " "), 17, UiKit.MUTED))
	else:
		var row := HBoxContainer.new()
		col.add_child(row)
		var input := LineEdit.new()
		input.placeholder_text = UiKit.t("Why should we take another look?")
		input.max_length = 500
		input.custom_minimum_size = Vector2(0, 56)
		input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(input)
		row.add_child(UiKit.button("Appeal", 19, func() -> void: await submit_appeal(id, input.text)))
	return card


## "AHG-2026-000001 · A decision about my account · Received · reply by 2026-12-16"
static func grievance_text(g: Dictionary) -> String:
	var status := str(g.get("status", ""))
	var t := "%s · %s · %s" % [str(g.get("ref", "")), str(GRIEVANCE_LABELS.get(str(g.get("category", "")), "Complaint")),
		str(STATUS_LABELS.get(status, status.capitalize()))]
	if int(g.get("closed_at", 0)) == 0 and int(g.get("due_at", 0)) > 0:
		t += " · reply by " + Time.get_date_string_from_unix_time(int(g.due_at) / 1000)
	return t


func submit_grievance(category: String, text: String) -> void:
	var r: Dictionary = await api.grievance_submit(category, text)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	await reload()
	UiKit.set_message(_message, UiKit.t("Sent. Your reference is %s.") % str(r.data.get("ref", "")), UiKit.OK)


func submit_appeal(ban_id: String, text: String) -> void:
	var r: Dictionary = await api.appeal_submit(ban_id, text)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	UiKit.set_message(_message, "Appeal sent. A person on our team will look at it.", UiKit.OK)
	await reload()


## "Pixel 7 · this phone" / "Android phone · last used 3 days ago"
static func session_text(s: Dictionary) -> String:
	if s.get("current", false):
		return UiKit.t("%s · this phone") % str(s.get("label", "Phone"))
	return UiKit.t("%s · last used %s") % [str(s.get("label", "Phone")), ConnectionsScreen._ago(int(s.get("last_seen", 0)))]


## Ends every session of the account, this one too (the server can't keep just one), then signs out here.
func sign_out_everywhere() -> void:
	var r: Dictionary = await api.sign_out_everywhere()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	_confirm_signout = false
	sessions = []
	BackendService.sign_out()
	_render()
	UiKit.set_message(_message, "Signed out everywhere. Restart the app to sign in again on this phone.", UiKit.OK)


func download() -> void:
	var r: Dictionary = await api.account_export()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	var data: Variant = r.data
	# ECO-011 AC3: the full purchase list goes into the copy (until the server export carries it itself, B-41).
	if typeof(data) == TYPE_DICTIONARY and not data.has("purchases") and api.has_method("purchases_list"):
		data["purchases"] = await all_purchases()
	exported_text = JSON.stringify(data, "  ")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(EXPORT_PATH.get_base_dir()))
	var f := FileAccess.open(EXPORT_PATH, FileAccess.WRITE)
	if f:
		f.store_string(exported_text)
		f.close()
	DisplayServer.clipboard_set(exported_text)
	UiKit.set_message(_message, UiKit.t("Your data (%d KB) is copied — paste it into notes or an e-mail to keep it.") % ceili(exported_text.length() / 1024.0), UiKit.OK)
