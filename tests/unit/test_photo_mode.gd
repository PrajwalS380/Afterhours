extends "res://tests/test_case.gd"
## DATE-008 (D-1062): photo mode on the rooftop — filters, poses, taking a photo, the other person deciding — and
## seeing a saved photo again in the Memory Book, redrawn from its recipe.

const OTHER := "11111111-1111-1111-1111-111111111111"
const ME := "22222222-2222-2222-2222-222222222222"
const SHOT := {"id": "p1", "spot": "rooftop", "filter": "noir", "cam": {"x": -2.2, "y": 1.3, "z": -6.2, "yaw": 2.8, "pitch": -0.05},
	"people": [{"id": ME, "spot": {"x": -0.55, "z": -4.05, "yaw": 0.0, "pose": "sit", "emote": "peace"}},
		{"id": OTHER, "spot": {"x": 0.55, "z": -4.05, "yaw": 0.0, "pose": "sit", "emote": "laugh"}}]}


class Api:
	extends "res://tests/unit/test_rooftop_date.gd".Api
	var photo_calls: Array = []

	func date_room_photo(id: String, filter: String, cam: Dictionary) -> Dictionary:
		photo_calls.append([filter, cam, moves[-1].duplicate() if not moves.is_empty() else {}])
		room["photo"] = {"id": "p9", "by": "me", "filter": filter}
		return {"ok": true, "data": room.duplicate(true)}

	func date_room_photo_answer(id: String, photo_id: String, keep: bool) -> Dictionary:
		calls.append(["photo_answer", photo_id, keep])
		room.erase("photo")
		return {"ok": true, "data": room.duplicate(true)}


class BookApi:
	extends "res://tests/unit/test_memory_book.gd".FakeApi

	func memory_book(with_user: String) -> Dictionary:
		var r: Dictionary = super(with_user)
		r.data.entries.push_front({"type": "photo", "at": 1796200000000, "data": SHOT})
		return r


func _open(api: Api) -> RooftopDate:
	var d := RooftopDate.new()
	d.api = api
	d.date = api.dates[0]
	d.send_every = 0.0
	d.leave_to = ""
	add_child(d)
	await get_tree().physics_frame
	await get_tree().process_frame
	return d


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(c: Node) -> bool:
		return not c.is_queued_for_deletion() and c.is_visible_in_tree()).map(func(c: Button) -> String: return c.text)


func test_filters_grade_the_scene() -> void:
	var env := Environment.new()
	PhotoFilter.apply(env, "noir")
	assert_true(env.adjustment_enabled)
	assert_eq(env.adjustment_saturation, 0.0, "noir is black and white")
	PhotoFilter.apply(env, "nonsense")
	assert_false(env.adjustment_enabled, "unknown → natural")
	assert_eq(PhotoFilter.ORDER.size(), 5)


func test_take_a_photo_with_pose_and_filter() -> void:
	var api := Api.new()
	api.room.state = "live"
	var d := await _open(api)
	d.set_photo_mode(true)
	await get_tree().process_frame
	var b := _buttons(d)
	assert_true(b.has("Take photo") and b.has("Noir") and b.has("Peace"), str(b))
	assert_false(b.has("Cards"), "the date buttons step aside")
	assert_true(b.has("End date"), "End date stays on screen in photo mode (DATE-002 AC3)")
	d.set_filter("noir")
	d.set_pose("peace")
	assert_eq(d.player.emote, "peace")
	await d.take_photo()
	assert_eq(api.photo_calls.size(), 1)
	assert_eq(api.photo_calls[0][0], "noir")
	assert_eq(str(api.photo_calls[0][2].emote), "peace", "my pose went to the server just before the photo")
	assert_true((api.photo_calls[0][1] as Dictionary).has("pitch"))
	await get_tree().create_timer(3.0).timeout
	assert_eq(d.player.emote, "peace", "a photo pose holds until you change it")
	api.room["photo_result"] = {"id": "p9", "kept": false}
	await d.sync()
	assert_eq(d._status.text, "Not saved.")
	d.set_photo_mode(false)
	await get_tree().process_frame
	assert_eq(d.player.emote, "")
	assert_true(_buttons(d).has("Cards"))
	d.free()


func test_their_photo_asks_me() -> void:
	var api := Api.new()
	api.room.state = "live"
	var d := await _open(api)
	api.room["photo"] = {"id": "p5", "by": "them", "filter": "warm"}
	await d.sync()
	await get_tree().process_frame
	assert_true(_buttons(d).has("Keep") and _buttons(d).has("Don't keep"))
	await d.answer_photo("p5", true)
	assert_eq(api.calls[-1], ["photo_answer", "p5", true])
	await get_tree().process_frame
	assert_false(_buttons(d).has("Keep"), "asked once")
	await d.sync()
	await get_tree().process_frame
	assert_false(_buttons(d).has("Keep"))
	d.free()


func test_memory_book_shows_the_photo() -> void:
	assert_eq(MemoryBookScreen.entry_text({"type": "photo", "data": {"spot": "rooftop"}}), "A photo on the rooftop")
	var s := MemoryBookScreen.new()
	s.api = BookApi.new()
	s.other_id = OTHER
	s.other_name = "nova"
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_buttons(s).has("View"))
	var v := s.show_photo(SHOT)
	await get_tree().process_frame
	var people := v.world.find_children("*", "PlayerBody", true, false)
	assert_eq(people.size(), 2, "both of you, where you stood")
	assert_true(people.all(func(p: PlayerBody) -> bool: return p.seated), "sitting, as in the photo")
	assert_eq(people.map(func(p: PlayerBody) -> String: return p.emote), ["peace", "laugh"])
	assert_true(v.camera.global_position.distance_to(Vector3(-2.2, 1.3, -6.2)) < 0.01)
	var env: Environment = (v.world.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	assert_eq(env.adjustment_saturation, 0.0, "the noir filter")
	v.closed.emit()
	s.free()
