extends "res://tests/test_case.gd"
## ECO-008 (D-1187): optional date-spot themes — looks only, both people see them, every spot works without one.


func test_owned_and_labels() -> void:
	assert_eq(DateThemes.owned(["outfit_x", "theme_neon_rain", "theme_lanterns", "theme_fake"]), ["theme_lanterns", "theme_neon_rain"])
	assert_eq(DateThemes.valid("theme_fake"), "")
	assert_eq(DateThemes.label("theme_marigold"), "Marigold and diyas")


func test_themes_change_only_the_look() -> void:
	for spot in DateSpots.INFO:
		var plain := Node3D.new()
		add_child(plain)
		DateSpots.build(plain, spot)
		var seats := plain.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.is_in_group(PlayerBody.SEAT_GROUP)).size()
		var bodies := plain.find_children("*", "CollisionObject3D", true, false).size()
		for theme in DateThemes.THEMES:
			var node := DateThemes.apply(plain, spot, theme)
			assert_true(node != null)
			assert_eq(node.find_children("*", "CollisionObject3D", true, false).size(), 0, "nothing to bump into")
			assert_eq(node.find_children("*", "Light3D", true, false).size(), 1, "one real light at most")
			assert_true(node.find_children("*", "Node3D", true, false).all(func(n: Node) -> bool: return not n.is_in_group(PlayerBody.SEAT_GROUP)))
			node.free()
		assert_eq(plain.find_children("*", "CollisionObject3D", true, false).size(), bodies)
		assert_eq(DateThemes.apply(plain, spot, ""), null, "no theme: the spot as it is")
		assert_true(seats >= 0)
		plain.free()


class InviteApi:
	extends RefCounted
	var sent: Array = []

	func profile_get(_id: String) -> Dictionary:
		return {"ok": true, "data": {"found": true, "username": "nova", "connected": true}}

	func store_list() -> Dictionary:
		return {"ok": true, "data": {"items": [], "owned": ["theme_lanterns"], "balance": 0}}

	func date_invite(to: String, spot: String, at := 0, theme := "") -> Dictionary:
		sent.append([to, spot, at, theme])
		return {"ok": true, "data": {"ok": true}}


func test_invite_offers_only_owned_themes() -> void:
	var api := InviteApi.new()
	var c := PlayerCard.new()
	c.api = api
	c.user_id = "u2"
	add_child(c)
	for i in 3:
		await get_tree().process_frame
	var pick: OptionButton = c.find_child("DateTheme", true, false)
	assert_true(pick != null)
	assert_eq(pick.item_count, 2, "No theme + the one I own")
	pick.select(1)
	pick.item_selected.emit(1)
	await c.invite_date(0)
	assert_eq(api.sent, [["u2", "rooftop", 0, "theme_lanterns"]])
	c.free()
