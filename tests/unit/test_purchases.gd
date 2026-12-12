extends "res://tests/test_case.gd"
## ECO-011 (D-1183): Account → Your purchases — items, coin packs with the real-money amount, refunds marked, paging.


class FakeApi:
	extends RefCounted
	var pages := 0

	func trust_get() -> Dictionary:
		return {"ok": true, "data": {"level": 1, "gates": {}}}

	func my_restrictions() -> Dictionary:
		return {"ok": true, "data": {"warnings": [], "bans": []}}

	func purchases_list(cursor: String = "") -> Dictionary:
		pages += 1
		if cursor == "":
			return {"ok": true, "data": {"cursor": "c2", "purchases": [
				{"at": 1765411200000, "kind": "coins", "item_id": "", "item": "", "coins": 500, "refunded": false, "amount": 8900, "currency": "INR"},
				{"at": 1765411100000, "kind": "item", "item_id": "outfit_night_market_tee", "item": "Night Market Tee", "coins": -120, "refunded": true}]}}
		return {"ok": true, "data": {"cursor": "", "purchases": [
			{"at": 1765000000000, "kind": "pass", "item_id": "", "item": "", "coins": -600, "refunded": false}]}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_purchase_text() -> void:
	assert_eq(AccountScreen.purchase_text({"at": 1765411200000, "kind": "item", "item": "Night Market Tee", "coins": -120}),
		"11 Dec 2025 · Night Market Tee · 120 coins")
	assert_eq(AccountScreen.purchase_text({"at": 1765411200000, "kind": "coins", "coins": 500, "amount": 8900, "currency": "INR"}),
		"11 Dec 2025 · Coin pack · 500 coins · ₹89.00", "AC2: the real-money amount")
	assert_eq(AccountScreen.purchase_text({"at": 1765411200000, "kind": "item", "item": "Tee", "coins": -120, "refunded": true}),
		"11 Dec 2025 · Tee · 120 coins (refunded)", "AC4: refunds are marked")
	assert_eq(AccountScreen.purchase_text({"at": 1765411200000, "kind": "refund", "item": "Tee", "coins": 120}),
		"11 Dec 2025 · Refund: Tee · 120 coins")


func test_account_lists_purchases_and_pages_back() -> void:
	var api := FakeApi.new()
	var s := AccountScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var labels := _labels(s)
	assert_true(labels.has("YOUR PURCHASES"))
	assert_true(labels.has("10 Dec 2025 · Night Market Tee · 120 coins (refunded)"), "refunded row")
	assert_eq(s.purchases.size(), 2)
	await s.load_older_purchases()
	await get_tree().process_frame
	assert_eq(s.purchases.size(), 3, "older page added")
	assert_eq(s.purchases_cursor, "")
	assert_true(_labels(s).any(func(t: String) -> bool: return t.contains("Night Pass")))
	s.free()


func test_purchases_go_into_the_data_export() -> void:
	var api := ExportApi.new()
	var s := AccountScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await s.download()
	var data: Dictionary = JSON.parse_string(s.exported_text)
	assert_eq((data.get("purchases", []) as Array).size(), 3, "AC3: every page of purchases is in the export")
	s.free()


class ExportApi:
	extends FakeApi

	func account_export() -> Dictionary:
		return {"ok": true, "data": {"exported_at": 1, "account": {"username": "nova"}}}
