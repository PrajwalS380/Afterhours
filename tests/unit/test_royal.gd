extends "res://tests/test_case.gd"
## D-1556 the Royal Terrace: title and lobby, the heroes made from the CC0 body data, and our own wordmark.

const TEST_PATH := "user://test_royal_settings.cfg"
const Boot := preload("res://game/scenes/boot/boot.gd")


func _lobby() -> Control:
	Settings.load_from_disk(TEST_PATH)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	return lobby


func _done(n: Node) -> void:
	n.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_the_royal_lobby_is_the_default_and_every_button_is_there() -> void:
	var lobby := await _lobby()
	assert_true(lobby.royal != null and lobby.backdrop == lobby.royal, "the terrace is the lobby")
	assert_true(lobby._play_box.visible, "one START button")
	var bar: Control = lobby.find_child("Bar", true, false)
	var texts := bar.get_children().map(func(b: Button) -> String: return b.text)
	for t in ["Store", "Look", "Hero", "Emote", "Party", "People", "Alerts", "My room", "Go out", "More"]:
		assert_true(texts.has(t), "%s is in the bar" % t)
	for b: Button in bar.get_children():
		assert_true(b.custom_minimum_size.x >= 56.0 and b.custom_minimum_size.y >= 56.0, "%s is big enough for a thumb" % b.text)
		assert_true(b.has_node("Icon"), "%s has its own icon" % b.text)
	assert_true(bar.get_combined_minimum_size().x + 28.0 < 1280.0 - 372.0, "the bar never runs under START on a narrow screen")
	_done(lobby)


func test_hero_button_switches_the_hero_and_remembers() -> void:
	var lobby := await _lobby()
	assert_eq(lobby.royal.person.who, "male")
	lobby.royal.switch_hero()
	assert_eq(lobby.royal.person.who, "female")
	assert_eq(Settings.get_value("profile", "hero"), "female", "remembered")
	_done(lobby)


func test_heroes_have_a_body_a_face_that_moves_and_stand_on_the_floor() -> void:
	for who: String in ["male", "female"]:
		var h := HeroFigure.new()
		h.who = who
		add_child(h)
		await get_tree().process_frame
		var names := h.find_children("*", "MeshInstance3D", true, false).map(func(m: Node) -> String: return String(m.name))
		for part in ["body", "eyes", "brows", "lashes", "suit", "shoes", "hair"]:
			assert_true(names.has(part), "%s: %s" % [who, part])
		var body: MeshInstance3D = h.find_child("body", true, false)
		for s in ["blink", "smile", "brow_up", "mouth_open"]:
			assert_true(body.find_blend_shape_by_name(s) >= 0, "%s can %s" % [who, s])
		var shoes: MeshInstance3D = h.find_child("shoes", true, false)
		assert_true(absf(shoes.mesh.get_aabb().position.y) < 0.02, "%s's soles are on the floor" % who)
		var top := body.mesh.get_aabb().end.y
		assert_true(top > 1.5 and top < 1.95, "%s is a grown person's height (%.2f m)" % [who, top])
		h.free()


func test_wearing_a_look_puts_on_its_skin_tone() -> void:
	var h := HeroFigure.new()
	h.wear("v1-s0-h0-c3-f0-t0-p1-b1")
	var pale := h.skin_tone.get_luminance()
	h.wear("v1-s7-h0-c0-f0-t0-p1-b1")
	assert_true(h.skin_tone.get_luminance() < pale, "a dark tone is darker than a pale one")
	h.wear("nonsense")
	assert_eq(h.skin, 7, "a broken code changes nothing")
	h.free()


func test_emotes_move_the_body_and_end() -> void:
	var h := HeroFigure.new()
	add_child(h)
	await get_tree().process_frame
	assert_false(h.play_emote("toast"), "paired emotes need someone else")
	var b := h.skeleton.find_bone("upperarm01_R")
	var before := h.skeleton.get_bone_pose_rotation(b)
	assert_true(h.play_emote("wave"))
	for i in 20:
		h._process(0.05)
	assert_true(before.angle_to(h.skeleton.get_bone_pose_rotation(b)) > 0.8, "the arm goes up")
	for i in 60:
		h._process(0.05)
	assert_eq(h.emote, "", "and comes down by itself")
	assert_true(before.angle_to(h.skeleton.get_bone_pose_rotation(b)) < 0.1)
	h.free()


func test_wordmark_draws_every_letter_of_the_name() -> void:
	var w := RoyalWordmark.new()
	add_child(w)
	for c in "AFTERHOURS":
		assert_true(RoyalWordmark._width_of(c) > 0.3, c)
	assert_true(w.width() > w.letter_h * 7.0)
	w.free()
