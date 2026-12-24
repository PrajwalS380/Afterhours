extends Node
## People in found clothes in the real lane at night, four at a time (K-32): -- --out <dir> [--tier 1] [--far 15] [--sets oilskin,cap+vest,…;…] [--wet 1] [--x 30]

const SETS := "oilskin,cape,ferry,padded;wool,cotton,porter,apron;poncho,tarp,shawl,vest;cap,woolcap,headcloth,hardhat;strawhat,scarf,gloves+waders,lungi;boots+rucksack,bundle,wool+cap+boots,oilskin+gloves+boots"


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = 4
	add_child(n)
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	var out := str(a.get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var x := float(a.get("x", 30.0))
	var far := float(a.get("far", 15.0))
	var who: Array = n.others.values()
	for o: KvSurvivor in who:
		o.set_physics_process(false)
		o.set_process(false)
	n.set_physics_process(false)
	n.walker.look.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = float(a.get("fov", 24.0))
	cam.position = Vector3(x - far, n.lane.plan.level(x - far, 0.2) + 1.65, 0.2)
	cam.look_at(Vector3(x, n.lane.plan.level(x, 0.0) + 1.0, 0.0))
	cam.make_current()
	var k := 0
	for set_: String in str(a.get("sets", SETS)).split(";"):
		var list := set_.split(",")
		for i in who.size():
			var o: KvSurvivor = who[i]
			o.visible = i < list.size()
			o.look.visible = o.visible
			if not o.visible:
				continue
			o.look.wear(Array(list[i].split("+")))
			var at := Vector3(x + 0.35 * (i % 2), 0, lerpf(-1.05, 1.15, i / 3.0))
			at.y = n.lane.plan.level(at.x, at.z)
			var yaw := [-PI / 2 - 0.35, -PI / 2 + 0.5, PI / 2 - 0.3, -PI / 2][i] as float
			o.look.steps.ground = func(p: Vector3) -> Dictionary: return {"y": n.lane.plan.level(p.x, p.z), "n": Vector3.UP}
			o.look.place(at, yaw)
			o.look.set_wet(float(a.get("wet", 0.0)))
			for q in 45:
				o.look.move(1.0 / 30, at, yaw, Vector3.ZERO)
		for q in 8:
			await RenderingServer.frame_post_draw
			for i in list.size():
				who[i].look.move(1.0 / 60, who[i].look.global_position, who[i].look.rotation.y, Vector3.ZERO)
			cam.make_current()
		get_viewport().get_texture().get_image().save_png(out.path_join("lane_%s_%d.png" % [a.get("name", "a"), k]))
		print("LANE %d draws %d" % [k, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		k += 1
	get_tree().quit()
