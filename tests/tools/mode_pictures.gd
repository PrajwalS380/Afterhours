extends Node3D
## Takes the picture on each "what to play" card (UX-009, D-1614) inside the game's own places, with the game's own people.
## They also stand behind the loading bar. Nothing from anywhere else. One picture a run (each place is big):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/mode_pictures.tscn -- --out game/ui/pictures --only last_call

const Cmdline := preload("res://game/core/cmdline.gd")
const TEAL := Color("1d5b57")

## place, eye, look; people: [right of the middle (m), away (m), turned from facing us (rad), what they do, look].
const SHOTS := {
	"last_call": {"place": "harbour:nightclub", "eye": Vector3(30, 1.4, 30), "look": Vector3(0, 3.4, -15), "people": [
		[-0.45, 2.9, 0.5, "gun:kestrel_ar", {"jacket": Color("2b3038")}], [0.45, 2.6, -0.5, "gun:mamba", {"body": "female", "jacket": Color("5a2f28"), "hair_style": "long"}]]},
	"clue_hunt": {"place": "harbour:apartments", "eye": Vector3(-20, 1.2, 0), "look": Vector3(-50, 2.2, -45), "people": [
		[0.0, 3.0, 0.7, "kneel", {"body": "female", "top_cut": "kurta", "jacket": TEAL, "trousers": Color("d8cdb8"), "hair_style": "long", "eyewear": "glasses"}]]},
	"case_files": {"place": "hq", "board": true, "eye": Vector3.ZERO, "look": Vector3.ZERO, "people": []},
	"job": {"place": "glass", "eye": Vector3(0, 1.3, 84), "look": Vector3(0, 9, 20), "people": [
		[-0.7, 3.6, 0.45, "gun:breaker", {"headwear": "beanie", "top_cut": "hoodie", "jacket": Color("17191d")}], [0.0, 3.0, 0.0, "bag", {"headwear": "beanie", "top_cut": "hoodie", "jacket": Color("1c2026")}],
		[0.7, 3.6, -0.45, "gun:kestrel_ar", {"headwear": "beanie", "top_cut": "hoodie", "jacket": Color("1a1a1a"), "body": "female"}]]},
	"last_train": {"place": "train", "eye": Vector3(-26, 5.3, 1.1), "look": Vector3(10, 4.7, -0.6), "people": [
		[0.0, 2.7, 0.4, "gun:mamba", {"jacket": Color("40302a")}]]},
	"territory": {"place": "pier", "eye": Vector3(-26, 1.6, 34), "look": Vector3(-14, 4, -30), "people": [
		[-0.3, 2.8, 0.45, "gun:longshot", {"jacket": Color("2d3b30")}], [0.5, 3.6, -0.5, "gun:kestrel_ar", {"jacket": Color("2d3b30"), "body": "female"}]]},
	"night_shift": {"place": "hub", "eye": Vector3(0.5, 1.5, 17), "look": Vector3(0, 1.7, 0), "people": [
		[-0.36, 2.4, 0.7, "", {"jacket": Color("30384a")}], [0.36, 2.3, -0.7, "laugh", {"body": "female", "top_cut": "kurta", "jacket": Color("6b3a22"), "trousers": Color("26262c"), "hair_style": "long"}]]},
	"practice": {"place": "fight", "eye": Vector3(5, 1.5, 9), "look": Vector3(-3, 1.4, -6), "people": [
		[-0.38, 2.5, -1.0, "fight", {"top_cut": "tee", "jacket": Color("2a2d33")}], [0.42, 2.5, 1.0, "fight", {"top_cut": "tee", "jacket": Color("5a4a34")}]]},
	"training": {"place": "range", "eye": Vector3(0, 1.6, 4), "look": Vector3(0, 1.4, -20), "people": [
		[-0.1, 2.3, 2.3, "gun:longshot", {"jacket": Color("3a3f35")}]]},
	"contracts": {"place": "harbour:rooftops", "eye": Vector3(25, 1.4, 30), "look": Vector3(0, 6, -10), "people": [
		[0.0, 2.8, 0.45, "gun:longshot", {"top_cut": "hoodie", "jacket": Color("1b1d22")}]]},
	"night_market": {"place": "hub", "eye": Vector3(0, 2.4, 21), "look": Vector3(0, 2.4, 0), "people": []},
	"private_room": {"place": "hub", "eye": Vector3(-3.0, 1.4, 6.5), "look": Vector3(6, 1.6, 0), "people": [
		[-0.62, 2.7, 0.7, "laugh", {"jacket": Color("46331f"), "top_cut": "hoodie"}], [0.0, 3.1, 0.0, "wave", {"body": "female", "top_cut": "kurta", "jacket": Color("275a6b"), "trousers": Color("d8cdb8"), "hair_style": "long"}],
		[0.62, 2.7, -0.7, "", {"jacket": Color("26402e")}]]},
	"crew_hq": {"place": "hq", "eye": Vector3.ZERO, "look": Vector3.ZERO, "people": []},
}


func _ready() -> void:
	var args := Cmdline.current()
	var id := str(args.get("only", "last_call"))
	var shot: Dictionary = SHOTS[id]
	Graphics.set_process(false)
	Settings.set_value("graphics", "quality_tier", "high")
	Graphics.refresh()
	var cam := Camera3D.new()
	cam.fov = 48.0
	cam.far = 900.0
	add_child(cam)
	var at: Vector3 = shot.eye
	var to: Vector3 = shot.look
	var place := str(shot.place)
	var flat: Control = null
	match place.get_slice(":", 0):
		"harbour":
			var m := HarbourMap.new()
			add_child(m)
			m.build(2026)
			m.palette.night_environment()
			var c := HarbourMap.sector_center(place.get_slice(":", 1))
			at += c
			to += c
		"glass":
			var g := GlassTowersMap.new()
			add_child(g)
			g.build(false, true)
			g.palette.night_environment()
		"train":
			var t := LastTrainMap.new()
			t.time_source = func() -> float: return 46.0
			add_child(t)
			t.build()
		"pier":
			var p := TerritoryMap.new()
			add_child(p)
			p.build(false, true)
		"fight":
			var f: Node3D = load("res://game/modes/fight_club/fight_club_venue.gd").new()
			add_child(f)
			f.call("build")
		"hub":
			HubDistrict.build(self)
			HubDistrict.add_crowd(self, func() -> Array: return [])
		"range":
			var r: Node3D = load("res://game/scenes/training/training_range.tscn").instantiate()
			r.set_script(load("res://game/scenes/training/training_range.gd"))
			add_child(r)
			for ui: Node in r.find_children("*", "CanvasLayer", true, false):
				(ui as CanvasLayer).visible = false
		"room", "hq":
			flat = HideoutRoom.new() if place == "room" else CrewHQ.new()
			add_child(flat)
			for i in 3:
				await get_tree().process_frame
			flat._overlay.visible = false
			if place == "room":
				flat.person.visible = false
			elif shot.has("board"):                # Case Files: close on the pinned cards and the red thread
				var b: Vector3 = flat.hotspots["evidence"]
				flat.set_process(false)
				flat._cam.fov = 58.0
				flat._cam.look_at_from_position(b + Vector3(0.75, -0.05, 1.75), b + Vector3(0.05, 0.02, 0))
	for i in 4:
		await get_tree().physics_frame
	cam.make_current()
	cam.look_at_from_position(at, to)
	Graphics.apply(self)
	var fwd := to - at
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)
	for spec: Array in shot.people:
		var pos := at + right * float(spec[0]) + fwd * float(spec[1])
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3(0, 1.0, 0), pos + Vector3(0, -4, 0))
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		pos.y = hit.position.y if not hit.is_empty() else 0.0
		_person(pos, atan2(fwd.x, fwd.z) + PI + PI + float(spec[2]), str(spec[3]), spec[4])
	if not (shot.people as Array).is_empty():
		var key := SpotLight3D.new()                     # one soft key and a cool rim, as a photographer would
		key.light_color = Color(1.0, 0.9, 0.78)
		key.light_energy = 7.0
		key.spot_range = 9.0
		key.spot_angle = 34.0
		add_child(key)
		key.look_at_from_position(at - right * 2.0 + Vector3(0, 1.6, 0), at + fwd * 3.4 + Vector3(0, -0.2, 0))
		var rim := OmniLight3D.new()
		rim.light_color = Color(0.45, 0.62, 1.0)
		rim.light_energy = 4.5
		rim.omni_range = 6.0
		add_child(rim)
		rim.global_position = at + fwd * 6.2 + right * 1.6 + Vector3(0, 1.4, 0)
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	var out := str(args.get("out", "user://modes"))
	DirAccess.make_dir_recursive_absolute(out)
	img.save_webp(out.path_join(id + ".webp"), true, 0.82)
	print("PICTURE ", id)
	OS.kill(OS.get_process_id())


func _person(at: Vector3, yaw: float, doing: String, look: Dictionary) -> void:
	var h := StandInHuman.new()
	for k: String in look:
		h.set(k, look[k])
	h.driven = true
	h.accent = Color("2a2a2e")
	add_child(h)
	h.global_position = at
	h.rotation.y = yaw
	h.set_process(false)
	if doing.begins_with("gun:"):
		h.armed = true
		h.gun_id = doing.get_slice(":", 1)
		h.aim_pitch = -0.12
	elif doing == "kneel":
		h.tending = true
	elif doing == "fight":
		h.fight = "idle"
	elif doing == "bag":
		var k := PartKit.new()
		HideoutRoom.holdall(k)
		var n := Node3D.new()
		add_child(n)
		n.global_position = at + Vector3(0.1, 0, 0.3)
		k.commit(n, "Holdall")
	else:
		h.emote = doing
	for i in 40:
		h._process(1.0 / 40.0)
