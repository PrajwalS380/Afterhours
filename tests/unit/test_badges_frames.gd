extends "res://tests/test_case.gd"
## PRO-008: pick up to 3 earned badges and one owned frame (profile); others see them on the player card, the frame
## only as a border around the avatar (never like a badge).


class Api:
	extends "res://tests/unit/test_social_screens.gd".FakeApi

	func badges_list() -> Dictionary:
		return {"ok": true, "data": {"earned": [{"id": "badge_s1_gold", "at": 1}, {"id": "badge_first_extract", "at": 2},
			{"id": "badge_clutch_reviver", "at": 3}, {"id": "badge_night_owl", "at": 4}], "shown": ["badge_s1_gold"],
			"frame": "", "frames_owned": ["frame_neon_border"]}}


class CardApi:
	extends RefCounted

	func profile_get(user_id := "") -> Dictionary:
		return {"ok": true, "data": {"found": true, "user_id": user_id, "username": "nova", "level": 3, "connected": false,
			"can_request": false, "badges": ["badge_s1_gold", "badge_first_extract"], "frame": "frame_neon_border"}}


func test_names() -> void:
	assert_eq(BadgeNames.badge("badge_s1_gold"), "S1 Gold")
	assert_eq(BadgeNames.badge("badge_first_extract"), "First Extract")
	assert_eq(BadgeNames.frame("frame_neon_border"), "Neon Border")
	assert_eq(BadgeNames.frame_color("frame_neon_border"), BadgeNames.frame_color("frame_neon_border"), "steady colour")


func test_pick_badges_and_frame() -> void:
	var api := Api.new()
	var s := ProfileScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var buttons := s.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	assert_true(buttons.has("S1 Gold") and buttons.has("Night Owl"), "AC1: earned badges listed")
	assert_true(buttons.has("No frame") and buttons.has("Frame: Neon Border"), "owned frames listed")
	s.toggle_badge("badge_first_extract", true)
	s.toggle_badge("badge_clutch_reviver", true)
	s.toggle_badge("badge_night_owl", true)
	await s.save_badges()
	assert_eq(s._message.text, "Pick up to 3 badges.", "AC3: at most 3")
	s.toggle_badge("badge_night_owl", false)
	s.picked_frame = "frame_neon_border"
	await s.save_badges()
	assert_eq(api.calls.back(), ["profile_update", {"badges": ["badge_s1_gold", "badge_first_extract", "badge_clutch_reviver"],
		"frame": "frame_neon_border"}])
	s.free()


func test_player_card_shows_badges_and_frame_border() -> void:
	var c := PlayerCard.new()
	c.api = CardApi.new()
	c.user_id = "11111111-1111-1111-1111-111111111111"
	add_child(c)
	await get_tree().process_frame
	await get_tree().process_frame
	var labels := c.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(labels.has("Badges: S1 Gold, First Extract"))
	assert_false(labels.any(func(t: String) -> bool: return t.contains("Neon Border")), "AC4: a frame is never written like a badge")
	var frame := c.find_child("Frame", true, false)
	assert_true(frame != null and frame.find_children("*", "AvatarPreview", true, false).size() == 1, "drawn around the avatar")
	c.free()
