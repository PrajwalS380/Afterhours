class_name EventsScreen
extends Control
## Events (LIVE-005, Agent B's B-25): what's running now and soon, each with its event challenges. Rewards are
## cosmetic only (coins and looks from the store); nothing gives an advantage. Emits `closed`, and
## `balance_changed(coins)` after a claim.

signal closed
signal balance_changed(coins: int)

var api = SocialApi.new()
var data := {}
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("News & events")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.events_get()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	data = r.data
	var empty := (data.get("events", []) as Array).is_empty() and (data.get("news", []) as Array).is_empty() and data.get("season") == null
	UiKit.set_message(_message, "Nothing new right now." if empty else "", UiKit.MUTED)
	_render()


## The first running event, or {} — for the lobby banner.
static func running(d: Dictionary) -> Dictionary:
	for e in d.get("events", []):
		if e.get("active", false):
			return e
	return {}


## "Rain Weekend · ends in 2 days" / "… · starts in 5 hours" (translated; the name comes from the server in the
## player's language when the owner wrote one, HUB-006 AC3)
static func banner_text(e: Dictionary, now_ms: int) -> String:
	var active: bool = e.get("active", false)
	var left := maxi(0, int(e.get("end" if active else "start", 0)) - now_ms) / 1000
	var days := left / 86400
	var hours := maxi(1, left / 3600)
	var when := (UiKit.t("1 day") if days == 1 else UiKit.t("%d days") % days) if left >= 86400 else \
		(UiKit.t("1 hour") if hours == 1 else UiKit.t("%d hours") % hours)
	var name := str(e.get("name", "Event"))
	return (UiKit.t("%s · ends in %s") if active else UiKit.t("%s · starts in %s")) % [name, when]


const NEWS_HIDDEN_MAX := 50


## HUB-006 AC4: news cards the player dismissed stay hidden (kept on this phone).
static func hidden_news() -> Array:
	var v: Variant = Settings.get_value("profile", "news_hidden")
	return v if v is Array else []


static func hide_news(id: String) -> void:
	var list := hidden_news().duplicate()
	if id == "" or id in list:
		return
	list.append(id)
	Settings.set_value("profile", "news_hidden", list.slice(-NEWS_HIDDEN_MAX))


static func visible_news(d: Dictionary) -> Array:
	var hidden := hidden_news()
	return (d.get("news", []) as Array).filter(func(n) -> bool: return n is Dictionary and not str(n.get("id", "")) in hidden)


## HUB-006: "Season 1 · 40 days left", or "" with no season running.
static func season_text(d: Dictionary, now_ms: int) -> String:
	var season: Variant = d.get("season")
	if typeof(season) != TYPE_DICTIONARY:
		return ""
	var days := maxi(0, int(season.get("end", 0)) - now_ms) / 86400000
	return UiKit.t("%s · %d days left") % [str(season.get("name", "Season")), days] if days >= 1 else \
		UiKit.t("%s · last day") % str(season.get("name", "Season"))


## HUB-006: the lobby banner — a running event first, else the newest news title, else "".
static func lobby_banner(d: Dictionary, now_ms: int) -> String:
	var e := running(d)
	if not e.is_empty():
		return banner_text(e, now_ms)
	var news := visible_news(d)
	if not news.is_empty():
		return UiKit.t("What's new: %s") % str(news[0].get("title", ""))
	return ""


## "+50 coins + Umbrella Twirl" style reward text.
static func reward_text(r: Dictionary) -> String:
	var parts := []
	if int(r.get("coins", 0)) > 0:
		parts.append("+%d coins" % int(r.coins))
	if str(r.get("item", "")) != "":
		parts.append("a look: " + str(r.item).replace("_", " "))
	return " + ".join(parts) if not parts.is_empty() else "for fun"


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	var now := int(Time.get_unix_time_from_system() * 1000.0)
	var season := season_text(data, now)
	if season != "":
		_body.add_child(UiKit.label(season, 20, UiKit.CYAN))
	var news := visible_news(data)
	if not news.is_empty():
		_body.add_child(UiKit.section("What's new"))
		for n in news:
			var card := UiKit.card()
			var col := VBoxContainer.new()
			card.add_child(col)
			var top := HBoxContainer.new()
			col.add_child(top)
			var title := UiKit.label(str(n.get("title", "")), 21, UiKit.TEXT)
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top.add_child(title)
			var nid := str(n.get("id", ""))
			var hide := UiKit.button("Hide", 17, func() -> void:
				hide_news(nid)
				_render())
			hide.name = "HideNews_" + nid
			top.add_child(hide)
			if str(n.get("body", "")) != "":
				var body := UiKit.label(str(n.body), 17, UiKit.MUTED)
				body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				col.add_child(body)
			_body.add_child(card)
	for e in data.get("events", []):
		_body.add_child(UiKit.section(banner_text(e, now)))
		var eid := str(e.get("id", ""))
		for c in e.get("challenges", []):
			var card := UiKit.card()
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			card.add_child(row)
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(UiKit.label(ChallengesScreen.line(c), 20, UiKit.OK if c.get("done", false) else UiKit.TEXT))
			info.add_child(UiKit.label(reward_text(c.get("reward", {})), 16, UiKit.WARN))
			row.add_child(info)
			var cid := str(c.get("id", ""))
			if c.get("done", false) and not c.get("claimed", false):
				row.add_child(UiKit.button("Claim", 19, func() -> void: await claim(eid, cid)))
			_body.add_child(card)


func claim(event_id: String, id: String) -> void:
	var r: Dictionary = await api.event_claim(event_id, id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	balance_changed.emit(int(r.data.get("balance", 0)))
	await reload()
	UiKit.set_message(_message, "Claimed: " + reward_text(r.data), UiKit.OK)
