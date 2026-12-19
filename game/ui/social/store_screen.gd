class_name StoreScreen
extends Control
## Store (ECO-001/002/005, Agent B's B-15): cosmetics only, paid with soft coins earned by playing — no real money
## yet, no random boxes, nothing that changes gameplay, matchmaking or who you can meet (D-10). Buying takes two
## taps ("Buy" → "Confirm"). Daily free coins. Emits `closed`, and `balance_changed(coins)` for the lobby counter.

signal closed
signal balance_changed(coins: int)

const TYPE_NAMES := {"outfit": "Outfits", "hair": "Hair", "accessory": "Accessories", "weapon_skin": "Weapon finishes",
	"emote": "Emotes", "frame": "Profile frames", "pass": "Passes"}

var api = SocialApi.new()
var items: Array = []
var featured: Array = []
var owned: Array = []
var balance := 0
var confirming := ""                 ## item id waiting for the second tap
var previewing := ""                 ## item id shown on my avatar (ECO-005 AC1)
var preview: AvatarPreview
var coin_packs: Array = []           ## ECO-003 (D-1186): [] while buying coins is switched off
var _body: VBoxContainer
var _message: Label
var _balance_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Store")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	p.body.add_child(top)
	_balance_label = UiKit.label("…", 26, UiKit.WARN)
	_balance_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_balance_label)
	top.add_child(UiKit.button("Daily coins", 19, func() -> void: await claim_daily()))
	p.body.add_child(UiKit.label("Looks only — nothing here makes you stronger or changes who you meet. Coins come from playing. Tap Preview to see an item on you first.", 16, UiKit.MUTED))
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.store_list()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	items = r.data.get("items", [])
	featured = r.data.get("featured", [])
	owned = r.data.get("owned", [])
	_set_balance(int(r.data.get("balance", 0)))
	UiKit.set_message(_message, "")
	coin_packs = await PlayBilling.packs(api)
	if not coin_packs.is_empty():
		var restored := await PlayBilling.restore(api)
		if restored > 0:
			UiKit.set_message(_message, UiKit.t("%d coins from an earlier purchase were added.") % restored, UiKit.OK)
			var w: Dictionary = await api.store_list()
			if w.ok:
				_set_balance(int(w.data.get("balance", balance)))
	if not is_inside_tree():
		return
	_render()


func _set_balance(coins: int) -> void:
	balance = coins
	if is_instance_valid(_balance_label):
		_balance_label.text = coin_text(coins)
	balance_changed.emit(coins)


static func coin_text(coins: int) -> String:
	return "%d coin%s" % [coins, "" if coins == 1 else "s"]


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	preview = null
	var shown := items.filter(func(x: Dictionary) -> bool: return str(x.get("id")) == previewing)
	if not shown.is_empty():
		_body.add_child(_preview_card(shown[0]))
	if not coin_packs.is_empty():
		_body.add_child(UiKit.section("Get coins"))
		_body.add_child(UiKit.label("A fixed number of coins for a fixed price from Google Play. Nothing is random, coins never turn back into money, and they only buy looks.", 16, UiKit.MUTED))
		for pk in coin_packs:
			_body.add_child(_pack_row(pk))
	if not featured.is_empty():
		_body.add_child(UiKit.section("Featured today"))
		for it in items.filter(func(x: Dictionary) -> bool: return featured.has(x.get("id"))):
			_body.add_child(_row(it))
	for t in TYPE_NAMES:
		var group := items.filter(func(x: Dictionary) -> bool: return str(x.get("type", "")) == t and not featured.has(x.get("id")))
		if group.is_empty():
			continue
		_body.add_child(UiKit.section(TYPE_NAMES[t]))
		for it in group:
			_body.add_child(_row(it))


func _pack_row(pk: Dictionary) -> Control:
	var card := UiKit.card()
	card.name = "Pack_" + str(pk.get("product_id", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var name := UiKit.label(coin_text(int(pk.get("coins", 0))), 21, UiKit.WARN)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var b := UiKit.button(str(pk.get("price_text", "")), 19, func() -> void: await buy_coins(pk))
	b.custom_minimum_size = Vector2(150, 52)
	row.add_child(b)
	return card


## ECO-003: buys a coin pack through Google Play; the server adds the coins after checking the receipt.
func buy_coins(pk: Dictionary) -> void:
	UiKit.set_message(_message, "Opening Google Play…", UiKit.MUTED)
	var r: Dictionary = await PlayBilling.buy(api, pk)
	if not is_inside_tree():
		return
	if r.get("cancelled", false):
		UiKit.set_message(_message, "")
	elif not r.ok:
		UiKit.set_message(_message, str(r.error), UiKit.BAD)
	elif r.get("pending", false):
		UiKit.set_message(_message, "Payment pending. We'll add the coins when Google Play confirms it.", UiKit.WARN)
	else:
		_set_balance(int(r.get("balance", balance)))
		var text := UiKit.t("%d coins added.") % int(r.get("added", 0))
		if int(r.get("repaid", 0)) > 0:
			text = UiKit.t("%d coins added (%d went to coins owed from a refund).") % [int(r.get("added", 0)), int(r.repaid)]
		UiKit.set_message(_message, text, UiKit.OK)
		_render()


func _row(it: Dictionary) -> Control:
	var card := UiKit.card()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var name := UiKit.label(str(it.get("name", "?")), 21, UiKit.TEXT)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var id := str(it.get("id", ""))
	var price := int(it.get("price", 0))
	row.add_child(UiKit.button("Preview", 19, func() -> void: show_preview(id)))
	if owned.has(id):
		row.add_child(UiKit.label("Owned ✓", 19, UiKit.OK))
	elif confirming == id:
		row.add_child(UiKit.button(UiKit.t("Confirm %d") % price, 19, func() -> void: await buy(id)))
		row.add_child(UiKit.button("Cancel", 19, func() -> void:
			confirming = ""
			_render()))
	else:
		var b := UiKit.button(UiKit.t("Buy · %d") % price, 19, func() -> void:
			confirming = id
			_render())
		b.disabled = price > balance
		row.add_child(b)
	return card


## Shows this item on my own avatar at the top of the list (ECO-005 AC1).
func show_preview(item_id: String) -> void:
	previewing = item_id
	_render()


func _preview_card(it: Dictionary) -> Control:
	var card := UiKit.card()
	var look := StorePreview.look_for(it)
	if look.has("frame"):
		var style := (card.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		style.set_border_width_all(6)
		style.border_color = look.frame
		card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	preview = AvatarPreview.new(Vector2i(260, 380))
	preview.show_with(str(Settings.get_value("profile", "avatar")), look)
	row.add_child(preview)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UiKit.label(StorePreview.caption(it), 22, UiKit.TEXT))
	var id := str(it.get("id", ""))
	var price := int(it.get("price", 0))
	if owned.has(id):
		col.add_child(UiKit.label("Owned ✓", 19, UiKit.OK))
	elif price > balance:
		col.add_child(UiKit.label(UiKit.t("You need %d more coins.") % (price - balance), 18, UiKit.WARN))
	else:
		col.add_child(UiKit.button(UiKit.t("Buy · %d") % price, 19, func() -> void:
			confirming = id
			_render()))
	col.add_child(UiKit.button("Close preview", 19, func() -> void:
		previewing = ""
		_render()))
	return card


func buy(item_id: String) -> void:
	confirming = ""
	var r: Dictionary = await api.store_buy(item_id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		_render()
		return
	owned = r.data.get("owned", owned)
	_set_balance(int(r.data.get("balance", balance)))
	UiKit.set_message(_message, "Bought! It's yours to keep.", UiKit.OK)
	_render()


func claim_daily() -> void:
	var r: Dictionary = await api.coins_claim_daily()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.WARN)
		return
	_set_balance(int(r.data.get("balance", balance)))
	UiKit.set_message(_message, UiKit.t("+%d coins. Come back tomorrow for more.") % int(r.data.get("added", 0)), UiKit.OK)
	_render()
