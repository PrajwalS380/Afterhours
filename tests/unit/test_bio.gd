extends "res://tests/test_case.gd"
## PRO-002 bio in the app: edit (150 characters, the server filters and rate-limits), shown on the player card
## and in Discover.

const NOVA := "11111111-1111-1111-1111-111111111111"


class FakeApi:
	extends RefCounted
	var calls: Array = []

	func profile_update(fields: Dictionary) -> Dictionary:
		calls.append(fields)
		var bio := str(fields.get("bio", ""))
		if bio.contains("98765"):
			return {"ok": false, "error": "No phone numbers, links or handles in your bio."}
		if bio == "again":
			return {"ok": false, "error": "Too many changes today. Try again tomorrow."}
		return {"ok": true, "data": {"ok": true}}

	func profile_get(user_id := "") -> Dictionary:
		return {"ok": true, "data": {"found": true, "user_id": user_id, "username": "nova", "level": 3,
			"bio": "Night shifts, rooftop sunsets.", "connected": false, "can_request": false}}

	func discovery_get() -> Dictionary:
		return {"ok": true, "data": {"mode": "open_to_meet", "prefs": {}}}

	func discovery_browse(m: String, cursor: Variant = null) -> Dictionary:
		return {"ok": true, "data": {"people": [{"user_id": NOVA, "username": "nova", "level": 7, "vibe": [],
			"bio": "Here for the heists."}], "cursor": null}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_counter() -> void:
	assert_eq(ProfileScreen.bio_counter(""), "0 / 150")
	assert_eq(ProfileScreen.bio_counter("hello"), "5 / 150")


func test_save_trims_and_shows_server_refusals() -> void:
	var api := FakeApi.new()
	var s := ProfileScreen.new()
	s.api = api
	s._message = Label.new()
	await s.save_bio("  rooftop    sunsets  ")
	assert_eq(api.calls[0], {"bio": "rooftop sunsets"}, "spaces tidied")
	assert_eq(s._message.text, "Bio saved.")
	await s.save_bio("call 98765 43210")
	assert_eq(s._message.text, "No phone numbers, links or handles in your bio.", "AC1: contact details refused")
	await s.save_bio("again")
	assert_eq(s._message.text, "Too many changes today. Try again tomorrow.", "AC4: rate limit shown")
	var calls_before := api.calls.size()
	await s.save_bio("x".repeat(151))
	assert_eq(api.calls.size(), calls_before, "too long never reaches the server")
	assert_eq(s._message.text, "Keep your bio to 150 characters.")
	await s.save_bio("")
	assert_eq(s._message.text, "Bio removed.")
	s._message.free()
	s.free()


func test_shown_on_player_card_and_discover() -> void:
	var api := FakeApi.new()
	var c := PlayerCard.new()
	c.api = api
	c.user_id = NOVA
	add_child(c)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_labels(c).has("Night shifts, rooftop sunsets."), "AC3: player card")
	c.free()
	var d := DiscoveryScreen.new()
	d.api = api
	add_child(d)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_labels(d).has("Here for the heists."), "AC3: Discover")
	d.free()
