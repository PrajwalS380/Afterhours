class_name ModToolsScreen
extends Control
## Moderator tools (SAF-009/010/011, Agent B's B-11). Only works for accounts on the server's admin list — anyone
## else just sees the server's "admins only" answer. REPORTS: urgent first (under-18 reports), then oldest; each can
## be closed as "No action", or acted on with a warning or a restriction (which also closes it). APPEALS: uphold or
## overturn. Every action is in the server's audit log. Emits `closed`.

signal closed

enum Tab { REPORTS, APPEALS, GRIEVANCES, TRUST, DELETION, SELFIES, PHOTOS }
const TAB_IDS := ["reports", "appeals", "grievances", "trust", "deletion", "selfies", "photos"]
## TRU-007 (D-1198): why a reveal photo was rejected.
const PHOTO_FAILS := [["not_you", "Not them"], ["face_not_clear", "Face not clear"], ["nudity_or_sexual", "Nudity / sexual"],
	["other_people", "Other people"], ["text_or_contact_details", "Text / contacts"]]
## SAF-008 (D-1197): why a selfie check failed (the player sees a plain sentence for each).
const SELFIE_FAILS := [["face_not_clear", "Face not clear"], ["gesture_missing", "No gesture"], ["looks_under_18", "Looks under 18"],
	["not_a_live_photo", "Not a live photo"], ["someone_else", "Someone else"]]

const BANS := [["chat", 7, "Chat 7 days"], ["connections", 30, "Connections 30 days"], ["dating", 30, "Dating 30 days"],
	["all", 0, "Whole account (permanent)"]]

## Report kinds moderators see that players can't pick themselves (L-6): spam is detected by the server (B-38, D-148),
## "unsafe" comes from the "I feel unsafe" button (B-36, D-146), cheat from game-server flags (D-167).
const SYSTEM_LABELS := {"spam": "Spam (automatic)", "unsafe": "Feels unsafe", "cheat": "Cheat flags (game server)"}
## Where a report came from, when it isn't a player's report form.
const SOURCE_LABELS := {"board_note": "from an evidence-board note", "game_server": "automatic"}
const CHEAT_KIND_NAMES := {"movement": "Movement", "fire_rate": "Fire rate", "aim_snap": "Aim snap"}

var api = SocialApi.new()
var tab := Tab.REPORTS
var reports: Array = []
var appeals: Array = []
var grievances: Array = []           ## B-23: complaints, overdue first
var flags: Array = []                ## B-29: suspicious vouches
var selfies: Array = []              ## SAF-008: selfies waiting for a check (deleted within 24 h)
var photos: Array = []               ## TRU-007: reveal photos waiting for a check
var _body: VBoxContainer
var _message: Label
var _status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Moderator tools")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_status = UiKit.label("", 18, UiKit.CYAN)
	p.body.add_child(_status)
	p.body.add_child(UiKit.choice(TAB_IDS, ["Reports", "Appeals", "Grievances", "Trust flags", "Deletion", "Selfies", "Photos"], "reports", func(v: String) -> void:
		tab = TAB_IDS.find(v) as Tab
		await reload()))
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var st: Dictionary = await api.ops_status()
	if st.ok and is_instance_valid(_status):
		_status.text = status_line(st.data)
	if tab == Tab.DELETION:
		UiKit.set_message(_message, "")
		_render()
		return
	var r: Dictionary
	match tab:
		Tab.REPORTS: r = await api.mod_reports_list()
		Tab.APPEALS: r = await api.mod_appeals_list()
		Tab.GRIEVANCES: r = await api.mod_grievances_list()
		Tab.TRUST: r = await api.mod_trust_flags()
		Tab.SELFIES: r = await api.verify_review_list()
		Tab.PHOTOS: r = await api.photo_review_list()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	match tab:
		Tab.REPORTS: reports = r.data.get("reports", [])
		Tab.APPEALS: appeals = r.data.get("appeals", [])
		Tab.GRIEVANCES: grievances = r.data.get("grievances", [])
		Tab.TRUST: flags = r.data.get("flags", [])
		Tab.SELFIES: selfies = r.data.get("items", [])
		Tab.PHOTOS: photos = r.data.get("items", [])
	UiKit.set_message(_message, "")
	_render()


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	if tab == Tab.DELETION:
		_body.add_child(_deletion_form())
		return
	var rows: Array = [reports, appeals, grievances, flags, [], selfies, photos][tab]
	if rows.is_empty():
		_body.add_child(UiKit.label("Nothing waiting.", 19, UiKit.OK))
	for row in rows:
		match tab:
			Tab.REPORTS: _body.add_child(_report_card(row))
			Tab.APPEALS: _body.add_child(_appeal_card(row))
			Tab.GRIEVANCES: _body.add_child(_grievance_card(row))
			Tab.TRUST: _body.add_child(_flag_card(row))
			Tab.SELFIES: _body.add_child(_selfie_card(row))
			Tab.PHOTOS: _body.add_child(_photo_card(row))


## "Servers: 2 up · 1 in a match · 4 players · 0 waiting"
static func status_line(d: Dictionary) -> String:
	var q: Dictionary = d.get("queue", {})
	return "Servers: %d up · %d in a match · %d player%s · %d waiting" % [int(d.get("up", 0)), int(d.get("in_match", 0)),
		int(d.get("players", 0)), "" if int(d.get("players", 0)) == 1 else "s", int(q.get("players", 0))]


## "URGENT · Under 18 · nova reported moth · 'said they're 15'"
static func report_line(r: Dictionary) -> String:
	var parts := []
	if str(r.get("priority", "")) == "urgent":
		parts.append("URGENT")
	parts.append(category_label(str(r.get("category", ""))))
	if str(r.get("reporter", "")) == "system":
		parts.append(UiKit.t("about %s") % _who(r, "target"))
	else:
		parts.append("%s reported %s" % [_who(r, "reporter"), _who(r, "target")])
	if SOURCE_LABELS.has(str(r.get("source", ""))) and str(r.get("reporter", "")) != "system":
		parts.append(str(SOURCE_LABELS[str(r.source)]))
	if str(r.get("note", "")) != "":
		parts.append("“%s”" % str(r.note))
	return " · ".join(parts)


static func category_label(c: String) -> String:
	return str(ReportDialog.LABELS.get(c, SYSTEM_LABELS.get(c, c)))


## One line per game-server flag: "Aim snap 210 (limit 120) · ping 80 ms · 3:12 into the match".
static func cheat_lines(r: Dictionary) -> Array:
	var out := []
	var data: Dictionary = r.get("match_data", {}) if r.get("match_data") is Dictionary else {}
	for f in data.get("flags", []):
		if not f is Dictionary:
			continue
		var at := int(f.get("at_s", 0))
		out.append(UiKit.t("%s %s (limit %s) · ping %d ms · %d:%02d into the match") % [str(CHEAT_KIND_NAMES.get(str(f.get("kind", "")), f.get("kind", ""))),
			str(snappedf(float(f.get("value", 0)), 0.1)), str(snappedf(float(f.get("limit", 0)), 0.1)), int(f.get("ping_ms", 0)), at / 60, at % 60])
	return out


static func _who(r: Dictionary, field: String) -> String:
	var name := str(r.get(field + "_name", ""))
	return name if name != "" else "(deleted) " + str(r.get(field, "")).left(8)


func _report_card(r: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(report_line(r), 19, UiKit.BAD if str(r.get("priority", "")) == "urgent" else UiKit.TEXT))
	var id := str(r.get("id", ""))
	var target := str(r.get("target", ""))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	col.add_child(row)
	if str(r.get("category", "")) == "cheat":
		# Game-server flags (D-167): judge them with the ping in mind; lag can look like cheating. Never automatic.
		for line in cheat_lines(r).slice(0, 12):
			col.add_child(UiKit.label(line, 16, UiKit.MUTED))
		col.move_child(row, -1)   # buttons under the flag list
		row.add_child(UiKit.button("False flag (no action)", 17, func() -> void: await resolve(id, "no_action")))
		row.add_child(UiKit.button("Confirm cheat: permanent match ban + device ban", 17, func() -> void:
			await confirm_cheat(id)))
		return card
	row.add_child(UiKit.button("No action", 17, func() -> void: await resolve(id, "no_action")))
	row.add_child(UiKit.button("Warn", 17, func() -> void: await warn(id, target, str(r.get("category", "")))))
	for b in BANS:
		var ban: Array = b
		row.add_child(UiKit.button(ban[2], 17, func() -> void: await restrict(id, target, ban[0], ban[1], str(r.get("category", "")))))
	return card


func _appeal_card(a: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(UiKit.t("Appeal against a %s restriction: “%s”") % [str(a.get("feature", "")), str(a.get("text", ""))], 19, UiKit.TEXT))
	var id := str(a.get("id", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(UiKit.button("Keep restriction", 17, func() -> void: await decide(id, "uphold")))
	row.add_child(UiKit.button("Lift it", 17, func() -> void: await decide(id, "overturn")))
	return card


## Deletion requests from the web page (ACC-009 AC3, D-1028): only after a reply from the same email confirmed it.
func _deletion_form() -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(UiKit.label("Deletion request from the web page", 21, UiKit.TEXT))
	col.add_child(UiKit.label("Only after you replied from the same email and the sender confirmed. This deletes the account for good, with the same clean-up as deleting it in the app.", 16, UiKit.MUTED))
	var user := LineEdit.new()
	user.placeholder_text = UiKit.t("Username")
	user.custom_minimum_size = Vector2(0, 56)
	col.add_child(user)
	var reason := LineEdit.new()
	reason.placeholder_text = UiKit.t("Reason, e.g. email request of 3 Dec, confirmed")
	reason.custom_minimum_size = Vector2(0, 56)
	col.add_child(reason)
	var confirm := LineEdit.new()
	confirm.placeholder_text = UiKit.t("Type DELETE")
	confirm.custom_minimum_size = Vector2(0, 56)
	col.add_child(confirm)
	col.add_child(UiKit.button("Delete this account", 19, func() -> void:
		await delete_by_request(user.text, reason.text, confirm.text)))
	return card


func delete_by_request(username: String, reason: String, confirm: String) -> void:
	if username.strip_edges() == "" or reason.strip_edges() == "" or confirm.strip_edges() != "DELETE":
		UiKit.set_message(_message, "Fill in the username and reason, and type DELETE.", UiKit.WARN)
		return
	if await _done(await api.mod_account_delete(username.strip_edges(), reason.strip_edges(), confirm.strip_edges()), "Account deleted."):
		_render()


func _done(r: Dictionary, ok_text: String) -> bool:
	UiKit.set_message(_message, ok_text if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)
	return r.ok


func resolve(report_id: String, outcome: String) -> void:
	if await _done(await api.mod_report_resolve(report_id, outcome), "Closed."):
		await reload()


func warn(report_id: String, user_id: String, reason: String) -> void:
	if await _done(await api.mod_warn(user_id, reason), "Warned."):
		await resolve(report_id, "action_taken")


func restrict(report_id: String, user_id: String, feature: String, days: int, reason: String) -> void:
	if await _done(await api.mod_ban(user_id, feature, days, reason, report_id), "Restricted."):
		await resolve(report_id, "action_taken")


## Confirmed cheating (D-167): the server bans matchmaking for good, bans the account's devices and closes the report.
func confirm_cheat(report_id: String) -> void:
	var r: Dictionary = await api.mod_cheat_confirm(report_id, "Confirmed from game-server flags")
	var devices := int((r.get("data", {}) as Dictionary).get("devices", 0)) if r.get("data") is Dictionary else 0
	if await _done(r, UiKit.t("Confirmed. %d device(s) banned.") % devices):
		await reload()


func decide(appeal_id: String, decision: String) -> void:
	if await _done(await api.mod_appeal_decide(appeal_id, decision), "Decided."):
		await reload()


# ---------------------------------------------------------------- grievances (B-23) and trust flags (B-29)

## "AHG-2026-000123 · Privacy / data · OVERDUE · due 2026-12-03"
static func grievance_line(g: Dictionary) -> String:
	var parts := [str(g.get("ref", "")), str(g.get("category", "")).replace("_", " ").capitalize()]
	if g.get("overdue", false):
		parts.append("OVERDUE")
	parts.append(UiKit.t("due %s") % Time.get_date_string_from_unix_time(int(g.get("due_at", 0)) / 1000))
	return " · ".join(parts)


func _grievance_card(g: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(grievance_line(g), 19, UiKit.BAD if g.get("overdue", false) else UiKit.TEXT))
	var text := UiKit.label("“%s”" % str(g.get("text", "")), 17, UiKit.MUTED)
	text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # the complaint is shown exactly as written
	col.add_child(text)
	var ref := str(g.get("ref", ""))
	var reply := LineEdit.new()
	reply.placeholder_text = UiKit.t("Reply to the player (they see this)")
	reply.custom_minimum_size = Vector2(0, 54)
	col.add_child(reply)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	col.add_child(row)
	for s in [["in_review", "In review"], ["resolved", "Resolved"], ["rejected", "Rejected"]]:
		var status: String = s[0]
		row.add_child(UiKit.button(s[1], 17, func() -> void: await update_grievance(ref, status, reply.text)))
	return card


func _flag_card(f: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	var reasons: Array = f.get("reasons", [])
	col.add_child(UiKit.label(UiKit.t("Vouch from %s to %s") % [str(f.get("giver", "")).left(8), str(f.get("receiver", "")).left(8)], 19, UiKit.WARN))
	col.add_child(UiKit.label(", ".join(reasons.map(func(x: Variant) -> String: return str(x).replace("_", " "))), 17, UiKit.MUTED))
	var giver := str(f.get("giver", ""))
	var receiver := str(f.get("receiver", ""))
	col.add_child(UiKit.button("Looks fine — clear it", 17, func() -> void: await clear_flag(giver, receiver)))
	return card


## SAF-008: one waiting selfie. Pass only when the face, the asked gesture and an adult are all clearly there.
func _selfie_card(v: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var uid := str(v.get("user_id", ""))
	col.add_child(UiKit.label(UiKit.t("%s · asked: %s") % [str(v.get("username", uid.left(8))), str(v.get("gesture", ""))], 19, UiKit.TEXT))
	col.add_child(UiKit.label(UiKit.t("Deleted automatically in %d h") % int(v.get("keep_hours_left", 0)), 16, UiKit.MUTED))
	var tex := selfie_texture(str(v.get("image", "")))
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(0, 360)
		col.add_child(pic)
	col.add_child(UiKit.button("Pass: a real adult doing the gesture", 18, func() -> void: await decide_selfie(uid, true, "")))
	var fails := HFlowContainer.new()
	for f in SELFIE_FAILS:
		var code := str(f[0])
		fails.add_child(UiKit.button(str(f[1]), 16, func() -> void: await decide_selfie(uid, false, code)))
	col.add_child(fails)
	return card


## TRU-007: a photo for Reveal Level 3. Approve only: just them, face visible, fully dressed, no text or contacts.
func _photo_card(v: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	var uid := str(v.get("user_id", ""))
	col.add_child(UiKit.label(str(v.get("username", uid.left(8))), 19, UiKit.TEXT))
	var tex := selfie_texture(str(v.get("image", "")))
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(0, 360)
		col.add_child(pic)
	col.add_child(UiKit.button("Approve", 18, func() -> void: await decide_photo(uid, true, "")))
	var fails := HFlowContainer.new()
	for f in PHOTO_FAILS:
		var code := str(f[0])
		fails.add_child(UiKit.button(str(f[1]), 16, func() -> void: await decide_photo(uid, false, code)))
	col.add_child(fails)
	return card


func decide_photo(user_id: String, approve: bool, reason: String) -> void:
	if await _done(await api.photo_review_decide(user_id, approve, reason), "Done."):
		await reload()


static func selfie_texture(b64: String) -> Texture2D:
	var img := Image.new()
	if b64 == "" or img.load_jpg_from_buffer(Marshalls.base64_to_raw(b64)) != OK:
		return null
	return ImageTexture.create_from_image(img)


func decide_selfie(user_id: String, passed: bool, reason: String) -> void:
	if await _done(await api.verify_review_decide(user_id, passed, reason), "Done. The photo is deleted."):
		await reload()


func update_grievance(ref: String, status: String, reply: String) -> void:
	if await _done(await api.mod_grievance_update(ref, status, reply.strip_edges()), "Updated. The player was told."):
		await reload()


func clear_flag(giver: String, receiver: String) -> void:
	if await _done(await api.mod_trust_flag_clear(giver, receiver), "Cleared."):
		await reload()
