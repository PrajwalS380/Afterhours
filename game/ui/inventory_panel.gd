class_name InventoryPanel
extends Control
## In-match inventory (CBT-014 AC4): every carried item, opened with one tap on BAG. Swipe an ammo, med or
## grenade row sideways (or tap its Drop button) to drop the whole stack in front of you (AC3). The drop goes out
## as an InputCommand action, so online the server makes the same change. Emits `drop_requested(item_id)`, `closed`.

signal drop_requested(item_id: String)
signal closed

const SWIPE_PX := 140.0               ## a sideways drag this long drops the item

var body: PlayerBody
var _list: VBoxContainer
var _shown := ""                      ## what the list shows now (rebuilt only when it changes)
var _swipe := {}                      ## row → drag start x


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := UiKit.card()
	card.custom_minimum_size = Vector2(720, 0)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)
	col.add_child(UiKit.label("Inventory", 28, UiKit.TEXT))
	col.add_child(UiKit.label("Swipe an item sideways to drop it for a teammate.", 17, UiKit.MUTED))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	col.add_child(UiKit.button("Close", 22, func() -> void: closed.emit()))
	refresh()


func _process(_delta: float) -> void:
	refresh()   # counts change as the server's state arrives


## [[text, droppable item id or ""]] for everything carried, weapons first.
static func rows_for(b: PlayerBody) -> Array:
	var out := []
	if b == null:
		return out
	for w in b.weapons:
		var ws: WeaponState = w
		var extras: Array = ws.attachments.values().map(func(a: Variant) -> String: return str(ItemTable.item(str(a)).get("name", a)))
		out.append([ws.data.display_name + (" (" + ", ".join(extras) + ")" if not extras.is_empty() else ""), ""])
	var inv := b.inventory
	for id in InputCommand.DROP_ITEMS:
		var info := ItemTable.item(id)
		var n := 0
		match str(info.get("kind", "")):
			"ammo": n = inv.ammo_count(str(info.ammo)) if not inv.infinite_ammo else 0
			"med": n = inv.med_count(str(info.med))
			"throwable": n = inv.throwable_count(str(info.throwable))
		if n > 0:
			out.append(["%s ×%d" % [str(info.get("name", id)), n], id])
	if inv.vest_level > 0:
		out.append([UiKit.t("Vest level %d") % inv.vest_level, ""])
	if inv.helmet_level > 0:
		out.append([UiKit.t("Helmet level %d") % inv.helmet_level, ""])
	if inv.cash > 0:
		out.append([UiKit.t("Cash %d") % inv.cash, ""])
	return out


func refresh() -> void:
	if _list == null:
		return
	var rows := rows_for(body)
	var key := str(rows)
	if key == _shown:
		return
	_shown = key
	for c in _list.get_children():
		c.queue_free()
	if rows.is_empty():
		_list.add_child(UiKit.label("Nothing carried.", 19, UiKit.MUTED))
	for r in rows:
		_list.add_child(_row(str(r[0]), str(r[1])))


func _row(text: String, item_id: String) -> Control:
	var card := UiKit.card()
	card.custom_minimum_size = Vector2(0, 56)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var l := UiKit.label(text, 20, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if item_id != "":
		var b := UiKit.button("Drop", 18, func() -> void: drop(item_id))
		b.custom_minimum_size = Vector2(110, 52)
		row.add_child(b)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.gui_input.connect(func(e: InputEvent) -> void: _on_row_input(card, item_id, e))
	return card


## Swipe: press, drag sideways past SWIPE_PX, the row drops (a touch arrives as an emulated mouse too).
func _on_row_input(row: Control, item_id: String, e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_swipe[row] = (e as InputEventMouseButton).position.x
		else:
			_swipe.erase(row)
	elif e is InputEventMouseMotion and _swipe.has(row):
		var dx: float = (e as InputEventMouseMotion).position.x - float(_swipe[row])
		if absf(dx) >= SWIPE_PX:
			_swipe.erase(row)
			drop(item_id)


func drop(item_id: String) -> void:
	drop_requested.emit(item_id)
