extends "res://tests/test_case.gd"
## Main lobby (Step 2.8): rooftop backdrop with my avatar, Play + mode select, More panel.

const TEST_PATH := "user://test_lobby_settings.cfg"


func _lobby() -> Control:
	Settings.load_from_disk(TEST_PATH)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	return lobby


func _done(lobby: Control) -> void:
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_mode_is_remembered() -> void:
	var lobby := await _lobby()
	assert_eq(lobby._mode_label.text, "LAST CALL · BOTS", "default works without a server")
	lobby.set_mode("training")
	assert_eq(lobby._mode_label.text, "RANGE")
	assert_eq(Settings.get_value("profile", "mode"), "training")
	_done(lobby)


func test_mode_select_lists_every_mode() -> void:
	var lobby := await _lobby()
	var page: Control = lobby.open_mode_select()
	for m in lobby.MODES:
		assert_true(lobby.mode_cards.has(m[0]), "%s has a card or a switch" % m[0])
	for g: Array in ModeStrip.GROUPS:          # D-1614: a picture and one name, no paragraphs
		assert_true(ModeStrip.picture(g[0]) != null, "%s has its own picture" % g[0])
	for l: Label in page.find_children("*", "Label", true, false):
		if l.is_visible_in_tree():
			assert_true(l.text.split(" ", false).size() <= 4, "short enough to take in at a glance: " + l.text)
	_done(lobby)


func test_more_panel_has_dev_tools() -> void:
	var lobby := await _lobby()
	var page: Control = lobby.open_more()
	var texts := page.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	assert_true(texts.has("Connect to dev server"))
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("G1 tests")))
	_done(lobby)


func test_backdrop_shows_my_look() -> void:
	var lobby := await _lobby()
	var code := AvatarRecipe.presets()[4].to_code()
	lobby.backdrop.show_avatar(code)
	await get_tree().process_frame
	assert_eq(lobby.backdrop.person.skin, AvatarRecipe.presets()[4].skin)   # the hero wears my skin tone (D-1556)
	_done(lobby)


class FakePartyApi:
	extends RefCounted
	var party: Variant = null
	func party_get() -> Dictionary:
		return {"ok": true, "data": {"party": party, "invites": []}}


func test_party_members_stand_beside_me() -> void:
	var lobby := await _lobby()
	var fake := FakePartyApi.new()
	var look := AvatarRecipe.presets()[2].to_code()
	fake.party = {"id": "p1", "leader": "u1", "members": [
		{"user_id": "u1", "username": "me_here", "avatar_id": "", "ready": true},
		{"user_id": "u2", "username": "nova", "avatar_id": look, "ready": true},
		{"user_id": "u3", "username": "rook", "avatar_id": "", "ready": false}]}
	lobby.api = fake
	lobby._username = "me_here"
	await lobby.refresh_party()
	var party: PartyLineup = lobby.backdrop.party
	assert_eq(party.shown.size(), 2, "the other two members, not me (AC1)")
	assert_eq(party.shown[0].username, "nova")
	var tag := party.find_child("Tag", true, false) as Label3D
	assert_true(tag.text.contains("nova") and tag.text.contains("✓"), "name and ready tick")
	var nova := party.get_node("Member0").get_child(0) as HeroFigure
	assert_eq(nova.skin, AvatarRecipe.presets()[2].skin, "their own look")
	fake.party = null
	await lobby.refresh_party()
	assert_eq(party.shown.size(), 0, "leaving the party clears them")
	lobby._username = ""
	_done(lobby)


func test_lineup_caps_and_skips_redraws() -> void:
	var l := PartyLineup.new()
	add_child(l)
	var many := []
	for i in 6:
		many.append({"user_id": "u%d" % i, "username": "p%d" % i, "avatar_id": "", "ready": false})
	l.show_members(many, "u0")
	assert_eq(l.shown.size(), PartyLineup.MAX_SHOWN)
	var first := l.get_child(0)
	l.show_members(many, "u0")
	assert_true(l.get_child(0) == first, "same party → nothing rebuilt")
	l.free()


func test_ranked_is_a_mode_and_waits_longer() -> void:
	var ids: Array = load("res://game/scenes/boot/boot.gd").MODES.map(func(m: Array) -> String: return m[0])
	assert_true(ids.has("ranked"), "Ranked in the mode list (MM-011)")
	var dc := load("res://game/core/dev_connect.gd")
	assert_true(dc.RANKED_MAX_S > dc.QUEUE_MAX_S, "ranked has no bots, so the app waits longer before giving up")
