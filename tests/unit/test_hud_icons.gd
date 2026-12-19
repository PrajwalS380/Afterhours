extends "res://tests/test_case.gd"

## D-1313: on-screen buttons show a drawn pictogram instead of a word.

func test_every_default_button_but_interact_has_an_icon() -> void:
	var missing: Array = []
	for id in TouchControls.DEFAULT_LAYOUT.keys():
		if str(id) == "interact":
			continue
		if not HudIcons.has(str(id)):
			missing.append(id)
	assert_eq(missing, [], "buttons without an icon")

func test_unknown_ids_have_no_icon() -> void:
	assert_false(HudIcons.has("nonsense"))

func test_every_icon_draws_without_error() -> void:
	var c := Control.new()
	c.size = Vector2(100, 100)
	var drawn := [0]
	c.draw.connect(func() -> void:
		for id in HudIcons.IDS:
			HudIcons.draw(c, id, Vector2(50, 50), 20.0, Color.WHITE, 2.0)
			drawn[0] += 1)
	add_child(c)
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(drawn[0], HudIcons.IDS.size())
	c.queue_free()
