extends Node
## A room that waits on the ferry, with friends in the clothes they really wear (LB-5).
##   xvfb-run -a godot --path . --resolution 1280x576 res://tests/tools/kv_deck_shot.tscn -- --out <dir>

const WEARS := [["meera", ["oilskin", "rucksack"], ""], ["p_dev", [], "rainkeeper"], ["p_tara", ["poncho"], "tyre_boots"]]


class Room:
	extends RefCounted
	var members := [{"user_id": "me", "username": "you", "team": 0, "owner": true, "here": true}]

	func signed_in() -> bool: return true
	func room_invites() -> Dictionary: return {"ok": true, "data": {"invites": []}}
	func room_keys() -> Dictionary: return {"ok": true, "data": {"keys": {"room": 1, "master": 0}}}
	func connection_list() -> Dictionary: return {"ok": true, "data": {"connections": []}}
	func room_set(_w: Dictionary) -> Dictionary: return room_get()
	func room_get() -> Dictionary:
		return {"ok": true, "data": {"room": {"id": "r1", "code": "K7QP2M", "mine": true, "bots": true, "max": 10, "match": null, "mode": "kv_survive", "teams": 13, "team_size": 4,
			"kv": {"level": 4, "rules": KvMatch.checked({}), "changed": [], "key": "none", "key_until": 0, "helper": false}, "members": members}}}


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	KvHomeFace._shown_once = true
	KvStory.news = {}
	KvDeckWait.wanted = true
	var api := Room.new()
	for i in WEARS.size():
		api.members.append({"user_id": "f%d" % i, "username": ["Nova", "Dev", "Tara"][i], "team": mini(i / 2, 1), "owner": false, "here": true, "dress": {"who": WEARS[i][0], "wear": WEARS[i][1], "set": WEARS[i][2]}})
	KvLobby._kept = KvLobby.new()
	KvLobby._kept.api = api
	KvLobby._kept._signs = func() -> void: pass
	var h := KvFireside.new()
	add_child(h)
	h.face.show_page("room")
	h.face._in = 0.99
	var n := 0
	while n < 900:
		n += 1
		await get_tree().process_frame
		var d: KvDeckWait = h.face.room.deck
		if d and d.shine >= 1.0 and d.there.size() == 4:
			break
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(a.out).path_join("deck_room.png"))
	h.face.visible = false                   # the deck alone
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var seen: Image = h.face.room.deck._view.get_texture().get_image()
	seen.save_png(str(a.out).path_join("deck.png"))
	print("DONE ", n)
	OS.kill(OS.get_process_id())
