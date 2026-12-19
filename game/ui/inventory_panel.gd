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
	dim.color = Color(0.01, 0.012, 0.02, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var outer := MarginContainer.new()   # D-1322: two panels, the backpack on the left and what you wear on the right
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_page_margins(outer)
	add_child(outer)
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 10)
	outer.add_child(frame)
	var top := HBoxContainer.new()
	frame.add_child(top)
	var title := UiKit.label("Inventory", 28, UiKit.TEXT)
	top.add_child(title)
	var close := UiKit.button("Close", 22, func() -> void: closed.emit())
	close.custom_minimum_size = Vector2(160, 56)
	top.add_child(close)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(cols)
	var left := _panel(UiKit.t("BACKPACK"), UiKit.t("Swipe an item sideways to drop it for a teammate."))
	left.size_flags_stretch_ratio = 1.1
	cols.add_child(left)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.get_child(0).add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	var right := _panel(UiKit.t("EQUIPPED"), "")
	cols.add_child(right)
	_gear = VBoxContainer.new()
	_gear.add_theme_constant_override("separation", 8)
	_gear.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.get_child(0).add_child(_gear)
	refresh()


var _gear: VBoxContainer


func _panel(head: String, sub: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.06, 0.09, 0.82)
	st.border_color = Color(1, 1, 1, 0.08)
	st.set_border_width_all(1)
	st.border_width_top = 2
	st.border_color = Color(UiKit.CYAN, 0.45)
	st.set_corner_radius_all(4)
	st.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UiKit.label(head, 16, UiKit.CYAN))
	if sub != "":
		v.add_child(UiKit.label(sub, 15, UiKit.MUTED))
	return p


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
	var items := rows.filter(func(r: Array) -> bool: return str(r[1]) != "")
	if items.is_empty():
		_list.add_child(UiKit.label("Nothing carried.", 19, UiKit.MUTED))
	for r in items:
		_list.add_child(_row(str(r[0]), str(r[1])))
	_build_gear()


## The right panel: a card per gun with its silhouette, attachments and ammo; then armour and cash. The weapon
## rows from `rows_for` are shown here, so every line still appears on the screen.
func _build_gear() -> void:
	for c in _gear.get_children():
		c.queue_free()
	if body == null:
		return
	var rows := rows_for(body)
	for i in body.weapons.size():
		var ws: WeaponState = body.weapons[i]
		var card := PanelContainer.new()
		var st := StyleBoxFlat.new()
		var on := i == body.current_slot
		st.bg_color = Color(0.08, 0.1, 0.15, 0.9) if on else Color(0.06, 0.07, 0.1, 0.8)
		st.border_width_left = 4
		st.border_color = Color(1, 0.78, 0.35) if on else Color(1, 1, 1, 0.15)
		st.set_corner_radius_all(4)
		st.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", st)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var art := Control.new()
		art.custom_minimum_size = Vector2(150, 62)
		var kind := HudIcons.gun_kind(ws.data)
		art.draw.connect(func() -> void: HudIcons.draw_gun(art, kind, Rect2(Vector2.ZERO, art.size), Color(0.93, 0.95, 1.0, 0.95)))
		row.add_child(art)
		var txt := VBoxContainer.new()
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.add_theme_constant_override("separation", 0)
		row.add_child(txt)
		txt.add_child(UiKit.label(str(rows[i][0]) if i < rows.size() else ws.data.display_name, 20, Color.WHITE))
		var reserve := "∞" if body.inventory.infinite_ammo else str(body.inventory.ammo_count(ws.data.ammo_type))
		txt.add_child(UiKit.label("%d / %s  ·  %s" % [ws.ammo, reserve, ws.data.slot.capitalize()], 16, UiKit.MUTED))
		_gear.add_child(card)
	var kit := HBoxContainer.new()
	kit.add_theme_constant_override("separation", 10)
	_gear.add_child(kit)
	var inv := body.inventory
	for spec: Array in [["helmet", inv.helmet_level, UiKit.t("Helmet level %d") % inv.helmet_level],
			["vest", inv.vest_level, UiKit.t("Vest level %d") % inv.vest_level]]:
		var lvl: int = spec[1]
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(0, 54)
		var what: String = spec[0]
		icon.draw.connect(func() -> void: HudIcons.draw_armour(icon, what, icon.size * 0.5, 22.0,
			Color(1, 1, 1, 0.9) if lvl > 0 else Color(1, 1, 1, 0.18)))
		box.add_child(icon)
		var name_l := UiKit.label(str(spec[2]) if lvl > 0 else UiKit.t("No %s") % what, 16, UiKit.TEXT if lvl > 0 else UiKit.MUTED)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name_l)
		kit.add_child(box)
	if inv.cash > 0:
		_gear.add_child(UiKit.label(UiKit.t("Cash %d") % inv.cash, 22, Color("7dff9a")))


func _row(text: String, item_id: String) -> Control:
	var card := UiKit.card()
	card.custom_minimum_size = Vector2(0, 56)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var icon_id := "fire" if item_id.begins_with("ammo_") else item_id
	if HudIcons.has(icon_id):   # D-1322: the same pictogram as its button
		var icon := Control.new()
		icon.custom_minimum_size = Vector2(44, 44)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.draw.connect(func() -> void: HudIcons.draw(icon, icon_id, icon.size * 0.5, 17.0, Color(1, 1, 1, 0.9), 2.0))
		row.add_child(icon)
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
