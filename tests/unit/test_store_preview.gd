extends "res://tests/test_case.gd"
## ECO-005 AC1: every store item can be previewed on my own avatar before buying.

const StoreTest := preload("res://tests/unit/test_store.gd")
const CATALOG := [
	{"id": "outfit_rain_jacket_pink", "type": "outfit", "name": "Rain Jacket — Neon Pink", "price": 300},
	{"id": "outfit_harbour_hoodie", "type": "outfit", "name": "Harbour Hoodie", "price": 250},
	{"id": "outfit_night_market_tee", "type": "outfit", "name": "Night Market Tee", "price": 120},
	{"id": "hair_undercut_teal", "type": "hair", "name": "Undercut — Teal Dye", "price": 150},
	{"id": "hair_braid_silver", "type": "hair", "name": "Silver Braid", "price": 150},
	{"id": "acc_round_glasses", "type": "accessory", "name": "Round Glasses", "price": 80},
	{"id": "acc_sodium_cap", "type": "accessory", "name": "Sodium-Light Cap", "price": 90},
	{"id": "skin_vesper_chrome", "type": "weapon_skin", "name": "Vesper 9 — Chrome", "price": 200},
	{"id": "skin_kestrel_rainwash", "type": "weapon_skin", "name": "Kestrel AR — Rainwash", "price": 220},
	{"id": "emote_slow_clap", "type": "emote", "name": "Slow Clap", "price": 60},
	{"id": "emote_umbrella_twirl", "type": "emote", "name": "Umbrella Twirl", "price": 90},
	{"id": "frame_neon_border", "type": "frame", "name": "Neon Border", "price": 100},
]


func test_every_catalog_item_and_unknown_items_have_a_preview() -> void:
	for it in CATALOG + [{"id": "outfit_new_from_config", "type": "outfit", "name": "New", "price": 10},
			{"id": "pass_x", "type": "pass", "name": "Pass", "price": 10}]:
		var look := StorePreview.look_for(it)
		assert_false(look.is_empty(), "preview for " + str(it.id))
		assert_true(StorePreview.caption(it).contains(str(it.name)))
	var a := StorePreview.look_for({"id": "outfit_new_from_config", "type": "outfit"})
	assert_eq(a, StorePreview.look_for({"id": "outfit_new_from_config", "type": "outfit"}), "stable")
	assert_false(JSON.stringify(StorePreview.LOOKS).contains("damage"), "looks only")


func test_preview_puts_the_item_on_my_own_look() -> void:
	var p := AvatarPreview.new(Vector2i(120, 160))
	add_child(p)
	var mine := AvatarRecipe.new()
	mine.hair_style = 3
	p.show_with(mine.to_code(), StorePreview.look_for(CATALOG[0]))
	assert_eq(p.person.jacket, Color("c2185b"), "jacket from the item")
	assert_eq(p.person.hair_style, AvatarRecipe.HAIR_STYLES[3], "the rest is still me")
	p.show_with(mine.to_code(), StorePreview.look_for(CATALOG[6]))
	assert_eq(p.person.headwear, "cap")
	p.show_with(mine.to_code(), StorePreview.look_for(CATALOG[7]))
	assert_true(p.person.armed, "weapon finish shown on the gun")
	p.show_with(mine.to_code(), StorePreview.look_for(CATALOG[9]))
	assert_true(p.dancing, "emote preview moves")
	await get_tree().process_frame
	p.queue_free()


func test_store_preview_button_shows_the_item_then_buy_or_close() -> void:
	var api := StoreTest.FakeApi.new()
	var s := StoreScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	var previews := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Preview")
	assert_eq(previews.size(), 4, "a Preview button on every item")
	s.show_preview("outfit_harbour_hoodie")
	await get_tree().process_frame
	assert_true(s.preview != null and is_instance_valid(s.preview))
	assert_eq(s.preview.person.jacket, Color("1f3b4d"))
	var labels := s.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(labels.has("Harbour Hoodie on you"))
	var buy := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.text == "Buy · 250" and not b.is_queued_for_deletion())
	assert_true(buy.size() >= 1, "buy from the preview")
	s.show_preview("outfit_rain_jacket_pink")       # 300 > 250 coins
	await get_tree().process_frame
	labels = s.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text)
	assert_true(labels.has("You need 50 more coins."), "clear message when short")
	for b in s.find_children("*", "Button", true, false):
		if (b as Button).text == "Close preview" and not b.is_queued_for_deletion():
			(b as Button).pressed.emit()
			break
	await get_tree().process_frame
	assert_eq(s.previewing, "")
	assert_eq(api.calls.size(), 0, "previewing never buys")
	s.queue_free()


func test_cap_and_glasses_build() -> void:
	for hw in ["cap", "glasses"]:
		var h := StandInHuman.new()
		h.headwear = hw
		add_child(h)
		assert_true(h.mesh_instance() != null)
		h.queue_free()
