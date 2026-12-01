extends "res://tests/test_case.gd"
## Store and coins (ECO-001/002, Agent B's B-15) against a fake server.


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var balance := 250
	var owned: Array = ["hair_braid_silver"]
	var claimed := false

	func store_list() -> Dictionary:
		return {"ok": true, "data": {"balance": balance, "owned": owned, "featured": ["emote_slow_clap"], "items": [
			{"id": "outfit_rain_jacket_pink", "type": "outfit", "name": "Rain Jacket — Neon Pink", "price": 300},
			{"id": "outfit_harbour_hoodie", "type": "outfit", "name": "Harbour Hoodie", "price": 250},
			{"id": "hair_braid_silver", "type": "hair", "name": "Silver Braid", "price": 150},
			{"id": "emote_slow_clap", "type": "emote", "name": "Slow Clap", "price": 60}]}}

	func store_buy(item_id: String) -> Dictionary:
		calls.append(["buy", item_id])
		balance -= 250
		owned.append(item_id)
		return {"ok": true, "data": {"ok": true, "balance": balance, "owned": owned}}

	func coins_claim_daily() -> Dictionary:
		calls.append(["daily"])
		if claimed:
			return {"ok": false, "error": "Already claimed today. Come back tomorrow."}
		claimed = true
		balance += 10
		return {"ok": true, "data": {"ok": true, "added": 10, "balance": balance}}


func _texts(n: Node, cls: String) -> Array:
	return n.find_children("*", cls, true, false).map(func(c: Control) -> String: return c.text)


func _press(n: Node, text: String) -> void:
	for b in n.find_children("*", "Button", true, false):
		if (b as Button).text == text:
			(b as Button).pressed.emit()
			return
	assert_true(false, "no button " + text)


func test_coin_text() -> void:
	assert_eq(StoreScreen.coin_text(1), "1 coin")
	assert_eq(StoreScreen.coin_text(120), "120 coins")


func test_lists_owned_featured_and_affordable() -> void:
	var api := FakeApi.new()
	var s := StoreScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	var labels := _texts(s, "Label")
	assert_true(labels.has("250 coins"))
	assert_true(labels.has("FEATURED TODAY"))
	assert_true(labels.has("Owned ✓"), "silver braid")
	var too_dear := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Buy · 300")
	assert_true((too_dear[0] as Button).disabled, "can't afford 300")
	s.free()


func test_buying_needs_two_taps_and_updates_balance() -> void:
	var api := FakeApi.new()
	var s := StoreScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	var coins := [-1]
	s.balance_changed.connect(func(c: int) -> void: coins[0] = c)
	_press(s, "Buy · 250")
	assert_true(api.calls.is_empty(), "first tap only asks to confirm")
	await get_tree().process_frame
	await s.buy("outfit_harbour_hoodie")
	assert_eq(api.calls, [["buy", "outfit_harbour_hoodie"]])
	assert_eq(coins[0], 0, "the lobby counter hears the new balance")
	await s.claim_daily()
	assert_eq(s.balance, 10)
	await s.claim_daily()
	assert_eq(s.balance, 10, "only once a day")
	s.free()
