extends Node
## A picture of the home page: -- --out file [--page trunk] [--news 1] [--frames 60]
func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	KvHomeFace._shown_once = not a.has("title")
	if a.has("news"):
		var s := KvStory.kept()
		s.night({"level": s.level, "people": 12, "before": 7, "lasted": 0.96, "up": true, "won": true, "beaten": 3, "downs": 3, "hits": 21, "blows": 40, "shots": 9, "shots_hit": 4, "heads": 1, "seconds": 470, "arms": {"bat": 2, "revolver": 1}})
		s.save()
		KvStory.news = s.last
	if a.has("lang"):
		TranslationServer.set_locale(a.lang)
	var h := KvFireside.new()
	add_child(h)
	if a.has("page"):
		h.face.show_page(a.page); h.face._in = 0.99
	print("READY %d ms" % Time.get_ticks_msec())
	if a.has("inroom") and h.face.room:      # --page room --inroom kv_deathmatch: a room on this phone
		h.face.room.r.looking = false
		h.face.room.r._make_here(a.inroom)
		if a.has("full"):
			h.face.room.r.local = false
			h.face.room.r.room.code = "K7QP2M"
			for i in int(a.full):
				h.face.room.r.room.members.append({"user_id": "u%d" % i, "username": ["Ravi", "Meera", "nova", "Kabir", "Zoya"][i % 5], "team": i % 2, "owner": false, "here": i != 2})
			h.face.room.r.room.kv.key = "none"
			h.face.room.r.room.kv.rules.damage = 1.25
	if a.has("kauri"):                       # --kauri 2350 --moti 64 --own kestrel/lorry,kestrel/clockmaker
		h.purse.kauri = int(a.kauri)
		h.purse.moti = int(a.get("moti", 0))
		for id: String in str(a.get("own", "")).split(",", false):
			h.purse.give(id.get_slice("/", 0), id.get_slice("/", 1))
			h.purse.wear(id.get_slice("/", 0), id.get_slice("/", 1))
		if not str(a.get("own", "")).begins_with("set/"):
			h.story.carry = str(a.get("own", "kestrel")).get_slice("/", 0)
		h.hold()
		if a.has("slot"):                    # --page trunk --slot set
			h.face._slot = a.slot
		if a.has("see") and h.face.wreck:    # --page wreck --see set/rainkeeper
			h.face.wreck.hold(a.see)
	if a.has("nights"):                      # --page wakes --own kestrel/cloudburst --nights 12 --awake voice,breath --power rising --at 1.6 --colour 1
		var living := str(a.own).split(",")[0]
		h.purse.used[living] = int(a.nights)
		h.purse.woken[living] = str(a.get("awake", ""))
		h.purse.design[living] = int(a.get("colour", 0))
		h.hold()
		if a.get("page", "") == "wakes":
			h.face.page = ""
			h.face.show_page("wakes")
			if a.has("power"):
				h.face.wakes.show(a.power)
				for i in int(float(a.get("at", 1.6)) * 30.0):
					h.face.wakes.step(1.0 / 30.0)
				h.face.wakes.runs = 0.0
	if a.has("chest"):                       # --page bazaar --chest gold --at 3.2 --own kestrel/clockmaker
		h.face.bazaar.kind = a.chest
		h.face.bazaar.got = str(a.own).split(",")[0]
		h.land_chest(a.chest, h.face.bazaar.got)
		h._to = 1.0
		h.chest.set_process(false)
		h.chest.show_at(float(a.get("at", 0.0)))
		h.face.bazaar._done_s = 1.0 if h.chest.done else 0.0
	if a.has("film"):                        # --page wreck --film kestrel/cloudburst --films 1.2,2.6,3.5,3.9,5.0: pictures at these moments
		h.find(a.film, 0.0)
		for i in 5:
			await get_tree().process_frame
		h.set_process(false)
		h.land.set_process(false)
		h._film = 0.0
		h.try_on(a.film)
		h._wakes(true)
		var n := 0
		for at: String in str(a.films).split(","):
			while h._film >= 0.0 and h._film < float(at):
				h._process(1.0 / 30.0)
				h.land._process(1.0 / 30.0)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(str(a.out).replace(".png", "_%d.png" % n))
			n += 1
		OS.kill(OS.get_process_id())
		return
	if a.has("shot"):
		h.look(a.shot, 0.01)
	if a.has("sky"):
		h.under(a.sky)
	if a.has("wear"):
		h.you.wear(Array(str(a.wear).split(",")))
		h.story.wear.back = "rucksack" if "rucksack" in str(a.wear) else ""
	if a.has("who"):
		h.story.who = a.who
		h.dress()
		h.you.wear(Array(str(a.wear).split(",")))
	h.you.set_wet(float(a.get("wet", 0.0)))
	if a.has("carry"):
		h.you.hold(a.carry)
	h.face.visible = not a.has("bare")
	if a.has("tell"):
		h.face._tells = float(a.tell)
	if a.has("frame"):
		for k: String in KvFrames.KINDS:
			h.story.frame[k] = str(a.frame).split(",")[mini(KvFrames.KINDS.find(k), str(a.frame).split(",").size() - 1)]
	h.face._kind = a.get("kind", "face")
	if a.has("slot"):
		h.face._slot = a.slot
	for i in int(a.get("frames", 60)):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a.out)
	print("DRAWS %d TRIS %d MEM %d MB" % [RenderingServer.get_rendering_info(2), RenderingServer.get_rendering_info(1), OS.get_static_memory_usage() / 1048576])
	OS.kill(OS.get_process_id())
