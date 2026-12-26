extends Node
## The pictures on the mode cards of a room, taken in the game: --out DIR. The camera stands where a film's would.

const SHOTS := {
	"m_duel": {"seed": 5, "sky": "rain", "me": ["kestrel", "oilskin", 20.0, 0.0], "other": ["shikra", "wool", 25.2, 0.1], "from": Vector3(18.4, 1.62, 0.75), "to": Vector3(24.0, 1.18, -0.05), "fov": 38.0},
	"m_snipers": {"seed": 5, "sky": "clear", "me": ["longshot", "wool", 20.0, 0.0], "other": ["shikra", "oilskin", 31.0, 0.0], "scope": true, "from": Vector3(22.6, 1.42, 0.85), "to": Vector3(20.0, 1.42, 0.0), "fov": 34.0},
	"m_hardcore": {"seed": 5, "sky": "storm", "me": ["bat", "cape", 20.0, 0.0], "other": [], "from": Vector3(16.4, 0.75, -0.7), "to": Vector3(21.0, 1.45, 0.1), "fov": 46.0},
}


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	KvSurviveNight.level = 4
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	for k: String in SHOTS:
		if str(a.get("only", k)) == k:
			await _shot(k, SHOTS[k], str(a.get("out", "/tmp")))
	get_tree().quit()


func _shot(k: String, d: Dictionary, dir: String) -> void:
	KvNightKind.tonight = KvMatch.WEATHER[d.sky]
	var n := KvSurviveNight.new()
	n.seed_ = d.seed
	add_child(n)
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	n._wear(d.me[1])
	n._others_go(false)
	n.stopped.new_night(0, 0)
	n.walker.hold_eye = false
	n.walker.unseen = false
	n.walker.rest = false
	n.walker.eye.calm = true
	n._take_in_hand("me", d.me[0], 5, 5)
	var ground := func(x: float, z: float) -> Vector3: return Vector3(x, n.lane.plan.level(x, z) + 0.05, z)
	n.walker.place(ground.call(d.me[2], d.me[3]), -PI / 2.0)
	n.walker.eye.yaw = -PI / 2.0
	n.walker.eye.pitch = 0.0
	if not d.other.is_empty():
		var o: KvSurvivor = n.others.p0
		n._take_in_hand("p0", d.other[0], 5, 5)
		o.look.wear([d.other[1]])
		o.place(ground.call(d.other[2], d.other[3]), PI / 2.0)
		o.process_mode = Node.PROCESS_MODE_INHERIT
		o.visible = true
		o._hold = 99.0
		o._think_in = 99.0
		o.aims_at = "me"
	for i in 50:
		await get_tree().process_frame
	if d.has("scope"):                       # what the shooter sees
		var gap: Vector3 = n.others.p0.at() + Vector3(0, 1.25, 0) - n.walker.eye.global_position
		n.walker.eye.yaw = atan2(-gap.x, -gap.z)
		n.walker.eye.pitch = atan2(gap.y, Vector2(gap.x, gap.z).length())
	if KvGuns.is_gun(d.me[0]):
		n.fists.gun.aiming = true
	n.layer.visible = false
	var c := Camera3D.new()
	add_child(c)
	c.fov = d.fov
	var base: float = n.lane.plan.level(20.0, 0.0)
	c.look_at_from_position(d.from + Vector3(0, base, 0), d.to + Vector3(0, base, 0))
	for i in 25:
		n.rules.people.me.life = 100.0
		if not d.has("scope"):
			c.make_current()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(k + ".png"))
	print("saved ", k)
	c.queue_free()
	n.queue_free()
	await get_tree().process_frame
