extends Node
## What one sees at every rim of the map, by the player's own eye and from high above:
##   xvfb-run -a godot --path . --resolution 960x540 --fixed-fps 30 res://tests/tools/kv_rim_shot.tscn -- --out DIR [--level 6] [--tier 1]

## name, eye (y over the ground, or absolute above 25), looks at
const AT := [["lane_west", Vector3(2, 1.6, 0), Vector3(-40, 1, 2)], ["lane_east", Vector3(108, 1.6, 0), Vector3(140, 2, 0)], ["port_east", Vector3(98, 1.6, 120), Vector3(130, 3, 120)], ["port_south", Vector3(20, 1.6, 215), Vector3(20, 3, 260)],
	["quay", Vector3(-8, 1.6, 120), Vector3(-60, 1, 140)], ["roof_east", Vector3(90, 14, 156), Vector3(160, 6, 170)], ["air_se", Vector3(-90, 95, -70), Vector3(60, 0, 110)], ["air_nw", Vector3(190, 95, 290), Vector3(40, 0, 90)],
	["steps_east", Vector3(107.8, 6.8, 118), Vector3(119, 1.5, 126), true], ["steps_low", Vector3(116, 3.6, 150), Vector3(117.5, 2.0, 160), true], ["foam", Vector3(117.5, 2.4, 150), Vector3(121.0, 0.9, 152.5), true], ["wading", Vector3(127, 1.75, 150), Vector3(108, 4.0, 142), true],
	["tram_end", Vector3(125, 11.0, 14), Vector3(134, 8.5, 40), true], ["shed", Vector3(128, 10.6, -41), Vector3(141, 9.5, -34), true], ["terrace", Vector3(112, 7.0, 46), Vector3(150, 7.0, 30), true], ["north", Vector3(110, 9.5, -40), Vector3(60, 1.5, -58), true], ["lit_cart", Vector3(55.5, 1.5, 152.6), Vector3(51.5, 0.6, 150.4)], ["lit_nets", Vector3(-8.6, 1.5, 44.4), Vector3(-12.2, 0.9, 48.4)], ["lit_boat", Vector3(-8.0, 1.6, 211.6), Vector3(-12.2, 0.7, 216.0)], ["lit_trough", Vector3(49.6, 1.5, 190.4), Vector3(46.4, 0.4, 187.3)], ["lit_crates", Vector3(12.9, 1.5, 138.6), Vector3(17.0, 0.6, 135.4)], ["cover_quay", Vector3(-8, 1.6, 44), Vector3(-11, 0.6, 60)], ["cover_shore", Vector3(110, 1.6, 100), Vector3(106.5, 0.6, 118)], ["cover_north", Vector3(60, 9.6, -40), Vector3(74, 7.0, -36), true], ["stairs", Vector3(-26, 2.6, 76), Vector3(-18, 1.6, 84), true]]


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(a.get("out", "user://"))
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 6))
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	var n := KvSurviveNight.new()
	n.seed_ = 5
	add_child(n)
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	n.walker.hold_eye = false
	n.walker.unseen = false
	n.walker.rest = false
	n._others_go(false)
	var c := Camera3D.new()
	c.far = 9000.0
	c.fov = 66.0
	add_child(c)
	var only := str(a.get("only", ""))
	for s: Array in AT:
		if only != "" and s[0] not in only.split(","):
			continue
		var p: Vector3 = s[1]
		var g := KvQuarterPlan.height(n.lane.plan, p.x)
		if s.size() > 3:
			g = 0.0
			n.walker.place(Vector3(p.x, p.y - 1.5, p.z), 0.0)
			n.walker.body.global_position.y -= 30.0
		elif p.y < 60.0:
			p.y += g
			var behind: Vector3 = p - ((s[2] - p) * Vector3(1, 0, 1)).normalized() * 3.5
			n.walker.place(Vector3(behind.x, g + 0.3, behind.z), 0.0)
		c.make_current()
		for i in 40:
			c.look_at_from_position(p, s[2] + Vector3(0, g, 0))
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, s[0]])
		print("SHOT ", s[0])
	OS.kill(OS.get_process_id())
