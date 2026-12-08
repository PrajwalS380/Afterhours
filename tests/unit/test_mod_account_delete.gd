extends "res://tests/test_case.gd"
## ACC-009 AC3 (D-1028): moderators carry out deletion requests that came by email from the web page.


class FakeApi:
	extends "res://tests/unit/test_mod_tools.gd".FakeApi

	func mod_account_delete(username: String, reason: String, confirm: String) -> Dictionary:
		calls.append(["delete", username, reason, confirm])
		if username == "nobody":
			return {"ok": false, "error": "No player has that username."}
		return {"ok": true, "data": {"ok": true}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text)


func test_deletion_tab_checks_the_form_then_deletes() -> void:
	var api := FakeApi.new()
	var s := ModToolsScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	s.tab = ModToolsScreen.Tab.DELETION
	await s.reload()
	await get_tree().process_frame
	assert_true(_labels(s).has("Deletion request from the web page"))
	await s.delete_by_request("nightowl", "email request", "delete")
	assert_true(_labels(s).has("Fill in the username and reason, and type DELETE."), "needs DELETE in capitals")
	await s.delete_by_request("nightowl", "  ", "DELETE")
	assert_eq(api.calls.filter(func(c: Array) -> bool: return c[0] == "delete").size(), 0, "nothing sent yet")
	await s.delete_by_request("nobody", "email request", "DELETE")
	assert_true(_labels(s).has("No player has that username."))
	await s.delete_by_request(" nightowl ", "email request 3 Dec, confirmed", "DELETE")
	assert_eq(api.calls.back(), ["delete", "nightowl", "email request 3 Dec, confirmed", "DELETE"])
	assert_true(_labels(s).has("Account deleted."))
	s.queue_free()

