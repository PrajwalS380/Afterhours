extends Node3D
## A gun in your own hands, in first person: at the hip, aimed, and at moments of the reload.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/view_render.tscn -- --gun kestrel_ar --out /tmp/view [--reload 0.16,0.3,0.55,0.75]
## Files: <gun>_hip.png, <gun>_aim.png, <gun>_r16.png … Guns: file names in game/data/weapons.
const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://view"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("graphics", "quality_tier", "medium")
	Graphics.refresh()
	Graphics.set_process(false)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.3, 0.33, 0.37)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.ambient_light_energy = 0.7
	we.environment = env
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40, 40, 0)
	key.light_energy = 1.2
	add_child(key)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 1, 60)
	cs.shape = bs
	ground.add_child(cs)
	ground.position.y = -0.5
	add_child(ground)
	var id := str(args.get("gun", "kestrel_ar"))
	var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	add_child(b)
	b.give_weapon(load("res://game/data/weapons/%s.tres" % id))
	var rig: CameraRig = preload("res://game/camera/camera_rig.tscn").instantiate()
	add_child(rig)
	rig.target = b
	rig.set_view(CameraRig.View.FPP)
	rig.camera.make_current()
	for f in 30:
		await get_tree().process_frame
	_save(out, id + "_hip")
	for f in 30:
		b.ads_amount = 1.0
		await get_tree().process_frame
	_save(out, id + "_aim")
	b.ads_amount = 0.0
	var w := b.current_weapon()
	for u in str(args.get("reload", "0.16,0.3,0.55,0.75")).split(",", false):
		for f in 14:
			w.reload_left = w.data.reload_time * (1.0 - float(u))
			await get_tree().process_frame
		_save(out, "%s_r%02d" % [id, int(float(u) * 100)])
	OS.kill(OS.get_process_id())


func _save(out: String, file: String) -> void:
	get_viewport().get_texture().get_image().save_png(out.path_join(file + ".png"))
	print("saved ", file)
