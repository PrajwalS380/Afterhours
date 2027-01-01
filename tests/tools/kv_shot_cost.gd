extends Node
## What one shot costs the phone, and how still the picture stays meanwhile (D-1997).
##   godot --headless --fixed-fps 60 --path . res://tests/tools/kv_shot_cost.tscn -- [--level 6] [--at 206,16.2] [--kind kestrel]

func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	KvSurviveNight.level = int(a.get("level", 6))
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	var n := KvSurviveNight.new()
	n.seed_ = 5
	add_child(n)
	n._awake = 20.0
	n._others_go(false)
	n._take_in_hand("me", str(a.get("kind", "kestrel")), 30, 90)
	var at := str(a.get("at", "206,16.2")).split_floats(",")
	n.walker.hold_eye = false
	n.walker.place(Vector3(at[0], n.lane.plan.level(at[0], at[1]) + 0.05, at[1]), PI / 2.0)
	for i in 60:
		await get_tree().process_frame
	var all := []
	var g := n.fists.gun
	for i in 200:
		n.rules.people.me.life = 100.0
		if i % 5 == 0:
			g._wait = 0.0
			g.rounds = 30
			var t := Time.get_ticks_usec()
			g.pull()
			all.append(Time.get_ticks_usec() - t)
		await get_tree().process_frame
	print("first %.2f ms" % (all[0] / 1000.0))
	all = all.slice(1)
	all.sort()
	print("SHOT middle %.2f ms, slowest %.2f ms, particles now %d" % [all[all.size() / 2] / 1000.0, all[-1] / 1000.0, n.guns.find_children("*", "CPUParticles3D", true, false).size()])
	await _still(n, g)
	if a.has("parts"):
		_parts(n, g)
	get_tree().quit()


## A second of fire, from behind and over the sights: how far the picture is from a soft line through its own way, in px of a 720 high screen.
func _still(n: KvSurviveNight, g: KvGun) -> void:
	for aims: bool in [false, true]:
		g.aiming = aims
		for i in 60:
			await get_tree().process_frame
		var at := PackedFloat32Array()
		g.rounds = 30
		for i in 60:
			n.rules.people.me.life = 100.0
			if g._wait <= 0.0:
				g.pull()
			await get_tree().process_frame
			at.append(n.walker.eye.global_rotation.x / deg_to_rad(n.walker.eye.fov) * 720.0)
		var most := 0.0
		for i in range(4, 56):
			var mean := 0.0
			for k in 9:
				mean += at[i - 4 + k] / 9.0
			most = maxf(most, absf(at[i] - mean))
		print("STILL %s: most %.2f px, climbs %.0f px" % ["over the sights" if aims else "from behind", most, at[-1] - at[0]])


## Where it goes: each half alone, 40 times.
func _parts(n: KvSurviveNight, g: KvGun) -> void:
	var eye := n.walker.eye.global_position
	var way := n.walker.eye.ahead()
	var space := n.get_world_3d().direct_space_state
	var people := n._people_for("me")
	var hit: Dictionary = KvThrough.trace(space, eye, way, people, "me", 200.0, 1.0, n.solid)[0]
	var it := {
		"people": func() -> void: n._people_for("me"),
		"trace": func() -> void: KvThrough.trace(space, eye, way, people, "me", 200.0, 1.0, n.solid),
		"fire": func() -> void: n.guns.fire(g.kind, eye, way, hit, Vector3.INF, null, "me"),
		"sound": func() -> void: n.guns.shots.sound(g.kind, "me", eye, true, Vector3.INF),
		"streak": func() -> void: n.guns._streak(eye, hit.at),
		"cover": func() -> void: n.guns.cover.shot(eye, way, hit, 1.0),
		"chip": func() -> void: n.guns._say("chip", eye, 8.0, 0.0),
		"after": func() -> void: n._after_shot("me", g),
		"hears": func() -> void:
			for o: KvSurvivor in n.others.values():
				if o.at().distance_to(eye) < KvGuns.HEARD:
					o.hears_shot(eye),
		"lamps": func() -> void: n.guns.lamps.shot(eye, hit.at),
		"aim": func() -> void: KvGuns.trace(space, eye, way, people, "me"),
		"brave": func() -> void: n.rules.brave("me"),
		"noise": func() -> void: n.mind.noise(eye),
		"buzz": func() -> void: KvPrefs.buzz("buzz_fire", 30, 0.5)}
	for k: String in it:
		var t := Time.get_ticks_usec()
		for i in 40:
			it[k].call()
		print("%s %.3f ms" % [k, (Time.get_ticks_usec() - t) / 40000.0])
