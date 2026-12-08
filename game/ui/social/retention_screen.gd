class_name RetentionScreen
extends Control
## The owner's retention dashboard (LIVE-002, server: Agent B's retention_dashboard, D-165). Admins only.
## D1 / D7 / D30 per first-seen day (AC1), the onboarding funnel as bars (AC2), from our own server at ₹0 (AC3),
## laid out to read on a phone (AC4). Counters only: no names or ids. Emits `closed`.

signal closed

const DAY_CHOICES := ["7", "30", "90"]

var api = SocialApi.new()
var days := 30
var data := {}
var _message: Label
var _body: VBoxContainer


## Funnel step id → words. Unknown steps (added later on the server) show their id.
static func step_names() -> Dictionary:
	return {"install": UiKit.t("Installed"), "intro_done": UiKit.t("Watched the intro"), "street_name": UiKit.t("Picked a street name"),
		"lane_done": UiKit.t("Finished the lane"), "garage_done": UiKit.t("Finished the garage"), "meera_met": UiKit.t("Met Meera"),
		"decoded": UiKit.t("Decoded the first clue"), "dawn": UiKit.t("Reached dawn"), "first_match": UiKit.t("First match"),
		"fifth_match": UiKit.t("Fifth match")}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Retention")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	p.body.add_child(UiKit.choice(DAY_CHOICES, [UiKit.t("7 days"), UiKit.t("30 days"), UiKit.t("90 days")], str(days),
		func(v: String) -> void:
			days = int(v)
			await reload()))
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.retention_dashboard(days)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	data = r.data
	UiKit.set_message(_message, "")
	_render()


## "41%" or, for small groups (percentages hidden by the server), the plain count "3".
static func value_text(count: int, pct: Variant) -> String:
	return str(count) if pct == null else "%s%%" % str(pct)


## One cohort row: "2026-12-01 · 120 new · D1 41% · D7 18% · D30 —" (D30 not due yet shows —).
static func cohort_line(c: Dictionary, today: String) -> String:
	var parts := [str(c.get("day", "")), UiKit.t("%d new") % int(c.get("installs", 0))]
	for n in [1, 7, 30]:
		var due: bool = _days_between(str(c.get("day", "")), today) >= n
		parts.append("D%d %s" % [n, value_text(int(c.get("d%d" % n, 0)), c.get("d%d_pct" % n)) if due else "—"])
	return " · ".join(parts)


static func _days_between(a: String, b: String) -> int:
	var ta := Time.get_unix_time_from_datetime_string(a + "T00:00:00")
	var tb := Time.get_unix_time_from_datetime_string(b + "T00:00:00")
	return int(round((tb - ta) / 86400.0))


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	var today := Time.get_date_string_from_system(true)
	var cohorts: Array = data.get("cohorts", [])
	_body.add_child(UiKit.section("Coming back (D1 · D7 · D30)"))
	if cohorts.is_empty():
		_body.add_child(UiKit.label("No new players in this period yet.", 18, UiKit.MUTED))
	for i in range(cohorts.size() - 1, -1, -1):     # newest first
		_body.add_child(UiKit.label(cohort_line(cohorts[i], today), 18, UiKit.TEXT))
	_body.add_child(UiKit.section("First night (onboarding)"))
	var names := step_names()
	for f in data.get("funnel", []):
		_body.add_child(_bar(str(names.get(str(f.step), str(f.step))), int(f.get("count", 0)), f.get("pct_of_installs")))
	if data.get("small", false):
		_body.add_child(UiKit.label("Few players: percentages are hidden under 20 and only counts are shown.", 16, UiKit.WARN))
	var consent: Dictionary = data.get("consent", {})
	if not consent.is_empty():
		_body.add_child(UiKit.label(UiKit.t("Retention counts only players who allowed analytics (%d of %d installs).") % [
			int(consent.get("counted_in_retention", 0)), int(consent.get("installs_in_funnel", 0))], 16, UiKit.MUTED))


func _bar(label: String, count: int, pct: Variant) -> Control:
	var row := VBoxContainer.new()
	row.add_child(UiKit.label("%s · %s" % [label, value_text(count, pct)], 18, UiKit.TEXT))
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = float(pct) if pct != null else 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	row.add_child(bar)
	return row
