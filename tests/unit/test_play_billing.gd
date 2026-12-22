extends "res://tests/test_case.gd"
## ECO-003 / ECO-004 (D-1186): buying coins through Google Play, switched off until the plugin and the server's
## coin packs are both there; coins are added only after the server checks the receipt, then the purchase is consumed.


class FakePlugin:
	signal products_ready(json: String)
	signal purchase_done(json: String)
	signal purchases_ready(json: String)
	signal consume_done(ok: bool)
	var state := "purchased"
	var consumed: Array = []
	var left_over: Array = []

	func queryProducts(ids: PackedStringArray) -> void:
		var out := []
		for id in ids:
			if id != "coins_missing":
				out.append({"id": id, "price_text": "₹89.00", "price_micros": 89000000, "currency": "INR"})
		products_ready.emit.call_deferred(JSON.stringify(out))

	func purchase(product_id: String) -> void:
		purchase_done.emit.call_deferred(JSON.stringify({"state": state, "receipt": "{\"orderId\":\"GPA.1\"}",
			"product_id": product_id, "purchase_token": "tok1"}))

	func queryPurchases() -> void:
		purchases_ready.emit.call_deferred(JSON.stringify(left_over))

	func consume(token: String) -> void:
		consumed.append(token)
		consume_done.emit.call_deferred(true)


class Api:
	var enabled := true
	var calls: Array = []
	var pending := false

	func coin_packs_get() -> Dictionary:
		return {"ok": true, "data": {"enabled": enabled, "packs": [{"product_id": "coins_100", "coins": 100},
			{"product_id": "coins_missing", "coins": 500}] if enabled else []}}

	func coin_pack_verify(receipt: String, micros: int, currency: String) -> Dictionary:
		calls.append(["verify", receipt, micros, currency])
		if pending:
			return {"ok": true, "data": {"pending": true}}
		return {"ok": true, "data": {"ok": true, "added": 100, "balance": 140}}

	func store_list() -> Dictionary:
		return {"ok": true, "data": {"items": [], "featured": [], "owned": [], "balance": 40}}


func _reset() -> void:
	PlayBilling.plugin_override = null


func test_off_without_plugin_or_packs() -> void:
	_reset()
	assert_eq(await PlayBilling.packs(Api.new()), [], "no plugin in this build")
	PlayBilling.plugin_override = FakePlugin.new()
	var api := Api.new()
	api.enabled = false
	assert_eq(await PlayBilling.packs(api), [], "server lists no packs")
	_reset()


func test_packs_show_plays_price_and_skip_unknown_products() -> void:
	_reset()
	PlayBilling.plugin_override = FakePlugin.new()
	var packs: Array = await PlayBilling.packs(Api.new())
	assert_eq(packs.size(), 1)
	assert_eq(str(packs[0].price_text), "₹89.00")
	assert_eq(int(packs[0].coins), 100)
	_reset()


func test_buy_checks_then_consumes() -> void:
	_reset()
	var p := FakePlugin.new()
	PlayBilling.plugin_override = p
	var api := Api.new()
	var r: Dictionary = await PlayBilling.buy(api, {"product_id": "coins_100", "price_micros": 89000000, "currency": "INR"})
	assert_true(r.ok)
	assert_eq(int(r.added), 100)
	assert_eq(api.calls, [["verify", "{\"orderId\":\"GPA.1\"}", 89000000, "INR"]])
	assert_eq(p.consumed, ["tok1"], "consumed only after the server added the coins")
	# Pending: nothing consumed; cancelled: no error shown.
	api.pending = true
	p.consumed.clear()
	r = await PlayBilling.buy(api, {"product_id": "coins_100"})
	assert_true(r.get("pending", false))
	assert_eq(p.consumed, [])
	p.state = "cancelled"
	r = await PlayBilling.buy(api, {"product_id": "coins_100"})
	assert_false(r.ok)
	assert_true(r.get("cancelled", false))
	_reset()


func test_restore_finishes_left_over_purchases() -> void:
	_reset()
	var p := FakePlugin.new()
	p.left_over = [{"receipt": "r-old", "product_id": "coins_100", "purchase_token": "tok-old"}]
	PlayBilling.plugin_override = p
	assert_eq(await PlayBilling.restore(Api.new()), 100)
	assert_eq(p.consumed, ["tok-old"])
	_reset()


func test_store_shows_get_coins_only_when_on() -> void:
	_reset()
	var s := StoreScreen.new()
	s.api = Api.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(s.find_child("Pack_coins_100", true, false) == null, "hidden while off")
	s.free()
	PlayBilling.plugin_override = FakePlugin.new()
	s = StoreScreen.new()
	s.api = Api.new()
	add_child(s)
	for i in 4:
		await get_tree().process_frame
	assert_true(s.find_child("Pack_coins_100", true, false) != null)
	await s.buy_coins(s.coin_packs[0])
	assert_eq(s.balance, 140)
	assert_eq(s._message.text, "100 coins added.")
	s.free()
	_reset()
