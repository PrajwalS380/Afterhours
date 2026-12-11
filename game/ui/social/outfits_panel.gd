class_name OutfitsPanel
extends VBoxContainer
## Saved outfits (AVA-008): 3 free slots for the clothes you are wearing — e.g. combat, date, crew.
##   • "Wear" puts that outfit on at once (one tap, AC3): only clothes change; body, face, skin and hair stay.
##   • "Save here" stores what you wear now; a filled slot asks once more before it is replaced (edge case).
##   • Kept on the phone and, when signed in, on the account (`outfits_get/set`), so a new phone gets them (AC4).
##     The account wins when both have a slot.
## The owner screen gives `get_recipe` (the look being edited) and `wear` (called with the changed look).

const SLOTS := 3
const NAME_MAX := 24

var api = SocialApi.new()
var get_recipe := Callable()          ## () -> AvatarRecipe
var wear := Callable()                ## (AvatarRecipe) -> void
var outfits: Array = []               ## SLOTS entries: {name, code} or {} (tests read it)
var _name: LineEdit
var _rows: VBoxContainer
var _message: Label
var _confirm := -1                    ## the filled slot waiting for a second "Save here" tap


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	add_child(UiKit.section("Saved outfits"))
	_name = LineEdit.new()
	_name.placeholder_text = UiKit.t("Name for the outfit (optional)")
	_name.max_length = NAME_MAX
	_name.custom_minimum_size = Vector2(0, 52)
	_name.add_theme_font_size_override("font_size", 18)
	add_child(_name)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	add_child(_rows)
	_message = UiKit.label("", 16, UiKit.MUTED)
	add_child(_message)
	outfits = load_local()
	_draw_rows()
	if _online():
		await sync_from_account()


func _online() -> bool:
	return api.signed_in() and api.has_method("outfits_get")


## Slots stored on this phone: always SLOTS entries.
static func load_local() -> Array:
	var raw = Settings.get_value("profile", "outfits")
	var out: Array = []
	for i in SLOTS:
		var e = raw[i] if raw is Array and i < (raw as Array).size() else {}
		out.append(e if e is Dictionary and AvatarRecipe.is_outfit_code(str(e.get("code", ""))) else {})
	return out


static func save_local(list: Array) -> void:
	Settings.set_value("profile", "outfits", list)


## The account's slots replace this phone's (AC4: the same outfits on every phone); slots only this phone has
## (saved while offline) go up to the account.
func sync_from_account() -> void:
	var r: Dictionary = await api.outfits_get()
	if not is_inside_tree() or not r.get("ok", false):
		return
	var on_account := {}
	for o in r.data.get("outfits", []):
		var slot := int(o.get("slot", -1))
		if slot >= 0 and slot < SLOTS and AvatarRecipe.is_outfit_code(str(o.get("code", ""))):
			outfits[slot] = {"name": str(o.get("name", "")), "code": str(o.code)}
			on_account[slot] = true
	save_local(outfits)
	_draw_rows()
	for i in SLOTS:
		var e: Dictionary = outfits[i]
		if not e.is_empty() and not on_account.has(i):
			await api.outfits_set(i, str(e.get("name", "")), str(e.code))
			if not is_inside_tree():
				return


func _draw_rows() -> void:
	for c in _rows.get_children():
		c.queue_free()
	for i in SLOTS:
		var e: Dictionary = outfits[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var title := UiKit.label(slot_name(i), 18, UiKit.TEXT if not e.is_empty() else UiKit.MUTED)
		title.name = "Title"
		row.add_child(title)
		var w := UiKit.button("Wear", 18, func() -> void: wear_slot(i))
		w.name = "Wear"
		w.disabled = e.is_empty()
		w.custom_minimum_size = Vector2(100, 56)
		row.add_child(w)
		var s := UiKit.button(UiKit.t("Tap again to replace") if _confirm == i else UiKit.t("Save here"), 18,
			func() -> void: await save_slot(i))
		s.name = "Save"
		s.custom_minimum_size = Vector2(150, 56)
		row.add_child(s)
		_rows.add_child(row)


func slot_name(i: int) -> String:
	var e: Dictionary = outfits[i]
	return UiKit.t("Empty slot %d") % (i + 1) if e.is_empty() else str(e.get("name", ""))


## One tap: the outfit's clothes go on the look being edited, at once.
func wear_slot(i: int) -> bool:
	var e: Dictionary = outfits[i]
	if e.is_empty() or not get_recipe.is_valid():
		return false
	var r: AvatarRecipe = AvatarRecipe.from_code((get_recipe.call() as AvatarRecipe).to_code())
	if not r.wear_outfit(str(e.code)):
		return false
	if wear.is_valid():
		wear.call(r)
	UiKit.set_message(_message, UiKit.t("Wearing %s.") % slot_name(i), UiKit.OK)
	return true


## Saves what you wear now into slot i. A filled slot needs a second tap (the overwrite prompt).
func save_slot(i: int) -> bool:
	if not get_recipe.is_valid():
		return false
	if not (outfits[i] as Dictionary).is_empty() and _confirm != i:
		_confirm = i
		UiKit.set_message(_message, UiKit.t("%s is already saved there. Tap again to replace it.") % slot_name(i), UiKit.WARN)
		_draw_rows()
		return false
	_confirm = -1
	var code := (get_recipe.call() as AvatarRecipe).outfit_code()
	var name := _name.text.strip_edges().substr(0, NAME_MAX)
	if name == "":
		name = UiKit.t("Outfit %d") % (i + 1)
	outfits[i] = {"name": name, "code": code}
	save_local(outfits)
	_name.text = ""
	_draw_rows()
	UiKit.set_message(_message, UiKit.t("Saved as %s.") % name, UiKit.OK)
	if _online():
		var r: Dictionary = await api.outfits_set(i, name, code)
		if not is_inside_tree():
			return true
		if r.get("ok", false):
			for o in r.data.get("outfits", []):   # the server may have tidied the name
				if int(o.get("slot", -1)) == i:
					outfits[i] = {"name": str(o.get("name", name)), "code": code}
			save_local(outfits)
			_draw_rows()
		else:
			UiKit.set_message(_message, UiKit.t("Saved on this phone; the account will get it next time."), UiKit.WARN)
	return true
