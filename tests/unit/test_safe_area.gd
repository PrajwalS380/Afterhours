extends "res://tests/test_case.gd"
## UX-005 AC3: menus and touch buttons stay clear of notches and rounded corners.

const NOTCH := {"left": 60.0, "top": 0.0, "right": 30.0, "bottom": 20.0}



func test_insets_from_the_phone_safe_area() -> void:
	# A 2400×1080 phone, landscape, camera cut-out 120 px on the left; the canvas is 1280×720 → ×(0.533, 0.667).
	var i := SafeArea.insets_of(Rect2i(120, 0, 2280, 1050), Vector2i(2400, 1080), Vector2(1280, 720))
	assert_near(i.left, 64.0, 0.01)
	assert_near(i.top, 0.0, 0.01)
	assert_near(i.right, 0.0, 0.01)
	assert_near(i.bottom, 20.0, 0.01)
	assert_eq(SafeArea.insets_of(Rect2i(), Vector2i(2400, 1080), Vector2(1280, 720)).left, 0.0, "unknown → none")


func test_place_and_unplace_round_trip() -> void:
	var canvas := Vector2(1280, 720)
	assert_eq(SafeArea.place(Vector2.ZERO, canvas, NOTCH), Vector2(60, 0))
	assert_eq(SafeArea.place(Vector2.ONE, canvas, NOTCH), Vector2(1250, 700))
	var n := Vector2(0.3, 0.8)
	var back := SafeArea.unplace(SafeArea.place(n, canvas, NOTCH), canvas, NOTCH)
	assert_near(back.x, 0.3, 0.0001)
	assert_near(back.y, 0.8, 0.0001)


func test_touch_buttons_move_in_from_the_notch() -> void:
	var tc := TouchControls.new()
	add_child(tc)
	await get_tree().process_frame
	var plain := tc._place(tc.layout["menu"][0])
	SafeArea.override = NOTCH
	var safe := tc._place(tc.layout["menu"][0])
	SafeArea.override = {}
	assert_true(safe.x > plain.x + 50.0, "the left-edge MENU button moves right of the cut-out")
	tc.free()


func test_menu_pages_add_the_inset_to_their_margins() -> void:
	SafeArea.override = NOTCH
	var p := UiKit.page("Test")
	add_child(p.root)
	await get_tree().process_frame
	var outer: MarginContainer = p.root.get_child(1)
	SafeArea.override = {}
	assert_eq(outer.get_theme_constant("margin_left"), 84)
	assert_eq(outer.get_theme_constant("margin_right"), 54)
	assert_eq(outer.get_theme_constant("margin_top"), 16)
	p.root.free()
