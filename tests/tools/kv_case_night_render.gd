extends Node3D
## Pictures of a case in the lane: -- --out <dir>


func _ready() -> void:
	TranslationServer.set_locale("hi" if "--hindi" in OS.get_cmdline_user_args() else "en")
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var n := KvNight.new()
	n.case.book.file = "user://render_case.json"
	add_child(n)
	Graphics.set_process(false)
	for i in 40:
		await get_tree().physics_frame
	await _shot(out, "1_room")
	n.walker.place(Vector3(19.9, 12.4, -3.4), -0.05)
	n.walker.eye.first_person = true
	n.walker.eye.pitch = -0.7
	for i in 20:
		await get_tree().physics_frame
	n.case.find("c0")
	for i in 12:
		await get_tree().physics_frame
	await _shot(out, "2_board")
	n.walker.eye.first_person = false
	n.walker.eye.pitch = 0.0
	var who := n.case.carrier
	n.folk.still = true
	var at := n.folk.at(who)
	var side := Vector3(0, 0, 1.0 if at.z < 0.0 else -1.0)
	n.walker.place(at + side * 1.9 + Vector3(0.5, 0.1, 0), atan2(0.5, side.z * 1.9))
	for i in 30:
		await get_tree().physics_frame
	n.case.talk(who)
	for i in 12:
		await get_tree().physics_frame
	await _shot(out, "3_ask")
	n.case._rng.seed = 1
	n.case.round_.close()
	n.case._choose("take")
	n.case._answer = {"how": "give", "at": n.case.now + 0.5, "admit": []}
	for i in 50:
		await get_tree().physics_frame
	await _shot(out, "4_holdup")
	n.case.round_.close()
	n.case._choose("take")
	for id: String in ["c1", "c3", "c4", "c7"]:
		n.case.find(id)
	for i in 12:
		await get_tree().physics_frame
	await _shot(out, "5_note")
	var k := 0
	for q: Dictionary in n.case.book.clues:
		n.case.book.pin(q.id, Vector2(0.12 + 0.19 * (k % 5), 0.45 + 0.2 * (k % 2)))
		k += 1
	n.case.open_wall()
	for i in 6:
		await get_tree().physics_frame
	await _shot(out, "6_wall")
	print("CARRIER ", who)
	get_tree().quit()


func _shot(out: String, what: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(what + ".png"))
