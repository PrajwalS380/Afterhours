class_name NightPassScreen
extends Control
## Night Pass (PRG-005, D-1077): this season's reward track. Two rows scroll sideways tier by tier: the free track on
## top, the premium track under it (shown in full but not on sale before gate G4). Every reward is a cosmetic or a
## few coins, and you see all of them before anything could be bought. Pass XP comes from playing matches.
## Emits `closed`.

signal closed

var api = SocialApi.new()
var data := {}
var _body: VBoxContainer
var _message: Label
var _track: HBoxContainer

const GOLD := Color("ffcc5c")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Night Pass")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	_body.add_child(_message)
	await refresh()


func refresh() -> void:
	var r: Dictionary = await api.pass_get()
	if not is_instance_valid(_body):
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	data = r.data
	_render()


func _render() -> void:
	for c in _body.get_children():
		if c != _message:
			c.queue_free()
	UiKit.set_message(_message, "")
	var season = data.get("season")
	var tier := int(data.get("tier", 0))
	var tiers := int(data.get("tiers", 30))
	var tier_xp := maxi(1, int(data.get("tier_xp", 1000)))
	var xp := int(data.get("xp", 0))
	if typeof(season) == TYPE_DICTIONARY:
		_body.add_child(UiKit.label(UiKit.t("%s · ends %s") % [str(season.get("name", "")), _date(int(season.get("end", 0)))], 22, UiKit.TEXT))
	else:
		_body.add_child(UiKit.label("The Night Pass opens with the next season. Here's everything on it:", 20, UiKit.MUTED))
	var granted: Array = data.get("granted", [])
	if not granted.is_empty():
		_body.add_child(UiKit.label(UiKit.t("Last season's unclaimed rewards were added for you (%d).") % granted.size(), 19, UiKit.OK))
	# Progress: tier and XP to the next one.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var tl := UiKit.label(UiKit.t("Tier %d / %d") % [tier, tiers], 30, GOLD)
	tl.name = "TierLabel"
	tl.autowrap_mode = TextServer.AUTOWRAP_OFF
	tl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	head.add_child(tl)
	var bar := ProgressBar.new()
	bar.name = "TierBar"
	bar.min_value = 0
	bar.max_value = tier_xp
	bar.value = tier_xp if tier >= tiers else xp % tier_xp
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(260, 22)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.08)
	bg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	head.add_child(bar)
	head.add_child(UiKit.label("Max tier" if tier >= tiers else UiKit.t("%d / %d XP") % [xp % tier_xp, tier_xp], 18, UiKit.MUTED))
	_body.add_child(head)
	_body.add_child(UiKit.label("Pass XP comes from online matches this season. Cosmetics and a few coins only: nothing changes how you play.", 17, UiKit.MUTED))

	# The track: one column per tier, free on top, premium below.
	var scroll := ScrollContainer.new()
	scroll.name = "Track"
	scroll.custom_minimum_size = Vector2(0, 330)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	_track = HBoxContainer.new()
	_track.add_theme_constant_override("separation", 10)
	scroll.add_child(_track)
	var premium := {}
	for r in data.get("premium_track", []):
		premium[int(r.tier)] = r
	for f in data.get("free", []):
		_track.add_child(_column(f, premium.get(int(f.tier), {}), int(f.tier) == tier))
	if tier > 1:
		scroll.set_deferred("scroll_horizontal", maxi(0, (tier - 2) * 160))
	var note := "Premium track: shown in full, not on sale yet." if not data.get("premium_on_sale", false) else ""
	if note != "":
		_body.add_child(UiKit.label(note, 17, UiKit.MUTED))


func _column(free: Dictionary, prem: Dictionary, current: bool) -> Control:
	var col := VBoxContainer.new()
	col.name = "Tier%d" % int(free.tier)
	col.custom_minimum_size = Vector2(150, 0)
	col.add_theme_constant_override("separation", 8)
	var num := UiKit.label(str(int(free.tier)), 22, GOLD if current else (UiKit.TEXT if free.get("unlocked", false) else UiKit.MUTED))
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(num)
	col.add_child(_reward_cell(free, "free"))
	col.add_child(_reward_cell(prem, "premium") if not prem.is_empty() else _empty_cell())
	return col


func _reward_cell(r: Dictionary, track: String) -> Control:
	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(150, 132)
	var st := StyleBoxFlat.new()
	var unlocked: bool = r.get("unlocked", false)
	var claimed: bool = r.get("claimed", false)
	st.bg_color = Color(0.1, 0.09, 0.05, 0.95) if track == "premium" else Color(0.07, 0.08, 0.13, 0.95)
	st.border_color = UiKit.OK if claimed else (GOLD if unlocked else Color(1, 1, 1, 0.12))
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.set_content_margin_all(8)
	cell.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	cell.add_child(v)
	var reward: Dictionary = r.get("reward", {})
	var kind := UiKit.label(describe(reward), 16, UiKit.TEXT if unlocked or track == "free" else UiKit.MUTED)
	kind.custom_minimum_size = Vector2(120, 0)
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(kind)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	if claimed:
		v.add_child(_tag("✓ " + UiKit.t("Claimed"), UiKit.OK))
	elif unlocked:
		var b := UiKit.button("Claim", 18, func() -> void: await claim(int(r.tier), track))
		b.name = "Claim_%s_%d" % [track, int(r.tier)]
		b.custom_minimum_size = Vector2(0, 46)
		v.add_child(b)
	else:
		v.add_child(_tag(UiKit.t("Premium") if track == "premium" else UiKit.t("Locked"), UiKit.MUTED))
	return cell


func _empty_cell() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(150, 132)
	return c


func _tag(text: String, color: Color) -> Label:
	var l := UiKit.label(text, 16, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## "Streetlight Frame (frame)" / "20 coins".
static func describe(reward: Dictionary) -> String:
	if str(reward.get("kind", "")) == "coins":
		return UiKit.t("%d coins") % int(reward.get("coins", 0))
	var type := str(reward.get("type", "")).replace("_", " ")
	return "%s\n(%s)" % [str(reward.get("name", "")), UiKit.t(type)]


func claim(tier: int, track: String) -> void:
	var r: Dictionary = await api.pass_claim(tier, track)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	await refresh()
	UiKit.set_message(_message, UiKit.t("Claimed: %s") % describe(r.data.get("reward", {})).replace("\n", " "), UiKit.OK)


static func _date(ms: int) -> String:
	if ms <= 0:
		return "—"
	var d := Time.get_datetime_dict_from_unix_time(int(ms / 1000))
	return "%d %s" % [int(d.day), ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][int(d.month) - 1]]
