extends "res://tests/test_case.gd"
## DR-018 crew bank client (D-1051): balances apart, two-key withdrawals, freezes, the split rule, upgrades, ledger.

const ME := "11111111-1111-1111-1111-111111111111"
const NIA := "22222222-2222-2222-2222-222222222222"


class FakeApi:
	extends RefCounted
	var role := "leader"
	var calls: Array = []

	func crew_get(_id := "") -> Dictionary:
		return {"ok": true, "data": {"crew": {"crew_id": "c1", "name": "Night Shift", "my_role": role, "members": [
			{"user_id": ME, "username": "me", "role": role}, {"user_id": NIA, "username": "nia", "role": "member"}]}}}

	func crew_bank_get(_w: String) -> Dictionary:
		var d := {"clean": 12000, "dirty": 50000, "split": {"rule": "equal", "bank_pct": 20}, "upgrades": ["hq_garage"],
			"limits": {"per_day": 20000, "two_key_over": 5000},
			"ledger": [{"id": "e1", "at": 1, "kind": "in", "by": "server", "user": "", "clean": 0, "dirty": 50000, "note": "job"}]}
		if role != "member":
			d.pending = [{"id": "r1", "kind": "withdraw", "by": NIA, "amount": 8000, "dirty": false}]
			d.frozen = []
		return {"ok": true, "data": d}

	func crew_bank_withdraw(w: String, amount: int, dirty := false) -> Dictionary:
		calls.append(["withdraw", w, amount, dirty])
		return {"ok": true, "data": {"ok": true, "pending": "r9"} if amount > 5000 else {"ok": true, "balance": 1}}

	func crew_bank_approve(w: String, id: String) -> Dictionary:
		calls.append(["approve", id])
		return {"ok": true, "data": {"ok": true}}

	func crew_split_set(w: String, rule: String, pct: int) -> Dictionary:
		calls.append(["split", rule, pct])
		return {"ok": true, "data": {"ok": true}}

	func crew_bank_freeze(w: String, user: String, on: bool) -> Dictionary:
		calls.append(["freeze", user, on])
		return {"ok": true, "data": {"ok": true}}

	func crew_upgrade_buy(w: String, up: String) -> Dictionary:
		calls.append(["upgrade", up])
		return {"ok": true, "data": {"ok": true}}


func _bank(role: String, world := "w1") -> CrewBankScreen:
	var api := FakeApi.new()
	api.role = role
	var s := CrewBankScreen.new()
	s.api = api
	s.world_id = world
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func _texts(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_without_a_world_the_bank_explains_itself() -> void:
	Settings.load_from_disk("user://test_crew_bank.cfg")
	var s := await _bank("leader", "")
	assert_true(s.find_child("BankClosed", true, false) != null)
	assert_true(_texts(s).any(func(t: String) -> bool: return t.contains("real money")), "in-game money only (AC1)")
	s.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute("user://test_crew_bank.cfg")


func test_balances_are_shown_apart_and_whole_amounts_only() -> void:
	var s := await _bank("member")
	var texts := _texts(s)
	assert_true(texts.has("Clean: 12000") and texts.any(func(t: String) -> bool: return t.begins_with("Dirty: 50000")), "AC4")
	assert_true(s.find_child("SplitRule", true, false) == null, "members don't set the rule")
	assert_true(s.find_child("Pending_r1", true, false) == null, "members don't see others' requests")
	await s.withdraw("12.5")
	assert_true(s.api.calls.is_empty(), "no fractions (AC8)")
	await s.withdraw("8000")
	assert_eq(s.api.calls.back(), ["withdraw", "w1", 8000, false])
	assert_true(s._message.text.contains("second officer"), "above the two-key amount it waits (AC3)")
	s.free()


func test_officers_approve_freeze_and_the_leader_sets_the_rule() -> void:
	var s := await _bank("leader")
	assert_true(s.find_child("Pending_r1", true, false) != null)
	await s.approve("r1")
	assert_eq(s.api.calls.back(), ["approve", "r1"])
	await get_tree().process_frame
	assert_true(s.find_child("Freeze_" + NIA, true, false) != null)
	await s.freeze(NIA, true)
	assert_eq(s.api.calls.back(), ["freeze", NIA, true])
	await s.set_rule("contribution", 30)
	assert_eq(s.api.calls.back(), ["split", "contribution", 30])
	await get_tree().process_frame
	var buy: Button = (s.find_child("Upgrade_hq_workshop", true, false) as Node).find_children("*", "Button", true, false)[0]
	assert_false(buy.disabled, "12000 clean covers the 8000 workshop")
	var safe: Button = (s.find_child("Upgrade_hq_safehouse", true, false) as Node).find_children("*", "Button", true, false)[0]
	assert_true(safe.disabled, "not enough for the safehouse")
	await s.buy("hq_workshop")
	assert_eq(s.api.calls.back(), ["upgrade", "hq_workshop"])
	s.free()


func test_hq_level_and_ledger_lines() -> void:
	assert_eq(CrewBankScreen.hq_level([]), 1)
	assert_eq(CrewBankScreen.hq_level(["hq_garage", "hq_workshop"]), 3)
	assert_eq(CrewBankScreen.hq_level(["hq_garage", "hq_workshop", "hq_armory", "hq_safehouse"]), 4)
	var line := CrewBankScreen.ledger_line({"at": 1000, "kind": "out", "by": NIA, "clean": -800, "dirty": 0, "note": "fuel"}, {NIA: "nia"})
	assert_true(line.contains("Withdrawal") and line.contains("nia") and line.contains("-800 clean") and line.contains("fuel"), line)
